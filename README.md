# dotfiles

Mac・Windows の設定と Linux・WSL の CLI 設定を [chezmoi](https://www.chezmoi.io/) で管理する。[home/](home/) を管理元とし、[検出したアプリ](docs/targets.md)の設定だけを配置する。

[開発ワークフロー](docs/workflow.md) · [設定の編集](docs/editing.md) · [別の端末で更新を受け取る](docs/editing.md#別の端末で更新を受け取る) · [動作確認](docs/verification.md) · [復旧](docs/recovery.md)

## 初回セットアップ

導入済みのツールのインストールは省略する。clone 済みの場合は既存のリポジトリ直下に移動する。

### Mac（Homebrew）

[Homebrew](https://brew.sh/ja/) をインストールし、完了時の案内に従って PATH を設定する。`brew` と `git` が使えることを確認してから次を実行する。

```sh
brew install chezmoi
git clone https://github.com/rysk1013/dotfiles.git "$HOME/Workspace/dotfiles"
cd "$HOME/Workspace/dotfiles"
```

設定の適用後に新しい Zsh を開き、必要に応じて以下の手順を参照する。

- [mise で Node.js を設定する](docs/mise.md)
- [Nix の初期設定と開発環境の使い方](docs/nix.md)

### Windows（PowerShell 7・Scoop）

通常権限の PowerShell で [Scoop](https://scoop.sh/) をインストールする。Git（`git`）と PowerShell 7（`pwsh`）のうち、未導入のものだけを指定する。

```powershell
scoop install git pwsh
```

PowerShell 7 を開き、次を実行する。

```powershell
scoop install chezmoi
git clone https://github.com/rysk1013/dotfiles.git "$HOME/Workspace/dotfiles"
Set-Location -LiteralPath "$HOME/Workspace/dotfiles"
```

### Linux・WSL2（Ubuntu）

**Bash と Neovim を基本構成とする。** [Git・Linux 版 chezmoi・Neovim](docs/packages.md#ubuntu-と-wsl2) を用意する。ログインシェルは変更しない。Zsh は[必要になった時点で追加できる](docs/packages.md#zsh-を追加する)。

WSL2 では Windows 側とは別に、ディストリビューション内のホームに clone する。Windows の PowerShell、WezTerm、Neovim、Yazi は引き続き Windows 側で管理する。

```sh
git clone https://github.com/rysk1013/dotfiles.git "$HOME/Workspace/dotfiles"
cd "$HOME/Workspace/dotfiles"
```

### 初期化（全環境共通）

`.chezmoiroot` と `home/` があるリポジトリ直下で、chezmoi が未初期化の場合だけ実行する。

```sh
chezmoi init --source "$PWD"
```

Mac・Linux・WSL の Vim・LazyVim は既定で無効。[後から変更できる](docs/editing.md#端末フラグを変更する)。

## 設定の適用

**Ubuntu・WSL2 では** Bash があると既存の `~/.bashrc` も配置対象になる。初回適用前に [退避と復旧の手順](docs/recovery.md#ubuntu-と-wsl2-の初回適用) を確認する。Linux 対応前に初期化済みの場合は [端末フラグ](docs/editing.md#端末フラグを変更する) も確認する。

**Mac・Linux・WSL で Nix を使用中の場合**、`nix` を検出すると chezmoi は `~/.config/nix/nix.conf` 全体を管理する。既存の設定は自動で統合されないため、初回適用前にファイルを退避し、[管理元](home/dot_config/nix/nix.conf)との差分を確認する。

**Windows では先に `$PROFILE` を確認する。** 既存のプロファイルは [PowerShell 7 の移行手順](docs/targets.md#powershell-7) に沿ってバックアップし、端末固有の設定を `local.ps1` に分離する。

```sh
chezmoi source-path
chezmoi managed --include=files
chezmoi apply -nv
```

管理元がこのリポジトリの `home/` であることを確認し、[配置先](docs/targets.md)と変更予定を照合する。既存の変更は退避し、配置先や親にリンクがあれば参照先を確認してから適用する。

```sh
chezmoi apply
chezmoi verify
chezmoi status
```

`verify` が成功し、`status` に差分がなければ[各アプリの動作](docs/verification.md#変更したアプリの手動確認)を確認する。

Ubuntu・WSL2 では [実環境の確認手順](docs/verification.md#ubuntu-と-wsl2-の確認) も実施する。

## パッケージの一括導入（任意）

リポジトリ直下で実行する。導入後は新しい端末で[配置対象を再確認する](#設定の適用)。

- **Mac** では [Brewfile の確認と導入](docs/packages.md#mac-のパッケージ導入)を参照する。
- **Windows** では [一覧](packages/windows/scoopfile.json)を確認し、PowerShell 7 で `scoop import ./packages/windows/scoopfile.json` を実行する。

[Scoop の一覧を更新する](docs/packages.md#保存済みの一覧を更新する) · [VS Code の拡張機能](docs/vscode-extensions.md) · [iTerm2 のプロファイル](optional/mac/iterm2/README.md)
