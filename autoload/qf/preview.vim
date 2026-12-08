let s:save_cpo = &cpo
set cpo&vim

let s:buf = -1
let s:popup = -1
let s:cache = {}
let s:state = {
      \ 'path': '',
      \ 'mtime': 0,
      \ 'lnum': 0,
      \ 'top': 1,
      \ 'total': 0,
      \ 'height': 0,
      \ 'winid': 0,
      \ 'geo': {},
      \ }

function! s:cfg_num(name, default) abort
  let value = get(g:, a:name, a:default)
  if type(value) == v:t_number || type(value) == v:t_bool
    return value + 0
  endif
  return a:default
endfunction

function! s:valid() abort
  if s:popup <= 0
    return 0
  endif
  return !empty(popup_getpos(s:popup))
endfunction

function! qf#preview#is_open() abort
  return s:valid()
endfunction

function! qf#preview#path() abort
  return s:state.path
endfunction

function! qf#preview#buf() abort
  return s:buf
endfunction

function! qf#preview#firstline() abort
  if !s:valid()
    return 0
  endif
  return get(popup_getpos(s:popup), 'firstline', 0)
endfunction

function! s:ensure_buf() abort
  if s:buf > 0 && bufexists(s:buf)
    return s:buf
  endif
  let s:buf = bufadd('')
  if !bufloaded(s:buf)
    call bufload(s:buf)
  endif
  call setbufvar(s:buf, '&buftype', 'nofile')
  call setbufvar(s:buf, '&bufhidden', 'hide')
  call setbufvar(s:buf, '&swapfile', 0)
  call setbufvar(s:buf, '&buflisted', 0)
  call setbufvar(s:buf, '&undolevels', -1)
  call setbufvar(s:buf, '&modifiable', 1)
  return s:buf
endfunction

function! s:set_lines(lines) abort
  let buf = s:ensure_buf()
  let lines = empty(a:lines) ? [''] : a:lines
  let old = get(getbufinfo(buf), 0, {'linecount': 0}).linecount
  call setbufvar(buf, '&modifiable', 1)
  try
    call setbufline(buf, 1, lines)
    if old > len(lines)
      call deletebufline(buf, len(lines) + 1, old)
    endif
  catch
  finally
    call setbufvar(buf, '&modified', 0)
    call setbufvar(buf, '&modifiable', 0)
  endtry
endfunction

function! s:set_filetype(path) abort
  let ft = s:filetype(a:path)
  let buf = s:ensure_buf()
  if getbufvar(buf, '&filetype') !=# ft
    noautocmd call setbufvar(buf, '&filetype', ft)
  endif
  if getbufvar(buf, '&syntax') !=# ft
    silent! call setbufvar(buf, '&syntax', ft)
  endif
endfunction

function! s:setup_popup() abort
  call win_execute(s:popup,
        \ 'setlocal number numberwidth=4 norelativenumber nocursorline '
        \ . 'nolist nospell signcolumn=no foldcolumn=0')
endfunction

function! s:read(path) abort
  let mtime = getftime(a:path)
  let size = getfsize(a:path)
  if mtime < 0 || size < 0
    return {}
  endif
  if size > s:cfg_num('qf_preview_max_size', 2 * 1024 * 1024)
    return {}
  endif

  let hit = get(s:cache, a:path, {})
  if !empty(hit) && hit.mtime == mtime && hit.size == size
    return hit
  endif

  try
    let lines = readfile(a:path)
  catch
    return {}
  endtry
  if empty(lines)
    let lines = ['']
  endif
  if len(s:cache) >= 64
    let s:cache = {}
  endif
  let s:cache[a:path] = {'mtime': mtime, 'size': size, 'lines': lines}
  return s:cache[a:path]
endfunction

function! s:path(item) abort
  return qf#item_path(a:item)
endfunction

function! s:line(item, lines) abort
  let lnum = get(a:item, 'lnum', 0)
  if lnum > 0
    return lnum
  endif
  let pat = get(a:item, 'pattern', '')
  if !empty(pat)
    try
      let idx = match(a:lines, pat)
    catch
      let idx = -1
    endtry
    if idx >= 0
      return idx + 1
    endif
  endif
  return 1
endfunction

