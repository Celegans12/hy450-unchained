#!/bin/bash
# Make the Android kernel fragment for the HY450 6.18 kernel and dry-run it (merge + olddefconfig, no compile).
#   input : AOSP kernel/configs b/android-6.12/android-tv-base.config (the 6.18 set in AOSP 17 is still empty)
#           + arm64 hardening from android-tv-base-conditional.xml (no COMPAT: 64-bit-only userspace)
#           + low-RAM / graphics extras
#   output: ~/build/h713/mainline/patches/kernel/board/android.config  (+ copy in the project)
#   report: which lines the kernel doesn't know (dropped from the fragment) and which olddefconfig still loses.
set -u
M=~/build/h713/mainline
T=$(ls -d $M/build/linux-6.18.38-*/ | head -1)
SRC=~/aosp17/kernel/configs/b/android-6.12/android-tv-base.config
OUT=$M/patches/kernel/board/android.config
W=$(mktemp -d)

{
  cat "$SRC"
  cat <<'EOF'
# --- parents the Android list assumes (6.18: iptables behind *_LEGACY, kCFI renamed CFI)
CONFIG_BLK_DEV_DM=y
CONFIG_INET_DIAG=y
CONFIG_NET_ACT_MIRRED=y
CONFIG_LEDS_CLASS_MULTICOLOR=y
CONFIG_NETFILTER_ADVANCED=y
CONFIG_NETFILTER_XTABLES_LEGACY=y
CONFIG_IP_NF_IPTABLES_LEGACY=y
CONFIG_IP6_NF_IPTABLES_LEGACY=y
# --- arm64 hardening (android-tv-base-conditional.xml, ARM64 group; COMPAT/emulations left out: 64-bit only)
CONFIG_ARM64_PAN=y
CONFIG_ARM64_SW_TTBR0_PAN=y
CONFIG_RANDOMIZE_BASE=y
CONFIG_CFI=y
CONFIG_SHADOW_CALL_STACK=y
# --- low RAM (2 GB): pressure stall info for lmkd, memcg/cpusets for task profiles, lz4 zram, MGLRU
CONFIG_PSI=y
CONFIG_MEMCG=y
CONFIG_CPUSETS=y
CONFIG_ZRAM=y
CONFIG_ZRAM_BACKEND_LZ4=y
CONFIG_ZRAM_DEF_COMP_LZ4=y
CONFIG_ZRAM_WRITEBACK=y
CONFIG_LRU_GEN=y
CONFIG_LRU_GEN_ENABLED=y
CONFIG_USERFAULTFD=y
# --- graphics / media buffers (minigbm, drm_hwcomposer, codec2)
CONFIG_DMABUF_HEAPS=y
CONFIG_DMABUF_HEAPS_SYSTEM=y
CONFIG_DMABUF_HEAPS_CMA=y
CONFIG_SYNC_FILE=y
# --- misc Android userspace expectations
CONFIG_INPUT_UINPUT=y
CONFIG_UHID=y
CONFIG_TMPFS_POSIX_ACL=y
CONFIG_TMPFS_XATTR=y
CONFIG_EROFS_FS=y
# ext4 must carry SELinux labels (security.* xattrs): without it init cannot read file contexts on
# system/vendor and dies relabelling /system/bin/init on a read-only fs (first Android FEL boot, 2026-12-05)
CONFIG_EXT4_FS_SECURITY=y
CONFIG_EXT4_FS_POSIX_ACL=y
CONFIG_TUN=y
CONFIG_VETH=y
EOF
  # GKI options Android's userspace relies on (cgroups v1, dm, f2fs, netfilter, ...): see the file's header
  tr -d '\r' < <project>/re/newos/149_android_gki_userspace.config
} | grep -vE '^\s*$' > $W/raw.config

# keep only symbols this kernel tree defines
: > $W/frag.config; : > $W/unknown.txt
while IFS= read -r l; do
  case "$l" in '# ---'*) echo "$l" >> $W/frag.config; continue;; esac
  s=$(sed -nE 's/^# (CONFIG_[A-Z0-9_]+) is not set$/\1/p; s/^(CONFIG_[A-Z0-9_]+)=.*/\1/p' <<<"$l")
  [ -z "$s" ] && continue
  if grep -rqsE "^\s*(menu)?config ${s#CONFIG_}\s*$" --include='Kconfig*' "$T"; then echo "$l" >> $W/frag.config
  else echo "$s" >> $W/unknown.txt; fi
done < $W/raw.config
echo "== not in Linux 6.18 (Android common kernel only, dropped): $(wc -l < $W/unknown.txt)"; tr '\n' ' ' < $W/unknown.txt; echo

# dry run: current HY450 .config + fragment -> olddefconfig, in a scratch config file
cp "$T/.config" $W/test.config
podman start h713-build >/dev/null 2>&1
podman exec -w "/work/mainline/build/$(basename $T)" -e KCONFIG_CONFIG=/tmp/kcfgtest.config h713-build bash -c "
  cp '/work/mainline/build/$(basename $T)/.config' /tmp/kcfgtest.config
  ARCH=arm64 ./scripts/kconfig/merge_config.sh -m -O /tmp /tmp/kcfgtest.config /dev/stdin >/dev/null 2>&1 < /dev/null
  true"
# merge_config with -O writes /tmp/.config; simpler: do the merge ourselves (fragment lines win), then olddefconfig
python3 - "$W/test.config" "$W/frag.config" <<'PY'
import sys,re
base,frag=sys.argv[1],sys.argv[2]
def key(l):
    m=re.match(r'# (CONFIG_\w+) is not set',l) or re.match(r'(CONFIG_\w+)=',l); return m and m.group(1)
want={key(l):l for l in open(frag) if key(l)}
out=[l.rstrip('\n') for l in open(base) if key(l) not in want]+list(want.values())
open(base,'w').write('\n'.join(out)+'\n')
PY
cp $W/test.config ~/build/h713/kcfgtest.config
podman exec -w "/work/mainline/build/$(basename $T)" h713-build bash -c \
  'KCONFIG_CONFIG=/work/kcfgtest.config make -s ARCH=arm64 LLVM=1 olddefconfig 2>&1 | tail -5'
lost=0; : > $W/lost.txt
while IFS= read -r l; do
  case "$l" in '#'*' is not set') s=${l#\# }; s=${s% is not set}
       grep -qE "^${s}=" ~/build/h713/kcfgtest.config && { echo "$l" >> $W/lost.txt; lost=$((lost+1)); } ;;
     '#'*) ;;
     *) grep -qxF "$l" ~/build/h713/kcfgtest.config || { echo "$l -> $(grep -E "^(# )?${l%%=*}[= ]" ~/build/h713/kcfgtest.config)" >> $W/lost.txt; lost=$((lost+1)); } ;;
  esac
done < $W/frag.config
echo "== lost after olddefconfig: $lost"; cat $W/lost.txt
cp $W/frag.config $W/unknown.txt <project>/re/newos/ 2>/dev/null
mv <project>/re/newos/frag.config <project>/re/newos/149_android.config.draft
mv <project>/re/newos/unknown.txt <project>/re/newos/149_unknown.txt
echo "draft fragment: re/newos/149_android.config.draft ($(grep -c '^CONFIG\|^# CONFIG' $W/frag.config) lines)"
