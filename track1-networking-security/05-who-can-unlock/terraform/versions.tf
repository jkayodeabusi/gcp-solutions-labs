# T1·05 Who can unlock 2 million cars? Service-to-service security on GKE: Gateway API on GKE, Cloud Service Mesh
# (mTLS STRICT, authorization policies, timeouts, retries and outlier detection), Certificate Authority Service (gated),
# GKE Dataplane V2 network policies, Workload Identity Federation for GKE, Private Service Connect and Service Directory.
#
# Terraform builds the Google Cloud side: the VPC, an Autopilot cluster (Dataplane V2 and Workload Identity are on by
# default), the fleet's managed Cloud Service Mesh, the Pub/Sub topic telemetry writes to (granted to a Kubernetes
# service account, no key), and in Act 2 the partner path through Private Service Connect with Service Directory.
# The Kubernetes side (workloads, Gateway, mesh policies, network policies) is YAML in ../k8s, applied with kubectl.
#
# Infrastructure Manager runs Terraform 1.5.7 by default, so nothing here uses a newer language feature.

terraform {
  required_version = ">= 1.5.7"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region

  # One filter finds (and cleans up) everything this lab created: labels.lab = t1-05
  default_labels = {
    lab    = "t1-05"
    series = "gcp-solutions-labs"
  }
}
