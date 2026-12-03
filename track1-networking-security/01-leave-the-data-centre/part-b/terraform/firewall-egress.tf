# Act 1's allow-list, extended for Act 2: only the dispatch API (Cloud Run, network tag "dispatch") and the
# training VMs may reach the warehouses. Everything else on the production VPC is denied, and the deny is logged.
# Cloud Run's Direct VPC egress uses network tags, so these are VPC firewall rules (evaluated before the
# network firewall policy from Part A). Treat the right to deploy Cloud Run as part of your firewall.

resource "google_compute_firewall" "allow_to_warehouses" {
  project            = local.host
  name               = "${var.prefix}-allow-to-warehouses"
  network            = data.google_compute_network.prod.id
  direction          = "EGRESS"
  priority           = 1000
  target_tags        = ["dispatch", "gpu-training"]
  destination_ranges = [var.onprem_cidr]

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }
  allow {
    protocol = "icmp"
  }
}

resource "google_compute_firewall" "deny_to_warehouses" {
  project            = local.host
  name               = "${var.prefix}-deny-to-warehouses"
  network            = data.google_compute_network.prod.id
  direction          = "EGRESS"
  priority           = 1100
  destination_ranges = [var.onprem_cidr]

  deny {
    protocol = "all"
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}
