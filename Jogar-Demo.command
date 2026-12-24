#!/bin/bash
set -e
cd -- "$(dirname -- "$0")"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$GODOT" ]]; then
  GODOT="$(command -v godot || command -v godot4 || true)"
fi
if [[ -z "$GODOT" || ! -x "$GODOT" ]]; then
  printf '\nGodot 4 não encontrado. Abra project.godot no Godot, depois scenes/demo_visual_v2.tscn e pressione Cmd+R.\n'
  exit 1
fi
if [[ ! -d .godot/editor ]]; then
  printf 'Preparando importação dos arquivos…\n'
  "$GODOT" --headless --editor --path "$PWD" --import --quit
fi
exec "$GODOT" --path "$PWD" res://scenes/demo_visual_v2.tscn
