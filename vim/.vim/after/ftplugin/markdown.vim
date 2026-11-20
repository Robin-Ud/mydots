" Alinha as colunas das tabelas markdown na tela, sem mexer no arquivo:
" calcula a largura de cada célula como ela aparece depois do conceal
" (sem **, `, [[alvo|]]...) e completa com espaço virtual (text property
" inline, vim 9). Par do after/syntax/markdown.vim. A linha do cursor
" mostra o texto cru, então só ela desalinha enquanto você edita.

if !has('textprop') || !has('patch-9.0.0067')
  finish
endif

if empty(prop_type_get('mdTabPad'))
  call prop_type_add('mdTabPad', {})
  call prop_type_add('mdTabPadSep', {'highlight': 'Conceal'})
endif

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

" Largura na tela de uma célula depois do conceal
function! s:Larg(cel) abort
  let l:c = a:cel
  let l:c = substitute(l:c, '\[\[\%([^]|]\{-}\\\=|\)\=\([^]]*\)\]\]', '\1', 'g')
  let l:c = substitute(l:c, '!\=\[\([^]]*\)\]([^)]*)', '\1', 'g')
  let l:c = substitute(l:c, '\*\*\|__\|`', '', 'g')
  let l:c = substitute(l:c, '\*\(\S\%([^*]*\S\)\=\)\*', '\1', 'g')
  return strdisplaywidth(l:c)
endfunction

function! s:Alinha() abort
  call prop_remove({'types': ['mdTabPad', 'mdTabPadSep'], 'all': 1})
  let l:ult = line('$')
  let l:l = 1
  while l:l <= l:ult
    if getline(l:l) !~# '^\s*|' || getline(l:l + 1) !~# '^\s*|\s*:\=-\{3,}'
      let l:l += 1
      continue
    endif
    " bloco da tabela: do cabeçalho até a primeira linha que não começa com |
    let l:fim = l:l + 1
    while l:fim + 1 <= l:ult && getline(l:fim + 1) =~# '^\s*|'
      let l:fim += 1
    endwhile
    let l:linhas = []
    let l:maxw = []
    for l:k in range(l:l, l:fim)
      let l:txt = getline(l:k)
      let l:b = s:Barras(l:txt)
      let l:ws = []
      for l:j in range(len(l:b) - 1)
        let l:cel = l:txt[l:b[l:j] : l:b[l:j + 1] - 2]
        let l:w = l:k == l:l + 1 ? strchars(l:cel) : s:Larg(l:cel)
        call add(l:ws, l:w)
        if l:j >= len(l:maxw)
          call add(l:maxw, l:w)
        elseif l:w > l:maxw[l:j]
          let l:maxw[l:j] = l:w
        endif
      endfor
      call add(l:linhas, [l:k, l:b, l:ws])
    endfor
    for [l:k, l:b, l:ws] in l:linhas
      let l:sep = l:k == l:l + 1
      for l:j in range(len(l:ws))
        let l:pad = l:maxw[l:j] - l:ws[l:j]
        if l:pad > 0
          call prop_add(l:k, l:b[l:j + 1], {
                \ 'type': l:sep ? 'mdTabPadSep' : 'mdTabPad',
                \ 'text': repeat(l:sep ? '─' : ' ', l:pad)})
        endif
      endfor
    endfor
    let l:l = l:fim + 1
  endwhile
endfunction

augroup md_tabela
  autocmd! * <buffer>
  autocmd BufWinEnter,TextChanged,InsertLeave <buffer> call s:Alinha()
augroup END
call s:Alinha()
