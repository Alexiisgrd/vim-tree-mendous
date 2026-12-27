" autoload/treemendous.vim - the file explorer of vim-tree-mendous
" License: MIT (see LICENSE)

let s:save_cpo = &cpo
set cpo&vim

let s:buf = -1         " the buffer of the tree, one for all the tab pages
let s:root = ''        " the folder at the top, without "/" at the end
let s:open = {}        " path of an open folder: 1
let s:cache = {}       " path of a folder: its entries, until a refresh
let s:items = []       " what each line is: {kind, path, depth, col}
let s:positions = {}   " highlight group: [[line, col, length]...]
let s:current = ''     " the file of the window the tree follows
let s:help = 0         " the list of keys shows under the title
let s:tick = 0         " a new number at each drawing
let s:entered = 0      " VimEnter is done

" ------------------------------------------------------------- options

function! s:opt(name, default) abort
  return get(g:, 'treemendous_' . a:name, a:default)
endfunction

function! s:hidden_patterns() abort
  let patterns = s:opt('hide', ['.*'])
  let patterns = type(patterns) == v:t_list ? patterns : [patterns]
  return map(filter(copy(patterns), 'type(v:val) == v:t_string && v:val !=# ""'),
        \ 'glob2regpat(v:val)')
endfunction

" A path without "/" at the end, except the root of the disk.
function! s:clean(path) abort
  return substitute(a:path, '.\zs[/\\]\+$', '', '')
endfunction

function! s:join(dir, name) abort
  return a:dir =~# '[/\\]$' ? a:dir . a:name : a:dir . '/' . a:name
endfunction

function! s:parent(path) abort
  return s:clean(fnamemodify(a:path, ':h'))
endfunction

" Is {path} {dir} or inside it?
function! s:inside(path, dir) abort
  return a:path ==# a:dir || stridx(a:path, a:dir =~# '[/\\]$' ? a:dir : a:dir . '/') == 0
endfunction

" ------------------------------------------------------ the file system

