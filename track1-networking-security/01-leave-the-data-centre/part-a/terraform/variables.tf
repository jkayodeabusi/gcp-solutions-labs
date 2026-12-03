variable "project_id" {
  description = "The project Infrastructure Manager runs in. In project-only mode, everything is built here too."
  type        = string
}

variable "region" {
  description = "Region for subnets and VMs."
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "Zone for the test VM."
  type        = string
  default     = "us-central1-a"
}

variable "prefix" {
  description = "Short prefix for every name (lowercase letters and digits, starts with a letter)."
  type        = string
  default     = "logi"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{1,9}$", var.prefix))
    error_message = "prefix must be 2-10 lowercase letters or digits and start with a letter."
  }
}

# ---------------------------------------------------------------------------------------------
# Modes. Default: project-only (works in a personal project with no organization).
# ---------------------------------------------------------------------------------------------

variable "enable_org_resources" {
  description = <<-EOT
    true = the full Act 1 build: a lab folder tree (shared / prod / nonprod), a host project and a service project
    created inside it, Shared VPC, a hierarchical firewall policy and the three org policies on the lab folder.
    Needs an organization, a billing account and the org-level roles listed in the guide.
  EOT
  type        = bool
  default     = false
}

variable "enable_org_policies" {
  description = "Project-only mode: also set the three org policies on project_id. The project must sit inside an organization."
  type        = bool
  default     = false
}

variable "org_id" {
  description = "Numeric organization ID. Needed when enable_org_resources = true."
  type        = string
  default     = ""
}

variable "parent_folder_id" {
  description = "Optional numeric folder ID to build the lab folder under, instead of directly under the organization."
  type        = string
  default     = ""
}

variable "billing_account" {
  description = "Billing account ID (XXXXXX-XXXXXX-XXXXXX) for the projects the lab creates. Needed when enable_org_resources = true."
  type        = string
  default     = ""
}

# ---------------------------------------------------------------------------------------------
# Organization Policy Service
# ---------------------------------------------------------------------------------------------

variable "allowed_locations" {
  description = "Values for constraints/gcp.resourceLocations (value groups such as in:us-locations or in:eu-locations)."
  type        = list(string)
  default     = ["in:us-locations"]
}

# ---------------------------------------------------------------------------------------------
# VPC address plan. One plan for the whole company, so nothing overlaps the day on-prem connects.
#   10.10.0.0/16  production Shared VPC  (apps, integration here; gpu-training, serverless in Part B)
#   10.20.0.0/16  transit VPC            (Part B)
#   10.30.0.0/16  non-production VPC     (Part B)
#   192.168.10.0/24  the simulated on-prem warehouse network (Part B)
# ---------------------------------------------------------------------------------------------

variable "apps_cidr" {
  type    = string
  default = "10.10.0.0/22"
}

variable "integration_cidr" {
  type    = string
  default = "10.10.4.0/24"
}

variable "integration_private_google_access" {
  description = "Private Google Access on the integration subnet. Set explicitly on every subnet with no public IPs (Monday list item 2)."
  type        = bool
  default     = true
}

variable "network_user_members" {
  description = "Principals (e.g. group:prod-team@example.com) who get Compute Network User on each subnet, never on the whole host project."
  type        = list(string)
  default     = []
}

variable "deployer_member" {
  description = <<-EOT
    The Infrastructure Manager service account as a member string, e.g. serviceAccount:im-t101@PROJECT.iam.gserviceaccount.com.
    In org mode it needs Network User on the subnets to create VMs in the service project.
  EOT
  type        = string
  default     = ""
}

variable "prod_folder_admins" {
  description = "Org mode: principals granted Compute Instance Admin on the prod folder (roles go on folders, not on single projects)."
  type        = list(string)
  default     = []
}

variable "deploy_test_vm" {
  description = "Create the small integration-app VM used to prove the firewall and NAT work (e2-micro, no external IP)."
  type        = bool
  default     = true
}
