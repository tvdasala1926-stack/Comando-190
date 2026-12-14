#!/usr/bin/env bash
# Instala o Godot 4.7.2 (editor Linux) e, com --templates, os templates de exportação.
set -euo pipefail
VER="4.7.2"
BASE="https://github.com/godotengine/godot/releases/download/${VER}-stable"
BIN_DIR="${HOME}/.local/bin"
TMP="$(mktemp -d)"
mkdir -p "$BIN_DIR"
if [ ! -x "$BIN_DIR/godot" ] || ! "$BIN_DIR/godot" --version 2>/dev/null | grep -q "^${VER}.stable"; then
  curl -fsSL -o "$TMP/godot.zip" "$BASE/Godot_v${VER}-stable_linux.x86_64.zip"
  unzip -q -o "$TMP/godot.zip" -d "$TMP"
  mv "$TMP/Godot_v${VER}-stable_linux.x86_64" "$BIN_DIR/godot"
  chmod +x "$BIN_DIR/godot"
fi
if [ "${1:-}" = "--templates" ]; then
  TDIR="${HOME}/.local/share/godot/export_templates/${VER}.stable"
  if [ ! -f "$TDIR/android_debug.apk" ]; then
    curl -fsSL -o "$TMP/t.tpz" "$BASE/Godot_v${VER}-stable_export_templates.tpz"
    unzip -q -o "$TMP/t.tpz" -d "$TMP"
    mkdir -p "$TDIR"
    mv "$TMP"/templates/* "$TDIR"/
  fi
fi
rm -rf "$TMP"
"$BIN_DIR/godot" --version
