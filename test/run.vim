scriptencoding utf-8
set nocompatible
set noswapfile
set hidden
set laststatus=2

let s:root = expand('<sfile>:p:h:h')
execute 'set rtp^=' . fnameescape(s:root)
let mapleader = ' '
filetype plugin indent on
syntax on
runtime! plugin/qf.vim

let s:base = tempname() . '-vim-qf-test'
call mkdir(s:base, 'p')
let s:a = s:base . '/a.txt'
let s:b = s:base . '/b.txt'
let s:long = s:base . '/long.txt'
call writefile(['a-one', 'a-two', 'a-three'], s:a)
call writefile(['b-one', 'b-two'], s:b)
call writefile(map(range(1, 100), '"line " . v:val'), s:long)
execute 'cd ' . fnameescape(s:base)
execute 'edit ' . fnameescape(s:b)

function! s:qfwin() abort
  return getqflist({'winid': 1}).winid
endfunction

function! s:items() abort
  return getqflist({'items': 1}).items
endfunction

function! s:set_list(items) abort
  call setqflist([], 'r', {'items': a:items, 'title': 'vim-qf-test'})
endfunction

function! s:open() abort
  copen
  call win_gotoid(s:qfwin())
endfunction

function! s:basename(path) abort
  return fnamemodify(a:path, ':t')
endfunction

call assert_true(!empty(maparg('<plug>(qf-toggle)', 'n')))
call assert_true(!empty(maparg('<leader>cc', 'n')))

call s:set_list([
      \ {'filename': s:a, 'lnum': 1, 'text': 'a-one'},
      \ {'filename': s:a, 'lnum': 2, 'text': 'a-two'},
      \ {'filename': s:b, 'lnum': 1, 'text': 'b-one'},
      \ {'filename': s:b, 'lnum': 2, 'text': 'b-two'},
      \ ])
