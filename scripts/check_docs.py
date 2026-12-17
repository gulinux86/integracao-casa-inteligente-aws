#!/usr/bin/env python3
"""Confere a documentação: links relativos e âncoras entre arquivos .md, âncoras do runbook usadas
nas descrições dos alarmes do Terraform e ausência de marcadores de pendência.

Âncoras seguem a regra do GitHub: minúsculas, remove pontuação (mantém letras com acento,
dígitos, hífen e sublinhado), espaços viram hífen.

Uso: python3 scripts/check_docs.py
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKIP = {".git", ".terraform", "target", "node_modules", ".claude", "dist"}
LINK = re.compile(r"(?<!!)\[[^\]]*\]\(([^)\s]+)\)|!\[[^\]]*\]\(([^)\s]+)\)")
HEADING = re.compile(r"^#{1,6}\s+(.*?)\s*#*\s*$")
PENDING = re.compile(r"\bTODO\b|\bTBD\b|\bFIXME\b|[Pp]reencher")


def files(pattern):
    return [p for p in ROOT.rglob(pattern) if not SKIP.intersection(p.relative_to(ROOT).parts)]


def slug(text):
    text = re.sub(r"`|\*\*|\*|_(?=\w)", "", text).strip().lower()
    text = re.sub(r"[^\w\- ]", "", text, flags=re.UNICODE)
    return text.replace(" ", "-")


def anchors(md):
    out, in_code = set(), False
    for line in md.read_text(encoding="utf-8").splitlines():
        if line.startswith("```"):
            in_code = not in_code
        m = None if in_code else HEADING.match(line)
        if m:
            out.add(slug(m.group(1)))
    return out


def main():
    errors = []
    mds = files("*.md")
    cache = {}
    for md in mds:
        text, in_code = [], False
        for line in md.read_text(encoding="utf-8").splitlines():
            if line.startswith("```"):
                in_code = not in_code
                continue
            if not in_code:
                text.append(line)
        for m in LINK.finditer("\n".join(text)):
            target = m.group(1) or m.group(2)
            if re.match(r"^(https?:|mailto:)", target):
                continue
            path, _, frag = target.partition("#")
            dest = (md.parent / path).resolve() if path else md
            if not dest.exists():
                errors.append(f"{md.relative_to(ROOT)}: link quebrado -> {target}")
                continue
            if frag and dest.suffix == ".md":
                cache.setdefault(dest, anchors(dest))
                if frag not in cache[dest]:
                    errors.append(f"{md.relative_to(ROOT)}: âncora inexistente -> {target}")
    runbook = ROOT / "docs/runbook.md"
    rb = anchors(runbook)
    for tf in files("*.tf"):
        for frag in re.findall(r"runbook_url\}#([^\"\s]+)", tf.read_text(encoding="utf-8")):
            if frag not in rb:
                errors.append(f"{tf.relative_to(ROOT)}: âncora do runbook inexistente -> #{frag}")
    checked = ["*.md", "*.tf", "*.tfvars", "*.yml", "*.yaml", "*.java", "*.py", "Makefile", "Dockerfile", "*.json", "*.mmd"]
    for pattern in checked:
        for f in files(pattern):
            if f.resolve() == Path(__file__).resolve() or "openspec/changes/archive" in str(f) or f.name == "config.yaml":
                continue
            for n, line in enumerate(f.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
                if PENDING.search(line):
                    errors.append(f"{f.relative_to(ROOT)}:{n}: marcador de pendência: {line.strip()[:80]}")
    print(f"{len(mds)} arquivos .md verificados; âncoras do runbook nos alarmes verificadas.")
    for e in errors:
        print("ERRO", e)
    print("Resultado:", "FALHOU" if errors else "ok")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
