output "nat_ips" {
  description = "Give these to the carrier for their allow-list."
  value       = google_compute_address.nat[*].address
}

output "training_bucket" {
  value = "gs://${google_storage_bucket.training_data.name}/${google_storage_bucket_object.dataset.name}"
}

output "gpu_subnet_private_google_access" {
  value = google_compute_subnetwork.gpu.private_ip_google_access
}

output "vpn_tunnels" {
  value = "${var.vpn_tunnels} tunnel(s) per side${var.vpn_tunnels == 1 ? " - NO SLA" : " - one per interface"}${var.simulate_onprem_router_reboot ? ", on-prem session 0 DOWN (simulated reboot)" : ""}"
}

output "warehouse_server" {
  value = "http://${local.onprem_server_ip}/history.csv"
}

output "nonprod_probe_ip" {
  value = local.nonprod_probe_ip
}

output "dispatch_service" {
  value = google_cloud_run_v2_service.dispatch.uri
}

output "ncc_hub" {
  value = google_network_connectivity_hub.lab.id
}

output "partner_pairing_keys" {
  description = "Give these to your Partner Interconnect provider (only when enable_partner_interconnect = true)."
  value       = { for k, a in google_compute_interconnect_attachment.partner : k => a.pairing_key }
  sensitive   = true
}

output "workload_project_id" {
  value = local.workload
}
