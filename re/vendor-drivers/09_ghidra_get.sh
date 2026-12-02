#!/bin/bash
# Download + unpack the latest official Ghidra release (NSA GitHub) into ~/tools.
set -e
mkdir -p ~/tools/dl && cd ~/tools/dl
J=$(curl -sL https://api.github.com/repos/NationalSecurityAgency/ghidra/releases/latest)
URL=$(echo "$J" | grep -oE '"browser_download_url": *"[^"]+\.zip"' | head -1 | sed -E 's/.*"(https[^"]+)"/\1/')
echo "tag: $(echo "$J" | grep -m1 '"tag_name"')"; echo "url: $URL"
echo "$J" | grep -oE 'SHA-256: `?[0-9a-f]{64}' | head -2
F=$(basename "$URL"); [ -f "$F" ] || curl -sSL -o "$F" "$URL"
ls -la "$F"; sha256sum "$F"
cd ~/tools && rm -rf ghidra_new && mkdir ghidra_new && cd ghidra_new && unzip -q ../dl/"$F" && ls
