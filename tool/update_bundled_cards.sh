#!/usr/bin/env bash
# Refreshes the card list shipped with the app, used when the server cannot be
# reached. Run it before a release.
set -euo pipefail

base_url="${1:-https://jeu.essentiel-app.com}"
out="$(dirname "$0")/../assets/data/cards.json"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

curl -fsS "$base_url/api/categories?refresh=true" -o "$tmp/categories.json"
curl -fsS "$base_url/api/questions?refresh=true" -o "$tmp/questions.json"

# One card per line, so that changes are readable in diffs
python3 -I - "$tmp" "$out" <<'PY'
import json, sys

tmp, out = sys.argv[1:]
data = {}
for name in ("categories", "questions"):
    with open(f"{tmp}/{name}.json", encoding="utf-8") as f:
        data[name] = json.load(f)[name]
    if not data[name]:
        sys.exit(f"The server returned no {name}: keeping the current file")

def lines(items):
    return ",\n".join("    " + json.dumps(i, ensure_ascii=False) for i in items)

with open(out, "w", encoding="utf-8") as f:
    f.write('{\n  "categories": [\n' + lines(data["categories"]) +
            '\n  ],\n  "questions": [\n' + lines(data["questions"]) + "\n  ]\n}\n")
print(f"{len(data['questions'])} cards in {len(data['categories'])} categories")
PY
