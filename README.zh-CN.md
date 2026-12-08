# vim-qf

[English](README.md)

vim-qf 是 Vim quickfix 窗口的增强插件。执行搜索后自动打开并聚焦结果窗口，
移动光标时在浮动窗口中预览当前条目，并提供打开、分屏、删除等快捷键。
location list 窗口具有相同的行为。

## 安装

使用 vim-plug：

```vim
Plug 'lyuangg/vim-qf'
```

使用 Vim 包管理方式：

```sh
git clone https://github.com/lyuangg/vim-qf.git \
  ~/.vim/pack/plugins/start/vim-qf
```

需要 Vim 9.0 或更高版本，并包含 `+popupwin` 特性。

## 使用

执行 `:grep`、`:vimgrep`、`:make`、`:cfile` 等命令后，结果窗口会自动打开并
获得焦点。在条目上按 `<CR>` 打开文件，或随时按 `<Leader>cc` 显示或隐藏
quickfix 窗口。

结果窗口中的快捷键：

| 按键 | 说明 |
|------|------|
| `q` | 关闭结果窗口及预览 |
| `<CR>` | 打开当前条目 |
| `<C-t>` | 在新标签页中打开 |
| `s` | 在分屏中打开 |
| `dd` | 删除当前条目 |
| `<C-n>` | 跳到下一个文件 |
| `<C-p>` | 跳到上一个文件 |
| `J` | 向下滚动预览 |
| `K` | 向上滚动预览 |

命令：

| 命令 | 说明 |
|------|------|
| `:QfToggle` | 打开 quickfix 窗口，已打开时关闭 |
| `:QfSplit` | 在分屏中打开当前条目 |

仓库地址：<https://github.com/lyuangg/vim-qf>
