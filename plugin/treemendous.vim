" treemendous.vim - a file explorer on the left of the screen
" With a title, folders that fold, | guides and the number of hidden items.
" Requires: Vim 8.0 or later.
" License:  MIT (see LICENSE)

if exists('g:loaded_treemendous') || &compatible || v:version < 800
      \ || !has('timers') || !has('vertsplit')
  finish
endif
let g:loaded_treemendous = 1

let s:save_cpo = &cpo
set cpo&vim

" No colors of its own: the standard groups, so the color theme decides.
function! s:highlights() abort
  highlight default link TreeMendousTitle Title
  highlight default link TreeMendousFolder Directory
  highlight default link TreeMendousGuide NonText
  highlight default link TreeMendousHidden Comment
  highlight default link TreeMendousHelp Comment
  highlight default link TreeMendousCurrent Special
  highlight default link TreeMendousPart Comment
endfunction
call s:highlights()

command! -bar -nargs=? -complete=dir TreeMendous call treemendous#command(<q-args>)
command! -bar TreeMendousFind call treemendous#find()

nnoremap <silent> <Plug>(treemendous) :<C-u>TreeMendous<CR>
nnoremap <silent> <Plug>(treemendous-find) :<C-u>TreeMendousFind<CR>

augroup treemendous
  autocmd!
  autocmd ColorScheme * call s:highlights()
  autocmd VimEnter * call treemendous#vim_enter()
  autocmd BufEnter * call treemendous#on_enter()
  autocmd BufEnter TreeMendous call treemendous#reread()
  autocmd FocusGained * call treemendous#reread()
  autocmd BufWritePost * call treemendous#written(expand('<afile>'))
  autocmd User EyeConChanged call treemendous#redraw()
augroup END

" Options shown in vim-tuner (:Tuner). vim-tuner is not needed: this only
" fills a dictionary.
if !exists('g:tuner_registry')
  let g:tuner_registry = {}
endif
let g:tuner_registry['vim-tree-mendous'] = {
      \ 'description': 'A file explorer on the left, folders that fold, | guides (:TreeMendous).',
      \ 'options': [
      \   {'name': 'treemendous_width', 'type': 'number', 'default': 30, 'on_change': 'treemendous#refresh',
      \    'description': 'Width of the explorer, in columns.'},
      \   {'name': 'treemendous_side', 'type': 'choice', 'default': 'left', 'choices': ['left', 'right'],
      \    'description': 'Side of the screen, the next time it opens.'},
      \   {'name': 'treemendous_hidden', 'type': 'bool', 'default': 0, 'on_change': 'treemendous#refresh',
      \    'description': 'Show the hidden items (key . in the explorer).'},
      \   {'name': 'treemendous_hide', 'type': 'expr', 'default': ['.*'], 'on_change': 'treemendous#refresh',
      \    'description': 'Names to hide: a list of patterns, such as [''.*'', ''*.pyc''].'},
      \   {'name': 'treemendous_count', 'type': 'bool', 'default': 1, 'on_change': 'treemendous#refresh',
      \    'description': 'Show how many items each folder hides: (3 hidden).'},
      \   {'name': 'treemendous_guide', 'type': 'string', 'default': '|', 'on_change': 'treemendous#refresh',
      \    'description': 'The guide of a level of folders. '''': spaces only.'},
      \   {'name': 'treemendous_closed', 'type': 'string', 'default': '+', 'on_change': 'treemendous#refresh',
      \    'description': 'A folded folder, without vim-eye-con.'},
      \   {'name': 'treemendous_open', 'type': 'string', 'default': '-', 'on_change': 'treemendous#refresh',
      \    'description': 'An open folder, without vim-eye-con.'},
      \   {'name': 'treemendous_icons', 'type': 'bool', 'default': 1, 'on_change': 'treemendous#refresh',
      \    'description': 'Show the icons of vim-eye-con, when it is there.'},
      \   {'name': 'treemendous_follow', 'type': 'bool', 'default': 1,
      \    'description': 'Show the current file in the explorer when you go to it.'},
      \   {'name': 'treemendous_quit', 'type': 'bool', 'default': 1,
      \    'description': 'Close Vim (or the tab page) when the explorer is the last window.'},
      \   {'name': 'treemendous_directories', 'type': 'bool', 'default': 1,
      \    'description': 'Show a folder opened with :edit or "vim folder" in the explorer, not netrw.'},
      \ ]}

let &cpo = s:save_cpo
unlet s:save_cpo
