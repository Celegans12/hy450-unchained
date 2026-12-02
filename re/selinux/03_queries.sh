#!/bin/bash
Q="python3 <project>/re/selinux/cilq.py"
echo "== hal_audio_default -> vendor_data_file";  $Q rules hal_audio_default vendor_data_file
echo "== hal_audio_default -> device";  $Q rules hal_audio_default device
echo "== hal_audio_default writable file types"; $Q writable hal_audio_default
echo "== hal_audio_default dir rules on vendor types (write/add_name)"; $Q rules hal_audio_default - dir | grep -E "add_name|write"
echo "== hal_audio_default attrs"; $Q attrs hal_audio_default
echo "== init -> oemfs"; $Q rules init oemfs
echo "== vendor_init -> oemfs"; $Q rules vendor_init oemfs
echo "== kernel -> oemfs"; $Q rules kernel oemfs
echo "== tvserver attrs"; $Q attrs tvserver
echo "== multi_ir attrs"; $Q attrs multi_ir
echo "== tvserver all rules"; $Q rules tvserver | grep -v "_30_0 " | head -120
