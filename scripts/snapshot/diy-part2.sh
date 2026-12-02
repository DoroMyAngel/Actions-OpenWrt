#!/bin/bash
#
# OpenWrt DIY script part 2 (After Update/Install feeds)
#
# Keep the upstream OpenWrt firewall/LuCI implementation intact and apply
# only the SONiC Fullcone patches maintained by openwrt-sonic-fullcone.
#
set -euo pipefail

# Use the SNAPSHOT PassWall package feeds in SNAPSHOT firmware only.
# Keep the shared repositories.d file on the 25.12 feeds for the 25.12 build.
PASSWALL_REPOSITORY_FILE="files/common/etc/apk/repositories.d/passwall.list"
if [ -f "$PASSWALL_REPOSITORY_FILE" ]; then
    sed -i 's#files/releases/packages-25\.12/x86_64/#files/snapshots/packages/x86_64/#' "$PASSWALL_REPOSITORY_FILE"
    grep -qF 'https://sourceforge.net/projects/openwrt-passwall-build/files/snapshots/packages/x86_64/passwall2/packages.adb' "$PASSWALL_REPOSITORY_FILE"
    grep -qF 'https://sourceforge.net/projects/openwrt-passwall-build/files/snapshots/packages/x86_64/passwall_packages/packages.adb' "$PASSWALL_REPOSITORY_FILE"
    grep -qF 'https://sourceforge.net/projects/openwrt-passwall-build/files/snapshots/packages/x86_64/passwall_luci/packages.adb' "$PASSWALL_REPOSITORY_FILE"
    echo "Configured SNAPSHOT PassWall APK repositories."
else
    echo "ERROR: $PASSWALL_REPOSITORY_FILE not found." >&2
    exit 1
fi

# Apply SONiC Fullcone patches after the official feeds are installed.
SONIC_INSTALLER_URL="https://raw.githubusercontent.com/mufeng05/openwrt-sonic-fullcone/master/add_sonic_fullcone.sh"
curl -fsSL "${SONIC_INSTALLER_URL}" -o /tmp/add_sonic_fullcone.sh
bash /tmp/add_sonic_fullcone.sh

# Keep the first-boot defaults script executable in the firmware overlay.
chmod 0755 files/etc/uci-defaults/zz-sonic-fullcone

# Fail early if the SONiC firewall4/LuCI patches were not applied.
test -f package/network/config/firewall4/patches/001-sonic-fullcone.patch
test -f feeds/luci/applications/luci-app-firewall/patches/001-add-fullcone-options.patch

echo "Applied SONiC Fullcone patches; retained upstream OpenWrt firewall and LuCI controls."
