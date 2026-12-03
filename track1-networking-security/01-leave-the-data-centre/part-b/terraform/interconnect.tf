# =============================================================================================
# SERVICE 9 · Cloud Interconnect
# Job      : a private physical link from the distribution centres into Google's network.
# Stops    : training on a trickle: terabytes over the internet.
# Hands to : warehouse history to the GPU subnet, on private addresses the whole way.
# Setting  : the 99.99% topology: 4 connections, 2 metros, 2 edge availability domains each,
#            Cloud Routers in 2 regions, GLOBAL dynamic routing.
# Sources  : https://docs.cloud.google.com/network-connectivity/docs/interconnect/tutorials/dedicated-creating-9999-availability
#            https://docs.cloud.google.com/network-connectivity/docs/interconnect/concepts/partner-overview
#
# In this lab HA VPN (ha-vpn.tf) carries the warehouse traffic instead. Dedicated, Cross-Cloud and Cross-Site
# Interconnect need physical ports in a colocation facility: explain only (see the guide).
# =============================================================================================

# ======================================================================
# PAID / ENTERPRISE: Partner Interconnect (VLAN attachments)
# Needed for : the private link from the distribution centres (one metro, both edge availability domains)
# How to get : 1. Pick a supported service provider in your metro:
#                 https://docs.cloud.google.com/network-connectivity/docs/interconnect/concepts/service-providers
#              2. Apply with enable_partner_interconnect = true; copy the pairing_keys output
#              3. Give both pairing keys to the provider; they provision the connections
#              4. Activate each attachment when the provider says it's ready
#              (verified 2026-12-03 against
#               https://docs.cloud.google.com/network-connectivity/docs/interconnect/how-to/partner/creating-vlan-attachments)
# Cost note  : attachment capacity per hour plus data transfer, and the provider bills separately:
#              https://cloud.google.com/network-connectivity/docs/interconnect/pricing
# Without it : HA VPN between the transit VPC and the on-prem simulation carries the same BGP routes.
#              Delete unused attachments: don't leave them waiting for a provider.
# Turn on    : enable_partner_interconnect = true in terraform.tfvars
# ======================================================================

# Partner Interconnect needs a Cloud Router with Google's ASN, 16550.
resource "google_compute_router" "interconnect" {
  count   = var.enable_partner_interconnect ? 1 : 0
  project = local.host
  name    = "${var.prefix}-interconnect-router"
  region  = var.region
  network = google_compute_network.transit.id

  bgp {
    asn = 16550
  }
}

resource "google_compute_interconnect_attachment" "partner" {
  for_each = var.enable_partner_interconnect ? {
    ead1 = "AVAILABILITY_DOMAIN_1"
    ead2 = "AVAILABILITY_DOMAIN_2"
  } : {}

  project                  = local.host
  name                     = "${var.prefix}-partner-${each.key}"
  region                   = var.region
  type                     = "PARTNER"
  router                   = google_compute_router.interconnect[0].id
  edge_availability_domain = each.value
  mtu                      = 1500
}
