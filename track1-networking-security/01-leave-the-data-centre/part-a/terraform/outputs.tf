output "mode" {
  value = local.org_mode ? "org: folders + Shared VPC" : (var.enable_org_policies ? "project-only + project-level org policies" : "project-only")
}

output "host_project_id" {
  description = "Part B input: host_project_id"
  value       = local.host_project
}

output "workload_project_id" {
  description = "Part B input: workload_project_id"
  value       = local.workload_project
}

output "network" {
  value = google_compute_network.prod.self_link
}

output "lab_folder" {
  value = local.org_mode ? google_folder.lab[0].name : null
}

output "secure_tag_key" {
  value = "${google_tags_tag_key.role.namespaced_name} (${google_tags_tag_key.role.id})"
}

output "integration_app_ip" {
  value = var.deploy_test_vm ? google_compute_instance.integration_app[0].network_interface[0].network_ip : null
}

output "next" {
  value = "Part A done. Copy host_project_id and workload_project_id into Part B's tfvars, then deploy Part B."
}
