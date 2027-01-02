# 設定変更後の確認

## 配置ルールの自動テスト

Mac または Ubuntu で Git、chezmoi、Bash を用意し、リポジトリ直下で実行する。全項目を確認する場合は Zsh も用意する。

```sh
/bin/bash tests/chezmoi.sh
```

[テスト](../tests/chezmoi.sh) はテストごとに独立した一時ディレクトリに管理元、ホーム、設定、状態ファイルを作り、コマンドとアプリの有無を再現する。実際のホームには適用しない。終了コードが 0 で、以下の実行結果と一致することを確認する。失敗時はファイル名と行番号が表示される。ファイル一覧の比較に失敗した場合は、期待値との差分も表示される。

- Zsh ありなら全24件が `PASS` になる。
- Zsh なしなら21件が `PASS`、Starship の切り替え、Zsh の PATH、読み込み順の3件が `SKIP` になる。Zsh の構文検査も省略する。配置判定、短縮形の生成、改行の検査は引き続き実行する。

| 対象 | 自動で確認すること |
|---|---|
| テスト用のコピー | ディレクトリのコピーには Git 追跡中のファイルの未ステージの編集を反映し、未追跡・無視対象のファイルを含めない。新規ファイルは検証前にステージする |
| tmux | 未導入時の除外、導入後の配置、再適用時の管理外ファイル保持、削除後のローカル変更の保持 |
| Nix | Mac・Linux で `nix` を検出した場合だけ `nix.conf` を配置し、同じディレクトリの別ファイルや Windows への配置を除外する |
| Vim・LazyVim | 初期値、アプリとフラグの組み合わせ、再初期化での回答保持、無効化後のファイル保持、通常版 Neovim との分離 |
| Bash | Mac での自動検出、旧 useBash の無視、Windows での除外、一時ホームでの対話時の読み込み順、共通設定、履歴と既存フックの共存、PATH の維持、非対話時の読み飛ばしを確認する |
| Starship | Bash 用設定の配布条件、Nix の表示設定、言語と時計の並びが Zsh と一致すること、Bash から Zsh への設定の切り替え |
| iTerm2 | 未導入時の除外、アプリ検出、JSON の一致、管理外プロファイルとアプリ削除後の設定保持 |
| VS Code | 通常版と Insiders を個別に検出し、Insiders 内の `code` が PATH にあっても通常版の設定を誤って配置しない |
| PowerShell 7 | Windows で pwsh.exe がある場合だけ配置し、local.ps1、.bak、アンインストール後の設定を保持 |
| Windows の Neovim | 検出時の配置先、共通管理元との全ファイル比較、管理外の Lua と nvim-data の保持、アプリ削除後の設定保持 |
| Windows の Yazi | 配置条件、Windows 用のシェル、テーマを含む全ファイルの内容、管理外設定と state の保持、Mac との分離 |
| Windows 全体 | 5アプリを同時に検出した際の管理一覧、全体適用、verify、再適用時の差分とローカル設定の保持 |
| Linux・WSL | Bash と Neovim だけを検出した場合の配置・エディタ設定、CLI の有無、Vim・LazyVim の選択、Windows 用コマンドや GUI の除外、適用後の検証 |
| 既存端末 | 新しいフラグがない Mac・Windows でも配置一覧と Starship の出力が一致する |
| OS 分岐 | Mac と Windows の共通対象、Mac 専用設定の除外、Starship の表示位置、未対応 OS での除外 |
| Zsh | 一時ホームで `00-path.zsh` → `10-eval.zsh` → `20-alias.zsh` → その他の順に各設定を一度ずつ読み込み、zsh-abbr の有無で alias が切り替わること |
| シェルの改行 | `core.autocrlf=true` の Git アーカイブでも Bash・Zsh の設定、共通部品、シェルスクリプトに CR が混入せず、導入済みシェルの起動ファイルが構文検査に通る |
| Neovim の改行 | `lazy-lock.json` に Git 属性 `text eol=lf` が適用され、ファイルに CR が含まれないこと |

自動テストでは OS 判定とコマンドの有無を模擬する。WSL は `WSL_DISTRO_NAME` を設定する。実機での権限、アプリの起動、クリップボード連携は別途確認する。

### テストの構成とアーカイブでの確認

実行順と Zsh の有無によるスキップは `tests/chezmoi.sh` で管理する。[tests/chezmoi/](../tests/chezmoi/) の `helpers.sh` は共通関数、`deployment.sh` は配置条件、`shell.sh` はシェル、`macos.sh`・`windows.sh`・`linux.sh` は各 OS（WSL は Linux）、`line-endings.sh` は改行を検証する。各ファイルは入口から読み込む。

コミット済みの内容を確認する場合は、分割したスクリプトも含めて一時ディレクトリに展開する。追跡情報がない環境では展開したディレクトリをそのままコピーするため、毎回新しい展開先を使う。

```sh
(
  set -eu
  work=$(mktemp -d)
  trap 'rm -rf -- "$work"' EXIT
  git archive --output="$work/source.tar" HEAD
  tar -xf "$work/source.tar" -C "$work"
  /bin/bash "$work/tests/chezmoi.sh"
)
```

## Ubuntu と WSL2 の確認

