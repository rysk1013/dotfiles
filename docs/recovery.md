# 設定を復旧する

対象アプリの書き込みを止め、操作はリポジトリ直下で行う。現在のファイルに必要な変更があれば、先にリポジトリ外へ退避する。差分やバックアップには個人情報が含まれる場合があるため、共有しない。

| 戻したいもの | 使用するもの |
|---|---|
| chezmoi が配置したファイル | 正常な管理元と対象限定の `chezmoi apply` |
| 管理元の内容 | Git の履歴と対象限定の再適用 |
| iTerm2 のプロファイル | [個別の復旧手順](../optional/mac/iterm2/README.md) |

端末固有の設定は復旧対象から除外し、上書き・削除しない。

## Ubuntu と WSL2 の初回適用

`chezmoi apply -nv` で変更される既存ファイルを確認する。リンクやリンクを含む親ディレクトリがある場合は参照先を確認してから進める。次はホーム直下の通常ファイル `.bashrc` と `.zshrc` を退避する例。表示された退避先を控え、コピーに失敗した場合は適用を止める。

```sh
backup=$(mktemp -d "$HOME/dotfiles-backup.XXXXXXXX") && (
  set -e
  printf '%s\n' "$backup"
  for name in .bashrc .zshrc; do
    if [ -f "$HOME/$name" ]; then
      cp -p "$HOME/$name" "$backup/$name"
      cmp "$HOME/$name" "$backup/$name"
    fi
  done
)
```

`~/.bash.d`、`~/.zsh.d`、`~/.config` 配下で変更される既存設定も個別に退避する。Ubuntu 固有の初期化処理を残す場合は必要な行を `~/.bash.d/90-local.bash` に移す。新しい端末で起動を確認するまで現在の端末は開いておく。

### 適用前の Bash 設定に戻す

起動できない場合は `bash --noprofile --norc` を開く。別のシェルでは `backup` に控えた退避先の絶対パスを再設定する。現在の変更を保存し、復旧先が通常ファイルであることを確認してから実行する。

```sh
cp -ip "${backup:?}/.bashrc" "$HOME/.bashrc"
bash -i
```

Zsh は同様に `.zshrc` を戻し、`zsh -i` で確認する。復旧したファイルは次回の適用でも対象になるため、再適用前に `chezmoi diff` で差分を確認する。

## Git と chezmoi で管理する設定

例は Mac と Windows で共通の WezTerm。アプリが検出され、対象が `chezmoi managed --include=files` にあることを確認する。配置先がリンクだったり、管理元が想定と違ったりする場合は中断し、[配置先](targets.md)を確認する。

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
