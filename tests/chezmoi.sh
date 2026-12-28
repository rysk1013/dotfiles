#!/usr/bin/env bash
# Run the real deployment rules against a disposable home and a mock PATH.
set -Eeuo pipefail
trap 'echo "FAIL: ${BASH_SOURCE[0]}:$LINENO: $BASH_COMMAND" >&2' ERR
root=$(cd "$(dirname "$0")/.." && pwd -P)
chezmoi=$(command -v chezmoi)
zsh_bin=$(type -P zsh || true)
tmp=$(mktemp -d /tmp/chezmoi-test.XXXXXXXX)
trap 'rm -rf -- "$tmp"' EXIT

modules=("$root/tests/chezmoi/"{helpers,deployment,shell,macos,windows,linux,line-endings}.sh)
for module in "${modules[@]}"; do
  source "$module"
done

main() {
  run_test test_fixture_tree
  run_test test_cli_detection
  run_test test_nix_detection
  run_test test_optional_flags
  run_test test_bash_config
  run_test test_starship_templates
  run_test test_shell_starship
  run_test test_vscode_detection
  run_test test_iterm2_detection
  run_test test_windows_powershell
  run_test test_windows_neovim
  run_test test_windows_yazi
  run_test test_windows_deployment
  run_test test_os_detection
  run_test test_existing_configs
  run_test test_linux_bash_neovim
  run_test test_linux_cli
  run_test test_wsl_deployment
  run_test test_zsh_abbreviations
  run_test test_shell_archive_lf
  run_test test_neovim_lf

  run_zsh_test test_zsh_starship
  run_zsh_test test_zsh_paths
  run_zsh_test test_zsh_load_order
}

main
