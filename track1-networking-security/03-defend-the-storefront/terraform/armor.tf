# Cloud Armor: the shield at the door. One backend security policy on the store's backend service.
# Rules run lowest number first; the first match wins.
#
#   500   (PAID, enable_armor_enterprise) Adaptive Protection auto-deploy placeholder
#   1000  WAF: SQL injection (OWASP CRS 4.22), in preview mode first
#   1100  WAF: cross-site scripting (OWASP CRS 4.22), in preview mode first
#   2000  Fraud Defense: a checkout with no valid session token, or a low score, goes to the challenge page
#   3000  Rate-based ban on /checkout, keyed on the session token (break_it: keyed on IP, and rule 2000 removed)
#   4000  The flood: throttle any one client hammering the whole site
#   default allow

resource "google_compute_security_policy" "edge" {
  name        = "${var.prefix}-edge-policy"
  description = "T1-03: the shield at the door"
  type        = "CLOUD_ARMOR"

  # Where rule 2000 sends a checkout that fails the human test.
  recaptcha_options_config {
    redirect_site_key = google_recaptcha_enterprise_key.challenge.name
  }

  # Adaptive Protection: the smoke alarm. Machine learning learns this backend's normal traffic and alerts on an L7
  # flood. Without Cloud Armor Enterprise you get a basic alert; with it, an attack signature, a suggested rule and
  # (below) auto-deploy.
  adaptive_protection_config {
    layer_7_ddos_defense_config {
      enable          = true
      rule_visibility = "STANDARD"

      # PAID / ENTERPRISE: see the banner on var.enable_armor_enterprise. Auto-deploy thresholds are the documented
      # defaults: load 0.8, confidence 0.5. All must be met before a suggested rule is deployed into rule 500.
      dynamic "threshold_configs" {
        for_each = var.enable_armor_enterprise ? [1] : []
        content {
          name                                    = "sale-flood"
          auto_deploy_load_threshold              = 0.8
          auto_deploy_confidence_threshold        = 0.5
          auto_deploy_impacted_baseline_threshold = 0.01
          auto_deploy_expiration_sec              = 7200
        }
      }
    }
  }

  # PAID / ENTERPRISE: the placeholder rule that suggested rules are auto-deployed into.
  dynamic "rule" {
    for_each = var.enable_armor_enterprise ? [1] : []
    content {
      priority    = 500
      action      = "deny(403)"
      description = "Adaptive Protection auto-deploy"
      match {
        expr {
          expression = "evaluateAdaptiveProtectionAutoDeploy()"
        }
      }
    }
  }

  rule {
    priority    = 1000
    action      = "deny(403)"
    preview     = var.waf_preview # the one setting: preview first, read the logs, then enforce
    description = "WAF: SQL injection (CRS 4.22)"
    match {
      expr {
        expression = "evaluatePreconfiguredWaf('sqli-v422-stable', {'sensitivity': ${var.waf_sensitivity}})"
      }
    }
  }

  rule {
    priority    = 1100
    action      = "deny(403)"
    preview     = var.waf_preview
    description = "WAF: cross-site scripting (CRS 4.22)"
    match {
      expr {
        expression = "evaluatePreconfiguredWaf('xss-v422-stable', {'sensitivity': ${var.waf_sensitivity}})"
      }
    }
  }

  # The fix from Act 3, part one: at checkout, no token (or a low score) means the challenge page. A shopper who
  # passed the challenge carries an exemption cookie and goes through.
  dynamic "rule" {
    for_each = local.fixed ? [1] : []
    content {
      priority    = 2000
      action      = "redirect"
      description = "Fraud Defense: checkout without a good session token -> challenge"
      match {
        expr {
          expression = "${local.checkout} && !token.recaptcha_exemption.valid && !(token.recaptcha_session.valid && token.recaptcha_session.score >= ${var.min_human_score})"
        }
      }
      redirect_options {
        type = "GOOGLE_RECAPTCHA"
      }
    }
  }

  # The fix from Act 3, part two: key the checkout limit on the token, so one stolen token is one client and the ban
  # fires. break_it keys it on IP: thousands of residential IPs at two requests a minute each never cross it.
  rule {
    priority    = 3000
    action      = "rate_based_ban"
    description = local.fixed ? "Checkout limit, keyed on the Fraud Defense token" : "BREAK IT: checkout limit keyed on IP only"
    match {
      expr {
        expression = local.checkout
      }
    }
    rate_limit_options {
      conform_action      = "allow"
      exceed_action       = "deny(429)"
      enforce_on_key      = local.fixed ? "HTTP_COOKIE" : "IP"
      enforce_on_key_name = local.fixed ? local.token_ck : null
      ban_duration_sec    = var.ban_seconds
      rate_limit_threshold {
        count        = var.checkout_rate_limit
        interval_sec = 60
      }
    }
  }

  # The flood: any one client over site_rate_limit a minute is throttled (429), the rest of the store stays up.
  rule {
    priority    = 4000
    action      = "throttle"
    description = "Flood: per-client throttle on the whole site"
    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = ["*"]
      }
    }
    rate_limit_options {
      conform_action = "allow"
      exceed_action  = "deny(429)"
      enforce_on_key = "IP"
      rate_limit_threshold {
        count        = var.site_rate_limit
        interval_sec = 60
      }
    }
  }

  rule {
    priority    = 2147483647
    action      = "allow"
    description = "Default: allow"
    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = ["*"]
      }
    }
  }

  depends_on = [google_project_service.apis]
}
