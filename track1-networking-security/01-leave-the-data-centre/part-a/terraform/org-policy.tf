# =============================================================================================
# SERVICE 2 · Organization Policy Service
# Job      : decides what can be done at all, by anyone, even a project owner.
# Stops    : the hurried engineer: a public IP, a wrong-continent dataset, the open default network.
# Hands to : a guarantee. The only VPC is the one we build, and nothing on it gets a public IP.
# Setting  : compute.managed.vmExternalIpAccess enforced. It is NOT retroactive: inventory what exists first.
# Sources  : https://docs.cloud.google.com/compute/docs/access/managed-constraints
#            https://docs.cloud.google.com/organization-policy/reference/org-policy-constraints
# =============================================================================================

# The managed constraint (replaces the legacy compute.vmExternalIpAccess). Denies creating or updating VMs with
# IPv4 external IPs. Exceptions are made with tags and conditional rules, not by switching it off.
resource "google_org_policy_policy" "no_vm_external_ip" {
  count  = local.policies_on ? 1 : 0
  name   = "${local.policy_parent}/policies/compute.managed.vmExternalIpAccess"
  parent = local.policy_parent

  spec {
    rules {
      enforce = "TRUE"
    }
  }

  depends_on = [google_project_service.runner]
}

resource "google_org_policy_policy" "resource_locations" {
  count  = local.policies_on ? 1 : 0
  name   = "${local.policy_parent}/policies/gcp.resourceLocations"
  parent = local.policy_parent

  spec {
    rules {
      values {
        allowed_values = var.allowed_locations
      }
    }
  }

  depends_on = [google_project_service.runner]
}

# Legacy boolean constraint (no managed form was listed when this lab was built, 2026-12-03).
# It only acts when a project is created, so in project-only mode delete the default network by hand (guide, step A3).
resource "google_org_policy_policy" "skip_default_network" {
  count  = local.policies_on ? 1 : 0
  name   = "${local.policy_parent}/policies/compute.skipDefaultNetworkCreation"
  parent = local.policy_parent

  spec {
    rules {
      enforce = "TRUE"
    }
  }

  depends_on = [google_project_service.runner]
}

# Policy changes take a few minutes to reach every service. Wait before creating the projects they must govern.
resource "time_sleep" "policy_propagation" {
  count           = local.org_mode ? 1 : 0
  create_duration = "120s"
  depends_on = [
    google_org_policy_policy.no_vm_external_ip,
    google_org_policy_policy.resource_locations,
    google_org_policy_policy.skip_default_network,
  ]
}
