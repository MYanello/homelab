terraform {
  required_providers {
    oci = {
      source  = "oracle/oci"
      version = ">= 4.0"
    }
    vault = {
      source  = "hashicorp/vault"
      version = ">= 5.0.0"
    }
    sops = {
      source  = "carlpett/sops"
      version = "~> 1.4.0"
    }
    authentik = {
      source  = "goauthentik/authentik"
      version = ">= 2026.5.1"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.30.0"
    }
  }
  backend "s3" {
    profile = "backblaze"
    bucket  = "myanello-tf"
    key     = "terraform/vault/terraform.tfstate"
    endpoints = {
      s3 = "https://s3.us-west-004.backblazeb2.com"
    }
    region                      = "us-west-004"
    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    use_path_style              = true
  }
}

provider "vault" {
  address = "https://vault.yanello.net"
  # token is automatically read from VAULT_TOKEN environment variable
}

provider "authentik" {
  url = "https://authentik.yanello.net"
  # token is automatically read from AUTHENTIK_TOKEN environment variable
}

provider "kubernetes" {
  config_path    = "~/.kube/config"
  config_context = "homecontext"
}

provider "oci" {
  tenancy_ocid     = "ocid1.tenancy.oc1..aaaaaaaa5aldbivmebhqotrzcy6gdh54cwrdyoc2httxcnxetpvsqic7rvtq"
  user_ocid        = "ocid1.user.oc1..aaaaaaaakfe6mukfk43qlbvnwsajk2qpatdxihiipbb67556ur3ei2c2nv7a"
  fingerprint      = "07:8e:07:f2:d2:a9:7e:f9:e5:25:fb:a1:b6:0b:6d:46"
  private_key_path = "~/.oci/private.pem"
  region           = "us-ashburn-1"
}
