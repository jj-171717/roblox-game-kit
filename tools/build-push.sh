#!/usr/bin/env bash
# Checks, then writes push.rbxm where tools/push.luau reads it: Studio's content/gamekit.
set -euo pipefail
cd "$(dirname "$0")/.."
tools/check.sh
content=$(ls -td "$HOME"/.var/app/org.vinegarhq.Vinegar/data/vinegar/versions/*/content | head -n 1)/gamekit
mkdir -p "$content"
rojo=rojo
rojo --version >/dev/null 2>&1 || rojo=$(ls "$HOME"/.rokit/tool-storage/rojo-rbx/rojo/*/rojo | tail -n 1)
"$rojo" build tools/push.project.json -o "$content/push.rbxm"
