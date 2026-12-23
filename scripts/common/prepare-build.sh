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

# Copy release-specific custom packages after the official feeds are installed.
PACKAGE_VERSION_DIR="${PACKAGE_VERSION_DIR:-}"
if [[ -n "$PACKAGE_VERSION_DIR" && -d "$PACKAGE_VERSION_DIR/luci-app-qosify" ]]; then
  test -f "$PACKAGE_VERSION_DIR/luci-app-qosify/Makefile"
  test -f "$PACKAGE_VERSION_DIR/luci-app-qosify/po/zh_Hans/qosify.po"
  mkdir -p "$OPENWRT_DIR/package/luci-app-qosify"
  cp -a "$PACKAGE_VERSION_DIR/luci-app-qosify/." "$OPENWRT_DIR/package/luci-app-qosify/"
  grep -Fq 'include $(TOPDIR)/feeds/luci/luci.mk' "$OPENWRT_DIR/package/luci-app-qosify/Makefile"
  echo "Loaded 25.12 QoSify LuCI backport and Simplified Chinese translation."
fi

echo "Loaded shared overlay, version overlay, configuration, and common vlmcsd package."
