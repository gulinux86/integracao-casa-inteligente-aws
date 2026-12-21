# Configuração parcial: chave e região vêm de environments/<env>/backend.hcl e o bucket do
# secret TF_STATE_BUCKET (ver o backend.hcl):
#   terraform init -backend-config=environments/<env>/backend.hcl -backend-config="bucket=..."
terraform {
  backend "s3" {
    encrypt      = true
    use_lockfile = true
  }
}
