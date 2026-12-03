# A minimal non-production VPC: an edge spoke in the NCC star, so the lab can prove prod and non-prod
# never reach each other while both reach the warehouses.
# Lab shortcut: it sits in the host project. In production each environment gets its own Shared VPC host project.

resource "google_compute_network" "nonprod" {
  project                 = local.host
  name                    = "${var.prefix}-nonprod-vpc"
  description             = "T1-01 non-production VPC"
  auto_create_subnetworks = false
  routing_mode            = "GLOBAL"
  depends_on              = [google_project_service.host]
}

resource "google_compute_subnetwork" "nonprod" {
  project                  = local.host
  name                     = "${var.prefix}-nonprod"
  region                   = var.region
  network                  = google_compute_network.nonprod.id
  ip_cidr_range            = var.nonprod_cidr
  private_ip_google_access = true
}

# The firewall allows internal traffic in, so a failed ping from prod proves NCC's star (no route), not a rule.
resource "google_compute_firewall" "nonprod_allow_internal" {
  project       = local.host
  name          = "${var.prefix}-nonprod-allow-internal"
  network       = google_compute_network.nonprod.id
  direction     = "INGRESS"
  source_ranges = ["10.0.0.0/8", var.onprem_cidr]

  allow {
    protocol = "icmp"
  }
  allow {
    protocol = "tcp"
    ports    = ["80"]
  }
}

resource "google_compute_firewall" "nonprod_allow_iap" {
  project       = local.host
  name          = "${var.prefix}-nonprod-allow-iap-ssh"
  network       = google_compute_network.nonprod.id
  direction     = "INGRESS"
  source_ranges = [local.iap_range]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

resource "google_compute_instance" "nonprod_probe" {
  count        = var.deploy_test_vms ? 1 : 0
  project      = local.host
  zone         = var.zone
  name         = "nonprod-probe"
  machine_type = "e2-micro"

  boot_disk {
    initialize_params {
      image = data.google_compute_image.debian.self_link
      size  = 10
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.nonprod.self_link
    network_ip = local.nonprod_probe_ip
  }

  shielded_instance_config {
    enable_secure_boot = true
  }

  metadata = {
    enable-oslogin = "TRUE"
  }
}
