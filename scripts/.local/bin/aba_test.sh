#!/usr/bin/env bash
# Testes do `aba` no tmux, num servidor próprio (socket temporário): não toca
# na sessão que estiver aberta. Rodar: bash aba_test.sh
set -uo pipefail
cd "$(dirname "$0")"
ABA=$PWD/aba
dir=$(mktemp -d)
n=0
T() { tmux -S "$sock" "$@"; }
trap 'for s in "$dir"/sock*; do tmux -S "$s" kill-server 2>/dev/null; done; rm -rf "$dir"' EXIT
falhas=0

# sessão nova com abas um, dois, tres; o "eu" é sempre um painel da aba 1
# socket novo a cada vez: reaproveitar o do servidor recém-derrubado dá
# "server exited unexpectedly"
monta() {
    [[ -n ${sock:-} ]] && T kill-server 2>/dev/null
    n=$((n + 1)) sock=$dir/sock$n
    T -f /dev/null new -d -s s -n um -c "$dir"
    T set -g base-index 1
    T move-window -s s:0 -t s:1
    T new-window -d -t s: -n dois
    T new-window -d -t s: -n tres
    T set -g automatic-rename off
    pane=$(T display -p -t s:1 '#{pane_id}')
    [[ -n $pane ]] || { echo "não subiu o tmux de teste" >&2; exit 2; }
}
# roda o aba "de dentro" do painel $pane (TMUX = socket,pid,sessão)
aba() { TMUX="$sock,0,0" TMUX_PANE=$pane KITTY_WINDOW_ID=7 "$ABA" "$@"; }
nomes() { T list-windows -t s -F '#W' | paste -sd' '; }
ativa() { T display -p -t s: '#W'; }
confere() {  # confere DESCRIÇÃO ESPERADO OBTIDO
    if [[ $2 == "$3" ]]; then echo "ok   $1"
    else echo "FALHA $1: esperava [$2], veio [$3]"; falhas=$((falhas + 1)); fi
}

monta; aba notas da prova
confere "renomeia a atual" "notas da prova dois tres" "$(nomes)"
aba 3 servidor
confere "renomeia a aba N" "notas da prova dois servidor" "$(nomes)"
aba -- 2026 x
confere "-- pra nome com número" "2026 x dois servidor" "$(nomes)"
aba 9 nada 2>/dev/null; confere "aba N inexistente falha" 1 $?
aba
confere "sem nome volta ao automático" on "$(T show -wv -t s:1 automatic-rename)"

monta; aba -n nova >/dev/null
confere "-n abre aba nova com nome" "um dois tres nova" "$(nomes)"
confere "-n foca a aba nova" nova "$(ativa)"
confere "-n na pasta atual" "$PWD" "$(T display -p -t s:nova '#{pane_current_path}')"

monta; aba -x 't*' 2 >/dev/null
confere "-x por glob e número" "um" "$(nomes)"
monta; aba -x zzz 2>/dev/null; confere "-x sem alvo achado falha" 1 $?
confere "-x sem alvo achado não fecha nada" "um dois tres" "$(nomes)"

monta; aba -s 3 >/dev/null
confere "-s A troca com a atual" "tres dois um" "$(nomes)"
confere "-s mantém o foco na aba de antes" um "$(ativa)"
aba -s 1 2 >/dev/null
confere "-s A B" "dois tres um" "$(nomes)"
aba -s x 2>/dev/null; confere "-s com não-número falha" 1 $?

monta; antes=$(nomes)
confere "-h imprime o uso" 1 "$(aba -h | grep -c '^Uso:')"
confere "--help sai 0" 0 "$(aba --help >/dev/null; echo $?)"
confere "-h não renomeia nada" "$antes" "$(nomes)"
confere "-h fora do tmux e do kitty também ajuda" 0 "$(KITTY_WINDOW_ID= TMUX= "$ABA" -h >/dev/null; echo $?)"
aba -- -h; confere "-- -h renomeia para -h" "-h dois tres" "$(nomes)"

monta; KITTY_WINDOW_ID= TMUX= "$ABA" x 2>/dev/null
confere "fora do tmux e do kitty falha" 1 $?

(( falhas == 0 )) && echo "tudo ok" || { echo "$falhas falha(s)"; exit 1; }
