# T1·03 Defend the storefront and its APIs: Certificate Manager, Cloud Armor (WAF, rate limiting, bot management,
# Adaptive Protection), Google Cloud Fraud Defense (formerly reCAPTCHA), Identity Platform, Apigee Advanced API
# Security (gated, paid) and Web Risk.
#
# One Terraform folder, applied twice: act = 1 builds Act 1 (the store behind the load balancer, Certificate Manager,
# Cloud Armor, Adaptive Protection, Fraud Defense keys and the token rules), act = 2 adds Act 2 (Identity Platform,
# Web Risk, and the gated Apigee evaluation org). break_it = true replays Act 3: rate limits keyed on IP, no token check.
#
# Infrastructure Manager runs Terraform 1.5.7 by default, so nothing here uses a newer language feature.

terraform {
  required_version = ">= 1.5.7"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region

  # One filter finds (and cleans up) everything this lab created: labels.lab = t1-03
  default_labels = {
    lab    = "t1-03"
    series = "gcp-solutions-labs"
  }
}
