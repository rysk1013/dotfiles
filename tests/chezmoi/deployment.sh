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
