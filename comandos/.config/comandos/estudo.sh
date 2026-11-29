#!/bin/bash
# Pomodoro de hoje (A2 de Estatística, P2 de Geologia): abre já contando, sem menu
# icone: timer
# modo: fundo
# Usa a sua configuração salva (foco, pausa, longa). Só define a tarefa e a meta.
# Trocar o bloco: `pomodoro para` e rodar de novo com outra tarefa, ex.
#   estudo.sh "Faixas e grupos no papel" 90m
tarefa=${1:-P2 2025 de Estatística em branco, sem olhar a resolução}
meta=${2:-1h}
pomodoro para >/dev/null 2>&1
exec setsid -f pomodoro bg -a -t "$tarefa" -m "$meta"
