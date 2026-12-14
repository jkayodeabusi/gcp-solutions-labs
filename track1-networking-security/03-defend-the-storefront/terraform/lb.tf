# Cloud Load Balancing (T1·02 badge, a stage prop here): the global external Application Load Balancer is the gate line.
# Cloud Armor attaches to its backend service, so every request is judged at Google's edge before it reaches the store.

resource "google_compute_global_address" "lb" {
  name       = "${var.prefix}-lb-ip"
  depends_on = [google_project_service.apis]
}

resource "google_compute_backend_service" "storefront" {
  name                  = "${var.prefix}-be-storefront"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  security_policy       = google_compute_security_policy.edge.id # the shield at the door

  backend {
    group = google_compute_region_network_endpoint_group.storefront.id
  }

  # Request logs carry Cloud Armor's verdict (jsonPayload.enforcedSecurityPolicy) and the preview verdicts.
  log_config {
    enable      = true
    sample_rate = 1
  }
}

resource "google_compute_url_map" "store" {
  name            = "${var.prefix}-urlmap"
  default_service = google_compute_backend_service.storefront.id
}

# Plain HTTP on the IP, so the lab works without a domain. With a domain, HTTPS is added below.
resource "google_compute_target_http_proxy" "store" {
  name    = "${var.prefix}-http-proxy"
  url_map = google_compute_url_map.store.id
}

resource "google_compute_global_forwarding_rule" "http" {
  name                  = "${var.prefix}-fr-http"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  ip_address            = google_compute_global_address.lb.id
  port_range            = "80"
  target                = google_compute_target_http_proxy.store.id
}

# HTTPS: TLS ends at the load balancer with Certificate Manager's certificate (the wax seal), so Cloud Armor can read
# the request. The proxy takes a certificate map, not a certificate list.
resource "google_compute_target_https_proxy" "store" {
  count           = local.https ? 1 : 0
  name            = "${var.prefix}-https-proxy"
  url_map         = google_compute_url_map.store.id
  certificate_map = "//certificatemanager.googleapis.com/${google_certificate_manager_certificate_map.store[0].id}"
}

resource "google_compute_global_forwarding_rule" "https" {
  count                 = local.https ? 1 : 0
  name                  = "${var.prefix}-fr-https"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  ip_address            = google_compute_global_address.lb.id
  port_range            = "443"
  target                = google_compute_target_https_proxy.store[0].id
}
