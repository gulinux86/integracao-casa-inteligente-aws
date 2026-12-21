# O bucket não fica aqui: o nome inclui o ID da conta AWS e o repositório é público.
# Ele vem no init, do secret TF_STATE_BUCKET no CI ou da saída do bootstrap localmente:
#   terraform -chdir=infra/foundation init -reconfigure -backend-config=environments/prod/backend.hcl \
#     -backend-config="bucket=$(terraform -chdir=infra/bootstrap output -raw state_bucket_name)"
key    = "foundation/prod/terraform.tfstate"
region = "us-east-1"
