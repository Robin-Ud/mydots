#!/bin/bash
# Testes do setup.sh: bash setup_test.sh  (nada toca a home de verdade)
set -u
cd "$(dirname "$0")"
# shellcheck source=setup.sh
source ./setup.sh
set +e

falhas=0
confere() {  # nome esperado obtido
    if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FALHA $1: esperava '$2', veio '$3'"; falhas=$((falhas + 1)); fi
}

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
HOME=$tmp/home; mkdir -p "$HOME"

# destino_repo
printf 'foo\tdeving/desktop/foo\n' > "$tmp/repos.tsv"
confere "repo no tsv"       "$HOME/deving/desktop/foo" "$(destino_repo foo "$tmp/repos.tsv")"
confere "repo fora do tsv"  "$HOME/deving/bar"         "$(destino_repo bar "$tmp/repos.tsv")"
confere "sem tsv"           "$HOME/deving/bar"         "$(destino_repo bar "$tmp/nao-existe")"

# todo pacote da lista existe e o stow aceita (sem conflito) numa home vazia
for pkg in "${STOW_PKGS[@]}"; do
    [ -d "$MYDOTS/$pkg" ] || { confere "pacote $pkg existe" sim não; continue; }
    [ "$pkg" = vscode ] && mkdir -p "$HOME/.config/Code/User"
    stow -d "$MYDOTS" -t "$HOME" -n "$pkg" 2>/dev/null
    confere "stow $pkg limpo" 0 $?
done

# dry-run completo não cria nada
out=$(DRY=1 PAINEL=$tmp/p main 2>&1 </dev/null)
confere "dry-run não cria .ssh"  nao "$([ -e "$HOME/.ssh" ] && echo sim || echo nao)"
echo "$out" | grep -q 'dry-run' ; confere "dry-run avisa" 0 $?

exit $falhas
