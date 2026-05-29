import? "./templates/just/claude-git.just"

default:
    @just --list

# Clean generated test artifacts
clean:
    @printf '\n\033[1;34m==> %s\033[0m\n' "Cleaning test artifacts"
    rm -rf tests/*/.devenv

# Run tests exactly like GitHub Actions CI
[script("bash")]
test:
    set -e
    trap 'just clean' EXIT
    header() { printf '\n\033[1;34m==> %s\033[0m\n' "$1"; }

    header "Running tests on $(uname -s) $(uname -m)"
    nix flake check --all-systems

    header "Running devenv integration test"
    cd tests/default && devenv test