function! s:geometry(winid) abort
  let info = a:winid > 0 ? getwininfo(a:winid) : getwininfo(win_getid())
  if empty(info)
    return {}
  endif
  let info = info[0]

  let tabline = (&showtabline == 2
        \ || (&showtabline == 1 && tabpagenr('$') > 1)) ? 1 : 0
  let top = 1 + tabline
  let bottom = &lines - &cmdheight
  let qf_top = info.winrow
  let qf_bottom = info.winrow + info.height + get(info, 'status_height', 1) - 1
  let above = qf_top - top
  let below = bottom - qf_bottom

  if above >= below && above >= 6
    let region_top = top
    let rows = above
  elseif below >= 6
    let region_top = qf_bottom + 1
    let rows = below
  else
    return {}
  endif

  let width = &columns - 4
  let height = rows - 2
  if width < 20 || height < 2
    return {}
  endif
  return {'line': region_top, 'col': 1, 'width': width, 'height': height}
endfunction

function! s:title(path, lnum) abort
  let name = fnamemodify(a:path, ':~:.')
  if strchars(name) > 70
    let name = '...' . strcharpart(name, strchars(name) - 67)
  endif
  return ' ' . name . ':' . a:lnum . ' '
endfunction

function! s:special_filetypes() abort
  return {
        \ 'Makefile': 'make',
        \ 'makefile': 'make',
        \ 'GNUmakefile': 'make',
        \ 'Dockerfile': 'dockerfile',
        \ 'CMakeLists.txt': 'cmake',
        \ 'Vagrantfile': 'ruby',
        \ 'Gemfile': 'ruby',
        \ 'Rakefile': 'ruby',
        \ 'go.mod': 'gomod',
        \ 'go.sum': 'gosum',
        \ '.gitignore': 'gitignore',
        \ '.gitconfig': 'gitconfig',
        \ '.bashrc': 'sh',
        \ '.zshrc': 'zsh',
        \ '.vimrc': 'vim',
        \ '.env': 'sh',
        \ }
endfunction

function! s:ext_filetypes() abort
  return {
        \ 'c': 'c', 'h': 'c',
        \ 'cpp': 'cpp', 'cc': 'cpp', 'cxx': 'cpp',
        \ 'hpp': 'cpp', 'hh': 'cpp', 'hxx': 'cpp',
        \ 'py': 'python', 'pyi': 'python', 'pyw': 'python',
        \ 'js': 'javascript', 'mjs': 'javascript', 'cjs': 'javascript',
        \ 'jsx': 'javascriptreact',
        \ 'ts': 'typescript', 'mts': 'typescript', 'cts': 'typescript',
        \ 'tsx': 'typescriptreact',
        \ 'vue': 'vue', 'svelte': 'svelte',
        \ 'go': 'go', 'rs': 'rust', 'java': 'java',
        \ 'kt': 'kotlin', 'kts': 'kotlin', 'scala': 'scala',
        \ 'groovy': 'groovy', 'rb': 'ruby', 'php': 'php',
        \ 'pl': 'perl', 'pm': 'perl', 'lua': 'lua', 'vim': 'vim',
        \ 'sh': 'sh', 'bash': 'sh', 'zsh': 'zsh', 'fish': 'fish',
        \ 'ps1': 'powershell',
        \ 'json': 'json', 'jsonc': 'jsonc', 'yaml': 'yaml', 'yml': 'yaml',
        \ 'toml': 'toml', 'ini': 'dosini', 'conf': 'conf', 'cfg': 'conf',
        \ 'md': 'markdown', 'markdown': 'markdown', 'rst': 'rst', 'tex': 'tex',
        \ 'html': 'html', 'htm': 'html', 'xml': 'xml', 'svg': 'xml',
        \ 'css': 'css', 'scss': 'scss', 'less': 'less', 'sass': 'sass',
        \ 'sql': 'sql', 'graphql': 'graphql', 'proto': 'proto',
        \ 'txt': 'text', 'log': 'text', 'diff': 'diff', 'patch': 'diff',
        \ }
endfunction

function! s:filetype(path) abort
  let base = fnamemodify(a:path, ':t')
  let ext = tolower(fnamemodify(a:path, ':e'))
  let custom = get(g:, 'qf_preview_filetypes', {})
  if type(custom) == v:t_dict
    if has_key(custom, base)
      return custom[base]
    endif
    if has_key(custom, ext)
      return custom[ext]
    endif
  endif
  let special = s:special_filetypes()
  if has_key(special, base)
    return special[base]
  endif
  return get(s:ext_filetypes(), ext, '')
endfunction

