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

## 運用ガイド

- [配置先とアプリの検出条件](docs/targets.md)
- [日常の編集、アプリによる変更の取り込み、Git での共有](docs/editing.md)
- [配置ルールの自動テストとアプリの動作確認](docs/verification.md)
- [旧構成からの移行と Git での比較](docs/migration.md)
- [設定とシンボリックリンクの復旧](docs/recovery.md)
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
