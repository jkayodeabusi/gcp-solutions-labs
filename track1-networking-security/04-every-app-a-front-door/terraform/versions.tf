# T1·04 Every app a front door: zero trust for people. Identity-Aware Proxy on Cloud Run, Cloud Identity 2SV and
# Titan Security Keys (Admin console), Workforce Identity Federation, Chrome Enterprise Premium with Endpoint
# Verification and Access Context Manager, Managed Microsoft AD (gated, paid), OS Login and Privileged Access Manager.
#
# One Terraform folder, applied twice: act = 1 builds Act 1 (the invoice app behind IAP, the access level, OS Login on
# the site-ops VM), act = 2 adds Act 2 (Workforce Identity Federation for subcontractors, the PAM entitlement, and the
# gated Managed Microsoft AD domain). break_it = true replays Act 3: a second copy of the app with public access and no
# IAP. break_it_ssh = true replays the mini break-it: a project-wide SSH key that outlives a contract.
#
# Infrastructure Manager runs Terraform 1.5.7 by default, so nothing here uses a newer language feature.

terraform {
  required_version = ">= 1.5.7"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0"
    }
    # google-beta only for google_project_service_identity (creates the IAP service agent before we grant it a role).
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "~> 7.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region

  # One filter finds (and cleans up) everything this lab created: labels.lab = t1-04
  default_labels = {
    lab    = "t1-04"
    series = "gcp-solutions-labs"
  }
}

provider "google-beta" {
  project = var.project_id
  region  = var.region

  default_labels = {
    lab    = "t1-04"
    series = "gcp-solutions-labs"
  }
}
