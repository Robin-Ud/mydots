#!/bin/bash
# Teste do pre-formatar.sh: bash pre-formatar_test.sh (as funções de verdade são trocadas por marcadores)
cd "$(dirname "$0")"
falhas=0
confere() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FALHA $1: esperava '$2', veio '$3'"; falhas=$((falhas + 1)); fi; }
# troca cada passo_* por um eco, sem tocar em sudo, gh ou zip
fake=$(mktemp); trap 'rm -f "$fake"' EXIT
sed -E 's/^(passo_[a-z]+)\(\) \{/\1() { echo "RODOU \1"; return 0; }; _\1() {/' pre-formatar.sh > "$fake"
out=$(printf '\n \nq' | bash "$fake" 2>&1)
confere "Enter faz o 1º"        1 "$(echo "$out" | grep -c 'RODOU passo_oci')"
confere "espaço pula o 2º"      0 "$(echo "$out" | grep -c 'RODOU passo_wifi')"
confere "Enter faz o 3º"        1 "$(echo "$out" | grep -c 'RODOU passo_repos')"
confere "q sai antes do 4º"     0 "$(echo "$out" | grep -c 'RODOU passo_zip')"
confere "q avisa que saiu"      1 "$(echo "$out" | grep -c 'saiu$')"
exit $falhas
