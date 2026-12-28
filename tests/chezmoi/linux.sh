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
