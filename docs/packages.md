# パッケージ管理

コマンドはリポジトリ直下で実行する。

## Mac のパッケージ導入

パッケージの導入は任意。設定の適用とは別に実行する。[Brewfile](../packages/mac/Brewfile) には CLI、GUI アプリ、Mac App Store のアプリが含まれる。

```sh
scripts/install-packages-mac.sh --check
```

引数なしでも確認だけを行う。不足や未リンクの項目があると終了コードは 0 以外になる。別の Homebrew や手動で導入したアプリは不足と表示される場合がある。`type -a brew` で利用中の Homebrew を確認する。

一覧の導入を希望する場合だけ次を実行する。既存の Brewfile では `ffmpeg-full` と `imagemagick-full` にリンクの上書き指定がある。Mac App Store の項目にはサインインが必要な場合がある。

```sh
scripts/install-packages-mac.sh --install
```

Brewfile の一括導入には chezmoi も含まれる。`--no-upgrade` で一括更新を避けるが、導入に必要な依存関係は更新されることがある。不要なものは Homebrew Bundle の `HOMEBREW_BUNDLE_BREW_SKIP`、`HOMEBREW_BUNDLE_CASK_SKIP` などで指定する。

アプリ導入後は `chezmoi managed` と `chezmoi diff` で新しい対象を確認してから設定を適用する。

## Windows のパッケージ管理

Scoop と Git を用意し、リポジトリ直下で PowerShell 7 を使う。パッケージの導入は任意。chezmoi による設定の適用とは別に行う。

### 保存済みの一覧から一括インストールする

[scoopfile.json](../packages/windows/scoopfile.json) には chezmoi も含まれる。登録されたバケット（パッケージの取得元）とアプリを確認する。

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

chezmoi を初期化済みの場合は、導入後に新しい PowerShell 7 で `chezmoi managed --include=files` と `chezmoi apply -nv` を実行し、[配置先と差分を確認して適用する](../README.md#設定の適用)。

### 保存済みの一覧を更新する

[packages.txt](../packages/windows/packages.txt) にアプリ名だけを1行に1件ずつ記載する。読み込み時に前後の空白、空行、重複を取り除く。PowerShell 7 で次を実行し、保存結果の差分を確認する。

```powershell
./packages/windows/export.ps1
git diff -- packages/windows/scoopfile.json
```

スクリプトは全バケットと、一覧にある導入済みアプリを保存する。未導入のアプリは警告して除外する。以前の保存内容から削除される場合があるため、警告と差分を確認してからコミットする。

一覧が空の場合、対象アプリが0件の場合、Scoop の実行や出力の検証に失敗した場合は処理を中断する。`scoopfile.json` は同じディレクトリの一時ファイルに書き込み、内容を確認してから置き換える。パッケージの導入は手動で行う。

## Ubuntu と WSL2

Ubuntu の Bash で、未導入のものだけを追加する。Git と Linux 版 chezmoi があれば初期化できる。標準エディタには Neovim を使う。以下は Ubuntu 26.04 での導入例。

```sh
sudo apt update
sudo apt install git neovim curl unzip build-essential
```

[chezmoi の公式手順](https://www.chezmoi.io/install/) で Linux 版を導入する。`~/.local/bin` に入れた場合は、初期化前に `export PATH="$HOME/.local/bin:$PATH"` を実行する。`command -v chezmoi` と `chezmoi --version` で導入先と起動を確認する。

`command -v nvim` で Ubuntu 内の Neovim が見つかることを確認する。Bash と Zsh は `EDITOR` と `VISUAL` に `nvim` を設定するため、未導入だと Git などからエディタを起動できない場合がある。

tmux や ripgrep は必要なものだけを追加する。

```sh
sudo apt install tmux ripgrep
```

Yazi と Starship も任意で Ubuntu 内に導入できる。WSL 内で Yazi を使うときは `command -v yazi` で Linux 版を参照することを確認する。

Linux 用の一括導入スクリプトはない。追加後は新しいシェルで `chezmoi managed --include=files` と `chezmoi apply -nv` を再確認する。

### Neovim の初回起動前に

初回起動時はプラグインを取得するためネットワーク接続が必要になる。[Mason の設定](../home/dot_config/nvim/lua/plugins/mason.lua) は [言語サーバー一覧](../home/dot_config/nvim/lua/config/lsp_servers.lua) を自動で導入する。Ubuntu では次の依存関係を確認する。

| 用途 | 用意するもの |
|---|---|
| プラグインの取得・ビルド | Git、curl、unzip、build-essential |
| Bash・TypeScript・ESLint・PHP の言語サーバー | Node.js と npm |
| gopls | Go |
| basedpyright | Python 3 と python3-venv |

初回起動時に導入エラーが出たら、`:MasonLog` で失敗したコマンドを確認する。依存関係を追加後、新しいシェルから Neovim を起動し、`:Mason` で導入結果を確認する。

### Zsh を追加する

Bash のまま使う場合はこの手順を省略する。chezmoi はログインシェルにかかわらず、PATH 上で検出したシェルの設定を配置する。Zsh を追加するときは既存の `~/.zshrc` と `~/.zsh.d` を[退避](recovery.md#ubuntu-と-wsl2-の初回適用)し、変更予定を確認する。

```sh
sudo apt install zsh
chezmoi apply -nv
```

差分を確認したら、Zsh の設定だけを適用する。

```sh
chezmoi apply ~/.zshrc ~/.zsh.d
chezmoi verify ~/.zshrc ~/.zsh.d
zsh
```

Bash に戻るには `exit` を実行する。Sheldon を使う場合は [配置先一覧](targets.md#シェルとターミナル) で Sheldon と zsh-abbr の配置条件を確認し、追加の設定も適用する。
