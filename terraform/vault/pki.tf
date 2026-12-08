resource "vault_mount" "pki" {
  path                      = "pki"
  type                      = "pki"
  description               = "Yanello root certificate authority"
  default_lease_ttl_seconds = 315360000
  max_lease_ttl_seconds     = 315360000
}

resource "vault_pki_secret_backend_root_cert" "root" {
  backend              = vault_mount.pki.path
  type                 = "internal"
  common_name          = "yanello-root-ca"
  ttl                  = "87600h"
  format               = "pem"
  private_key_format   = "der"
  key_type             = "ec"
  key_bits             = 256
  max_path_length      = 1
  exclude_cn_from_sans = true
}

resource "vault_mount" "pki_int" {
  path                      = "pki_int"
  type                      = "pki"
  description               = "Yanello intermediate certificate authority"
  default_lease_ttl_seconds = 43200
  max_lease_ttl_seconds     = 157680000
  allowed_response_headers  = ["Location", "Replay-Nonce", "Link"]
}

resource "vault_pki_secret_backend_intermediate_cert_request" "intermediate" {
  backend     = vault_mount.pki_int.path
  type        = "internal"
  common_name = "yanello-intermediate-ca1"
  key_type    = "ec"
  key_bits    = 256
}

resource "vault_pki_secret_backend_root_sign_intermediate" "intermediate" {
  backend              = vault_mount.pki.path
  csr                  = vault_pki_secret_backend_intermediate_cert_request.intermediate.csr
  common_name          = "yanello-intermediate-ca1"
  ttl                  = "43800h"
  max_path_length      = 0
  use_csr_values       = true
  exclude_cn_from_sans = true
  depends_on           = [vault_pki_secret_backend_root_cert.root]
}

resource "vault_pki_secret_backend_intermediate_set_signed" "intermediate" {
  backend     = vault_mount.pki_int.path
  certificate = vault_pki_secret_backend_root_sign_intermediate.intermediate.certificate
}

resource "vault_pki_secret_backend_config_urls" "pki_int" {
  backend = vault_mount.pki_int.path
  issuing_certificates = [
    "https://vault.yanello.net/v1/pki_int/ca"
  ]
  crl_distribution_points = [
    "https://vault.yanello.net/v1/pki_int/crl"
  ]
}

resource "vault_pki_secret_backend_config_cluster" "pki_int" {
  backend  = vault_mount.pki_int.path
  path     = "https://vault.yanello.net/v1/pki_int"
  aia_path = "https://vault.yanello.net/v1/pki_int"
}

resource "vault_pki_secret_backend_config_acme" "pki_int" {
  backend                  = vault_mount.pki_int.path
  enabled                  = true
  allowed_issuers          = ["*"]
  allowed_roles            = ["pikvm"]
  allow_role_ext_key_usage = false
  default_directory_policy = "forbid"
  dns_resolver             = ""
  eab_policy               = "not-required"

  depends_on = [vault_pki_secret_backend_config_cluster.pki_int]
}

output "pki_root_ca_certificate" {
  description = "PEM encoded Vault PKI root CA certificate"
  value       = vault_pki_secret_backend_root_cert.root.certificate
}

output "pki_intermediate_ca_certificate" {
  description = "PEM encoded Vault PKI intermediate CA certificate"
  value       = vault_pki_secret_backend_root_sign_intermediate.intermediate.certificate
}
