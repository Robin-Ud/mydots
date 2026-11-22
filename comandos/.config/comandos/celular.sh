#!/bin/bash
# Tela do celular no note (scrcpy): "celular apagado", ou "celular dragon" abre o app numa tela só do note
# icone: device-mobile-share
# modo: fundo
#   celular          espelho normal
#   celular apagado  espelho com a tela do celular preta (o toque nela continua valendo)
#   celular NOME     abre o app cujo nome começa com NOME numa tela virtual, com a tela do
#                    celular preta: toque acidental nela cai na tela inicial, não no app.
#                    Não trave o celular: o bloqueio congela a tela virtual (testado 2026-11-22).
# Já aberto: só foca a janela.
id=$(niri msg --json windows | python3 -c 'import json,sys
print(next((w["id"] for w in json.load(sys.stdin) if w["title"] == "Celular"), ""))')
[ -n "$id" ] && exec niri msg action focus-window --id "$id"
if ! adb get-state >/dev/null 2>&1; then
  notify-send -i phone "Celular" "Não achei o celular: cabo ligado e Depuração USB ativa?"
  exit 1
fi
opcoes=(--stay-awake --window-title Celular --max-size 1600)
case "${1:-}" in
  "") ;;
  apagado) opcoes+=(--turn-screen-off) ;;
  # --no-vd-destroy-content: fechou a janela, o app volta pra tela do celular em vez de morrer
  *) opcoes+=(--new-display --no-vd-system-decorations --no-vd-destroy-content --turn-screen-off "--start-app=?$*") ;;
esac
exec scrcpy "${opcoes[@]}"
