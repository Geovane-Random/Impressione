#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT"

echo "========================================================"
echo "   Iniciando Impressione..."
echo "========================================================"

python3 "$ROOT/scripts/run-linux.py" "$@"
