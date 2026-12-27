" Run the tests from the root of the repository:
"
"   test/run.sh [path/to/vim]
"
" The exit code is 0 when every test passes.

set nocompatible encoding=utf-8 hidden noswapfile
let s:root = expand('<sfile>:p:h:h')
execute 'set runtimepath^=' . fnameescape(s:root)
set columns=100 lines=30
filetype plugin on
runtime plugin/treemendous.vim
doautocmd VimEnter

let s:results = []

" A project in a new temporary folder:
"   doc/guide.md  empty/  src/lib/util.c  src/lib/.secret  src/main.c
"   .gitignore  README.md  init.lua
function! s:project() abort
  let dir = resolve(tempname())
  for sub in ['doc', 'empty', 'src/lib']
    call mkdir(dir . '/' . sub, 'p')
  endfor
  for file in ['doc/guide.md', 'src/lib/util.c', 'src/lib/.secret', 'src/main.c',
        \ '.gitignore', 'README.md', 'init.lua']
    call writefile(['x'], dir . '/' . file)
  endfor
  return dir
endfunction

" Back to one empty window, the tree closed and forgotten.
function! s:reset() abort
  silent! tabonly!
  silent! only!
  enew!
  for name in filter(keys(g:), 'v:val =~# "^treemendous_"')
    unlet g:[name]
  endfor
  for nr in range(1, bufnr('$'))
    if bufexists(nr) && nr != bufnr('%')
      execute 'silent! bwipeout! ' . nr
    endif
  endfor
endfunction

" The lines of the tree, without the title.
function! s:lines() abort
  let win = bufwinnr('TreeMendous')
  return win < 0 ? [] : getbufline(winbufnr(win), 2, '$')
endfunction

function! s:go(text) abort
  execute bufwinnr('TreeMendous') . 'wincmd w'
  call cursor(1, 1)
  call assert_true(search('\V' . a:text, 'c') > 0, 'no line with ' . a:text)
endfunction

function! s:key(keys) abort
  execute 'normal ' . a:keys
endfunction

