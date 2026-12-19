typeset -U PATH path

#### homebrew ####
export PATH="/opt/homebrew/bin:$PATH"

##### VSCode #####
export PATH="$PATH:/Applications/Visual Studio Code.app/Contents/Resources/app/bin"
export PATH="$PATH:/Applications/Visual Studio Code - Insiders.app/Contents/Resources/app/bin"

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
