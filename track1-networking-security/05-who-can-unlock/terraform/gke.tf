# Stage: an Autopilot cluster. Two home services are simply on by default here, and that's the point:
# - GKE Dataplane V2 (eBPF): enforces Kubernetes network policies and logs their verdicts.
# - Workload Identity Federation for GKE: every Kubernetes service account is an IAM principal. No key files.
# Gateway API is on too: the Gateway in ../k8s gets a Google global external Application Load Balancer.

resource "google_gke_hub_feature" "mesh" {
  count    = var.enable_service_mesh ? 1 : 0
  name     = "servicemesh"
  location = "global"

  # THE ONE SETTING (fleet side): Google manages the mesh control plane and data plane upgrades.
  fleet_default_member_config {
    mesh {
      management = "MANAGEMENT_AUTOMATIC"
    }
  }

  depends_on = [google_project_service.apis]
}

resource "google_container_cluster" "platform" {
  name                = "${var.prefix}-platform"
  location            = var.region
  enable_autopilot    = true
  deletion_protection = false
  network             = google_compute_network.platform.id
  subnetwork          = google_compute_subnetwork.cluster.id

  ip_allocation_policy {
    cluster_secondary_range_name  = "pods"
    services_secondary_range_name = "services"
  }

  release_channel {
    channel = "REGULAR"
  }

  gateway_api_config {
    channel = "CHANNEL_STANDARD"
  }

  # Join the fleet, so the mesh feature's default config reaches this cluster.
  fleet {
    project = var.project_id
  }

  # Network policy logging (Dataplane V2) is switched on from ../k8s/30-network-policy.yaml (NetworkLogging object).

  depends_on = [google_project_service.apis, google_gke_hub_feature.mesh]
}
