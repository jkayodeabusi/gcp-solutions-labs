variable "project_id" {
  description = "A project used only for this lab."
  type        = string
}

variable "act" {
  description = "1 = Act 1 (store, Certificate Manager, Cloud Armor, Adaptive Protection, Fraud Defense). 2 = adds Act 2 (Identity Platform, Web Risk, gated Apigee)."
  type        = number
  default     = 1

  validation {
    condition     = contains([1, 2], var.act)
    error_message = "act must be 1 or 2."
  }
}

variable "break_it" {
  description = "Act 3: key the checkout rate limit on IP and drop the token check, so bots spread over many IPs walk under it."
  type        = bool
  default     = false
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

variable "region" {
  description = "Region for the storefront (Cloud Run function) and the serverless NEG."
  type        = string
  default     = "us-central1"
}

# ---------------------------------------------------------------------------------------------
# Certificate Manager
# ---------------------------------------------------------------------------------------------

variable "domain" {
  description = <<-EOT
    The sale's hostname, e.g. sale.example.com, in a DNS zone you control. Leave empty to skip HTTPS: the store is
    then served on plain HTTP at the load balancer's IP, and every Cloud Armor and Fraud Defense test still works.
    With a domain, add the CNAME from the output "dns_authorization_record" to your zone, then the A record.
  EOT
  type        = string
  default     = ""
}

# ---------------------------------------------------------------------------------------------
# Cloud Armor
# ---------------------------------------------------------------------------------------------

variable "waf_preview" {
  description = "Preview mode for the WAF rules: logged, not enforced. Start true, read the logs, then set false."
  type        = bool
  default     = true
}

variable "waf_sensitivity" {
  description = "Sensitivity level for the OWASP CRS 4.22 rules (0-4). Higher = more signatures = more false positives."
  type        = number
  default     = 1

  validation {
    condition     = var.waf_sensitivity >= 0 && var.waf_sensitivity <= 4
    error_message = "waf_sensitivity must be 0-4."
  }
}

variable "site_rate_limit" {
  description = "The flood rule: requests per minute one client may send to the whole site before it's throttled."
  type        = number
  default     = 120
}

variable "checkout_rate_limit" {
  description = "Requests per minute one client may send to /checkout before it's banned for ban_seconds."
  type        = number
  default     = 10
}

variable "ban_seconds" {
  description = "How long a client that crossed checkout_rate_limit stays banned."
  type        = number
  default     = 300
}

variable "min_human_score" {
  description = "Fraud Defense score (0.0 bot - 1.0 human) below which a checkout request is sent to the challenge page."
  type        = number
  default     = 0.5
}

# ======================================================================
# PAID / ENTERPRISE: Cloud Armor Enterprise (Paygo or Annual)
# Needed for : Adaptive Protection's attack signatures, suggested rules and auto-deploy
# How to get : 1. Security → Cloud Armor → Enterprise (or "Cloud Armor Enterprise" in the console search)
#              2. Enroll the billing account (Annual) or the project (Paygo)
#              3. Add this project's backend service as a protected resource
#              (verified 2026-12-08 against https://docs.cloud.google.com/armor/docs/armor-enterprise-overview)
# Cost note  : Paygo $200/month per project (+$200/month per protected resource after the first two);
#              Annual $3,000/month per billing account
# Without it : Adaptive Protection still runs and raises a basic alert; no signature, no auto-deploy
# Turn on    : enable_armor_enterprise = true in your tfvars, after enrolling
# ======================================================================
variable "enable_armor_enterprise" {
  description = "PAID. Adds Adaptive Protection auto-deploy and its placeholder rule. Enroll in Cloud Armor Enterprise first."
  type        = bool
  default     = false
}

# ---------------------------------------------------------------------------------------------
# Act 2
# ---------------------------------------------------------------------------------------------

# ======================================================================
# PAID / ENTERPRISE: Apigee (evaluation org) with Advanced API Security
# Needed for : the customs desk on the price API: abuse detection and security actions
# How to get : 1. Keep this project for Apigee only, or use a fresh one (an org per project)
#              2. Set enable_apigee = true: Terraform creates a free 60-day EVALUATION org, instance and environment
#              3. Provisioning takes 30-60 minutes; the guide's Part B walks the console side
#              (verified 2026-12-08 against https://docs.cloud.google.com/apigee/docs/api-platform/reference/pay-as-you-go-updated-overview)
# Cost note  : evaluation org is free for 60 days; in production the add-on is $350 per 1M Advanced API Security calls
#              (pay-as-you-go, Intermediate or Comprehensive environments)
# Without it : the guide shows the abuse-detection flow with screenshots; the rest of the lab is unaffected
# Turn on    : enable_apigee = true (with act = 2)
# ======================================================================
variable "enable_apigee" {
  description = "PAID / EVALUATION. Creates an Apigee evaluation org with Advanced API Security (slow: 30-60 min)."
  type        = bool
  default     = false
}

variable "apigee_analytics_region" {
  description = "Apigee analytics region (and instance location)."
  type        = string
  default     = "us-central1"
}
