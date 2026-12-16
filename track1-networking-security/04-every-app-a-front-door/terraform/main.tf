locals {
  act2      = var.act >= 2
  org       = var.enable_org_resources
  posture   = var.enable_org_resources && var.enable_device_posture
  ssh_break = var.break_it_ssh
  all_apis = concat(
    ["run.googleapis.com", "iap.googleapis.com", "compute.googleapis.com", "oslogin.googleapis.com",
    "iam.googleapis.com", "logging.googleapis.com"],
    local.org ? ["accesscontextmanager.googleapis.com", "orgpolicy.googleapis.com"] : [],
    local.act2 ? ["privilegedaccessmanager.googleapis.com", "sts.googleapis.com"] : [],
    local.act2 && var.enable_managed_ad ? ["managedidentities.googleapis.com", "dns.googleapis.com"] : [],
  )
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

# The lab network: one subnet for the site-ops VM (and the Managed AD domain in Act 2). No external IPs anywhere.
resource "google_compute_network" "lab" {
  name                    = "${var.prefix}-net"
  auto_create_subnetworks = false
  depends_on              = [google_project_service.apis]
}

resource "google_compute_subnetwork" "lab" {
  name                     = "${var.prefix}-subnet"
  ip_cidr_range            = "10.40.0.0/24"
  region                   = var.region
  network                  = google_compute_network.lab.id
  private_ip_google_access = true
}
