# パッケージの日常管理

新しい端末への導入は [02. パッケージの導入](setup/02-packages.md)を参照する。ここでは利用開始後にアプリを追加したり、別の端末で使う一覧を更新したりする。コマンドは dotfiles ディレクトリ（`~/Workspace/dotfiles`）で実行する。

Mac と Windows では、初回の一括導入で chezmoi も利用できるよう、[Brewfile](../packages/mac/Brewfile) と [Scoop の保存一覧](../packages/windows/scoopfile.json) に chezmoi を含める。アプリを変更したら一覧の差分を確認してから共有する。

## Mac の Brewfile

[packages/mac/Brewfile](../packages/mac/Brewfile) に共有したい項目を追加し、変更した行と導入状況を確認する。

```sh
git diff -- packages/mac/Brewfile
scripts/install-packages-mac.sh --check
```

別の方法で導入しているツールは、同じコマンドが使えても未導入と判定されることがある。`type -a brew` で参照先を確認する。一覧をまとめて導入する場合は [上書き指定と除外方法](setup/02-packages.md#mac-のパッケージ導入)を確認する。

## Windows の Scoop

[保存済みの一覧から導入する手順](setup/02-packages.md#保存済みの一覧から一括インストールする)と、現在の環境から一覧を書き出す手順は別々に実行する。

### 保存済みの一覧を更新する

[packages.txt](../packages/windows/packages.txt) にアプリ名だけを1行に1件ずつ記載する。読み込み時に前後の空白、空行、重複を取り除く。Windows の PowerShell 7 で `scoop list chezmoi` を確認し、未導入なら `scoop install chezmoi` で追加する。その後、次を実行する。

```powershell
./packages/windows/export.ps1
git diff -- packages/windows/packages.txt packages/windows/scoopfile.json
```

スクリプトは全バケットと、一覧にある導入済みアプリを保存する。未導入のアプリは警告して除外する。以前の保存内容から削除される場合があるため、警告と差分を確認してからコミットする。

保存結果に `main` の `chezmoi` が 1 件あることを確認する。初回導入では一覧の更新は不要。

一覧が空の場合、対象アプリが0件の場合、Scoop の実行や出力の検証に失敗した場合は処理を中断する。`scoopfile.json` は同じディレクトリの一時ファイルに書き込み、内容を確認してから置き換える。パッケージの導入は手動で行う。

## アプリ追加後の確認

新しい端末で `chezmoi managed --include=files` を実行し、[配置条件](targets.md)と照合する。アプリの検出だけで対象が増えるため、再初期化は不要。新しい設定の[差分と適用予定を確認し、対象を指定して適用する](editing.md#管理元を編集する)。

## Ubuntu と WSL2

標準構成と apt の導入例は [初回のパッケージ導入](setup/02-packages.md#ubuntu-と-wsl2)を参照する。WSL2 側の変更は Ubuntu 内で行う。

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
