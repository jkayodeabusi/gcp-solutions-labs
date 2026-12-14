# Google Cloud Fraud Defense (formerly reCAPTCHA; the API, resources and Terraform names still say reCAPTCHA): the
# human test. Two keys, both for Cloud Armor ("CA") integration:
#   session  - the store's pages load it; it sets the recaptcha-ca-t cookie, a session token with a score that Cloud
#              Armor reads inline at the edge, with no extra call
#   challenge - the challenge page Cloud Armor redirects a low-score or token-less checkout to
# allow_all_domains keeps the lab simple (it runs on a bare IP). In production, list your domains instead.

resource "google_recaptcha_enterprise_key" "session" {
  display_name = "${var.prefix} T1-03 session token"

  web_settings {
    integration_type  = "SCORE"
    allow_all_domains = true
  }

  waf_settings {
    waf_service = "CA"
    waf_feature = "SESSION_TOKEN"
  }
  depends_on = [google_project_service.apis]
}

resource "google_recaptcha_enterprise_key" "challenge" {
  display_name = "${var.prefix} T1-03 challenge page"

  web_settings {
    integration_type  = "INVISIBLE"
    allow_all_domains = true
  }

  waf_settings {
    waf_service = "CA"
    waf_feature = "CHALLENGE_PAGE"
  }
  depends_on = [google_project_service.apis]
}
