# T1·01 Leave the data centre, Part B (Act 2): Cloud Router, Cloud NAT, Private Google Access,
# Serverless VPC access (Direct VPC egress), Cloud Interconnect (simulated), Cloud VPN (HA VPN), Network Connectivity Center.
#
# Infrastructure Manager runs Terraform 1.5.7 by default (its latest free-tier version), so nothing here
# uses a language feature newer than 1.5.

terraform {
  required_version = ">= 1.5.7"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "google" {
  project = var.host_project_id
  region  = var.region

  # One filter finds (and cleans up) everything this lab created: labels.lab = t1-01
  default_labels = {
    lab    = "t1-01"
    series = "gcp-solutions-labs"
  }
}
