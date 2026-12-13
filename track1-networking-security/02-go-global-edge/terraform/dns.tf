# Cloud DNS: the store's switchboard. A DNSSEC-signed public zone, a weighted cut-over from the old storefront to the
# new load balancer, and a private zone only the VPC can see.

resource "google_dns_managed_zone" "public" {
  name        = "${var.prefix}-public"
  dns_name    = var.dns_name
  description = "T1-02 lab: the store's public zone"
  visibility  = "public"

  # Sign the zone first: then Cloud Domains turns DNSSEC on at registration by default (the Cloud Domains setting).
  dnssec_config {
    state = "on"
  }
  depends_on = [google_project_service.apis]
}

# Weighted round robin: new_weight percent of answers get the new load balancer, the rest keep the old storefront.
# Go 5 -> 25 -> 100 by changing new_weight and re-applying. Keep the TTL short during the cut-over.
resource "google_dns_record_set" "www" {
  managed_zone = google_dns_managed_zone.public.name
  name         = "www.${var.dns_name}"
  type         = "A"
  ttl          = var.dns_ttl

  routing_policy {
    wrr {
      weight  = 100 - var.new_weight
      rrdatas = [var.old_storefront_ip]
    }
    wrr {
      weight  = var.new_weight
      rrdatas = [google_compute_global_address.lb.address]
    }
  }
}

# Private zone: names only the VPC can see. The GPU backends find the inventory API by name, not by a pasted IP.
resource "google_dns_managed_zone" "private" {
  name        = "${var.prefix}-internal"
  dns_name    = "internal.${var.dns_name}"
  description = "T1-02 lab: names only the VPC can see"
  visibility  = "private"

  private_visibility_config {
    networks {
      network_url = google_compute_network.vpc.id
    }
  }
}

resource "google_dns_record_set" "inventory_api" {
  managed_zone = google_dns_managed_zone.private.name
  name         = "inventory-api.internal.${var.dns_name}"
  type         = "A"
  ttl          = 300
  rrdatas      = [var.inventory_api_ip]
}
