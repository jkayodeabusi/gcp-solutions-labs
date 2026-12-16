# Fork 5 · OS Login. The site-ops VM (a stage prop) has no external IP. SSH reaches it only through IAP TCP forwarding,
# and the login itself is decided by IAM (OS Login), not by keys copied into metadata.

resource "google_compute_instance" "siteops" {
  name         = "${var.prefix}-siteops"
  machine_type = "e2-micro"
  zone         = var.zone

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
      size  = 10
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.lab.id # no access_config block = no external IP
  }

  shielded_instance_config {
    enable_secure_boot = true
  }

  depends_on = [google_project_service.apis]
}

# THE ONE SETTING: enable-oslogin = TRUE for the whole project. Metadata SSH keys are then ignored on every VM.
# The mini break-it flips it to FALSE and adds a project-wide key: it works on every VM, and outlives the contract.
resource "google_compute_project_metadata_item" "oslogin" {
  key        = "enable-oslogin"
  value      = local.ssh_break ? "FALSE" : "TRUE"
  depends_on = [google_project_service.apis]
}

resource "google_compute_project_metadata_item" "contractor_key" {
  count = local.ssh_break && var.contractor_ssh_public_key != "" ? 1 : 0
  key   = "ssh-keys"
  value = "contractor:${trimspace(var.contractor_ssh_public_key)}"
}

# Who may log in: an IAM role, so leaving the company (or the contract) removes access everywhere at once.
resource "google_project_iam_member" "oslogin" {
  for_each = toset(var.ssh_users)
  project  = var.project_id
  role     = "roles/compute.osLogin"
  member   = each.value
}

resource "google_project_iam_member" "iap_tunnel" {
  for_each = toset(var.ssh_users)
  project  = var.project_id
  role     = "roles/iap.tunnelResourceAccessor"
  member   = each.value
}

# SSH only from IAP's TCP forwarding range.
resource "google_compute_firewall" "iap_ssh" {
  name          = "${var.prefix}-allow-iap-ssh"
  network       = google_compute_network.lab.id
  direction     = "INGRESS"
  source_ranges = ["35.235.240.0/20"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

# Badge (organization policy, home T1·01): require OS Login on this project, so nobody can switch it off with
# metadata. Org resources only; left off during the mini break-it so the break can happen.
resource "google_org_policy_policy" "require_oslogin" {
  count  = local.org && !local.ssh_break ? 1 : 0
  name   = "projects/${var.project_id}/policies/compute.requireOsLogin"
  parent = "projects/${var.project_id}"

  spec {
    rules {
      enforce = "TRUE"
    }
  }

  depends_on = [google_project_service.apis]
}
