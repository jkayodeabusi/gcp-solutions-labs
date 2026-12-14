locals {
  act2     = var.act >= 2
  https    = var.domain != ""
  fixed    = !var.break_it    # the fixed solution: checkout keyed on the Fraud Defense token, low scores challenged
  token_ck = "recaptcha-ca-t" # the session-token cookie Cloud Armor reads inline
  checkout = "request.path.startsWith('/checkout')"
  all_apis = concat(
    ["compute.googleapis.com", "run.googleapis.com", "cloudfunctions.googleapis.com", "cloudbuild.googleapis.com",
      "artifactregistry.googleapis.com", "storage.googleapis.com", "certificatemanager.googleapis.com",
    "recaptchaenterprise.googleapis.com", "logging.googleapis.com"],
    local.act2 ? ["identitytoolkit.googleapis.com", "webrisk.googleapis.com"] : [],
    local.act2 && var.enable_apigee ? ["apigee.googleapis.com", "servicenetworking.googleapis.com"] : [],
  )
}

resource "random_id" "suffix" {
  byte_length = 2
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
