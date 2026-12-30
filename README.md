# dotfiles

[chezmoi](https://www.chezmoi.io/) で、インストール済みのアプリに [home/](home/) の設定を適用する。

## 初回セットアップ

**使う環境を一つ選び、その節の 01 から 04 まで進む。** Windows と WSL2 の両方を使う場合は、それぞれのホームで一度ずつ設定する。

| 環境 | 操作するシェル | パッケージ管理 |
|---|---|---|
| [Mac の手順](#mac) | Zsh | Homebrew |
| [Windows の手順](#windows) | PowerShell 7 | Scoop |
| [Linux・WSL2 の手順](#linux) | Ubuntu の Bash | apt・公式配布版 |

以下は検出したアプリ全体に設定を適用する手順。すでに取得した場合は `git clone` を省略する。詳しい手順は[セットアップ目次](docs/setup/README.md)から確認できる。

## Mac

### 01. Homebrew と Git を準備する

Zsh で [Command Line Tools と Homebrew](docs/setup/01-environment.md#mac-の-zsh) を用意し、Git が使えることを確認する。

```zsh
brew --version
git --version
git clone https://github.com/rysk1013/dotfiles.git "$HOME/Workspace/dotfiles"
cd "$HOME/Workspace/dotfiles"
```

### 02. Brewfile から chezmoi とアプリを導入する

[導入対象とリンクの上書き指定](docs/setup/02-packages.md#mac-のパッケージ導入)を確認する。`--check` は不足があると終了コードが 0 以外になる。

```zsh
scripts/install-packages-mac.sh --check
```

一覧を確認したら導入する。

```zsh
scripts/install-packages-mac.sh --install
chezmoi --version
```

### 03. Mac の設定を適用する

```zsh
cd "$HOME/Workspace/dotfiles"
chezmoi source-path
```

`$HOME/Workspace/dotfiles/home` が表示されたら初期化を省略する。この Mac で初めて使う場合は、次のコマンドで設定ファイルの管理元を登録する。ほかの設定を管理中なら[初期化の判断表](docs/setup/03-chezmoi.md#初期化が必要か確認する)を確認する。

```zsh
chezmoi init --source "$PWD"
chezmoi source-path
```

管理元が取得した `dotfiles/home` であることを確認し、変更予定を調べる。

```zsh
chezmoi managed --include=files
chezmoi --no-pager diff
chezmoi apply -nv
```

既存のシェル設定など、残したい内容を[退避](docs/recovery.md)する。Nix を使う場合は `~/.config/nix/nix.conf` 全体が対象になる。差分とリンクの参照先に問題がなければ適用する。

```zsh
chezmoi apply
chezmoi verify
chezmoi status
```

### 04. 新しい Zsh で確認する

`verify` が成功し、`status` に差分がなければ、今の端末を残して新しい Zsh を開く。`command -v brew` で参照先を確認し、利用するツールの動作を確認する。

[mise と Node.js](docs/mise.md#バージョンを確認する) · [Nix](docs/nix.md) · [完了チェック](docs/setup/04-verification.md#完了チェック)

[環境の選択に戻る](#初回セットアップ) ｜ [日常の操作へ](#日常の操作)

## Windows

### 01. Scoop と Git を準備する

通常権限の PowerShell で [Scoop](docs/setup/01-environment.md#windows-の-powershell) を用意し、Git と PowerShell 7 を導入する。

```powershell
scoop install git pwsh
```

**新しい PowerShell 7** を開き、以降はこのシェルで作業する。

```powershell
git clone https://github.com/rysk1013/dotfiles.git "$HOME/Workspace/dotfiles"
Set-Location -LiteralPath "$HOME/Workspace/dotfiles"
```

### 02. Scoop から chezmoi とアプリを導入する

[保存済みのアプリとバケット](docs/setup/02-packages.md#保存済みの一覧から一括インストールする)を確認してから実行する。

```powershell
scoop import ./packages/windows/scoopfile.json
scoop list
chezmoi --version
```

### 03. Windows の設定を適用する

```powershell
Set-Location -LiteralPath "$HOME/Workspace/dotfiles"
chezmoi source-path
```

`$HOME\Workspace\dotfiles\home` が表示されたら初期化を省略する。この環境で初めて使う場合は、次のコマンドで設定ファイルの管理元を登録する。ほかの設定を管理中なら[初期化の判断表](docs/setup/03-chezmoi.md#初期化が必要か確認する)を確認する。

```powershell
chezmoi init --source "$PWD"
chezmoi source-path
```

管理元が取得した `dotfiles\home` であることを確認し、変更予定を調べる。

```powershell
$PROFILE
chezmoi managed --include=files
chezmoi --no-pager diff
chezmoi apply -nv
```

既存のプロファイルは [PowerShell 7 の移行手順](docs/targets.md#powershell-7)に沿って退避し、端末固有の設定を `local.ps1` に分離する。ほかの変更対象も確認し、残す内容を退避してから適用する。

```powershell
chezmoi apply
chezmoi verify
chezmoi status
```

### 04. 新しい PowerShell 7 で確認する

`verify` が成功し、`status` に差分がなければ、今の端末を残して新しい PowerShell 7 を開く。`$PROFILE` で読み込み先を確認する。Neovim を導入した場合は `Get-Alias vim` が `nvim` を指すことも確認する。

[完了チェック](docs/setup/04-verification.md#完了チェック)

[環境の選択に戻る](#初回セットアップ) ｜ [日常の操作へ](#日常の操作)

## Linux

Ubuntu と WSL2 上の Ubuntu が対象。WSL2 では Ubuntu の Bash を開き、Linux 側のホームに取得する。ログインシェルは変更しない。

### 01. apt で Git を準備する

```bash
sudo apt update
sudo apt install git curl ca-certificates
git clone https://github.com/rysk1013/dotfiles.git "$HOME/Workspace/dotfiles"
cd "$HOME/Workspace/dotfiles"
```

### 02. Linux 版 chezmoi とアプリを導入する

[Ubuntu の導入手順](docs/setup/02-packages.md#ubuntu-と-wsl2)に従って Linux 版 chezmoi を用意する。標準エディタとして Ubuntu 内に Neovim を導入する。

```bash
command -v chezmoi nvim
chezmoi --version
```

### 03. Ubuntu の設定を適用する

```bash
cd "$HOME/Workspace/dotfiles"
chezmoi source-path
```

`$HOME/Workspace/dotfiles/home` が表示されたら初期化を省略する。この環境で初めて使う場合は、次のコマンドで設定ファイルの管理元を登録する。ほかの設定を管理中なら[初期化の判断表](docs/setup/03-chezmoi.md#初期化が必要か確認する)を確認する。

```bash
chezmoi init --source "$PWD"
chezmoi source-path
```

管理元が取得した `dotfiles/home` であることを確認し、変更予定を調べる。Linux 対応前に初期化した場合は[端末フラグ](docs/editing.md#端末フラグを変更する)も確認する。

```bash
chezmoi managed --include=files
chezmoi --no-pager diff
chezmoi apply -nv
```

既存の `~/.bashrc` も対象になる。[退避と復旧の手順](docs/recovery.md#ubuntu-と-wsl2-の初回適用)に従い、残す設定を退避する。Nix を使う場合は `~/.config/nix/nix.conf` 全体が対象になる。差分とリンクの参照先に問題がなければ適用する。

```bash
chezmoi apply
chezmoi verify
chezmoi status
```

### 04. 新しい Bash で確認する

`verify` が成功し、`status` に差分がなければ、今の端末を残して新しい Bash を開く。`echo "$EDITOR $VISUAL"` で `nvim nvim`、`alias vim` で `nvim` への割り当てを確認する。

[Ubuntu と WSL2 の確認](docs/verification.md#ubuntu-と-wsl2-の確認) · [Zsh を追加する](docs/packages.md#zsh-を追加する) · [完了チェック](docs/setup/04-verification.md#完了チェック)

[環境の選択に戻る](#初回セットアップ)

## 日常の操作

- [セットアップ目次](docs/setup/README.md) · [配置先一覧](docs/targets.md) · [復旧](docs/recovery.md)
- [設定の編集](docs/editing.md) · [別の端末で更新を受け取る](docs/editing.md#別の端末で更新を受け取る) · [パッケージ一覧の管理・更新](docs/packages.md)
- [Neovim のキーマップ](docs/nvim/keymaps.md) · [VS Code の拡張機能](docs/vscode-extensions.md) · [iTerm2 のプロファイル](optional/mac/iterm2/README.md)
- [開発ワークフロー](docs/workflow.md) · [設定変更後の動作確認](docs/verification.md)