function! s:highlight(lnum) abort
  if !s:valid()
    return
  endif
  call win_execute(s:popup, 'silent! call clearmatches()')
  call win_execute(s:popup,
        \ 'silent! call matchaddpos("QfPreviewLine", [[' . a:lnum . ']], 10)')
endfunction

function! qf#preview#show(item) abort
  if empty(a:item) || !get(a:item, 'valid', 1)
    call qf#preview#close()
    return
  endif
  let path = s:path(a:item)
  if empty(path) || !filereadable(path)
    call qf#preview#close()
    return
  endif
  let file = s:read(path)
  if empty(file)
    call qf#preview#close()
    return
  endif

  let lines = file.lines
  let lnum = s:line(a:item, lines)
  if lnum > len(lines)
    let lnum = len(lines)
  endif

  let winid = win_getid()
  let geo = s:geometry(winid)
  if empty(geo)
    call qf#preview#close()
    return
  endif

  if s:state.path !=# path || s:state.mtime != file.mtime
    call s:set_lines(lines)
    call s:set_filetype(path)
  endif

  let max_top = max([1, len(lines) - geo.height + 1])
  let top = min([max_top, max([1, lnum - geo.height / 2])])
  let title = s:title(path, lnum)

  if s:valid()
    if get(s:state, 'geo', {}) != geo
      silent! call popup_move(s:popup, {'line': geo.line, 'col': geo.col})
      silent! call popup_setoptions(s:popup, {
            \ 'minwidth': geo.width, 'maxwidth': geo.width,
            \ 'minheight': geo.height, 'maxheight': geo.height})
      let s:state.geo = geo
    endif
    silent! call popup_setoptions(s:popup,
          \ {'title': title, 'firstline': top})
  else
    let s:popup = popup_create(s:ensure_buf(), {
          \ 'line': geo.line, 'col': geo.col,
          \ 'minwidth': geo.width, 'maxwidth': geo.width,
          \ 'minheight': geo.height, 'maxheight': geo.height,
          \ 'border': [1, 1, 1, 1], 'padding': [0, 1, 0, 1],
          \ 'scrollbar': 1, 'wrap': s:cfg_num('qf_preview_wrap', 0),
          \ 'title': title, 'zindex': 60, 'fixed': 1, 'firstline': top,
          \ })
    if s:popup <= 0
      return
    endif
    let s:state.geo = geo
    call s:setup_popup()
  endif

  let s:state.path = path
  let s:state.mtime = file.mtime
  let s:state.lnum = lnum
  let s:state.top = top
  let s:state.total = len(lines)
  let s:state.height = geo.height
  let s:state.winid = winid

  call s:highlight(lnum)
endfunction

function! qf#preview#scroll(delta) abort
  if !s:valid()
    return
  endif
  let pos = popup_getpos(s:popup)
  let cur = get(pos, 'firstline', s:state.top)
  let max_top = max([1, s:state.total - s:state.height + 1])
  let top = min([max_top, max([1, cur + a:delta])])
  if top == cur
    return
  endif
  silent! call popup_setoptions(s:popup, {'firstline': top})
  let s:state.top = top
endfunction

function! qf#preview#resize() abort
  if !s:valid()
    return
  endif
  let geo = s:geometry(s:state.winid)
  if empty(geo)
    call qf#preview#close()
    return
  endif
  silent! call popup_move(s:popup, {'line': geo.line, 'col': geo.col})
  silent! call popup_setoptions(s:popup, {
        \ 'minwidth': geo.width, 'maxwidth': geo.width,
        \ 'minheight': geo.height, 'maxheight': geo.height})
  let max_top = max([1, s:state.total - geo.height + 1])
  let top = min([max_top,
        \ max([1, get(popup_getpos(s:popup), 'firstline', s:state.top)])])
  silent! call popup_setoptions(s:popup, {'firstline': top})
  let s:state.geo = geo
  let s:state.height = geo.height
  let s:state.top = top
endfunction

function! qf#preview#on_win_closed(winid) abort
  if a:winid > 0 && a:winid == s:state.winid
    call qf#preview#close()
  endif
endfunction

function! qf#preview#close() abort
  if s:valid()
    silent! call popup_close(s:popup)
  endif
  let s:popup = -1
  let s:state.path = ''
  let s:state.mtime = 0
  let s:state.lnum = 0
  let s:state.top = 1
  let s:state.total = 0
  let s:state.height = 0
  let s:state.winid = 0
  let s:state.geo = {}
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
