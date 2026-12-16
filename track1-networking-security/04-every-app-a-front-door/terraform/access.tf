# Fork 4 · Access Context Manager (and Chrome Enterprise Premium). Access levels are organization resources: they live
# in the organization's access policy. Only built with enable_org_resources = true.

resource "google_access_context_manager_access_level" "countries" {
  count  = local.org ? 1 : 0
  parent = "accessPolicies/${var.access_policy_id}"
  name   = "accessPolicies/${var.access_policy_id}/accessLevels/${var.prefix}_countries"
  title  = "${var.prefix}_countries"

  basic {
    conditions {
      regions = var.allowed_regions
    }
  }

  depends_on = [google_project_service.apis]
}

# THE ONE SETTING (with Chrome Enterprise Premium): the device must report an encrypted disk, a screen lock and be
# company-approved. Endpoint Verification sends those attributes; the access level reads them.
resource "google_access_context_manager_access_level" "trusted_device" {
  count  = local.posture ? 1 : 0
  parent = "accessPolicies/${var.access_policy_id}"
  name   = "accessPolicies/${var.access_policy_id}/accessLevels/${var.prefix}_trusted_device"
  title  = "${var.prefix}_trusted_device"

  basic {
    conditions {
      device_policy {
        require_screen_lock         = true
        require_admin_approval      = true
        allowed_encryption_statuses = ["ENCRYPTED"]
      }
      regions = var.allowed_regions
    }
  }

  depends_on = [google_project_service.apis]
}

locals {
  level_names = concat(
    [for l in google_access_context_manager_access_level.countries : l.name],
    [for l in google_access_context_manager_access_level.trusted_device : l.name],
  )
  # Every listed level must be met.
  access_expression = join(" && ", [for n in local.level_names : "\"${n}\" in request.auth.access_levels"])
}
