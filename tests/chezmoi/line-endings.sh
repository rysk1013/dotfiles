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
  mkdir repo/tests/chezmoi
  cp "${modules[@]}" repo/tests/chezmoi/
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
