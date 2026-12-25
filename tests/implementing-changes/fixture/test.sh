#!/usr/bin/env bash
# Tests greet.sh.
set -euo pipefail
cd "$(dirname "$0")"
[ "$(./greet.sh)" = "Hello, world!" ]
[ "$(./greet.sh Ada)" = "Hello, Ada!" ]
echo "PASS"
