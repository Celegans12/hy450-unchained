for k in uw76wfzbb3vsq n1pgfq5crsmsm 8ehs7m4h3enrr ddqoxvdhkzjic 3d34mzoke7ldm fteebsgfsh38t; do
echo "== $k"
curl -s "https://www.mediafire.com/api/1.5/folder/get_content.php?folder_key=$k&content_type=files&response_format=json" | python3 -I -c '
import json,sys
d=json.load(sys.stdin)["response"]["folder_content"]
for f in d.get("files",[]): print(" ", f["filename"], round(int(f["size"])/1e6), "MB", f["created"], f["quickkey"])'
done
