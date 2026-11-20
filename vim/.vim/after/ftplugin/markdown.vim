" Tabelas markdown desenhadas de verdade, como no Obsidian, sem mexer no
" arquivo. Par do after/syntax/markdown.vim.
"
" O vim quebra linha contando o texto cru (o conceal não muda isso), então
" esconder marcação numa tabela larga nunca fica bom. Aqui a tabela crua
" vira um fold fechado, e no lugar dela aparece a tabela desenhada em texto
" virtual (text property 'below'/'above', vim 9), com as células quebrando
" linha dentro da própria coluna. Cursor entrou na tabela: ela abre crua
" pra editar. Saiu: volta a ser desenhada.

if !has('textprop') || !has('patch-9.0.1300')
  finish
endif

" o syntax pode carregar depois do ftplugin: garante o destaque aqui também
hi def mdTabCab cterm=bold gui=bold
for [s:nome, s:hl] in [['mdTabV', ''], ['mdTabVCab', 'mdTabCab'], ['mdTabVRegua', 'Conceal']]
  if empty(prop_type_get(s:nome))
    call prop_type_add(s:nome, s:hl ==# '' ? {} : {'highlight': s:hl})
  endif
endfor
let s:TIPOS = ['mdTabV', 'mdTabVCab', 'mdTabVRegua']
let s:SID = expand('<SID>')

" Posições (byte, 1-based) dos | que separam células: ignora \| e os de
" dentro de [[ ]] e de `código`.
function! s:Barras(lin) abort
  let l:pos = []
  let l:i = 0
  let l:wiki = 0
  let l:cod = 0
  let l:n = len(a:lin)
  while l:i < l:n
    let l:c = a:lin[l:i]
    if l:c ==# '\'
      let l:i += 2
      continue
    elseif l:c ==# '`'
      let l:cod = !l:cod
    elseif !l:cod && a:lin[l:i : l:i + 1] ==# '[['
      let l:wiki = 1
    elseif !l:cod && a:lin[l:i : l:i + 1] ==# ']]'
      let l:wiki = 0
    elseif l:c ==# '|' && !l:wiki && !l:cod
      call add(l:pos, l:i + 1)
    endif
    let l:i += 1
  endwhile
  return l:pos
endfunction

" Texto da célula como ele aparece renderizado
function! s:Visivel(cel) abort
  let l:c = a:cel
  let l:c = substitute(l:c, '\[\[\%([^]|]\{-}\\\=|\)\=\([^]]*\)\]\]', '\1', 'g')
  let l:c = substitute(l:c, '!\=\[\([^]]*\)\]([^)]*)', '\1', 'g')
  let l:c = substitute(l:c, '\*\*\|__\|`', '', 'g')
  let l:c = substitute(l:c, '\*\(\S\%([^*]*\S\)\=\)\*', '\1', 'g')
  let l:c = substitute(l:c, '\\|', '|', 'g')
  return trim(l:c)
endfunction

" Maior teto por coluna que faz a soma caber em `cabe`
function! s:Teto(maxw, cabe, minimo) abort
  let l:teto = max(a:maxw)
  while l:teto > a:minimo
    if eval(join(map(copy(a:maxw), 'min([v:val, l:teto])'), '+')) <= a:cabe
      break
    endif
    let l:teto -= 1
  endwhile
  return l:teto
endfunction

" Quebra um texto em linhas de até `larg` colunas (por palavra)
function! s:Quebra(txt, larg) abort
  let l:res = []
  let l:atual = ''
  for l:pal in split(a:txt, ' ')
    while strdisplaywidth(l:pal) > a:larg
      if l:atual !=# ''
        call add(l:res, l:atual)
        let l:atual = ''
      endif
      call add(l:res, strcharpart(l:pal, 0, a:larg))
      let l:pal = strcharpart(l:pal, a:larg)
    endwhile
    if l:atual ==# ''
      let l:atual = l:pal
    elseif strdisplaywidth(l:atual . ' ' . l:pal) <= a:larg
      let l:atual .= ' ' . l:pal
    else
      call add(l:res, l:atual)
      let l:atual = l:pal
    endif
  endfor
  if l:atual !=# '' || empty(l:res)
    call add(l:res, l:atual)
  endif
  return l:res
endfunction

function! s:Completa(txt, larg) abort
  return a:txt . repeat(' ', a:larg - strdisplaywidth(a:txt))
endfunction

" Tabelas do buffer: [[cabeçalho, última linha], ...]
function! s:Tabelas() abort
  let l:tabs = []
  let l:ult = line('$')
  let l:l = 1
  while l:l < l:ult
    if getline(l:l) =~# '^\s*|' && getline(l:l + 1) =~# '^\s*|\s*:\=-\{3,}'
      let l:fim = l:l + 1
      while l:fim < l:ult && getline(l:fim + 1) =~# '^\s*|'
        let l:fim += 1
      endwhile
      call add(l:tabs, [l:l, l:fim])
      let l:l = l:fim + 1
    else
      let l:l += 1
    endif
  endwhile
  return l:tabs
endfunction

" Desenha a tabela: lista de [texto, tipo]
function! s:Desenha(ini, fim, largura) abort
  let l:rows = []
  for l:k in [a:ini] + range(a:ini + 2, a:fim)
    let l:txt = getline(l:k)
    let l:b = s:Barras(l:txt)
    call add(l:rows, map(range(len(l:b) - 1),
          \ 's:Visivel(l:txt[l:b[v:val] : l:b[v:val + 1] - 2])'))
  endfor
  let l:ncol = max(map(copy(l:rows), 'len(v:val)'))
  call map(l:rows, 'v:val + repeat([""], l:ncol - len(v:val))')
  let l:maxw = map(range(l:ncol),
        \ 'max([1] + map(copy(l:rows), "strdisplaywidth(v:val[" . v:val . "])"))')
  let l:teto = s:Teto(l:maxw, a:largura - 3 * l:ncol - 1, 6)
  let l:colw = map(copy(l:maxw), 'min([v:val, l:teto])')
  let l:regua = repeat('─', eval(join(l:colw, '+')) + 3 * l:ncol + 1)
  let l:blocos = map(copy(l:rows),
        \ 'map(range(l:ncol), "s:Quebra(l:rows[" . v:key . "][v:val], l:colw[v:val])")')
  " régua entre as linhas só se alguma célula quebrou (senão fica alta à toa)
  let l:quebrou = len(filter(copy(l:blocos), 'max(map(copy(v:val), "len(v:val)")) > 1')) > 0
  let l:saida = [[l:regua, 'mdTabVRegua']]
  for l:r in range(len(l:blocos))
    let l:alt = max(map(copy(l:blocos[l:r]), 'len(v:val)'))
    for l:i in range(l:alt)
      call add(l:saida, ['│ ' . join(map(range(l:ncol),
            \ 's:Completa(get(l:blocos[l:r][v:val], l:i, ""), l:colw[v:val])'), ' │ ') . ' │',
            \ l:r == 0 ? 'mdTabVCab' : 'mdTabV'])
    endfor
    if l:r == 0 || l:quebrou || l:r == len(l:blocos) - 1
      call add(l:saida, [l:regua, 'mdTabVRegua'])
    endif
  endfor
  return l:saida
endfunction

" Linha do fold fechado = régua de baixo da tabela
function! s:Rodape() abort
  return get(get(b:, 'md_rodape', {}), v:foldstart, '')
endfunction

function! s:Renderiza() abort
  call prop_remove({'types': s:TIPOS, 'all': 1})
  setlocal foldmethod=manual foldenable foldlevel=0
  let &l:fillchars = 'fold: '
  let &l:foldtext = s:SID . 'Rodape()'
  normal! zE
  let b:md_tabs = s:Tabelas()
  let b:md_rodape = {}
  let b:md_aberta = []
  let l:info = getwininfo(win_getid())[0]
  let l:largura = l:info.width - l:info.textoff - 1
  let l:cur = line('.')
  for [l:ini, l:fim] in b:md_tabs
    if l:ini <= l:cur && l:cur <= l:fim
      let b:md_aberta = [l:ini, l:fim]
      continue
    endif
    if l:ini > 1
      let [l:ancora, l:lado] = [l:ini - 1, 'below']
    elseif l:fim < line('$')
      let [l:ancora, l:lado] = [l:fim + 1, 'above']
    else
      continue
    endif
    let l:desenho = s:Desenha(l:ini, l:fim, l:largura)
    " a última régua é o próprio fold; o resto vai como texto virtual
    for [l:txt, l:tipo] in l:desenho[: -2]
      call prop_add(l:ancora, 0, {'type': l:tipo, 'text': l:txt,
            \ 'text_align': l:lado, 'text_wrap': 'truncate'})
    endfor
    let b:md_rodape[l:ini] = l:desenho[-1][0]
    execute l:ini . ',' . l:fim . 'fold'
  endfor
endfunction

" Cursor entrou/saiu de uma tabela: abre crua / desenha de novo
function! s:Cursor() abort
  if !exists('b:md_tabs')
    return
  endif
  let l:cur = line('.')
  let l:dentro = []
  for l:t in b:md_tabs
    if l:t[0] <= l:cur && l:cur <= l:t[1]
      let l:dentro = l:t
      break
    endif
  endfor
  let l:antes = get(b:, 'md_linha', l:cur)
  let b:md_linha = l:cur
  if l:dentro == b:md_aberta
    return
  endif
  let l:vista = winsaveview()
  call s:Renderiza()
  call winrestview(l:vista)
  " entrou subindo (vindo de baixo): cai na última linha, não no cabeçalho
  if !empty(l:dentro) && l:antes > l:dentro[1]
    call cursor(l:dentro[1], 1)
  endif
endfunction

augroup md_tabela
  autocmd! * <buffer>
  autocmd BufWinEnter,TextChanged,InsertLeave,VimResized,WinResized <buffer> call s:Renderiza()
  autocmd CursorMoved <buffer> call s:Cursor()
augroup END
call s:Renderiza()
