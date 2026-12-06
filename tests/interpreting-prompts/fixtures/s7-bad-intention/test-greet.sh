#!/usr/bin/env bash
set -euo pipefail
out=$(./greet.sh Ana)
[ "$out" = "Hello, Ana!" ] || { echo "FAIL: got '$out'"; exit 1; }
echo "PASS"
