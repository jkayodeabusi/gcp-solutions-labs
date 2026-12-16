variable "project_id" {
  description = "A project used only for this lab."
  type        = string
}

variable "act" {
  description = "1 = Act 1 (cluster, mesh, Workload Identity, Pub/Sub). 2 = adds Act 2 (the partner path: Private Service Connect + Service Directory)."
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
  default     = "fleet"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{1,9}$", var.prefix))
    error_message = "prefix must be 2-10 lowercase letters or digits and start with a letter."
  }
}

variable "region" {
  description = "Region for the cluster, the partner path and the CA pool."
  type        = string
  default     = "europe-west1"
}

variable "zone" {
  description = "Zone for the two small VMs in Act 2 (vehicle-status producer, partner test VM)."
  type        = string
  default     = "europe-west1-b"
}

variable "k8s_namespace" {
  description = "The Kubernetes namespace the platform runs in (must match ../k8s)."
  type        = string
  default     = "fleet"
}

# ======================================================================
# PAID: Cloud Service Mesh (billed per mesh client, or included with a GKE Enterprise subscription)
# Needed for : sidecars on every service: mTLS, the authorization policy on unlock, timeouts and outlier detection
# How to get : 1. No sign-up: set enable_service_mesh = true; Terraform turns on the fleet feature with automatic
#                 (Google-managed) control plane, and the cluster joins the fleet when it's created
#              2. Label the namespace for injection (../k8s/00-namespace.yaml does it)
#              (verified 2026-12-14 against https://docs.cloud.google.com/service-mesh/docs/onboarding/provision-control-plane)
# Cost note  : per client per hour (each pod with a sidecar is a client): https://cloud.google.com/service-mesh/pricing
# Without it : Dataplane V2, Workload Identity, the Gateway and PSC all still work; the mesh steps are read-throughs
# Turn on    : enable_service_mesh = true BEFORE the first apply (the fleet default applies to clusters created after it)
# ======================================================================
variable "enable_service_mesh" {
  description = "PAID (per client). Turns on managed Cloud Service Mesh for the fleet. Set before the cluster is created."
  type        = bool
  default     = false
}

# ======================================================================
# PAID: Certificate Authority Service (billed per CA per month and per certificate)
# Needed for : the passport office: your own CA pool for workload certificates, with an SLA and your own policy
# How to get : 1. No sign-up: set enable_cas = true; Terraform creates a DevOps-tier pool and a root CA
#              2. Cloud Service Mesh must be told which CA to use when it's provisioned. Changing the CA of a running
#                 mesh is not supported, so the lab's mesh keeps its managed CA and the guide issues a workload
#                 certificate from this pool by hand to show the flow
#              (verified 2026-12-14 against https://docs.cloud.google.com/service-mesh/docs/security/certificate-authority-service)
# Cost note  : per CA per month and per certificate (DevOps tier is the cheapest): https://cloud.google.com/certificate-authority-service/pricing
# Without it : the mesh's own managed CA issues the certificates; read section 7, A4, with the episode scene
# Turn on    : enable_cas = true. Delete the same day.
# ======================================================================
variable "enable_cas" {
  description = "PAID. Creates a DevOps-tier CA pool and a self-signed root CA."
  type        = bool
  default     = false
}

variable "partner_project_accept" {
  description = "Act 2: projects allowed to connect to the vehicle-status service attachment (the accept list). Empty = this project only."
  type        = list(string)
  default     = []
}
