#!/usr/bin/env bash
# Run the real deployment rules against a disposable home and a mock PATH.
set -Eeuo pipefail
trap 'echo "FAIL: line $LINENO: $BASH_COMMAND" >&2' ERR
root=$(cd "$(dirname "$0")/.." && pwd -P)
chezmoi=$(command -v chezmoi)
tmp=$(mktemp -d /tmp/chezmoi-test.XXXXXXXX)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
base=$(pwd -P)
dest="$base/dest"
source_dir="$base/repo/home"
mkdir -p "$dest/Applications" repo/home bin
git init -q repo
cp "$root/.chezmoiroot" repo/
# Never probe the real /Applications, even if the test Mac has all apps.
sed 's|"/Applications"|"./mock-apps"|g' "$root/home/.chezmoiignore" > repo/home/.chezmoiignore
touch config.toml repo/home/unknown

fixture() {
  mkdir -p "$source_dir/$(dirname "$1")"
  cp "$root/home/$1" "$source_dir/$1"
}

cm() {
  env -i HOME="$dest" PATH="$base/bin" "$chezmoi" \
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

expect_files() {
  cm managed --include=files | LC_ALL=C sort > actual
  : > expected
  if (( $# )); then
    printf '%s\n' "$@" | LC_ALL=C sort > expected
  fi
  diff -u expected actual
}

fixture dot_config/tmux/tmux.conf
fixture dot_bashrc
fixture dot_vimrc
fixture dot_config/lazy-vim/init.lua
fixture dot_config/nvim/lazy-lock.json
initialize darwin
expect_files
cm apply
test ! -e "$dest/.config/tmux"
ln -s /usr/bin/true bin/tmux
expect_files .config/tmux/tmux.conf
cm apply
tmux_dir="$dest/.config/tmux"
cmp "$source_dir/dot_config/tmux/tmux.conf" "$tmux_dir/tmux.conf"
echo local > "$tmux_dir/local.conf"
cm apply
cm verify
grep -qx local "$tmux_dir/local.conf"
unlink bin/tmux
echo custom > "$tmux_dir/tmux.conf"
expect_files
cm apply
grep -qx custom "$tmux_dir/tmux.conf"
echo 'PASS: CLI installation, unmanaged files and removal'

for app in Bash Vim LazyVim; do
  initialize darwin --prompt --promptBool "Enable $app configuration=true"
  expect_files
done
for tool in bash vim nvim; do ln -s /usr/bin/true "bin/$tool"; done
normal=.config/nvim/lazy-lock.json
initialize darwin --prompt
expect_files "$normal"
for app in Bash Vim LazyVim; do
  case "$app" in
    Bash) target=.bashrc ;;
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
echo 'PASS: optional flags, persistence and profile separation'

support='private_Library/private_Application Support'
fixture "$support/private_Code/User/settings.json"
fixture "$support/private_Code - Insiders/User/settings.json.tmpl"
for suffix in '' ' - Insiders'; do
  bundle="$dest/Applications/Visual Studio Code$suffix.app"
  mkdir "$bundle"
  expect_files "$normal" "Library/Application Support/Code$suffix/User/settings.json"
  rmdir "$bundle"
  expect_files "$normal"
done
echo 'PASS: independent editor detection'

profile='iTerm2/DynamicProfiles/dotfiles.json'
target="Library/Application Support/$profile"
fixture "$support/$profile"
expect_files "$normal"
mkdir "$dest/Applications/iTerm.app"
expect_files "$normal" "$target"
cm apply
cmp "$source_dir/$support/$profile" "$dest/$target"
local_profile="${dest}/${target%/*}/local.json"
echo '{}' > "$local_profile"
cm apply
cm verify
grep -qx '{}' "$local_profile"
rmdir "$dest/Applications/iTerm.app"
expect_files "$normal"
cm apply
cmp "$source_dir/$support/$profile" "$dest/$target"
mkdir "$dest/Applications/iTerm2.app"
expect_files "$normal" "$target"
echo 'PASS: iTerm2 detection and profile retention'

fixture dot_config/starship.toml.tmpl
fixture .chezmoitemplates/starship/common.toml
fixture dot_config/wezterm/wezterm.lua
for tool in starship wezterm; do ln -s /usr/bin/true "bin/$tool"; done
common=(.config/starship.toml .config/wezterm/wezterm.lua)
profile=Documents/PowerShell/Microsoft.PowerShell_profile.ps1
fixture "$profile"
ln -s /usr/bin/true bin/pwsh.exe
expect_files "$normal" "$target" "${common[@]}"
cm cat "$dest/.config/starship.toml" | grep '^right_format =' >/dev/null
unlink bin/pwsh.exe
initialize windows
expect_files "${common[@]}"
cm cat "$dest/.config/starship.toml" | grep -F "\$fill" >/dev/null
ln -s /usr/bin/true bin/pwsh.exe
local_ps="$dest/Documents/PowerShell/local.ps1"
mkdir -p "$(dirname "$local_ps")"
echo '# local settings' > "$local_ps"
echo '# backup' > "$dest/$profile.bak"
touch "$source_dir/Documents/PowerShell/local.ps1" "$source_dir/$profile.bak"
expect_files "${common[@]}" "$profile"
cm apply "$dest/$profile"
cm verify "$dest/$profile"
cmp "$source_dir/$profile" "$dest/$profile"
cm apply
grep -qx '# local settings' "$local_ps"
grep -qx '# backup' "$dest/$profile.bak"
unlink bin/pwsh.exe
cm apply
expect_files "${common[@]}"
cmp "$source_dir/$profile" "$dest/$profile"
echo 'PASS: PowerShell 7 detection, local settings and backup retention'
ln -s /usr/bin/true bin/pwsh.exe
initialize linux
expect_files
echo 'PASS: macOS, simulated Windows and unsupported OS'
