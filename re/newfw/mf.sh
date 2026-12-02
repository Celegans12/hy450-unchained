for ct in folders files; do
curl -s "https://www.mediafire.com/api/1.5/folder/get_content.php?folder_key=xrrx5n7ntokuw&content_type=$ct&response_format=json" | python3 -I -c '
import json,sys
d=json.load(sys.stdin)["response"]["folder_content"]
for f in d.get("files",[]): print("FILE", f["filename"], round(int(f["size"])/1e6), "MB", f["created"])
for f in d.get("folders",[]): print("DIR", f["name"], f["folderkey"], f.get("created"))'
done
