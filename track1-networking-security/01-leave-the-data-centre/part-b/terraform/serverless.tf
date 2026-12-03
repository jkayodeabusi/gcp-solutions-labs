# =============================================================================================
# SERVICE 8 · Serverless VPC access (Direct VPC egress)
# Job      : gives a Cloud Run service a door into the Shared VPC.
# Setting  : a network tag on the revision, so the firewall can target it.
#            Direct VPC egress: instances take addresses straight from the subnet, no connector VMs.
# Sources  : https://docs.cloud.google.com/run/docs/configuring/connecting-vpc
#            https://docs.cloud.google.com/run/docs/configuring/shared-vpc-direct-vpc
# =============================================================================================

resource "google_compute_subnetwork" "serverless" {
  project                  = local.host
  name                     = "${var.prefix}-serverless"
  region                   = var.region
  network                  = data.google_compute_network.prod.id
  ip_cidr_range            = var.serverless_cidr
  private_ip_google_access = true
  depends_on               = [google_project_service.host]
}

locals {
  run_service_agent = "serviceAccount:service-${data.google_project.workload.number}@serverless-robot-prod.iam.gserviceaccount.com"
}

# Shared VPC: the Cloud Run service agent needs Network User on this subnet only.
resource "google_compute_subnetwork_iam_member" "serverless_network_user" {
  for_each   = local.shared_vpc ? toset(concat(local.subnet_users, [local.run_service_agent])) : toset([])
  project    = local.host
  region     = var.region
  subnetwork = google_compute_subnetwork.serverless.name
  role       = "roles/compute.networkUser"
  member     = each.value
  depends_on = [google_project_service.workload]
}

resource "google_service_account" "dispatch" {
  project      = local.workload
  account_id   = "dispatch-api"
  display_name = "T1-01 dispatch API"
  depends_on   = [google_project_service.workload]
}

# The dispatch API (a Google sample container stands in for it).
resource "google_cloud_run_v2_service" "dispatch" {
  project             = local.workload
  name                = "dispatch-api"
  location            = var.region
  ingress             = "INGRESS_TRAFFIC_INTERNAL_ONLY"
  deletion_protection = false

  template {
    service_account = google_service_account.dispatch.email

    vpc_access {
      egress = "PRIVATE_RANGES_ONLY"
      network_interfaces {
        network    = data.google_compute_network.prod.id
        subnetwork = google_compute_subnetwork.serverless.id
        tags       = ["dispatch"] # the one setting: the firewall's handle on this service
      }
    }

    containers {
      image = "us-docker.pkg.dev/cloudrun/container/hello"
    }
  }

  depends_on = [google_compute_subnetwork_iam_member.serverless_network_user]
}

# Proof: a one-shot Cloud Run job with the same network settings calls the on-prem warehouse server.
# Run it from the console (Cloud Run > Jobs > dispatch-reach-check > Execute) and read its logs.
resource "google_cloud_run_v2_job" "reach_check" {
  project             = local.workload
  name                = "dispatch-reach-check"
  location            = var.region
  deletion_protection = false

  template {
    task_count = 1

    template {
      service_account = google_service_account.dispatch.email
      max_retries     = 0
      timeout         = "60s"

      vpc_access {
        egress = "PRIVATE_RANGES_ONLY"
        network_interfaces {
          network    = data.google_compute_network.prod.id
          subnetwork = google_compute_subnetwork.serverless.id
          tags       = ["dispatch"]
        }
      }

      containers {
        image   = "us-docker.pkg.dev/google.com/cloudsdktool/google-cloud-cli:slim"
        command = ["/bin/sh", "-c"]
        args    = ["curl -sS -m 10 http://${local.onprem_server_ip}/history.csv && echo 'dispatch -> warehouse: OK'"]
      }
    }
  }

  depends_on = [google_compute_subnetwork_iam_member.serverless_network_user]
}
