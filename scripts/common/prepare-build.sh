#!/usr/bin/env bash
# Shared preparation for both OpenWrt build variants.
set -euo pipefail

: "${FILES_COMMON_DIR:?FILES_COMMON_DIR is required}"
: "${FILES_VERSION_DIR:?FILES_VERSION_DIR is required}"
: "${PACKAGE_COMMON_DIR:?PACKAGE_COMMON_DIR is required}"
: "${CONFIG_FILE:?CONFIG_FILE is required}"

OPENWRT_DIR="${OPENWRT_DIR:-openwrt}"

test -d "$FILES_COMMON_DIR"
test -d "$PACKAGE_COMMON_DIR/vlmcsd"
test -f "$PACKAGE_COMMON_DIR/vlmcsd/Makefile"
test -f "$CONFIG_FILE"

test -f "$FILES_VERSION_DIR/etc/apk/repositories.d/passwall.list"

mkdir -p "$OPENWRT_DIR/files" "$OPENWRT_DIR/package/vlmcsd"
cp -a "$FILES_COMMON_DIR/." "$OPENWRT_DIR/files/"

if [[ -d "$FILES_VERSION_DIR" ]]; then
  cp -a "$FILES_VERSION_DIR/." "$OPENWRT_DIR/files/"
fi

cp "$CONFIG_FILE" "$OPENWRT_DIR/.config"
cp -a "$PACKAGE_COMMON_DIR/vlmcsd/." "$OPENWRT_DIR/package/vlmcsd/"

echo "Loaded shared overlay, version overlay, configuration, and common vlmcsd package."
