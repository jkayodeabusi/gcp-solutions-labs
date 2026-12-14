# Certificate Manager: the wax seal. A Google-managed certificate with DNS authorization, so it's issued before any
# traffic moves (one CNAME in your zone), then put in a certificate map that the HTTPS proxy uses.
# Only built when var.domain is set.

resource "google_certificate_manager_dns_authorization" "store" {
  count      = local.https ? 1 : 0
  name       = "${var.prefix}-dnsauth"
  domain     = var.domain
  depends_on = [google_project_service.apis]
}

resource "google_certificate_manager_certificate" "store" {
  count = local.https ? 1 : 0
  name  = "${var.prefix}-cert"

  managed {
    domains            = [var.domain]
    dns_authorizations = [google_certificate_manager_dns_authorization.store[0].id]
  }
}

resource "google_certificate_manager_certificate_map" "store" {
  count      = local.https ? 1 : 0
  name       = "${var.prefix}-certmap"
  depends_on = [google_project_service.apis]
}

# One entry per hostname. A wildcard needs two entries: example.com and *.example.com.
resource "google_certificate_manager_certificate_map_entry" "store" {
  count        = local.https ? 1 : 0
  name         = "${var.prefix}-certmap-entry"
  map          = google_certificate_manager_certificate_map.store[0].name
  hostname     = var.domain
  certificates = [google_certificate_manager_certificate.store[0].id]
}
