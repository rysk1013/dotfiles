# Mac で mise を使う

mise 本体は [Brewfile](../packages/mac/Brewfile) で導入し、[Zsh の起動時](../home/dot_zsh.d/10-eval.zsh)に有効にする。ツールの既定バージョンは端末ごとに選ぶ。`~/.config/mise/config.toml` は Git と chezmoi の管理対象外。

## Node.js の初期設定

mise が未導入なら `brew install mise` を実行する。[dotfiles の適用](../README.md#03-mac-の設定を適用する)後に新しい Zsh を開き、プロジェクト固有の設定が影響しないようホームで作業する。

次の例では端末の既定を Node.js 26 系に設定する。npm は Node.js 同梱版を使う。

```sh
cd "$HOME"
mise use -g node@26
```

プロジェクトの `.nvmrc` や `.node-version` から Node.js のバージョンを読み込むには、端末ごとに次を一度実行する。

```sh
mise settings add idiomatic_version_file_enable_tools node
```

## バージョンを確認する

ホームとプロジェクトのディレクトリで次を実行し、選択されたバージョンと実際に起動するコマンドを確認する。

```sh
mise ls --current
type -a node npm
node -v
npm -v
```

`mise ls --current` にはバージョンの指定元も表示される。意図したバージョンに `(missing)` が付いていたら、対象を指定してインストールする。例えば `mise install node@24` は端末の既定値を変えずに 24 系を追加する。

## バージョンを変更する

| 目的 | コマンド例 |
|---|---|
| 端末の既定を 24 系に変更する | `mise use -g node@24` |
| そのコマンドだけ 24 系で実行する | `mise exec node@24 -- node -v` |
| インストール済みのバージョンを一覧にする | `mise ls node` |

Zsh の初期化を読み込まないスクリプトでは、`mise` が PATH にあれば `mise exec -- node script.js` で現在のディレクトリに対応する Node.js を使える。
