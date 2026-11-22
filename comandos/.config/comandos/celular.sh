#!/bin/bash
# Abre a tela do celular no note (scrcpy): "celular apagado" desliga a tela dele
# icone: device-mobile-share
# modo: fundo
# Já aberto: só foca a janela.
id=$(niri msg --json windows | python3 -c 'import json,sys
print(next((w["id"] for w in json.load(sys.stdin) if w["title"] == "Celular"), ""))')
[ -n "$id" ] && exec niri msg action focus-window --id "$id"
extra=()
[ "$1" = apagado ] && extra=(--turn-screen-off)
if ! adb get-state >/dev/null 2>&1; then
  notify-send -i phone "Celular" "Não achei o celular: cabo ligado e Depuração USB ativa?"
  exit 1
fi
exec scrcpy --stay-awake --window-title Celular --max-size 1600 "${extra[@]}"
