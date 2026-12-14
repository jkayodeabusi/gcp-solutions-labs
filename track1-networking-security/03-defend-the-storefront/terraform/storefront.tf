# The store: a Cloud Run function (source in ./storefront) behind a serverless NEG. A stage prop, not taught.

resource "google_storage_bucket" "source" {
  name                        = "${var.project_id}-${var.prefix}-src-${random_id.suffix.hex}"
  location                    = var.region
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = true
  depends_on                  = [google_project_service.apis]
}

data "archive_file" "storefront" {
  type        = "zip"
  source_dir  = "${path.module}/storefront"
  output_path = "${path.module}/.build/storefront.zip"
}

resource "google_storage_bucket_object" "storefront" {
  name   = "storefront-${data.archive_file.storefront.output_md5}.zip"
  bucket = google_storage_bucket.source.name
  source = data.archive_file.storefront.output_path
}

# Its own build service account, so the build doesn't depend on the default compute account's roles.
resource "google_service_account" "build" {
  account_id   = "${var.prefix}-t103-build"
  display_name = "T1-03 lab: builds the storefront function"
}

resource "google_project_iam_member" "build" {
  for_each = toset(["roles/logging.logWriter", "roles/artifactregistry.writer", "roles/storage.objectViewer"])
  project  = var.project_id
  role     = each.value
  member   = "serviceAccount:${google_service_account.build.email}"
}

resource "google_cloudfunctions2_function" "storefront" {
  name     = "${var.prefix}-storefront"
  location = var.region

  build_config {
    runtime         = "python312"
    entry_point     = "store"
    service_account = google_service_account.build.id
    source {
      storage_source {
        bucket = google_storage_bucket.source.name
        object = google_storage_bucket_object.storefront.name
      }
    }
  }

  service_config {
    max_instance_count = 5
    available_memory   = "256M"
    ingress_settings   = "ALLOW_INTERNAL_AND_GCLB" # only via the load balancer, so every request meets Cloud Armor
    environment_variables = {
      SESSION_SITE_KEY = google_recaptcha_enterprise_key.session.name
    }
  }
  depends_on = [google_project_iam_member.build]
}

# Public store. If your organization enforces domain-restricted sharing, this binding is refused: see the guide.
resource "google_cloud_run_v2_service_iam_member" "storefront_public" {
  name     = google_cloudfunctions2_function.storefront.name
  location = var.region
  role     = "roles/run.invoker"
  member   = "allUsers"
}

resource "google_compute_region_network_endpoint_group" "storefront" {
  name                  = "${var.prefix}-neg-storefront"
  region                = var.region
  network_endpoint_type = "SERVERLESS"

  cloud_run {
    service = google_cloudfunctions2_function.storefront.name
  }
}
