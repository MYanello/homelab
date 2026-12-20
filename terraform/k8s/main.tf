locals {
  control_plane_nodes = toset(["pc3", "pc4", "pc5"])
  worker_nodes        = toset(["proxmox-worker", "marcus-server"])
  pi_nodes            = toset(["pi0", "pi1", "pi2"])

  kvm_labels = {
    "yanello.net/kvm" = "true"
  }

  node_specific_labels = {
    marcus-server = {
      "yanello.net/coral-tpu" = "true"
    }
  }
}

provider "kubernetes" {
  config_path    = "~/.kube/config"
  config_context = "homecontext"
}

terraform {
  backend "s3" {
    profile = "backblaze"
    bucket  = "myanello-tf"
    key     = "terraform/k8s/tf.tfstate"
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

resource "kubernetes_labels" "node" {
  for_each = local.worker_nodes

  api_version = "v1"
  kind        = "Node"
  metadata {
    name = each.key
  }
  labels = merge(local.kvm_labels, lookup(local.node_specific_labels, each.key, {}))
}

resource "kubernetes_node_taint" "pi" {
  for_each = local.pi_nodes

  metadata {
    name = each.key
  }
  taint {
    key    = "yanello.net/pi"
    value  = "true"
    effect = "NoSchedule"
  }
}

resource "kubernetes_node_taint" "control_plane" {
  for_each = local.control_plane_nodes

  metadata {
    name = each.key
  }
  taint {
    key    = "node-role.kubernetes.io/control-plane"
    value  = "true"
    effect = "NoSchedule"
  }
}
