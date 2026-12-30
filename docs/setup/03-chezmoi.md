# 03. chezmoi で設定を配置する

[01. 基本環境](01-environment.md) → [02. パッケージの導入](02-packages.md) → **03. chezmoi の適用** → [04. 初回の動作確認](04-verification.md)

[工程 02](02-packages.md#次に進む目安)で chezmoi と使うアプリを導入してから開始する。アプリのインストールは自動では行われない。

## 1. 設定ファイルの管理元を登録する

chezmoi の初期化では、[工程 01 で取得した dotfiles](01-environment.md#dotfiles-の取得) をこの端末で使うように登録する。この段階で作成されるのは chezmoi 自身の設定。シェルや Neovim の設定が書き換わるのは、手順 3 で `chezmoi apply` を実行したとき。

### dotfiles ディレクトリに移動する

取得した場所に合わせて次のどちらかを実行する。Windows と WSL2 ではそれぞれのホームで個別に作業する。

**Mac・Ubuntu・WSL2**

```sh
cd "$HOME/Workspace/dotfiles"
pwd
```

**Windows（PowerShell 7）**

```powershell
Set-Location -LiteralPath "$HOME/Workspace/dotfiles"
Get-Location
```

表示されたパスが取得した `dotfiles` ディレクトリを指すことを確認する。移動に失敗した場合はパスを修正してから進む。

```text
~/Workspace/dotfiles/   ← ここで初期化する（$PWD）
├── .chezmoiroot        ← 管理元のディレクトリ名「home」を指定
├── home/               ← 設定ファイルの管理元
│   ├── .chezmoi.toml.tmpl
│   ├── dot_zshrc
│   └── dot_config/
├── docs/
├── packages/
└── scripts/
```

`$PWD` は今いるディレクトリを表す。初期化では `dotfiles` を指定すると、chezmoi が [.chezmoiroot](../../.chezmoiroot) を読み、[home/](../../home/) を設定ファイルの管理元にする。`home/` には移動せず、そのまま次へ進む。

### 初期化が必要か確認する

全 OS 共通で次を実行する。`chezmoi` が見つからない場合は [工程 02 の個別導入](02-packages.md#必要なツールだけを導入する場合)に戻る。

```sh
chezmoi source-path
```

初期化前でも既定のパス（Mac では `~/.local/share/chezmoi` など）が表示される。取得した dotfiles の場所と[出力例](#初期化の結果を確認する)を照らし合わせて判断する。

| 表示と利用状況 | 次の操作 |
|---|---|
| 取得した `dotfiles/home` が表示される | 登録済み。初期化を省略して [手順 2](#2-設定ファイルの適用先を確認する)へ進む |
| 上記と異なり、この端末で初めて chezmoi を使う | [初期化を実行する](#初期化を実行する) |
| 別の場所が表示され、以前にも使ったことがある、または利用状況がわからない | 初期化を止め、表示された場所で既存の設定を管理していないか確認する |

### 初期化を実行する

```sh
chezmoi init --source "$PWD"
```

Mac・Ubuntu・WSL2 で [初期化時の質問](../../home/.chezmoi.toml.tmpl)が出たときは、通常版 Neovim だけを使うなら両方とも No を選ぶ。

| 質問 | Yes で追加されるもの |
|---|---|
| Enable Vim configuration | Vim 用の `~/.vimrc` |
| Enable LazyVim configuration | 通常版とは別の `~/.config/lazy-vim/` |

通常版は `nvim` が PATH 上にあれば自動で対象になる。選択は[後から変更できる](../editing.md#端末フラグを変更する)。

### 初期化の結果を確認する

```sh
chezmoi source-path
```

ユーザー名が `ryosuke` で、工程 01 の例どおりに取得した場合の出力例。

| 環境 | 設定ファイルの管理元 |
|---|---|
| Mac | `/Users/ryosuke/Workspace/dotfiles/home` |
| Windows | `C:\Users\ryosuke\Workspace\dotfiles\home` |
| Ubuntu・WSL2 | `/home/ryosuke/Workspace/dotfiles/home` |

最初に確認した作業ディレクトリの末尾に `home` が付いたパスなら成功。違う場合は適用せず、作業ディレクトリと `.chezmoiroot` の内容を確認する。

## 2. 設定ファイルの適用先を確認する

適用先はアプリが実際に読み込む場所。例えば Mac の Neovim では、管理元の `home/dot_config/nvim/init.lua` が `~/.config/nvim/init.lua` に配置される。次のコマンドで適用対象を一覧表示する。

```sh
chezmoi managed --include=files
```

[適用先の一覧](../targets.md)と照合する。対象や親ディレクトリに想定外のリンクがあれば、参照先を確認するまで適用しない。

## 3. 差分を確認して設定を適用する

対象を省略すると [配置条件](../targets.md)に合うすべての設定が対象になる。差分には個人情報が含まれる場合があるので、そのまま共有しない。

```sh
chezmoi --no-pager diff
chezmoi --no-pager apply -nv
```

- Mac・Ubuntu・WSL2 では既存のシェル設定を退避する。特に [Ubuntu の .bashrc](../recovery.md#ubuntu-と-wsl2-の初回適用) と、Nix を使う場合の `~/.config/nix/nix.conf` を確認する。
- Windows は [PowerShell 7 のプロファイル](../targets.md#powershell-7)を退避し、端末固有の設定を分離する。
- ほかのアプリも差分で変更されるファイルを個別に退避する。一部だけ適用する場合は[対象を指定する手順](../editing.md#管理元を編集する)を使う。

全対象の変更内容を確認した場合に実行する。

```sh
chezmoi apply
chezmoi verify
chezmoi status
```

`verify` が成功して `status` に差分がなければ、今の端末を残して新しいシェルを開く。[初回の動作確認](04-verification.md)に進む。

## 差分が残ったとき

再適用する前に対象のファイルを指定して `chezmoi diff <適用先のパス>` で確認する。変更したいファイルだけを[復旧する手順](../recovery.md#配置先を戻す)も参照する。退避した独自設定を戻す場合は、該当ファイルと退避版を比較して必要な内容だけを戻す。

---

← [02. パッケージの導入](02-packages.md) ｜ [セットアップ目次](README.md) ｜ [04. 初回の動作確認](04-verification.md) →
