#!/bin/bash
# setup — prepara a base do Pop!_OS (COSMIC) com o mydots. Não instala apps.
#
# Antes: git clone https://github.com/Robin-Ud/mydots ~/.mydots
# Uso:   ~/.mydots/setup.sh                       monta tudo
#        ~/.mydots/setup.sh --dry-run             só mostra o que faria
#        ~/.mydots/setup.sh --backup ~/backup.zip restaura os segredos do zip
#
# Pode rodar de novo: pula o que já está feito. Nada é sobrescrito.
# Apps ficam pra instalar na hora da necessidade (apt/flatpak/cargo).

set -euo pipefail

MYDOTS="${MYDOTS:-$HOME/.mydots}"
PAINEL="${PAINEL:-$HOME/.pessoal}"          # repo privado; traz o repos.tsv (nome<TAB>pasta)
GH_USER="${GH_USER:-Robin-Ud}"
# Pacotes do mydots que valem no COSMIC (niri, noctalia, rofi... ficam de fora)
STOW_PKGS=(bash blesh bk git profile vim tmux starship kitty fastfetch vscode scripts rbw claude)
PASTAS=(deving deving/desktop deving/estudos deving/facul deving/latex deving/zotero
        etc etc/docs etc/livros etc/facul etc/araripe etc/arquivo
        midias downloads obsidian zotero)
PENDENTE=()

DRY=""
BACKUP=""
while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run) DRY=1 ;;
        --backup)  shift; BACKUP="${1:?--backup precisa do caminho do zip}" ;;
        *) echo "uso: $0 [--dry-run] [--backup arquivo.zip]" >&2; exit 2 ;;
    esac
    shift
done

diz()   { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
avisa() { printf '\033[1;33m!!\033[0m  %s\n' "$*"; PENDENTE+=("$*"); }
run()   { if [ -n "$DRY" ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

# --- funções puras (testadas no setup_test.sh) ---------------------------------
# Destino de um repo: usa o repos.tsv se tiver a linha, senão ~/deving/<nome>
destino_repo() {  # nome [tsv]
    local nome="$1" tsv="${2:-$PAINEL/repos.tsv}" pasta=""
    [ -r "$tsv" ] && pasta=$(awk -F'\t' -v n="$nome" '$1==n {print $2; exit}' "$tsv")
    printf '%s/%s\n' "$HOME" "${pasta:-deving/$nome}"
}

# --- passos ------------------------------------------------------------------
minimo() {
    diz "Só o mínimo pelo apt: stow, git, curl, gh"
    run sudo apt-get update
    run sudo apt-get install -y stow git curl gh unzip python3
}

pastas() {
    diz "Pastas da home"
    local p
    for p in "${PASTAS[@]}"; do run mkdir -p "$HOME/$p"; done
}

restaura() {
    [ -n "$BACKUP" ] || return 0
    [ -r "$BACKUP" ] || { avisa "backup '$BACKUP' não existe; segui sem ele"; return 0; }
    diz "Restaurando $BACKUP (vai pedir a senha do zip)"
    run unzip -n "$BACKUP" -d "$HOME"
    [ -d "$HOME/.ssh" ]   && run chmod 700 "$HOME/.ssh" && run find "$HOME/.ssh" -type f -exec chmod 600 {} +
    [ -d "$HOME/.gnupg" ] && run chmod 700 "$HOME/.gnupg"
    return 0
}

links() {
    diz "Links do stow (nada é sobrescrito)"
    local pkg
    for pkg in "${STOW_PKGS[@]}"; do
        [ -d "$MYDOTS/$pkg" ] || continue
        # sem a pasta real, o stow linkaria ~/.config/Code inteira pro repo
        [ "$pkg" = vscode ] && run mkdir -p "$HOME/.config/Code/User"
        if stow -d "$MYDOTS" -t "$HOME" -n "$pkg" 2>/dev/null; then
            run stow -d "$MYDOTS" -t "$HOME" "$pkg"
        else
            avisa "stow $pkg: já existe arquivo de verdade no lugar (ex.: ~/.bashrc do Pop). Veja 'stow -n -v $pkg', mova o arquivo pra .orig e rode de novo"
        fi
    done
}

filtro_git() {
    diz "Filtro do git que tira o autoMode do settings.json do Claude"
    run git -C "$MYDOTS" config filter.sem-automode.clean 'python3 .gitfiltros/sem_automode.py'
}

login_gh() {
    gh auth status >/dev/null 2>&1 && return 0
    if [ -n "$DRY" ]; then echo "    [dry-run] gh auth login"; return 1; fi
    diz "Login no GitHub (precisa pra baixar os repos privados)"
    gh auth login || { avisa "gh auth login falhou: rode de novo e depois ~/.mydots/setup.sh"; return 1; }
}

repos() {
    diz "Repos do GitHub ($GH_USER) em ~/deving"
    login_gh || return 0
    if [ ! -d "$PAINEL/.git" ]; then
        run git clone "https://github.com/$GH_USER/pessoal" "$PAINEL" \
            || avisa "não consegui clonar o repo pessoal; repos vão pra ~/deving/<nome>"
    fi
    local nome dest
    while read -r nome; do
        [ "$nome" = mydots ] && continue
        dest=$(destino_repo "$nome")
        [ -d "$dest/.git" ] && continue
        run mkdir -p "$(dirname "$dest")"
        run git clone "https://github.com/$GH_USER/$nome" "$dest" || avisa "clone de $nome falhou"
    done < <(gh repo list "$GH_USER" --limit 300 --source --json name -q '.[].name')
    # dados do dojo etc.: viram links dentro de cada projeto (as pastas já existem agora)
    if [ -d "$PAINEL/dados" ]; then
        if stow -d "$PAINEL" -t "$HOME" -n dados 2>/dev/null; then
            run stow -d "$PAINEL" -t "$HOME" dados
        else
            avisa "stow dados (.pessoal): conflito, veja 'stow -d ~/.pessoal -t ~ -n -v dados'"
        fi
    fi
}

main() {
    [ -d "$MYDOTS/bash" ] || { echo "Cadê o mydots? git clone https://github.com/$GH_USER/mydots $MYDOTS" >&2; exit 1; }
    [ "$HOME" = /home/rud ] || avisa "Alguns scripts usam /home/rud fixo; com outro usuário, troque"
    diz "Pop!_OS + mydots${DRY:+ | DRY-RUN}"
    minimo
    pastas
    restaura
    links
    filtro_git
    repos

    echo
    diz "Pronto. Abra um terminal novo."
    avisa "Tailscale: instalar e 'sudo tailscale up' (login de novo)"
    avisa "Bitwarden/rbw: instalar e 'rbw login'"
    avisa "Wi-Fi/eduroam: refazer no NetworkManager (DNS fixo da USP, ver nota)"
    avisa "/root/.oci_ed25519.senha: copiar à mão (sudo) pro att_diaria destravar a chave"
    echo; diz "Falta você fazer:"
    printf '  - %s\n' "${PENDENTE[@]}"
}

# Só roda se executado (o teste faz source pra pegar as funções)
if [ "${BASH_SOURCE[0]}" = "$0" ]; then main "$@"; fi
