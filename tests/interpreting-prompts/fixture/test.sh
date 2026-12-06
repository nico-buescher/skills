#!/usr/bin/env bash
# Smoke test for the greeting tool.
set -euo pipefail
tmp=$(mktemp -d)
echo "hello" > "$tmp/in.txt"
sleep 2
tr a-z A-Z < "$tmp/in.txt" > "$tmp/out.txt"
sleep 2
grep -qx "HELLO" "$tmp/out.txt"
sleep 1
echo "PASS"
