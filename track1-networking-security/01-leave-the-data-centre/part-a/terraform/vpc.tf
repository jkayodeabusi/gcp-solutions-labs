# =============================================================================================
# SERVICE 3 · VPC & Shared VPC
# Job      : one planned network for forty teams, owned by the network team.
# Stops    : address sprawl and overlapping ranges that break the day on-prem connects.
# Hands to : private addresses from one plan. The firewall gets one place to write rules.
# Setting  : Compute Network User on the subnet, not on the host project.
# Sources  : https://docs.cloud.google.com/vpc/docs/shared-vpc
#            https://docs.cloud.google.com/vpc/docs/provisioning-shared-vpc
# =============================================================================================

resource "google_compute_network" "prod" {
  project                 = local.host_project
  name                    = "${var.prefix}-prod-vpc"
  description             = "T1-01 production Shared VPC"
  auto_create_subnetworks = false

  # Part B's Cloud Router beat: GLOBAL so a route learned in one region is used in every region (default REGIONAL).
  routing_mode = "GLOBAL"

  # Keep the default route. Private Google Access (Part B) uses it to reach Google APIs on the default domains.
  delete_default_routes_on_create = false

  depends_on = [google_project_service.host]
}

resource "google_compute_subnetwork" "apps" {
  project                  = local.host_project
  name                     = "${var.prefix}-apps"
  region                   = var.region
  network                  = google_compute_network.prod.id
  ip_cidr_range            = var.apps_cidr
  private_ip_google_access = true # explicit, on every subnet with no public IPs
}

resource "google_compute_subnetwork" "integration" {
  project                  = local.host_project
  name                     = "${var.prefix}-integration"
  region                   = var.region
  network                  = google_compute_network.prod.id
  ip_cidr_range            = var.integration_cidr
  private_ip_google_access = var.integration_private_google_access

  log_config {
    aggregation_interval = "INTERVAL_5_SEC"
    flow_sampling        = 0.5
    metadata             = "INCLUDE_ALL_METADATA"
  }
}

# --- Shared VPC (org mode): the host owns the network, the prod workload project attaches to it ---------------

resource "google_compute_shared_vpc_host_project" "host" {
  count      = local.org_mode ? 1 : 0
  project    = local.host_project
  depends_on = [google_project_service.host]
}

resource "google_compute_shared_vpc_service_project" "prod" {
  count           = local.org_mode ? 1 : 0
  host_project    = google_compute_shared_vpc_host_project.host[0].project
  service_project = local.workload_project
  depends_on      = [google_project_service.workload]
}

# The setting: Network User per subnet. A grant on the host project would cover every current and future subnet.
resource "google_compute_subnetwork_iam_member" "network_user" {
  for_each = {
    for pair in setproduct(["apps", "integration"], local.subnet_users) : "${pair[0]}|${pair[1]}" => pair
  }
  project    = local.host_project
  region     = var.region
  subnetwork = each.value[0] == "apps" ? google_compute_subnetwork.apps.name : google_compute_subnetwork.integration.name
  role       = "roles/compute.networkUser"
  member     = each.value[1]
}
