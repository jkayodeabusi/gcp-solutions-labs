# T1·02 Go global and deliver at the edge: Cloud Domains (console), Cloud DNS, Cloud Load Balancing, NEGs,
# Network Service Tiers, Cloud CDN, Media CDN (gated), Service Extensions (gated), CDN Interconnect (explain only).
#
# One Terraform folder, applied twice: act = 1 builds Act 1 (DNS, the global load balancer, NEGs, Premium Tier),
# act = 2 adds Act 2 (Cloud CDN on the image bucket, plus the gated Media CDN and Service Extensions). Both acts share
# one URL map, so splitting them into two deployments would mean two states editing the same resource.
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
  region  = var.region_a

  # One filter finds (and cleans up) everything this lab created: labels.lab = t1-02
  default_labels = {
    lab    = "t1-02"
    series = "gcp-solutions-labs"
  }
}
