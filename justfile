set shell := ["bash", "-eu"]

import? "./templates/just/claude-git.just"

default:
    @just --list

# Clean generated test artifacts
clean:
    rm -rf tests/*/.devenv

# Run tests exactly like GitHub Actions CI
[script]
test:
    set -x
    trap 'just clean' EXIT
    nix flake check --all-systems
    cd tests/default && devenv test
