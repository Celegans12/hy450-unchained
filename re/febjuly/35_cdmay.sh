mkdir -p ~/ota-work/febjuly/cdm; cd ~/ota-work/febjuly/cdm; rm -f *.dex; unzip -o -q ~/ota-work/tree/new/product/app/CloseDialog_QZ/CloseDialog_QZ.apk 'classes*.dex'
echo "May deepseek: $(strings classes*.dex | grep -c deepseek) peasun: $(strings classes*.dex | grep -c peasun)"
cd ~/ota-work/tree
for v in new july; do mkdir -p ~/ota-work/febjuly/tp$v; (cd ~/ota-work/febjuly/tp$v; rm -f *.dex; unzip -o -q ~/ota-work/tree/$v/product/app/tpjz_allwinner/tpjz_allwinner.apk 'classes*.dex'; strings -n6 classes*.dex | grep -E '^.?(persist\.|com\.hysd\.|android\.intent\.)' | sort -u > ../tp$v.str); done
diff ~/ota-work/febjuly/tpnew.str ~/ota-work/febjuly/tpjuly.str | head -30
