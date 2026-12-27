"""Private GSI reference tiles and the road layer of GSI's MVT."""
from survey import *
from concurrent.futures import ThreadPoolExecutor
import sys

def fields(blob):
    it=iter(blob)
    def num(first):
        n=first&127
        k=7
        while first>127:
            first=next(it)
            n|=(first&127)<<k
            k+=7
        return n
    for first in it:
        tag=num(first)
        wire=tag%8
        if wire==0:v=num(next(it))
        else:
            length=num(next(it)) if wire==2 else {1:8,5:4}[wire]
            v=bytes(next(it) for _ in range(length))
        yield tag>>3,v

def varints(blob):
    n=k=0
    for b in blob:
        n|=(b&127)<<k
        k+=7
        if b<128:
            yield n
            n=k=0

def decode(path,tx,ty,layer_name=b'road',codes=('2201','2221','2711','2701')):
    for tag,chunk in fields(path.read_bytes()):
        if tag!=3:continue
        layer=list(fields(chunk))
        if dict(layer)[1]!=layer_name:continue
        keys=[v.decode() for k,v in layer if k==3]
        values=[next(fields(v))[1] for k,v in layer if k==4]
        size=dict(layer).get(5,4096)
        for k,v in layer:
            if k!=2:continue
            f=dict(fields(v))
            t=iter(varints(f[2]))
            attrs={keys[i]:values[j] for i,j in zip(t,t)}
            code=str(attrs.get('ftCode'))
            if code not in codes:continue
            x=y=0
            it=iter(varints(f[4]))
            pl=[]
            for cmd in it:
                if cmd%8==7:continue
                for _ in range(cmd>>3):
                    if cmd%8==1:pl.append([])
                    u,w=next(it),next(it)
                    x+=(u>>1)^-(u&1)
                    y+=(w>>1)^-(w&1)
                    pl[-1].append((x,y))
            for line in pl:
                if len(line)<2:continue
                i,j=np.array(line).T/size
                X,Y=plane((tx+i)/65536*360-180,np.degrees(np.arctan(np.sinh(np.pi*(1-2*(ty+j)/65536)))))
                yield code,np.stack([X,Y],1).round(3).tolist()

def more(cache):
    lines={k:[] for k in ['2201','2221','2711','2701']}
    for p in sorted(cache.glob('experimental_bvmap_16_*.pbf')):
        a,b=map(int,p.stem.split('_')[-2:])
        for k,l in decode(p,a,b):
            if max(x for x,y in l)>=365:lines[k].append(l)
    return lines

def squares(e):
    return [(x,y) for y in (range(100,641,100) if e else range(-140,341,100))
            for x in (range(370,930,100) if e else range(-100,380,100))]
def prepare(cache,e):
    bounds=set()
    for x,y in squares(e):
        for i in [x,x+100]:
            for j in [y,y+100]:
                a,b=tile(i,j,18)
                bounds.add((int(a),int(b)))
    def load(t):
        z,x,y=t
        for _ in [0]:
            try:fetch(cache,'seamlessphoto' if z==18 else 'experimental_bvmap',z,x,y,'jpg' if z==18 else 'pbf')
            except subprocess.CalledProcessError:print('missing',t,flush=True)
    jobs=[(18,i,j) for i,j in bounds]
    if e:jobs.extend(set((16,i//4,j//4) for i,j in bounds))
    with ThreadPoolExecutor(3) as pool:list(pool.map(load,jobs))
if __name__=='__main__':
    cache=private_dir(Path(sys.argv[1]))
    e=sys.argv[2]=='east'
    load_south(cache)
    prepare(cache,e)
    if e:
        extra=more(cache)
        print({k:len(v) for k,v in extra.items()})
        for k in extra:gsi[k]+=extra[k]
    for x,y in squares(e):
        try:draw(cache,x,y,340)
        except Exception as exc:print(x,y,exc)
