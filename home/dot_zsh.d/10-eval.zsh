#### starship ####
if (( $+commands[starship] )); then
  export STARSHIP_CONFIG="$HOME/.config/starship.toml"
  eval "$(starship init zsh)"
fi

#### sheldon ####
(( $+commands[sheldon] )) && eval "$(sheldon source)"

#### zoxide ####
(( $+commands[zoxide] )) && eval "$(zoxide init zsh --cmd cd)"

#### mise ####
(( $+commands[mise] )) && eval "$(mise activate zsh)"

#### kiro ####
if [[ "$TERM_PROGRAM" == "kiro" ]] && (( $+commands[kiro] )); then
  if kiro_init=$(kiro --locate-shell-integration-path zsh) && [[ -r "$kiro_init" ]]; then
    source "$kiro_init"
  fi
  unset kiro_init
fi

#### Ruby ####
(( $+commands[rbenv] )) && eval "$(rbenv init - zsh)"
