for k in duz3n2qxyud2c cwsv8x7gkrgb6 cdlhpqp6cty0t 0syuycvljoxxk cv60yhcfhh7mi; do
echo "== $k"
for ct in files folders; do
curl -s "https://www.mediafire.com/api/1.5/folder/get_content.php?folder_key=$k&content_type=$ct&response_format=json" | python3 -I -c '
import json,sys
d=json.load(sys.stdin)["response"]["folder_content"]
for f in d.get("files",[]): print("  ", f["filename"], round(int(f["size"])/1e6), "MB", f["created"], f["quickkey"])
for f in d.get("folders",[]): print("  DIR", f["name"], f["folderkey"])'
done; done
