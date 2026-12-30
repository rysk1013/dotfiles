# 02. パッケージの導入

[01. 基本環境](01-environment.md) → **02. パッケージの導入** → [03. chezmoi の適用](03-chezmoi.md) → [04. 初回の動作確認](04-verification.md)

dotfiles ディレクトリ（`~/Workspace/dotfiles`）で作業する。Mac と Windows は一覧から **chezmoi とアプリをまとめて導入**する。Ubuntu・WSL2 は apt と Linux 用の配布版を使う。導入するアプリを絞る場合は[個別導入](#必要なツールだけを導入する場合)を選ぶ。設定の配置は工程 03 で行う。

- [Mac](#mac-のパッケージ導入) · [Windows](#windows-のパッケージ管理) · [Ubuntu と WSL2](#ubuntu-と-wsl2)

## Mac のパッケージ導入

[Brewfile](../../packages/mac/Brewfile) には chezmoi を含む CLI、GUI アプリ、Mac App Store のアプリが含まれる。

```sh
scripts/install-packages-mac.sh --check
```

引数なしでも確認だけを行う。不足や未リンクの項目があると終了コードは 0 以外になる。別の Homebrew や手動で導入したアプリは不足と表示される場合がある。`type -a brew` で利用中の Homebrew を確認する。

一覧と確認結果を見てから次を実行する。既存の Brewfile では `ffmpeg-full` と `imagemagick-full` にリンクの上書き指定がある。Mac App Store の項目にはサインインが必要な場合がある。

```sh
scripts/install-packages-mac.sh --install
```

`--no-upgrade` で一括更新を避けるが、導入に必要な依存関係は更新されることがある。不要なものは Homebrew Bundle の `HOMEBREW_BUNDLE_BREW_SKIP`、`HOMEBREW_BUNDLE_CASK_SKIP` などで指定する。

既存の一覧を変更する場合は [Brewfile の管理](../packages.md#mac-の-brewfile)を参照する。

## Windows のパッケージ管理

Scoop と Git を用意し、dotfiles ディレクトリで PowerShell 7 を使う。工程 01 で Git と PowerShell 7 を導入済みでも、保存一覧から両者を削除する必要はない。

### 保存済みの一覧から一括インストールする

[scoopfile.json](../../packages/windows/scoopfile.json) に登録されたバケット（パッケージの取得元）とアプリを確認する。

```powershell
$scoopfile = Get-Content -Raw -LiteralPath './packages/windows/scoopfile.json' | ConvertFrom-Json
$scoopfile.buckets | Select-Object Name, Source
$scoopfile.apps | Select-Object Name, Source
```

アプリ一覧に `main` の `chezmoi` があることを確認してから実行する。[`scoop import`](https://github.com/ScoopInstaller/Scoop/blob/master/libexec/scoop-import.ps1) はバケットを追加し、各アプリを導入する。バケットから取得するアプリのバージョンは JSON の記録と異なる場合がある。

```powershell
scoop import ./packages/windows/scoopfile.json
scoop list
```

導入後は新しい PowerShell 7 を開く。[一覧の更新](../packages.md#保存済みの一覧を更新する)は初回セットアップでは不要。

## Ubuntu と WSL2

[Ubuntu の基本環境](01-environment.md#ubuntuwsl2-の-bash)を用意し、Bash で未導入のものだけを追加する。

```sh
mkdir -p "$HOME/.local/bin"
export PATH="$HOME/.local/bin:$PATH"
```

[chezmoi の公式手順](https://www.chezmoi.io/install/) に従い Linux 版を導入する。例えば [配布ページ](https://github.com/twpayne/chezmoi/releases/latest) で `uname -m` に合う Linux 用 tar.gz を選び、展開した `chezmoi` を `~/.local/bin/chezmoi` に置いて実行権限を付ける。`command -v chezmoi` で参照先を確認する。上記の export は現在のシェルだけに有効なので、次回ログイン時にも PATH を確認する。

標準エディタには Neovim を使う。Ubuntu では次のように導入する。

```sh
sudo apt install neovim unzip build-essential
```

`command -v nvim` で Ubuntu 内の Neovim が見つかることを確認する。Bash と Zsh は `EDITOR` と `VISUAL` に `nvim` を設定するため、未導入だと Git などからエディタを起動できない場合がある。

[Neovim の初回起動前に必要なツール](../packages.md#neovim-の初回起動前に)も確認する。

tmux や ripgrep は必要なものだけを追加する。

```sh
sudo apt install tmux ripgrep
```

Yazi と Starship も任意で Ubuntu 内に導入できる。WSL 内で Yazi を使うときは `command -v yazi` で Linux 版を参照することを確認する。

Linux 用の一括導入スクリプトはない。ログインシェルは変更せず、[Zsh は必要なときに追加する](../packages.md#zsh-を追加する)。

## 必要なツールだけを導入する場合

一括導入を省略する場合も、未導入なら Mac は `brew install chezmoi`、Windows は `scoop install chezmoi` を実行する。Ubuntu・WSL2 は[上の Linux 版の手順](#ubuntu-と-wsl2)を使う。続いて利用するアプリだけを追加する。

## 次に進む目安

新しいシェルで `chezmoi --version` を実行する。見つからない場合は、導入結果と PATH を確認し、未導入なら[個別導入](#必要なツールだけを導入する場合)で補う。

- [ ] chezmoi のバージョンが表示される。
- [ ] 使うアプリがインストールされ、新しい端末で必要なコマンドが見つかる。

---

← [01. 基本環境](01-environment.md) ｜ [セットアップ目次](README.md) ｜ [03. chezmoi の適用](03-chezmoi.md) →
