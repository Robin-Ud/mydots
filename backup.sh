#!/bin/bash
# backup — gera os zips pra subir no Drive antes de formatar (Fedora → Pop!_OS).
#
# Uso:  ~/.mydots/backup.sh lista     só escreve apps-instalados.txt
#       ~/.mydots/backup.sh segredos  backup.zip (pede a senha do zip; rode com ! no Claude)
#       ~/.mydots/backup.sh etc       etc.zip
#       ~/.mydots/backup.sh drone     videosdrone.zip (sem compressão: vídeo já é comprimido)
#       ~/.mydots/backup.sh tudo      os quatro, nessa ordem
#
# O código vai pro GitHub (ver setup.sh); o zip leva só o que o git não pode ter.
# Saída em ~/backup/ com o MANIFESTO.txt (tamanho e sha256).

set -euo pipefail
OUT="${OUT:-$HOME/backup}"
mkdir -p "$OUT"

# Só entra o que existe (o zip falha com caminho faltando)
existentes() { local p; for p in "$@"; do [ -e "$HOME/$p" ] && printf '%s\n' "$p"; done; return 0; }

lista() {
    local f="$OUT/apps-instalados.txt"
    {
        echo "# Referência pra reinstalar sob demanda (nomes do Fedora; no Pop!_OS use apt ou flatpak)"
        echo; echo "# terminal / dev"
        echo "kitty fish neovim fzf fd-find lazygit gh just fastfetch tmux starship yazi stow ripgrep"
        echo "gcc gcc-c++ gfortran cmake meson java-21-openjdk R ollama code(VS Code) quarto"
        echo; echo "# mídia / documentos"
        echo "ffmpeg inkscape kdenlive okular pandoc ocrmypdf latexmk mupdf pdfpc asymptote libreoffice"
        echo; echo "# rede / sistema"
        echo "tailscale openfortivpn sshfs tlp thermald hplip scrcpy(adb)"
        echo; echo "# diversão"
        echo "ani-cli monkeytype cowsay cmatrix nudoku krabby ttyper"
        echo; echo "# flatpak (instalados)"
        flatpak list --app --columns=application 2>/dev/null || true
        echo; echo "# cargo (~/.cargo/bin, fora o toolchain)"
        ls "$HOME/.cargo/bin" 2>/dev/null | grep -vE '^(cargo|rustc|rustup|rustfmt|rust-|clippy|cargo-|rls)' || true
        echo; echo "# /usr/local/bin"; ls /usr/local/bin 2>/dev/null || true
        echo; echo "# lista completa do dnf: dnf repoquery --userinstalled --qf '%{name}\\n'"
    } > "$f"
    echo "escrito $f ($(wc -l < "$f") linhas)"
}

segredos() {
    local itens
    mapfile -t itens < <(existentes .ssh .gnupg .config/rbw .local/share/senha .local/share/secrets \
        .var/app/net.ankiweb.Anki/data/Anki2/addons21 .pre-backup)
    [ -e "$OUT/apps-instalados.txt" ] || lista
    rm -f "$OUT/backup.zip"
    # -e pede a senha; chaves ssh/gpg não vão abertas pro Drive. Sockets do ssh ficam de fora.
    (cd "$HOME" && zip -e -r "$OUT/backup.zip" "${itens[@]}" -x '.ssh/cm-*' )
    (cd "$OUT" && zip -j backup.zip apps-instalados.txt >/dev/null)
}

pasta() {  # nome pasta modo-zip
    rm -f "$OUT/$1.zip"
    (cd "$(dirname "$HOME/$2")" && zip "$3" -r -q "$OUT/$1.zip" "$(basename "$2")")
}

manifesto() {
    ( cd "$OUT" && { echo "# $(date +%F)"; for z in *.zip; do [ -e "$z" ] && echo "$(du -h "$z" | cut -f1)  $(sha256sum "$z")"; done; } > MANIFESTO.txt )
    cat "$OUT/MANIFESTO.txt"
}

case "${1:-}" in
    lista)    lista ;;
    segredos) segredos; manifesto ;;
    etc)      pasta etc etc -r; manifesto ;;
    drone)    pasta videosdrone midias/VideosDrone -0; manifesto ;;
    tudo)     lista; segredos; pasta etc etc -r; pasta videosdrone midias/VideosDrone -0; manifesto ;;
    *) echo "uso: $0 lista|segredos|etc|drone|tudo" >&2; exit 2 ;;
esac
