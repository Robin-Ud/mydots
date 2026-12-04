#!/bin/bash
# att_diaria.sh — Atualização diária do sistema
# Chamado pelo niri no boot (spawn-at-startup "kitty" "-e" "att_diaria.sh").
# Abre no kitty, roda um cmatrix de boas-vindas e atualiza via dnf.
# Se já atualizou hoje, fecha a janela imediatamente sem fazer nada.
# Fecha com exit (o kitty -e fecha a janela quando o script sai). kill -9 $PPID
# matava o processo do kitty inteiro, junto com as abas abertas nele (07/11).

clear
sleep 0.5

# Animação de abertura — pressione qualquer tecla para pular
cmatrix -ba -s

clear

# Chave da VM (oci) no agente, uma vez por boot: sem ela o que roda sozinho
# por ssh oci (painel da barra, sync pra VM) falha até alguém digitar a
# senha. Fica antes do "já atualizou hoje" porque o agente zera a cada boot,
# não a cada dia.
# A senha sai de /root/.oci_ed25519.senha pelo oci-askpass; o sudo -v daqui
# também serve pro dnf logo abaixo.
export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent.socket"
CHAVE_OCI="$HOME/.ssh/oci_ed25519"
if [ -f "$CHAVE_OCI" ] && ! ssh-add -T "$CHAVE_OCI.pub" &>/dev/null; then
    echo "🔑 Destravando a chave da VM (sudo)..."
    if sudo -v && SSH_ASKPASS=oci-askpass SSH_ASKPASS_REQUIRE=force \
            ssh-add "$CHAVE_OCI" </dev/null 2>/dev/null; then
        echo "✅ Chave da VM no agente."
    else
        echo "❌ Não destravou a chave da VM. Na mão: ssh oci true"
        read -p "Enter para continuar..."
    fi
fi

# Verifica se já atualizou hoje (evita atualizar duas vezes no mesmo dia)
ARQUIVO_CONTROLE="$HOME/.cache/last_upd"
if [ "$(cat "$ARQUIVO_CONTROLE" 2>/dev/null)" == "$(date +%F)" ]; then
    exit 0
fi

# Poda a lixeira do trash-cli. Nao depende de rede, entao roda antes do ping.
# Mantem os ultimos DIAS_LIXEIRA dias e apaga o resto DE VEZ (nao tem desfazer).
# -f para nunca travar o boot esperando confirmacao; em segundo plano para nao
# atrasar a janela de atualizacao.
DIAS_LIXEIRA=90
if command -v trash-empty &>/dev/null; then
    trash-empty -f "$DIAS_LIXEIRA" &>/dev/null &
fi

if ! ping -c 1 -W 2 8.8.8.8 &>/dev/null; then
    exit 0
fi

echo "🔍 Buscando atualizações..."

if sudo dnf update -y --refresh; then
    date +%F > "$ARQUIVO_CONTROLE"
    echo ""
    echo "✅ Sistema atualizado!"
    echo "👋 Fechando..."
    sleep 2
    clear
    exit 0
else
    echo ""
    echo "❌ Erro na atualização."
    read -p "Enter para fechar..."
    exit 0
fi
