#!/usr/bin/env bash
# Run the real deployment rules against a disposable home and a mock PATH.
set -Eeuo pipefail
trap 'echo "FAIL: line $LINENO: $BASH_COMMAND" >&2' ERR
root=$(cd "$(dirname "$0")/.." && pwd -P)
chezmoi=$(command -v chezmoi)
zsh_bin=$(type -P zsh || true)
tmp=$(mktemp -d /tmp/chezmoi-test.XXXXXXXX)
trap 'rm -rf -- "$tmp"' EXIT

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

setup_windows() {
  setup_common
  fixture "$profile"
  fixture_tree "$win_nvim"
  fixture_tree "$win_yazi"
  initialize windows
}

prepare_local_powershell() {
  local_ps="$dest/Documents/PowerShell/local.ps1"
  mkdir -p "$(dirname "$local_ps")"
  echo '# local settings' > "$local_ps"
  echo '# backup' > "$dest/$profile.bak"
}

# Deployment tests
test_cli_detection() {
  setup_test
  fixture dot_config/tmux/tmux.conf
  initialize darwin
  expect_files
  cm apply
  test ! -e "$dest/.config/tmux"
  install_mock tmux
  expect_files .config/tmux/tmux.conf
  cm apply
  local tmux_dir="$dest/.config/tmux"
  cmp "$source_dir/dot_config/tmux/tmux.conf" "$tmux_dir/tmux.conf"
  echo local > "$tmux_dir/local.conf"
  cm apply
  cm verify
  grep -qx local "$tmux_dir/local.conf"
  remove_mock tmux
  echo custom > "$tmux_dir/tmux.conf"
  expect_files
  cm apply
  grep -qx custom "$tmux_dir/tmux.conf"
}

test_nix_detection() {
  setup_test
  fixture dot_config/nix/nix.conf
  touch "$source_dir/dot_config/nix/other.conf"

  initialize windows
  expect_files
  install_mock nix
  expect_files
  cm apply
  test ! -e "$dest/.config/nix"

  remove_mock nix
  initialize darwin
  expect_files
  cm apply
  test ! -e "$dest/.config/nix"
  install_mock nix
  expect_files .config/nix/nix.conf
  cm apply
  cm verify
  cmp "$source_dir/dot_config/nix/nix.conf" "$dest/.config/nix/nix.conf"
  test ! -e "$dest/.config/nix/other.conf"
}

test_optional_flags() {
  local app target
  setup_test
  fixture dot_vimrc
  fixture dot_config/lazy-vim/init.lua
  fixture dot_config/nvim/lazy-lock.json
  for app in Vim LazyVim; do
    initialize darwin --prompt --promptBool "Enable $app configuration=true"
    expect_files
  done
  install_mock vim nvim
  local normal=.config/nvim/lazy-lock.json
  initialize darwin --prompt
  expect_files "$normal"
  for app in Vim LazyVim; do
    case "$app" in
      Vim) target=.vimrc ;;
      LazyVim) target=.config/lazy-vim/init.lua ;;
    esac
    initialize darwin --prompt --promptBool "Enable $app configuration=true"
    initialize darwin
    expect_files "$normal" "$target"
    cm apply
    cm verify
    initialize darwin --prompt
    expect_files "$normal"
    cm apply
    test -f "$dest/$target"
  done
}

