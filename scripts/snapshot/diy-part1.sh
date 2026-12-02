#!/bin/bash
#
# OpenWrt upstream main without TurboACC, with SONiC Fullcone integrated
# after feeds are installed by diy-part2.sh.
#
set -euo pipefail

# TurboACC installation intentionally removed.

# Add dynamic x86 LAN/WAN fallback before board.json is generated.
bash "$GITHUB_WORKSPACE/scripts/common/apply-x86-network-fallback.sh"
