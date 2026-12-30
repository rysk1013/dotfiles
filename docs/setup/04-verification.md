# 04. 初回の動作確認

[01. 基本環境](01-environment.md) → [02. パッケージの導入](02-packages.md) → [03. chezmoi の適用](03-chezmoi.md) → **04. 初回の動作確認**

[03. chezmoi の適用](03-chezmoi.md)で配置した範囲だけを確認する。

## シェルとアプリの確認

元の端末は開いたまま、新しい端末を起動する。起動エラーがあれば、元の端末から[退避した設定を確認する](../recovery.md)。未導入のアプリは省略する。

| 環境 | 確認する操作 | 期待する結果 |
|---|---|---|
| Mac | 新しい Zsh で `command -v brew` を実行する。mise を使う場合は [Node.js を確認する](../mise.md#バージョンを確認する) | Homebrew と利用するランタイムが見つかる |
| Windows | 新しい PowerShell 7 で `$PROFILE` と `Get-Alias vim` を確認する | [想定したプロファイル](../targets.md#powershell-7)が読み込まれ、Neovim 導入時は vim が nvim を指す |
| Ubuntu・WSL2 | 対話 Bash で `echo "$EDITOR $VISUAL"` と `alias vim` を実行する | `nvim nvim` が表示され、vim が nvim を指す |
| WSL2 | Ubuntu で `command -v nvim`、Windows 側でも導入した場合は PowerShell で `Get-Command nvim` を実行する | それぞれの OS に導入した実行ファイルを参照する |

追加したアプリは[アプリ別の確認表](../verification.md#変更したアプリの手動確認)から該当する操作を試す。Ubuntu・WSL2 の tmux やクリップボードは [Linux 側の確認手順](../verification.md#ubuntu-と-wsl2-の確認)も参照する。

### ランタイムと PATH

工程 02 で開発ツールを導入した場合は、設定適用後に開いたシェルで確認する。一時的に有効化した mise や PATH が新しいシェルでも使えるかを調べる。

```sh
chezmoi --version
node --version
npm --version
go version
```

Python は Mac・Ubuntu・WSL2 では `python3 --version`、Windows では `python --version` を実行する。導入直後と結果が変わった場合は、Mac・Ubuntu・WSL2 は `type -a node`、Windows は `Get-Command node -All` のように対象コマンドの参照先を比較する。

## 完了チェック

- [ ] 配置したアプリを新しい端末で起動でき、意図した設定が有効になっている。
- [ ] アプリを終了し、適用した範囲で再度検証した。全体を適用した場合は `chezmoi verify` と `chezmoi status` を使う。
- [ ] 起動後の差分があれば内容を確認し、必要な変更を保全した。判断できない差分は上書きせず、[アプリが設定を書き換えたとき](../editing.md#アプリが設定を書き換えたとき)を参照する。

確認が終われば初回セットアップは完了。以降は [設定の編集](../editing.md) と [パッケージ管理](../packages.md)を参照する。

---

← [03. chezmoi の適用](03-chezmoi.md) ｜ [セットアップ目次](README.md) ｜ [README →](../../README.md)
