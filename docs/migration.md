# 既存の Mac を chezmoi に移行する

設定がない新規端末では [初回セットアップ](../README.md) を使う。既存端末では旧リンクが参照するファイルを移動する前に、設定の実体を保存する。移行済みの端末では [日常の編集](editing.md) に進む。

## 1. 旧構成を保存する

移行用ツールには Git と Python 3.10 以上が必要。アプリの書き込みを止め、旧リポジトリを元の場所に保つ。`[ -L "$path" ]` や `readlink` で旧リンクを確認する。リンク切れや想定外の参照先があれば先に原因を調べる。

旧ブランチにツールがない場合は移行ブランチの `scripts/migration/` 一式を作業ツリー外へコピーし、その中の `mac/` から実行する。各コマンドに `--repo "$repo"` を指定し、`repo` には旧リポジトリの絶対パスを設定する。

```sh
repo="$PWD"
tools="$repo/scripts/migration/mac"  # 別に確保した場合はその mac ディレクトリを指定
all_generation=$("$tools/backup.sh" --repo "$repo" --app all) &&
  "$tools/verify.sh" --repo "$repo" --app all --generation "$all_generation" --live
printf '%s\n' "$all_generation"
```

検証に失敗した場合は切り替えを止める。全体の保存世代と、切り替え直前の各アプリの保存世代を端末ごとに控える。iTerm2 は [専用手順](../optional/mac/iterm2/README.md) で扱う。

## 2. アプリごとに切り替える

[配置先一覧](targets.md) の `--app` を使う。以下は Starship の例。旧リンクがまだ有効な間に直前の保存を行う。

```sh
app=starship
target="$HOME/.config/starship.toml"
generation=$("$tools/backup.sh" --repo "$repo" --app "$app") &&
  "$tools/verify.sh" --repo "$repo" --app "$app" --generation "$generation" --live
printf '%s\n' "$generation"
```

1. 保存を検証後、旧リポジトリを指すことが確認できたリンクだけを退避する。例えば Starship の場合は `readlink "$target"` の参照先が `mac/starship/starship.toml` であることを確認する。リンク先とローカル固有ファイルは残す。旧スクリプトでリンクを再作成しない。
2. 旧構成からブランチを切り替える場合は、切り替えで参照先が失われる全アプリの保存とリンクの退避を先に済ませる。
3. 移行版のリポジトリで [初期化](../README.md) まで進める。一括適用の前に `chezmoi managed` を確認する。未導入のアプリや無効な項目には配置しない。初回移行でフラグが無効な旧リンクも、退避後は未配置のままにする。
4. 対象が有効なら次の差分を確認する。ディレクトリリンクを外した場合は元の参照先にある管理外のファイルを個別に確認し、配置後に元の相対位置へ戻す。既存の通常ディレクトリ内にある管理外ファイルはそのまま残す。

```sh
chezmoi diff "$target"
chezmoi apply -n -v "$target"
```

## 3. 適用して照合する

```sh
chezmoi apply "$target"
```

管理外のファイルを戻したら、配置した内容と保存時のローカル固有ファイルを照合する。

```sh
"$tools/verify.sh" --repo "$repo" --app "$app" --generation "$generation" --applied
chezmoi apply -n -v "$target"
```

有効な1アプリずつ検証する。再適用に差分がないことと、アプリが設定を読み込むことを確認する。Zsh は新しいシェルで、Neovim は通常版と LazyVim を分けて確認する。問題があれば [復旧手順](recovery.md) に進む。

## Git で移行前と比較する

```sh
git diff --stat pre-chezmoi HEAD
git log --oneline pre-chezmoi..HEAD
git diff --find-renames pre-chezmoi HEAD -- mac/wezterm home/dot_config/wezterm
```

旧構成の `mac/` と `windows/` は移行前のタグで参照できる。移行ツール内の旧パスはリンク先の照合に使う。Windows の旧設定整理直前の状態は `git ls-tree -r c9a8727 -- windows/` で確認できる。

両 OS の検証後に `main` へマージし、マージ結果に `post-chezmoi` を付ける。タグ作成後は `git diff --stat pre-chezmoi post-chezmoi` で比較できる。
