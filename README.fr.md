# vim-tree-mendous

[English](README.md) | Français

**Un explorateur de fichiers à gauche de l'écran**, avec un titre, des dossiers
qui se plient, des guides `|` et le nombre d'éléments cachés. Pour tous les Vim
depuis 8.0.

![l'explorateur](assets/explorer.png)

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

- **Des dossiers qui se plient** : `Enter` ouvre ou plie un dossier, `x` plie
  celui où vous êtes.
- **Des guides** montrent le niveau de chaque élément.
- **Les éléments cachés sont comptés** : les noms qui commencent par un point
  (ou vos propres motifs) sont cachés, et chaque dossier dit combien. `.` les
  montre.
- **Il vous suit** : le fichier de la fenêtre courante est surligné, et ses
  dossiers s'ouvrent quand vous passez d'un fichier à l'autre.
- **Fichiers et dossiers** : ajoutez, renommez, déplacez et supprimez-les
  depuis l'explorateur ; les tampons des fichiers renommés suivent.
- **`vim dossier`** ouvre l'explorateur au lieu de netrw.
- **Marche avec** [vim-eye-con](https://github.com/Alexiisgrd/vim-eye-con) pour
  les icônes et [vim-tuner](https://github.com/Alexiisgrd/vim-tuner) pour les
  options. Aucun de ces plugins n'est nécessaire. D'autres plugins peuvent
  montrer un texte après les noms, comme un état Git.
- **ASCII simple**, dans les couleurs de votre thème.
- Testé sur Vim 8.0.0000 et sur Vim 9.

## Captures d'écran

| `?` pour les touches, `.` pour les éléments cachés | Vim 8.0.0000, seul |
| --- | --- |
| ![touches](assets/keys.png) | ![Vim 8.0](assets/vim80.png) |

Les options dans vim-tuner :

![tuner](assets/tuner.png)

## Installation

Le dépôt suit l'organisation habituelle des plugins : toutes les méthodes
conviennent.

### [Pathogen](https://github.com/tpope/vim-pathogen)

```sh
cd ~/.vim/bundle
git clone https://github.com/Alexiisgrd/vim-tree-mendous.git
```

Lancez ensuite `:Helptags` une fois pour créer les index de l'aide.

### Paquets natifs de Vim 8

Aucun gestionnaire de plugins n'est nécessaire (voir `:help packages`) :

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

Puis `:PlugInstall`.

### [Vundle](https://github.com/VundleVim/Vundle.vim)

```vim
Plugin 'Alexiisgrd/vim-tree-mendous'
```

Puis `:PluginInstall`.

### [minpac](https://github.com/k-takata/minpac)

```vim
call minpac#add('Alexiisgrd/vim-tree-mendous')
```

Puis `:call minpac#update()`.

### [dein.vim](https://github.com/Shougo/dein.vim)

```vim
call dein#add('Alexiisgrd/vim-tree-mendous')
```

Puis `:call dein#install()`.

### À la main

Copiez `plugin/`, `autoload/` et `doc/` dans `~/.vim/` (ou `vimfiles\` sous
Windows), puis lancez `:helptags ~/.vim/doc`.

## Utilisation

| Commande | |
| --- | --- |
| `:TreeMendous` | ouvrir l'explorateur, ou le fermer |
| `:TreeMendous {dossier}` | l'ouvrir sur un dossier (`%:h` : le dossier du fichier) |
| `:TreeMendousFind` | montrer le fichier courant dans l'explorateur |

Aucune touche n'est prise en dehors de l'explorateur. Réglez celles que vous
voulez dans votre vimrc :

```vim
nmap <Leader>e <Plug>(treemendous)
nmap <Leader>f <Plug>(treemendous-find)
```

Dans l'explorateur :

| Touche | |
| --- | --- |
| `Enter`, `o`, double clic | ouvrir le fichier dans la fenêtre d'où vous venez, ouvrir ou plier le dossier |
| `s`, `v`, `t` | ouvrir le fichier dans une fenêtre horizontale, verticale, une page d'onglets |
| `p` | ouvrir le fichier, rester dans l'explorateur |
| `x` | plier le dossier du curseur |
| `C`, `-` | le dossier devient la racine, la racine remonte d'un dossier |
| `.` | montrer ou cacher les éléments cachés |
| `a`, `r`, `d` | ajouter (`nom/` pour un dossier), renommer ou déplacer, supprimer |
| `R` | relire les dossiers |
| `q`, `?` | fermer, montrer les touches |

Quand l'explorateur est la dernière fenêtre, Vim se ferme (ou la page
d'onglets).

## Configuration

Les valeurs par défaut :

```vim
let g:treemendous_width = 30
let g:treemendous_side = 'left'
let g:treemendous_hide = ['.*']        " noms à cacher, par ex. ['.*', '*.pyc']
let g:treemendous_hidden = 0           " 1 : les montrer
let g:treemendous_count = 1            " (2 hidden)
let g:treemendous_guide = '|'          " '' : seulement des espaces
let g:treemendous_closed = '+'         " sans vim-eye-con
let g:treemendous_open = '-'
let g:treemendous_icons = 1            " avec vim-eye-con
let g:treemendous_follow = 1           " montrer le fichier où vous allez
let g:treemendous_quit = 1             " fermer Vim si c'est la dernière fenêtre
let g:treemendous_directories = 1      " vim dossier : l'explorateur, pas netrw
```

Un autre plugin peut montrer un texte après les noms, voir `:help
treemendous-parts@fr` :

```vim
let g:treemendous_parts = {'git': {'text': 'my#status', 'group': 'Special'}}
```

Tout le reste est dans `:help treemendous@fr`.

## Lancer les tests

```sh
test/run.sh                 # avec le vim de votre PATH
test/run.sh /path/to/vim    # avec un autre Vim, par exemple un Vim 8.0.0000
```

## Licence

MIT, voir [LICENSE](LICENSE).
