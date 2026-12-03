# Part B builds on Part A. The first block of inputs comes from Part A's outputs.

variable "host_project_id" {
  description = "Part A output host_project_id: the project that owns the production VPC."
  type        = string
}

variable "workload_project_id" {
  description = "Part A output workload_project_id. Empty = same as host (project-only mode)."
  type        = string
  default     = ""
}

variable "enable_org_resources" {
  description = "Must match Part A. true = Shared VPC with a separate workload project, tags at the organization."
  type        = bool
  default     = false
}

variable "org_id" {
  description = "Numeric organization ID (org mode only, to find Part A's secure tags)."
  type        = string
  default     = ""
}

variable "prefix" {
  description = "Must match Part A."
  type        = string
  default     = "logi"
}

variable "region" {
  type    = string
  default = "us-central1"
}

variable "zone" {
  type    = string
  default = "us-central1-a"
}

variable "deployer_member" {
  description = "The Infrastructure Manager service account as a member string (serviceAccount:...). Gets Network User on the new subnets."
  type        = string
  default     = ""
}

variable "network_user_members" {
  description = "Principals who get Compute Network User on the new subnets."
  type        = list(string)
  default     = []
}

# ---------------------------------------------------------------------------------------------
# Address plan (continues Part A's: nothing may overlap, or NCC refuses the spokes)
# ---------------------------------------------------------------------------------------------

variable "gpu_cidr" {
  type    = string
  default = "10.10.16.0/20"
}

variable "serverless_cidr" {
  type    = string
  default = "10.10.8.0/23"
}

variable "transit_cidr" {
  type    = string
  default = "10.20.0.0/24"
}

variable "nonprod_cidr" {
  type    = string
  default = "10.30.0.0/22"
}

variable "onprem_cidr" {
  description = "The simulated on-prem warehouse network."
  type        = string
  default     = "192.168.10.0/24"
}

# ---------------------------------------------------------------------------------------------
# The episode's two break-its
# ---------------------------------------------------------------------------------------------

variable "gpu_subnet_private_google_access" {
  description = "ACT 3 BREAK-IT. true = Private Google Access set explicitly on the GPU subnet. false = the night it broke."
  type        = bool
  default     = true
}

variable "vpn_tunnels" {
  description = "MINI BREAK-IT. HA VPN tunnels per side: 2 = one per interface (99.99% SLA), 1 = the depot's mistake (no SLA)."
  type        = number
  default     = 2

  validation {
    condition     = contains([1, 2], var.vpn_tunnels)
    error_message = "vpn_tunnels must be 1 or 2."
  }
}

variable "simulate_onprem_router_reboot" {
  description = "MINI BREAK-IT. true = the on-prem router's BGP session on interface 0 goes down (firmware reboot)."
  type        = bool
  default     = false
}

# ---------------------------------------------------------------------------------------------
# Routing, NAT
# ---------------------------------------------------------------------------------------------

variable "transit_asn" {
  description = "Private ASN for the Cloud Router in the transit VPC."
  type        = number
  default     = 64514
}

variable "onprem_asn" {
  description = "Private ASN for the simulated on-prem router."
  type        = number
  default     = 64515
}

variable "nat_ip_count" {
  description = "Reserved NAT addresses: a short, stable list the carrier can allow-list."
  type        = number
  default     = 2
}

# ---------------------------------------------------------------------------------------------
# Gated: PAID / quota items (default off)
# ---------------------------------------------------------------------------------------------

variable "enable_gpu" {
  description = "Attach a real GPU to the training VM. Needs GPU quota (request it first). Default: a small CPU VM stands in."
  type        = bool
  default     = false
}

variable "gpu_type" {
  type    = string
  default = "nvidia-tesla-t4"
}

variable "enable_partner_interconnect" {
  description = "Create two Partner Interconnect VLAN attachments (one per edge availability domain). Needs a service provider."
  type        = bool
  default     = false
}

variable "deploy_test_vms" {
  description = "Create the small test VMs (training stand-in, on-prem warehouse server, non-prod probe)."
  type        = bool
  default     = true
}
