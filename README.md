# dotfiles

Mac の設定は [home/](home/) を管理元として chezmoi で配置する。Windows は実機で配置先を確認するまで移行を保留している。

## Mac の初回セットアップ

既存の設定や旧 dotfiles へのリンクがある場合は、適用前に [保存・復旧手順](scripts/migration/README.md) を確認し、対象を退避する。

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
