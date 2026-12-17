## Decisions

1. **Dois formatos de `sub`** em vez de trocar o repositório para o formato clássico: o formato imutável é o padrão do GitHub para repositórios novos e resiste a renomear dono ou repositório. Os IDs ficam no `terraform.tfvars`; são públicos.
2. **Bucket de state recriado**: bucket S3 não muda de região e o nome inclui a região. Sem ambientes aplicados, o bucket antigo estava vazio: `terraform state rm`, `delete-bucket` e um apply novo.
3. **Tabela de custo detalhada mantida em `sa-east-1`** como referência da composição; os totais de `us-east-1` vêm das mesmas premissas (`docs/custo-finops.md`).
