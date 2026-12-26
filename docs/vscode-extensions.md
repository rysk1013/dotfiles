# VS Code の拡張機能

拡張機能は chezmoi の適用とは別に手動で導入する。リポジトリ直下で第1引数に通常版（`stable`）または Insiders（`insiders`）、第2引数にカテゴリを指定する。次の例から目的に合う行を選ぶ。

## Mac

```sh
./scripts/vscode/install.sh stable base
./scripts/vscode/install.sh insiders all
```

## Windows（PowerShell 7）

```powershell
& './scripts/vscode/install.ps1' stable base
& './scripts/vscode/install.ps1' insiders all
```

## カテゴリ

| カテゴリ | 導入する一覧 |
|---|---|
| `base` | [基本](../scripts/vscode/extensions/base.txt) と、Insiders の場合のみ [追加分](../scripts/vscode/extensions/insiders.txt) |
| `html_css_js` | [HTML・CSS・JavaScript](../scripts/vscode/extensions/html_css_js.txt) |
| `php_laravel` | [PHP・Laravel](../scripts/vscode/extensions/php_laravel.txt) |
| `all` | 選択した製品の全カテゴリ |

## 実行時の動作

引数なしで使い方を表示する。`code` または `code-insiders` を PATH、製品ごとの標準インストール先の順に探す。CLI に `--force` を渡す場合のみ、末尾に Mac では `--force`、Windows では `-Force` を付ける。導入に失敗した場合は残りを処理し、最後に失敗した ID を表示して異常終了する。

## 一覧の編集

[拡張機能一覧](../scripts/vscode/extensions/)は両 OS で共有する。1行に1つの拡張機能 ID を記載する。空行と `#` で始まるコメント行は読み飛ばす。一覧から削除してもインストール済みの拡張機能は残る。