function! Test_tree() abort
  call s:reset()
  let dir = s:project()
  execute 'TreeMendous ' . fnameescape(dir)
  call assert_equal('treemendous', &filetype)
  call assert_equal(30, winwidth(0))
  call assert_equal(1, winnr())
  " The title: the path of the root, cut on the left when too long.
  call assert_match('^ <.*/' . fnamemodify(dir, ':t') . '/$', getline(1))
  call assert_true(strdisplaywidth(getline(1)) <= 29)
  call assert_equal([' + doc/', ' + empty/', ' + src/', '   init.lua', '   README.md',
        \ ' (1 hidden)'], s:lines())
  call s:go('src/')
  call s:key("\<CR>")
  call s:go('lib/')
  call s:key('o')
  call assert_equal([' + doc/', ' + empty/', ' - src/', ' | - lib/', ' | |   util.c',
        \ ' | | (1 hidden)', ' |   main.c', '   init.lua', '   README.md', ' (1 hidden)'],
        \ s:lines())
  call assert_equal(dir . '/src/lib', treemendous#path())
  call assert_equal(dir, treemendous#root())
  call s:go('empty/')
  call s:key("\<CR>")
  call assert_equal(' | (empty)', s:lines()[2])
  call assert_false(&modifiable)
  " The highlights.
  let groups = map(getmatches(), 'v:val.group')
  for group in ['TreeMendousTitle', 'TreeMendousFolder', 'TreeMendousGuide', 'TreeMendousHidden']
    call assert_true(index(groups, group) >= 0, group)
  endfor
endfunction

function! Test_fold() abort
  call s:reset()
  let dir = s:project()
  execute 'TreeMendous ' . fnameescape(dir)
  call s:go('src/')
  call s:key("\<CR>")
  call s:go('lib/')
  call s:key("\<CR>")
  call s:go('util.c')
  " x folds the folder the cursor is in, and goes to it.
  call s:key('x')
  call assert_equal(' | + lib/', getline('.'))
  " On a folded folder: the folder above.
  call s:key('x')
  call assert_equal(' + src/', getline('.'))
  " At the top: nothing to fold.
  call s:key('x')
  call assert_equal(' + src/', getline('.'))
  call s:key("\<CR>")
  call assert_equal(' | + lib/', s:lines()[3])
  call s:go('lib/')
  call s:key("\<CR>")
  call s:go('src/')
  call s:key("\<CR>\<CR>")
  " Open again: lib/ is still open inside.
  call assert_equal(' | - lib/', s:lines()[3])
endfunction

function! Test_hidden() abort
  call s:reset()
  let dir = s:project()
  execute 'TreeMendous ' . fnameescape(dir)
  call s:key('.')
  call assert_equal([' + doc/', ' + empty/', ' + src/', '   .gitignore', '   init.lua',
        \ '   README.md'], s:lines())
  call assert_equal(1, g:treemendous_hidden)
  call s:key('.')
  call assert_equal(' (1 hidden)', s:lines()[-1])
  " Enter on the count shows them too.
  call s:go('hidden)')
  call s:key("\<CR>")
  call assert_equal('   .gitignore', s:lines()[3])
  let g:treemendous_hidden = 0
  let g:treemendous_hide = ['.*', '*.lua', 'doc']
  call treemendous#refresh()
  call assert_equal([' + empty/', ' + src/', '   README.md', ' (3 hidden)'], s:lines())
  let g:treemendous_count = 0
  call treemendous#refresh()
  call assert_equal([' + empty/', ' + src/', '   README.md'], s:lines())
endfunction

function! Test_guide() abort
  call s:reset()
  let dir = s:project()
  let g:treemendous_guide = ''
  execute 'TreeMendous ' . fnameescape(dir)
  call s:go('src/')
  call s:key("\<CR>")
  call assert_equal('   + lib/', s:lines()[3])
  let g:treemendous_guide = ':'
  call treemendous#refresh()
  call assert_equal(' : + lib/', s:lines()[3])
  let g:treemendous_closed = '>'
  let g:treemendous_open = 'v'
  call treemendous#refresh()
  call assert_equal([' > doc/', ' > empty/', ' v src/', ' : > lib/', ' :   main.c'],
        \ s:lines()[0 : 4])
endfunction

function! Test_open() abort
  call s:reset()
  let dir = s:project()
  execute 'TreeMendous ' . fnameescape(dir)
  call assert_equal(2, winnr('$'))
  call s:go('README.md')
  call s:key("\<CR>")
  call assert_equal(dir . '/README.md', expand('%:p'))
  call assert_equal(2, winnr('$'))
  call assert_equal(2, winnr())
  " p opens and stays in the tree.
  call s:go('init.lua')
  call s:key('p')
  call assert_equal('TreeMendous', bufname('%'))
  call assert_equal(dir . '/init.lua', fnamemodify(bufname(winbufnr(2)), ':p'))
  " s, v: a new window; t: a new tab page.
  call s:key('s')
  call assert_equal(3, winnr('$'))
  call s:go('README.md')
  call s:key('v')
  call assert_equal(4, winnr('$'))
  call s:go('README.md')
  call s:key('t')
  call assert_equal(2, tabpagenr('$'))
  call assert_equal(dir . '/README.md', expand('%:p'))
  tabclose
  " Alone: a window is made for the file.
  let g:treemendous_quit = 0
  call treemendous#close()
  only
  execute 'TreeMendous ' . fnameescape(dir)
  wincmd p
  close
  call s:go('README.md')
  call s:key("\<CR>")
  call assert_equal(2, winnr('$'))
  call assert_equal(30, winwidth(bufwinnr('TreeMendous')))
  " A modified buffer is not lost: the file opens in a split.
  set nohidden
  call setline(1, 'changed')
  call s:go('init.lua')
  call s:key("\<CR>")
  call assert_equal(3, winnr('$'))
  set hidden
endfunction

function! Test_root() abort
  call s:reset()
  let dir = s:project()
  execute 'TreeMendous ' . fnameescape(dir . '/src')
  call assert_equal([' + lib/', '   main.c'], s:lines())
  " - : the root one up, the old root open.
  call s:key('-')
  call assert_equal(dir, treemendous#root())
  call assert_equal(' - src/', getline('.'))
  call s:go('doc/')
  call s:key('C')
  call assert_equal(dir . '/doc', treemendous#root())
  call assert_equal(['   guide.md'], s:lines())
  " Enter on the title: one up.
  call cursor(1, 1)
  call s:key("\<CR>")
  call assert_equal(dir, treemendous#root())
endfunction

function! Test_toggle() abort
  call s:reset()
  let dir = s:project()
  execute 'TreeMendous ' . fnameescape(dir)
  call s:go('src/')
  call s:key("\<CR>")
  TreeMendous
  call assert_equal(-1, bufwinnr('TreeMendous'))
  call assert_equal(1, winnr('$'))
  " Back as it was.
  TreeMendous
  call assert_equal(' - src/', s:lines()[2])
  call s:key('q')
  call assert_equal(-1, bufwinnr('TreeMendous'))
  " Not a folder.
  execute 'TreeMendous ' . fnameescape(dir . '/nothing')
  call assert_equal(-1, bufwinnr('TreeMendous'))
  " The help.
  TreeMendous
  call s:key('?')
  call assert_equal('" <CR> o  open, fold', getline(2))
  call s:key('?')
  call assert_equal(' + doc/', getline(2))
endfunction

function! Test_follow() abort
  call s:reset()
  let dir = s:project()
  execute 'TreeMendous ' . fnameescape(dir)
  wincmd p
  execute 'edit ' . fnameescape(dir . '/src/lib/util.c')
  call assert_equal(' | |   util.c', s:lines()[4])
  let tree = bufwinnr('TreeMendous')
  " The focus stays here; the cursor of the tree is on it, highlighted.
  call assert_equal(dir . '/src/lib/util.c', expand('%:p'))
  execute tree . 'wincmd w'
  call assert_equal('util.c', matchstr(getline('.'), '\S\+$'))
  call assert_true(index(map(getmatches(), 'v:val.group'), 'TreeMendousCurrent') >= 0)
  wincmd p
  let g:treemendous_follow = 0
  execute 'edit ' . fnameescape(dir . '/doc/guide.md')
  call assert_equal(' + doc/', s:lines()[0])
endfunction

function! Test_find() abort
  call s:reset()
  let dir = s:project()
  let other = s:project()
  execute 'TreeMendous ' . fnameescape(dir)
  wincmd p
  let g:treemendous_follow = 0
  execute 'edit ' . fnameescape(other . '/doc/guide.md')
  TreeMendousFind
  call assert_equal('TreeMendous', bufname('%'))
  call assert_equal(other . '/doc', treemendous#root())
  call assert_equal('   guide.md', getline('.'))
endfunction

function! Test_parts() abort
  call s:reset()
  let dir = s:project()
  function! TestPart(path, dir) abort
    return a:dir ? '' : a:path =~# 'README' ? 'M' : ''
  endfunction
  let g:treemendous_parts = {'git': {'text': 'TestPart', 'group': 'ErrorMsg'},
        \ 'bad': {'text': 'NoSuchFunction'}}
  execute 'TreeMendous ' . fnameescape(dir)
  call assert_equal('   README.md M', s:lines()[4])
  call assert_true(index(map(getmatches(), 'v:val.group'), 'ErrorMsg') >= 0)
  unlet g:treemendous_parts
  call treemendous#redraw()
  call assert_equal('   README.md', s:lines()[4])
endfunction

function! Test_files() abort
  call s:reset()
  let dir = s:project()
  execute 'TreeMendous ' . fnameescape(dir)
  call assert_true(treemendous#add(dir . '/src/new.txt'))
  call assert_true(filereadable(dir . '/src/new.txt'))
  call assert_equal('TreeMendous', bufname('%'))
  call assert_equal('new.txt', matchstr(getline('.'), '\S\+$'))
  call assert_true(treemendous#add(dir . '/made/deep/'))
  call assert_true(isdirectory(dir . '/made/deep'))
  " Already there.
  call assert_false(treemendous#add(dir . '/README.md'))
  " Rename: the buffer of the file follows.
  wincmd p
  execute 'edit ' . fnameescape(dir . '/src/main.c')
  wincmd p
  call assert_true(treemendous#rename(dir . '/src', dir . '/code'))
  call assert_false(isdirectory(dir . '/src'))
  call assert_true(filereadable(dir . '/code/main.c'))
  call assert_equal(dir . '/code/main.c', fnamemodify(bufname(winbufnr(winnr('#'))), ':p'))
  call assert_equal(-1, bufnr(dir . '/src/main.c'))
  " Not over an existing file, not with changes.
  call assert_false(treemendous#rename(dir . '/init.lua', dir . '/README.md'))
  wincmd p
  call setline(1, 'changed')
  wincmd p
  call assert_false(treemendous#rename(dir . '/code', dir . '/src'))
  call assert_false(treemendous#delete(dir . '/code'))
  wincmd p
  edit!
  enew
  wincmd p
  " Delete a folder and what it holds; the hidden buffer goes.
  call assert_true(treemendous#delete(dir . '/code'))
  call assert_false(isdirectory(dir . '/code'))
  call assert_equal(-1, bufnr(dir . '/code/main.c'))
  call assert_true(treemendous#delete(dir . '/init.lua'))
  call assert_equal([' + doc/', ' + empty/', ' - made/', ' | + deep/', '   README.md',
        \ ' (1 hidden)'], s:lines())
endfunction

function! Test_directories() abort
  call s:reset()
  let dir = s:project()
  " silent!: in Vim 8.0, a folder is an error inside the "try" of this file.
  silent! execute 'edit ' . fnameescape(dir . '/doc')
  call assert_equal('TreeMendous', bufname('%'))
  call assert_equal(dir . '/doc', treemendous#root())
  call assert_equal(2, winnr('$'))
  call assert_equal(-1, bufnr(dir . '/doc'))
  let g:treemendous_directories = 0
  TreeMendous
  silent! execute 'edit ' . fnameescape(dir . '/src')
  call assert_equal(dir . '/src', s:clean_path(expand('%:p')))
endfunction

function! s:clean_path(path) abort
  return substitute(a:path, '/$', '', '')
endfunction

function! Test_quit() abort
  call s:reset()
  let dir = s:project()
  tabnew
  execute 'TreeMendous ' . fnameescape(dir)
  call assert_equal(2, tabpagenr('$'))
  wincmd p
  close
  " The tree is alone: its tab page closes, after a moment.
  sleep 50m
  call assert_equal(1, tabpagenr('$'))
  " Alone too, but the file that closed has changes: it comes back.
  only!
  set hidden
  execute 'TreeMendous ' . fnameescape(dir)
  wincmd p
  call setline(1, 'changed')
  let changed = bufnr('%')
  let messages = execute("close | sleep 50m")
  call assert_equal([2, changed], [winnr('$'), bufnr('%')])
  call assert_equal(30, winwidth(bufwinnr('TreeMendous')))
  set nomodified
endfunction

function! Test_eyecon() abort
  let eyecon = fnamemodify(s:root, ':h') . '/vim-eye-con'
  if !isdirectory(eyecon)
    call add(s:results, 'skip Test_eyecon: no vim-eye-con next to this plugin')
    return
  endif
  call s:reset()
  let dir = s:project()
  execute 'set runtimepath+=' . fnameescape(eyecon)
  runtime plugin/eyecon.vim
  execute 'TreeMendous ' . fnameescape(dir)
  call assert_equal(eyecon#pad(eyecon#file('init.lua')) . 'init.lua', s:lines()[3][1:])
  call assert_true(index(map(getmatches(), 'v:val.group'), eyecon#group('init.lua')) >= 0)
  let g:treemendous_icons = 0
  call treemendous#refresh()
  call assert_equal('   init.lua', s:lines()[3])
endfunction

function! Test_colors() abort
  for group in ['Title', 'Folder', 'Guide', 'Hidden', 'Help', 'Current', 'Part']
    call assert_true(hlexists('TreeMendous' . group), group)
  endfor
  highlight clear
  doautocmd ColorScheme
  call assert_true(synIDtrans(hlID('TreeMendousFolder')) == hlID('Directory'))
endfunction

" The French texts: README.fr.md, the help (same tags as in English), and the
" descriptions of the options shown by vim-tuner.
function! Test_french() abort
  let tags = {}
  for ext in ['txt', 'frx']
    let tags[ext] = []
    let file = glob(s:root . '/doc/*.' . ext)
    for line in readfile(file)
      call assert_true(strdisplaywidth(line) <= 80, file . ': ' . line)
      call assert_notmatch('[^\x01-\x7e]', line, file)
      call substitute(line, '\%(^\|\s\)\*\zs[^* \t|]\+\ze\*\%(\s\|$\)', '\=add(tags[ext], submatch(0))', 'g')
    endfor
  endfor
  call assert_equal(uniq(sort(tags.txt)), uniq(sort(tags.frx)))
  call assert_true(filereadable(s:root . '/README.fr.md'))
  for spec in values(get(g:, 'tuner_registry', {}))
    for item in [spec] + get(spec, 'options', [])
      call assert_true(get(item, 'description_fr', '') !=# '', string(item))
      call assert_notmatch('[^\x01-\x7e]', get(item, 'description_fr', ''))
    endfor
  endfor
endfunction

function! Test_ascii() abort
  for file in split(glob(s:root . '/{plugin,autoload,doc,test}/*.{vim,txt,sh}'), "\n")
        \ + [s:root . '/README.md']
    call assert_equal([], filter(readfile(file), 'v:val =~# "[^\\x01-\\x7e]"'), file)
  endfor
endfunction

let s:failed = 0
for s:name in ['Test_tree', 'Test_fold', 'Test_hidden', 'Test_guide', 'Test_open',
      \ 'Test_root', 'Test_toggle', 'Test_follow', 'Test_find', 'Test_parts',
      \ 'Test_files', 'Test_directories', 'Test_quit', 'Test_eyecon', 'Test_colors',
      \ 'Test_french', 'Test_ascii']
  let v:errors = []
  try
    call call(s:name, [])
  catch
    call add(v:errors, v:exception . ' @ ' . v:throwpoint)
  endtry
  if empty(v:errors)
    call add(s:results, 'ok   ' . s:name)
  else
    let s:failed += 1
    call add(s:results, 'FAIL ' . s:name)
    call extend(s:results, map(copy(v:errors), '"     " . v:val'))
  endif
endfor
call add(s:results, printf('%s -- Vim %d.%d', s:failed ? 'FAILED' : 'PASSED',
      \ v:version / 100, v:version % 100))
if $TREEMENDOUS_TEST_OUT !=# ''
  call writefile(s:results, $TREEMENDOUS_TEST_OUT)
endif
if s:failed
  cquit!
endif
qall!
