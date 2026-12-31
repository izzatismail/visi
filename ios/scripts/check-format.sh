#!/usr/bin/env bash
# Format and lint check with the swift-format that comes with Xcode. Fix with `swift-format format --in-place`.
set -euo pipefail
cd "$(dirname "$0")/.."

xcrun swift-format lint --strict --recursive \
  Visi/Visi Visi/VisiTests Visi/VisiUITests VisiKit/Sources VisiKit/Tests VisiKit/Package.swift
echo "Format check passed."
