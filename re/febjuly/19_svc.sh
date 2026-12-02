cd ~/ota-work
O=<project>/re/febjuly/out
ls jadx; ls jadx/old 2>/dev/null | head -30
diff -rq jadx/new/services/sources julyx/fwjadx/services/sources | grep -v 'R\$\|BuildConfig' > $O/services_may_july.list
wc -l $O/services_may_july.list; head -30 $O/services_may_july.list
