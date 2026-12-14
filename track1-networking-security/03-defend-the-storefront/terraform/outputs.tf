output "store_url" {
  description = "The store, on plain HTTP at the load balancer's IP (HTTPS too once your certificate is ACTIVE)."
  value       = "http://${google_compute_global_address.lb.address}/"
}

output "lb_ip" {
  description = "Point your domain's A record here (if you set var.domain)."
  value       = google_compute_global_address.lb.address
}

output "dns_authorization_record" {
  description = "Certificate Manager: add this CNAME to your zone so the certificate can be issued."
  value = local.https ? {
    name = google_certificate_manager_dns_authorization.store[0].dns_resource_record[0].name
    type = google_certificate_manager_dns_authorization.store[0].dns_resource_record[0].type
    data = google_certificate_manager_dns_authorization.store[0].dns_resource_record[0].data
  } : null
}

output "security_policy" {
  value = google_compute_security_policy.edge.name
}

output "checkout_limit_key" {
  description = "What the checkout rate limit counts. The fix: the Fraud Defense token. Break it: the IP."
  value       = local.fixed ? "HTTP_COOKIE ${local.token_ck} (the Fraud Defense session token)" : "IP (break_it = true)"
}

output "waf_mode" {
  value = var.waf_preview ? "PREVIEW (logged, not enforced)" : "ENFORCED"
}

output "session_site_key" {
  description = "The Fraud Defense session-token key the store's pages load."
  value       = google_recaptcha_enterprise_key.session.name
}

output "identity_platform" {
  value = local.act2 ? "on: email-password + SMS MFA. Set bot protection to AUDIT with the REST call in deploy.md" : "act = 2 adds it"
}

output "apigee_org" {
  value = local.apigee ? google_apigee_organization.org[0].name : "off (enable_apigee = false)"
}
