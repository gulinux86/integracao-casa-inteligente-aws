# Chave e região ficam em backend.hcl; o bucket vem do secret TF_STATE_BUCKET (ver backend.hcl):
#   terraform init -backend-config=backend.hcl -backend-config="bucket=..."
terraform {
  backend "s3" {
    encrypt      = true
    use_lockfile = true
  }
}
