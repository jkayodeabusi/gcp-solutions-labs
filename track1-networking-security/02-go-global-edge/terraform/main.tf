locals {
  act2 = var.act >= 2
  leak = var.break_it # Act 3: CDN with FORCE_CACHE_ALL on the assistant

  hc_ranges = ["130.211.0.0/22", "35.191.0.0/16"] # Google Front Ends and health checks
  iap_range = "35.235.240.0/20"                   # Identity-Aware Proxy TCP forwarding (T1·04 badge): SSH with no public IP

  zones = { a = var.zone_a, b = var.zone_b }
}

resource "random_id" "suffix" {
  byte_length = 2
}

resource "google_project_service" "apis" {
  for_each = toset([
    "compute.googleapis.com", "dns.googleapis.com", "run.googleapis.com", "cloudfunctions.googleapis.com",
    "cloudbuild.googleapis.com", "artifactregistry.googleapis.com", "storage.googleapis.com", "iap.googleapis.com",
    "networkservices.googleapis.com", "certificatemanager.googleapis.com", "logging.googleapis.com",
  ])
  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

data "google_project" "this" {
  project_id = var.project_id
}
