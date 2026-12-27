# 日常の編集と反映

リポジトリ版を正とし、端末ごとに必要な設定だけを手動で反映する。以下はリポジトリ直下での操作例。[配置先一覧](targets.md) で管理元と対象を確認できる。

## 管理元を編集する

Mac と PowerShell 7 で共通の WezTerm の例。`chezmoi edit` にはホーム側のパスを渡す。`chezmoi source-path` が示すファイルをエディタで直接開いてもよい。

```sh
chezmoi source-path "$HOME/.config/wezterm/wezterm.lua"
chezmoi edit "$HOME/.config/wezterm/wezterm.lua"
chezmoi diff "$HOME/.config/wezterm/wezterm.lua"
chezmoi apply -n -v "$HOME/.config/wezterm/wezterm.lua"
```

差分は現在のホーム側から適用後への変化を表す。配置先にも必要な変更がある場合は退避し、管理元の編集を上書きしないよう差分を手で統合する。内容を確認してから同じ対象に適用する。

```sh
chezmoi apply "$HOME/.config/wezterm/wezterm.lua"
chezmoi verify "$HOME/.config/wezterm/wezterm.lua"
```

アプリを開いて動作を確認する。`verify` は配置結果を照合するため、画面表示やキー操作は別途確認する。

## Zsh の設定を追加する

[.zshrc](../home/dot_zshrc) は `~/.zsh.d/*.zsh` をファイル名順に読み込む。[home/dot_zsh.d/](../home/dot_zsh.d/) で管理するファイルは `NN-設定名.zsh` とし、設定名には英小文字と数字を使い、単語をハイフンで区切る。同じカテゴリには同じ2桁の番号を付ける。

| 番号 | 用途 | ファイル名の例 |
|---|---|---|
| `00` | PATH | `00-path.zsh` |
| `10` | ツールの初期化 | `10-eval.zsh` |
| `20` | 代替エイリアス | `20-alias.zsh` |
| `30` | シェルの基本設定 | `30-options.zsh` |
| `40` | CLI ツール | `40-fzf.zsh` |
| `50` | ターミナル | `50-wezterm.zsh` |
| `60` | Zsh プラグイン | `60-zsh-autosuggestions.zsh` |
| `90` | 端末固有の設定用に予約 | `90-local.zsh` |

Zsh と Bash で共有する処理は [home/.chezmoitemplates/shell/](../home/.chezmoitemplates/shell/) の `alias`、`editor`、`fzf`、`yazi` を直接編集する。シェル固有の処理は `NN-設定名.zsh.tmpl` に置く。例えば [20-alias.zsh.tmpl](../home/dot_zsh.d/20-alias.zsh.tmpl) は zsh-abbr の判定と `shell/alias` の参照を含む。chezmoi が展開すると配置先は `~/.zsh.d/20-alias.zsh` になる。

端末固有の設定はホーム側の `~/.zsh.d/` に置く。番号のない既存のローカル設定も引き続き読み込まれる。

現在は `00-path.zsh` で PATH を設定し、`10-eval.zsh` で Sheldon などを初期化する。その後、`20-alias.zsh` で zsh-abbr が使えない場合だけ alias を定義する。

## Bash の設定を追加する

Mac・Linux・WSL では `bash` があれば自動で配布対象になる。旧設定の `useBash = false` が残っていても対象になる。適用前に `chezmoi diff ~/.bashrc ~/.bash.d` で既存の設定との差分を確認する。

[.bashrc](../home/dot_bashrc) は対話シェルでだけ `~/.bash.d/*.bash` を名前順に読み込む。[管理元](../home/dot_bash.d/) は Zsh と同じ番号を使い、共通部分を参照するファイルには `.bash.tmpl` を付ける。配布後の拡張子は `.bash` になる。端末固有の設定は `~/.bash.d/90-local.bash` に置ける。

`10-eval.bash` は Starship があれば初期化する。`30-options.bash` は履歴と補完を設定する。通常の Bash と `nix develop` の両方で起動元の PATH を維持するため、Homebrew やバージョン管理ツールのパスを先頭に追加しない。

## Starship のレイアウトを変更する

Zsh と PowerShell は [starship.toml.tmpl](../home/dot_config/starship.toml.tmpl)、Bash は [starship-bash.toml.tmpl](../home/dot_config/starship-bash.toml.tmpl) を編集する。Zsh と Bash はそれぞれの `10-eval` で `STARSHIP_CONFIG` を指定する。Zsh は `right_format`、Bash は空白で埋める `$fill` を使い、言語バージョンと時計を右端に表示する。`$nix_shell` は Starship が Nix 環境を検出したときだけ表示される。

Bash の配色は `starship-bash.toml.tmpl` の `[palettes.electric_blue]` で変更する。共通モジュールが参照する `lavender` はシェルと Nix、`blue` はディレクトリ、`surface` は Git の背景色に対応する。Zsh と PowerShell は引き続き `tokyonight` を使う。

## アプリが設定を書き換えたとき

