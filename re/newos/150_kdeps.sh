#!/bin/bash
# Show the Kconfig "depends on" / "select" lines for the given symbols in the 6.18 tree (read-only).
T=$(ls -d ~/build/h713/mainline/build/linux-6.18.38-*/ | head -1)
for s in "$@"; do
  f=$(grep -rlsE "^\s*(menu)?config $s\s*$" --include='Kconfig*' "$T" | head -1)
  echo "== $s  (${f#$T})"
  [ -n "$f" ] && awk -v s="$s" '
    $0 ~ "^[ \t]*(menu)?config "s"[ \t]*$" {p=1; next}
    p && /^[ \t]*(menu)?config |^[ \t]*(endmenu|menu |choice|endchoice|if |endif|source )/ {exit}
    p && /depends on|select|bool|tristate/ {print "   " $0}' "$f"
  printf "   now: %s\n" "$(grep -E "^(# )?CONFIG_$s[= ]" ~/build/h713/kcfgtest.config)"
done
