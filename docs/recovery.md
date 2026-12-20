# Mac の設定を復旧する

まず対象アプリの書き込みと chezmoi の適用を止める。現在の変更を残す必要があれば、復旧先とは別の場所に退避する。

| 状況 | 戻すもの |
|---|---|
| 管理元の編集を取り消したい | Git で対象ファイルの変更を確認し、必要な部分を戻して [再適用](editing.md) する |
| 旧リンクや端末固有の内容まで戻したい | 以下の手順で移行直前の保存世代を使う |
| iTerm2 の既定の選択や旧 Default を戻したい | [個別プロファイルの復旧](../optional/mac/iterm2/README.md) を使う |

## 1. 退避内容を確認する

`~/.dotfiles-backups/chezmoi-migration/` から対象の保存世代を選ぶ。`manifest.json` がない世代は未完了。保存時と同じ端末、ホーム、リポジトリの場所で実行する。全体保存から1アプリだけを選ぶこともできる。

以下は Starship の例。`generation` には保存時に出力されたディレクトリ名を指定する。

```sh
app=starship
generation='保存世代名'
tools="$PWD/scripts/migration/mac"
"$tools/verify.sh" --app "$app" --generation "$generation"
"$tools/restore.sh" --app "$app" --generation "$generation" --dry-run
```

通常の `verify.sh` は保存内容を検証する。`--live` は保存直後または復旧後に実環境と照合するときに使う。

## 2. 競合と追加ファイルを確認する

復旧予定の退避先、リンク先、復元対象を確認する。旧リンクの参照先が変更済みの場合や新しいファイルがある場合は、内容を比較して別途退避する。

移行で新規作成したことを確認できる場合だけ、`restore.sh` の予行演習と本実行の両方に `--created` を付ける。パスはホームからの相対指定。

| 対象 | 指定例 | 適用できる場合 |
|---|---|---|
| `wezterm` | `--created .config/wezterm/platform.lua` | 保存時になかった OS 別設定を移行で追加した |
| `tmux` | `--created .config/tmux` | 保存時は未配置で、現在は空または `tmux.conf` のみ |
| `vim` | `--created .vimrc` | 保存時は未配置で、移行時に作成した |

## 3. 復旧して確認する

予行演習で問題がなければ、同じ引数から `--dry-run` だけを外す。次は追加指定が不要な Starship の例。

```sh
"$tools/restore.sh" --app "$app" --generation "$generation" &&
  "$tools/verify.sh" --app "$app" --generation "$generation" --live
```

置き換える現在の設定は保存世代内の `restore-日時/` に退避される。復旧後はアプリで動作を確認し、旧リンクを再び切り替えるまで対象への適用を止める。途中で失敗した場合は一括で巻き戻らないため、退避先と復旧済みのパスを確認する。

## 全体を戻す場合

1. 作業中の変更と現在の設定を保全し、`scripts/migration/` 一式を作業ツリー外にコピーする。
2. `pre-chezmoi` を基準に同じリポジトリの元の場所へ旧構成を戻す。Git のタグだけではローカル固有のファイルやリンクは戻らない。
3. コピーしたツールに `--repo` で元のリポジトリの絶対パスを渡し、移行開始時の全体世代と `--app all` を使う。上記の検証、予行演習、本実行、実環境との照合の順に進める。

[移行ツールの仕様](../scripts/migration/README.md) も確認する。保存対象はファイルの内容、種類、モード、リンク参照先。ACL や拡張属性の完全な復元は保証しない。
