#!/usr/bin/env python3
"""Prova que as linhas de log JSON reais do serviço casam com os metric filters do CloudWatch.

Fonte dos padrões: infra/workload/modules/observability/metric-filters.json (a mesma que o Terraform aplica).
Fonte das linhas: saída dos testes de integração com WireMock (cenários ok, 401, 500, lento,
circuito aberto), gravada pelo Surefire em service/target/surefire-reports/*-output.txt.

Implementa o subconjunto da sintaxe de filtro JSON do CloudWatch usado no projeto:
{ $.campo OP valor && ... } com OP em =, !=, >, >=, <, <=. Sem dependências externas.

Uso: python3 scripts/check_metric_filters.py [arquivo-de-log ...]
"""
import glob
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FILTERS = ROOT / "infra/workload/modules/observability/metric-filters.json"
DEFAULT_LOGS = str(ROOT / "service/target/surefire-reports/*-output.txt")
TERM = re.compile(r'^\$\.([A-Za-z0-9_]+)\s*(=|!=|>=|<=|>|<)\s*(".*"|-?[0-9.]+)$')

# Para cada métrica: pelo menos uma linha deve casar, e nenhuma linha com estes eventos pode casar.
MUST_NOT_MATCH_EVENTS = {
    "UpstreamFailures": {"upstream_unauthorized", "circuit_open", "upstream_call"},
    "UpstreamUnauthorized": {"upstream_failure", "upstream_token_refresh", "circuit_open"},
    "CircuitOpen": {"circuit_state_change", "upstream_failure"},
    "DevicesErrors": {"upstream_failure"},
}


def parse(pattern):
    body = pattern.strip()
    if not (body.startswith("{") and body.endswith("}")):
        raise ValueError(f"padrão não é JSON: {pattern}")
    terms = []
    for raw in body[1:-1].split("&&"):
        m = TERM.match(raw.strip())
        if not m:
            raise ValueError(f"termo não suportado: {raw!r}")
        field, op, value = m.groups()
        value = value[1:-1] if value.startswith('"') else float(value)
        terms.append((field, op, value))
    return terms


def matches(terms, event):
    for field, op, expected in terms:
        if field not in event:
            return False
        actual = event[field]
        if isinstance(expected, float):
            if not isinstance(actual, (int, float)) or isinstance(actual, bool):
                return False
            ok = {"=": actual == expected, "!=": actual != expected, ">": actual > expected,
                  ">=": actual >= expected, "<": actual < expected, "<=": actual <= expected}[op]
        else:
            ok = {"=": actual == expected, "!=": actual != expected}.get(op, False)
        if not ok:
            return False
    return True


def load_events(paths):
    events = []
    for path in paths:
        for line in Path(path).read_text(encoding="utf-8", errors="replace").splitlines():
            line = line.strip()
            if line.startswith('{"timestamp"'):
                try:
                    events.append(json.loads(line))
                except json.JSONDecodeError:
                    pass
    return events


def main(argv):
    paths = argv[1:] or glob.glob(DEFAULT_LOGS)
    if not paths:
        print("Nenhum log encontrado. Rode antes: cd service && mvn -B verify", file=sys.stderr)
        return 2
    events = load_events(paths)
    filters = json.loads(FILTERS.read_text(encoding="utf-8"))
    print(f"{len(events)} linhas JSON lidas de {len(paths)} arquivo(s)\n")
    failed = False
    for f in filters:
        terms = parse(f["pattern"])
        hits = [e for e in events if matches(terms, e)]
        bad = [e for e in hits if e.get("event") in MUST_NOT_MATCH_EVENTS.get(f["name"], set())]
        value_field = f["value"][2:] if f["value"].startswith("$.") else None
        no_value = [e for e in hits if value_field and not isinstance(e.get(value_field), (int, float))]
        status = "ok" if hits and not bad and not no_value else "FALHA"
        failed |= status != "ok"
        print(f"[{status:5}] {f['name']:22} {len(hits):4} linhas  padrão: {f['pattern']}")
        if not hits:
            print("        nenhuma linha casou")
        if bad:
            print(f"        casou com eventos proibidos: {sorted({e['event'] for e in bad})}")
        if no_value:
            print(f"        {len(no_value)} linhas sem valor numérico em {value_field}")
    print("\nResultado:", "FALHOU" if failed else "todos os metric filters casam com logs reais")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
