#!/bin/bash
# Source-level comparison of kbase r47p0 (Nest) and g29p1 (Rockchip develop-6.12).
A=~/build/h713/kbase-r47p0/src/kernel/drivers/gpu/arm/midgard
B=~/build/h713/kbase-g29p1/rk/drivers/gpu/arm/bifrost
UA=$(find ~/build/h713/kbase-r47p0/src/kernel/include -name mali_kbase_jm_ioctl.h); UB=$(find ~/build/h713/kbase-g29p1/rk/include -name mali_kbase_jm_ioctl.h)
UCA=$(dirname $UA)/../mali_kbase_ioctl.h; UCB=$(dirname $UB)/../mali_kbase_ioctl.h
echo "== size"; for d in $A $B; do echo "$(find $d -name '*.[ch]' | wc -l) files, $(cat $(find $d -name '*.[ch]') | wc -l) lines  $d"; done
echo "== UK + release"; grep -hE 'define BASE_UK_VERSION_M' $UA | tr '\n' ' '; echo; grep -hE 'define BASE_UK_VERSION_M' $UB | tr '\n' ' '; echo
echo "== UK changelog lines in g29p1 newer than 11.42 (from the header comment)"; awk '/11\.4[3-9]|11\.5[0-9]/' $UB | head -20
echo "== ioctl numbers: only in r47p0 / only in g29p1"
ioc(){ grep -hoE 'KBASE_IOCTL_[A-Z0-9_]+[[:space:]]+_IO[WR]*\(KBASE_IOCTL_TYPE, *[0-9]+' $1 $2 2>/dev/null | sed -E 's/[[:space:]]+_IO.*TYPE, *([0-9]+)/ \1/' | sort -u; }
diff <(ioc $UA $UCA) <(ioc $UB $UCB) | grep '^[<>]'
echo "== files only in one tree (JM-relevant, excluding csf/ tests/)"
diff <(cd $A && find . -name '*.[ch]' | grep -vE '^./(csf|tests)/' | sort) <(cd $B && find . -name '*.[ch]' | grep -vE '^./(csf|tests)/' | sort) | grep '^[<>]'
echo "== Kconfig options only in one"
diff <(grep -hoE '^config [A-Z0-9_]+' $A/Kconfig | sed 's/MIDGARD/BIFROST/' | sort) <(grep -hoE '^config [A-Z0-9_]+' $B/Kconfig | sort) | grep '^[<>]'
echo "== module params only in one"
diff <(grep -rhoE 'module_param(_named|_array|_cb)?\([a-z0-9_]+' $A --include=*.c | sort -u) <(grep -rhoE 'module_param(_named|_array|_cb)?\([a-z0-9_]+' $B --include=*.c | sort -u) | grep '^[<>]'
echo "== sysfs attrs only in one"
diff <(grep -rhoE 'DEVICE_ATTR(_RO|_RW|_WO)?\([a-z0-9_]+' $A --include=*.c | sort -u) <(grep -rhoE 'DEVICE_ATTR(_RO|_RW|_WO)?\([a-z0-9_]+' $B --include=*.c | sort -u) | grep '^[<>]'
echo "== JM core diffstat (excluding csf/tests/platform)"
diff -ruN -x csf -x tests -x platform -x '*.bp' $A $B | diffstat 2>/dev/null | tail -3 || diff -ruN -x csf -x tests -x platform $A $B | grep -c '^[-+]'
echo "== kernel version gates present (max KERNEL_VERSION referenced)"
for d in $A $B; do grep -rhoE 'KERNEL_VERSION\([0-9]+, *[0-9]+' $d --include=*.[ch] | sed -E 's/KERNEL_VERSION\(//; s/ //' | sort -t, -k1,1n -k2,2n -u | tail -3 | tr '\n' ' '; echo; done
echo "== Rockchip fix commits in g29p1 history (develop-6.12, bifrost path)"
curl -fsSL -H 'Accept: application/vnd.github+json' "https://api.github.com/repos/rockchip-linux/kernel/commits?sha=develop-6.12&path=drivers/gpu/arm/bifrost&per_page=40" | python3 -c '
import json,sys
for c in json.load(sys.stdin): print("  ", c["commit"]["committer"]["date"][:10], c["commit"]["message"].splitlines()[0][:90])'
