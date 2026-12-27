# 履歴をプロンプトごとに追記し、既存のフックも維持する。
HISTSIZE=10000
HISTFILESIZE=10000
shopt -s histappend
if [[ ${PROMPT_COMMAND[*]-} != *"history -a"* ]]; then
  if (( BASH_VERSINFO[0] > 5 || (BASH_VERSINFO[0] == 5 && BASH_VERSINFO[1] >= 1) )); then
    PROMPT_COMMAND+=('history -a')
  else
    PROMPT_COMMAND+=$'\nhistory -a'
  fi
fi

# Readline
if [[ -o emacs || -o vi ]]; then
  bind 'set completion-ignore-case on'
  bind 'set show-all-if-ambiguous on'
  bind 'set bell-style none'
  bind 'set horizontal-scroll-mode off'
  bind 'set mark-symlinked-directories on'
  bind 'TAB:menu-complete'

  # macOS 標準の Bash 3.2 では利用できない設定
  if (( BASH_VERSINFO[0] >= 5 )); then
    bind 'set skip-completed-text on'
    bind 'set menu-complete-display-prefix on'
  fi
fi
