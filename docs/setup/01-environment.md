# 01. OS の基本環境を構築する

**01. 基本環境** → [02. パッケージの導入](02-packages.md) → [03. chezmoi の適用](03-chezmoi.md) → [04. 初回の動作確認](04-verification.md)

このページではパッケージマネージャーと Git を用意し、dotfiles の管理元を取得する。ホームへの設定の適用は後で行う。導入済みのツールは再インストールしなくてよい。

使う環境の手順を一つ選び、[dotfiles の取得](#dotfiles-の取得)へ進む。Windows と WSL2 の両方を使う場合は、それぞれのホームで別々に作業する。

- [Mac（Homebrew）](#mac-の-zsh)
- [Windows（Scoop）](#windows-の-powershell)
- [Ubuntu・WSL2（apt）](#ubuntuwsl2-の-bash)

## パッケージ管理と Git を用意する

### Mac の Zsh

1. `xcode-select -p` で開発ツールの場所を確認する。未導入なら `xcode-select --install` を実行し、画面の案内に従って完了を待つ。
2. [Homebrew](https://brew.sh/ja/) を導入し、完了時に表示される PATH の設定を行う。
3. 新しい Zsh で Homebrew と Git を確認する。Git が見つからない場合は `brew install git` を実行する。

```sh
brew --version
git --version
```

### Windows の PowerShell

通常権限で [Scoop](https://scoop.sh/) を導入する。次のコマンドで PowerShell 7 まで用意し、以降は新しく開いた PowerShell 7 で作業する。

```powershell
scoop install git pwsh
```

```powershell
$PSVersionTable.PSVersion
Get-Command scoop, git
```

### Ubuntu・WSL2 の Bash

WSL2 では対象の Ubuntu を開く。ホームとリポジトリは Linux 側に置き、ログインシェルは変更しない。

```sh
sudo apt update
sudo apt install git curl ca-certificates
git --version
```

## dotfiles の取得

どの OS でも `git --version` が成功したら、まだ取得していない場合だけ clone する。

```sh
git clone https://github.com/rysk1013/dotfiles.git "$HOME/Workspace/dotfiles"
```

Mac・Ubuntu・WSL2 は `cd "$HOME/Workspace/dotfiles"`、Windows は `Set-Location -LiteralPath "$HOME/Workspace/dotfiles"` で移動する。以降はこのディレクトリで実行する。

```sh
git status --short --branch
git ls-files .chezmoiroot home/.chezmoi.toml.tmpl home/.chezmoiignore
```

上の 3 ファイルが表示されれば、初期化に必要な管理元を取得できている。表示されなければ `git rev-parse --show-toplevel` でリポジトリの場所を確認する。既存の作業ツリーに変更がある場合は、その内容を確認してから進む。

| ファイル | 役割 |
|---|---|
| [.chezmoiroot](../../.chezmoiroot) | リポジトリ内の `home/` を管理元に指定する |
| [home/.chezmoi.toml.tmpl](../../home/.chezmoi.toml.tmpl) | OS と端末ごとの選択に合わせて初期設定を作る |
| [home/.chezmoiignore](../../home/.chezmoiignore) | 検出したアプリに応じて配置対象を決める |

## 次の手順

[02. パッケージの導入](02-packages.md)で、このリポジトリの一覧を使って chezmoi とアプリを導入する。すでに導入済みなら [工程 02 の確認項目](02-packages.md#次に進む目安)から進める。

---

[← README](../../README.md) ｜ [セットアップ目次](README.md) ｜ [02. パッケージの導入](02-packages.md) →
