ls <project>/backup/partitions | head -60
for f in <project>/backup/partitions/media_data*; do echo $f; debugfs -R "ls -l /" "$f" 2>/dev/null | head -40; debugfs -R "ls -l /etc/tvconfig" "$f" 2>/dev/null | head; done
