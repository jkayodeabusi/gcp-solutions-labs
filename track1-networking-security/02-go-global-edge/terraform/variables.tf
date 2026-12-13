variable "project_id" {
  description = "A project used only for this lab."
  type        = string
}

variable "act" {
  description = "1 = Act 1 (DNS, global load balancer, NEGs, Premium Tier). 2 = adds Act 2 (Cloud CDN and the gated Act 2 items)."
  type        = number
  default     = 1

  validation {
    condition     = contains([1, 2], var.act)
    error_message = "act must be 1 or 2."
  }
}

variable "prefix" {
  description = "Short prefix for every name (lowercase letters and digits, starts with a letter)."
  type        = string
  default     = "shop"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{1,9}$", var.prefix))
    error_message = "prefix must be 2-10 lowercase letters or digits and start with a letter."
  }
}

variable "region_a" {
  description = "First GPU region (the episode's us-central1)."
  type        = string
  default     = "us-central1"
}

variable "region_b" {
  description = "Second GPU region, on another continent, so overflow is visible (the episode's asia-southeast1)."
  type        = string
  default     = "asia-southeast1"
}

# ---------------------------------------------------------------------------------------------
# Cloud DNS
# ---------------------------------------------------------------------------------------------

variable "dns_name" {
  description = <<-EOT
    The store's DNS name, with a trailing dot. Any name works for the lab: you query the zone's own name servers.
    If you registered a domain with Cloud Domains (console, see the guide), put it here so the zone answers for real.
  EOT
  type        = string
  default     = "store-t102.example.com."

  validation {
    condition     = can(regex("\\.$", var.dns_name))
    error_message = "dns_name must end with a dot, e.g. store.example.com."
  }
}

variable "old_storefront_ip" {
  description = "The old storefront's public IP (the cut-over's other half). The default is a documentation address."
  type        = string
  default     = "203.0.113.10"
}

variable "new_weight" {
  description = "Weighted round robin: percent of answers that point at the new load balancer. The episode goes 5, 25, 100."
  type        = number
  default     = 5

  validation {
    condition     = var.new_weight >= 0 && var.new_weight <= 100
    error_message = "new_weight is a percentage, 0-100."
  }
}

variable "dns_ttl" {
  description = "TTL in seconds for the storefront record. Keep it short during a cut-over."
  type        = number
  default     = 30
}

variable "inventory_api_ip" {
  description = "Private address the inventory API answers on (the on-prem system from T1·01). Used by the private zone."
  type        = string
  default     = "10.20.0.10"
}

# ---------------------------------------------------------------------------------------------
# Load balancing
# ---------------------------------------------------------------------------------------------

variable "max_rate_per_endpoint" {
  description = "The one setting: an honest capacity per GPU endpoint, in requests per second. Low on purpose so overflow is easy to see."
  type        = number
  default     = 2
}

variable "https_domain" {
  description = <<-EOT
    Optional. A host name you control (e.g. www.store.example.com) whose A record points at the load balancer.
    Set it to add HTTPS with a Google-managed certificate, so TLS ends at Google's edge as in the episode.
    Empty = HTTP only.
  EOT
  type        = string
  default     = ""
}

# ---------------------------------------------------------------------------------------------
# Break-it (Act 3) and paid / enterprise items. All default to off.
# ---------------------------------------------------------------------------------------------

variable "break_it" {
  description = "Act 3: turns on Cloud CDN for the AI assistant's backend with FORCE_CACHE_ALL. Turn it off again after verify.md."
  type        = bool
  default     = false
}

variable "enable_gpu" {
  description = "PAID / QUOTA: attach one NVIDIA T4 to each GPU stand-in VM. Needs GPU quota in both regions."
  type        = bool
  default     = false
}

variable "enable_service_extensions" {
  description = "Act 2: an edge extension that runs your Wasm plugin before the URL map. Needs wasm_plugin_image."
  type        = bool
  default     = false
}

variable "wasm_plugin_image" {
  description = "Artifact Registry URI of the plugin image you built (see the guide), e.g. us-central1-docker.pkg.dev/PROJECT/plugins/token-check:v1"
  type        = string
  default     = ""
}

variable "enable_media_cdn" {
  description = "PAID / ENTERPRISE: Media CDN for the launch video. Your project needs Media CDN access from Google Cloud sales."
  type        = bool
  default     = false
}

variable "zone_a" {
  description = "Zone for the region_a GPU stand-in (pick one with T4s if you turn on enable_gpu)."
  type        = string
  default     = "us-central1-b"
}

variable "zone_b" {
  description = "Zone for the region_b GPU stand-in."
  type        = string
  default     = "asia-southeast1-b"
}
