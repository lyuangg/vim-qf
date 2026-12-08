if exists('g:loaded_qf')
  finish
endif
let g:loaded_qf = 1

if v:version < 900 || !has('popupwin')
  echohl WarningMsg
  echomsg 'vim-qf requires Vim 9.0 with the +popupwin feature'
  echohl None
  finish
endif

let s:save_cpo = &cpo
set cpo&vim

command! -nargs=0 QfToggle call qf#toggle_window()
command! -nargs=0 QfSplit call qf#open_split()

nnoremap <silent> <Plug>(qf-toggle) :<C-u>QfToggle<CR>

if get(g:, 'qf_default_mappings', 1)
  let s:key = get(g:, 'qf_map_toggle', '<leader>cc')
  if !empty(s:key) && empty(maparg(s:key, 'n'))
    execute 'nnoremap <silent> ' . s:key . ' <Plug>(qf-toggle)'
  endif
endif

function! s:highlight() abort
  highlight default link QfPreviewLine QuickFixLine
endfunction

augroup qf_plugin
  autocmd!
  autocmd ColorScheme * call s:highlight()
  autocmd QuickFixCmdPost * call qf#on_post(expand('<amatch>'))
  autocmd FileType qf call qf#setup_buffer()
  autocmd VimResized * call qf#preview#resize()
  autocmd WinClosed * call qf#preview#on_win_closed(str2nr(expand('<amatch>')))
augroup END

call s:highlight()

let &cpo = s:save_cpo
unlet s:save_cpo
