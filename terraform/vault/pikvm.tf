resource "vault_pki_secret_backend_role" "pikvm" {
  backend            = vault_mount.pki_int.path
  name               = "pikvm"
  key_type           = "any"
  key_bits           = 0
  ttl                = "7776000"
  max_ttl            = "157680000"
  allowed_domains    = ["pikvm.yanello.net"]
  allow_bare_domains = true
  allow_ip_sans      = true
  server_flag        = true
  client_flag        = false
  code_signing_flag  = false
  require_cn         = false
  enforce_hostnames  = false
}
