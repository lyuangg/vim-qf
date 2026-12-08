# vim-qf

[中文](README.zh-CN.md)

vim-qf enhances Vim's quickfix window. Quickfix commands open and focus the
list automatically, moving in the list previews the current entry in a
floating window, and a few keys open, split, or delete entries. Location
lists work the same way.

## Install

With vim-plug:

```vim
Plug 'lyuangg/vim-qf'
```

With Vim packages:

```sh
git clone https://github.com/lyuangg/vim-qf.git \
  ~/.vim/pack/plugins/start/vim-qf
```

Requires Vim 9.0 or later with the `+popupwin` feature.

## Usage

Run `:grep`, `:vimgrep`, `:make`, `:cfile`, or a similar quickfix command. The
list window opens and takes the cursor. Press `<CR>` on an entry to open it,
or `<Leader>cc` to show or hide the quickfix window at any time.

Keys in the quickfix window:

| Key | Action |
|-----|--------|
| `q` | Close the list window and the preview |
| `<CR>` | Open the entry |
| `<C-t>` | Open the entry in a new tab |
| `s` | Open the entry in a split |
| `dd` | Delete the entry |
| `<C-n>` | Go to the next file |
| `<C-p>` | Go to the previous file |
| `J` | Scroll the preview down |
| `K` | Scroll the preview up |

Commands:

| Command | Action |
|---------|--------|
| `:QfToggle` | Open the quickfix window, or close it when open |
| `:QfSplit` | Open the entry under the cursor in a split |

Repository: <https://github.com/lyuangg/vim-qf>
