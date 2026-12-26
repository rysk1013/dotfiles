# dotfiles

Mac と Windows の設定は [home/](home/) を管理元として chezmoi で配置する。Windows で既存の PowerShell プロファイルがある場合は、[端末固有設定の分離](docs/targets.md#windows)を済ませるまで一括適用しない。

初回は [Mac](#mac-の初回セットアップ) または [Windows](#windows-の初回セットアップ) の手順を使う。設定済みの端末で更新を取り込む場合は [Git で共有する](docs/editing.md#git-で共有する) を参照する。

## Mac の初回セットアップ

既存の設定がある場合は、[配置先一覧](docs/targets.md)と照合し、残したい変更をリポジトリ外に退避する。配置先や親にシンボリックリンクがあれば、参照先を確認するまで適用を止める。

1. Git と Homebrew を用意し、`brew install chezmoi` で chezmoi を導入する。
2. 新規の場合は以下の例で取得する。既に clone 済みなら、そのリポジトリ直下に移動する。

```sh
git clone https://github.com/rysk1013/dotfiles.git "$HOME/Workspace/dotfiles"
cd "$HOME/Workspace/dotfiles"
```

リポジトリ直下に `.chezmoiroot` と `home/` があることを確認する。見つからない場合はブランチを確認し、初期化を止める。未初期化の場合だけ次を実行する。既に別の管理元を使っている場合は上書きせずに作業を止める。

```sh
chezmoi init --source "$PWD"
```

Bash・Vim・LazyVim の質問は必要な項目だけ有効にする。既定はすべて無効。後から変更する場合は `chezmoi edit-config` で `[data]` の `useBash`、`useVim`、`useLazyVim` を編集する。無効にしても配置済みのファイルは残る。

初期化済みの端末もここから確認する。管理元がこのリポジトリの `home` で、[配置先一覧](docs/targets.md)と管理対象が一致することを確認する。

```sh
chezmoi source-path
chezmoi managed --include=files
chezmoi apply -nv
```

予行演習の差分に問題がなければ適用する。対象を限定するときは各コマンドに同じ配置先を渡す。

```sh
chezmoi apply
chezmoi verify
chezmoi status
```

`verify` が成功し、`status` に差分がなければ、[各アプリの動作](docs/verification.md)を確認する。

## Windows の初回セットアップ

### 1. PowerShell 7 で準備する

Git と Scoop を用意し、普段使う PowerShell 7（`pwsh.exe`）で実行する。chezmoi が導入済みならこの操作は省略する。

```powershell
scoop install chezmoi
```

既に clone 済みなら、そのリポジトリの直下に移動して次の節へ進む。新規の場合は次の例で `$HOME/Workspace/dotfiles` に取得する。

```powershell
$repo = Join-Path $HOME 'Workspace/dotfiles'
git clone https://github.com/rysk1013/dotfiles.git "$repo"
Set-Location -LiteralPath $repo
```

必要なアプリを先に導入する場合は、[Windows のパッケージ管理](#windows-のパッケージ管理)でインストールを済ませ、次の初期化に進む。

### 2. 管理元と配置先を確認する

リポジトリ直下に `.chezmoiroot` と `home/` があることを確認する。見つからない場合はブランチを確認し、初期化を止める。未初期化の場合だけ次を実行する。既に別の管理元を使っている場合は、既存の設定を上書きせずに作業を止める。

```powershell
chezmoi init --source "$PWD"
```

初期化済みの端末もここから確認する。

```powershell
chezmoi source-path
chezmoi managed --include=files
$PROFILE
```

管理元がこのリポジトリの `home` であることを確認する。Windows では PATH で検出したアプリだけが対象になる。次のパスはすべて `$HOME` からの相対パス。

| アプリ | 配置先 |
|---|---|
| Starship | `.config/starship.toml` |
| WezTerm | `.config/wezterm/` |
| PowerShell 7 | `Documents/PowerShell/Microsoft.PowerShell_profile.ps1` |
| Neovim | `AppData/Local/nvim/` |
| Yazi | `AppData/Roaming/yazi/config/` |

**適用前に読み込み先を確認する。** `$PROFILE` やアプリの読み込み先が表と異なる場合、配置先や親にリンクがある場合は、[配置先と切り替え手順](docs/targets.md#windows)を確認する。既存の PowerShell プロファイルを初めて移行するときは、元のファイルを `.bak` に保存し、端末固有の設定を同じフォルダの `local.ps1` に分離する。既存の `.bak` と `local.ps1` は上書きしない。

### 3. 差分を確認して適用する

次の予行演習で作成・変更・削除の予定を確認する。差分に個人設定が含まれる場合があるため、出力の共有は避ける。

```powershell
chezmoi --no-pager apply -nv
```

すべての変更を確認できたら適用する。アプリごとに進める場合は、予行演習・適用・検証の各コマンドに同じ対象パスを指定する。

```powershell
chezmoi apply
chezmoi verify
chezmoi status
```

`verify` が終了コード 0 で、`status` に差分がないことを確認する。新しい PowerShell 7 を開き、起動エラーがないことと[各アプリの動作](docs/verification.md)を確認する。

## 運用ガイド

- [配置先とアプリの検出条件](docs/targets.md)
- [日常の編集、アプリによる変更の取り込み、Git での共有](docs/editing.md)
- [配置ルールの自動テストとアプリの動作確認](docs/verification.md)
- [Mac・Windows の管理対象設定の復旧](docs/recovery.md)
- [iTerm2 の Dynamic Profiles と切り戻し](optional/mac/iterm2/README.md)

## Mac のパッケージ導入

パッケージの導入は任意。設定の適用とは別に実行する。[Brewfile](packages/mac/Brewfile) には CLI、GUI アプリ、Mac App Store のアプリが含まれる。

```sh
scripts/install-packages-mac.sh --check
```

引数なしでも確認だけを行う。不足や未リンクの項目があると終了コードは 0 以外になる。別の Homebrew や手動で導入したアプリは不足と表示される場合がある。`type -a brew` で利用中の Homebrew を確認する。

一覧の導入を希望する場合だけ次を実行する。既存の Brewfile では `ffmpeg-full` と `imagemagick-full` にリンクの上書き指定がある。Mac App Store の項目にはサインインが必要な場合がある。

```sh
scripts/install-packages-mac.sh --install
```

chezmoi 自体は手動導入のため除外する。`--no-upgrade` で一括更新を避けるが、導入に必要な依存関係は更新されることがある。不要なものは Homebrew Bundle の `HOMEBREW_BUNDLE_BREW_SKIP`、`HOMEBREW_BUNDLE_CASK_SKIP` などで指定する。

アプリ導入後は `chezmoi managed` と `chezmoi diff` で新しい対象を確認してから設定を適用する。

## Windows のパッケージ管理

Scoop と Git を用意し、リポジトリ直下で PowerShell 7 を使う。パッケージの導入は任意。chezmoi による設定の適用とは別に行う。

### 保存済みの一覧から一括インストールする

[scoopfile.json](packages/windows/scoopfile.json) に登録されたバケット（パッケージの取得元）とアプリを確認する。

```powershell
$scoopfile = Get-Content -Raw -LiteralPath './packages/windows/scoopfile.json' | ConvertFrom-Json
$scoopfile.buckets | Select-Object Name, Source
$scoopfile.apps | Select-Object Name, Source
```

すべて導入する場合は次を実行する。[`scoop import`](https://github.com/ScoopInstaller/Scoop/blob/master/libexec/scoop-import.ps1) はバケットを追加し、各アプリを導入する。バケットから取得するアプリのバージョンは JSON の記録と異なる場合がある。

```powershell
scoop import ./packages/windows/scoopfile.json
scoop list
```

chezmoi を初期化済みの場合は、導入後に新しい PowerShell 7 で `chezmoi managed --include=files` と `chezmoi apply -nv` を実行し、[配置先と差分を確認して適用する](#3-差分を確認して適用する)。

### 保存済みの一覧を更新する

[packages.txt](packages/windows/packages.txt) にアプリ名だけを1行に1件ずつ記載する。読み込み時に前後の空白、空行、重複を取り除く。PowerShell 7 で次を実行し、保存結果の差分を確認する。

```powershell
./packages/windows/export.ps1
git diff -- packages/windows/scoopfile.json
```

スクリプトは全バケットと、一覧にある導入済みアプリを保存する。未導入のアプリは警告して除外する。以前の保存内容から削除される場合があるため、警告と差分を確認してからコミットする。

一覧が空の場合、対象アプリが0件の場合、Scoop の実行や出力の検証に失敗した場合は処理を中断する。`scoopfile.json` は同じディレクトリの一時ファイルに書き込み、内容を確認してから置き換える。パッケージの導入は手動で行う。

## VS Code の拡張機能

拡張機能は chezmoi の適用とは別に手動で導入する。リポジトリ直下で第1引数に通常版（`stable`）または Insiders（`insiders`）、第2引数にカテゴリを指定する。次の例から目的に合う行を選ぶ。

Mac

```sh
./scripts/vscode/install.sh stable base
./scripts/vscode/install.sh insiders all
```

Windows（PowerShell 7）

```powershell
& './scripts/vscode/install.ps1' stable base
& './scripts/vscode/install.ps1' insiders all
```

| カテゴリ | 導入する一覧 |
|---|---|
| `base` | [基本](scripts/vscode/extensions/base.txt) と、Insiders の場合のみ [追加分](scripts/vscode/extensions/insiders.txt) |
| `html_css_js` | [HTML・CSS・JavaScript](scripts/vscode/extensions/html_css_js.txt) |
| `php_laravel` | [PHP・Laravel](scripts/vscode/extensions/php_laravel.txt) |
| `all` | 選択した製品の全カテゴリ |

引数なしで使い方を表示する。`code` または `code-insiders` を PATH、製品ごとの標準インストール先の順に探す。CLI に `--force` を渡す場合のみ、末尾に Mac では `--force`、Windows では `-Force` を付ける。導入に失敗した場合は残りを処理し、最後に失敗した ID を表示して異常終了する。

[拡張機能一覧](scripts/vscode/extensions/)は両 OS で共有する。1行に1つの拡張機能 ID を記載する。空行と `#` で始まるコメント行は読み飛ばす。一覧から削除してもインストール済みの拡張機能は残る。
