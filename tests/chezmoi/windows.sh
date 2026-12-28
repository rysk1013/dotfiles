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
