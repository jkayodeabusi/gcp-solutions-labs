# The VPC behind the load balancer. Built plainly here: VPC design is T1·01's lesson.

resource "google_compute_network" "vpc" {
  name                    = "${var.prefix}-vpc"
  auto_create_subnetworks = false
  routing_mode            = "GLOBAL"
  depends_on              = [google_project_service.apis]
}

resource "google_compute_subnetwork" "gpu" {
  for_each                 = { a = var.region_a, b = var.region_b }
  name                     = "${var.prefix}-gpu-${each.key}"
  region                   = each.value
  network                  = google_compute_network.vpc.id
  ip_cidr_range            = each.key == "a" ? "10.10.0.0/24" : "10.11.0.0/24"
  private_ip_google_access = true # T1·01 badge
}

# The load balancer's proxies and health checks reach the GPU stand-ins on 8080.
resource "google_compute_firewall" "allow_lb" {
  name          = "${var.prefix}-allow-lb-to-gpu"
  network       = google_compute_network.vpc.id
  direction     = "INGRESS"
  source_ranges = local.hc_ranges
  target_tags   = ["gpu-standin"]

  allow {
    protocol = "tcp"
    ports    = ["8080"]
  }
}

# Admin SSH through Identity-Aware Proxy, so no VM needs a public IP (used in verify.md for the private zone).
resource "google_compute_firewall" "allow_iap_ssh" {
  name          = "${var.prefix}-allow-iap-ssh"
  network       = google_compute_network.vpc.id
  direction     = "INGRESS"
  source_ranges = [local.iap_range]
  target_tags   = ["gpu-standin"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}
