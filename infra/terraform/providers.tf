provider "aws" {
  region                   = var.region
  profile                  = var.aws_profile
  shared_config_files      = [pathexpand("~/.aws/config")]
  shared_credentials_files = [pathexpand("~/.aws/credentials")]
}
