#!/bin/bash
#
# Official OpenWrt 25.12 without TurboACC.
# SONiC Fullcone is applied by diy-part2.sh after feeds are installed.
#
set -euo pipefail

# TurboACC installation intentionally removed.

# Add dynamic x86 LAN/WAN fallback before board.json is generated.
bash "$GITHUB_WORKSPACE/scripts/common/apply-x86-network-fallback.sh"
