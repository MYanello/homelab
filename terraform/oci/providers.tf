provider "oci" {
  config_file_profile = "DEFAULT"
  private_key_path = "~/.oci/private.pem"
}


terraform {
  required_providers {
    oci = {
      source  = "oracle/oci"
      version = ">= 4.0"
    }
  }

  backend "s3" {
    profile = "backblaze"
    bucket  = "myanello-tf"
    key     = "terraform/oci/terraform.tfstate"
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
