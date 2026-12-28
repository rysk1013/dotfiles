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
