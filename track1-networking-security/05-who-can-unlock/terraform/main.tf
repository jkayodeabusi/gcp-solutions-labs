locals {
  act2 = var.act >= 2
  all_apis = concat(
    ["container.googleapis.com", "compute.googleapis.com", "gkehub.googleapis.com", "pubsub.googleapis.com",
    "iam.googleapis.com", "logging.googleapis.com", "iap.googleapis.com"],
    var.enable_service_mesh ? ["mesh.googleapis.com", "meshconfig.googleapis.com"] : [],
    var.enable_cas ? ["privateca.googleapis.com"] : [],
    local.act2 ? ["servicedirectory.googleapis.com", "dns.googleapis.com"] : [],
  )
  accept = length(var.partner_project_accept) > 0 ? var.partner_project_accept : [var.project_id]
}

resource "google_project_service" "apis" {
  for_each           = toset(local.all_apis)
  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

data "google_project" "this" {
  project_id = var.project_id
}

# The platform network: one subnet for the cluster, with ranges for pods and services.
resource "google_compute_network" "platform" {
  name                    = "${var.prefix}-platform"
  auto_create_subnetworks = false
  depends_on              = [google_project_service.apis]
}

resource "google_compute_subnetwork" "cluster" {
  name                     = "${var.prefix}-cluster"
  ip_cidr_range            = "10.50.0.0/20"
  region                   = var.region
  network                  = google_compute_network.platform.id
  private_ip_google_access = true

  secondary_ip_range {
    range_name    = "pods"
    ip_cidr_range = "10.60.0.0/14"
  }
  secondary_ip_range {
    range_name    = "services"
    ip_cidr_range = "10.64.0.0/20"
  }
}
