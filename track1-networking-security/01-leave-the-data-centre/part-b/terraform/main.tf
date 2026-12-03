locals {
  org_mode         = var.enable_org_resources
  host             = var.host_project_id
  workload         = var.workload_project_id != "" ? var.workload_project_id : var.host_project_id
  shared_vpc       = local.workload != local.host
  tag_parent       = local.org_mode ? "organizations/${var.org_id}" : "projects/${var.host_project_id}"
  iap_range        = "35.235.240.0/20"
  onprem_server_ip = cidrhost(var.onprem_cidr, 10) # 192.168.10.10: the warehouse history server
  nonprod_probe_ip = cidrhost(var.nonprod_cidr, 10)
  subnet_users     = compact(concat(var.network_user_members, [var.deployer_member]))
}

# --- What Part A built -------------------------------------------------------------------------------------

data "google_compute_network" "prod" {
  project = local.host
  name    = "${var.prefix}-prod-vpc"
}

data "google_compute_subnetwork" "integration" {
  project = local.host
  region  = var.region
  name    = "${var.prefix}-integration"
}

data "google_tags_tag_key" "role" {
  parent     = local.tag_parent
  short_name = "${var.prefix}-t101-role"
}

data "google_tags_tag_value" "gpu" {
  parent     = data.google_tags_tag_key.role.name
  short_name = "gpu-training"
}

data "google_project" "workload" {
  project_id = local.workload
}

data "google_compute_image" "debian" {
  family  = "debian-12"
  project = "debian-cloud"
}

# --- APIs --------------------------------------------------------------------------------------------------

resource "google_project_service" "host" {
  for_each           = toset(["compute.googleapis.com", "networkconnectivity.googleapis.com"])
  project            = local.host
  service            = each.value
  disable_on_destroy = false
}

resource "google_project_service" "workload" {
  for_each           = toset(["compute.googleapis.com", "run.googleapis.com", "storage.googleapis.com", "iam.googleapis.com"])
  project            = local.workload
  service            = each.value
  disable_on_destroy = false
}
