#!/usr/bin/env bash
# Roda os testes headless. Uso: tools/test.sh [filtro]
cd "$(dirname "$0")/.."
exec godot --headless --path . --script res://tests/run_tests.gd -- "$@"
