#!/bin/sh
# Pedaço direito da barra do tmux: carga da CPU e bateria (↑ carregando,
# ↓ descarregando, ● cheia/na tomada). Roda a cada status-interval.
read -r load _ < /proc/loadavg
bat=/sys/class/power_supply/BAT0
if [ -r "$bat/capacity" ]; then
    case $(cat "$bat/status") in
        C*) seta=↑ ;;
        D*) seta=↓ ;;
        *)  seta=● ;;
    esac
    printf 'load %s │ %s %s%%' "$load" "$seta" "$(cat "$bat/capacity")"
else
    printf 'load %s' "$load"
fi
