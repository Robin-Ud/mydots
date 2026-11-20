" ~/.vimrc — o vi das coisas rápidas (o que demora vai pro VSCode).
"
" No Fedora o `vi` é o vim-minimal: sem eval, sem syntax, sem clipboard.
" Por isso aqui só tem `set` e `map`: nada de if/let/syntax on, que dão
" erro E319 nessa versão. O vim completo (vim-enhanced) lê isto também.

set nocompatible
set encoding=utf-8
set number relativenumber
set incsearch hlsearch ignorecase smartcase
set tabstop=4 shiftwidth=4 expandtab
set backspace=indent,eol,start
set noswapfile
set belloff=all
set mouse=a
set scrolloff=5
set ruler

" Movimento em jklç (igual ao VSCode)
noremap j h
noremap k j
noremap l k
noremap ç l

" Splits (:vsp / :sp) no mesmo jklç: Ctrl+w e a direção; Ctrl+w w alterna
nnoremap <C-w>j <C-w>h
nnoremap <C-w>k <C-w>j
nnoremap <C-w>l <C-w>k
nnoremap <C-w>ç <C-w>l

" h / H: linha nova embaixo / em cima sem sair do modo normal
nnoremap h m`o<Esc>``
nnoremap H m`O<Esc>``

" Espaço+w salva
nnoremap <Space>w :w<CR>

" --- Clipboard compartilhado (só no vim-enhanced) ----------------------
" Nenhum vim do Fedora tem +clipboard, então vai por wl-copy/wl-paste:
"   y      -> também vai pro clipboard (cola com Ctrl+V em qualquer app)
"   p / P  -> se você deu Ctrl+C em outro app desde o último p, cola isso;
"             senão cola o registro normal (ddp continua trocando linhas)
" O vim-minimal pula tudo entre `if 1` e `endif`; lá Espaço+y copia linhas.
vnoremap <Space>y :w !wl-copy<CR><CR>
if 1
  let g:clip_visto = ''
  function! s:Copia() abort
    if v:event.operator ==# 'y' && v:event.regname ==# ''
      let g:clip_visto = @"
      call system('wl-copy', @")
    endif
  endfunction
  function! s:PuxaClip() abort
    let l:c = system('wl-paste -n 2>/dev/null')
    if v:shell_error == 0 && l:c !=# '' && l:c !=# g:clip_visto
      let g:clip_visto = l:c
      call setreg('"', l:c, l:c =~# "\n$" ? 'l' : 'c')
    endif
    return ''
  endfunction
  augroup clip_wayland
    autocmd!
    autocmd TextYankPost * call s:Copia()
  augroup END
  nnoremap <silent> <expr> p <SID>PuxaClip() . 'p'
  nnoremap <silent> <expr> P <SID>PuxaClip() . 'P'
  xnoremap <silent> <expr> p <SID>PuxaClip() . 'p'
endif
" Mensagem de commit: título pinta de outra cor só depois do 60º caractere
if 1
  let g:gitcommit_summary_length = 60
endif

" --- Vault de notas (zk / Obsidian) ------------------------------------
" Em .md dentro de uma pasta com .zk/ (o ~/obsidian), o vim vira um
" Obsidian de terminal, pro modo viagem:
"   Enter      -> segue o [[link]] debaixo do cursor (Ctrl+o volta)
"   Espaço+b   -> backlinks (quem linka pra cá) na lista do :copen
"   [[ + Tab   -> no modo inserção, completa nome de nota
"   :find nome -> abre qualquer nota do vault (Tab completa)
if 1
  function! s:Raiz() abort
    let l:zk = finddir('.zk', expand('%:p:h') . ';')
    return l:zk ==# '' ? '' : fnamemodify(l:zk, ':p:h:h')
  endfunction
  function! s:Notas(raiz) abort
    return filter(globpath(a:raiz, '**/*.md', 0, 1), 'v:val !~# "/\\.trash/"')
  endfunction
  function! s:SegueLink() abort
    let l:lin = getline('.')
    let l:col = col('.') - 1
    let l:ini = strridx(l:lin, '[[', l:col + 1)
    let l:fim = stridx(l:lin, ']]', l:ini)
    if l:ini < 0 || l:fim < 0 || l:col > l:fim + 1
      execute "normal! \<CR>"
      return
    endif
    let l:alvo = substitute(l:lin[l:ini + 2 : l:fim - 1], '[|#].*', '', '')
    let l:alvo = fnamemodify(l:alvo, ':t')
    let l:acha = filter(s:Notas(b:raiz_zk),
          \ 'fnamemodify(v:val, ":t:r") ==# l:alvo')
    if empty(l:acha)
      echohl WarningMsg | echo 'nota não existe: ' . l:alvo | echohl None
    else
      execute 'edit ' . fnameescape(l:acha[0])
    endif
  endfunction
  function! s:Backlinks() abort
    let l:saida = systemlist('zk list --quiet --link-to ' . shellescape(expand('%:p'))
          \ . ' --format "{{abs-path}}:1:{{title}}" --notebook-dir ' . shellescape(b:raiz_zk))
    if empty(l:saida)
      echo 'nenhum backlink'
      return
    endif
    cgetexpr l:saida
    copen
  endfunction
  function! s:CompletaNota() abort
    let l:ini = strridx(getline('.')[: col('.') - 2], '[[')
    if l:ini < 0
      return "\<Tab>"
    endif
    let l:nomes = map(s:Notas(b:raiz_zk), 'fnamemodify(v:val, ":t:r")')
    let l:digitado = getline('.')[l:ini + 2 : col('.') - 2]
    call complete(l:ini + 3, filter(sort(l:nomes),
          \ 'stridx(tolower(v:val), tolower(l:digitado)) >= 0'))
    return ''
  endfunction
  function! s:Vault() abort
    let b:raiz_zk = s:Raiz()
    if b:raiz_zk ==# ''
      return
    endif
    execute 'setlocal path=' . fnameescape(b:raiz_zk) . '/**'
    setlocal suffixesadd=.md wildignore+=*/.trash/* linebreak
    nnoremap <buffer> <silent> <CR> :call <SID>SegueLink()<CR>
    nnoremap <buffer> <silent> <Space>b :call <SID>Backlinks()<CR>
    inoremap <buffer> <Tab> <C-r>=<SID>CompletaNota()<CR>
  endfunction
  augroup vault_zk
    autocmd!
    autocmd BufRead,BufNewFile *.md call s:Vault()
  augroup END
  set wildmenu
endif
