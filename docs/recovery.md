# Mac・Windows の設定を復旧する

対象アプリの書き込みを止め、操作はリポジトリ直下で行う。現在のファイルに必要な変更があれば、先にリポジトリ外へ退避する。差分やバックアップには個人情報が含まれる場合があるため、共有しない。

| 戻したいもの | 使用するもの |
|---|---|
| chezmoi が配置したファイル | 正常な管理元と対象限定の `chezmoi apply` |
| 管理元の内容 | Git の履歴と対象限定の再適用 |
| iTerm2 のプロファイル | [個別の復旧手順](../optional/mac/iterm2/README.md) |

ローカル固有設定は各端末の元の場所に残し、復旧対象から除外する。Mac の `multipass.zsh`・`pnpm.zsh`、Windows の `local.ps1`・`wsl-net.ps1` などは上書き・削除しない。

## Git と chezmoi で管理する設定

例は両 OS で共通の WezTerm。アプリが検出され、対象が `chezmoi managed --include=files` にあることを確認する。配置先がリンクだったり、管理元が想定と違ったりする場合は中断し、[配置先](targets.md)を確認する。

### 管理元の変更も戻す場合だけ

`git status --short` で対象に未保存の作業やステージ済み変更がないことを確認する。履歴から正常なコミットを選び、以下の `<commit>` をその ID に置き換える。配置先だけを戻す場合はこの節を飛ばす。

```sh
git log --oneline -- home/dot_config/wezterm/wezterm.lua
git diff "<commit>" HEAD -- home/dot_config/wezterm/wezterm.lua
```

戻す範囲を確認してから、作業ツリーの対象だけを復元する。

```sh
git restore --source="<commit>" --worktree -- home/dot_config/wezterm/wezterm.lua
git diff -- home/dot_config/wezterm/wezterm.lua
```

テンプレートが別ファイルを参照する場合は参照元も調べる。例えば Windows の Neovim と Yazi の共通設定は `home/dot_config/` 配下にある。管理元を変更した場合は動作確認後に差分をレビューし、Mac 側でコミットする。

### 配置先を戻す

次のコマンドは Mac のシェルと PowerShell 7 で共通。ファイル単位での適用には親ディレクトリが必要。親も失われた場合は、先に配置先と親のリンクの有無を確認し、必要なディレクトリだけを作成する。差分は、現在の配置先から管理元の内容に戻したときの変化を示す。

```sh
chezmoi source-path "$HOME/.config/wezterm/wezterm.lua"
chezmoi diff "$HOME/.config/wezterm/wezterm.lua"
chezmoi apply -nv "$HOME/.config/wezterm/wezterm.lua"
```

対象以外に変更がなく、現在の内容を置き換えてよい場合に限り実行する。競合の確認が出たらそのファイルの差分を確認する。強制適用は避ける。

```sh
chezmoi apply "$HOME/.config/wezterm/wezterm.lua"
chezmoi verify "$HOME/.config/wezterm/wezterm.lua"
chezmoi apply -nv "$HOME/.config/wezterm/wezterm.lua"
```

`verify` が成功し、再適用の予行演習で変更予定がないことを確認する。続けて[アプリの動作](verification.md)を確認する。
