# =============================================================================================
# SERVICE 7 · Private Google Access   (the AI workload beat, and the Act 3 break-it)
# Job      : lets internal-only VMs reach Google APIs, with no external IP and no NAT.
# Stops    : the false trade-off: internet access for the GPUs, or no bucket.
# Hands to : dataset to the GPUs; trained model to Vertex AI.
# Setting  : per subnet, OFF by default on a new one. Set it explicitly. Keep the default route.
# Sources  : https://docs.cloud.google.com/vpc/docs/configure-private-google-access
# =============================================================================================

resource "google_compute_subnetwork" "gpu" {
  project       = local.host
  name          = "${var.prefix}-gpu-training"
  region        = var.region
  network       = data.google_compute_network.prod.id
  ip_cidr_range = var.gpu_cidr

  # THE setting of this episode: explicit, in code, not borrowed from Cloud NAT by accident.
  # Break-it: set gpu_subnet_private_google_access = false and replay the training job (verify.md, Act 3).
  private_ip_google_access = var.gpu_subnet_private_google_access

  depends_on = [google_project_service.host]
}

resource "google_compute_subnetwork_iam_member" "gpu_network_user" {
  for_each   = local.shared_vpc ? toset(local.subnet_users) : toset([])
  project    = local.host
  region     = var.region
  subnetwork = google_compute_subnetwork.gpu.name
  role       = "roles/compute.networkUser"
  member     = each.value
}

# --- The dataset (stage prop: Cloud Storage) ----------------------------------------------------------------

resource "google_storage_bucket" "training_data" {
  project                     = local.workload
  name                        = "${local.workload}-t101-training-data"
  location                    = upper(var.region)
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = true # lab only: lets cleanup delete the sample object
  depends_on                  = [google_project_service.workload]
}

resource "google_storage_bucket_object" "dataset" {
  bucket  = google_storage_bucket.training_data.name
  name    = "datasets/route-history.csv"
  content = "depot,date,parcels,late\nD-014,2026-11-02,1840,12\nD-022,2026-11-02,960,3\nD-031,2026-11-02,2215,27\n"
}

resource "google_service_account" "trainer" {
  project      = local.workload
  account_id   = "gpu-trainer"
  display_name = "T1-01 GPU training job"
  depends_on   = [google_project_service.workload]
}

resource "google_storage_bucket_iam_member" "trainer_reads_dataset" {
  bucket = google_storage_bucket.training_data.name
  role   = "roles/storage.objectViewer"
  member = google_service_account.trainer.member
}

# --- The training VM ---------------------------------------------------------------------------------------

# ======================================================================
# PAID / ENTERPRISE: Compute Engine GPUs (NVIDIA T4 by default)
# Needed for : a real GPU on the training VM, as in the episode
# How to get : 1. Console > IAM & Admin > Quotas & System Limits
#              2. Filter "GPUs (all regions)" and the per-region "NVIDIA T4 GPUs" quota for var.region
#              3. Request at least 1 of each (new projects start at 0); approval can take a day or more
#              (verified 2026-12-03 against https://docs.cloud.google.com/compute/docs/gpus)
# Cost note  : GPU per-hour pricing on top of the VM: https://cloud.google.com/compute/gpus-pricing
# Without it : an e2-small CPU VM stands in. Private Google Access behaves the same, which is the point.
# Turn on    : enable_gpu = true in terraform.tfvars
# ======================================================================

resource "google_compute_instance" "trainer" {
  count        = var.deploy_test_vms ? 1 : 0
  project      = local.workload
  zone         = var.zone
  name         = "gpu-train-sim"
  machine_type = var.enable_gpu ? "n1-standard-4" : "e2-small"
  tags         = ["gpu-training"] # network tag for the Part B egress rules

  boot_disk {
    initialize_params {
      image = data.google_compute_image.debian.self_link
      size  = 20
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.gpu.self_link
    # No external IP, and no Cloud NAT on this subnet. Only Private Google Access gets it to Cloud Storage.
  }

  dynamic "guest_accelerator" {
    for_each = var.enable_gpu ? [1] : []
    content {
      type  = var.gpu_type
      count = 1
    }
  }

  scheduling {
    on_host_maintenance = var.enable_gpu ? "TERMINATE" : "MIGRATE"
    automatic_restart   = true
  }

  service_account {
    email  = google_service_account.trainer.email
    scopes = ["cloud-platform"]
  }

  params {
    resource_manager_tags = {
      (data.google_tags_tag_key.role.name) = data.google_tags_tag_value.gpu.name
    }
  }

  shielded_instance_config {
    enable_secure_boot = !var.enable_gpu
  }

  metadata = {
    enable-oslogin = "TRUE"
  }

  depends_on = [google_compute_subnetwork_iam_member.gpu_network_user, google_storage_bucket_iam_member.trainer_reads_dataset]
}
