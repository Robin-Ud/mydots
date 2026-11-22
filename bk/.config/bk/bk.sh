#!/usr/bin/env bash
# bk.sh — sistema de bookmarks de diretório
# source este arquivo no ~/.bashrc ou ~/.zshrc:
#   [[ -f ~/.config/bk/bk.sh ]] && source ~/.config/bk/bk.sh

_BK_FILE="${XDG_DATA_HOME:-$HOME/.local/share}/bk/bookmarks"
_BK_LINKS="${XDG_DATA_HOME:-$HOME/.local/share}/bk/links"

# compat: zsh não tem `type -t`; usa `whence -w` e traduz pro mesmo vocabulário do bash
_bk_type() {
    if [[ -n "$ZSH_VERSION" ]]; then
        local w=$(whence -w "$1" 2>/dev/null)
        w=${w#*: }
        [[ "$w" == "command" ]] && w=file
        [[ "$w" == "none" ]] && w=""
        echo "$w"
    else
        type -t "$1" 2>/dev/null
    fi
}

# Nomes do próprio bk: virar bookmark apagaria ou sobrescreveria a função
_bk_reservado() {
    case "$1" in
        bk|bks|unbk|_bk*|_BK*) return 0 ;;
    esac
    return 1
}

# Flags gravadas do bookmark ("x" = tem função gerada pelo bk)
_bk_flags() {
    grep "^$1"$'\t' "$_BK_FILE" 2>/dev/null | head -n 1 | cut -f3
}

# Define o atalho do bookmark -x: `nome` faz cd, `nome cld` abre o claude
# lá, `nome cmd...` roda cmd com a pasta como último argumento. Se $nome é
# um link do bk (pasta com espaço), usa o caminho real: assim o prompt e o
# `cd ..` ficam certos.
_bk_atalho() {
    eval "$1() { local d=\"\$$1\"; case \"\$d\" in \"\$_BK_LINKS\"/*) d=\$(readlink \"\$d\") ;; esac; if [ \$# -eq 0 ]; then cd \"\$d\"; elif [ \"\$1\" = cld ]; then cd \"\$d\" && claude; else \"\$@\" \"\$d\"; fi; }"
}

# Define $nome como variável do shell, sem export: exportada, ela vazava pra
# todo processo filho, e o servidor do tmux guardava no ambiente global dele.
# Aí o unbk tirava do shell atual, mas toda janela nova do tmux trazia o
# bookmark de volta. O +x também desexporta o que veio de um shell antigo.
# Caminho com espaço quebra no `cd $nome` sem aspas, porque o
# bash corta o valor da variável nos espaços (aspas ou \ guardadas no valor
# não adiantam: viram caractere comum). Então a variável aponta pra um
# symlink sem espaço em _BK_LINKS; o arquivo de bookmarks guarda o real.
_bk_exporta() {  # nome, caminho real
    local link="$_BK_LINKS/$1"
    if [[ "$2" == *[[:space:]]* ]]; then
        if [[ "$(readlink "$link" 2>/dev/null)" != "$2" ]]; then
            mkdir -p "$_BK_LINKS"
            ln -sfn "$2" "$link"
        fi
        typeset -g +x "$1=$link"
    else
        typeset -g +x "$1=$2"
    fi
}

# Tira o link do bookmark, se houver (só symlink: nunca apaga pasta)
_bk_tira_link() {
    [[ -L "$_BK_LINKS/$1" ]] && rm -f -- "$_BK_LINKS/$1"
    return 0
}

_bk_init() {
    mkdir -p "$(dirname "$_BK_FILE")"
    [[ -f "$_BK_FILE" ]] || touch "$_BK_FILE"
}

# Tira a linha do bookmark. grep -v sai com 1 quando não sobra nenhuma linha,
# então `&& mv` nunca removia o último bookmark; só erro de verdade (2) aborta.
_bk_tira() {
    grep -v "^$1"$'\t' "$_BK_FILE" > "${_BK_FILE}.tmp"
    (( $? <= 1 )) && mv "${_BK_FILE}.tmp" "$_BK_FILE"
}

