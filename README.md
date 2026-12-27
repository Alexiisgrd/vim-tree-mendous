# vim-tree-mendous

English | [French](README.fr.md)

**A file explorer on the left of the screen**, with a title, folders that
fold, `|` guides and the number of hidden items. For every Vim from 8.0 on.

![the explorer](assets/explorer.png)

```
 ~/coffee/
 + assets/
 - src/
 | - lib/
 | |   grind.lua
 | | (1 hidden)
 |   brew.lua
   README.md
 (2 hidden)
```

- **Folders that fold**: `Enter` opens or folds a folder, `x` folds the one
  you are in.
- **Guides** show the level of each item.
- **Hidden items are counted**: names that start with a dot (or your own
  patterns) are hidden, and each folder says how many. `.` shows them.
- **Follows you**: the file of the current window is highlighted, and its
  folders open as you go from file to file.
- **Files and folders**: add, rename, move and delete them from the explorer;
  the buffers of renamed files follow.
- **`vim folder`** opens the explorer instead of netrw.
- **Works with** [vim-eye-con](https://github.com/Alexiisgrd/vim-eye-con) for
  the icons and [vim-tuner](https://github.com/Alexiisgrd/vim-tuner) for the
  options. None of these plugins is needed. Other plugins can show a text
  after the names, such as a Git status.
- **Plain ASCII**, in the colors of your color scheme.
- Tested on Vim 8.0.0000 and on Vim 9.

## Screenshots

| `?` for the keys, `.` for the hidden items | Vim 8.0.0000, alone |
| --- | --- |
| ![keys](assets/keys.png) | ![Vim 8.0](assets/vim80.png) |

The options in vim-tuner:

![tuner](assets/tuner.png)

## Installation

The repository follows the standard plugin layout, so any method works.

### [Pathogen](https://github.com/tpope/vim-pathogen)

```sh
cd ~/.vim/bundle
git clone https://github.com/Alexiisgrd/vim-tree-mendous.git
```

Then run `:Helptags` once to build the help tags.

### Vim 8 native packages

No plugin manager needed (see `:help packages`):

```sh
mkdir -p ~/.vim/pack/plugins/start
cd ~/.vim/pack/plugins/start
git clone https://github.com/Alexiisgrd/vim-tree-mendous.git
vim -u NONE -c 'helptags vim-tree-mendous/doc' -c q
```

### [vim-plug](https://github.com/junegunn/vim-plug)

```vim
Plug 'Alexiisgrd/vim-tree-mendous'
```

Then `:PlugInstall`.

### [Vundle](https://github.com/VundleVim/Vundle.vim)

```vim
Plugin 'Alexiisgrd/vim-tree-mendous'
```

Then `:PluginInstall`.

### [minpac](https://github.com/k-takata/minpac)

```vim
call minpac#add('Alexiisgrd/vim-tree-mendous')
```

Then `:call minpac#update()`.

### [dein.vim](https://github.com/Shougo/dein.vim)

```vim
call dein#add('Alexiisgrd/vim-tree-mendous')
```

Then `:call dein#install()`.

### Manually

Copy `plugin/`, `autoload/` and `doc/` into `~/.vim/` (or `vimfiles\` on
Windows), then run `:helptags ~/.vim/doc`.

## Usage

| Command | |
| --- | --- |
| `:TreeMendous` | open the explorer, or close it |
| `:TreeMendous {folder}` | open it on a folder (`%:h`: the folder of the file) |
| `:TreeMendousFind` | show the current file in the explorer |

No key is mapped outside the explorer. Map the ones you want in your vimrc:

```vim
nmap <Leader>e <Plug>(treemendous)
nmap <Leader>f <Plug>(treemendous-find)
```

In the explorer:

| Key | |
| --- | --- |
| `Enter`, `o`, double click | open the file in the window you came from, open or fold the folder |
| `s`, `v`, `t` | open the file in a split, a vertical split, a tab page |
| `p` | open the file, stay in the explorer |
| `x` | fold the folder of the cursor |
| `C`, `-` | the folder becomes the root, the root one folder up |
| `.` | show or hide the hidden items |
| `a`, `r`, `d` | add (`name/` for a folder), rename or move, delete |
| `R` | read the folders again |
| `q`, `?` | close, show the keys |

When the explorer is the last window left, Vim closes (or the tab page).

## Configuration

The defaults:

```vim
let g:treemendous_width = 30
let g:treemendous_side = 'left'
let g:treemendous_hide = ['.*']        " names to hide, e.g. ['.*', '*.pyc']
let g:treemendous_hidden = 0           " 1: show them
let g:treemendous_count = 1            " (2 hidden)
let g:treemendous_guide = '|'          " '': spaces only
let g:treemendous_closed = '+'         " without vim-eye-con
let g:treemendous_open = '-'
let g:treemendous_icons = 1            " with vim-eye-con
let g:treemendous_follow = 1           " show the file you go to
let g:treemendous_quit = 1             " close Vim when it is the last window
let g:treemendous_directories = 1      " vim folder: the explorer, not netrw
```

Another plugin can show a text after the names, see `:help treemendous-parts`:

```vim
let g:treemendous_parts = {'git': {'text': 'my#status', 'group': 'Special'}}
```

Everything else is in `:help treemendous`.

## Running the tests

```sh
test/run.sh                 # with the vim in your PATH
test/run.sh /path/to/vim    # with another Vim, e.g. a Vim 8.0.0000 build
```

## License

MIT, see [LICENSE](LICENSE).
