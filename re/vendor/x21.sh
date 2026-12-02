cd ~/ota-work/vendorlibs
r2 -q -e scr.color=0 -e asm.bytes=false -c 'aaa; iz~ImportConfig,ExportConfig,CONFIG_BOOTLOGO,panel_config,Reserve0/' bin/hw/tvserver 2>/dev/null
for s in factoryImportConfig factoryExportConfig; do
A=$(r2 -q -c "iz~$s" bin/hw/tvserver 2>/dev/null | awk '{print $3}' | head -1)
echo "STR $s $A"
r2 -q -e scr.color=0 -e asm.bytes=false -c "aaa; axt $A" bin/hw/tvserver 2>/dev/null
done
