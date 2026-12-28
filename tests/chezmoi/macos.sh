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
