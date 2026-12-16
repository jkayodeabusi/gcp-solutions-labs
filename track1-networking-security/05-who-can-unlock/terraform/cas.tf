# Hop 2 · Certificate Authority Service (PAID, gated: see the banner in variables.tf). The passport office: a CA pool
# you own, which can issue the mesh's workload certificates. Choose it before the mesh is provisioned.

resource "google_privateca_ca_pool" "mesh" {
  count    = var.enable_cas ? 1 : 0
  name     = "${var.prefix}-mesh-pool"
  location = var.region
  tier     = "DEVOPS"

  publishing_options {
    publish_ca_cert = true
    publish_crl     = false # DevOps tier doesn't publish CRLs; certificates are short-lived instead
  }

  # THE ONE SETTING: short-lived certificates only.
  issuance_policy {
    maximum_lifetime = "86400s"
  }

  depends_on = [google_project_service.apis]
}

resource "google_privateca_certificate_authority" "root" {
  count                                  = var.enable_cas ? 1 : 0
  pool                                   = google_privateca_ca_pool.mesh[0].name
  certificate_authority_id               = "${var.prefix}-mesh-root"
  location                               = var.region
  type                                   = "SELF_SIGNED"
  deletion_protection                    = false
  skip_grace_period                      = true
  ignore_active_certificates_on_deletion = true

  config {
    subject_config {
      subject {
        organization = "Connected-car platform (T1-05 lab)"
        common_name  = "${var.prefix}-mesh-root"
      }
    }
    x509_config {
      ca_options {
        is_ca = true
      }
      key_usage {
        base_key_usage {
          cert_sign = true
          crl_sign  = true
        }
        extended_key_usage {}
      }
    }
  }

  key_spec {
    algorithm = "EC_P256_SHA256"
  }

  lifetime = "2592000s" # 30 days: it's a lab
}
