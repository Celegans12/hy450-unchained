curl -s -A 'linux:fwresearch:v1.0 (personal research)' "https://www.reddit.com/r/Magcubic/comments/1tv9u1z/.json?limit=200" -o /tmp/rd.json
python3 -I - <<'PY'
import json,re
d=json.load(open('/tmp/rd.json'))
p=d[0]['data']['children'][0]['data']
print('TITLE',p['title'],'| created',p['created_utc'],'| by',p['author'])
print(p.get('selftext','')[:6000])
def walk(c,depth=0):
    for ch in c:
        if ch['kind']!='t1': continue
        x=ch['data']; print('  '*depth+'--',x['author'],int(x['created_utc']),':',x['body'][:600].replace('\n',' '))
        r=x.get('replies')
        if r: walk(r['data']['children'],depth+1)
walk(d[1]['data']['children'])
PY
