let s:save_cpo = &cpo
set cpo&vim

let s:timer = -1

let s:default_keys = {
      \ 'close': 'q',
      \ 'open': '<CR>',
      \ 'open_tab': '<C-t>',
      \ 'open_split': 's',
      \ 'delete': 'dd',
      \ 'next_file': '<C-n>',
      \ 'prev_file': '<C-p>',
      \ 'scroll_down': 'J',
      \ 'scroll_up': 'K',
      \ }

let s:plug = {
      \ 'close': 'qf-close',
      \ 'open': 'qf-open',
      \ 'open_tab': 'qf-open-tab',
      \ 'open_split': 'qf-open-split',
      \ 'delete': 'qf-delete',
      \ 'next_file': 'qf-next-file',
      \ 'prev_file': 'qf-prev-file',
      \ 'scroll_down': 'qf-scroll-down',
      \ 'scroll_up': 'qf-scroll-up',
      \ }

let s:calls = {
      \ 'close': 'qf#close_window()',
      \ 'open': 'qf#open_entry()',
      \ 'open_tab': 'qf#open_tab()',
      \ 'open_split': 'qf#open_split()',
      \ 'delete': 'qf#delete_entry()',
      \ 'next_file': 'qf#next_file()',
      \ 'prev_file': 'qf#prev_file()',
      \ 'scroll_down': 'qf#scroll(1)',
      \ 'scroll_up': 'qf#scroll(-1)',
      \ }

function! qf#toggle_window() abort
  if qf#is_loclist()
    call qf#preview#close()
    silent! lclose
    return
  endif
  if &filetype ==# 'qf' || getqflist({'winid': 1}).winid > 0
    call qf#preview#close()
    silent! cclose
    return
  endif

  if !empty(getqflist())
    silent! copen
  elseif !empty(getloclist(0))
    silent! lopen
  else
    silent! copen
  endif

  let winid = qf#is_loclist()
        \ ? getloclist(0, {'winid': 1}).winid
        \ : getqflist({'winid': 1}).winid
  if winid > 0
    call win_gotoid(winid)
    call qf#update_preview()
  endif
endfunction

function! qf#on_post(cmd) abort
  let loc = a:cmd =~# '^l'
  let items = loc ? getloclist(0, {'items': 1}).items : getqflist({'items': 1}).items
  if empty(filter(copy(items), 'get(v:val, "valid", 0)'))
    return
  endif

  let winid = 0
  try
    if loc
      silent lopen
      let winid = getloclist(0, {'winid': 1}).winid
    else
      silent copen
      let winid = getqflist({'winid': 1}).winid
    endif
  catch
    return
  endtry
  if winid > 0 && get(g:, 'qf_focus_after_search', 1)
    call s:focus_later(winid)
  endif
endfunction

function! s:focus_later(winid) abort
  if s:timer > 0
    call timer_stop(s:timer)
  endif
  let s:timer = timer_start(0, function('s:focus_cb', [a:winid]))
endfunction

function! s:focus_cb(winid, timer) abort
  let s:timer = -1
  if empty(getwininfo(a:winid))
    return
  endif
  call win_gotoid(a:winid)
  let idx = qf#is_loclist() ? getloclist(0, {'idx': 0}).idx : getqflist({'idx': 0}).idx
  if idx > 0 && idx <= line('$')
    call cursor(idx, 1)
    silent! normal! zz
  endif
  call qf#update_preview()
endfunction

function! qf#setup_buffer() abort
  let keys = extend(copy(s:default_keys), get(g:, 'qf_keys', {}))

  for [action, plug] in items(s:plug)
    execute 'nnoremap <silent> <buffer> <nowait> <Plug>(' . plug . ') '
          \ . ':<C-u>call ' . s:calls[action] . '<CR>'
  endfor

  for [action, plug] in items(s:plug)
    let keys_for_action = type(keys[action]) == v:t_list ? keys[action] : [keys[action]]
    for key in keys_for_action
      if type(key) != v:t_string || empty(key)
        continue
      endif
      execute 'nnoremap <silent> <buffer> <nowait> ' . key
            \ . ' <Plug>(' . plug . ')'
    endfor
  endfor

  augroup qf_buffer
    autocmd! * <buffer>
    autocmd CursorMoved <buffer> call qf#update_preview()
    autocmd WinLeave <buffer> call qf#preview#close()
    autocmd BufWipeout <buffer> call qf#preview#close()
  augroup END
endfunction

function! qf#update_preview() abort
  if &filetype !=# 'qf'
    return
  endif
  let item = qf#current_item()
  if empty(item) || !get(item, 'valid', 1)
    call qf#preview#close()
    return
  endif
  call qf#preview#show(item)
endfunction

function! qf#items() abort
  if qf#is_loclist()
    return getloclist(0, {'items': 1}).items
  endif
  return getqflist({'items': 1}).items
endfunction

