# Act 2 · Hop 6 · Private Service Connect + Service Directory. Partners (roadside, dealers) need vehicle status, not
# the platform. The platform publishes one service through a service attachment; a partner network gets one endpoint
# (one window), registered in Service Directory (the directory board). Nothing else in the platform is reachable.
#
# Producer: a small VM serving vehicle status behind an internal passthrough Network Load Balancer (stage props).
# Consumer: a separate "partner" VPC with an endpoint and a test VM. In real life it's the partner's own project.

resource "google_compute_subnetwork" "producer" {
  count         = local.act2 ? 1 : 0
  name          = "${var.prefix}-status"
  ip_cidr_range = "10.50.16.0/24"
  region        = var.region
  network       = google_compute_network.platform.id
}

# The NAT range PSC uses for consumer traffic on the producer side.
resource "google_compute_subnetwork" "psc_nat" {
  count         = local.act2 ? 1 : 0
  name          = "${var.prefix}-psc-nat"
  ip_cidr_range = "10.50.17.0/24"
  region        = var.region
  network       = google_compute_network.platform.id
  purpose       = "PRIVATE_SERVICE_CONNECT"
}

resource "google_compute_instance" "status" {
  count        = local.act2 ? 1 : 0
  name         = "${var.prefix}-vehicle-status"
  machine_type = "e2-micro"
  zone         = var.zone

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
      size  = 10
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.producer[0].id
  }

  # Answers on :8080 with one line of vehicle status. Nothing else.
  metadata_startup_script = <<-EOT
    mkdir -p /srv/status && echo '{"vehicle":"demo-0001","doors":"locked"}' > /srv/status/index.html
    cd /srv/status && nohup python3 -m http.server 8080 >/dev/null 2>&1 &
  EOT

  shielded_instance_config {
    enable_secure_boot = true
  }
}

resource "google_compute_instance_group" "status" {
  count     = local.act2 ? 1 : 0
  name      = "${var.prefix}-vehicle-status"
  zone      = var.zone
  instances = [google_compute_instance.status[0].id]
}

resource "google_compute_region_health_check" "status" {
  count  = local.act2 ? 1 : 0
  name   = "${var.prefix}-vehicle-status"
  region = var.region

  tcp_health_check {
    port = 8080
  }
}

resource "google_compute_region_backend_service" "status" {
  count                 = local.act2 ? 1 : 0
  name                  = "${var.prefix}-vehicle-status"
  region                = var.region
  load_balancing_scheme = "INTERNAL"
  protocol              = "TCP"
  health_checks         = [google_compute_region_health_check.status[0].id]

  backend {
    group          = google_compute_instance_group.status[0].id
    balancing_mode = "CONNECTION"
  }
}

resource "google_compute_forwarding_rule" "status" {
  count                 = local.act2 ? 1 : 0
  name                  = "${var.prefix}-vehicle-status"
  region                = var.region
  load_balancing_scheme = "INTERNAL"
  backend_service       = google_compute_region_backend_service.status[0].id
  ports                 = ["8080"]
  network               = google_compute_network.platform.id
  subnetwork            = google_compute_subnetwork.producer[0].id
}

resource "google_compute_firewall" "status_in" {
  count         = local.act2 ? 1 : 0
  name          = "${var.prefix}-vehicle-status-in"
  network       = google_compute_network.platform.id
  direction     = "INGRESS"
  source_ranges = ["35.191.0.0/16", "130.211.0.0/22", "10.50.17.0/24"] # health checks + the PSC NAT range only

  allow {
    protocol = "tcp"
    ports    = ["8080"]
  }
}

# THE ONE SETTING: manual acceptance with an accept list. Only the listed partner projects can connect.
resource "google_compute_service_attachment" "status" {
  count                 = local.act2 ? 1 : 0
  name                  = "${var.prefix}-vehicle-status"
  region                = var.region
  enable_proxy_protocol = false
  connection_preference = "ACCEPT_MANUAL"
  nat_subnets           = [google_compute_subnetwork.psc_nat[0].id]
  target_service        = google_compute_forwarding_rule.status[0].id

  dynamic "consumer_accept_lists" {
    for_each = local.accept
    content {
      project_id_or_num = consumer_accept_lists.value
      connection_limit  = 4
    }
  }
}

# ---- the partner side ----

resource "google_compute_network" "partner" {
  count                   = local.act2 ? 1 : 0
  name                    = "${var.prefix}-partner"
  auto_create_subnetworks = false
  depends_on              = [google_project_service.apis]
}

resource "google_compute_subnetwork" "partner" {
  count         = local.act2 ? 1 : 0
  name          = "${var.prefix}-partner"
  ip_cidr_range = "192.168.10.0/24"
  region        = var.region
  network       = google_compute_network.partner[0].id
}

resource "google_service_directory_namespace" "partners" {
  count        = local.act2 ? 1 : 0
  namespace_id = "${var.prefix}-partners"
  location     = var.region
  depends_on   = [google_project_service.apis]
}

resource "google_compute_address" "endpoint" {
  count        = local.act2 ? 1 : 0
  name         = "${var.prefix}-status-endpoint"
  region       = var.region
  subnetwork   = google_compute_subnetwork.partner[0].id
  address_type = "INTERNAL"
  address      = "192.168.10.50"
}

# The one window: an endpoint in the partner network, registered in Service Directory as vehicle-status.
resource "google_compute_forwarding_rule" "endpoint" {
  count                 = local.act2 ? 1 : 0
  name                  = "${var.prefix}-status-endpoint"
  region                = var.region
  load_balancing_scheme = ""
  target                = google_compute_service_attachment.status[0].id
  network               = google_compute_network.partner[0].id
  ip_address            = google_compute_address.endpoint[0].id

  service_directory_registrations {
    namespace = google_service_directory_namespace.partners[0].namespace_id
    service   = "vehicle-status"
  }
}

# A small partner VM to test from (SSH through IAP only).
resource "google_compute_instance" "partner_test" {
  count        = local.act2 ? 1 : 0
  name         = "${var.prefix}-partner-test"
  machine_type = "e2-micro"
  zone         = var.zone

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
      size  = 10
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.partner[0].id
  }

  shielded_instance_config {
    enable_secure_boot = true
  }
}

resource "google_compute_firewall" "partner_iap_ssh" {
  count         = local.act2 ? 1 : 0
  name          = "${var.prefix}-partner-iap-ssh"
  network       = google_compute_network.partner[0].id
  direction     = "INGRESS"
  source_ranges = ["35.235.240.0/20"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}
