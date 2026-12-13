# Act 2: Cloud CDN (the shop window), Media CDN (the broadcast, gated), Service Extensions (the bouncer, gated).
# CDN Interconnect is explain-only: there is nothing to build.

# ---------------------------------------------------------------------------------------------
# Cloud CDN on the product images
# ---------------------------------------------------------------------------------------------

# The image bucket exists from Act 1 (the URL map routes /images/ to it); act = 2 switches Cloud CDN on.
resource "google_storage_bucket" "images" {
  name                        = "${var.project_id}-${var.prefix}-images-${random_id.suffix.hex}"
  location                    = "US"
  uniform_bucket_level_access = true
  force_destroy               = true
  depends_on                  = [google_project_service.apis]
}

# Product photos are public by nature. If your organization enforces public access prevention, this binding is
# refused: see the guide.
resource "google_storage_bucket_iam_member" "images_public" {
  bucket = google_storage_bucket.images.name
  role   = "roles/storage.objectViewer"
  member = "allUsers"
}

resource "google_storage_bucket_object" "hero" {
  name          = "images/hero.svg"
  bucket        = google_storage_bucket.images.name
  content_type  = "image/svg+xml"
  cache_control = "public, max-age=3600"
  content       = <<-SVG
    <svg xmlns="http://www.w3.org/2000/svg" width="640" height="360" viewBox="0 0 640 360">
      <rect width="640" height="360" fill="#0B1F3A"/>
      <text x="320" y="190" font-family="sans-serif" font-size="40" fill="#E6EEF5" text-anchor="middle">Launch-day product photo</text>
    </svg>
  SVG
}

resource "google_compute_backend_bucket" "images" {
  name        = "${var.prefix}-bb-images"
  bucket_name = google_storage_bucket.images.name
  enable_cdn  = local.act2

  # The one setting: the cache mode, chosen per backend. CACHE_ALL_STATIC (the default) caches static content
  # such as images, and never HTML or JSON. FORCE_CACHE_ALL belongs on no per-user backend.
  dynamic "cdn_policy" {
    for_each = local.act2 ? [1] : []
    content {
      cache_mode  = "CACHE_ALL_STATIC"
      default_ttl = 3600
      client_ttl  = 3600
      max_ttl     = 86400
    }
  }
}

# ---------------------------------------------------------------------------------------------
# Service Extensions: an edge extension on the global load balancer
# ---------------------------------------------------------------------------------------------

# Edge extensions run first, on request headers only (never the body), before the URL map and before the Cloud CDN
# cache lookup. Your plugin checks the shopper's signed token and sets x-model-tier, which the URL map routes on.
# You build the plugin image yourself (the guide links Google's plugin samples), then set wasm_plugin_image.
resource "google_network_services_wasm_plugin" "token_check" {
  count           = local.act2 && var.enable_service_extensions ? 1 : 0
  name            = "${var.prefix}-token-check"
  location        = "global"
  main_version_id = "v1"

  versions {
    version_name = "v1"
    image_uri    = var.wasm_plugin_image
  }

  log_config {
    enable        = true
    sample_rate   = 1
    min_log_level = "INFO"
  }

  lifecycle {
    precondition {
      condition     = var.wasm_plugin_image != ""
      error_message = "enable_service_extensions needs wasm_plugin_image: build and push the plugin first (see the guide)."
    }
  }
  depends_on = [google_project_service.apis]
}

resource "google_network_services_lb_edge_extension" "token_check" {
  count                 = local.act2 && var.enable_service_extensions ? 1 : 0
  name                  = "${var.prefix}-edge-token-check"
  location              = "global"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  forwarding_rules      = concat([google_compute_global_forwarding_rule.http.self_link], [for r in google_compute_global_forwarding_rule.https : r.self_link])

  extension_chains {
    name = "assistant"
    match_condition {
      cel_expression = "request.path.startsWith('/assistant')"
    }
    extensions {
      name      = "token-check"
      service   = google_network_services_wasm_plugin.token_check[0].id
      fail_open = false # no valid token, no GPU
    }
  }
}

# ---------------------------------------------------------------------------------------------
# Media CDN: the launch video
# ---------------------------------------------------------------------------------------------

# ======================================================================
# PAID / ENTERPRISE: Media CDN
# Needed for : streaming the launch event and product videos from Google's media edge
# How to get : 1. contact Google Cloud sales or your account team  2. ask for Media CDN access for this project
#              3. wait for the project to be enabled   (verified 2026-12-13 against
#              https://docs.cloud.google.com/media-cdn/docs/overview)
# Cost note  : Media CDN pricing, https://cloud.google.com/media-cdn/pricing
# Without it : Cloud CDN on the image bucket teaches the same caching ideas; read the Media CDN section of the guide.
# Turn on    : enable_media_cdn = true (with act = 2) in your tfvars
# ======================================================================

# The video bucket stays private: origin authentication. Only Media CDN's fill service account can read it.
resource "google_storage_bucket" "video" {
  count                       = local.act2 && var.enable_media_cdn ? 1 : 0
  name                        = "${var.project_id}-${var.prefix}-video-${random_id.suffix.hex}"
  location                    = "US"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = true
}

resource "google_storage_bucket_iam_member" "video_fill" {
  count  = local.act2 && var.enable_media_cdn ? 1 : 0
  bucket = google_storage_bucket.video[0].name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:service-${data.google_project.this.number}@gcp-sa-mediaedgefill.iam.gserviceaccount.com"
}

resource "google_network_services_edge_cache_origin" "video" {
  count          = local.act2 && var.enable_media_cdn ? 1 : 0
  name           = "${var.prefix}-video-origin"
  origin_address = "gs://${google_storage_bucket.video[0].name}"
  depends_on     = [google_storage_bucket_iam_member.video_fill]
}

resource "google_network_services_edge_cache_service" "video" {
  count = local.act2 && var.enable_media_cdn ? 1 : 0
  name  = "${var.prefix}-launch-video"

  routing {
    host_rule {
      hosts        = ["*"]
      path_matcher = "video"
    }
    path_matcher {
      name = "video"
      route_rule {
        priority = 1
        match_rule {
          prefix_match = "/"
        }
        origin = google_network_services_edge_cache_origin.video[0].name
        route_action {
          cdn_policy {
            cache_mode  = "CACHE_ALL_STATIC"
            default_ttl = "3600s"
          }
        }
      }
    }
  }

  log_config {
    enable      = true
    sample_rate = 1
  }
}
