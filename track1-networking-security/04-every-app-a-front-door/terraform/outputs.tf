output "invoice_app_url" {
  description = "The invoice app. Behind IAP: you get Google sign-in first, and only app_users get in."
  value       = google_cloud_run_v2_service.invoices.uri
}

output "shadow_app_url" {
  description = "Act 3 only: the copy with public access and no IAP. Anyone with this link gets in."
  value       = var.break_it ? google_cloud_run_v2_service.shadow[0].uri : "(break_it = false)"
}

output "iap_service_agent" {
  description = "The only identity with Cloud Run Invoker on the invoice app."
  value       = google_project_service_identity.iap.email
}

output "access_levels" {
  description = "Access levels the invoice app demands (org resources only)."
  value       = local.level_names
}

output "siteops_ssh" {
  description = "SSH to the site-ops VM through IAP with OS Login."
  value       = "gcloud compute ssh ${google_compute_instance.siteops.name} --zone ${var.zone} --tunnel-through-iap"
}

output "oslogin" {
  description = "enable-oslogin for the project (FALSE only during the mini break-it)."
  value       = google_compute_project_metadata_item.oslogin.value
}

output "workforce_pool" {
  description = "Act 2: the subcontractors' workforce pool (org resources only)."
  value       = local.act2 && local.org ? google_iam_workforce_pool.subcontractors[0].name : "(not created)"
}

output "pam_entitlement" {
  description = "Act 2: the PAM entitlement to request."
  value       = local.act2 && length(var.pam_requesters) > 0 ? google_privileged_access_manager_entitlement.fix_invoices[0].name : "(not created)"
}

output "managed_ad_domain" {
  description = "Act 2, PAID: the Managed Microsoft AD domain (only with enable_managed_ad)."
  value       = local.act2 && var.enable_managed_ad ? google_active_directory_domain.site[0].fqdn : "(not created)"
}
