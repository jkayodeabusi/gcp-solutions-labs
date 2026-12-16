# ---------------------------------------------------------------------------------------------
# Fork 3 · Workforce Identity Federation (Act 2, org resources)
# Subcontractors sign in with their own firm's identity provider. Nothing is synced: Google Cloud trusts the provider,
# and the attribute condition says which of its people count.
# ---------------------------------------------------------------------------------------------
resource "google_iam_workforce_pool" "subcontractors" {
  count             = local.act2 && local.org ? 1 : 0
  workforce_pool_id = "${var.prefix}-subcontractors"
  parent            = "organizations/${var.org_id}"
  location          = "global"
  display_name      = "Subcontractors (T1-04 lab)"
  session_duration  = "3600s"
  depends_on        = [google_project_service.apis]
}

resource "google_iam_workforce_pool_provider" "subcontractor_idp" {
  count             = local.act2 && local.org && var.subcontractor_issuer_uri != "" ? 1 : 0
  workforce_pool_id = google_iam_workforce_pool.subcontractors[0].workforce_pool_id
  location          = "global"
  provider_id       = "${var.prefix}-firm-oidc"
  display_name      = "Subcontractor firm (OIDC)"

  attribute_mapping = {
    "google.subject" = "assertion.sub"
    "google.groups"  = "assertion.groups"
  }

  # THE ONE SETTING: only the firm's site crew may use this pool, not everyone in its directory.
  attribute_condition = "'${var.subcontractor_group}' in assertion.groups"

  oidc {
    issuer_uri = var.subcontractor_issuer_uri
    client_id  = var.subcontractor_client_id
    web_sso_config {
      response_type             = "ID_TOKEN"
      assertion_claims_behavior = "ONLY_ID_TOKEN_CLAIMS"
    }
  }
}

# The site crew group may open the invoice app through IAP (with the same access level as staff).
resource "google_iap_web_cloud_run_service_iam_member" "subcontractors" {
  count                  = local.act2 && local.org ? 1 : 0
  project                = var.project_id
  location               = var.region
  cloud_run_service_name = google_cloud_run_v2_service.invoices.name
  role                   = "roles/iap.httpsResourceAccessor"
  member                 = "principalSet://iam.googleapis.com/locations/global/workforcePools/${google_iam_workforce_pool.subcontractors[0].workforce_pool_id}/group/${var.subcontractor_group}"

  condition {
    title       = "site-access-level"
    description = "Only from the access level(s) built in access.tf"
    expression  = local.access_expression
  }
}

# ---------------------------------------------------------------------------------------------
# Fork 6 · Privileged Access Manager (Act 2)
# Nobody holds Cloud Run Admin on the invoice app. An engineer asks for it, a lead approves, and it expires on its own:
# the crane key signed out for one lift. Every request, approval and grant is audit-logged.
# ---------------------------------------------------------------------------------------------
resource "google_privileged_access_manager_entitlement" "fix_invoices" {
  count                = local.act2 && length(var.pam_requesters) > 0 ? 1 : 0
  entitlement_id       = "${var.prefix}-fix-invoice-app"
  location             = "global"
  parent               = "projects/${var.project_id}"
  max_request_duration = var.pam_max_duration # THE ONE SETTING: short, and with an approver

  requester_justification_config {
    unstructured {}
  }

  eligible_users {
    principals = var.pam_requesters
  }

  privileged_access {
    gcp_iam_access {
      resource      = "//cloudresourcemanager.googleapis.com/projects/${var.project_id}"
      resource_type = "cloudresourcemanager.googleapis.com/Project"
      role_bindings {
        role = "roles/run.admin"
      }
    }
  }

  dynamic "approval_workflow" {
    for_each = length(var.pam_approvers) > 0 ? [1] : []
    content {
      manual_approvals {
        require_approver_justification = true
        steps {
          approvals_needed = 1
          approvers {
            principals = var.pam_approvers
          }
        }
      }
    }
  }

  depends_on = [google_project_service.apis]
}

# ---------------------------------------------------------------------------------------------
# Fork 5 · Managed Microsoft AD (Act 2, PAID: see the banner in variables.tf)
# ---------------------------------------------------------------------------------------------
resource "google_active_directory_domain" "site" {
  count               = local.act2 && var.enable_managed_ad ? 1 : 0
  domain_name         = var.ad_domain_name
  locations           = [var.region]
  reserved_ip_range   = var.ad_reserved_range
  authorized_networks = [google_compute_network.lab.id]
  deletion_protection = false
  depends_on          = [google_project_service.apis]
}
