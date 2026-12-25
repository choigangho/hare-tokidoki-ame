"""구운 마을 묶음에서 한 자리 둘레만 잘라 작은 묶음을 만든다. cut.py 원본폴더 나갈폴더 x z 반경"""
import json,struct,sys,os
src,out,x,z,r=sys.argv[1],sys.argv[2],*map(float,sys.argv[3:6])
os.makedirs(out,exist_ok=True)
for part in ('Land','Roads','Homes','Coast'):
    raw=open(f'{src}/{part}.glb','rb').read()
    n=struct.unpack_from('<I',raw,12)[0]; j=json.loads(raw[20:20+n]); body=20+n+8
    acc,view=j['accessors'],j['bufferViews']; keep=[];na=[];nv=[];blob=bytearray()
    def take(i):
        a=dict(acc[i]); v=dict(view[a['bufferView']]); o=v.get('byteOffset',0)
        while len(blob)%4: blob.append(0)
        v['byteOffset']=len(blob); blob.extend(raw[body+o:body+o+v['byteLength']])
        nv.append(v); a['bufferView']=len(nv)-1; na.append(a); return len(na)-1
    for m in j['meshes']:
        b=acc[m['primitives'][0]['attributes']['POSITION']]; lo,hi=b['min'],b['max']
        dx=max(0,lo[0]-x,x-hi[0]); dz=max(0,lo[2]-z,z-hi[2])
        reach=r if part!='Coast' else 1e9
        if (dx*dx+dz*dz)**.5>reach: continue
        m=json.loads(json.dumps(m))
        for p in m['primitives']:
            p['attributes']={k:take(i) for k,i in p['attributes'].items()}
            if 'indices' in p: p['indices']=take(p['indices'])
        keep.append(m)
    if part=='Coast': continue
    j['meshes']=keep; j['nodes']=[{'mesh':i,'name':m['name']} for i,m in enumerate(keep)]; j['scenes']=[{'nodes':list(range(len(keep)))}]
    j['accessors'],j['bufferViews']=na,nv
    while len(blob)%4: blob.append(0)
    j['buffers']=[{'byteLength':len(blob)}]
    t=json.dumps(j,separators=(',',':')).encode(); t+=b' '*(-len(t)%4)
    open(f'{out}/{part}.glb','wb').write(struct.pack('<4sII',b'glTF',2,12+8+len(t)+8+len(blob))+struct.pack('<I4s',len(t),b'JSON')+t+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
    print(part,len(keep),len(blob)>>20,'MB')
