#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 [--check | --install]"
}

if (( $# > 1 )); then
  usage >&2
  exit 2
fi

case "${1:-}" in
  ''|--check) action=check ;;
  --install) action=install ;;
  -h|--help) usage; exit 0 ;;
  *) usage >&2; exit 2 ;;
esac

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
brewfile="$root/packages/mac/Brewfile"
if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew is required." >&2
  exit 1
fi

if [[ "$action" == check ]]; then
  exec brew bundle check --file="$brewfile" --no-upgrade --verbose
fi

# chezmoi is installed separately during initial setup.
export HOMEBREW_BUNDLE_BREW_SKIP="${HOMEBREW_BUNDLE_BREW_SKIP:+$HOMEBREW_BUNDLE_BREW_SKIP }chezmoi"
exec brew bundle install --file="$brewfile" --no-upgrade
