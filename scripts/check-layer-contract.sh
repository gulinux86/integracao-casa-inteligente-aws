#!/usr/bin/env bash
# Confere o contrato entre as camadas foundation e workload.
#
# O workload lê as saídas do foundation por terraform_remote_state. Esse vínculo só existe
# na hora do plan: renomear ou apagar uma saída passa no fmt, no validate, no tflint e nos
# scanners, e só quebra no plan do workload.
#
# Compara duas listas de nomes, sem credencial, provider nem state: as saídas que o
# workload usa (local.foundation.<nome> ou data.terraform_remote_state.foundation.outputs.<nome>)
# e as saídas declaradas em infra/foundation/outputs.tf.
#
# LIMITE, de propósito: confere só nomes. Uma saída que mantém o nome e muda de tipo ou de
# significado ainda passa.
set -euo pipefail

cd "$(dirname "$0")/.."

FOUNDATION_OUTPUTS="infra/foundation/outputs.tf"
WORKLOAD_DIR="infra/workload"

[ -f "$FOUNDATION_OUTPUTS" ] || { echo "não encontrado: $FOUNDATION_OUTPUTS" >&2; exit 2; }

declared=$(grep -oE '^output "[^"]+"' "$FOUNDATION_OUTPUTS" | sed -E 's/^output "([^"]+)"/\1/' | sort -u)

# Só os .tf da raiz do workload: os módulos recebem valores por variável e não leem o state.
referenced=$( (grep -hoE 'local\.foundation\.[a-zA-Z0-9_]+' "$WORKLOAD_DIR"/*.tf || true; \
               grep -hoE 'terraform_remote_state\.foundation\.outputs\.[a-zA-Z0-9_]+' "$WORKLOAD_DIR"/*.tf || true) \
  | sed -E 's/.*\.([a-zA-Z0-9_]+)$/\1/' | grep -vx 'outputs' | sort -u)

if [ -z "$referenced" ]; then
  echo "Nenhuma saída do foundation usada em $WORKLOAD_DIR: o contrato não pode ser conferido." >&2
  exit 1
fi

missing=$(comm -23 <(echo "$referenced") <(echo "$declared"))

if [ -n "$missing" ]; then
  echo "O workload usa saídas que o foundation não declara em $FOUNDATION_OUTPUTS:" >&2
  while read -r name; do echo "  - $name" >&2; done <<< "$missing"
  exit 1
fi

echo "Contrato foundation -> workload ok: $(wc -l <<< "$referenced" | tr -d ' ') saídas usadas, todas declaradas."
