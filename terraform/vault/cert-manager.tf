resource "vault_pki_secret_backend_role" "cert_manager" {
  backend           = vault_mount.pki_int.path
  name              = "${var.name}-cert-manager"
  key_type          = "any"
  key_bits          = 0
  ttl               = "7776000"
  max_ttl           = "157680000"
  allow_any_name    = true
  allow_localhost   = false
  allow_ip_sans     = false
  server_flag       = true
  client_flag       = true
  code_signing_flag = true
  require_cn        = false
  enforce_hostnames = false
}

resource "vault_policy" "cert_manager" {
  name   = "${var.name}-cert-manager"
  policy = <<-POL
    path "${vault_mount.pki_int.path}/sign/${var.name}-cert-manager" {
      capabilities = ["create", "update"]
    }
    path "${vault_mount.pki_int.path}/cert/ca" {
      capabilities = ["read"]
    }
  POL
}

resource "vault_kubernetes_auth_backend_role" "cert_manager" {
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "${var.name}-cert-manager"
  bound_service_account_names      = ["vault-issuer"]
  bound_service_account_namespaces = ["cert-manager"]
  audience                         = "vault://vault-pki-issuer"
  token_ttl                        = 3600
  token_max_ttl                    = 86400
  token_policies                   = [vault_policy.cert_manager.name]
}
