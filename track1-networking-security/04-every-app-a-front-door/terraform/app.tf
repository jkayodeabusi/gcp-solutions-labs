# Fork 1 · Identity-Aware Proxy. The invoice-approval app (a stand-in: Google's sample container) on Cloud Run, with IAP
# turned on directly on the service: no load balancer. IAP checks who you are, and the access level, on every request
# before the app loads. Cloud Run itself is a stage prop.

resource "google_cloud_run_v2_service" "invoices" {
  name                = "${var.prefix}-invoices"
  location            = var.region
  deletion_protection = false
  ingress             = "INGRESS_TRAFFIC_ALL" # reachable from anywhere, but every request meets IAP first

  # THE ONE SETTING: IAP on the Cloud Run service itself (GA 13 March 2026). It covers the default run.app URL too.
  iap_enabled = true

  template {
    containers {
      image = "us-docker.pkg.dev/cloudrun/container/hello"
    }
    scaling {
      max_instance_count = 2
    }
  }

  depends_on = [google_project_service.apis]
}

# IAP's own service agent calls the app after it lets a request through, so it (and only it) gets Cloud Run Invoker.
resource "google_project_service_identity" "iap" {
  provider   = google-beta
  project    = var.project_id
  service    = "iap.googleapis.com"
  depends_on = [google_project_service.apis]
}

resource "google_cloud_run_v2_service_iam_member" "iap_invoker" {
  name     = google_cloud_run_v2_service.invoices.name
  location = var.region
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_project_service_identity.iap.email}"
}

# Who may open the app: IAP-secured Web App User. With org resources on, the binding also demands the access level(s):
# the right person, from the right place (and, with device posture, on a trusted laptop).
resource "google_iap_web_cloud_run_service_iam_member" "users" {
  for_each               = toset(var.app_users)
  project                = var.project_id
  location               = var.region
  cloud_run_service_name = google_cloud_run_v2_service.invoices.name
  role                   = "roles/iap.httpsResourceAccessor"
  member                 = each.value

  dynamic "condition" {
    for_each = local.org ? [1] : []
    content {
      title       = "site-access-level"
      description = "Only from the access level(s) built in access.tf"
      expression  = local.access_expression
    }
  }
}

# ---------------------------------------------------------------------------------------------
# Act 3 · BREAK IT: the app that skipped the front door
# A second copy of the invoice app, deployed the way the AI-built one was: public access, no IAP. Anyone with the
# link (or an agent that finds it in a stolen mailbox) gets straight in. Set break_it back to false to remove it.
# ---------------------------------------------------------------------------------------------
resource "google_cloud_run_v2_service" "shadow" {
  count               = var.break_it ? 1 : 0
  name                = "${var.prefix}-invoices-shadow"
  location            = var.region
  deletion_protection = false
  ingress             = "INGRESS_TRAFFIC_ALL"
  iap_enabled         = false

  template {
    containers {
      image = "us-docker.pkg.dev/cloudrun/container/hello"
    }
    scaling {
      max_instance_count = 1
    }
  }

  depends_on = [google_project_service.apis]
}

resource "google_cloud_run_v2_service_iam_member" "shadow_public" {
  count    = var.break_it ? 1 : 0
  name     = google_cloud_run_v2_service.shadow[0].name
  location = var.region
  role     = "roles/run.invoker"
  member   = "allUsers" # the mistake. In a governed folder, the T1·01 org policy (domain-restricted sharing) refuses this.
}
