# 日常の編集と反映

リポジトリ版を正とし、端末ごとに必要な設定だけを手動で反映する。以下はリポジトリ直下での操作例。[配置先一覧](targets.md) で管理元と対象を確認できる。

## 管理元を編集する

WezTerm の例。`chezmoi edit` にはホーム側のパスを渡す。`chezmoi source-path` が示すファイルをエディタで直接開いてもよい。

```sh
target="$HOME/.config/wezterm/wezterm.lua"
chezmoi source-path "$target"
chezmoi edit "$target"
chezmoi diff "$target"
chezmoi apply -n -v "$target"
```

差分は現在のホーム側から適用後への変化を表す。必要なローカル変更があれば、先に次節の方法で取り込む。内容を確認してから同じ対象に適用する。

```sh
chezmoi apply "$target"
chezmoi verify "$target"
```

アプリを開いて動作を確認する。`verify` は配置結果を照合するため、画面表示やキー操作は別途確認する。

## アプリが設定を書き換えたとき

| 採用する変更 | 操作 |
|---|---|
| 通常ファイルの変更をすべて採用 | 差分を確認し、該当ファイルだけ `chezmoi re-add` する |
| 一部だけ採用 | 管理元に必要な変更を手で転記し、差分を再確認する |
| テンプレートの出力を変更 | `.tmpl` または共通部品を手で編集する。OS 分岐を残す |
| 変更を採用しない | 必要な退避を済ませ、対象を限定して適用する |

Neovim は両 OS とも `home/dot_config/nvim/` を編集する。Windows の `home/AppData/Local/nvim/` には同じ相対パスに `.tmpl` を付けた参照だけを置く。例えば `init.lua.tmpl` は `{{- include "dot_config/nvim/init.lua" -}}` の1行。ファイルを追加・移動・削除するときは対応するテンプレートも更新し、`tests/chezmoi.sh` で両者の一致を検証する。

Windows で lazy-lock.json が更新された場合は対象ファイルの差分を確認し、採用する変更を Mac 側で共通の管理元に反映する。Windows 用テンプレートに re-add は行わない。

Mac で Neovim のプラグイン更新後にロックファイルだけを取り込む例。LazyVim では `nvim` を `lazy-vim` に読み替える。

```sh
lock="$HOME/.config/nvim/lazy-lock.json"
chezmoi diff "$lock"
```

ホーム側の内容をすべて採用するときだけ次を実行する。

```sh
chezmoi re-add "$lock"
git diff -- home/dot_config/nvim/lazy-lock.json
chezmoi verify "$lock"
```

Yazi は両 OS とも `home/dot_config/yazi/` で編集する。追加・削除時には `home/AppData/Roaming/yazi/config/` の対応する `.tmpl` も更新する。Windows の `keymap.toml.tmpl` で `!` のシェルだけを変更する。Windows の出力を re-add せず、共通設定と Windows 固有の変換を分けて維持する。

Zed、VS Code、zsh-abbr、Yazi の更新でも、取り込む設定をファイルごとに選ぶ。引数なしの `re-add` やディレクトリ全体の `add` は避ける。VS Code Insiders と Starship はテンプレートを使用している。

## 端末フラグを変更する

`chezmoi edit-config` で端末側の `[data]` にある `useBash`、`useVim`、`useLazyVim` のうち必要な値だけを変更する。回答は次回の初期化でも再利用される。

```sh
chezmoi managed
chezmoi diff
chezmoi apply -n -v
```

有効にしたアプリが検出されなければ配置されない。無効化しても既に配置したファイルは残り、アプリから読み込まれる場合がある。旧リンクを外すのは [初回移行](migration.md) のときだけ。

## Git で共有する

動作確認後、変更した管理元だけをステージする。例は WezTerm の1ファイル。新規ファイルは `git status` でも確認する。

```sh
git status --short --branch
git diff -- home/dot_config/wezterm/wezterm.lua
git add -- home/dot_config/wezterm/wezterm.lua
git diff --cached
```

ステージ内容とブランチを確認し、手動でコミットする。共有するときだけ push する。別の端末では `git status` と `chezmoi diff` で未反映の変更を確認し、必要な変更を保存してから `git pull --ff-only` を行う。その後に改めて差分を確認して適用する。
