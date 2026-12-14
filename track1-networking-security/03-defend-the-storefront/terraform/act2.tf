# Act 2: Identity Platform (the membership card), Apigee Advanced API Security (the customs desk, gated) and Web Risk
# (the food taster for links). Web Risk needs only its API: the guide calls the Update API and the Lookup API.

# Identity Platform: customer sign-up and sign-in, with email-password and multi-factor.
# Bot protection (Fraud Defense on email-password sign-in, AUDIT then ENFORCE) is set with one REST call in deploy.md:
# the Terraform resource has no field for it yet (checked 2026-12-13 against the google provider 7.x docs).
# Note: Identity Platform can't be turned off once on. Destroying this resource leaves it enabled (see Clean up).
resource "google_identity_platform_config" "store" {
  count   = local.act2 ? 1 : 0
  project = var.project_id

  sign_in {
    allow_duplicate_emails = false
    email {
      enabled           = true
      password_required = true
    }
  }

  # MFA before a saved card changes: SMS as the second factor (billed per SMS sent, only when used).
  mfa {
    state             = "ENABLED"
    enabled_providers = ["PHONE_SMS"]
  }

  authorized_domains = compact(["localhost", "${var.project_id}.firebaseapp.com", var.domain])
  depends_on         = [google_project_service.apis]
}

# ======================================================================
# PAID / ENTERPRISE: Apigee (evaluation org) with Advanced API Security. Full banner on var.enable_apigee.
# An Apigee org needs a VPC peered with Google's service networking. Provisioning takes 30-60 minutes.
# ======================================================================
locals {
  apigee = local.act2 && var.enable_apigee
}

resource "google_compute_network" "apigee" {
  count                   = local.apigee ? 1 : 0
  name                    = "${var.prefix}-apigee-vpc"
  auto_create_subnetworks = false
  depends_on              = [google_project_service.apis]
}

resource "google_compute_global_address" "apigee_range" {
  count         = local.apigee ? 1 : 0
  name          = "${var.prefix}-apigee-range"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 22
  network       = google_compute_network.apigee[0].id
}

resource "google_service_networking_connection" "apigee" {
  count                   = local.apigee ? 1 : 0
  network                 = google_compute_network.apigee[0].id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.apigee_range[0].name]
}

resource "google_apigee_organization" "org" {
  count              = local.apigee ? 1 : 0
  project_id         = var.project_id
  analytics_region   = var.apigee_analytics_region
  authorized_network = google_compute_network.apigee[0].id
  billing_type       = "EVALUATION"
  runtime_type       = "CLOUD"
  depends_on         = [google_service_networking_connection.apigee]
}

resource "google_apigee_instance" "sale" {
  count    = local.apigee ? 1 : 0
  name     = "${var.prefix}-sale"
  location = var.apigee_analytics_region
  org_id   = google_apigee_organization.org[0].id
}

resource "google_apigee_environment" "sale" {
  count  = local.apigee ? 1 : 0
  name   = "sale"
  org_id = google_apigee_organization.org[0].id
}

resource "google_apigee_instance_attachment" "sale" {
  count       = local.apigee ? 1 : 0
  instance_id = google_apigee_instance.sale[0].id
  environment = google_apigee_environment.sale[0].name
}

# The customs desk: Advanced API Security (abuse detection, security actions, risk assessment).
resource "google_apigee_addons_config" "sale" {
  count = local.apigee ? 1 : 0
  org   = google_apigee_organization.org[0].name

  addons_config {
    # Advanced API Security is "api_security_config" in the API and the provider.
    api_security_config {
      enabled = true
    }
  }
}