test_bash_config() {
  local file shell
  setup_test
  fixture dot_bashrc
  fixture_tree dot_bash.d
  fixture_tree .chezmoitemplates/shell
  initialize darwin
  expect_files
  install_mock bash
  initialize windows
  expect_files
  initialize darwin
  local files=(.bashrc .bash.d/10-eval.bash .bash.d/20-alias.bash .bash.d/30-editor.bash
               .bash.d/30-options.bash .bash.d/40-fzf.bash .bash.d/40-yazi.bash)
  expect_files "${files[@]}"
  if grep -q useBash config.toml; then return 1; fi
  # Existing machines may still have the retired flag until the next init.
  echo 'useBash = false' >> config.toml
  expect_files "${files[@]}"
  initialize darwin
  if grep -q useBash config.toml; then return 1; fi
  cm apply
  cm verify
  for file in "$dest/.bashrc" "$dest"/.bash.d/*.bash "$source_dir"/.chezmoitemplates/shell/*; do
    /bin/bash -n "$file"
  done
  echo 'order+=a' > "$dest/.bash.d/00-test.bash"
  echo 'order+=b' > "$dest/.bash.d/90-local.bash"
  echo 'exit 1' > "$dest/.bash.d/ignored.sh"
  for shell in /bin/bash "${BASH}"; do
    env -i HOME="$dest" PATH="$mock_path" "$shell" -c '
      source "$HOME/.bashrc"
      [[ -z $order && -z $EDITOR && -z $PROMPT_COMMAND ]]
    '
    # Keep system-installed nvim and starship out of the fallback test.
    env -i HOME="$dest" PATH="$mock_path" "$shell" --noprofile --norc -ic '
        expected_path=$PATH
        PROMPT_COMMAND="echo existing"
        source "$HOME/.bashrc"
        [[ $order == ab && $PATH == "$expected_path" &&
           $EDITOR == nvim && $VISUAL == nvim && -n $FZF_DEFAULT_OPTS &&
           $HISTSIZE == 10000 && $HISTFILESIZE == 10000 &&
           ${PROMPT_COMMAND[*]} == *"echo existing"*"history -a"* ]] &&
        shopt -q histappend && declare -F y && alias ll && ! alias vim 2>/dev/null
      ' > /dev/null
  done
}

test_starship_templates() {
  local os name
  setup_test
  fixture_starship
  fixture dot_config/starship-bash.toml.tmpl
  for os in darwin windows linux; do
    initialize "$os"
    for name in starship starship-bash; do
      if [[ $os == windows && $name == starship-bash ]]; then continue; fi
      cm execute-template --file "$source_dir/dot_config/$name.toml.tmpl" > "$os-$name.toml"
      # Parse the rendered TOML with chezmoi, without requiring Starship.
      cp "$os-$name.toml" "$source_dir/rendered.toml"
      cm execute-template '{{ (include "rendered.toml" | fromToml).format }}' > prompt
      grep -Fq '$character' prompt
    done
  done
  diff -u darwin-starship.toml linux-starship.toml
  diff -u darwin-starship-bash.toml linux-starship-bash.toml
}

test_shell_starship() {
  local config=.config/starship-bash.toml
  setup_test
  fixture_starship
  fixture dot_config/starship-bash.toml.tmpl
  install_mock bash
  initialize darwin
  expect_files
  install_mock starship
  initialize windows
  expect_files .config/starship.toml
  remove_mock bash
  initialize darwin
  expect_files .config/starship.toml
  install_mock bash
  expect_files .config/starship.toml "$config"
  fixture dot_bash.d/10-eval.bash
  cm apply
  cm verify
  # Compare layout independently of the checkout's TOML line endings.
  sed $'s/\r$//' "$dest/$config" > bash.toml
  sed $'s/\r$//' "$dest/.config/starship.toml" > zsh.toml
  grep -F '$nix_shell' bash.toml >/dev/null
  # Bash uses a space fill before the same modules as Zsh's right prompt.
  sed -n '/^right_format =/,/^"""/p' zsh.toml | grep '^\$' > expected
  sed -n '/^\$fill/,/^\\n/p' bash.toml | grep '^\$' > actual
  { printf '%s\n' '$fill\'; cat expected; } | diff -u - actual
  grep -Fx 'symbol = " "' bash.toml >/dev/null
  grep -Fx 'palette = "electric_blue"' bash.toml >/dev/null
  grep -Fx '[palettes.electric_blue]' bash.toml >/dev/null
  grep -Fx 'palette = "tokyonight"' zsh.toml >/dev/null
  if grep -q '^right_format' bash.toml; then return 1; fi
  grep -q '^right_format' zsh.toml
  env -i HOME="$dest" PATH="$mock_path" STARSHIP_CONFIG="$dest/.config/starship.toml" /bin/bash <<'BASH'
source "$HOME/.bash.d/10-eval.bash"
[[ $STARSHIP_CONFIG == "$HOME/.config/starship-bash.toml" ]] || exit 1
BASH
}

test_zsh_starship() {
  setup_test
  fixture dot_bash.d/10-eval.bash
  fixture dot_zsh.d/10-eval.zsh
  install_mock bash zsh starship
  initialize linux
  cm apply
  env -i HOME="$dest" PATH="$mock_path" /bin/bash -s -- "$zsh_bin" <<'BASH'
source "$HOME/.bash.d/10-eval.bash"
"$1" -f -c '
  [[ $STARSHIP_CONFIG == "$HOME/.config/starship-bash.toml" ]] || exit 1
  source "$HOME/.zsh.d/10-eval.zsh"
  [[ $STARSHIP_CONFIG == "$HOME/.config/starship.toml" ]]
'
BASH
}

test_vscode_detection() {
  local suffix bundle
  setup_test
  initialize darwin
  fixture "$support/private_Code/User/settings.json"
  fixture "$support/private_Code - Insiders/User/settings.json.tmpl"
  for suffix in '' ' - Insiders'; do
    bundle="$dest/Applications/Visual Studio Code$suffix.app"
    mkdir "$bundle"
    expect_files "Library/Application Support/Code$suffix/User/settings.json"
    rmdir "$bundle"
    expect_files
  done

  # Older shells may still expose the Insiders bundle's internal "code".
  local insiders_bin="$dest/Applications/Visual Studio Code - Insiders.app/Contents/Resources/app/bin"
  mkdir -p "$insiders_bin"
  ln -s /usr/bin/true "$insiders_bin/code"
  mock_path="$insiders_bin:$base/bin"
  expect_files "Library/Application Support/Code - Insiders/User/settings.json"

  install_mock code
  mock_path="$base/bin:$insiders_bin"
  expect_files "Library/Application Support/Code/User/settings.json" \
    "Library/Application Support/Code - Insiders/User/settings.json"
}

test_iterm2_detection() {
  setup_test
  initialize darwin
  local profile='iTerm2/DynamicProfiles/dotfiles.json'
  local target="Library/Application Support/$profile"
  fixture "$support/$profile"
  expect_files
  mkdir "$dest/Applications/iTerm.app"
  expect_files "$target"
  cm apply
  cmp "$source_dir/$support/$profile" "$dest/$target"
  local local_profile="${dest}/${target%/*}/local.json"
  echo '{}' > "$local_profile"
  cm apply
  cm verify
  grep -qx '{}' "$local_profile"
  rmdir "$dest/Applications/iTerm.app"
  expect_files
  cm apply
  cmp "$source_dir/$support/$profile" "$dest/$target"
  mkdir "$dest/Applications/iTerm2.app"
  expect_files "$target"
}

test_windows_powershell() {
  setup_windows
  expect_files "${shared_files[@]}"
  install_mock pwsh.exe
  prepare_local_powershell
  touch "$source_dir/Documents/PowerShell/local.ps1" "$source_dir/$profile.bak"
  expect_files "${shared_files[@]}" "$profile"
  cm apply "$dest/$profile"
  cm verify "$dest/$profile"
  cmp "$source_dir/$profile" "$dest/$profile"
  cm apply
  grep -qx '# local settings' "$local_ps"
  grep -qx '# backup' "$dest/$profile.bak"
  remove_mock pwsh.exe
  cm apply
  expect_files "${shared_files[@]}"
  cmp "$source_dir/$profile" "$dest/$profile"
}

test_windows_neovim() {
  setup_windows
  fixture_tree dot_config/nvim
  install_mock pwsh.exe
  expect_files "${shared_files[@]}" "$profile"
  mkdir -p "$dest/AppData/Local/nvim-data"
  echo keep > "$dest/AppData/Local/nvim-data/local"
  test ! -e "$dest/$win_nvim"
  install_mock nvim
  {
    printf '%s\n' "${shared_files[@]}" "$profile"
    expected_tree dot_config/nvim "$win_nvim"
  } | expect_managed
  cm apply "$dest/$win_nvim"
  cm verify "$dest/$win_nvim"
  diff -r "$source_dir/dot_config/nvim" "$dest/$win_nvim"
  echo local > "$dest/$win_nvim/local.lua"
  cm apply "$dest/$win_nvim"
  grep -qx keep "$dest/AppData/Local/nvim-data/local"
  grep -qx local "$dest/$win_nvim/local.lua"
  remove_mock nvim
  expect_files "${shared_files[@]}" "$profile"
  cm apply
  cmp "$source_dir/dot_config/nvim/init.lua" "$dest/$win_nvim/init.lua"
}

test_windows_yazi() {
  setup_windows
  fixture_tree dot_config/yazi
  install_mock pwsh.exe
  expect_files "${shared_files[@]}" "$profile"
  mkdir -p "$dest/AppData/Roaming/yazi/state"
  echo keep > "$dest/AppData/Roaming/yazi/state/local"
  test ! -e "$dest/$win_yazi"
  install_mock yazi
  {
    printf '%s\n' "${shared_files[@]}" "$profile"
    expected_tree dot_config/yazi "$win_yazi"
  } | expect_managed
  cm apply "$dest/$win_yazi"
  cm verify "$dest/$win_yazi"
  cp -R "$source_dir/dot_config/yazi" expected-yazi
  sed 's/shell "[$]SHELL" --block/shell pwsh.exe --block/' \
    "$source_dir/dot_config/yazi/keymap.toml" > expected-yazi/keymap.toml
  grep -Fq 'shell pwsh.exe --block' expected-yazi/keymap.toml
  diff -r expected-yazi "$dest/$win_yazi"
  echo local > "$dest/$win_yazi/local.toml"
  cm apply "$dest/$win_yazi"
  grep -qx local "$dest/$win_yazi/local.toml"
  grep -qx keep "$dest/AppData/Roaming/yazi/state/local"
  remove_mock yazi
  expect_files "${shared_files[@]}" "$profile"
  cm apply
  cmp "$source_dir/dot_config/yazi/yazi.toml" "$dest/$win_yazi/yazi.toml"
}

test_windows_deployment() {
  setup_windows
  fixture_tree dot_config/nvim
  fixture_tree dot_config/yazi
  install_mock pwsh.exe yazi nvim
  prepare_local_powershell
  mkdir -p "$dest/$win_nvim" "$dest/$win_yazi"
  echo local > "$dest/$win_nvim/local.lua"
  echo local > "$dest/$win_yazi/local.toml"
  fixture dot_config/wezterm/keybinds.lua
  fixture dot_config/wezterm/platform.lua
  {
    printf '%s\n' "${shared_files[@]}" .config/wezterm/{keybinds,platform}.lua "$profile"
    expected_tree dot_config/nvim "$win_nvim"
    expected_tree dot_config/yazi "$win_yazi"
  } | expect_managed
  cm apply
  cm verify
  cm apply -nv > pending
  test ! -s pending
  grep -qx '# local settings' "$local_ps"
  grep -qx '# backup' "$dest/$profile.bak"
  grep -qx local "$dest/$win_nvim/local.lua"
  grep -qx local "$dest/$win_yazi/local.toml"
}

test_os_detection() {
  setup_common
  fixture "$profile"
  fixture dot_zshrc
  fixture_tree dot_config/yazi
  fixture_tree "$win_yazi"
  install_mock zsh pwsh.exe yazi
  initialize windows
  {
    printf '%s\n' "${shared_files[@]}" "$profile"
    expected_tree dot_config/yazi "$win_yazi"
  } | expect_managed
  cm cat "$dest/.config/starship.toml" | grep -F "\$fill" >/dev/null

  initialize darwin
  {
    printf '%s\n' "${shared_files[@]}" .zshrc
    expected_tree dot_config/yazi .config/yazi
  } | expect_managed
  cm cat "$dest/.config/starship.toml" | grep '^right_format =' >/dev/null
  cm apply
  cm verify
  diff -r "$source_dir/dot_config/yazi" "$dest/.config/yazi"

  initialize linux
  {
    printf '%s\n' .config/starship.toml .zshrc
    expected_tree dot_config/yazi .config/yazi
  } | expect_managed

  initialize freebsd
  expect_files
}

test_existing_configs() {
  local os
  setup_common
  fixture dot_zshrc
  install_mock zsh
  for os in darwin windows; do
    initialize "$os"
    cm managed --include=files > before
    cm cat "$dest/.config/starship.toml" > before.toml
    sed '/^isUnix =/d; /^isLinux =/d' config.toml > legacy
    mv legacy config.toml
    cm managed --include=files > after
    cm cat "$dest/.config/starship.toml" > after.toml
    diff -u before after
    diff -u before.toml after.toml
  done
}

test_linux_bash_neovim() {
  setup_test
  fixture dot_bashrc
  fixture_tree dot_bash.d
  fixture_tree .chezmoitemplates/shell
  fixture dot_config/nvim/init.lua
  fixture dot_zshrc
  fixture_tree dot_zsh.d
  fixture_sheldon
  install_mock bash nvim
  initialize linux
  expect_files .bashrc .bash.d/{10-eval,20-alias,30-editor,30-options,40-fzf,40-yazi}.bash \
    .config/nvim/init.lua
  cm apply
  cm verify
  env -i HOME="$dest" PATH="$mock_path" /bin/bash --noprofile --norc -ic '
    source "$HOME/.bashrc"
    [[ $EDITOR == nvim && $VISUAL == nvim ]] && alias vim
  ' | grep -Fx "alias vim='nvim'" >/dev/null
}

test_linux_cli() {
  setup_test
  fixture dot_bashrc
  fixture dot_bash.d/10-eval.bash
  fixture dot_zshrc
  fixture dot_zsh.d/10-eval.zsh
  fixture dot_vimrc
  fixture dot_config/lazy-vim/init.lua
  fixture dot_config/nvim/init.lua
  fixture dot_config/yazi/yazi.toml
  fixture_sheldon
  fixture dot_config/bottom/bottom.toml
  fixture dot_config/herdr/config.toml
  fixture dot_config/leaf/config.toml
  fixture dot_config/nix/nix.conf
  fixture dot_config/tmux/tmux.conf
  fixture_starship
  fixture dot_config/starship-bash.toml.tmpl
  initialize linux
  cm execute-template '{{ .isLinux }} {{ .isUnix }}' | grep -x 'true true' >/dev/null
  expect_files
  install_mock bash sheldon vim
  expect_files .bashrc .bash.d/10-eval.bash
  install_mock zsh starship nvim yazi btm herdr leaf nix tmux
  expect_files .bashrc .bash.d/10-eval.bash .zshrc .zsh.d/10-eval.zsh \
    .config/{starship,starship-bash}.toml .config/{nvim/init.lua,yazi/yazi.toml} \
    .config/{sheldon/plugins.toml,zsh-abbr/user-abbreviations,bottom/bottom.toml} \
    .config/{herdr/config.toml,leaf/config.toml,nix/nix.conf,tmux/tmux.conf}
  cm apply
  cm verify
  cm apply -nv > pending
  test ! -s pending
  initialize linux --prompt --promptBool 'Enable Vim configuration=true' \
    --promptBool 'Enable LazyVim configuration=true'
  cm managed --include=files > enabled
  grep -Fxq .vimrc enabled
  grep -Fxq .config/lazy-vim/init.lua enabled
}

test_wsl_deployment() {
  local wsl_distro=Ubuntu
  setup_common
  fixture "$profile"
  fixture "$support/private_Code/User/settings.json"
  fixture "$support/com.mitchellh.ghostty/config.ghostty"
  fixture dot_config/zed/private_settings.json
  fixture "$win_nvim/init.lua.tmpl"
  fixture "$win_yazi/yazi.toml.tmpl"
  fixture dot_config/nvim/init.lua
  fixture dot_config/yazi/yazi.toml
  install_mock code pwsh.exe zed ghostty nvim.exe yazi.exe
  initialize linux
  expect_files .config/starship.toml
  install_mock nvim yazi
  expect_files .config/starship.toml .config/nvim/init.lua .config/yazi/yazi.toml
  cm apply
  cm verify
}

# Regression tests
test_fixture_tree() {
  local root="$base/sample"
  git init -q "$root"
  mkdir -p "$root/home/config/sub dir"
  echo original > "$root/home/config/sub dir/file"
  git -C "$root" add home
  echo modified > "$root/home/config/sub dir/file"
  touch "$root/home/config/local" "$root/home/config/nvim.log"
  echo '*.log' >> "$root/.git/info/exclude"

  fixture_tree config
  grep -qx modified "$source_dir/config/sub dir/file"
  test ! -e "$source_dir/config/local"
  test ! -e "$source_dir/config/nvim.log"
}

test_zsh_abbreviations() {
  local os
  setup_test
  fixture_sheldon
  install_mock zsh sheldon
  for os in darwin linux; do
    initialize "$os"
    cm cat "$dest/.config/zsh-abbr/user-abbreviations" > "$os.abbr"
    grep -Fq 'table {{.Names}}\t{{.Image}}' "$os.abbr"
    check_zsh_syntax "$os.abbr"
  done
  grep -E '^abbr (dsoff|dson|dsreset|spotoff|spoton)=' darwin.abbr > mac-only
  test "$(wc -l < mac-only)" -eq 5
  grep '^abbr ' darwin.abbr | grep -Fxv -f mac-only > expected
  grep '^abbr ' linux.abbr > actual
  diff -u expected actual
}

test_zsh_paths() {
  local os dir
  for os in darwin linux; do
    env -i HOME="$dest" PATH=/usr/bin:/bin "$zsh_bin" -f -c '
      OSTYPE=$1
      source "$2"
      print -l -- "${path[@]}"
    ' zsh "$os" "$root/home/dot_zsh.d/00-path.zsh" > "$os.path"
    grep -Fxq "$dest/go/bin" "$os.path"
  done
  for dir in /opt/homebrew/bin "/Applications/Visual Studio Code.app/Contents/Resources/app/bin"; do
    grep -Fxq "$dir" darwin.path
    if grep -Fxq "$dir" linux.path; then return 1; fi
  done
}

test_zsh_load_order() {
  local dir="$dest/.zsh.d" item
  setup_test
  fixture dot_zshrc
  fixture dot_zsh.d/00-path.zsh
  fixture_tree .chezmoitemplates/shell
  for item in 20-alias 30-editor 40-fzf 40-yazi; do
    fixture "dot_zsh.d/$item.zsh.tmpl"
  done
  install_mock zsh
  initialize darwin
  cm apply
  cm verify
  for item in "$dir"/*.zsh; do
    "$zsh_bin" -n "$item"
  done
  mkdir -p "$dest/.local/bin"
  cat >> "$dir/00-path.zsh" <<'ZSH'
if [[ "$PATH" == *"/Visual Studio Code - Insiders.app/Contents/Resources/app/bin"* ]]; then
  echo unexpected-insiders-path
fi
echo path
ZSH
  ln -s /usr/bin/true "$dest/.local/bin/chezmoi-test-command"
  echo 'command -v chezmoi-test-command >/dev/null && echo eval' > "$dir/10-eval.zsh"
  echo 'echo fallback' >> "$dir/20-alias.zsh"
  echo 'echo other' > "$dir/aaa.zsh"
  env -i HOME="$dest" PATH=/usr/bin:/bin "$zsh_bin" -f -c 'source "$HOME/.zshrc"' > actual
  printf '%s\n' path eval fallback other > expected
  diff -u expected actual

  # Without zsh-abbr, keep a small fallback even when nvim is unavailable.
  echo 'PATH="$HOME/.local/bin"' > "$dir/00-path.zsh"
  env -i HOME="$dest" PATH=/usr/bin:/bin "$zsh_bin" -f -c '
    source "$HOME/.zshrc"
    [[ $aliases[rm] == "rm -v" && $aliases[rmi] == "rm -iv" &&
       $aliases[rmd] == "rm -riv" && $aliases[la] == "ls -laF" &&
       $aliases[ll] == "ls -l" && $aliases[glo] == "git log --oneline" &&
       -n $aliases[glt] && -z $aliases[vim] &&
       $EDITOR == nvim && $VISUAL == nvim && -n $FZF_DEFAULT_COMMAND &&
       -n $FZF_DEFAULT_OPTS && -n $functions[y] ]]
  ' > /dev/null
  ln -s /usr/bin/true "$dest/.local/bin/nvim"
  env -i HOME="$dest" PATH=/usr/bin:/bin "$zsh_bin" -f -c '
    source "$HOME/.zshrc"
    [[ $aliases[vim] == nvim ]]
  ' > /dev/null

  # Simulate Sheldon loading zsh-abbr before 20-alias.zsh.
  echo 'abbr() { :; }' >> "$dir/10-eval.zsh"
  env -i HOME="$dest" PATH=/usr/bin:/bin "$zsh_bin" -f -c '
    source "$HOME/.zshrc"
    for name in rm rmi rmd la ll glo glt vim; do
      (( $+aliases[$name] )) && exit 1
    done
    exit 0
  ' > /dev/null
}

test_shell_archive_lf() {
  local tree file
  cp "$root/.gitattributes" repo/
  fixture dot_bashrc
  fixture dot_zshrc
  fixture_tree dot_bash.d
  fixture_tree dot_zsh.d
  fixture_tree .chezmoitemplates/shell
  fixture dot_config/zsh-abbr/user-abbreviations.tmpl
  mkdir -p repo/scripts/vscode repo/tests
  cp "$root/scripts/install-packages-mac.sh" repo/scripts/
  cp "$root/scripts/vscode/install.sh" repo/scripts/vscode/
  cp "$root/tests/chezmoi.sh" repo/tests/
  git -C repo add .
  tree=$(git -C repo write-tree)
  mkdir unpacked
  git -C repo -c core.autocrlf=true archive "$tree" | tar -xf - -C unpacked
  git -C repo ls-files -- home scripts tests > paths
  while IFS= read -r file; do
    LC_ALL=C tr -d $'\r' < "unpacked/$file" > normalized
    cmp normalized "unpacked/$file"
  done < paths
  /bin/bash -n unpacked/home/dot_bashrc
  check_zsh_syntax unpacked/home/dot_zshrc
}

test_neovim_lf() {
  local lock=home/dot_config/nvim/lazy-lock.json
  cp "$root/.gitattributes" repo/
  fixture dot_config/nvim/lazy-lock.json
  git -C repo -c core.attributesFile=/dev/null check-attr text eol -- "$lock" > actual
  printf '%s\n' "$lock: text: set" "$lock: eol: lf" > expected
  diff -u expected actual
  LC_ALL=C tr -d $'\r' < "repo/$lock" > normalized
  cmp normalized "repo/$lock"
}

main() {
  run_test test_fixture_tree
  run_test test_cli_detection
  run_test test_nix_detection
  run_test test_optional_flags
  run_test test_bash_config
  run_test test_starship_templates
  run_test test_shell_starship
  run_test test_vscode_detection
  run_test test_iterm2_detection
  run_test test_windows_powershell
  run_test test_windows_neovim
  run_test test_windows_yazi
  run_test test_windows_deployment
  run_test test_os_detection
  run_test test_existing_configs
  run_test test_linux_bash_neovim
  run_test test_linux_cli
  run_test test_wsl_deployment
  run_test test_zsh_abbreviations
  run_test test_shell_archive_lf
  run_test test_neovim_lf

  run_zsh_test test_zsh_starship
  run_zsh_test test_zsh_paths
  run_zsh_test test_zsh_load_order
}

main
