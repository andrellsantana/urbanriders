#!/usr/bin/env bash
# Pipeline de verificação visual (inspirado no jogo de tanques):
#   1) roda os testes automáticos;
#   2) captura personagens e cenas do jogo na versão ATUAL;
#   3) captura as mesmas imagens na versão de referência (padrão: branch main) e
#   4) monta um quadro "antes x depois" em capturas/<data>/comparacao_*.png.
# Uso: ./tools/capturar.sh [referencia-git] [estilo]
#   GODOT=/caminho/godot ./tools/capturar.sh claude/adoring-mccarthy-f6kfvr cartoon
# No Mac roda direto; em Linux sem tela, usa xvfb-run automaticamente.
set -euo pipefail
cd "$(dirname "$0")/.."
REF="${1:-claude/adoring-mccarthy-f6kfvr}"
STYLE="${2:-cartoon}"
GODOT="${GODOT:-$(command -v godot || echo /Applications/Godot.app/Contents/MacOS/Godot)}"
OUT="capturas/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT/depois" "$OUT/antes"

run_godot() {
  if [[ "$(uname)" == "Linux" && -z "${DISPLAY:-}" ]]; then
    xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --rendering-driver opengl3 "$@"
  else
    "$GODOT" "$@"
  fi
}

capture() { # $1 = pasta do projeto, $2 = saída
  (cd "$1" && "$GODOT" --headless --import >/dev/null 2>&1 || true)
  for tool in capture_riders capture_game; do
    if [[ -f "$1/tools/$tool.gd" ]]; then
      (cd "$1" && run_godot -s "res://tools/$tool.gd" -- "$2" "$STYLE" >/dev/null 2>&1) || echo "aviso: $tool falhou em $1"
    fi
  done
}

echo "== Testes"
GODOT="$GODOT" ./tests/run_tests.sh | tail -1

echo "== Capturas da versão atual"
capture "$PWD" "$PWD/$OUT/depois"

echo "== Capturas da referência ($REF)"
TMP="$(mktemp -d)"
git worktree add -q --detach "$TMP" "$REF"
# A referência usa as ferramentas de captura atuais, para comparar o mesmo enquadramento.
mkdir -p "$TMP/tools"
cp tools/capture_riders.gd tools/capture_game.gd "$TMP/tools/"
capture "$TMP" "$PWD/$OUT/antes"
git worktree remove --force "$TMP"

echo "== Comparações"
python3 tools/comparar.py "$OUT"
echo "Pronto: $OUT"
