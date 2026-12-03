# A small "integration app" VM with no external IP. Part A uses it to prove the org policy and the firewall;
# Part B uses it to prove Cloud NAT (it sits on the only subnet NAT serves).

data "google_compute_image" "debian" {
  family  = "debian-12"
  project = "debian-cloud"
}

resource "google_compute_instance" "integration_app" {
  count        = var.deploy_test_vm ? 1 : 0
  project      = local.workload_project
  zone         = var.zone
  name         = "integration-app"
  machine_type = "e2-micro"
  tags         = ["integration"] # network tag, used by the Part B egress rules

  boot_disk {
    initialize_params {
      image = data.google_compute_image.debian.self_link
      size  = 10
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.integration.self_link
    # No access_config block: no external IP. The org policy would refuse one anyway.
  }

  params {
    resource_manager_tags = {
      (google_tags_tag_key.role.id) = google_tags_tag_value.role["integration"].id
    }
  }

  shielded_instance_config {
    enable_secure_boot = true
  }

  metadata = {
    enable-oslogin = "TRUE"
  }

  depends_on = [
    google_project_service.workload,
    google_compute_shared_vpc_service_project.prod,
    google_compute_subnetwork_iam_member.network_user,
    google_compute_network_firewall_policy_association.prod,
  ]
}
