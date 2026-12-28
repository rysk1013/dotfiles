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
