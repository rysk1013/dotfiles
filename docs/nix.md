# Mac で Nix を使う

普段の Zsh では Homebrew を優先し、必要なときだけ Nix でツールや開発環境を起動する。Nix 本体は別途用意する。未導入の Mac と Windows では Nix の設定は不要。

## 初回の設定

[README の設定の適用](../README.md#03-mac-の設定を適用する)を済ませ、新しい Zsh で確認する。

```sh
type -a nix brew
nix --version
chezmoi managed --include=files | grep -Fx '.config/nix/nix.conf'
```

[00-path.zsh](../home/dot_zsh.d/00-path.zsh) は、読み取り可能な場合だけ `/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh` を読み込む。`nix` が見つからない場合は、このファイルの有無と `chezmoi diff ~/.zsh.d/00-path.zsh` を確認する。

[配置条件](../home/.chezmoiignore)は、chezmoi を実行した時点の PATH で `nix` を検出する。最初の適用で Zsh の設定だけが反映された場合は、新しい Zsh から次の手順で Nix の設定を追加する。

```sh
chezmoi apply -nv ~/.config/nix
```

初回は親の `~/.config` が存在することを確認する。なければ `mkdir -p ~/.config` で作成する。既存の `nix.conf` がある場合は差分を確認し、端末固有の設定を退避してから適用する。認証情報は Git に含めない。

```sh
chezmoi apply ~/.config/nix
chezmoi verify ~/.config/nix
nix config show experimental-features
nix store info
```

[nix.conf](../home/dot_config/nix/nix.conf) は `nix-command` と `flakes` を追加する。出力に両方が含まれ、ストアに接続できれば設定は完了。

## コマンドを一度だけ実行する

```sh
nix shell nixpkgs#hello -c hello
```

`Hello, world!` と表示され、元のシェルに戻る。取得したパッケージは Nix Store に残るが、ユーザープロファイルには登録されない。

## プロジェクトごとに開発環境を管理する

`nix develop` を使うと、プロジェクトで必要なツールをそろえたシェルを起動できる。`exit` で終了すると、普段の Zsh に戻る。

ここでは Apple Silicon の Mac で jq と SQLite を使う。普段は Homebrew の jq と macOS 付属の SQLite を使っている場合、コマンドの参照先は次のように切り替わる。

| コマンド | 起動前 | 開発環境内 | 終了後 |
|---|---|---|---|
| `jq` | Homebrew | Nix | Homebrew |
| `sqlite3` | macOS | Nix | macOS |

### 1. ファイル構成を確認する

プロジェクトで共有するファイルは次の2つ。最初に自分で作るのは `flake.nix` だけ。

```text
nix-test/
├── flake.nix
└── flake.lock
```

| ファイル | 役割 | 作成方法 |
|---|---|---|
| `flake.nix` | 対象の Mac と、使いたいツールを定義する | 手動 |
| `flake.lock` | ツールの取得元である Nixpkgs などのリビジョンを固定する | 初回起動時に自動生成 |

すでに両ファイルがあるプロジェクトでは「7. 別の環境で再現する」から始める。

### 2. 検証用のプロジェクトを作成する

dotfiles の外に空のディレクトリを作り、普段のコマンドの参照先を確認する。

```sh
mkdir -p ~/Workspace/nix-test
cd ~/Workspace/nix-test
command -v jq
command -v sqlite3
```

未導入のツールはここでパスが表示されなくてもよい。

### 3. 開発環境を定義する

次の内容を `flake.nix` として保存する。

```nix
{
  description = "Development environment";

  # パッケージの取得元
  inputs.nixpkgs.url = "nixpkgs";

  outputs = { nixpkgs, ... }:
    let
      # Apple Silicon の Mac
      system = "aarch64-darwin";
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      devShells.${system}.default = pkgs.mkShellNoCC {
        # 開発環境で使用するツール
        packages = [
          pkgs.jq
          pkgs.sqlite
        ];
      };
    };
}
```

| 設定項目 | 説明 |
|---|---|
| `description` | 開発環境の説明 |
| `inputs.nixpkgs.url` | パッケージの取得元 |
| `system` | 対象の CPU と OS。`nix config show system` で確認できる |
| `devShells` | 開発環境の定義。`default` は引数なしの `nix develop` が選ぶ環境 |
| `mkShellNoCC` | コンパイラを含まない開発環境を作る関数 |
| `packages` | 開発環境で使うパッケージの一覧 |

例えば検索ツールの ripgrep も使いたい場合は、`packages` を次のように書き換える。すでに開発環境を起動している場合は、いったん終了してから起動し直す。

```nix
packages = [
  pkgs.jq
  pkgs.sqlite
  pkgs.ripgrep
];
```

### 4. 開発環境を起動する

`flake.nix` を保存したディレクトリで実行する。

```sh
nix develop
```

初回は Nix が依存先を決めて `flake.lock` を生成する。必要なパッケージの取得に数分かかることがある。次回からは同じロックファイルを参照する。

```mermaid
flowchart TD
    A[通常の Zsh] -->|nix develop| B[flake.nix を読み込む]
    B --> C[flake.lock を生成または参照]
    C --> D[必要なパッケージを取得]
    D --> E[開発用のシェルで作業]
    E -->|exit| A
```

### 5. 開発環境を確認する

起動したシェルで次を実行する。

```sh
command -v jq
command -v sqlite3
jq --version
sqlite3 --version
```

両方のパスが `/nix/store/` で始まれば、Nix のツールが選ばれている。次は出力例。バージョンは初回に生成した `flake.lock` によって変わる。

```text
/nix/store/xxxxx-jq-1.8.2-bin/bin/jq
/nix/store/xxxxx-sqlite-3.54.1-bin/bin/sqlite3
```

SQLite で 6 × 7 を計算し、JSON 形式の結果を jq で確認する。`true` と表示されれば成功。

```sh
sqlite3 -json :memory: 'select 6*7 as answer;' | jq -e '.[0].answer == 42'
```

### 6. 開発環境を終了する

```sh
exit
```

元の Zsh で参照先を確認し、手順 2 の結果と比較する。

```sh
command -v jq
command -v sqlite3
```

取得したパッケージは Nix Store に残り、次回の起動時に再利用できる。chezmoi の配置対象は、開発用のツールが PATH に入っていない通常の Zsh で確認する。

### 7. 別の環境で再現する

`flake.nix` と `flake.lock` を一緒にプロジェクトの Git で管理する。別の Apple Silicon Mac にも Nix を用意して初回の設定を済ませ、プロジェクトを clone する。同じ Mac で試す場合は、両ファイルだけを別の空ディレクトリにコピーする。

```mermaid
flowchart LR
    A[Mac A で環境を定義] --> B[Git で flake.nix と flake.lock を共有]
    B --> C[Mac B で nix develop]
    B --> D[Mac C で nix develop]
```

両ファイルがあるディレクトリで次を実行する。ロックファイルの更新が必要な場合はエラーになるため、共有した内容のまま起動できるか確認できる。

```sh
nix develop --no-update-lock-file
```

手順 5 のコマンドでパスとバージョンを比較し、確認後は `exit` で終了する。

### 8. パッケージを更新する

依存先を更新するときだけ、プロジェクトのディレクトリで次を実行する。

```sh
nix flake update
nix develop
```

手順 5 で動作を確認してから `exit` で終了する。`git diff -- flake.lock` で変更内容を確認し、更新した `flake.lock` をプロジェクトにコミットする。

### よく使うコマンド

| コマンド | 用途 |
|---|---|
| `nix develop` | 開発環境を起動する |
| `exit` | 開発環境を終了する |
| `nix flake show` | 定義されている環境を確認する |
| `nix develop --no-update-lock-file` | ロックファイルを更新せずに開発環境を起動する |
| `nix flake update` | 依存先を更新する |
