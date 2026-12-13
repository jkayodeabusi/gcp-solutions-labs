# The things behind the front door: the storefront (Cloud Run), the AI assistant (a Cloud Run function), and the
# "GPU" backends in two regions (VMs behind zonal NEGs). Each kind gets its own NEG type: the one setting of the
# NEGs beat.

# ---------------------------------------------------------------------------------------------
# Storefront: Cloud Run behind a serverless NEG
# ---------------------------------------------------------------------------------------------

resource "google_cloud_run_v2_service" "storefront" {
  name                = "${var.prefix}-storefront"
  location            = var.region_a
  ingress             = "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER" # only via the load balancer
  deletion_protection = false

  template {
    containers {
      image = "us-docker.pkg.dev/cloudrun/container/hello"
    }
  }
  depends_on = [google_project_service.apis]
}

# Public storefront. If your organization enforces domain-restricted sharing, this binding is refused: see the guide.
resource "google_cloud_run_v2_service_iam_member" "storefront_public" {
  name     = google_cloud_run_v2_service.storefront.name
  location = var.region_a
  role     = "roles/run.invoker"
  member   = "allUsers"
}

# ---------------------------------------------------------------------------------------------
# AI assistant: a Cloud Run function (source in ./assistant), behind a serverless NEG
# ---------------------------------------------------------------------------------------------

resource "google_storage_bucket" "source" {
  name                        = "${var.project_id}-${var.prefix}-src-${random_id.suffix.hex}"
  location                    = var.region_a
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = true
  depends_on                  = [google_project_service.apis]
}

data "archive_file" "assistant" {
  type        = "zip"
  source_dir  = "${path.module}/assistant"
  output_path = "${path.module}/.build/assistant.zip"
}

resource "google_storage_bucket_object" "assistant" {
  name   = "assistant-${data.archive_file.assistant.output_md5}.zip"
  bucket = google_storage_bucket.source.name
  source = data.archive_file.assistant.output_path
}

# Its own build service account, so the build doesn't depend on the default compute account's roles.
resource "google_service_account" "build" {
  account_id   = "${var.prefix}-t102-build"
  display_name = "T1-02 lab: builds the assistant function"
}

resource "google_project_iam_member" "build" {
  for_each = toset(["roles/logging.logWriter", "roles/artifactregistry.writer", "roles/storage.objectViewer"])
  project  = var.project_id
  role     = each.value
  member   = "serviceAccount:${google_service_account.build.email}"
}

resource "google_cloudfunctions2_function" "assistant" {
  name     = "${var.prefix}-assistant"
  location = var.region_a

  build_config {
    runtime         = "python312"
    entry_point     = "assistant"
    service_account = google_service_account.build.id
    source {
      storage_source {
        bucket = google_storage_bucket.source.name
        object = google_storage_bucket_object.assistant.name
      }
    }
  }

  service_config {
    max_instance_count = 3
    available_memory   = "256M"
    ingress_settings   = "ALLOW_INTERNAL_AND_GCLB" # only via the load balancer
  }
  depends_on = [google_project_iam_member.build]
}

resource "google_cloud_run_v2_service_iam_member" "assistant_public" {
  name     = google_cloudfunctions2_function.assistant.name
  location = var.region_a
  role     = "roles/run.invoker"
  member   = "allUsers"
}

resource "google_compute_region_network_endpoint_group" "serverless" {
  for_each              = { storefront = google_cloud_run_v2_service.storefront.name, assistant = google_cloudfunctions2_function.assistant.name }
  name                  = "${var.prefix}-neg-${each.key}"
  region                = var.region_a
  network_endpoint_type = "SERVERLESS"

  cloud_run {
    service = each.value
  }
}

# ---------------------------------------------------------------------------------------------
# "GPU" backends: one VM per region, each in a zonal NEG (GCE_VM_IP_PORT)
# ---------------------------------------------------------------------------------------------

resource "google_compute_instance" "gpu" {
  for_each     = local.zones
  name         = "${var.prefix}-gpu-${each.key}"
  zone         = each.value
  machine_type = var.enable_gpu ? "n1-standard-4" : "e2-small"
  tags         = ["gpu-standin"]

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.gpu[each.key].id # no access_config: no public IP
  }

  # ======================================================================
  # PAID / QUOTA: Compute Engine GPUs (NVIDIA T4)
  # Needed for : the episode's GPU backends. The lesson (capacity and overflow) works the same on CPU.
  # How to get : 1. IAM & Admin > Quotas & System Limits  2. request "GPUs (all regions)" >= 2 and the T4 quota >= 1
  #              in both regions  3. wait for approval   (verified 2026-12-13 against
  #              https://docs.cloud.google.com/compute/docs/gpus/gpu-regions-zones)
  # Cost note  : GPU per-hour pricing, https://cloud.google.com/compute/gpus-pricing
  # Without it : e2-small VMs stand in. max_rate_per_endpoint and overflow behave exactly the same.
  # Turn on    : enable_gpu = true in your tfvars
  # ======================================================================
  dynamic "guest_accelerator" {
    for_each = var.enable_gpu ? [1] : []
    content {
      type  = "nvidia-tesla-t4"
      count = 1
    }
  }

  scheduling {
    on_host_maintenance = var.enable_gpu ? "TERMINATE" : "MIGRATE"
  }

  shielded_instance_config {
    enable_secure_boot = true
  }

  # A tiny HTTP server that says which zone answered. Uses only Debian's own python3: no internet needed.
  metadata_startup_script = <<-EOT
    #!/bin/bash
    ZONE=$(curl -s -H "Metadata-Flavor: Google" http://metadata.google.internal/computeMetadata/v1/instance/zone | awk -F/ '{print $4}')
    cat > /opt/gpu.py <<PY
    import http.server
    class H(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            body = b"Larger model (GPU stand-in) answered from $ZONE\n"
            self.send_response(200); self.send_header("Content-Type", "text/plain"); self.send_header("Cache-Control", "private, no-store")
            self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)
        def log_message(self, *a): pass
    http.server.ThreadingHTTPServer(("", 8080), H).serve_forever()
    PY
    nohup python3 /opt/gpu.py >/dev/null 2>&1 &
  EOT

  depends_on = [google_project_service.apis]
}

resource "google_compute_network_endpoint_group" "gpu" {
  for_each              = local.zones
  name                  = "${var.prefix}-neg-gpu-${each.key}"
  zone                  = each.value
  network               = google_compute_network.vpc.id
  subnetwork            = google_compute_subnetwork.gpu[each.key].id
  network_endpoint_type = "GCE_VM_IP_PORT"
  default_port          = 8080
}

resource "google_compute_network_endpoint" "gpu" {
  for_each               = local.zones
  network_endpoint_group = google_compute_network_endpoint_group.gpu[each.key].name
  zone                   = each.value
  instance               = google_compute_instance.gpu[each.key].name
  ip_address             = google_compute_instance.gpu[each.key].network_interface[0].network_ip
  port                   = 8080
}

# Hybrid NEG (the on-prem inventory API over T1·01's Interconnect) and Private Service Connect NEGs (T1·05) are
# explained in the guide, not built: they need the hybrid link from T1·01.
