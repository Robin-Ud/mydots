#!/bin/bash
# pre-formatar — os passos que dependem de você (sudo, senha) antes de formatar.
# Cada passo diz o que vai fazer:  Enter = faz | espaço = pula | q = sai.
#
# Uso: ~/.mydots/pre-formatar.sh          (rode num terminal de verdade, não dentro do Claude)
#      ~/.mydots/pre-formatar.sh --dry-run  só lista os passos
#
# A senha do zip você inventa na hora (o zip pergunta duas vezes) e anota: sem ela
# o backup.zip não abre no Pop!_OS. Quem escreve este script nunca vê a senha.

set -u
MYDOTS="${MYDOTS:-$HOME/.mydots}"
STAGE="${STAGE:-$HOME/.pre-backup}"
DRY=""; [ "${1:-}" = "--dry-run" ] && DRY=1

# Cada passo: título | explicação | comando (função)
passo_oci() {
    mkdir -p "$STAGE" && chmod 700 "$STAGE"
    sudo cp /root/.oci_ed25519.senha "$STAGE/oci_ed25519.senha" && sudo chown "$USER": "$STAGE/oci_ed25519.senha"
}
passo_wifi() {
    mkdir -p "$STAGE/nm" && chmod 700 "$STAGE" "$STAGE/nm"
    sudo cp -a /etc/NetworkManager/system-connections/. "$STAGE/nm/" && sudo chown -R "$USER": "$STAGE/nm"
}
passo_repos() {
    local d n
    for d in estudos/dojo-c estudos/dojo-latex; do
        n=$(basename "$d")
        git -C "$HOME/deving/$d" remote | grep -q . && continue
        (cd "$HOME/deving/$d" && gh repo create "Robin-Ud/$n" --private --source . --remote origin --push)
    done
}
passo_zip() {
    "$MYDOTS/backup.sh" segredos
}
passo_limpa() {
    # o staging tem a senha da VM e o Wi-Fi em claro; já está dentro do zip cifrado
    [ -f "$HOME/backup/backup.zip" ] || { echo "backup.zip não existe, mantendo $STAGE"; return 1; }
    find "$STAGE" -type f -exec shred -u {} + 2>/dev/null; rm -rf "$STAGE"
}
passo_confere() {
    unzip -l "$HOME/backup/backup.zip" | tail -25
    echo; echo "Teste de integridade (pede a senha do zip):"; unzip -tq "$HOME/backup/backup.zip" | tail -1
    echo; cat "$HOME/backup/MANIFESTO.txt"
}

TITULOS=(
 "Senha da chave da VM (sudo)"
 "Wi-Fi e VPN salvos no NetworkManager (sudo)"
 "Criar no GitHub os repos dojo-c e dojo-latex que o limite barrou"
 "Gerar o backup.zip com senha"
 "Apagar a cópia temporária em ~/.pre-backup"
 "Conferir o backup.zip"
)
TEXTOS=(
 "Copia /root/.oci_ed25519.senha pra ~/.pre-backup (só você lê). É a senha da chave oci_ed25519; vai cifrada dentro do zip. Sem ela o att_diaria não destrava a chave da VM."
 "Copia as 29 conexões de /etc/NetworkManager/system-connections (têm a senha do Wi-Fi em texto) pra ~/.pre-backup/nm. Vão cifradas no zip; no Pop!_OS você reimporta ou refaz."
 "Roda 'gh repo create --private --push' nos dois que faltam. Se o GitHub ainda reclamar do limite, tente de novo mais tarde (o passo pula quem já tem remote)."
 "Zipa .ssh, .gnupg, rbw, senhas, add-ons do Anki, lista de apps e a pasta temporária. O zip pede uma SENHA NOVA (você inventa e anota). Saída: ~/backup/backup.zip."
 "Depois do zip pronto, apaga (shred) a cópia em claro da senha da VM e do Wi-Fi. Só roda se o backup.zip existir."
 "Lista o conteúdo do zip e testa a integridade (pede a senha). Veja se aparecem .ssh, .gnupg e nm/."
)
FUNCOES=(passo_oci passo_wifi passo_repos passo_zip passo_limpa passo_confere)

n=${#TITULOS[@]}
for ((i = 0; i < n; i++)); do
    printf '\n\033[1;36m[%d/%d] %s\033[0m\n  %s\n' $((i + 1)) "$n" "${TITULOS[$i]}" "${TEXTOS[$i]}"
    if [ -n "$DRY" ]; then continue; fi
    printf '  \033[1mEnter\033[0m faz · \033[1mespaço\033[0m pula · \033[1mq\033[0m sai: '
    while :; do
        IFS= read -rsn1 tecla || exit 0
        case "$tecla" in
            "")  echo "fazendo..."; "${FUNCOES[$i]}" && echo "ok" || echo "FALHOU (segui pro próximo)"; break ;;
            " ") echo "pulado"; break ;;
            q|Q) echo "saiu"; exit 0 ;;
        esac
    done
done
echo; echo "Fim. Suba ~/backup/*.zip no Drive e anote a senha do backup.zip."
