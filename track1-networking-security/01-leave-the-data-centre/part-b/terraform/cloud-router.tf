# =============================================================================================
# SERVICE 5 · Cloud Router
# Job      : learns and advertises routes with on-prem over BGP.
# Stops    : static routes going stale and black-holing traffic.
# Hands to : live on-prem routes to the VPC, live cloud routes to on-prem.
# Setting  : VPC dynamic routing mode = GLOBAL (the default is REGIONAL). Set on every VPC in this lab.
# Sources  : https://cloud.google.com/network-connectivity/docs/router/how-to/create-network-set-modes
#            https://docs.cloud.google.com/network-connectivity/docs/router/concepts/advertised-routes
# =============================================================================================

# The transit VPC holds the hybrid links (HA VPN here, Interconnect in production) at the centre of the NCC star.
resource "google_compute_network" "transit" {
  project                 = local.host
  name                    = "${var.prefix}-transit-vpc"
  description             = "T1-01 transit network: hybrid links live here"
  auto_create_subnetworks = false
  routing_mode            = "GLOBAL"
  depends_on              = [google_project_service.host]
}

resource "google_compute_subnetwork" "transit" {
  project                  = local.host
  name                     = "${var.prefix}-transit"
  region                   = var.region
  network                  = google_compute_network.transit.id
  ip_cidr_range            = var.transit_cidr
  private_ip_google_access = true
}

resource "google_compute_router" "transit" {
  project = local.host
  name    = "${var.prefix}-transit-router"
  region  = var.region
  network = google_compute_network.transit.id

  bgp {
    asn = var.transit_asn

    # Custom advertisement: on-prem learns every cloud range it needs (prod, non-prod, transit), and nothing else.
    advertise_mode = "CUSTOM"
    advertised_ip_ranges {
      range       = "10.10.0.0/16"
      description = "production Shared VPC"
    }
    advertised_ip_ranges {
      range       = "10.30.0.0/16"
      description = "non-production VPC"
    }
    advertised_ip_ranges {
      range       = var.transit_cidr
      description = "transit VPC"
    }
  }
}
