#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../tests/default"
devenv test
