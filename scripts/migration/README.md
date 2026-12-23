# chezmoi 移行用の保存・検証・復旧

Mac は Bash、Windows は PowerShell から共通処理を呼ぶ。Git と Python 3.10 以上（Mac は python3、Windows は python）が必要。対象アプリを終了してから実行する。通常の chezmoi apply では実行しない。

## Mac

リポジトリ直下で実行する。全体は移行開始時に、各アプリは切り替え直前に保存する。実行ごとに UTC の世代名が出力される。

```sh
scripts/migration/mac/backup.sh --app all
scripts/migration/mac/backup.sh --app starship
```

世代名を指定する。全体の世代から1アプリだけ選ぶこともできる。対象名は `backup.sh --help` で確認する。

```sh
generation='保存時に表示された世代名'
scripts/migration/mac/verify.sh --generation "$generation" --app starship
scripts/migration/mac/verify.sh --generation "$generation" --app starship --live
scripts/migration/mac/restore.sh --generation "$generation" --app starship --dry-run
```

通常の verify はバックアップ内の内容を検証する。保存直後と復旧後は --live で実環境とも照合する。移行後は有効な1アプリに限り --applied を使い、保存時の Git 追跡外ファイルの内容・権限と chezmoi verify の結果を確認する。アプリの表示や操作は別途確認する。

## 復旧

WezTerm は移行時に追加したファイルを確認し、復旧時の dry-run と本実行の両方に
`--created .config/wezterm/platform.lua` を指定する。現在のディレクトリは世代内に退避する。
未確認の追加ファイルがほかにある場合は復旧を停止する。

1. 対象への適用を止め、世代と対象を確認する。全体復旧では先にこの migration ディレクトリを作業ツリー外にコピーし、旧構成を復元する。コピーからの実行時は --repo で元のリポジトリルートを指定する。
2. dry-run の退避先と復元内容を確認する。元々なかったパスは、自分が移行で作ったと確認できた場合だけ --created .vimrc のようにホーム相対で指定する。ディレクトリ全体の新規退避は tmux.conf だけを含む .config/tmux または空の同ディレクトリに限定する。その他は内容を確認して別途退避する。
3. 競合がある場合は止めて内容を比較する。移行後の追加ファイルや変更済みのリンク先は個別に保存する。対象と世代を変えずに --dry-run を外すと復旧する。現在の配置は保存世代の restore-日時/ に移動する。途中で失敗した場合も退避先を確認し、未復元の箇所を個別に確認する。処理は一括で巻き戻されない。
4. --live とアプリの動作で復元結果を確認する。再適用時に chezmoi が変更を検出したら差分を確認する。安定稼働後、不要な世代のみ手動削除する。

保存場所はホームの .dotfiles-backups/chezmoi-migration/ 配下。manifest.json がない世代は未完了。元の端末・ホーム・リポジトリで使う。任意のリンクを追跡しないよう、登録された旧リンク先だけを許可する。入れ子のリンク、特殊ファイル、想定外のリンク先は処理を停止する。検証対象はファイル内容、種別、モード、リンク参照先。ACL や拡張属性の完全な復元は保証しない。iTerm2 の個別エクスポートは別作業。

## Windows（実機確認待ち）

### 配置先の確認

普段使う WezTerm の PowerShell 7.2 以上で、リポジトリ直下から次を実行する。旧リンクの照合にはスクリプトの配置場所を使う。

```powershell
./scripts/migration/windows/inspect.ps1
```

設定ファイルを変更せず、検出したコマンドと設定パスの候補、種類、リンク先を JSON で画面に表示する。共有時はユーザー名などを伏せてよい。設定内容やプロファイル本文の共有は不要。

- PowerShell は普段使うホストの `$PROFILE` を確認する。Starship は `STARSHIP_CONFIG` とプロファイルの初期化処理を照合する。
- WezTerm は `WEZTERM_CONFIG_FILE` と起動オプションを確認する。ディレクトリリンクの場合、リポジトリの `windows/wezterm` へ直接向くシンボリックリンクだけモジュールを調べる。管理外ファイルは別途確認する。
- Neovim は普段の環境で `:echo stdpath('config')`、Yazi は `YAZI_CONFIG_HOME` や実際の設定読み込み先と照合する。リポジトリ内の旧リンク `windows/nvim` と `windows/yazi` は保存対象に指定しない。削除前にリンク種別、参照先、利用状況を確認する。
- AutoHotkey と StrokesPlus は Git 管理のみ。配置・バックアップの対象に含めない。
- PATH 外のアプリや Scoop の別の導入先は手動で照合する。候補が複数ある場合や読み込み先が不明な場合は配置を保留する。

### バックアップ

確認結果の JSON はそのまま `--targets` には使えない。

実機で確認した対象だけを `$HOME/migration-targets.json` にホーム相対パスで記入する。例えば次の3件が確認できた場合は以下のようにする。

```json
{
  "starship": ".config/starship.toml",
  "wezterm": ".config/wezterm",
  "powershell": "Documents/PowerShell/Microsoft.PowerShell_profile.ps1"
}
```

単独の定義でもよい。`--app all` は記載した対象だけを保存する。空の一覧、未知のキー、未定義の対象の指定、重複、絶対パス、親ディレクトリ参照は拒否する。未確認のアプリに仮パスを割り当てない。

実機で確認後に `nvim`（末尾が nvim）と `yazi`（末尾が yazi または yazi/config）を追加できる。どちらも通常ディレクトリまたは未配置のみ対応する。これらの既存ファイルは `--applied` で全て管理外として保護する。設定の上書きや未配置ディレクトリの一括撤去は個別に確認する。

```powershell
$targets = Join-Path $HOME 'migration-targets.json'
./scripts/migration/windows/backup.ps1 --targets $targets --app all
$generation = '保存時に表示された世代名'
$saved = Join-Path $HOME ".dotfiles-backups/chezmoi-migration/$generation/targets.json"
./scripts/migration/windows/verify.ps1 --targets $saved --app all --generation $generation --live
./scripts/migration/windows/restore.ps1 --targets $saved --app all --generation $generation --dry-run
```

各世代に保存時の定義を `targets.json` として残す。一覧を変更した後も旧世代の検証・復旧にはその世代の定義を使う。単独保存では各操作の `--app` に同じアプリ名を指定する。WezTerm の復旧で移行時に追加した platform.lua を退避する場合は、対象を確認し、予行演習と本実行の両方で `--created .config/wezterm/platform.lua` を指定する。

Windows では実データの切り替え前に `python -B scripts/migration/test_migration.py WindowsRecoveryTest -b` で一時環境のリンク作成・復旧を検証する。保存先のアクセス権も実機で確認する。Mac の全テストは `python3 -B scripts/migration/test_migration.py -b` で実行する。
