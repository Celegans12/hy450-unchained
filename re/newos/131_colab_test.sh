#!/bin/bash
# Start a high-RAM CPU Colab session, read its hardware, then stop it.
C=~/.local/bin/colab
echo "== existing sessions"; $C sessions 2>&1 | tail -n +1
$C new -s hwtest --high-mem 2>&1 | tail -5
echo "== status"; $C status -s hwtest 2>&1 | tail -15
printf '%s\n' '%%bash' 'nproc; free -g | head -2; df -h / | tail -1; lscpu | grep -E "Model name|Socket|Thread|Core"; cat /etc/os-release | head -2; uptime' | $C exec -s hwtest 2>&1 | tail -20
echo "== usage while running"; $C usage 2>&1
$C stop -s hwtest 2>&1 | tail -2
echo "== after stop"; $C sessions 2>&1
