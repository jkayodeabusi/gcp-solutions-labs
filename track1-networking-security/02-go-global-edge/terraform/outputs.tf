output "lb_ip" {
  description = "The one anycast IP for every continent (Premium Tier)."
  value       = google_compute_global_address.lb.address
}

output "store_url" {
  value = "http://${google_compute_global_address.lb.address}/"
}

output "dns_name_servers" {
  description = "The public zone's name servers. Query them directly (verify.md), or set them at your registrar / Cloud Domains."
  value       = google_dns_managed_zone.public.name_servers
}

output "www_record" {
  value = "www.${var.dns_name} -> ${100 - var.new_weight}% old storefront, ${var.new_weight}% new load balancer"
}

output "cdn_on_images" {
  value = local.act2
}

output "assistant_cache" {
  description = "What the assistant's backend is doing with Cloud CDN. Anything but OFF is the leak."
  value       = local.leak ? "FORCE_CACHE_ALL (BROKEN: Act 3 break-it is on)" : "OFF (fixed: never cache per-user answers)"
}

output "media_cdn_ipv4" {
  value = local.act2 && var.enable_media_cdn ? google_network_services_edge_cache_service.video[0].ipv4_addresses : []
}

output "video_bucket" {
  value = local.act2 && var.enable_media_cdn ? google_storage_bucket.video[0].name : ""
}
