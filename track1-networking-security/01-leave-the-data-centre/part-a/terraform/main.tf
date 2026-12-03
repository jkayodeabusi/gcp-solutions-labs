locals {
  org_mode = var.enable_org_resources

  # Where the network lives (host) and where workloads run (service project in org mode).
  host_project     = local.org_mode ? google_project.host[0].project_id : var.project_id
  workload_project = local.org_mode ? google_project.service[0].project_id : var.project_id

  folder_parent = var.parent_folder_id != "" ? "folders/${var.parent_folder_id}" : "organizations/${var.org_id}"

  # Org policies: on the lab folder in org mode (the video sets them on the org node; the lab keeps them off your
  # other projects), or on the project itself in project-only mode.
  policies_on   = local.org_mode || var.enable_org_policies
  policy_parent = local.org_mode ? google_folder.lab[0].name : "projects/${var.project_id}"

  # Secure tags used across projects (Shared VPC) must live at the organization.
  tag_parent = local.org_mode ? "organizations/${var.org_id}" : "projects/${var.project_id}"

  iap_range = "35.235.240.0/20" # Identity-Aware Proxy TCP forwarding (T1·04 badge): admin SSH with no public IP

  subnet_users = compact(concat(var.network_user_members, [var.deployer_member]))
}

resource "random_id" "suffix" {
  byte_length = 2
}

# APIs on the project Infrastructure Manager runs in (org policy and project creation calls are made from here).
resource "google_project_service" "runner" {
  for_each           = toset(["cloudresourcemanager.googleapis.com", "orgpolicy.googleapis.com", "cloudbilling.googleapis.com", "iam.googleapis.com"])
  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

resource "google_project_service" "host" {
  for_each           = toset(["compute.googleapis.com", "iap.googleapis.com"])
  project            = local.host_project
  service            = each.value
  disable_on_destroy = false
}

resource "google_project_service" "workload" {
  for_each           = local.org_mode ? toset(["compute.googleapis.com", "iap.googleapis.com"]) : toset([])
  project            = local.workload_project
  service            = each.value
  disable_on_destroy = false
}
