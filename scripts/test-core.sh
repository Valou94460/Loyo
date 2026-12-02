#!/usr/bin/env bash
# Lance les tests des calculs (LoyoCore) : avec Swift installé (Mac), sinon via Docker.
set -euo pipefail
cd "$(dirname "$0")/../Packages/LoyoCore"
if command -v swift >/dev/null 2>&1; then
  swift test
else
  docker run --rm -v "$PWD":/pkg -w /pkg swift:6.2-noble swift test --scratch-path /tmp/build
fi
