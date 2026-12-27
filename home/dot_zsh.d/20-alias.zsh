# zsh-abbr が使えない環境向けの最小限の設定
(( $+functions[abbr] )) && return 0

alias rm="rm -v"
alias rmi="rm -iv"
alias rmd="rm -riv"

alias la="ls -laF"
alias ll="ls -l"

(( $+commands[nvim] )) && alias vim="nvim"

alias glo="git log --oneline"
alias glt="git log --pretty=format:'%H (%ai) %s'"
