# Claude Git Helpers devenv module
#
# Usage in devenv.yaml:
#   inputs:
#     nix-shared:
#       url: github:itsthatguy/nix-shared
#
#   imports:
#     - nix-shared/modules/devenv/claude-git.nix
#
# Usage in devenv.nix:
#   {
#     nix-shared.claude-git.enable = true;
#   }
#
# Provides devenv scripts:
#   - nix-shared-commit: Claude-assisted git commit (generates conventional commit message)
#   - nix-shared-pr: Claude-assisted PR creation (choose between full or simple)
#   - nix-shared-pr-full: Full PR generation
#   - nix-shared-pr-simple: Simple PR generation
#
# Dependencies:
#   - claude: Must be in PATH (install via home-manager, brew, npm, etc.)
#   - gh, gum: Installed via this module

{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.nix-shared.claude-git;

  rawOutput = "You are a raw text generator. Output ONLY the content specified by the skill template. Do not add any text before or after. No introductions, no summaries, no questions, no commentary.";

  nix-shared-commit = pkgs.writeShellScriptBin "nix-shared-commit" ''
    set -euo pipefail

    if ! command -v claude &> /dev/null; then
      echo "Error: 'claude' CLI not found in PATH"
      echo "Install via: https://docs.anthropic.com/en/docs/claude-code"
      exit 1
    fi

    tmpfile=$(mktemp /tmp/ccommit.XXXXXX.txt)
    trap "rm -f $tmpfile" EXIT

    ${pkgs.gum}/bin/gum spin --spinner dot --title "Generating commit message..." -- \
      bash -c 'claude -p "/claude-git:commit $1" --system-prompt "$2" > "$3"' _ "$*" "${rawOutput}" "$tmpfile"
    git commit -e -m "$(cat "$tmpfile")"
  '';

  create-pr-from-file = pkgs.writeShellScriptBin "create-pr-from-file" ''
    set -euo pipefail
    tmpfile="$1"
    bodyfile=$(mktemp /tmp/cpr-body.XXXXXX.txt)
    trap "rm -f $bodyfile" EXIT

    ''${EDITOR:-vim} "$tmpfile"
    if [ -s "$tmpfile" ]; then
      title=$(head -n 1 "$tmpfile")
      tail -n +3 "$tmpfile" > "$bodyfile"
      env -u GITHUB_TOKEN ${pkgs.gh}/bin/gh pr create --title "$title" --body-file "$bodyfile"
    else
      echo "PR creation aborted (empty message)"
    fi
  '';

  nix-shared-pr-full = pkgs.writeShellScriptBin "nix-shared-pr-full" ''
    set -euo pipefail

    if ! command -v claude &> /dev/null; then
      echo "Error: 'claude' CLI not found in PATH"
      echo "Install via: https://docs.anthropic.com/en/docs/claude-code"
      exit 1
    fi

    tmpfile=$(mktemp /tmp/cpr.XXXXXX.md)
    trap "rm -f $tmpfile" EXIT

    ${pkgs.gum}/bin/gum spin --spinner dot --title "Generating PR description..." -- \
      bash -c 'claude -p "/claude-git:pr $1" --system-prompt "$2" > "$3"' _ "$*" "${rawOutput}" "$tmpfile"
    ${create-pr-from-file}/bin/create-pr-from-file "$tmpfile"
  '';

  nix-shared-pr-simple = pkgs.writeShellScriptBin "nix-shared-pr-simple" ''
    set -euo pipefail

    if ! command -v claude &> /dev/null; then
      echo "Error: 'claude' CLI not found in PATH"
      echo "Install via: https://docs.anthropic.com/en/docs/claude-code"
      exit 1
    fi

    tmpfile=$(mktemp /tmp/cpr.XXXXXX.md)
    trap "rm -f $tmpfile" EXIT

    ${pkgs.gum}/bin/gum spin --spinner dot --title "Generating simple PR description..." -- \
      bash -c 'claude -p "/claude-git:simple-pr $1" --system-prompt "$2" > "$3"' _ "$*" "${rawOutput}" "$tmpfile"
    ${create-pr-from-file}/bin/create-pr-from-file "$tmpfile"
  '';

  nix-shared-pr = pkgs.writeShellScriptBin "nix-shared-pr" ''
    set -euo pipefail
    choice=$(${pkgs.gum}/bin/gum choose "simple-pr" "full-pr")
    case "$choice" in
      full-pr)
        ${nix-shared-pr-full}/bin/nix-shared-pr-full "$@"
        ;;
      simple-pr)
        ${nix-shared-pr-simple}/bin/nix-shared-pr-simple "$@"
        ;;
    esac
  '';
  # Paths for template copying
  justfileSrc = "${../..}/templates/just/claude-git.just";
  justfileDest = "$DEVENV_STATE/nix-shared/just/claude-git.just";

  # Plugin installation
  stateDir = ".devenv/state/nix-shared";
  marketplace = "nix-shared";
  pluginId = "claude-git@${marketplace}";
in
{
  options.nix-shared.claude-git = {
    enable = lib.mkEnableOption "Claude Git helpers";
  };

  config = lib.mkIf cfg.enable {
    packages = [
      pkgs.gh
      pkgs.gum
      nix-shared-commit
      nix-shared-pr
      nix-shared-pr-full
      nix-shared-pr-simple
    ];

    nix-shared.plugins.markers = [ "${stateDir}/plugins/${pluginId}" ];

    nix-shared.plugins.setupScripts = [
      ''
        # claude-git: skip if already installed
        if [ ! -f "${stateDir}/plugins/${pluginId}" ]; then
          echo "Installing claude-git Claude Code plugin..."
          repo="itsthatguy/nix-shared"

          claude plugin marketplace add "$repo" --scope project 2>/dev/null || true
          claude plugin marketplace update "${marketplace}" 2>/dev/null || true
          claude plugin install "${pluginId}" --scope project 2>/dev/null || true

          mkdir -p "${stateDir}/plugins" "${stateDir}/marketplaces"
          touch "${stateDir}/plugins/${pluginId}"
          touch "${stateDir}/marketplaces/${marketplace}"
        fi
      ''
    ];

    enterShell = ''
      # Copy justfile to devenv state (only if changed)
      # Import in your justfile with: import? ".devenv/state/nix-shared/just/claude-git.just"
      if [ ! -f "${justfileDest}" ] || ! cmp -s "${justfileSrc}" "${justfileDest}"; then
        mkdir -p "$DEVENV_STATE/nix-shared/just"
        cp -f "${justfileSrc}" "${justfileDest}"
      fi

      # Alias for nix-shared-commit
      alias ccm=nix-shared-commit
    '';
  };
}
