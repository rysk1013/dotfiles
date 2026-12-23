# Mac の配置先一覧

[home/](../home/) のファイルから、各アプリが読む実ファイルを生成する。表の管理元は `home/` からの相対パス。`--app` 列は [保存・復旧](recovery.md) で使う名前。

[配置条件](../home/.chezmoiignore) は毎回評価される。コマンドは PATH、アプリは `/Applications` と `~/Applications` で検出する。ディレクトリ表記は管理元にあるファイルだけを指す。管理外のファイルは端末に残す。

## シェルとターミナル

| `--app` | 管理元 | Mac の配置先 | 条件 |
|---|---|---|---|
| `zsh` | `dot_zshrc` | `~/.zshrc` | `zsh` |
| `zsh` | `dot_zsh.d/` | `~/.zsh.d/` | `zsh` |
| `sheldon` | `dot_config/sheldon/plugins.toml` | `~/.config/sheldon/plugins.toml` | `zsh` と `sheldon` |
| `zsh-abbr` | `dot_config/zsh-abbr/user-abbreviations` | `~/.config/zsh-abbr/user-abbreviations` | Sheldon の条件を満たし、管理元に `[plugins.zsh-abbr]` がある |
| `starship` | `dot_config/starship.toml.tmpl` | `~/.config/starship.toml` | `starship` |
| `wezterm` | `dot_config/wezterm/` | `~/.config/wezterm/` | `wezterm` または `WezTerm.app` |
| `tmux` | `dot_config/tmux/tmux.conf` | `~/.config/tmux/tmux.conf` | `tmux` |
| `bash` | `dot_bashrc` | `~/.bashrc` | `bash` と `useBash = true` |

Starship の共通設定は [common.toml](../home/.chezmoitemplates/starship/common.toml) にある。WezTerm は共通設定、キー割り当て、OS 別の設定をそれぞれ `wezterm.lua`、`keybinds.lua`、`platform.lua` で管理する。

## CLI とエディタ

| `--app` | 管理元 | Mac の配置先 | 条件 |
|---|---|---|---|
| `bottom` | `dot_config/bottom/bottom.toml` | `~/.config/bottom/bottom.toml` | `btm` |
| `leaf` | `dot_config/leaf/` | `~/.config/leaf/` | `leaf` |
| `herdr` | `dot_config/herdr/config.toml` | `~/.config/herdr/config.toml` | `herdr` |
| `yazi` | `dot_config/yazi/` | `~/.config/yazi/` | `yazi` |
| `zed` | `dot_config/zed/private_settings.json` | `~/.config/zed/settings.json` | `zed` または `Zed.app` |
| `nvim` | `dot_config/nvim/` | `~/.config/nvim/` | `nvim` |
| `lazy-vim` | `dot_config/lazy-vim/` | `~/.config/lazy-vim/` | `nvim` と `useLazyVim = true` |
| `vim` | `dot_vimrc` | `~/.vimrc` | `vim` と `useVim = true` |

Bash・Vim・LazyVim は既定で無効。[端末フラグの変更](editing.md) 後に配置を確認する。LazyVim は `NVIM_APPNAME=lazy-vim nvim` で起動し、通常版とロックファイルを分ける。[Neovim のキー一覧](nvim/keymaps.md) は配布しない。

## Application Support 配下

| `--app` | 管理元 | Mac の配置先 | 条件 |
|---|---|---|---|
| 個別管理 | `private_Library/private_Application Support/iTerm2/DynamicProfiles/dotfiles.json` | `~/Library/Application Support/iTerm2/DynamicProfiles/dotfiles.json` | `iTerm.app` または `iTerm2.app` |
| `ghostty` | `private_Library/private_Application Support/com.mitchellh.ghostty/config.ghostty` | `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty` | `ghostty` または `Ghostty.app` |
| `vscode` | `private_Library/private_Application Support/private_Code/User/settings.json` | `~/Library/Application Support/Code/User/settings.json` | `code` または `Visual Studio Code.app` |
| `vscode-insiders` | `private_Library/private_Application Support/private_Code - Insiders/User/settings.json.tmpl` | `~/Library/Application Support/Code - Insiders/User/settings.json` | `code-insiders` または `Visual Studio Code - Insiders.app` |

VS Code の2版は独立して判定する。Ghostty の旧 `config` は管理外。`private_` は配置時に名前から外れ、対象ディレクトリは `0700`、Zed の設定は `0600` になる。暗号化は行わない。

## 自動配置しないもの

- [Karabiner-Elements](../optional/mac/karabiner-elements/) のルールは Git で内容と履歴だけを管理する。
- [iTerm2](../optional/mac/iterm2/README.md) の既定プロファイルの選択とフォント導入は手動で行う。
- [Homebrew](../packages/mac/Brewfile) と VS Code の拡張機能は必要なときだけ手動で導入する。
- ローカルの `multipass.zsh`、`pnpm.zsh`、セッション、ログ、キャッシュ、秘密鍵、認証情報は取り込まない。

Windows は初回調査済み。Starship と WezTerm は旧リンクの切り替え前に一括適用しない。PowerShell・Neovim・Yazi の Windows 配置は準備中。AutoHotkey と StrokesPlus は Git 管理のみ。
