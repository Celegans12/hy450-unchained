V=~/ota-work/apctv/vmx/vmlinux
echo "== stk symbols in kernel"; nm $V | grep -iE ' [tT] .*stk(8|83|_)' | grep -iE 'send|recv|store|show|irq|work|enable|delay|probe' | head -30
echo "== format strings near stk"
strings -n 4 $V | grep -iE 'stk|sc7a20' | grep -E '%|0x' | sort -u | head -40
echo "== disassemble send store"
A=$(nm $V | awk '/ t stk_.*send.*store$| t stk.*_send_store$/{print $1; exit}')
echo "send store at $A"
[ -n "$A" ] && arm-linux-gnueabi-objdump -d --start-address=0x$A --stop-address=$(printf '0x%x' $((0x$A + 0x180))) $V | grep -E 'bl |sscanf|kstrto|ldr.*=' | head -20