# Carregado ao sourcear: exporta variáveis e define funções -x
_bk_load() {
    _bk_init
    while IFS=$'\t' read -r name bkpath flags; do
        [[ -z "$name" ]] && continue
        if [[ ! "$name" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
            echo "bk: nome inválido '$name' no arquivo de bookmarks — use letras, números e _. Ignorando essa linha (use 'unbk' ou edite ~/.local/share/bk/bookmarks)." >&2
            continue
        fi
        if _bk_reservado "$name"; then
            echo "bk: '$name' é nome reservado do bk. Ignorando essa linha (use 'unbk $name' ou edite ~/.local/share/bk/bookmarks)." >&2
            continue
        fi
        unalias "$name" 2>/dev/null
        _bk_exporta "$name" "$bkpath"
        if [[ "$flags" == *x* ]]; then
            _bk_atalho "$name"
        fi
    done < "$_BK_FILE"
}

bk() {
    local dangerous=0 name=""
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -x)        dangerous=1; shift ;;
            --help|-h) _bk_help; return 0 ;;
            -*)        echo "bk: opção desconhecida: $1"; return 1 ;;
            *)         name="$1"; shift ;;
        esac
    done

    if [[ -z "$name" ]]; then
        echo "Uso: bk [-x] <nome>"
        return 1
    fi
    if [[ ! "$name" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
        echo "bk: nome inválido '$name' — use letras, números e _"
        return 1
    fi
    if _bk_reservado "$name"; then
        echo "bk: '$name' é nome reservado do próprio bk"
        return 1
    fi
    # bk PATH exportaria PATH=pasta atual, e o _bk_load repetiria isso em todo
    # shell novo. Bookmark que já existe passa (é atualização).
    if ! grep -q "^${name}"$'\t' "$_BK_FILE" 2>/dev/null; then
        case "$name" in
            IFS|PS[0-4]|PROMPT_COMMAND|CDPATH|BASH*|HIST*|SHELLOPTS)
                echo "bk: conflito — '$name' é variável do shell"
                return 1 ;;
        esac
        if printenv "$name" >/dev/null 2>&1; then
            echo "bk: conflito — '$name' já é variável de ambiente"
            return 1
        fi
    fi

    if (( dangerous )); then
        local existing_type
        existing_type=$(_bk_type "$name")
        case "$existing_type" in
            builtin|keyword|file)
                echo "bk: conflito — '$name' é um $existing_type do sistema. Use bk sem -x para variável."
                return 1
                ;;
            function|alias)
                if ! grep -q "^${name}"$'\t' "$_BK_FILE" 2>/dev/null; then
                    echo "bk: conflito — '$name' já é um $existing_type não gerado por bk."
                    return 1
                fi
                ;;
        esac
    fi

    local bkpath flags_val=""
    bkpath="$(pwd)"
    # depois de `cd $nome` o pwd é o link do bk, não a pasta. Gravar o link
    # deixava o bookmark apontando pra si mesmo, e o _bk_tira_link logo
    # abaixo apagava o link: bookmark morto.
    case "$bkpath" in "$_BK_LINKS"/*) bkpath="$(pwd -P)" ;; esac
    (( dangerous )) && flags_val="x"

    _bk_init
    local existed=0 old_flags=""
    if grep -q "^${name}"$'\t' "$_BK_FILE" 2>/dev/null; then
        existed=1
        old_flags=$(_bk_flags "$name")
        _bk_tira "$name"
    fi
    printf '%s\t%s\t%s\n' "$name" "$bkpath" "$flags_val" >> "$_BK_FILE"

    # pasta nova sem espaço não usa link: tira o que sobrou do caminho antigo
    _bk_tira_link "$name"
    _bk_exporta "$name" "$bkpath"
    if (( dangerous )); then
        _bk_atalho "$name"
    elif [[ "$old_flags" == *x* ]]; then
        # era -x e virou só variável: tira o atalho que o bk tinha gerado.
        # Sem essa condição, `bk settela` apagava a função settela do usuário.
        unset -f "$name" 2>/dev/null
    fi

    (( existed )) && echo "Atualizado: \$$name → $bkpath" || echo "Salvo: \$$name → $bkpath"
}

bks() {
    case "$1" in
        verify) _bks_verify; return ;;
    esac

    _bk_init
    if [[ ! -s "$_BK_FILE" ]]; then
        echo "Nenhum bookmark salvo."
        return 0
    fi
    while IFS=$'\t' read -r name bkpath flags; do
        [[ -z "$name" ]] && continue
        local marker="    "
        [[ "$flags" == *x* ]] && marker="[-x]"
        printf "  %s $%-18s %s\n" "$marker" "$name" "${bkpath/#$HOME/\~}"
    done < "$_BK_FILE"
}

_bks_verify() {
    _bk_init
    local found=0
    while IFS=$'\t' read -r name bkpath flags; do
        [[ -z "$name" || "$flags" != *x* ]] && continue
        local existing_type
        existing_type=$(_bk_type "$name")
        [[ "$existing_type" != "file" ]] && continue

        found=1
        local cmd_path
        cmd_path=$(command -v "$name")
        printf '\n  [!] \033[1m%s\033[0m — conflito com comando: %s\n' "$name" "$cmd_path"
        printf '      bookmark aponta para: %s\n' "$bkpath"
        printf '      [d] excluir  [r] renomear  [s] pular: '
        read -r choice </dev/tty
        case "$choice" in
            d)
                _bk_tira "$name"
                _bk_tira_link "$name"
                unset "$name"; unset -f "$name" 2>/dev/null
                echo "      Removido: $name"
                ;;
            r)
                printf '      Novo nome: '
                read -r new_name </dev/tty
                if [[ ! "$new_name" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]] || _bk_reservado "$new_name"; then
                    echo "      Nome inválido ou reservado, pulando."
                else
                    _bk_tira "$name"
                    printf '%s\t%s\t%s\n' "$new_name" "$bkpath" "$flags" >> "$_BK_FILE"
                    unset "$name"; unset -f "$name" 2>/dev/null
                    _bk_tira_link "$name"
                    _bk_exporta "$new_name" "$bkpath"
                    _bk_atalho "$new_name"
                    echo "      Renomeado: $name → $new_name"
                fi
                ;;
            *) echo "      Pulado." ;;
        esac
    done < "$_BK_FILE"

    # pasta que sumiu (renomeada, movida): o bookmark e o link ficam quebrados
    while IFS=$'\t' read -r name bkpath flags; do
        [[ -z "$name" || -d "$bkpath" ]] && continue
        found=1
        printf '\n  [!] \033[1m%s\033[0m — pasta não existe mais: %s\n' "$name" "${bkpath/#$HOME/\~}"
        printf '      na pasta nova: bk %s   ou apague: unbk %s\n' "$name" "$name"
    done < "$_BK_FILE"

    (( found )) || echo "Nenhum problema encontrado nos bookmarks."
    echo ""
}

unbk() {
    if [[ $# -eq 0 ]]; then
        echo "Uso: unbk <nome> [nome...]"
        return 1
    fi
    _bk_init
    local name rc=0
    for name in "$@"; do
        # o nome vira regex no grep: sem validar, 'unbk .*' apagaria tudo
        if [[ ! "$name" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
            echo "unbk: nome inválido: $name"
            rc=1; continue
        fi
        # bookmark com nome reservado só existe por edição manual: tira do
        # arquivo, mas sem unset, que apagaria o próprio bk
        if _bk_reservado "$name"; then
            if grep -q "^${name}"$'\t' "$_BK_FILE" 2>/dev/null; then
                _bk_tira "$name"
                echo "Removido do arquivo: $name (nome reservado, função do bk mantida)"
            else
                echo "unbk: '$name' é nome reservado do próprio bk"
                rc=1
            fi
            continue
        fi
        if grep -q "^${name}"$'\t' "$_BK_FILE" 2>/dev/null; then
            local flags; flags=$(_bk_flags "$name")
            _bk_tira "$name"
            _bk_tira_link "$name"
            unset "$name"
            [[ "$flags" == *x* ]] && unset -f "$name" 2>/dev/null
            echo "Removido: \$$name"
        else
            echo "unbk: não encontrado: $name"
            rc=1
        fi
    done
    return $rc
}

_bk_help() {
    cat <<'EOF'

  bk <nome>         salva $nome=/pasta/atual no .bashrc
                    use como variável: cd $nome, ls $nome, cat $nome/arquivo, etc.
  bk -x <nome>      modo estendido: nome → cd; nome ls, nome rm -rf, nome cld, etc.
                    nome cld → cd e abre o claude
  bks               lista todos os bookmarks
  bks verify        verifica conflitos nos bookmarks -x (installs novos)
                    e bookmarks cuja pasta não existe mais
  unbk <nome>...    remove um ou mais bookmarks
  bk --help         mostra esta ajuda

  Recusa nomes do próprio bk (bk, bks, unbk, _bk*) e variáveis do sistema
  (PATH, HOME, PS1...), que quebrariam o shell.

  Pasta com espaço: $nome aponta pra um atalho sem espaço em
  ~/.local/share/bk/links, então `cd $nome` e `ls $nome/x` funcionam sem
  aspas. Dali o `cd ..` cai na pasta dos atalhos: pra entrar pelo caminho
  real use `nome` (bk -x) ou `cd -P $nome`. O bks mostra o caminho real.

EOF
}

_bk_load
