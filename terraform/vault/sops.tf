resource "vault_mount" "sops" {
  path        = "sops"
  type        = "transit"
  description = "SOPS Transit Secrets Engine"
}

resource "vault_transit_secret_backend_key" "sops" {
  name       = "sops-default-key"
  backend    = vault_mount.transit.path
  type       = "aes256-gcm96"
  exportable = false
}

resource "vault_policy" "sops" {
  name = "sops"

  policy = <<-POL
    path "${vault_mount.sops.path}/encrypt/${vault_transit_secret_backend_key.sops.name}" {
      capabilities = ["update"]
    }

    path "${vault_mount.sops.path}/decrypt/${vault_transit_secret_backend_key.sops.name}" {
      capabilities = ["update"]
    }


    path "${vault_mount.sops.path}/metadata/*" {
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

resource "authentik_group" "sops_appliers" {
  name = "sops-applier"
  users = [
    data.authentik_user.marcus.id
  ]
}

resource "vault_jwt_auth_backend_role" "sops_applier" {
  backend      = vault_jwt_auth_backend.authentik.path
  role_name    = "sops-applier"
  role_type    = "oidc"
  user_claim   = "sub"
  groups_claim = "groups"
  oidc_scopes  = ["openid", "profile", "email", "groups"]

  bound_claims = {
    groups = authentik_group.sops_appliers.name
  }

  allowed_redirect_uris = [
    "https://vault.yanello.net/oidc/callback",
    "https://vault.yanello.net/ui/vault/auth/authentik/oidc/callback",
    "http://localhost:8250/oidc/callback",
  ]

  token_policies          = [vault_policy.sops.name]
  token_no_default_policy = true
}
