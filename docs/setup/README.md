# 初回セットアップ

新しい端末では **01 → 02 → 03 → 04** の順に進む。すでに終えた作業は飛ばしてよい。Windows と WSL2 は別々のホームで設定する。

| 手順 | ここで行うこと | 次へ進む目安 |
|---|---|---|
| [01. 基本環境](01-environment.md) | パッケージマネージャーと Git を用意し、dotfiles を取得 | 管理元の 3 ファイルを確認できる |
| [02. パッケージの導入](02-packages.md) | chezmoi と必要なアプリを導入 | `chezmoi --version` が成功し、必要なツールがそろう |
| [03. chezmoi の適用](03-chezmoi.md) | 初期化し、差分確認・退避後に選んだ範囲を適用 | 適用した範囲で `chezmoi verify` が成功する |
| [04. 初回の動作確認](04-verification.md) | 配置したアプリを起動し、設定の読み込みを確認 | 再起動後も設定が有効で、意図しない差分がない |

工程 02 は Mac では Brewfile、Windows では scoopfile.json からの一括導入を標準とする。Ubuntu・WSL2 では apt と Linux 用の公式配布版を使う。chezmoi は導入済みのアプリを検出して設定を配置する。

## 利用開始後

[パッケージの管理](../packages.md) · [設定の編集](../editing.md) · [変更後の検証](../verification.md) · [復旧](../recovery.md) · [Neovim のキーマップ](../nvim/keymaps.md)

[← リポジトリの README](../../README.md) ｜ [次へ → 01. 基本環境](01-environment.md)