call s:open()
call assert_equal(0, qf#is_loclist())
call assert_match('qf-close', maparg('q', 'n'))
call assert_match('qf-open', maparg('<CR>', 'n'))
call assert_match('qf-next-file', maparg('<C-n>', 'n'))
call assert_match('qf-prev-file', maparg('<C-p>', 'n'))
call assert_match('qf-scroll-down', maparg('J', 'n'))
call assert_match('qf-scroll-up', maparg('K', 'n'))
call assert_match('qf-open-tab', maparg('<C-t>', 'n'))
call assert_match('qf-open-split', maparg('s', 'n'))
call assert_match('qf-delete', maparg('dd', 'n'))
call assert_equal(2, exists(':QfSplit'))

call cursor(1, 1)
call qf#update_preview()
call assert_true(qf#preview#is_open())
call assert_equal('a.txt', s:basename(qf#preview#path()))
call assert_equal(readfile(s:a), getbufline(qf#preview#buf(), 1, '$'))
call assert_equal('text', getbufvar(qf#preview#buf(), '&filetype'))
call assert_equal(1, qf#preview#firstline())

call cursor(3, 1)
call qf#update_preview()
call assert_equal('b.txt', s:basename(qf#preview#path()))
call assert_equal(readfile(s:b), getbufline(qf#preview#buf(), 1, '$'))

call cursor(1, 1)
call qf#next_file()
call assert_equal(3, line('.'))
call qf#next_file()
call assert_equal(3, line('.'))
call qf#prev_file()
call assert_equal(1, line('.'))

execute "normal \<C-n>"
call assert_equal(3, line('.'))
execute "normal \<C-p>"
call assert_equal(1, line('.'))

call s:set_list([{'filename': s:long, 'lnum': 50, 'text': 'hit'}])
call s:open()
call cursor(1, 1)
call qf#update_preview()
let s:top = qf#preview#firstline()
call qf#scroll(1)
call assert_true(qf#preview#firstline() > s:top)
call qf#scroll(-1)
call assert_equal(s:top, qf#preview#firstline())
call qf#preview#resize()
call assert_true(qf#preview#is_open())
let s:lbufs = filter(getbufinfo(),
      \ 'fnamemodify(v:val.name, ":t") ==# "long.txt"')
call assert_true(empty(s:lbufs) || !s:lbufs[0].loaded)

call s:set_list([
      \ {'filename': s:a, 'lnum': 3, 'text': 'a-three'},
      \ {'filename': s:b, 'lnum': 2, 'text': 'b-two'},
      \ ])
call s:open()
call cursor(2, 1)
call qf#update_preview()
call assert_true(qf#preview#is_open())
call qf#open_entry()
call assert_equal('b.txt', expand('%:t'))
call assert_equal(2, line('.'))
call assert_true(!qf#preview#is_open())
call assert_true(s:qfwin() > 0)

call s:open()
call cursor(2, 1)
execute "normal \<CR>"
call assert_equal('b.txt', expand('%:t'))
call assert_equal(2, line('.'))

call s:open()
call cursor(2, 1)
let s:qwin = s:qfwin()
execute "normal \<C-t>"
call assert_equal(2, tabpagenr('$'))
call assert_equal('b.txt', expand('%:t'))
call assert_equal(2, line('.'))
call assert_true(!empty(getwininfo(s:qwin)))
tabclose
call assert_equal(1, tabpagenr('$'))
call assert_true(!empty(getwininfo(s:qwin)))
call win_gotoid(s:qwin)

let s:qwin = s:qfwin()
let s:wins = winnr('$')
call cursor(2, 1)
execute "normal s"
call assert_equal(s:wins + 1, winnr('$'))
call assert_equal('b.txt', expand('%:t'))
call assert_equal(2, line('.'))
call assert_true(s:qfwin() > 0)
call assert_true(win_getid() != s:qfwin())
close
call win_gotoid(s:qwin)

call s:open()
call cursor(1, 1)
call qf#update_preview()
call qf#close_window()
call assert_equal(0, s:qfwin())
call assert_true(!qf#preview#is_open())

call s:set_list([
      \ {'filename': s:a, 'lnum': 1, 'text': 'a-one'},
      \ {'filename': s:a, 'lnum': 2, 'text': 'a-two'},
      \ {'filename': s:b, 'lnum': 1, 'text': 'b-one'},
      \ {'filename': s:b, 'lnum': 2, 'text': 'b-two'},
      \ ])
call s:open()
call cursor(2, 1)
execute "normal dd"
call assert_equal(['a-one', 'b-one', 'b-two'], map(s:items(), 'v:val.text'))
call assert_equal(2, line('.'))
call assert_equal('b.txt', s:basename(qf#preview#path()))
call assert_equal('vim-qf-test', getqflist({'title': 1}).title)
execute "normal dd"
execute "normal dd"
call assert_equal(['a-one'], map(s:items(), 'v:val.text'))
execute "normal dd"
call assert_equal(0, s:qfwin())
call assert_true(empty(getqflist()))

call s:set_list([{'filename': s:a, 'lnum': 1, 'text': 'a-one'}])
call feedkeys("\<Space>cc", 'xt')
call assert_true(s:qfwin() > 0)
call assert_equal(s:qfwin(), win_getid())
call assert_true(qf#preview#is_open())

call feedkeys("\<Space>cc", 'xt')
call assert_equal(0, s:qfwin())
call assert_true(!qf#preview#is_open())

execute 'vimgrep /one/ ' . fnameescape(s:a) . ' ' . fnameescape(s:b)
sleep 50m
call assert_true(s:qfwin() > 0)
call assert_equal(s:qfwin(), win_getid())
call assert_equal(1, line('.'))
call assert_true(qf#preview#is_open())
call assert_equal('a.txt', s:basename(qf#preview#path()))

call feedkeys("\<Space>cc", 'xt')
call assert_equal(0, s:qfwin())
call assert_true(!qf#preview#is_open())

call setqflist([], 'r')
let s:filewin = win_getid()
call setloclist(s:filewin, [], 'r', {'items': [
      \ {'filename': s:a, 'lnum': 2, 'text': 'loc-a'},
      \ {'filename': s:b, 'lnum': 2, 'text': 'loc-b'},
      \ ]})
call feedkeys("\<Space>cc", 'xt')
let s:lwin = getloclist(s:filewin, {'winid': 1}).winid
call assert_true(s:lwin > 0)
call assert_equal(s:lwin, win_getid())
call assert_equal(1, qf#is_loclist())
call assert_equal('a.txt', s:basename(qf#preview#path()))
execute "normal dd"
call assert_equal(1, len(getloclist(s:filewin)))
call assert_equal('loc-b', getloclist(s:filewin)[0].text)
call assert_equal(1, line('.'))
execute "normal q"
call assert_equal(0, getloclist(s:filewin, {'winid': 1}).winid)
call assert_true(!qf#preview#is_open())

call win_gotoid(s:filewin)
call setloclist(s:filewin, [], 'r', {'items': [
      \ {'filename': s:a, 'lnum': 1, 'text': 'only'},
      \ ], 'title': 'loc-only'})
lopen
call win_gotoid(getloclist(s:filewin, {'winid': 1}).winid)
execute "normal dd"
call assert_equal(0, getloclist(s:filewin, {'winid': 1}).winid)
call assert_true(!qf#preview#is_open())

call qf#preview#close()
call delete(s:base, 'rf')

if empty(v:errors)
  call writefile(['PASS'], s:root . '/test/result.txt')
  qall!
else
  call writefile(v:errors, s:root . '/test/result.txt')
  cquit
endif
