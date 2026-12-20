# iTerm2 の Default プロファイル

`Default.json` は手動で取り込む。chezmoi の通常の適用には含まれない。次の操作はリポジトリ直下で行う。Swift が使える Mac が必要。

## 変更の確認と取り込み

iTerm2 を終了し、別のターミナルで実行する。

```sh
swift scripts/migration/mac/iterm2.swift --check optional/mac/iterm2/Default.json
```

表示された変更項目を確認し、取り込む場合だけ次を実行する。

```sh
swift scripts/migration/mac/iterm2.swift --apply optional/mac/iterm2/Default.json
```

同じ GUID を持つ既存の `Default` が1件の場合に限り更新する。プロファイルを新規作成したり、既定の選択を切り替えたりしない。カスタム設定フォルダを使用している場合は処理を停止する。

変更前のプロファイルは `~/.dotfiles-backups/iterm2/<保存ID>/Default.json` に保存する。出力された保存先を控えておく。差分がなければ保存も更新も行わない。起動後に対象のプロファイルを選び、表示とスクロールバックを確認する。

## 復旧

iTerm2 を終了し、対象の保存 ID を指定する。最初に差分を確認し、復旧するときだけ最後の行を実行する。

```sh
backup="$HOME/.dotfiles-backups/iterm2/<保存ID>/Default.json"
swift scripts/migration/mac/iterm2.swift --check "$backup"
swift scripts/migration/mac/iterm2.swift --apply "$backup"
```

復旧前の状態も別の保存 ID に退避する。書き込み後の検証で失敗した場合は、退避先と現在の設定を再確認してから操作する。

## フォント

このプロファイルは JetBrainsMono Nerd Font Mono を使用する。フォントの導入は別作業で、上記の操作から `font.sh` は実行しない。
