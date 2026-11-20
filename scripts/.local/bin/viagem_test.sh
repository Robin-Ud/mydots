#!/bin/bash
# Testes do viagem: comandos falsos no PATH só anotam a chamada num log.
# Uso: bash viagem_test.sh

set -u
AQUI=$(cd "$(dirname "$0")" && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
FALHAS=0

mkdir -p "$TMP/bin" "$TMP/run"
touch "$TMP/run/niri.wayland-1.123.sock"
for c in sudo setfont brightnessctl tmux; do
    printf '#!/bin/bash\necho "%s $*" >> "$LOG"\n' "$c" > "$TMP/bin/$c"
done
cat > "$TMP/bin/tty" <<'X'
#!/bin/bash
echo "$FAKE_TTY"
X
cat > "$TMP/bin/systemctl" <<'X'
#!/bin/bash
echo "systemctl $*" >> "$LOG"
[ "$*" = "--user is-active --quiet niri.service" ] && exit "$NIRI_PARADO"
exit 0
X
cat > "$TMP/bin/niri" <<'X'
#!/bin/bash
printf 'Window ID 1:\n  Title: a\nWindow ID 2:\n  Title: b\n'
X
chmod +x "$TMP/bin/"*

roda() {  # roda <tty> <niri parado 0/1> <resposta> [args...]
    local t=$1 parado=$2 resp=$3; shift 3
    : > "$TMP/log"
    printf '%s\n' "$resp" | env -u TMUX PATH="$TMP/bin:$PATH" LOG="$TMP/log" \
        FAKE_TTY="$t" NIRI_PARADO="$parado" XDG_RUNTIME_DIR="$TMP/run" \
        bash "$AQUI/viagem" "$@" > "$TMP/saida" 2>&1
}

confere() {  # confere <nome> <esperado>
    local obtido; obtido=$(cat "$TMP/log")
    if [ "$obtido" = "$2" ]; then echo "ok   $1"
    else echo "FALHA $1"; diff <(echo "$2") <(echo "$obtido"); FALHAS=$((FALHAS+1)); fi
}

roda "/dev/pts/3" 0 s
confere "recusa fora do TTY" ""
grep -q "rode num TTY" "$TMP/saida" && echo "ok   explica por quê" || { echo "FALHA mensagem"; FALHAS=$((FALHAS+1)); }

roda "/dev/tty3" 0 n
confere "cancela com n" "systemctl --user is-active --quiet niri.service"
grep -q "2 janela" "$TMP/saida" && echo "ok   conta as janelas" || { echo "FALHA contagem"; cat "$TMP/saida"; FALHAS=$((FALHAS+1)); }

roda "/dev/tty3" 0 s
confere "fluxo completo" "systemctl --user is-active --quiet niri.service
systemctl --user stop niri.service
sudo systemctl stop gdm
setfont -d eurlatgr
brightnessctl -q set 30%
tmux new -A -s viagem"

roda "/dev/tty3" 1 ""
confere "niri já fechado não pergunta" "systemctl --user is-active --quiet niri.service
sudo systemctl stop gdm
setfont -d eurlatgr
brightnessctl -q set 30%
tmux new -A -s viagem"

roda "/dev/pts/3" 0 "" volta
confere "volta religa o gdm" "sudo systemctl start gdm"

[ "$FALHAS" -eq 0 ] && echo "tudo ok" || { echo "$FALHAS falha(s)"; exit 1; }
