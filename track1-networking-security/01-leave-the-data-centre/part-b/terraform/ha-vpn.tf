# =============================================================================================
# SERVICE 10 · Cloud VPN (HA VPN)   (also the stand-in for Cloud Interconnect in this lab)
# Job      : encrypted IPsec tunnels for the depots that don't justify a circuit.
# Stops    : paying for a circuit at a depot that moves a few gigabytes a day.
# Hands to : each depot's routes to the VPC over BGP, like the big sites.
# Setting  : two tunnels, one per interface, every time. A single tunnel has no SLA.
# Sources  : https://docs.cloud.google.com/network-connectivity/docs/vpn/concepts/topologies
#            https://docs.cloud.google.com/network-connectivity/docs/how-to/choose-product
#
# "On-prem" is simulated by a second VPC with its own HA VPN gateway and Cloud Router (GCP-to-GCP HA VPN).
# Cost note: every tunnel is billed per hour, on both sides. https://cloud.google.com/network-connectivity/docs/vpn/pricing
# =============================================================================================

# --- The simulated on-prem warehouse network ---------------------------------------------------------------

resource "google_compute_network" "onprem" {
  project                 = local.host
  name                    = "${var.prefix}-onprem-sim-vpc"
  description             = "T1-01 simulated on-prem warehouse network (stands in for the data centre)"
  auto_create_subnetworks = false
  routing_mode            = "GLOBAL"
  depends_on              = [google_project_service.host]
}

resource "google_compute_subnetwork" "onprem" {
  project                  = local.host
  name                     = "${var.prefix}-onprem-sim"
  region                   = var.region
  network                  = google_compute_network.onprem.id
  ip_cidr_range            = var.onprem_cidr
  private_ip_google_access = true
}

resource "google_compute_router" "onprem" {
  project = local.host
  name    = "${var.prefix}-onprem-sim-router"
  region  = var.region
  network = google_compute_network.onprem.id

  bgp {
    asn = var.onprem_asn # advertises its own subnet (default mode)
  }
}

# --- Gateways: two interfaces each, each with its own external IP ------------------------------------------

resource "google_compute_ha_vpn_gateway" "transit" {
  project = local.host
  name    = "${var.prefix}-transit-havpn"
  region  = var.region
  network = google_compute_network.transit.id
}

resource "google_compute_ha_vpn_gateway" "onprem" {
  project = local.host
  name    = "${var.prefix}-onprem-sim-havpn"
  region  = var.region
  network = google_compute_network.onprem.id
}

# Kept in Terraform state: treat the state as secret (Infrastructure Manager stores it for you).
resource "random_password" "vpn" {
  length  = 32
  special = false
}

# --- Tunnels: tunnel i joins interface i on both sides --------------------------------------------------------

resource "google_compute_vpn_tunnel" "transit" {
  count                 = var.vpn_tunnels
  project               = local.host
  name                  = "${var.prefix}-transit-to-onprem-${count.index}"
  region                = var.region
  vpn_gateway           = google_compute_ha_vpn_gateway.transit.id
  vpn_gateway_interface = count.index
  peer_gcp_gateway      = google_compute_ha_vpn_gateway.onprem.id
  shared_secret         = random_password.vpn.result
  router                = google_compute_router.transit.id
  ike_version           = 2
}

resource "google_compute_vpn_tunnel" "onprem" {
  count                 = var.vpn_tunnels
  project               = local.host
  name                  = "${var.prefix}-onprem-to-transit-${count.index}"
  region                = var.region
  vpn_gateway           = google_compute_ha_vpn_gateway.onprem.id
  vpn_gateway_interface = count.index
  peer_gcp_gateway      = google_compute_ha_vpn_gateway.transit.id
  shared_secret         = random_password.vpn.result
  router                = google_compute_router.onprem.id
  ike_version           = 2
}

# --- BGP sessions over each tunnel (169.254.i.0/30 link-local) -----------------------------------------------

resource "google_compute_router_interface" "transit" {
  count      = var.vpn_tunnels
  project    = local.host
  name       = "if-tunnel-${count.index}"
  router     = google_compute_router.transit.name
  region     = var.region
  ip_range   = "169.254.${count.index}.1/30"
  vpn_tunnel = google_compute_vpn_tunnel.transit[count.index].name
}

resource "google_compute_router_peer" "transit" {
  count                     = var.vpn_tunnels
  project                   = local.host
  name                      = "onprem-peer-${count.index}"
  router                    = google_compute_router.transit.name
  region                    = var.region
  interface                 = google_compute_router_interface.transit[count.index].name
  peer_ip_address           = "169.254.${count.index}.2"
  peer_asn                  = var.onprem_asn
  advertised_route_priority = 100
}

resource "google_compute_router_interface" "onprem" {
  count      = var.vpn_tunnels
  project    = local.host
  name       = "if-tunnel-${count.index}"
  router     = google_compute_router.onprem.name
  region     = var.region
  ip_range   = "169.254.${count.index}.2/30"
  vpn_tunnel = google_compute_vpn_tunnel.onprem[count.index].name
}

resource "google_compute_router_peer" "onprem" {
  count                     = var.vpn_tunnels
  project                   = local.host
  name                      = "transit-peer-${count.index}"
  router                    = google_compute_router.onprem.name
  region                    = var.region
  interface                 = google_compute_router_interface.onprem[count.index].name
  peer_ip_address           = "169.254.${count.index}.1"
  peer_asn                  = var.transit_asn
  advertised_route_priority = 100

  # Mini break-it: the on-prem router reboots for a firmware update, and its session on interface 0 goes down.
  # With two tunnels, traffic moves to tunnel 1. With one, the site is cut off.
  enable = !(var.simulate_onprem_router_reboot && count.index == 0)
}

# --- The warehouse history server the training job and the dispatch API call -------------------------------

resource "google_compute_instance" "onprem_server" {
  count        = var.deploy_test_vms ? 1 : 0
  project      = local.host
  zone         = var.zone
  name         = "warehouse-history"
  machine_type = "e2-micro"

  boot_disk {
    initialize_params {
      image = data.google_compute_image.debian.self_link
      size  = 10
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.onprem.self_link
    network_ip = local.onprem_server_ip
  }

  shielded_instance_config {
    enable_secure_boot = true
  }

  metadata = {
    enable-oslogin = "TRUE"
  }

  metadata_startup_script = <<-EOT
    #!/bin/bash
    mkdir -p /srv/warehouse
    printf 'site,date,pallets_out\nDC-North,2026-11-02,412\nDC-South,2026-11-02,388\n' > /srv/warehouse/history.csv
    cd /srv/warehouse && nohup python3 -m http.server 80 >/var/log/warehouse-http.log 2>&1 &
  EOT
}

resource "google_compute_firewall" "onprem_allow_cloud" {
  project       = local.host
  name          = "${var.prefix}-onprem-allow-cloud"
  network       = google_compute_network.onprem.id
  direction     = "INGRESS"
  source_ranges = ["10.0.0.0/8"]

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }
  allow {
    protocol = "icmp"
  }
}

resource "google_compute_firewall" "onprem_allow_iap" {
  project       = local.host
  name          = "${var.prefix}-onprem-allow-iap-ssh"
  network       = google_compute_network.onprem.id
  direction     = "INGRESS"
  source_ranges = [local.iap_range]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}
