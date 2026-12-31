#!/bin/bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -eu

hdiutil verify "$1"
if codesign --display "$1" 2>/dev/null; then
  echo "Expected an unsigned disk image." >&2
  exit 1
fi
volume=$(mktemp -d "${TMPDIR:-/tmp}/RightCtrlHints.XXXXXX")
hdiutil attach -readonly -nobrowse -mountpoint "$volume" "$1"
trap 'hdiutil detach "$volume"' EXIT

test "$(readlink "$volume/Applications")" = /Applications
app="$volume/RightCtrlHints.app"
codesign --verify --strict --all-architectures "$app"
for arch in arm64 x86_64; do
  xcrun lipo "$app/Contents/MacOS/RightCtrlHints" -verify_arch "$arch"
  if ! codesign --display --verbose=2 --arch "$arch" "$app" 2>&1 | grep -qx 'Signature=adhoc'; then
    echo "Expected an ad hoc signature for $arch." >&2
    exit 1
  fi
done
