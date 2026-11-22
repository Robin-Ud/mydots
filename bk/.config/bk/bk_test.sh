#!/bin/bash
# Testes do bk. Cada caso roda num bash limpo com XDG_DATA_HOME falso;
# não toca nos bookmarks reais.
set -u
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
falhas=0
ok()   { echo "  ok  $1"; }
erro() { echo "  ERRO $1"; falhas=$((falhas + 1)); }

# roda o trecho num shell novo com o bk carregado; cada caso começa sem
# bookmark e com a pasta vazia
caso() {
    rm -rf "$TMP/data" "$TMP/pasta"; mkdir -p "$TMP/data" "$TMP/pasta"
    ( cd "$TMP/pasta" && XDG_DATA_HOME="$TMP/data" bash --norc --noprofile -c \
        "source '$DIR/bk.sh'; $1" 2>&1 )
}
# confere que o trecho imprime a última linha esperada
espera() {  # descrição, trecho, saída esperada na última linha
    local saida; saida="$(caso "$2" | tail -n 1)"
    [[ "$saida" == "$3" ]] && ok "$1" || erro "$1: esperava '$3', veio '$saida'"
}

echo "unbk:"
espera "remove o último bookmark" \
    'bk aa >/dev/null; unbk aa >/dev/null; bks' \
    'Nenhum bookmark salvo.'
espera "bk atualiza o único bookmark sem duplicar" \
    'bk aa >/dev/null; bk aa >/dev/null; grep -c . "$_BK_FILE"' \
    '1'
espera "remove vários e segue depois de um inexistente" \
    'bk aa >/dev/null; bk -x bb >/dev/null; unbk aa zz bb >/dev/null; echo "rc=$? $(bks)"' \
    'rc=1 Nenhum bookmark salvo.'
espera "recusa regex no nome" \
    'bk aa >/dev/null; unbk ".*" >/dev/null; bks' \
    "       \$aa                 $TMP/pasta"

echo "nomes reservados:"
for n in bk bks unbk _bk_load _BK_FILE; do
    espera "bk $n recusado e bk segue vivo" \
        "bk $n >/dev/null; bk -x $n >/dev/null; { declare -f $n || echo \"\${$n:-}\"; } | md5sum" \
        "$(caso "{ declare -f $n || echo \"\${$n:-}\"; } | md5sum")"
done
espera "unbk bk não apaga a função" \
    'unbk bk >/dev/null; type -t bk' 'function'
espera "linha reservada no arquivo é ignorada ao carregar" \
    'printf "bk\t/tmp\tx\n" >> "$_BK_FILE"; source "'"$DIR"'/bk.sh" 2>/dev/null; type bk | grep -c _bk_init' \
    '1'
espera "unbk tira linha reservada do arquivo sem unset" \
    'printf "bk\t/tmp\tx\n" >> "$_BK_FILE"; unbk bk >/dev/null; echo "$(bks) $(type -t bk)"' \
    'Nenhum bookmark salvo. function'

echo "funções que não são do bk:"
espera "bk sem -x não apaga função de mesmo nome" \
    'minha() { echo oi; }; bk minha >/dev/null; minha' 'oi'
espera "unbk de bookmark sem -x não apaga função de mesmo nome" \
    'minha() { echo oi; }; bk minha >/dev/null; unbk minha >/dev/null; minha' 'oi'
espera "bk sem -x por cima de um -x tira o atalho gerado" \
    'bk -x aa >/dev/null; bk aa >/dev/null; type -t aa || echo "sem função, \$aa=${aa:+ok}"' \
    'sem função, $aa=ok'
espera "unbk de -x tira o atalho" \
    'bk -x aa >/dev/null; unbk aa >/dev/null; type -t aa || echo some' 'some'
echo "variáveis do sistema:"
for v in PATH HOME IFS PS1; do
    espera "bk $v recusado" \
        "antes=\"\$$v\"; bk $v >/dev/null; bk -x $v >/dev/null; [[ \"\$$v\" == \"\$antes\" ]] && bks" \
        'Nenhum bookmark salvo.'
done
espera "bookmark não vaza pra processo filho (tmux guardava e o unbk não pegava)" \
    'bk aa >/dev/null; bash -c "echo \${aa:-vazio}"' 'vazio'
espera "bookmark carregado ao abrir o shell também não vaza" \
    'bk aa >/dev/null; source "'"$DIR"'/bk.sh"; bash -c "echo \${aa:-vazio}"' 'vazio'
espera "bookmark já carregado continua atualizável" \
    'bk aa >/dev/null; source "'"$DIR"'/bk.sh"; bk aa' "Atualizado: \$aa → $TMP/pasta"

echo "pasta com espaço:"
ESP="$TMP/pasta/c d"
espera "cd \$aa funciona sem aspas" \
    'mkdir "c d"; cd "c d"; bk aa >/dev/null; cd ..; cd $aa && pwd -P' "$ESP"
espera "ls \$aa/arquivo sem aspas" \
    'mkdir "c d"; touch "c d/x"; cd "c d"; bk aa >/dev/null; ls $aa/x >/dev/null && echo ok' 'ok'
espera "bks mostra o caminho real" \
    'mkdir "c d"; cd "c d"; bk aa >/dev/null; bks' "       \$aa                 $ESP"
espera "atalho -x entra pelo caminho real" \
    'mkdir "c d"; cd "c d"; bk -x aa >/dev/null; cd ..; aa; pwd' "$ESP"
espera "atalho -x passa o caminho real pro comando" \
    'mkdir "c d"; cd "c d"; bk -x aa >/dev/null; aa echo' "$ESP"
espera "atalho -x sem espaço continua igual" \
    'bk -x aa >/dev/null; cd /; aa; pwd' "$TMP/pasta"
espera "shell novo refaz link sumido" \
    'mkdir "c d"; cd "c d"; bk aa >/dev/null; mv "$_BK_LINKS" "$_BK_LINKS.velho"; source "'"$DIR"'/bk.sh"; cd ..; cd $aa && pwd -P' "$ESP"
espera "shell novo corrige link que aponta pra pasta antiga" \
    'mkdir "c d" "e f"; cd "c d"; bk aa >/dev/null; ln -sfn "$PWD/../e f" "$_BK_LINKS/aa"; source "'"$DIR"'/bk.sh"; cd ..; cd $aa && pwd -P' "$ESP"
espera "unbk tira o link" \
    'mkdir "c d"; cd "c d"; bk aa >/dev/null; unbk aa >/dev/null; ls -A "$_BK_LINKS" | wc -l' '0'
espera "bk em pasta sem espaço tira o link antigo" \
    'mkdir "c d"; cd "c d"; bk aa >/dev/null; cd ..; bk aa >/dev/null; echo "$aa $(ls -A "$_BK_LINKS" | wc -l)"' "$TMP/pasta 0"
espera "bk de dentro do link salva o caminho real" \
    'mkdir "c d"; cd "c d"; bk aa >/dev/null; cd $aa; bk aa >/dev/null; bk bb >/dev/null; cd /; cd $aa && cd $bb && pwd -P' "$ESP"
espera "bks verify aponta pasta que sumiu" \
    'mkdir "c d"; cd "c d"; bk aa >/dev/null; cd ..; rmdir "c d"; bks verify | grep -c "não existe mais"' '1'
echo
(( falhas )) && { echo "$falhas falha(s)"; exit 1; }
echo "tudo ok"
