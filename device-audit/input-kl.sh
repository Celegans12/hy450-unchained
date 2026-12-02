#!/system/bin/sh
# Read-only: each input device name with its keylayout file.
dumpsys input | grep -E "^\s+[0-9]+: |Identifier|KeyLayoutFile" | sed -n '1,60p'
grep -nE "FACTORY|CLR_DATA|TEST|AGING|FAC_" /oem/usr/keylayout/*.kl /oem/keylayout/*.kl 2>/dev/null
