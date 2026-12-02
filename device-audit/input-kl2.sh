#!/system/bin/sh
dumpsys input | sed -n '/Event Hub State/,/Input Reader State/p' | grep -E "^ +-?[0-9]+: |KeyLayoutFile"
