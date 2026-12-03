# =============================================================================================
# SERVICE 4 · Cloud NGFW Essentials
# Job      : says who may talk to whom, in layers the teams can't override.
# Stops    : the lateral hop from a compromised integration app to the GPU cluster.
# Hands to : a short allow-list. The router and hybrid links carry only permitted flows.
# Setting  : secure tags (IAM-controlled), not network tags.
# Sources  : https://docs.cloud.google.com/firewall/docs/firewall-policies
#            https://docs.cloud.google.com/firewall/docs/secure-tag-best-practices
# =============================================================================================

# --- Secure tags: only principals with tagUser on a value can attach it to a VM -------------------------------

resource "google_tags_tag_key" "role" {
  parent      = local.tag_parent
  short_name  = "${var.prefix}-t101-role"
  description = "T1-01 workload role, used by Cloud NGFW rules"
  purpose     = "GCE_FIREWALL"
  purpose_data = {
    network = "${local.host_project}/${google_compute_network.prod.name}"
  }
}

resource "google_tags_tag_value" "role" {
  for_each    = toset(["integration", "gpu-training"])
  parent      = google_tags_tag_key.role.id
  short_name  = each.value
  description = "T1-01 ${each.value} workloads"
}

# --- Layer 2: the global network firewall policy on the production VPC ---------------------------------------

resource "google_compute_network_firewall_policy" "prod" {
  project     = local.host_project
  name        = "${var.prefix}-prod-fw"
  description = "T1-01 production allow-list"
  depends_on  = [google_project_service.host]
}

resource "google_compute_network_firewall_policy_association" "prod" {
  project           = local.host_project
  name              = "${var.prefix}-prod-fw-assoc"
  firewall_policy   = google_compute_network_firewall_policy.prod.name
  attachment_target = google_compute_network.prod.id
}

resource "google_compute_network_firewall_policy_rule" "iap_ssh" {
  project         = local.host_project
  firewall_policy = google_compute_network_firewall_policy.prod.name
  rule_name       = "allow-iap-ssh"
  description     = "Admin SSH only through Identity-Aware Proxy (T1-04)"
  priority        = 1000
  direction       = "INGRESS"
  action          = "allow"

  match {
    src_ip_ranges = [local.iap_range]
    layer4_configs {
      ip_protocol = "tcp"
      ports       = ["22"]
    }
  }
}

# The lateral hop, named and logged: integration apps never reach the GPU cluster, on any port.
resource "google_compute_network_firewall_policy_rule" "deny_lateral_hop" {
  project         = local.host_project
  firewall_policy = google_compute_network_firewall_policy.prod.name
  rule_name       = "deny-integration-to-gpu"
  description     = "Stops the lateral hop from a compromised integration app"
  priority        = 1100
  direction       = "INGRESS"
  action          = "deny"
  enable_logging  = true

  target_secure_tags {
    name = google_tags_tag_value.role["gpu-training"].id
  }

  match {
    src_secure_tags {
      name = google_tags_tag_value.role["integration"].id
    }
    layer4_configs {
      ip_protocol = "all"
    }
  }
}

# Internal ping, so the lab can show the deny above is a rule and not just the implied deny.
resource "google_compute_network_firewall_policy_rule" "internal_icmp" {
  project         = local.host_project
  firewall_policy = google_compute_network_firewall_policy.prod.name
  rule_name       = "allow-internal-icmp"
  priority        = 1200
  direction       = "INGRESS"
  action          = "allow"
  enable_logging  = true

  match {
    src_ip_ranges = ["10.0.0.0/8", "192.168.10.0/24"]
    layer4_configs {
      ip_protocol = "icmp"
    }
  }
}

# --- Layer 1 (org mode): a hierarchical policy on the lab folder, evaluated first, that teams can't override ---
# Cost note: hierarchical firewall policies may be billed per VM. Check https://cloud.google.com/firewall/pricing

resource "google_compute_firewall_policy" "guardrails" {
  count       = local.org_mode ? 1 : 0
  parent      = google_folder.lab[0].name
  short_name  = "${var.prefix}-t101-guardrails"
  description = "T1-01 folder guardrails"
}

resource "google_compute_firewall_policy_association" "guardrails" {
  count             = local.org_mode ? 1 : 0
  name              = "${var.prefix}-t101-guardrails-lab"
  firewall_policy   = google_compute_firewall_policy.guardrails[0].id
  attachment_target = google_folder.lab[0].name
}

# IAP SSH is handed down to the VPC policy to decide (goto_next) ...
resource "google_compute_firewall_policy_rule" "iap_next" {
  count           = local.org_mode ? 1 : 0
  firewall_policy = google_compute_firewall_policy.guardrails[0].id
  description     = "IAP TCP forwarding: let the VPC-level policy decide"
  priority        = 100
  direction       = "INGRESS"
  action          = "goto_next"

  match {
    src_ip_ranges = [local.iap_range]
    layer4_configs {
      ip_protocol = "tcp"
      ports       = ["22"]
    }
  }
}

# ... and admin ports from anywhere else are denied for every project in the folder. No team can allow them.
resource "google_compute_firewall_policy_rule" "deny_admin_ports" {
  count           = local.org_mode ? 1 : 0
  firewall_policy = google_compute_firewall_policy.guardrails[0].id
  description     = "No SSH or RDP from the internet, in any project under the lab folder"
  priority        = 200
  direction       = "INGRESS"
  action          = "deny"
  enable_logging  = true

  match {
    src_ip_ranges = ["0.0.0.0/0"]
    layer4_configs {
      ip_protocol = "tcp"
      ports       = ["22", "3389"]
    }
  }
}
