# iTerm2 の dotfiles プロファイル

[Dynamic Profiles](https://iterm2.com/documentation-dynamic-profiles.html) を使う。Mac で iTerm2 を検出すると、chezmoi が [dotfiles.json](../../../home/private_Library/private_Application%20Support/iTerm2/DynamicProfiles/dotfiles.json) を配置する。通常プロファイルの Default と既定の選択はそのまま残る。既存プロファイルと GUID が重複すると読み込まれないため、管理元の専用 GUID を維持する。

## 適用と確認

初回は同じファイル名やプロファイル名、GUID が既に使われていないことを確認する。競合があれば適用を止める。フォントは JetBrainsMono Nerd Font Mono を別途用意する。`font.sh` は自動実行しない。

```sh
profile="$HOME/Library/Application Support/iTerm2/DynamicProfiles/dotfiles.json"
chezmoi diff "$profile"
chezmoi apply "$profile"
chezmoi verify "$profile"
```

1. iTerm2 の Profiles メニューから `dotfiles` を選び、新しいウィンドウを開く。
2. 70列×20行、フォントサイズ18、スクロールバック1,000行、選択と検索の配色を確認する。既存の Default も選べることを確認する。
3. 常用する場合だけ、変更前の既定プロファイル名を控え、Settings → Profiles で `dotfiles` を既定にする。新しいウィンドウで反映を確認する。

変更は管理元 JSON に加え、差分を確認して再適用する。アプリを削除しても配置済みの JSON は残る。

## 切り戻し

以前のプロファイルを既定に戻す。追加したプロファイルも外す場合は、上記の `profile` を設定し、次の操作で対象ファイルだけを退避する。

```sh
backup=$(mktemp -d "$HOME/iterm2-backup.XXXXXXXX") && mv -n "$profile" "$backup/"
```

管理対象のまま次の apply を実行すると、再配置するか確認を求められる場合がある。恒久的に外す場合は管理元の追加と配置条件も戻す。他の Dynamic Profiles と通常プロファイルが残っていることを確認する。

一時退避から戻す場合は、同じシェルで次を実行する。配置先に別のファイルがある場合は上書きせず、差分を確認する。

```sh
mv -n "$backup/dotfiles.json" "$profile"
chezmoi verify "$profile"
```

## 移行前の Default 自体を復元する場合

旧方式で更新した Default の復元に限り、移行用の Swift ツールを使う。通常の切り戻しには不要。iTerm2 を終了し、リポジトリ直下で保存 ID を指定する。差分を確認し、復元するときだけ最後の行を実行する。

```sh
backup="$HOME/.dotfiles-backups/iterm2/<保存ID>/Default.json"
swift scripts/migration/mac/iterm2.swift --check "$backup"
swift scripts/migration/mac/iterm2.swift --apply "$backup"
```
