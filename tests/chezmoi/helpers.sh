support='private_Library/private_Application Support'
profile=Documents/PowerShell/Microsoft.PowerShell_profile.ps1
win_nvim=AppData/Local/nvim
win_yazi=AppData/Roaming/yazi/config
shared_files=(
  .config/starship.toml
  .config/wezterm/wezterm.lua
)

# Each test gets its own directory, shell variables and chezmoi state.
run_test() (
  mkdir "$tmp/$1"
  cd "$tmp/$1"
  base=$(pwd -P)
  mock_path="$base/bin"
  dest="$base/dest"
  source_dir="$base/repo/home"
  mkdir -p "$dest/Applications" repo/home bin
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_ATTR_NOSYSTEM=1
  git init -q repo
  "$1"
  echo "PASS: $1"
)

run_zsh_test() {
  if [[ -n $zsh_bin ]]; then
    run_test "$1"
    return
  fi
  echo "SKIP: $1 (zsh not installed)"
}

check_zsh_syntax() {
  if [[ -n $zsh_bin ]]; then
    "$zsh_bin" -n "$1"
  fi
}

setup_test() {
  cp "$root/.chezmoiroot" repo/
  # Fail before invoking chezmoi if the application probe cannot be isolated.
  grep -Fq '"/Applications"' "$root/home/.chezmoiignore"
  sed 's|"/Applications"|"./mock-apps"|g' "$root/home/.chezmoiignore" > repo/home/.chezmoiignore
  touch config.toml repo/home/unknown
}

fixture() {
  mkdir -p "$source_dir/$(dirname "$1")"
  cp "$root/home/$1" "$source_dir/$1"
}

fixture_tree() {
  # Git では追跡パスだけを選び、未ステージの編集を含む実ファイルをまとめてコピーする。
  if [[ -e "$root/.git" ]]; then
    git -C "$root/home" ls-files -z -- "$1/" > "$base/paths.z"
    if [[ -s "$base/paths.z" ]]; then
      tar -C "$root/home" -cf - --null -T "$base/paths.z" | tar -C "$source_dir" -xf -
      return
    fi
    # 追跡中のリポジトリで対象が空なら、管理外ファイルをコピーしない。
    git -C "$root" ls-files > "$base/index"
    if [[ -s "$base/index" ]]; then
      return
    fi
  fi

  # git archive の展開先では git init 直後でも展開内容を使う。
  mkdir -p "$source_dir/$1"
  cp -R "$root/home/$1/." "$source_dir/$1/"
}

fixture_starship() {
  fixture dot_config/starship.toml.tmpl
  fixture .chezmoitemplates/starship/common.toml
}

fixture_sheldon() {
  fixture dot_config/sheldon/plugins.toml
  fixture dot_config/zsh-abbr/user-abbreviations.tmpl
}

install_mock() {
  local tool
  for tool in "$@"; do
    ln -s /usr/bin/true "bin/$tool"
  done
}

remove_mock() {
  unlink "bin/$1"
}

cm() {
  env -i HOME="$dest" PATH="$mock_path" WSL_DISTRO_NAME="${wsl_distro:-}" "$chezmoi" \
    --config "$base/config.toml" --destination "$dest" \
    --cache "$base/cache" --persistent-state "$base/state" \
    --override-data "{\"chezmoi\":{\"os\":\"$system\"}}" "$@" </dev/null
}

initialize() {
  system=$1
  shift
  # init evaluates the OS before --override-data is available.
  sed "s/\.chezmoi\.os/\"$system\"/g" "$root/home/.chezmoi.toml.tmpl" > repo/home/.chezmoi.toml.tmpl
  cm --source "$base/repo" init --config-path "$base/config.toml" --force --promptDefaults "$@"
}

expect_managed() {
  LC_ALL=C sort > expected
  cm managed --include=files,symlinks | LC_ALL=C sort > actual
  diff -u expected actual
}

expect_files() {
  if (( $# )); then
    printf '%s\n' "$@" | expect_managed
  else
    expect_managed </dev/null
  fi
}

expected_tree() (
  cd "$source_dir/$1"
  find . -type f | sed "s|^\./|$2/|"
)

setup_common() {
  setup_test
  fixture_starship
  fixture dot_config/wezterm/wezterm.lua
  install_mock starship wezterm
}
