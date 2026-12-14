#!/usr/bin/env bash
# Roda os testes headless. Uso: tools/test.sh [filtro]
cd "$(dirname "$0")/.."
godot --headless --path . --import >/dev/null 2>&1 || true
exec godot --headless --path . --script res://tests/run_tests.gd -- "$@"
