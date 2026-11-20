" Markdown semi-renderizado, no jeito do live preview do Obsidian: as
" marcações (#, **, [[ ]], `, - de lista) somem e só aparecem cruas na
" linha do cursor. Roda depois do syntax/markdown.vim do próprio vim, que
" já esconde **negrito**, *itálico* e o (url) de [texto](url).
"
" Só usa glifos que a fonte do TTY (eurlatgr) tem: • ✓ ─.
" Cores pensadas pras 8 do console (verde no preto do modo viagem).

setlocal conceallevel=2 concealcursor=

" Títulos: some o "# ", o nível vira cor/estilo.
" (definidos depois do markdownLineStart, então ganham dele no começo da linha)
syn match mdTitMarca /^#\{1,6}\s\+/ contained conceal
syn match mdTit1 /^#\s.*$/      contains=mdTitMarca,mdWiki,markdownBold,markdownItalic,markdownCode
syn match mdTit2 /^##\s.*$/     contains=mdTitMarca,mdWiki,markdownBold,markdownItalic,markdownCode
syn match mdTit3 /^###\s.*$/    contains=mdTitMarca,mdWiki,markdownBold,markdownItalic,markdownCode
syn match mdTit4 /^####\+\s.*$/ contains=mdTitMarca,mdWiki,markdownBold,markdownItalic,markdownCode

" [[nota]] mostra "nota"; [[pasta/nota|apelido]] mostra só "apelido"
syn match mdWiki /\[\[[^]]\+\]\]/ contains=mdWikiCol,mdWikiAlvo containedin=ALLBUT,markdownCode,markdownCodeBlock,mdWiki,mdWikiCol,mdWikiAlvo
syn match mdWikiCol /\[\[\|\]\]/ contained conceal
syn match mdWikiAlvo /\[\@<=[^]|]*|/ contained conceal

" Lista: - * + viram •
syn match mdBala /^\s*\zs[-*+]\ze\s\+\(\[[ xX]\]\)\@!\S/ conceal cchar=• containedin=markdownListMarker
syn match mdBala /^\s*\zs[-*+]\ze\s*$/ conceal cchar=• containedin=markdownListMarker

" Tarefas: "- [ ] x" mostra "[ ] x"; "- [x] x" mostra "✓ x" apagadinho
syn match mdAFazer /^\s*\zs[-*+] \ze\[ \]/ conceal containedin=markdownListMarker
syn match mdFeito /^\s*\zs[-*+] \[[xX]\].*$/ contains=mdFeitoMarca,mdWiki
syn match mdFeitoMarca /[-*+] \[[xX]\]/ contained conceal cchar=✓

" `código` sem as crases
syn region markdownCode matchgroup=markdownCodeDelimiter start=/`\@<!``\@!/ end=/`/ oneline keepend concealends

" [texto](url) mostra só "texto" (o syntax do vim colore, mas não esconde)
syn region markdownLinkText matchgroup=markdownLinkTextDelimiter start="!\=\[\%(\_[^][]*\%(\[\_[^][]*\]\_[^][]*\)*]\%( \=[[(]\)\)\@=" end="\]\%( \=[[(]\)\@=" nextgroup=markdownLink,markdownId skipwhite contains=@markdownInline,markdownLineStart concealends
syn region markdownLink start="(" end=")" keepend contained conceal

" --- vira uma régua (fora do frontmatter, que é a linha 1)
syn match mdRegua /\%>1l^\(-\{3,}\|\*\{3,}\)\s*$/ contains=mdReguaTraco
syn match mdReguaTraco /[-*]/ contained conceal cchar=─

" Tabelas: | vira │, a linha |---|---| vira ─────, cabeçalho em negrito.
" O alinhamento das colunas (espaço virtual, sem mexer no arquivo) é feito
" em after/ftplugin/markdown.vim.
syn match mdTabLinha /^\s*|.*$/ contains=mdTabBarra,mdWiki,markdownBold,markdownItalic,markdownCode,markdownLinkText
syn match mdTabCab /^\s*|.*\ze\n\s*|\s*:\=-\{3,}/ contains=mdTabBarra,mdWiki,markdownBold,markdownItalic,markdownCode,markdownLinkText
syn match mdTabBarra /\\\@<!|/ contained conceal cchar=│
syn match mdTabSep /^\s*|\s*:\=-\{3,}[-:|+ ]*$/ contains=mdTabSepC
syn match mdTabSepC /[-:|+ ]/ contained conceal cchar=─

hi def mdTit1 cterm=bold,underline ctermfg=green gui=bold,underline guifg=#3fb950
hi def mdTit2 cterm=bold ctermfg=green gui=bold guifg=#3fb950
hi def mdTit3 cterm=bold ctermfg=cyan gui=bold guifg=#39c5cf
hi def mdTit4 ctermfg=cyan guifg=#39c5cf
hi def mdWiki cterm=underline ctermfg=cyan gui=underline guifg=#39c5cf
hi def link mdFeito Comment
hi def link mdRegua Comment
hi def mdTabCab cterm=bold gui=bold
hi Conceal ctermbg=NONE ctermfg=green guibg=NONE guifg=#3fb950
hi Folded ctermbg=NONE ctermfg=green cterm=NONE guibg=NONE guifg=#3fb950 gui=NONE
