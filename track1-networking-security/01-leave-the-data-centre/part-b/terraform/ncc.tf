# =============================================================================================
# SERVICE 11 · Network Connectivity Center
# Job      : one hub that joins the VPCs and the hybrid links.
# Stops    : a peering mesh nobody can draw, and prod reaching non-prod.
# Hands to : one shared route table. Every VPC reaches the warehouses.
# Setting  : STAR topology, chosen once at hub creation (it can't be changed later).
#            Centre: transit VPC + hybrid links. Edge: prod, non-prod. Edge spokes reach only the centre.
# Sources  : https://docs.cloud.google.com/network-connectivity/docs/network-connectivity-center/concepts/connectivity-topologies
#            https://docs.cloud.google.com/network-connectivity/docs/network-connectivity-center/concepts/vpc-spokes-overview
# Cost note: spoke and data processing charges: https://cloud.google.com/network-connectivity/docs/network-connectivity-center/pricing
# =============================================================================================

resource "google_network_connectivity_hub" "lab" {
  project         = local.host
  name            = "${var.prefix}-hub"
  description     = "T1-01 hub: star topology"
  preset_topology = "STAR"
  depends_on      = [google_project_service.host]
}

locals {
  group_center = "${google_network_connectivity_hub.lab.id}/groups/center"
  group_edge   = "${google_network_connectivity_hub.lab.id}/groups/edge"
}

resource "google_network_connectivity_spoke" "prod" {
  project  = local.host
  name     = "${var.prefix}-prod"
  location = "global"
  hub      = google_network_connectivity_hub.lab.id
  group    = local.group_edge

  linked_vpc_network {
    uri = data.google_compute_network.prod.self_link
  }

  # Subnets are created before the spoke so their routes are exported from the start.
  depends_on = [google_compute_subnetwork.gpu, google_compute_subnetwork.serverless]
}

resource "google_network_connectivity_spoke" "nonprod" {
  project  = local.host
  name     = "${var.prefix}-nonprod"
  location = "global"
  hub      = google_network_connectivity_hub.lab.id
  group    = local.group_edge

  linked_vpc_network {
    uri = google_compute_network.nonprod.self_link
  }

  depends_on = [google_compute_subnetwork.nonprod]
}

resource "google_network_connectivity_spoke" "transit" {
  project  = local.host
  name     = "${var.prefix}-transit"
  location = "global"
  hub      = google_network_connectivity_hub.lab.id
  group    = local.group_center

  linked_vpc_network {
    uri = google_compute_network.transit.self_link
  }

  depends_on = [google_compute_subnetwork.transit]
}

# Hybrid spoke: the HA VPN tunnels. No site-to-site transfer, so it may sit in either group; it goes in the centre.
resource "google_network_connectivity_spoke" "onprem_vpn" {
  project  = local.host
  name     = "${var.prefix}-onprem-vpn"
  location = var.region
  hub      = google_network_connectivity_hub.lab.id
  group    = local.group_center

  linked_vpn_tunnels {
    uris                       = google_compute_vpn_tunnel.transit[*].self_link
    site_to_site_data_transfer = false
    include_import_ranges      = ["ALL_IPV4_RANGES"]
  }

  depends_on = [google_compute_router_peer.transit]
}
