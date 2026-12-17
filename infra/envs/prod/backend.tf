# O nome do bucket depende da conta (saída state_bucket_name do bootstrap) e é passado no init:
#   terraform init -backend-config="bucket=$(terraform -chdir=../../bootstrap output -raw state_bucket_name)"
# No CI vem da variável de repositório TF_STATE_BUCKET.
terraform {
  backend "s3" {
    key          = "prod/terraform.tfstate"
    region       = "sa-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
