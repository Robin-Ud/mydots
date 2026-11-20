#!/bin/bash
# Testes do viagem: comandos falsos no PATH só anotam a chamada num log.
# Uso: bash viagem_test.sh

set -u
AQUI=$(cd "$(dirname "$0")" && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
FALHAS=0
EU=$(id -un)

mkdir -p "$TMP/bin" "$TMP/run"
touch "$TMP/run/niri.wayland-1.123.sock"
for c in setfont brightnessctl tmux bash sleep; do
    printf '#!/bin/sh\necho "%s $*" >> "$LOG"\n' "$c" > "$TMP/bin/$c"
done
cat > "$TMP/bin/systemctl" <<'X'
#!/bin/sh
echo "systemctl $*" >> "$LOG"
case "$*" in
    "--user is-active --quiet niri.service") exit "$NIRI_PARADO" ;;
    "is-active --quiet viagem@"*)            exit "$VIAGEM_PARADO" ;;
esac
exit 0
X
cat > "$TMP/bin/busctl" <<'X'
#!/bin/sh
case "$1" in
    get-property) echo "s \"$SESSAO\"" ;;
    *)            echo "busctl $*" | sed 's/User[0-9]*/UserN/' >> "$LOG" ;;
esac
X
cat > "$TMP/bin/niri" <<'X'
#!/bin/sh
printf 'Window ID 1:\n  Title: a\nWindow ID 2:\n  Title: b\n'
X
chmod +x "$TMP/bin/"*

roda() {  # roda <niri parado 0/1> <viagem parado 0/1> <resposta> [args...]
    local parado=$1 vparado=$2 resp=$3; shift 3
    : > "$TMP/log"
    # bash do sistema roda o script; o "bash" falso só serve pro `bash -l` do console
    printf '%s\n' "$resp" | env PATH="$TMP/bin:$PATH" LOG="$TMP/log" SESSAO="${SESSAO:-niri}" \
        NIRI_PARADO="$parado" VIAGEM_PARADO="$vparado" XDG_RUNTIME_DIR="$TMP/run" \
        "$BASH" "$AQUI/viagem" "$@" > "$TMP/saida" 2>&1
}

confere() {  # confere <nome> <esperado>
    local obtido; obtido=$(cat "$TMP/log")
    if [ "$obtido" = "$2" ]; then echo "ok   $1"
    else echo "FALHA $1"; diff <(echo "$2") <(echo "$obtido"); FALHAS=$((FALHAS+1)); fi
}

roda 0 1 n
confere "cancela com n" "systemctl is-active --quiet viagem@$EU.service
systemctl --user is-active --quiet niri.service"
grep -q "2 janela" "$TMP/saida" && echo "ok   conta as janelas" || { echo "FALHA contagem"; cat "$TMP/saida"; FALHAS=$((FALHAS+1)); }

roda 0 1 s
confere "entra com s" "systemctl is-active --quiet viagem@$EU.service
systemctl --user is-active --quiet niri.service
systemctl start --no-block viagem@$EU.service"

roda 1 1 ""
confere "sem niri não pergunta" "systemctl is-active --quiet viagem@$EU.service
systemctl --user is-active --quiet niri.service
systemctl start --no-block viagem@$EU.service"

roda 0 0 ""
confere "já no modo viagem não faz nada" "systemctl is-active --quiet viagem@$EU.service"

roda 0 1 "" volta
confere "volta religa o gdm" "systemctl start --no-block gdm.service"

roda 0 1 "" login
confere "login pede o serviço e segura a sessão" "systemctl start --no-block viagem@$EU.service
sleep 60"

# O gdm embrulha o Exec em "..." antes de repassar: aspa dupla nele quebra a sessão.
DESKTOP="$AQUI/../../../sistema/viagem.desktop"
if grep '^Exec=' "$DESKTOP" | grep -q '"'; then
    echo "FALHA Exec do viagem.desktop tem aspa dupla"; FALHAS=$((FALHAS+1))
else echo "ok   Exec do viagem.desktop sem aspa dupla"; fi

roda 0 1 "" console
confere "console: fonte, brilho, tmux, shell e volta" "setfont -d eurlatgr
brightnessctl -q set 30%
tmux new -A -s viagem
bash -l
systemctl start --no-block gdm.service"

SESSAO=viagem roda 0 1 "" console
confere "console desmarca a sessão viagem do login" "busctl call org.freedesktop.Accounts /org/freedesktop/Accounts/UserN org.freedesktop.Accounts.User SetSession s niri
setfont -d eurlatgr
brightnessctl -q set 30%
tmux new -A -s viagem
bash -l
systemctl start --no-block gdm.service"

[ "$FALHAS" -eq 0 ] && echo "tudo ok" || { echo "$FALHAS falha(s)"; exit 1; }
