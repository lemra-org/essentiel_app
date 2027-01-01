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
import json, os, sys

tmp, out = sys.argv[1:]
data = {}
for name in ("categories", "questions"):
    with open(f"{tmp}/{name}.json", encoding="utf-8") as f:
        data[name] = json.load(f)[name]

# Same rule as the app: something must be playable
names = {c.get("name") for c in data["categories"]}
if not any((q.get("question") or "").strip() and q.get("category") in names
           for q in data["questions"]):
    sys.exit("The server returned no card to play: keeping the current file")

def lines(items):
    return ",\n".join("    " + json.dumps(i, ensure_ascii=False) for i in items)

# Replaced in one step, so that an interrupted run leaves the current file whole
with open(out + ".tmp", "w", encoding="utf-8") as f:
    f.write('{\n  "categories": [\n' + lines(data["categories"]) +
            '\n  ],\n  "questions": [\n' + lines(data["questions"]) + "\n  ]\n}\n")
os.replace(out + ".tmp", out)
print(f"{len(data['questions'])} cards in {len(data['categories'])} categories")
PY
