# =============================================================================================
# SERVICE 1 · Resource Manager
# Job      : gives every team a place to live, inside one tree the company controls.
# Stops    : shadow projects (personal accounts, no parent, no guardrails).
# Hands to : a tree. Org Policy and IAM attach to its nodes and flow down.
# Setting  : grant roles on folders, keep the org node almost empty.
# Org mode only. In project-only mode there is no tree: the guide shows it in the console instead.
# =============================================================================================

resource "google_folder" "lab" {
  count               = local.org_mode ? 1 : 0
  display_name        = "${var.prefix}-t1-01-lab"
  parent              = local.folder_parent
  deletion_protection = false

  lifecycle {
    precondition {
      # org_id is needed even with parent_folder_id: the Shared VPC secure tags are created at the organization.
      condition     = var.org_id != "" && var.billing_account != ""
      error_message = "enable_org_resources = true needs org_id and billing_account."
    }
  }
}

resource "google_folder" "env" {
  for_each            = local.org_mode ? toset(["shared", "prod", "nonprod"]) : toset([])
  display_name        = each.value
  parent              = google_folder.lab[0].name
  deletion_protection = false
}

# The setting: roles go on the folder, and every project under it inherits them.
resource "google_folder_iam_member" "prod_admins" {
  for_each = local.org_mode ? toset(var.prod_folder_admins) : toset([])
  folder   = google_folder.env["prod"].name
  role     = "roles/compute.instanceAdmin.v1"
  member   = each.value
}

# Projects are created only after the org policies have propagated, so skipDefaultNetworkCreation applies to them.
resource "google_project" "host" {
  count           = local.org_mode ? 1 : 0
  name            = "${var.prefix} network host"
  project_id      = "${var.prefix}-net-host-${random_id.suffix.hex}"
  folder_id       = google_folder.env["shared"].folder_id
  billing_account = var.billing_account
  deletion_policy = "DELETE"
  depends_on      = [time_sleep.policy_propagation]
}

resource "google_project" "service" {
  count           = local.org_mode ? 1 : 0
  name            = "${var.prefix} prod workloads"
  project_id      = "${var.prefix}-prod-wl-${random_id.suffix.hex}"
  folder_id       = google_folder.env["prod"].folder_id
  billing_account = var.billing_account
  deletion_policy = "DELETE"
  depends_on      = [time_sleep.policy_propagation]
}
