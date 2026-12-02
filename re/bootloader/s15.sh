V=~/ota-work/apctv/vmx/vmlinux
# find which function refers to "sysrecovery": locate string vaddr then search symbol table nearby funcs
python3 -I - <<'P'
import subprocess,re
V='~/ota-work/apctv/vmx/vmlinux'
out=subprocess.run(['arm-linux-gnueabi-objdump','-s','-j','.rodata','--start-address=0','--stop-address=0',V],capture_output=True,text=True)
P
arm-linux-gnueabi-nm $V | grep -iE "sunxi.*(reboot|restart|bootmode|rtc)|misc_(write|reboot)|reboot_notifier|bootloader_message" | head -30
