# Tools

## Installed
- **Windows:**
  - Android platform-tools 37.0.3 (winget `Google.PlatformTools`)
  - Python 3.14
- **WSL Ubuntu:**
  - protobuf, OpenJDK 17, gflags/glog, libdivsufsort, brotli/bz2 dev libs
  - **jadx 1.5.7** at `~/ota-tools/jadx/bin/jadx`
- **Built from AOSP android11-release source** in `~/ota-tools/`:
  - `bsdiff/bspatch`
  - `puffin/puffin` (puffpatch)
  - `update_engine` sources (reference only)

## Our scripts (`device-audit/`)
| Script | Purpose |
|---|---|
| `payload_manifest.py` | List partitions and operations in an OTA payload |
| `apply_payload.py` | **Apply an incremental OTA to backup images on the PC**; checks source and target hashes. Run in WSL (`run-apply.sh`) |
| `verify_verity.py` / `verity_root.py` | Compute the dm-verity root (SHA-1 digests padded to 32 bytes!) and compare with vbmeta |
| `avb_info.py` | Dump vbmeta descriptors (hashtree root/salt, chains) |
| `lp_unpack.py` | Extract logical partitions from `super.img` |
| `ota_changed_blocks.py`, `map_blocks.sh` | Rough block→file mapping (superseded by a full rebuild + diff) |
| `tree-diff.sh`, `text-diff.sh`, `decompile.sh` | Full old/new file diff, text diffs, jadx decompile + diff |
| `split-backup.ps1`, `hash-parts.sh`, `parts.sh` | Backup splitting and on-device hashing |
| `check-platform-key.sh`, `check-ota-key.sh` | Compare signing certs with AOSP public test keys |
| `re/selinux/cilq.py`, `propctx.py`, `simulate.py` | Offline SELinux queries on the July CIL (no setools needed): is S->T:C:P allowed, who may access a type, check an avc log, validate a magiskpolicy rule file, property_contexts lookup. Run from PowerShell: `wsl python3 <project>/re/selinux/cilq.py ...` |

## Gotchas
- PowerShell mangles quotes and `$` in `wsl -- bash -c "..."` and `adb shell "..."`. Write a `.sh` file and run it.
- Git Bash rewrites `/mnt/c/...` arguments. Run WSL commands from PowerShell.
- Files written from Windows get CRLF line endings: `sed -i 's/\r$//'` before running them in WSL.
