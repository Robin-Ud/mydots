# Regras gerais (todos os projetos do Matheus)

## Commits
Projeto acompanhado é projeto commitado: o histórico é a documentação de como
ele chegou onde está.

- **Conventional Commits**: `tipo(escopo): descrição`. Tipo em inglês; descrição
  e corpo em português, com acento.
- Tipos: `feat`, `fix`, `refactor`, `style`, `docs`, `test`, `perf`, `chore` e
  **`content`** = conteúdo que o programa usa (puzzles, fichas, cards, textos).
- Escopo = a área ou funcionalidade, nunca o nome do arquivo. Cada projeto lista
  os seus escopos no CLAUDE.md dele; commit que mexe em tudo vai sem escopo.
- Título até ~60 caracteres, minúsculo, sem ponto final. Linha em branco. Corpo
  diz o **porquê** (o quê o diff já mostra), quebrado em ~72.
- **Atômico**: um assunto por commit, e cada commit passa nos testes sozinho.
  Estilo/refatoração nunca no mesmo commit que mudança de comportamento.
- **Commitar a cada passo que funciona**, não só no fim: pode commitar sem pedir.
  Achou trabalho acumulado sem commit → separar em commits atômicos (testando
  cada versão intermediária) antes de seguir.
- Mudou comportamento → README/CLAUDE.md do projeto no **mesmo** commit.
- Push e reescrever histórico já publicado só quando ele pedir (amigos atualizam
  com `pull --ff-only`). Antes de reescrever: branch de backup.
- Repo público: e-mail noreply do GitHub, nunca o gmail.
- No modo tutor quem commita é ele; eu reviso a mensagem.

## Delegação (projetos grandes e mecânicos)
Vale pra refatoração, montagem em massa de cards e afins. Sessão em Opus
(`/model opus`) orquestra; o dia a dia segue em Sonnet por padrão.

- **Opus planeja, divide e revisa.** Não edita em massa nem roda testes ele mesmo.
- Plano em **lotes independentes**: cada lote diz arquivos/cards, passos e
  critério de pronto, para poder rodar vários em paralelo.
- Lote com plano detalhado → subagente `executor` (Sonnet). O prompt precisa
  ser autossuficiente: o subagente começa sem contexto.
- Testes, scripts prontos, import no Anki, contagens → subagente `rotina`
  (Haiku). Envio ao Anki é por script (AnkiConnect), não por julgamento.
- Opus revisa o resultado de cada lote antes de liberar o próximo, pelo
  **relatório + `diff --stat`** do executor, sem abrir os arquivos inteiros.
- Tarefa pequena ou de uma etapa: fazer direto, sem delegar.

### Custo de token (o que pesa é o contexto do Opus, não os subagentes)
Cada turno relê a conversa inteira do cache. Em 12-05 o orquestrador Opus deu
94% do custo (26 M tokens de cache lidos em 18 h de sessão); os subagentes, ~10%.
- **Sessão do Opus curta**: projeto fechado → lembrar ele de `/clear`. Não
  emendar outro assunto na mesma sessão.
- **Pausa longa** (> 1 h) **mata o cache** e regrava tudo: antes de parar,
  sugerir `/compact` ou `/clear`.
- **Poucas sessões abertas ao mesmo tempo**: chegaram a 8. Paralelismo é por
  subagente dentro de uma sessão, não por janela.