function! qf#current_item() abort
  if &filetype !=# 'qf'
    return {}
  endif
  let items = qf#items()
  let idx = line('.')
  if idx < 1 || idx > len(items)
    return {}
  endif
  return items[idx - 1]
endfunction

function! qf#is_loclist() abort
  let info = getwininfo(win_getid())
  return !empty(info) && get(info[0], 'loclist', 0)
endfunction

function! qf#close_window() abort
  call qf#preview#close()
  if qf#is_loclist()
    silent! lclose
  else
    silent! cclose
  endif
endfunction

function! qf#open_entry() abort
  let idx = line('.')
  if idx < 1 || idx > len(qf#items())
    return
  endif
  call qf#preview#close()
  if qf#is_loclist()
    silent! execute 'll ' . idx
  else
    silent! execute 'cc ' . idx
  endif
endfunction

function! qf#item_path(item) abort
  let nr = get(a:item, 'bufnr', 0)
  if nr > 0
    let name = bufname(nr)
    if !empty(name)
      return fnamemodify(name, ':p')
    endif
  endif
  let name = get(a:item, 'filename', '')
  return empty(name) ? '' : fnamemodify(name, ':p')
endfunction

function! qf#open_tab() abort
  call s:open_new('tab')
endfunction

function! qf#open_split() abort
  call s:open_new('split')
endfunction

function! s:open_new(kind) abort
  let item = qf#current_item()
  let idx = line('.')
  if empty(item) || idx < 1
    return
  endif
  let list_win = win_getid()
  let loc = qf#is_loclist()
  let nr = get(item, 'bufnr', 0)
  let path = qf#item_path(item)
  call qf#preview#close()

  if loc
    call setloclist(0, [], 'a', {'idx': idx})
  else
    call setqflist([], 'a', {'idx': idx})
  endif

  if nr > 0
    silent! execute (a:kind ==# 'tab' ? 'tab sbuffer ' : 'sbuffer ') . nr
  elseif !empty(path)
    silent! execute (a:kind ==# 'tab' ? 'tabedit ' : 'split ')
          \ . fnameescape(path)
  else
    call qf#open_entry()
    return
  endif

  if win_getid() == list_win
    return
  endif
  call s:jump_to(item)
endfunction

function! s:jump_to(item) abort
  let lnum = get(a:item, 'lnum', 0)
  if lnum > 0
    let col = max([1, get(a:item, 'col', 0)])
    call cursor(min([lnum, line('$')]), col)
    return
  endif
  let pat = get(a:item, 'pattern', '')
  if !empty(pat)
    silent! call search(pat, 'cw')
  endif
endfunction

function! qf#delete_entry() abort
  let items = qf#items()
  let idx = line('.')
  if idx < 1 || idx > len(items)
    return
  endif
  let loc = qf#is_loclist()
  let title = get(loc ? getloclist(0, {'title': 1}) : getqflist({'title': 1}),
        \ 'title', '')
  call remove(items, idx - 1)
  call qf#preview#close()

  if empty(items)
    let what = {'items': [], 'title': title}
    if loc
      call setloclist(0, [], 'r', what)
      silent! lclose
    else
      call setqflist([], 'r', what)
      silent! cclose
    endif
    return
  endif

  let newidx = min([idx, len(items)])
  if loc
    call setloclist(0, [], 'r', {'items': items, 'title': title})
    call setloclist(0, [], 'a', {'idx': newidx})
  else
    call setqflist([], 'r', {'items': items, 'title': title})
    call setqflist([], 'a', {'idx': newidx})
  endif
  call cursor(newidx, 1)
  silent! normal! zz
  call qf#update_preview()
endfunction

function! qf#scroll(step) abort
  let amount = get(g:, 'qf_preview_scroll_lines', 1)
  if type(amount) != v:t_number || amount < 1
    let amount = 10
  endif
  call qf#preview#scroll(a:step * amount)
endfunction

function! qf#next_file() abort
  call s:move_file(1)
endfunction

function! qf#prev_file() abort
  call s:move_file(-1)
endfunction

function! s:item_key(item) abort
  let nr = get(a:item, 'bufnr', 0)
  if nr > 0
    return 'b' . nr
  endif
  return 'f' . get(a:item, 'filename', '')
endfunction

function! s:move_file(step) abort
  let items = qf#items()
  let cur = line('.')
  if cur < 1 || cur > len(items)
    return
  endif
  let key = s:item_key(items[cur - 1])
  let i = cur + a:step
  while i >= 1 && i <= len(items)
    if s:item_key(items[i - 1]) !=# key
      let target = s:item_key(items[i - 1])
      while i > 1 && s:item_key(items[i - 2]) ==# target
        let i -= 1
      endwhile
      call cursor(i, 1)
      silent! normal! zz
      call qf#update_preview()
      return
    endif
    let i += a:step
  endwhile
  echohl WarningMsg
  echomsg 'vim-qf: no more files'
  echohl None
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
