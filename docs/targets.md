# 配置先一覧

[home/](../home/) のファイルから、各アプリが読む実ファイルを生成する。表の管理元は `home/` からの相対パス。[日常の復旧](recovery.md)では対象の配置先を指定する。

[配置条件](../home/.chezmoiignore) は毎回評価される。コマンドは PATH で検出する。Mac のアプリは `/Applications` と `~/Applications` で検出する。ディレクトリ表記は管理元にあるファイルだけを指す。管理外のファイルは端末に残す。

Linux・WSL は CLI のみを管理する。下の2表で「Mac のみ」としたアプリと、Application Support 配下は Linux・WSL の対象外。WSL で `code` や `pwsh.exe` が見えても Windows の設定は配置しない。Windows ネイティブの配置先は [Windows](#windows) を参照する。

## シェルとターミナル

| アプリ | 管理元 | Mac・Linux・WSL の配置先 | 条件 |
|---|---|---|---|
| `zsh` | `dot_zshrc` | `~/.zshrc` | `zsh` |
| `zsh` | `dot_zsh.d/` | `~/.zsh.d/` | `zsh` |
| `sheldon` | `dot_config/sheldon/plugins.toml` | `~/.config/sheldon/plugins.toml` | `zsh` と `sheldon` |
| `zsh-abbr` | `dot_config/zsh-abbr/user-abbreviations.tmpl` | `~/.config/zsh-abbr/user-abbreviations` | Sheldon の条件を満たし、管理元に `[plugins.zsh-abbr]` がある |
| `starship` | `dot_config/starship.toml.tmpl` | `~/.config/starship.toml` | `starship` |
| `wezterm` | `dot_config/wezterm/` | `~/.config/wezterm/` | Mac のみ。`wezterm` または `WezTerm.app` |
| `tmux` | `dot_config/tmux/tmux.conf` | `~/.config/tmux/tmux.conf` | `tmux` |
| `bash` | `dot_bashrc` | `~/.bashrc` | `bash` を検出 |
| `bash` | `dot_bash.d/` | `~/.bash.d/` | `bash` を検出 |
| `starship` | `dot_config/starship-bash.toml.tmpl` | `~/.config/starship-bash.toml` | `bash` と `starship` がある |

Zsh の Homebrew・VS Code 用のパスと、zsh-abbr の `defaults`・`mdutil` 用短縮形は Mac のみで有効になる。

Starship の共通設定は [common.toml](../home/.chezmoitemplates/starship/common.toml) にある。WezTerm は共通設定、キー割り当て、OS 別の設定をそれぞれ `wezterm.lua`、`keybinds.lua`、`platform.lua` で管理する。

## CLI とエディタ

| アプリ | 管理元 | Mac・Linux・WSL の配置先 | 条件 |
|---|---|---|---|
| `bottom` | `dot_config/bottom/bottom.toml` | `~/.config/bottom/bottom.toml` | `btm` |
| `leaf` | `dot_config/leaf/` | `~/.config/leaf/` | `leaf` |
| `herdr` | `dot_config/herdr/config.toml` | `~/.config/herdr/config.toml` | `herdr` |
| [Nix](nix.md) | `dot_config/nix/nix.conf` | `~/.config/nix/nix.conf` | `nix` |
| `yazi` | `dot_config/yazi/` | `~/.config/yazi/` | `yazi` |
| `zed` | `dot_config/zed/private_settings.json` | `~/.config/zed/settings.json` | Mac のみ。`zed` または `Zed.app` |
| `nvim` | `dot_config/nvim/` | `~/.config/nvim/` | `nvim` |
| `lazy-vim` | `dot_config/lazy-vim/` | `~/.config/lazy-vim/` | `nvim` と `useLazyVim = true` |
| `vim` | `dot_vimrc` | `~/.vimrc` | `vim` と `useVim = true` |

Vim・LazyVim は既定で無効。[端末フラグの変更](editing.md#端末フラグを変更する) 後に配置を確認する。LazyVim は `NVIM_APPNAME=lazy-vim nvim` で起動し、通常版とロックファイルを分ける。[Neovim のキー一覧](nvim/keymaps.md) は配布しない。

## Application Support 配下（Mac のみ）

| アプリ | 管理元 | Mac の配置先 | 条件 |
|---|---|---|---|
| `iTerm2` | `private_Library/private_Application Support/iTerm2/DynamicProfiles/dotfiles.json` | `~/Library/Application Support/iTerm2/DynamicProfiles/dotfiles.json` | `iTerm.app` または `iTerm2.app` |
| `ghostty` | `private_Library/private_Application Support/com.mitchellh.ghostty/config.ghostty` | `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty` | `ghostty` または `Ghostty.app` |
| `vscode` | `private_Library/private_Application Support/private_Code/User/settings.json` | `~/Library/Application Support/Code/User/settings.json` | `code` または `Visual Studio Code.app` |
| `vscode-insiders` | `private_Library/private_Application Support/private_Code - Insiders/User/settings.json.tmpl` | `~/Library/Application Support/Code - Insiders/User/settings.json` | `code-insiders` または `Visual Studio Code - Insiders.app` |

VS Code の2版は独立して判定する。Ghostty の旧 `config` は管理外。`private_` は配置時に名前から外れ、対象ディレクトリは `0700`、Zed の設定は `0600` になる。暗号化は行わない。

## 自動配置しないもの

- [Karabiner-Elements](../optional/mac/karabiner-elements/) のルールは Git で内容と履歴だけを管理する。
- [iTerm2](../optional/mac/iterm2/README.md) の既定プロファイルの選択とフォント導入は手動で行う。
- [Homebrew](../packages/mac/Brewfile)、[Scoop](../packages/windows/) のパッケージと VS Code の拡張機能は必要なときだけ手動で導入する。
- [AutoHotkey](../optional/windows/AutoHotkey/script.ahk) の設定と [StrokesPlus](../optional/windows/strokesPlus/strokesPlus.spexport) のエクスポートは Git で内容を管理する。自動配置、起動登録、インポートは行わない。
- ローカルの `multipass.zsh`、`pnpm.zsh`、セッション、ログ、キャッシュ、秘密鍵、認証情報は取り込まない。

## Windows

Starship と WezTerm は `~/.config` 配下に配置する。配置先や親にシンボリックリンクやジャンクションがある場合は適用を止め、参照先と管理外ファイルを確認する。リンク先の実体は削除しない。

Windows の WezTerm は [platform.lua](../home/dot_config/wezterm/platform.lua) で起動シェルを `pwsh.exe`、開始ディレクトリを `$HOME/workspace` に指定する。別の場所に clone した場合も、開始ディレクトリが存在することを確認する。Yazi の `g` → `d` は各環境とも [keymap.toml](../home/dot_config/yazi/keymap.toml) の `~/Workspace/dotfiles` に移動する。

### PowerShell 7

Windows で `pwsh.exe` を検出すると、[PowerShell 7 の共通プロファイル](../home/Documents/PowerShell/Microsoft.PowerShell_profile.ps1) が配置対象になる。Windows PowerShell 5.1 や別ホスト用のプロファイルには適用しない。

1. 普段の PowerShell 7 で `$PROFILE` が `$HOME/Documents/PowerShell/Microsoft.PowerShell_profile.ps1` と一致することを確認する。Documents が移動している場合は適用を止める。
2. 既存の通常ファイルは隣に `.bak` を付けてコピーし、ハッシュの一致を確認する。既存のバックアップは上書きしない。
3. 端末固有の関数や設定だけを同じディレクトリの `local.ps1` に分離する。既存の local.ps1 は上書きしない。共通プロファイルの最後でこのファイルを実行するため、信頼できる内容に限る。`local.ps1` と `.bak` はどちらも Git・chezmoi の管理外。
4. `chezmoi --no-pager apply -nv "$PROFILE"` で差分を確認し、固有設定の保存を確認してから `chezmoi --no-pager apply "$PROFILE"` で対象だけを適用する。差分にはローカル設定が含まれることがあるため、出力は共有しない。
5. `chezmoi --no-pager verify "$PROFILE"` と新しい端末での起動を確認する。元に戻す場合は現在のファイルを別名で退避してから、保存した `.bak` を元のパスにコピーする。

### Neovim

`nvim` がある Windows では [Windows 用テンプレート](../home/AppData/Local/nvim/) から `~/AppData/Local/nvim/` に通常ファイルを配置する。[共通の管理元](../home/dot_config/nvim/) は Mac・Linux・WSL と同じ。LazyVim、`nvim-data`、Yazi はこの操作の対象外。

1. `nvim -u NONE -i NONE --headless --cmd "lua print(vim.fn.stdpath('config'))" +qa` で実際の設定先を照合する。異なる場合や親に想定外のリンクがある場合は適用を止める。
2. 既存の設定に残したい変更があれば退避する。隣の `nvim-data` はそのまま残す。
3. PowerShell で `$target = Join-Path $HOME 'AppData/Local/nvim'` とし、`chezmoi --no-pager apply -nv "$target"` で対象を確認する。問題がなければ `chezmoi --no-pager apply "$target"` と `chezmoi --no-pager verify "$target"` を実行する。
4. 通常起動では lazy.nvim がプラグインを取得・更新する場合がある。初回はネットワークとビルドツール（make、cargo など）の利用可否を確認する。起動後は [ロックファイルの差分](editing.md) も確認する。

### Yazi

Windows で `yazi` がある場合、[Windows 用テンプレート](../home/AppData/Roaming/yazi/config/) から `~/AppData/Roaming/yazi/config/` に設定と Tokyo Night のテーマを配置する。管理元は [Mac・Linux・WSL と共通](../home/dot_config/yazi/)。`!` で開くシェルだけ Windows は `pwsh.exe`、Mac・Linux・WSL は `$SHELL` を使う。

1. [標準配置先](https://yazi-rs.github.io/docs/configuration/overview/) の `%APPDATA%\yazi\config` が上記と一致し、`YAZI_CONFIG_HOME` や起動スクリプトで別の場所が指定されていないことを確認する。異なる場合は一括適用せず配置条件を見直す。
2. 対象は `config` 配下の設定だけ。親の `yazi` や隣の `state` はそのまま残す。
3. PowerShell で `$target = Join-Path $HOME 'AppData/Roaming/yazi/config'` とし、`chezmoi --no-pager apply -nv "$target"` を確認する。対象を限定して `chezmoi --no-pager apply "$target"` と `chezmoi --no-pager verify "$target"` を実行する。