| 採用する変更 | 操作 |
|---|---|
| 通常ファイルの変更をすべて採用 | 差分を確認し、該当ファイルだけ `chezmoi re-add` する |
| 一部だけ採用 | 管理元に必要な変更を手で転記し、差分を再確認する |
| テンプレートの出力を変更 | `.tmpl` または共通部品を手で編集する。OS 分岐を残す |
| 変更を採用しない | 必要な退避を済ませ、対象を限定して適用する |

### Neovim のプラグインを Mac でまとめて更新する

通常版の `lazy-lock.json` は Git と chezmoi で管理する。Mac で更新して動作を確認し、採用したバージョンを Windows・Linux・WSL に共有する。更新通知のたびにコミットする必要はない。

Neovim は各環境とも `home/dot_config/nvim/` を編集する。Windows の `home/AppData/Local/nvim/` には同じ相対パスに `.tmpl` を付けた参照だけを置く。例えば `init.lua.tmpl` は `{{- include "dot_config/nvim/init.lua" -}}` の1行。ファイルを追加・移動・削除するときは対応するテンプレートも更新し、`tests/chezmoi.sh` で両者の一致を検証する。

Windows で lazy-lock.json が更新された場合は対象ファイルの差分を確認し、採用する変更を Mac 側で共通の管理元に反映する。Windows 用テンプレートに re-add は行わない。

[通常版の設定](../home/dot_config/nvim/lua/config/lazy.lua) の `checker` は更新を確認して通知する。更新するタイミングで Mac の Neovim から `:Lazy update` を実行する。更新後に再起動して動作を確認し、終了後に差分を確認する。Mac 専用の LazyVim は別管理のため、以下の両方のパスで `nvim` を `lazy-vim` に読み替える。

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

### その他のアプリ

Yazi は各環境とも `home/dot_config/yazi/` で編集する。追加・削除時には `home/AppData/Roaming/yazi/config/` の対応する `.tmpl` も更新する。Windows の `keymap.toml.tmpl` で `!` のシェルだけを変更する。Windows の出力を re-add せず、共通設定と Windows 固有の変換を分けて維持する。

Zed、VS Code、zsh-abbr、Yazi の更新でも、取り込む設定をファイルごとに選ぶ。引数なしの `re-add` やディレクトリ全体の `add` は避ける。VS Code Insiders、zsh-abbr、Starship はテンプレートを使用している。

## 端末フラグを変更する

[初期化テンプレート](../home/.chezmoi.toml.tmpl) が OS を判定する。`isUnix` は Mac・Linux・WSL、`isLinux` は Linux・WSL で有効になる。従来の Mac・Windows 設定はそのまま使える。

Linux 対応前に初期化した Ubuntu・WSL で配置対象が空の場合は、`chezmoi source-path` で管理元を確認する。端末の chezmoi 設定を退避し、リポジトリ直下で `chezmoi init --source "$PWD"` を再実行する。`chezmoi execute-template '{{ .isLinux }} {{ .isUnix }}'` で `isLinux` と `isUnix` が両方とも `true` か確認する。端末固有の値は退避した設定と照合する。

### Vim・LazyVim（Mac・Linux・WSL）

`chezmoi edit-config` で端末側の `[data]` にある `useVim`、`useLazyVim` のうち必要な値だけを変更する。回答は次回の初期化でも再利用される。

```sh
chezmoi managed
chezmoi diff
chezmoi apply -n -v
```

有効にしたアプリが検出されなければ配置されない。無効化しても既に配置したファイルは残り、アプリから読み込まれる場合がある。

## Git で共有する

Mac 側で動作確認後、変更した管理元だけをステージする。例は WezTerm の1ファイル。新規ファイルは `git status` でも確認する。

```sh
git status --short --branch
git diff -- home/dot_config/wezterm/wezterm.lua
git add -- home/dot_config/wezterm/wezterm.lua
git diff --cached
```

ステージ内容とブランチを確認し、手動でコミットする。共有するときだけ Mac から push する。

### 別の端末で更新を受け取る

リポジトリ直下で `git status --short --branch` と `chezmoi status` を確認する。未反映の変更があれば、先に差分を確認して必要な内容を保全する。意図したブランチで次を実行する。

```sh
git pull --ff-only
chezmoi managed --include=files
chezmoi apply -nv
```

取得に失敗した場合は適用を止める。差分を確認し、対象を指定して適用・検証する。例えば Windows で通常版 Neovim のロックファイルだけを同期する場合は次を実行する。

```powershell
$lock = Join-Path $HOME 'AppData/Local/nvim/lazy-lock.json'
chezmoi apply "$lock"
chezmoi verify "$lock"
chezmoi status
```

ここまででロックファイルが同期される。Windows の通常版 Neovim で `:Lazy restore` を実行し、プラグインを記録されたコミットに合わせる。通信が発生する場合がある。完了後に再起動して動作を確認し、終了後に同じ PowerShell で `chezmoi verify "$lock"` を再実行する。差分が出た場合は上書きせず、`chezmoi diff "$lock"` で内容を調べる。
