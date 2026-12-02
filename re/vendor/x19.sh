cd ~/ota-work/vendorlibs
r2 -q -e scr.color=0 -e asm.lines=false -c 'aaa; axt @@ str.factoryExportConfig; axt @@ str.factoryImportConfig; axt @@ sym._ZN11CSystemCtrl8copyFileEPKcS1_' bin/hw/tvserver 2>/dev/null | head
r2 -q -e scr.color=0 -c 'aaa; afl~copyFile; afl~Config' bin/hw/tvserver 2>/dev/null | head
