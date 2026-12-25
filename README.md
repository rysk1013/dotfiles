# dotfiles

Mac と Windows の設定は [home/](home/) を管理元として chezmoi で配置する。Windows で既存の PowerShell プロファイルがある場合は、[端末固有設定の分離](docs/targets.md#windows)を済ませるまで一括適用しない。

## Mac の初回セットアップ

既存の設定や旧 dotfiles へのリンクがある場合は、先に [既存端末の移行手順](docs/migration.md) に沿って対象を退避する。

1. Git と Homebrew を用意し、`brew install chezmoi` で chezmoi を導入する。
2. リポジトリを手動で clone する。既に clone 済みならその作業ツリーを使う。
3. リポジトリ直下で次を実行する。`.chezmoiroot` が管理元を `home/` に切り替える。

```sh
chezmoi init --source "$PWD"
chezmoi source-path
chezmoi managed
chezmoi diff
```

Bash・Vim・LazyVim の質問は必要な項目だけ有効にする。既定はすべて無効。後から変更する場合は `chezmoi edit-config` で `[data]` の `useBash`、`useVim`、`useLazyVim` を編集する。無効にしても配置済みのファイルは残る。

対象と差分を確認してから適用する。対象を限定するときは各コマンドに同じ配置先を渡す。

```sh
chezmoi apply
chezmoi verify
```

## Windows の初回セットアップ

### 1. PowerShell 7 で準備する

Git と Scoop を用意し、普段使う PowerShell 7（`pwsh.exe`）で実行する。chezmoi が導入済みならこの操作は省略する。

```powershell
scoop install chezmoi
```

既に clone 済みなら、そのリポジトリの直下に移動して次の節へ進む。新規の場合は次の例で `$HOME/Workspace/dotfiles` に取得する。移行ブランチのマージ前に試す場合は、clone 後に `git switch migration/chezmoi` を実行する。

```powershell
$repo = Join-Path $HOME 'Workspace/dotfiles'
git clone https://github.com/rysk1013/dotfiles.git "$repo"
Set-Location -LiteralPath $repo
```

### 2. 管理元と配置先を確認する

リポジトリ直下に `.chezmoiroot` と `home/` があることを確認する。未初期化の場合だけ次を実行する。既に別の管理元を使っている場合は、既存の設定を上書きせずに作業を止める。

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

**既存の設定がある場合は、一括適用の前に確認する。** `$PROFILE` やアプリの読み込み先が表と異なる場合、旧リンクが残っている場合は、[配置先と切り替え手順](docs/targets.md#windows)を確認する。既存の PowerShell プロファイルを初めて移行するときは、元のファイルを `.bak` に保存し、端末固有の設定を同じフォルダの `local.ps1` に分離する。既存の `.bak` と `local.ps1` は上書きしない。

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
- [旧構成からの移行と Git での比較](docs/migration.md)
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

Scoop の管理対象は [packages.txt](packages/windows/packages.txt) で指定する。リポジトリ直下から PowerShell で一覧を更新する場合は次を実行する。

```powershell
./packages/windows/export.ps1
git diff -- packages/windows/scoopfile.json
```

スクリプトは導入済みのアプリから一覧にあるものを選び、`scoopfile.json` を上書きする。パッケージの導入は手動で行う。
