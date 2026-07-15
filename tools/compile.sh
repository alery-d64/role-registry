#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${ROOT}/out"
mkdir -p "$OUT"

if ! command -v solc >/dev/null 2>&1; then
  printf 'solc not found\n' >&2
  exit 1
fi

solc --version
solc --bin --abi "${ROOT}/RoleRegistry.sol" -o "$OUT" --overwrite
printf 'artifacts written to %s\n' "$OUT"