Ubuntu と WSL2 の各検証用ホームで [初期化と適用](../README.md#03-ubuntu-の設定を適用する) を行う。初回適用前に次の点を確認する。

1. `chezmoi execute-template '{{ .isLinux }} {{ .isUnix }}'` の出力が `true true` になる。
2. `chezmoi managed --include=files` に導入済みの CLI の設定があり、`Library/`、`AppData/`、`Documents/PowerShell/`、`.config/wezterm/` が含まれない。
3. `chezmoi apply -nv` で上書き対象を確認し、[既存設定を退避する](recovery.md#ubuntu-と-wsl2-の初回適用)。

適用後は `chezmoi verify` が成功し、再度の `chezmoi apply -nv` で差分が出ないことを確認する。導入したアプリごとに次の操作を試す。

| 対象 | 確認内容 |
|---|---|
| Bash | `bash -i` で起動し、`echo "$EDITOR $VISUAL"` が `nvim nvim`、`alias vim` が `nvim` を指す。Starship 導入時は Electric Blue になる |
| Zsh（任意） | 未導入時は `.zshrc`、`.zsh.d/`、Sheldon、zsh-abbr が管理一覧にない。導入時は `zsh -i` が起動し、Starship 導入時は Tokyo Night になる |
| Neovim | `:echo stdpath("config")` が `~/.config/nvim` を指し、テーマとキーマップが有効になる |
| Yazi | ダーク時の Tokyo Night、`g` → `d` での移動、`!` でのシェル起動、テキストファイルを開く操作を確認する |
| tmux | `tmux -L dotfiles-check new` で検証用セッションを開き、ペイン分割とコピーを試す。終了時に各ペインで `exit` を実行する |

WSL2 では Windows の PowerShell からも Neovim と Yazi を起動し、[Windows の配置先](targets.md#windows) と下表の操作を確認する。WSL の Neovim で `"+yy`、tmux のコピーモードで `y` を使い、短いテスト文字列を Windows のエディタへ貼り付ける。結果と使用した端末・追加ツールを記録する。

## 変更したアプリの手動確認

1. [配置一覧](targets.md) と `chezmoi managed` を照合し、`chezmoi diff` と `chezmoi apply -nv` で適用予定を確認する。
2. 意図した変更だけを[対象を絞って適用](editing.md)し、該当する行を確認する。未導入のアプリは導入後に確認する。
3. アプリを再起動し、`chezmoi status` と `chezmoi verify` で再書き換えを確認する。差分があれば内容を確認してから取り込みを判断する。

| 対象 | 確認する操作と期待結果 |
|---|---|
| [Mac の Nix](nix.md) | 新しい Zsh で `nix config show experimental-features` に `nix-command` と `flakes` が含まれ、`nix store info` が成功する |
| Bash・Vim | Mac で Bash を検出した場合、または Vim を有効にした場合に `chezmoi source-path ~/.bashrc` または `chezmoi source-path ~/.vimrc` が該当する管理元を指し、起動時に設定が読み込まれる |
| Neovim の初回導入 | 新規の一時ホームでの初回起動と、同じホームでの再起動を比較する。各起動の終了値と対象機能の動作結果を個別に記録する |
| Mac の Neovim・LazyVim | 通常起動と `NVIM_APPNAME=lazy-vim nvim` で設定を区別する。プラグイン更新時は該当する lazy-lock.json だけを[取り込み](editing.md)、他方やローカルファイルに変更がないことを確認する |
| Windows の Neovim | stdpath("config") と配置先の一致、行番号、jj、テーマ、プラグインの起動エラー、lazy-lock.json の差分を確認する |
| Windows の Yazi | ダーク時の Tokyo Night、隠しファイル、g → d で dotfiles への移動、! で PowerShell 7 が開くことを確認する |
| Starship・WezTerm | Tokyo Night の配色、Mac の右側表示と Windows の余白、タブとペインの操作を確認する |
| PowerShell 7 | 新しい WezTerm で起動エラーがなく、導入済みの gcc、vim → nvim、Starship と local.ps1 の関数を確認する |
| iTerm2 | [dotfiles プロファイル](../optional/mac/iterm2/README.md) を選び、ウィンドウサイズ、フォント、履歴、配色と既存プロファイルの保持を確認する |
| Ghostty・Zed | アプリと CLI の検出、Ghostty の旧 config と Zed の keymap.json の保持、Zed の settings.json の権限 600、表示テーマを確認する |
| VS Code 両版 | CLI とアプリの検出、各 Code ディレクトリの権限 700、テーマとターミナル文字サイズを確認する。Mac の Insiders に Windows 専用パスがなく、phpcbf.onsave が残ることを確認する |
| Zsh・Sheldon | 新しいシェルで起動エラーがなく、ローカル設定、VISUAL、補完が有効になる。Zsh と Sheldon があり、plugins.toml で zsh-abbr が有効な場合だけ短縮定義が配置される。対話入力で `zshrc` と `zalias` がそれぞれの設定ファイルを開くコマンドに展開されることを確認する |

[カテゴリ番号付きの構成](editing.md#zsh-の設定を追加する)に移行する際は、`~/.zsh.d/` に旧名のファイルが残っていないか確認する。番号付きのファイルと対応する旧ファイルはローカルの変更を確認し、二重読み込みを避けるためディレクトリ外へ退避する。端末固有のファイルはそのまま残す。

新しい Zsh で `whence -w abbr` と `alias rm` を確認する。Sheldon の初期化後に `abbr` 関数があれば、`~/.zsh.d/20-alias.zsh` は alias を定義しない。関数がなければ `rm`、`rmi`、`rmd`、`la`、`ll`、`glo`、`glt` が使える。`nvim` があれば `vim` も使える。

どちらの環境でも `rm` は `rm -v` に展開され、毎回の削除確認は行わない。確認が必要な場合は `rmi`（`rm -iv`）を使う。
