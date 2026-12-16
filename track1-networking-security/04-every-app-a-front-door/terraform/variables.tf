variable "project_id" {
  description = "A project used only for this lab."
  type        = string
}

variable "act" {
  description = "1 = Act 1 (IAP on the invoice app, access level, OS Login). 2 = adds Act 2 (Workforce Identity Federation, PAM, gated Managed Microsoft AD)."
  type        = number
  default     = 1

  validation {
    condition     = contains([1, 2], var.act)
    error_message = "act must be 1 or 2."
  }
}

variable "break_it" {
  description = "Act 3: deploy a second copy of the invoice app with public access (allUsers invoker) and no IAP: the app that skipped the front door."
  type        = bool
  default     = false
}

variable "break_it_ssh" {
  description = "Mini break-it: turn OS Login off and add a project-wide SSH key (contractor_ssh_public_key) that works on every VM."
  type        = bool
  default     = false
}

variable "prefix" {
  description = "Short prefix for every name (lowercase letters and digits, starts with a letter)."
  type        = string
  default     = "site"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{1,9}$", var.prefix))
    error_message = "prefix must be 2-10 lowercase letters or digits and start with a letter."
  }
}

variable "region" {
  description = "Region for the invoice app (Cloud Run) and the site-ops VM."
  type        = string
  default     = "europe-west2"
}

variable "zone" {
  description = "Zone for the site-ops VM."
  type        = string
  default     = "europe-west2-a"
}

# ---------------------------------------------------------------------------------------------
# Identity-Aware Proxy: who may open the invoice app
# ---------------------------------------------------------------------------------------------

variable "app_users" {
  description = <<-EOT
    Who gets IAP-secured Web App User on the invoice app, e.g. ["group:finance@example.com", "user:you@example.com"].
    Use a group in real life. Your own account is enough to test.
  EOT
  type        = list(string)
}

# ---------------------------------------------------------------------------------------------
# Access Context Manager (organization resources)
# ---------------------------------------------------------------------------------------------

variable "enable_org_resources" {
  description = <<-EOT
    Creates organization-level resources: the access levels (Access Context Manager), the workforce pool (Act 2) and
    the requireOsLogin organization policy on this project. Needs an organization and the roles listed in deploy.md.
    false = project-only lab: IAP, OS Login and PAM still work; the guide shows the org steps in the console.
  EOT
  type        = bool
  default     = false
}

variable "org_id" {
  description = "Organization ID (numbers only). Only used with enable_org_resources."
  type        = string
  default     = ""
}

variable "access_policy_id" {
  description = <<-EOT
    The organization's access policy number (gcloud access-context-manager policies list --organization=ORG_ID).
    Only used with enable_org_resources. Every organization has at most one org-level access policy.
  EOT
  type        = string
  default     = ""
}

variable "allowed_regions" {
  description = "Access level 'site-countries': requests must come from these countries (ISO 3166-1 alpha-2)."
  type        = list(string)
  default     = ["GB", "IE", "DE"]
}

# ======================================================================
# PAID / ENTERPRISE: Chrome Enterprise Premium (per-user licence; 60-day trial)
# Needed for : device posture in the access level: encrypted disk, screen lock, company-owned (Endpoint Verification)
# How to get : 1. Admin console → Billing → Get more services → Chrome Enterprise Premium → Start trial (60 days)
#              2. Deploy the Endpoint Verification extension to the test users' Chrome (Admin console → Devices)
#              3. Sign in to Chrome on a test laptop and check the device appears in Devices → Endpoints
#              (verified 2026-12-14 against https://docs.cloud.google.com/chrome-enterprise-premium/docs/access-protection)
# Cost note  : per-user subscription after the trial: https://chromeenterprise.google/products/chrome-enterprise-premium/
# Without it : the access level checks country only; the guide shows the device check with the episode scene
# Turn on    : enable_device_posture = true (with enable_org_resources = true)
# ======================================================================
variable "enable_device_posture" {
  description = "PAID (trial available). Adds the 'trusted-device' access level and requires it on the invoice app."
  type        = bool
  default     = false
}

# ---------------------------------------------------------------------------------------------
# OS Login: the site-ops VM
# ---------------------------------------------------------------------------------------------

variable "ssh_users" {
  description = "Who may SSH to the site-ops VM through OS Login and IAP TCP forwarding, e.g. [\"user:you@example.com\"]."
  type        = list(string)
  default     = []
}

variable "contractor_ssh_public_key" {
  description = <<-EOT
    Mini break-it only: a PUBLIC key line ("ssh-ed25519 AAAA... contractor") made just for this test. Never a real
    person's key, never a private key.
  EOT
  type        = string
  default     = ""
}

# ---------------------------------------------------------------------------------------------
# Act 2
# ---------------------------------------------------------------------------------------------

variable "subcontractor_issuer_uri" {
  description = <<-EOT
    Act 2, Workforce Identity Federation: the subcontractor's own identity provider (OIDC issuer URL, e.g.
    https://login.example-idp.com). Leave empty to create the pool without a provider and add one in the console.
  EOT
  type        = string
  default     = ""
}

variable "subcontractor_client_id" {
  description = "Act 2: the OIDC client ID registered for Google Cloud in the subcontractor's identity provider."
  type        = string
  default     = ""
}

variable "subcontractor_group" {
  description = "Act 2: the group claim value that may sign in (the attribute condition), e.g. site-crew."
  type        = string
  default     = "site-crew"
}

variable "pam_requesters" {
  description = "Act 2, PAM: who may request the time-boxed 'fix the invoice app' grant, e.g. [\"user:you@example.com\"]."
  type        = list(string)
  default     = []
}

variable "pam_approvers" {
  description = "Act 2, PAM: who approves a request (must differ from the requester), e.g. [\"user:lead@example.com\"]. Empty = no approval step."
  type        = list(string)
  default     = []
}

variable "pam_max_duration" {
  description = "Act 2, PAM: the longest a grant may last, in seconds with an s (e.g. 3600s = one hour)."
  type        = string
  default     = "3600s"
}

# ======================================================================
# PAID / ENTERPRISE: Managed Service for Microsoft Active Directory (billed per domain hour)
# Needed for : the Windows estate (site PCs, file shares) joins a Google-run domain instead of self-run controllers
# How to get : 1. No sign-up: billing starts when the domain is created (it takes about 60 minutes)
#              2. Pick a domain name you don't use elsewhere, e.g. ad.site-lab.internal
#              3. A forest trust with an on-premises domain is a console step (see the guide); the lab skips it
#              (verified 2026-12-14 against https://docs.cloud.google.com/managed-microsoft-ad/docs/overview)
# Cost note  : per domain per hour, with the domain controllers counted for you: https://cloud.google.com/managed-microsoft-ad/pricing
# Without it : the guide walks the console screens with the episode scene; the rest of the lab is unaffected
# Turn on    : enable_managed_ad = true (with act = 2). Delete it the same day.
# ======================================================================
variable "enable_managed_ad" {
  description = "PAID. Creates a Managed Microsoft AD domain on the lab network (slow: ~60 min)."
  type        = bool
  default     = false
}

variable "ad_domain_name" {
  description = "Managed Microsoft AD domain name (only with enable_managed_ad)."
  type        = string
  default     = "ad.site-lab.internal"
}

variable "ad_reserved_range" {
  description = "A /24 the AD domain controllers use; must not overlap the lab subnet."
  type        = string
  default     = "10.40.8.0/24"
}
