# Hop 5 · Workload Identity Federation for GKE. Telemetry writes to Pub/Sub as its own Kubernetes service account.
# There's no Google service account and no key file: the IAM grant names the Kubernetes service account directly.

resource "google_pubsub_topic" "telemetry" {
  name       = "${var.prefix}-vehicle-telemetry"
  depends_on = [google_project_service.apis]
}

locals {
  wi_pool   = "${var.project_id}.svc.id.goog"
  ksa_names = ["telemetry", "remote-commands", "assistant", "unlock", "maps"]
  ksa       = { for k in local.ksa_names : k => "principal://iam.googleapis.com/projects/${data.google_project.this.number}/locations/global/workloadIdentityPools/${local.wi_pool}/subject/ns/${var.k8s_namespace}/sa/${k}" }
}

# THE ONE SETTING: the role goes to exactly one Kubernetes service account, on exactly one topic.
resource "google_pubsub_topic_iam_member" "telemetry_publisher" {
  topic  = google_pubsub_topic.telemetry.name
  role   = "roles/pubsub.publisher"
  member = local.ksa["telemetry"]
}

# A subscription so you can read what telemetry published (verify.md).
resource "google_pubsub_subscription" "telemetry_check" {
  name                       = "${var.prefix}-telemetry-check"
  topic                      = google_pubsub_topic.telemetry.id
  message_retention_duration = "600s"
}
