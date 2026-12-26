#!/usr/bin/env bash
# Greets the person named in the first argument.
set -euo pipefail
echo "Hello, ${1:-world}!"
