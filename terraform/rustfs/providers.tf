terraform {
  required_providers {
    rustfs = {
      source  = "weinmann-emt/rustfs"
      version = "0.1.0"
    }
  }
}

provider "aws" {
  region                      = "us-east-1"
  profile                     = "rustfs"
  s3_use_path_style           = true
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  endpoints {
    s3 = "https://rustfs.yanello.net"
  }
}

provider "rustfs" {
  endpoint = "rustfs.yanello.net:443"
  ssl      = true
  insecure = false
  # RUSTFS_USER=admin
  # RUSTFS_SECRET=secret
}
