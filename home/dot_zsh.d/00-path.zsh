typeset -U PATH path

#### Nix ####
# 通常のシェルでは Homebrew を優先するため、先に Nix を初期化する。
if [[ -r /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]]; then
  source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
fi

#### macOS ####
if [[ $OSTYPE == darwin* ]]; then
  #### homebrew ####
  export PATH="/opt/homebrew/bin:$PATH"

  ##### VSCode #####
  # Use code-insiders for Insiders. Its bundled "code" would shadow stable.
  export PATH="$PATH:/Applications/Visual Studio Code.app/Contents/Resources/app/bin"
fi

##### Volta #####
export VOLTA_HOME="$HOME/.volta"
export PATH="$VOLTA_HOME/bin:$PATH"

#### Golang ####
export GOPATH=$HOME/go
export PATH=$GOPATH/bin:$PATH

#### Ruby ####
export PATH="$HOME/.rbenv/bin:$PATH"

if [[ -d "$HOME/.local/bin" ]]; then
  export PATH="$HOME/.local/bin:$PATH"
fi
