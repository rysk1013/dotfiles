# 設定変更後の確認

## 配置ルールの自動テスト

Mac で Git と chezmoi を用意し、リポジトリ直下で実行する。

```sh
/bin/bash tests/chezmoi.sh
```

[テスト](../tests/chezmoi.sh) はテストごとに独立した一時ディレクトリに管理元、ホーム、設定、状態ファイルを作り、コマンドとアプリの有無を再現する。実際のホームには適用しない。12個の PASS が表示され、終了コードが 0 なら成功。失敗時は該当行と、ファイル一覧の比較では期待値と実際の差分が表示される。

| 対象 | 自動で確認すること |
|---|---|
| tmux | 未導入時の除外、導入後の配置、再適用時の管理外ファイル保持、削除後のローカル変更の保持 |
| Nix | Mac で `nix` を検出した場合だけ `nix.conf` を配置し、同じディレクトリの別ファイルや Windows への配置を除外する |
| Bash・Vim・LazyVim | 初期値、アプリとフラグの組み合わせ、再初期化での回答保持、無効化後のファイル保持、通常版 Neovim との分離 |
| iTerm2 | 未導入時の除外、アプリ検出、JSON の一致、管理外プロファイルとアプリ削除後の設定保持 |
| VS Code | 通常版と Insiders を個別に検出し、Insiders 内の `code` が PATH にあっても通常版の設定を誤って配置しない |
| PowerShell 7 | Windows で pwsh.exe がある場合だけ配置し、local.ps1、.bak、アンインストール後の設定を保持 |
| Windows の Neovim | 検出時の配置先、共通管理元との全ファイル比較、管理外の Lua と nvim-data の保持、アプリ削除後の設定保持 |
| Windows の Yazi | 配置条件、Windows 用のシェル、テーマを含む全ファイルの内容、管理外設定と state の保持、Mac との分離 |
| Windows 全体 | 5アプリを同時に検出した際の管理一覧、全体適用、verify、再適用時の差分とローカル設定の保持 |
| OS 分岐 | Mac と Windows の共通対象、Mac 専用設定の除外、Starship の表示位置、未対応 OS での除外 |
| Zsh | 一時ホームで `path.zsh` を一度だけ先に読み込み、`eval.zsh` からコマンドを検出でき、他の設定も読み込めること |
| Neovim の改行 | `lazy-lock.json` に Git 属性 `text eol=lf` が適用され、ファイルに CR が含まれないこと |

Windows は Mac 上でテンプレートの OS 判定を模擬する。実際の配置先、権限、リンク、アプリの読み込みは Windows で別途確認する。

## 変更したアプリの手動確認

1. [配置一覧](targets.md) と `chezmoi managed` を照合し、`chezmoi diff` と `chezmoi apply -nv` で適用予定を確認する。
2. 意図した変更だけを[対象を絞って適用](editing.md)し、該当する行を確認する。未導入のアプリは導入後に確認する。
3. アプリを再起動し、`chezmoi status` と `chezmoi verify` で再書き換えを確認する。差分があれば内容を確認してから取り込みを判断する。

| 対象 | 確認する操作と期待結果 |
|---|---|
| [Mac の Nix](nix.md) | 新しい Zsh で `nix config show experimental-features` に `nix-command` と `flakes` が含まれ、`nix store info` が成功する |
| Bash・Vim | 有効時に `chezmoi source-path ~/.bashrc` または `chezmoi source-path ~/.vimrc` が該当する管理元を指し、起動時に設定が読み込まれる |
| Mac の Neovim・LazyVim | 通常起動と `NVIM_APPNAME=lazy-vim nvim` で設定を区別する。プラグイン更新時は該当する lazy-lock.json だけを[取り込み](editing.md)、他方やローカルファイルに変更がないことを確認する |
| Windows の Neovim | stdpath("config") と配置先の一致、行番号、jj、テーマ、プラグインの起動エラー、lazy-lock.json の差分を確認する |
| Windows の Yazi | ダーク時の Tokyo Night、隠しファイル、g → d で dotfiles への移動、! で PowerShell 7 が開くことを確認する |
| Starship・WezTerm | Tokyo Night の配色、Mac の右側表示と Windows の余白、タブとペインの操作を確認する |
| PowerShell 7 | 新しい WezTerm で起動エラーがなく、導入済みの gcc、vim → nvim、Starship と local.ps1 の関数を確認する |
| iTerm2 | [dotfiles プロファイル](../optional/mac/iterm2/README.md) を選び、ウィンドウサイズ、フォント、履歴、配色と既存プロファイルの保持を確認する |
| Ghostty・Zed | アプリと CLI の検出、Ghostty の旧 config と Zed の keymap.json の保持、Zed の settings.json の権限 600、表示テーマを確認する |
| VS Code 両版 | CLI とアプリの検出、各 Code ディレクトリの権限 700、テーマとターミナル文字サイズを確認する。Mac の Insiders に Windows 専用パスがなく、phpcbf.onsave が残ることを確認する |
| Zsh・Sheldon | 新しいシェルで起動エラーがなく、ローカル設定、VISUAL、zshrc エイリアスと補完が有効になる。zsh-abbr は Zsh と Sheldon があり、plugins.toml で有効な場合だけ配置される |
