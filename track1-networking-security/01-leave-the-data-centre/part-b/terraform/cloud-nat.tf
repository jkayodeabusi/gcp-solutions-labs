# =============================================================================================
# SERVICE 6 · Cloud NAT
# Job      : outbound-only internet for the apps that need it, with no NAT VMs.
# Stops    : the "public IP just for updates" request.
# Hands to : a short, stable list of NAT IPs, for the carrier's allow-list.
# Setting  : serve a LIST of subnets (integration only), never all subnets.
# Watch out: NAT on a subnet switches Private Google Access on for it, and you can't turn that off while NAT
#            serves it. That is how dev "worked" in the episode's incident.
# Sources  : https://docs.cloud.google.com/nat/docs/overview
#            https://docs.cloud.google.com/nat/docs/nat-product-interactions
# =============================================================================================

resource "google_compute_router" "prod_nat" {
  project = local.host
  name    = "${var.prefix}-prod-nat-router"
  region  = var.region
  network = data.google_compute_network.prod.id
}

# Reserved addresses (manual allocation), so the carrier allow-lists two IPs that never change.
resource "google_compute_address" "nat" {
  count        = var.nat_ip_count
  project      = local.host
  name         = "${var.prefix}-carrier-nat-${count.index}"
  region       = var.region
  address_type = "EXTERNAL"
}

resource "google_compute_router_nat" "carrier" {
  project = local.host
  name    = "${var.prefix}-carrier-nat"
  router  = google_compute_router.prod_nat.name
  region  = var.region

  nat_ip_allocate_option = "MANUAL_ONLY"
  nat_ips                = google_compute_address.nat[*].self_link

  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"
  subnetwork {
    name                    = data.google_compute_subnetwork.integration.self_link
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }

  log_config {
    enable = true
    filter = "ALL"
  }
}
