output "cluster" {
  description = "Get credentials with this, then apply ../k8s."
  value       = "gcloud container clusters get-credentials ${google_container_cluster.platform.name} --region ${var.region} --project ${var.project_id}"
}

output "service_mesh" {
  description = "Managed Cloud Service Mesh for the fleet (PAID, only with enable_service_mesh)."
  value       = var.enable_service_mesh ? "on (managed). Check: gcloud container fleet mesh describe --project ${var.project_id}" : "off"
}

output "telemetry_topic" {
  description = "Pub/Sub topic telemetry publishes to, as its Kubernetes service account (no key)."
  value       = google_pubsub_topic.telemetry.id
}

output "telemetry_principal" {
  description = "The IAM principal the publisher role is granted to: one Kubernetes service account."
  value       = local.ksa["telemetry"]
}

output "ca_pool" {
  description = "CA Service pool (PAID, only with enable_cas)."
  value       = var.enable_cas ? google_privateca_ca_pool.mesh[0].id : "(not created)"
}

output "service_attachment" {
  description = "Act 2: the vehicle-status service attachment (what partners connect to)."
  value       = local.act2 ? google_compute_service_attachment.status[0].id : "(act = 1)"
}

output "partner_endpoint" {
  description = "Act 2: the endpoint inside the partner network (the one window)."
  value       = local.act2 ? google_compute_address.endpoint[0].address : "(act = 1)"
}

output "service_directory_namespace" {
  description = "Act 2: where the endpoint is registered."
  value       = local.act2 ? google_service_directory_namespace.partners[0].id : "(act = 1)"
}

output "partner_ssh" {
  description = "Act 2: SSH to the partner test VM through IAP."
  value       = local.act2 ? "gcloud compute ssh ${google_compute_instance.partner_test[0].name} --zone ${var.zone} --tunnel-through-iap" : "(act = 1)"
}
