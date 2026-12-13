# Cloud Load Balancing: the global external Application Load Balancer. One anycast IP for every continent.
# Global = Premium Tier only (Network Service Tiers): the address below is Premium by design.

resource "google_compute_global_address" "lb" {
  name       = "${var.prefix}-lb-ip"
  depends_on = [google_project_service.apis]
}

resource "google_compute_health_check" "gpu" {
  name = "${var.prefix}-hc-gpu"

  http_health_check {
    port         = 8080
    request_path = "/"
  }
}

# The GPU backends in both regions. The one setting: an honest max rate per endpoint, so overflow to the next-closest
# region starts before shoppers wait. The default waterfall-by-region policy does the overflow.
resource "google_compute_backend_service" "gpu" {
  name                  = "${var.prefix}-be-gpu"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  protocol              = "HTTP"
  health_checks         = [google_compute_health_check.gpu.id]

  dynamic "backend" {
    for_each = local.zones
    content {
      group                 = google_compute_network_endpoint_group.gpu[backend.key].id
      balancing_mode        = "RATE"
      max_rate_per_endpoint = var.max_rate_per_endpoint
      capacity_scaler       = 1
    }
  }

  log_config {
    enable      = true
    sample_rate = 1
  }
}

resource "google_compute_backend_service" "storefront" {
  name                  = "${var.prefix}-be-storefront"
  load_balancing_scheme = "EXTERNAL_MANAGED"

  backend {
    group = google_compute_region_network_endpoint_group.serverless["storefront"].id
  }
}

# The AI assistant. In the fixed solution there is NO Cloud CDN here. break_it (Act 3) turns it on with
# FORCE_CACHE_ALL, which caches every successful response and ignores the origin's "private, no-store".
resource "google_compute_backend_service" "assistant" {
  name                  = "${var.prefix}-be-assistant"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  enable_cdn            = local.leak

  backend {
    group = google_compute_region_network_endpoint_group.serverless["assistant"].id
  }

  dynamic "cdn_policy" {
    for_each = local.leak ? [1] : []
    content {
      cache_mode  = "FORCE_CACHE_ALL" # THE ONE THAT LEAKED. Never on a per-user backend.
      default_ttl = 3600
      client_ttl  = 3600
      max_ttl     = 86400
    }
  }

  # Request logs: httpRequest.cacheHit is how you spot the leak (verify.md).
  log_config {
    enable      = true
    sample_rate = 1
  }
}

# The URL map decides which backend each request goes to (the load balancer's hand-off).
#   /assistant + header x-model-tier: large  -> GPU backends (the larger model; Service Extensions sets that header)
#   /assistant                               -> the assistant (the fast model)
#   /gpu                                     -> GPU backends (to watch overflow)
#   /images/                                 -> the image bucket (Cloud CDN in Act 2)
#   everything else                          -> the storefront
resource "google_compute_url_map" "lb" {
  name            = "${var.prefix}-url-map"
  default_service = google_compute_backend_service.storefront.id

  host_rule {
    hosts        = ["*"]
    path_matcher = "main"
  }

  path_matcher {
    name            = "main"
    default_service = google_compute_backend_service.storefront.id

    route_rules {
      priority = 1
      service  = google_compute_backend_service.gpu.id
      match_rules {
        prefix_match = "/assistant"
        header_matches {
          header_name = "x-model-tier"
          exact_match = "large"
        }
      }
    }

    route_rules {
      priority = 2
      service  = google_compute_backend_service.assistant.id
      match_rules {
        prefix_match = "/assistant"
      }
    }

    route_rules {
      priority = 3
      service  = google_compute_backend_service.gpu.id
      match_rules {
        prefix_match = "/gpu"
      }
    }

    route_rules {
      priority = 4
      service  = google_compute_backend_bucket.images.id
      match_rules {
        prefix_match = "/images/"
      }
    }
  }
}

resource "google_compute_target_http_proxy" "lb" {
  name    = "${var.prefix}-http-proxy"
  url_map = google_compute_url_map.lb.id
}

resource "google_compute_global_forwarding_rule" "http" {
  name                  = "${var.prefix}-fr-http"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  ip_address            = google_compute_global_address.lb.id
  port_range            = "80"
  target                = google_compute_target_http_proxy.lb.id
}

# Optional HTTPS: TLS ends at Google's edge. Needs https_domain pointing at the load balancer's IP first, then the
# Google-managed certificate provisions itself (up to about an hour).
resource "google_compute_managed_ssl_certificate" "lb" {
  count = var.https_domain == "" ? 0 : 1
  name  = "${var.prefix}-cert"

  managed {
    domains = [var.https_domain]
  }
}

resource "google_compute_target_https_proxy" "lb" {
  count            = var.https_domain == "" ? 0 : 1
  name             = "${var.prefix}-https-proxy"
  url_map          = google_compute_url_map.lb.id
  ssl_certificates = [google_compute_managed_ssl_certificate.lb[0].id]
}

resource "google_compute_global_forwarding_rule" "https" {
  count                 = var.https_domain == "" ? 0 : 1
  name                  = "${var.prefix}-fr-https"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  ip_address            = google_compute_global_address.lb.id
  port_range            = "443"
  target                = google_compute_target_https_proxy.lb[0].id
}
