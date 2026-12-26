#!/bin/bash
set -euo pipefail

usage() {
  echo "Usage: $0 stable|insiders base|html_css_js|php_laravel|all [--force]"
}

if [[ $# == 0 || ${1:-} == --help ]]; then
  usage
  exit 0
fi
if (( $# < 2 || $# > 3 )) || [[ $# == 3 && ${3:-} != --force ]]; then
  usage >&2
  exit 2
fi

case "$1" in
  stable) name=code; app="Visual Studio Code" ;;
  insiders) name=code-insiders; app="Visual Studio Code - Insiders" ;;
  *) usage >&2; exit 2 ;;
esac

case "$2" in
  base|html_css_js|php_laravel) lists=("$2") ;;
  all) lists=(base html_css_js php_laravel) ;;
  *) usage >&2; exit 2 ;;
esac
if [[ $1 == insiders && ( $2 == base || $2 == all ) ]]; then
  lists+=(insiders)
fi

cli=$(type -P "$name" || true)
# An inherited PATH may expose the Insiders bundle's internal "code".
if [[ $1 == stable && $cli == *"/Visual Studio Code - Insiders.app/Contents/Resources/app/bin/code" ]]; then
  cli=''
fi
if [[ -z $cli ]]; then
  for dir in "$HOME/Applications" /Applications; do
    candidate="$dir/$app.app/Contents/Resources/app/bin/code"
    if [[ -x $candidate ]]; then
      cli=$candidate
      break
    fi
  done
fi
if [[ -z $cli ]]; then
  echo "$name not found" >&2
  exit 1
fi

root=$(CDPATH='' cd "$(dirname "$0")" && pwd)
ids=()
for list in "${lists[@]}"; do
  while read -r id || [[ -n $id ]]; do
    id=${id%$'\r'}
    case "$id" in ''|'#'*) continue ;; esac
    if [[ ! $id =~ ^[a-zA-Z0-9_-]+\.[a-zA-Z0-9_-]+$ ]]; then
      echo "Invalid extension ID in $list.txt: $id" >&2
      exit 1
    fi
    ids+=("$id")
  done < "$root/extensions/$list.txt"
done

shift 2
failed=()
for id in "${ids[@]}"; do
  "$cli" --install-extension "$id" "$@" || failed+=("$id")
done
if (( ${#failed[@]} )); then
  printf 'Failed: %s\n' "${failed[@]}" >&2
  exit 1
fi