" The entries of a folder: folders first, then files, by name.
function! s:list(dir) abort
  if has_key(s:cache, a:dir)
    return s:cache[a:dir]
  endif
  let base = escape(a:dir ==# '/' ? '' : a:dir, '\*?[]{}`$')
  let paths = glob(base . '/*', 1, 1, 1) + glob(base . '/.[^.]*', 1, 1, 1)
        \ + glob(base . '/..?*', 1, 1, 1)
  let patterns = s:hidden_patterns()
  let entries = []
  for path in paths
    let name = fnamemodify(path, ':t')
    let hidden = 0
    for pattern in patterns
      if name =~# pattern
        let hidden = 1
        break
      endif
    endfor
    call add(entries, {'name': name, 'path': s:join(a:dir, name),
          \ 'dir': isdirectory(path), 'hidden': hidden})
  endfor
  call sort(entries, function('s:by_name'))
  let s:cache[a:dir] = entries
  return entries
endfunction

function! s:by_name(a, b) abort
  if a:a.dir != a:b.dir
    return a:a.dir ? -1 : 1
  endif
  let a = tolower(a:a.name)
  let b = tolower(a:b.name)
  return a ==# b ? (a:a.name ==# a:b.name ? 0 : a:a.name ># a:b.name ? 1 : -1)
        \ : a ># b ? 1 : -1
endfunction

" ------------------------------------------------------------ the lines

function! s:indent(depth) abort
  let guide = s:opt('guide', '|')
  let step = guide ==# '' ? '  ' : guide . repeat(' ', 2 - strdisplaywidth(guide))
  return ' ' . repeat(step, a:depth)
endfunction

function! s:mark(group, lnum, col, length) abort
  if a:length > 0
    if !has_key(s:positions, a:group)
      let s:positions[a:group] = []
    endif
    call add(s:positions[a:group], [a:lnum, a:col, a:length])
  endif
endfunction

function! s:title(width) abort
  let path = fnamemodify(s:root, ':~')
  let path = path =~# '[/\\]$' ? path : path . '/'
  let room = a:width - 2
  if room > 4 && strdisplaywidth(path) > room
    let chars = split(path, '\zs')
    while strdisplaywidth(join(chars, '')) > room - 1
      call remove(chars, 0)
    endwhile
    let path = '<' . join(chars, '')
  endif
  return ' ' . path
endfunction

let s:help_lines = [
      \ '" <CR> o  open, fold',
      \ '" s v t   split, vsplit, tab',
      \ '" p       open, stay here',
      \ '" x       fold the folder',
      \ '" C -     root here, one up',
      \ '" .       hidden items',
      \ '" a r d   add, rename, delete',
      \ '" R       read again',
      \ '" q ?     close, help',
      \ ]

" Add the line of an entry, then its children when it is an open folder.
function! s:walk(dir, depth, lines) abort
  let show = s:opt('hidden', 0)
  let hidden = 0
  let shown = 0
  for entry in s:list(a:dir)
    if entry.hidden && !show
      let hidden += 1
      continue
    endif
    let shown += 1
    call s:add(entry, a:depth, a:lines)
    if entry.dir && has_key(s:open, entry.path)
      call s:walk(entry.path, a:depth + 1, a:lines)
    endif
  endfor
  if !shown && !hidden
    call s:info_line('(empty)', 'empty', a:dir, a:depth, a:lines)
  endif
  if hidden && s:opt('count', 1)
    call s:info_line('(' . hidden . ' hidden)', 'hidden', a:dir, a:depth, a:lines)
  endif
endfunction

function! s:info_line(text, kind, dir, depth, lines) abort
  let indent = s:indent(a:depth)
  call add(a:lines, indent . a:text)
  call s:mark('TreeMendousGuide', len(a:lines), 2, strlen(indent) - 1)
  call s:mark('TreeMendousHidden', len(a:lines), strlen(indent) + 1, strlen(a:text))
  call add(s:items, {'kind': a:kind, 'path': a:dir, 'depth': a:depth,
        \ 'col': strlen(indent) + 1})
endfunction

function! s:add(entry, depth, lines) abort
  let lnum = len(a:lines) + 1
  let text = s:indent(a:depth)
  call s:mark('TreeMendousGuide', lnum, 2, strlen(text) - 1)
  let icons = s:opt('icons', 1) && get(g:, 'loaded_eyecon', 0)
  if a:entry.dir
    let open = has_key(s:open, a:entry.path)
    let icon = icons ? eyecon#folder(a:entry.path, open)
          \ : open ? s:opt('open', '-') : s:opt('closed', '+')
    let start = strlen(text) + 1
    let text .= icon . ' '
    let col = strlen(text) + 1
    let text .= a:entry.name . '/'
    call s:mark('TreeMendousFolder', lnum, start, strlen(text) - start + 1)
  else
    if icons
      let icon = eyecon#file(a:entry.name)
      let padded = eyecon#pad(icon)
      let padded .= padded =~# ' $' ? '' : ' '
      call s:mark(eyecon#group(a:entry.name), lnum, strlen(text) + 1, strlen(icon))
      let text .= padded
    else
      let text .= repeat(' ', strdisplaywidth(s:opt('closed', '+')) + 1)
    endif
    let col = strlen(text) + 1
    let text .= a:entry.name
    if a:entry.path ==# s:current
      call s:mark('TreeMendousCurrent', lnum, col, strlen(a:entry.name))
    endif
  endif
  for [name, part] in s:parts()
    let value = s:part_text(part, a:entry)
    if value !=# ''
      call s:mark(get(part, 'group', 'TreeMendousPart'), lnum, strlen(text) + 2, strlen(value))
      let text .= ' ' . value
    endif
  endfor
  call add(a:lines, text)
  call add(s:items, {'kind': a:entry.dir ? 'dir' : 'file', 'path': a:entry.path,
        \ 'depth': a:depth, 'col': col})
endfunction

" ----------------------------------------------------- the other plugins

function! s:parts() abort
  let parts = get(g:, 'treemendous_parts', {})
  if type(parts) != v:t_dict
    return []
  endif
  let list = []
  for name in sort(keys(parts))
    if type(parts[name]) == v:t_dict && has_key(parts[name], 'text')
      call add(list, [name, parts[name]])
    endif
  endfor
  return list
endfunction

function! s:part_text(part, entry) abort
  try
    let value = call(a:part.text, [a:entry.path, a:entry.dir])
  catch
    return ''
  endtry
  return type(value) == v:t_string ? substitute(value, '[\n\r]', ' ', 'g')
        \ : type(value) == v:t_number ? (value ? string(value) : '') : ''
endfunction

" ---------------------------------------------------------- the drawing

" Write the lines of the tree: in the window of the tree only.
function! s:render() abort
  let keep = s:path_at(line('.'))
  let view = winsaveview()
  let s:positions = {}
  let lines = [s:title(winwidth(0))]
  call s:mark('TreeMendousTitle', 1, 2, strlen(lines[0]) - 1)
  let s:items = [{'kind': 'title', 'path': s:root, 'depth': -1, 'col': 2}]
  if s:help
    for line in s:help_lines
      call add(lines, line)
      call s:mark('TreeMendousHelp', len(lines), 1, strlen(line))
      call add(s:items, {'kind': 'help', 'path': '', 'depth': -1, 'col': 1})
    endfor
  endif
  call s:walk(s:root, 0, lines)
  setlocal modifiable
  silent keepjumps %delete _
  call setline(1, lines)
  setlocal nomodifiable nomodified
  let s:tick += 1
  call s:paint()
  call winrestview(view)
  let lnum = s:line_of(keep)
  if lnum > 0 && lnum != line('.')
    call cursor(lnum, s:items[lnum - 1].col)
  endif
endfunction

" The highlights of a window: matches, so that they show with or without
" ":syntax on", and in a window of each tab page.
function! s:paint() abort
  for id in get(w:, 'treemendous_matches', [])
    silent! call matchdelete(id)
  endfor
  let w:treemendous_matches = []
  for [group, positions] in items(s:positions)
    let i = 0
    while i < len(positions)
      call add(w:treemendous_matches, matchaddpos(group, positions[i : i + 7]))
      let i += 8
    endwhile
  endfor
  let w:treemendous_tick = s:tick
endfunction

function! s:path_at(lnum) abort
  return get(get(s:items, a:lnum - 1, {}), 'path', '')
endfunction

" The line of {path}: an entry first, else an info line of that folder.
function! s:line_of(path) abort
  if a:path ==# ''
    return 0
  endif
  let found = 0
  let i = 0
  for item in s:items
    let i += 1
    if item.path ==# a:path
      if item.kind ==# 'dir' || item.kind ==# 'file' || item.kind ==# 'title'
        return i
      endif
      let found = found ? found : i
    endif
  endfor
  return found
endfunction

" Draw the tree again where it shows, and come back. {path}: the line to
" put the cursor on. Not shown: drawn when it shows.
function! s:redraw(...) abort
  let win = bufwinnr(treemendous#buffer())
  if win < 0
    return
  endif
  let here = win_getid()
  let before = win_getid(winnr('#'))
  if win != winnr()
    noautocmd execute win . 'wincmd w'
  endif
  call s:render()
  if a:0 && a:1 !=# ''
    let lnum = s:line_of(a:1)
    if lnum > 0
      call cursor(lnum, s:items[lnum - 1].col)
    endif
  endif
  if win_getid() != here
    if before
      noautocmd call win_gotoid(before)
    endif
    noautocmd call win_gotoid(here)
  endif
endfunction

" -------------------------------------------------- the window and buffer

function! treemendous#buffer() abort
  return s:buf > 0 && bufexists(s:buf) ? s:buf : -1
endfunction

function! treemendous#root() abort
  return s:root
endfunction

" The path of a line of the tree (the cursor line in the tree window).
function! treemendous#path(...) abort
  let lnum = a:0 ? a:1 : bufnr('%') == s:buf ? line('.') : 0
  let item = get(s:items, lnum - 1, {})
  return get(item, 'kind', '') =~# '^\%(dir\|file\|title\)$' ? item.path : ''
endfunction

" Is the tree shown in this tab page?
function! treemendous#shown() abort
  return bufwinnr(treemendous#buffer()) > 0
endfunction

function! s:create() abort
  let side = s:opt('side', 'left') ==# 'right' ? 'botright' : 'topleft'
  let width = max([s:opt('width', 30), 10])
  if treemendous#buffer() > 0
    execute 'silent keepalt ' . side . ' vertical ' . width . 'split'
    execute 'silent keepalt buffer ' . s:buf
  else
    execute 'silent keepalt ' . side . ' vertical ' . width . 'new'
    let s:buf = bufnr('%')
    execute 'silent keepalt file ' . fnameescape('TreeMendous')
    setlocal buftype=nofile bufhidden=hide noswapfile nobuflisted nomodifiable
    setlocal nomodeline undolevels=-1
    call s:keys()
    setfiletype treemendous
  endif
  setlocal nonumber norelativenumber nowrap nolist nospell nofoldenable
  setlocal foldcolumn=0 winfixwidth cursorline
  if exists('&signcolumn')
    setlocal signcolumn=no
  endif
  if exists('&colorcolumn')
    setlocal colorcolumn=
  endif
  if !get(g:, 'loaded_statusquo', 0)
    setlocal statusline=\ %{treemendous#statusline()}
  endif
endfunction

function! treemendous#statusline() abort
  let name = fnamemodify(s:root, ':t')
  return name ==# '' ? s:root : name
endfunction

function! s:keys() abort
  for [keys, action] in [['<CR> o <2-LeftMouse>', 'open'], ['s', 'split'],
        \ ['v', 'vsplit'], ['t', 'tab'], ['p', 'preview'], ['x', 'fold'],
        \ ['C', 'root'], ['- u', 'up'], ['.', 'hidden'], ['a', 'add'],
        \ ['r', 'rename'], ['d', 'delete'], ['R', 'refresh'], ['q', 'quit'],
        \ ['?', 'help']]
    for key in split(keys)
      execute 'nnoremap <buffer> <silent> <nowait> ' . key
            \ . ' :<C-u>call treemendous#action(''' . action . ''')<CR>'
    endfor
  endfor
endfunction

" :TreeMendous [folder]: show the tree, or close it without a folder.
function! treemendous#command(dir) abort
  if a:dir ==# '' && treemendous#shown()
    call treemendous#close()
  else
    call treemendous#open(a:dir)
  endif
endfunction

" Show the tree of {dir} ('': the last one, else the current directory)
" and go to it.
function! treemendous#open(dir) abort
  let dir = a:dir =~# '^[%#<]' ? expand(a:dir) : a:dir
  let dir = dir ==# '' ? (s:root !=# '' ? s:root : getcwd()) : dir
  let dir = s:clean(fnamemodify(dir, ':p'))
  if !isdirectory(dir)
    echohl ErrorMsg
    echomsg 'TreeMendous: not a folder: ' . dir
    echohl None
    return
  endif
  call s:set_root(dir)
  let win = bufwinnr(treemendous#buffer())
  if win > 0
    execute win . 'wincmd w'
  else
    call s:create()
  endif
  call s:render()
endfunction

function! s:set_root(dir) abort
  if a:dir !=# s:root
    let s:root = a:dir
    let s:cache = {}
  endif
endfunction

function! treemendous#close() abort
  let win = bufwinnr(treemendous#buffer())
  if win < 0
    return
  endif
  if winnr('$') == 1
    " The last window: something else to show instead.
    enew
    return
  endif
  execute win . 'close'
endfunction

" :TreeMendousFind: show the current file in the tree.
function! treemendous#find() abort
  let path = expand('%:p')
  if &buftype !=# '' || path ==# '' || bufnr('%') == s:buf
    echohl WarningMsg
    echomsg 'TreeMendous: no file here'
    echohl None
    return
  endif
  let path = s:clean(path)
  if s:root ==# '' || !s:inside(path, s:root)
    call s:set_root(s:inside(path, getcwd()) ? s:clean(getcwd()) : s:parent(path))
  endif
  let s:current = path
  call s:open_to(path)
  if !treemendous#shown()
    call s:create()
  else
    execute bufwinnr(s:buf) . 'wincmd w'
  endif
  call s:render()
  let lnum = s:line_of(path)
  if lnum > 0
    call cursor(lnum, s:items[lnum - 1].col)
  endif
endfunction

" Open the folders above {path}, up to the root.
function! s:open_to(path) abort
  let dir = s:parent(a:path)
  while s:inside(dir, s:root) && dir !=# s:root
    let s:open[dir] = 1
    let parent = s:parent(dir)
    if parent ==# dir
      break
    endif
    let dir = parent
  endwhile
endfunction

" Read the options and the folders again, and draw.
function! treemendous#refresh(...) abort
  let s:cache = {}
  let win = bufwinnr(treemendous#buffer())
  if win > 0
    let width = max([s:opt('width', 30), 10])
    if winwidth(win) != width && winnr('$') > 1
      let here = win_getid()
      noautocmd execute win . 'wincmd w'
      execute 'vertical resize ' . width
      noautocmd call win_gotoid(here)
    endif
  endif
  call s:redraw()
endfunction

" Draw again without reading the folders: for another plugin whose texts
" changed.
function! treemendous#redraw() abort
  call s:redraw()
endfunction

" ------------------------------------------------------------- the keys

function! treemendous#action(name) abort
  let item = get(s:items, line('.') - 1, {'kind': '', 'path': ''})
  let kind = item.kind
  if a:name ==# 'open'
    if kind ==# 'dir'
      call s:toggle(item.path)
    elseif kind ==# 'file'
      call s:edit(item.path, 'edit')
    elseif kind ==# 'hidden'
      call s:toggle_hidden()
    elseif kind ==# 'title'
      call s:up()
    endif
  elseif a:name =~# '^\%(split\|vsplit\|tab\|preview\)$'
    if kind ==# 'file'
      call s:edit(item.path, a:name)
    elseif kind ==# 'dir'
      call s:toggle(item.path)
    endif
  elseif a:name ==# 'fold'
    call s:fold(item)
  elseif a:name ==# 'root'
    if kind ==# 'dir'
      call s:set_root(item.path)
      call s:render()
      call cursor(1, 2)
    elseif kind ==# 'file'
      call s:set_root(s:parent(item.path))
      call s:render()
    endif
  elseif a:name ==# 'up'
    call s:up()
  elseif a:name ==# 'hidden'
    call s:toggle_hidden()
  elseif a:name ==# 'refresh'
    let s:cache = {}
    call s:render()
  elseif a:name ==# 'quit'
    call treemendous#close()
  elseif a:name ==# 'help'
    let s:help = !s:help
    call s:render()
  elseif a:name ==# 'add'
    call s:ask_add(item)
  elseif a:name ==# 'rename'
    call s:ask_rename(item)
  elseif a:name ==# 'delete'
    call s:ask_delete(item)
  endif
endfunction

function! s:toggle(path) abort
  if has_key(s:open, a:path)
    call remove(s:open, a:path)
  else
    let s:open[a:path] = 1
  endif
  call s:render()
endfunction

function! s:toggle_hidden() abort
  let g:treemendous_hidden = !s:opt('hidden', 0)
  call s:render()
endfunction

" x: fold the open folder of the cursor, else the one it is in.
function! s:fold(item) abort
  let path = a:item.kind ==# 'dir' && has_key(s:open, a:item.path) ? a:item.path
        \ : a:item.kind =~# '^\%(empty\|hidden\)$' ? a:item.path
        \ : a:item.kind ==# 'title' || a:item.path ==# '' ? '' : s:parent(a:item.path)
  if path ==# '' || path ==# s:root
    return
  endif
  silent! call remove(s:open, path)
  call s:render()
  let lnum = s:line_of(path)
  if lnum > 0
    call cursor(lnum, s:items[lnum - 1].col)
  endif
endfunction

" The root one folder up; the old root stays open.
function! s:up() abort
  let old = s:root
  let parent = s:parent(old)
  if parent ==# old
    return
  endif
  let s:open[old] = 1
  call s:set_root(parent)
  call s:render()
  let lnum = s:line_of(old)
  if lnum > 0
    call cursor(lnum, s:items[lnum - 1].col)
  endif
endfunction

" A window for files: the one before the tree, else another one.
function! s:target() abort
  let usable = 'v:val != winnr() && getbufvar(winbufnr(v:val), "&buftype") ==# ""'
        \ . ' && !getwinvar(v:val, "&previewwindow")'
  let before = winnr('#')
  if before > 0 && !empty(filter([before], usable))
    return before
  endif
  return get(filter(range(1, winnr('$')), usable), 0, 0)
endfunction

" Open {path}: 'edit', 'split', 'vsplit', 'tab' or 'preview'.
function! s:edit(path, how) abort
  let tree = win_getid()
  if a:how ==# 'tab'
    execute 'tabedit ' . fnameescape(a:path)
    return
  endif
  let target = s:target()
  if target == 0
    execute (s:opt('side', 'left') ==# 'right' ? 'topleft' : 'botright') . ' vnew'
    let width = max([s:opt('width', 30), 10])
    let here = win_getid()
    noautocmd call win_gotoid(tree)
    execute 'vertical resize ' . width
    noautocmd call win_gotoid(here)
  else
    execute target . 'wincmd w'
  endif
  let same = s:clean(expand('%:p')) ==# a:path
  if a:how ==# 'split' || a:how ==# 'vsplit'
    execute a:how . ' ' . fnameescape(a:path)
  elseif !same
    let cmd = &modified && !&hidden && bufwinnr(bufnr('%')) == winnr()
          \ && len(win_findbuf(bufnr('%'))) == 1 ? 'split' : 'edit'
    execute cmd . ' ' . fnameescape(a:path)
  endif
  if a:how ==# 'preview'
    call win_gotoid(tree)
  endif
endfunction

" ------------------------------------------------------ files and folders

" The folder in which a new item goes, from the line of the cursor.
function! s:folder_of(item) abort
  if a:item.kind ==# 'dir' || a:item.kind =~# '^\%(empty\|hidden\|title\)$'
    return a:item.path
  endif
  return a:item.kind ==# 'file' ? s:parent(a:item.path) : s:root
endfunction

function! s:error(message) abort
  echohl ErrorMsg
  echomsg 'TreeMendous: ' . a:message
  echohl None
endfunction

function! s:ask_add(item) abort
  let dir = s:folder_of(a:item)
  let name = input('New file in ' . fnamemodify(dir, ':~') . ' (a folder ends with /): ')
  redraw
  if name !=# ''
    call treemendous#add(s:join(dir, name))
  endif
endfunction

" Make the file {path}, or the folder when it ends with "/", and show it.
function! treemendous#add(path) abort
  let folder = a:path =~# '[/\\]$'
  let path = s:clean(fnamemodify(a:path, ':p'))
  if !empty(glob(escape(path, '\*?[]{}`$'), 1, 1, 1))
    return s:error('already there: ' . fnamemodify(path, ':~'))
  endif
  try
    if folder
      call mkdir(path, 'p')
    else
      if !isdirectory(s:parent(path))
        call mkdir(s:parent(path), 'p')
      endif
      if writefile([], path) != 0
        return s:error('cannot write ' . fnamemodify(path, ':~'))
      endif
    endif
  catch
    return s:error(substitute(v:exception, '^Vim\%((\a\+)\)\=:', '', ''))
  endtry
  let s:cache = {}
  if s:root !=# '' && s:inside(path, s:root)
    call s:open_to(path)
  endif
  call s:redraw(path)
  return 1
endfunction

function! s:ask_rename(item) abort
  if a:item.kind !=# 'dir' && a:item.kind !=# 'file'
    return
  endif
  let new = input('Rename to: ', a:item.path, 'file')
  redraw
  if new !=# '' && new !=# a:item.path
    call treemendous#rename(a:item.path, new)
  endif
endfunction

" The buffers of {path} and of what it holds.
function! s:buffers_of(path) abort
  return filter(range(1, bufnr('$')), 'bufexists(v:val) && getbufvar(v:val, "&buftype") ==# ""'
        \ . ' && bufname(v:val) !=# "" && s:inside(s:clean(fnamemodify(bufname(v:val), ":p")), a:path)')
endfunction

" Rename or move {old} to {new}. The buffers of the files follow.
function! treemendous#rename(old, new) abort
  let old = s:clean(fnamemodify(a:old, ':p'))
  let new = s:clean(fnamemodify(a:new, ':p'))
  if !empty(glob(escape(new, '\*?[]{}`$'), 1, 1, 1))
    return s:error('already there: ' . fnamemodify(new, ':~'))
  endif
  let buffers = s:buffers_of(old)
  if !empty(filter(copy(buffers), 'getbufvar(v:val, "&modified")'))
    return s:error('write the changes of its files first')
  endif
  if !isdirectory(s:parent(new))
    call mkdir(s:parent(new), 'p')
  endif
  if rename(old, new) != 0
    return s:error('cannot rename ' . fnamemodify(old, ':~'))
  endif
  call s:follow_buffers(buffers, old, new)
  " Open folders keep their state under the new name.
  for path in keys(s:open)
    if s:inside(path, old)
      call remove(s:open, path)
      let s:open[new . strpart(path, strlen(old))] = 1
    endif
  endfor
  let s:cache = {}
  if s:root !=# '' && s:inside(new, s:root)
    call s:open_to(new)
  endif
  call s:redraw(new)
  return 1
endfunction

" The windows of the renamed files show them under their new name.
function! s:follow_buffers(buffers, old, new) abort
  let here = win_getid()
  for nr in a:buffers
    let path = s:clean(fnamemodify(bufname(nr), ':p'))
    let moved = a:new . strpart(path, strlen(a:old))
    for id in win_findbuf(nr)
      noautocmd call win_gotoid(id)
      execute 'silent keepalt edit ' . fnameescape(moved)
    endfor
    if bufexists(nr) && empty(win_findbuf(nr))
      execute 'silent! bwipeout ' . nr
    endif
  endfor
  noautocmd call win_gotoid(here)
endfunction

function! s:ask_delete(item) abort
  if a:item.kind !=# 'dir' && a:item.kind !=# 'file'
    return
  endif
  let what = fnamemodify(a:item.path, ':~')
  if a:item.kind ==# 'dir'
    let what = 'the folder ' . what . ' and everything in it'
  endif
  if confirm('Delete ' . what . '?', "&Yes\n&No", 2) == 1
    call treemendous#delete(a:item.path)
  endif
endfunction

" Delete {path}, a folder with what it holds. Buffers of its files that no
" window shows are wiped out.
function! treemendous#delete(path) abort
  let path = s:clean(fnamemodify(a:path, ':p'))
  let buffers = s:buffers_of(path)
  if !empty(filter(copy(buffers), 'getbufvar(v:val, "&modified")'))
    return s:error('write or undo the changes of its files first')
  endif
  if delete(path, isdirectory(path) ? 'rf' : '') != 0
    return s:error('cannot delete ' . fnamemodify(path, ':~'))
  endif
  for nr in buffers
    if empty(win_findbuf(nr))
      execute 'silent! bwipeout ' . nr
    endif
  endfor
  for open in keys(s:open)
    if s:inside(open, path)
      call remove(s:open, open)
    endif
  endfor
  let s:cache = {}
  call s:redraw(s:parent(path))
  return 1
endfunction

" ------------------------------------------------------------ the events

" A buffer is entered: follow the file, draw the tree of a new tab page,
" show a folder.
function! treemendous#on_enter() abort
  let nr = bufnr('%')
  if nr == s:buf
    if get(w:, 'treemendous_tick', -1) != s:tick
      call s:paint()
    endif
    if winnr('$') == 1 && s:opt('quit', 1) && tabpagenr('$') >= 1
      call timer_start(0, function('s:quit_alone'))
    endif
    return
  endif
  if &buftype !=# ''
    return
  endif
  let path = expand('%:p')
  if path !=# '' && isdirectory(path)
    if s:entered && s:opt('directories', 1)
      call s:show_folder(nr, path)
    endif
    return
  endif
  call s:follow(path)
endfunction

function! s:follow(path) abort
  if !s:opt('follow', 1) || a:path ==# '' || !treemendous#shown()
    return
  endif
  let path = s:clean(a:path)
  if path ==# s:current
    return
  endif
  let s:current = path
  if s:inside(path, s:root)
    call s:open_to(path)
  endif
  call s:redraw(path)
endfunction

" Only the tree is left: the last file window was closed.
function! s:quit_alone(...) abort
  if winnr('$') != 1 || bufnr('%') != s:buf
    return
  endif
  " With 'hidden', a window can close on a file that has changes: show it again.
  let changed = filter(range(1, bufnr('$')), 'buflisted(v:val) && getbufvar(v:val, "&modified")')
  if tabpagenr('$') == 1 && !empty(changed)
    let last = index(changed, bufnr('#')) >= 0 ? bufnr('#') : changed[0]
    execute (s:opt('side', 'left') ==# 'right' ? 'topleft' : 'botright') . ' vertical sbuffer ' . last
    let here = win_getid()
    noautocmd call win_gotoid(bufwinid(s:buf))
    execute 'vertical resize ' . max([s:opt('width', 30), 10])
    noautocmd call win_gotoid(here)
    return s:error('this file has changes (:w to write them, :qa! to lose them)')
  endif
  try
    if tabpagenr('$') > 1
      tabclose
    else
      quit
    endif
  catch
    call s:error(substitute(v:exception, '^Vim\%((\a\+)\)\=:', '', ''))
  endtry
endfunction

" A folder opened with ":edit folder" or "vim folder": its tree instead.
function! s:show_folder(nr, path) abort
  enew
  if bufexists(a:nr) && empty(win_findbuf(a:nr))
    execute 'silent! bwipeout ' . a:nr
  endif
  call treemendous#open(a:path)
endfunction

function! treemendous#vim_enter() abort
  let s:entered = 1
  if !s:opt('directories', 1)
    return
  endif
  silent! autocmd! FileExplorer
  for nr in range(1, winnr('$'))
    let path = fnamemodify(bufname(winbufnr(nr)), ':p')
    if bufname(winbufnr(nr)) !=# '' && isdirectory(path)
      execute nr . 'wincmd w'
      call s:show_folder(winbufnr(nr), path)
      return
    endif
  endfor
endfunction

" A file was written: it may be new.
function! treemendous#written(path) abort
  if !treemendous#shown() || a:path ==# ''
    return
  endif
  silent! call remove(s:cache, s:parent(s:clean(fnamemodify(a:path, ':p'))))
  call s:redraw()
endfunction

" The tree window is entered, or Vim gets the focus: read the folders again.
function! treemendous#reread() abort
  if treemendous#shown()
    let s:cache = {}
    call s:redraw()
  endif
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
