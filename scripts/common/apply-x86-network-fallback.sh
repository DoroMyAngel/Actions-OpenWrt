#!/usr/bin/env bash
# Apply a generic x86 fallback to OpenWrt's board network detection.
# Run from the root of the checked-out OpenWrt source tree.
set -euo pipefail

target="target/linux/x86/base-files/etc/board.d/02_network"
test -f "$target"

python3 - "$target" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text()

marker = "# BEGIN Actions-OpenWrt dynamic x86 LAN/WAN fallback"
if marker in text:
    print("Dynamic x86 LAN/WAN fallback is already present.")
    raise SystemExit(0)

anchor = "esac\nboard_config_flush"
if text.count(anchor) != 1:
    raise SystemExit(
        f"ERROR: expected exactly one board.d case/esac insertion point in {path}; "
        f"found {text.count(anchor)}. Refusing to modify upstream source."
    )

fallback = """# BEGIN Actions-OpenWrt dynamic x86 LAN/WAN fallback\n*)
	# Generic x86 fallback for boards without a dedicated network layout.
	# eth1 is WAN; every other physical Ethernet netdev becomes a LAN port.
	lan_ports=""
	for netdev in /sys/class/net/*; do
		[ -e "$netdev/device" ] || continue
		[ -r "$netdev/type" ] || continue
		[ "$(cat "$netdev/type")" = "1" ] || continue

		# Exclude wireless PHY interfaces even though they use ARPHRD_ETHER.
		[ -e "$netdev/phy80211" ] && continue
		[ -d "$netdev/wireless" ] && continue

		iface="${netdev##*/}"
		[ "$iface" = "eth1" ] && continue
		lan_ports="${lan_ports:+$lan_ports }$iface"
	done

	if [ -e /sys/class/net/eth1 ] && [ -n "$lan_ports" ]; then
		ucidef_set_interfaces_lan_wan "$lan_ports" "eth1"
	fi
	;;
"""

replacement = fallback + "esac\nboard_config_flush"
text = text.replace(anchor, replacement, 1)
path.write_text(text)
print(f"Patched {path}")
PY

# Verify the resulting script remains valid POSIX shell syntax.
sh -n "$target"
grep -Fq 'ucidef_set_interfaces_lan_wan "$lan_ports" "eth1"' "$target"
grep -Fq '# BEGIN Actions-OpenWrt dynamic x86 LAN/WAN fallback' "$target"
echo "Verified dynamic x86 LAN/WAN fallback."
