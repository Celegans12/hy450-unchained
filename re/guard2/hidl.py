import re,sys
src=open(sys.argv[1]).read()
# proxy section: methods with mRemote.transact(N
for m in re.finditer(r'public (?:final )?[\w<>\[\]\.]+ (\w+)\(([^)]*)\) throws RemoteException \{(.*?)\n        \}', src, re.S):
    name,args,body=m.groups()
    t=re.search(r'transact\((\d+),',body)
    if not t: continue
    w=re.findall(r'hwParcel\.write(\w+)\(',body)
    r=re.findall(r'hwParcel2\.read(\w+)\(',body)
    want=sys.argv[2:] 
    if not want or any(x.lower() in name.lower() for x in want):
        print(t.group(1),name,'(',args,') writes',w,'reads',r)
