resource "vault_mount" "ansible" {
  path        = "ansible"
  type        = "kv"
  description = "Ansible KV Secrets Engine"

  options = {
    version = "2"
    type    = "kv-v2"
  }
}

resource "vault_policy" "ansible" {
  name = "ansible"

  policy = <<-POL
    path "${vault_mount.ansible.path}/data/*" {
      capabilities = ["read"]
    }

    path "${vault_mount.ansible.path}/metadata/*" {
      capabilities = ["read", "list"]
    }

    path "auth/token/lookup-self" {
      capabilities = ["read"]
    }

    path "auth/token/renew-self" {
      capabilities = ["update"]
    }
  POL
}

resource "authentik_group" "ansible_appliers" {
  name = "ansible-applier"
  users = [
    data.authentik_user.marcus.id
  ]
}

resource "vault_jwt_auth_backend_role" "ansible_applier" {
  backend      = vault_jwt_auth_backend.authentik.path
  role_name    = "ansible-applier"
  role_type    = "oidc"
  user_claim   = "sub"
  groups_claim = "groups"
  oidc_scopes  = ["openid", "profile", "email", "groups"]

  bound_claims = {
    groups = authentik_group.ansible_appliers.name
  }

  allowed_redirect_uris = [
    "https://vault.yanello.net/oidc/callback",
    "https://vault.yanello.net/ui/vault/auth/authentik/oidc/callback",
    "http://localhost:8250/oidc/callback",
  ]

  token_policies          = [vault_policy.ansible.name]
  token_no_default_policy = true
}
