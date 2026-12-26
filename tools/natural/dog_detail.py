"""Rebuild the skinned Shiba, retaining all input dog_walk rig and motion data.
python3 tools/natural/dog_detail.py source/dog.glb output/dog.glb
Requires the adjacent glb.py, NumPy and SciPy. Geometry authored in metres, Z up.
"""
import argparse
from pathlib import Path

import numpy as np
from scipy.interpolate import PchipInterpolator
from glb import GLB


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


def rgb(code):
    return (np.array(list(bytes.fromhex(code))) / 255.) ** 2.2


def mix(a, b, t):
    return a + np.clip(t, 0, 1)[..., None] * (b - a)


def envelope():
    """Surface nets for the torso, legs and paws. One shared surface across every joint."""
    spacing = .004
    origin = np.array([-.17, -.37, -.01])
    shape = (86, 188, 132)
    x, y, z = np.ogrid[tuple(slice(n) for n in shape)]
    x, y, z = (o + q.astype('f')*spacing for q, o in zip((x,y,z), origin))
    x = abs(x)

    def union(a, b, width):
        return np.minimum(a,b) - .25*width*np.maximum(0,1-abs(a-b)/width)**2

    def sections(coord, axis, center, anchors):
        a = np.asarray(anchors)
        r, w, h = PchipInterpolator(a[:,0], a[:,1:])(coord.clip(a[0,0],a[-1,0])).astype('f').transpose(3,0,1,2)
        distance = (np.sqrt(((x-center)/w)**2+((axis-r)/h)**2)-1)*np.minimum(w,h)
        return distance + abs(coord-coord.clip(a[0,0],a[-1,0]))

    body = sections(y,z,0,[
        (-.324,.343,.003,.006),(-.303,.34,.047,.081),(-.272,.342,.08,.111),
        (-.218,.346,.103,.128),(-.159,.344,.114,.137),(-.086,.342,.112,.136),
        (-.025,.348,.105,.123),(.073,.365,.089,.102),(.13,.37,.093,.103),
        (.22,.358,.112,.124),(.27,.357,.101,.113),(.312,.356,.067,.08),
        (.337,.36,.017,.02),(.339,.36,.002,.002)])
    front = sections(z,y,.080,[
        (.02,-.226,.02,.023),(.049,-.223,.021,.023),(.083,-.216,.019,.021),
        (.135,-.199,.022,.025),(.19,-.177,.028,.035),(.221,-.18,.032,.041),
        (.26,-.198,.036,.05),(.31,-.211,.039,.06),(.37,-.203,.03,.054),
        (.406,-.20,.012,.023),(.416,-.20,.001,.001)])
    rear = sections(z,y,.083,[
        (.02,.212,.018,.021),(.05,.222,.018,.022),(.081,.235,.016,.021),
        (.126,.251,.02,.026),(.15,.238,.023,.037),(.18,.211,.031,.054),
        (.218,.19,.038,.069),(.25,.188,.045,.081),(.28,.19,.05,.089),
        (.325,.21,.049,.086),(.368,.217,.036,.063),(.407,.22,.023,.047),
        (.428,.217,.004,.005)])
    field = union(body, np.minimum(front,rear), .042)
    for xx, yy in [(.083,-.224),(.086,.217)]:
        def foot(cx,cy,cz,w,h,r):
            return (np.sqrt(((x-cx)/w)**2+((y-cy)/h)**2+((z-cz)/r)**2)-1)*r
        pad = foot(xx,yy-.017,.025,.031,.043,.024)
        for k in [-1.5,-.5,.5,1.5]:
            pad = union(pad,foot(xx+k*.015,yy-.052+.007*abs(k),.016,.011,.021,.017),.002)
        field = union(field,pad,.009)
    field = np.maximum(field,-z)
    # A vertex at the mean crossing of each boundary cell. Quads wrap each sign change.
    sums = np.zeros((field.size,4),dtype='f')
    strides = np.array(field.strides)//field.itemsize
    quads = []
    for axis in range(3):
        low, high = np.moveaxis(field,axis,0)[:-1], np.moveaxis(field,axis,0)[1:]
        ids = np.array(np.nonzero((low<0)!=(high<0))).T
        i = tuple(ids.T)
        points = ids[:, np.argsort([axis]+[k for k in range(3) if k!=axis])]
        p = points.astype('f')
        p[:,axis] += low[i]/(low[i]-high[i])
        u,v = strides[(axis+1)%3],strides[(axis+2)%3]
        q = (points@strides)[:,None]-[0,u,u+v,v]
        q[low[i]>0] = q[low[i]>0,::-1]
        for k in q.T:
            sums[k,:3] += p
            sums[k,3] += 1
        quads.append(q)
    active = sums[:,3]>0
    v = origin+spacing*sums[active,:3]/sums[active,3:]
    v[:,2]=np.maximum(0,v[:,2])
    q = (np.cumsum(active)-1)[np.vstack(quads)]
    return v, np.vstack((q[:,[0,1,2]],q[:,[0,2,3]]))


def make(source, output):
    dog = GLB(source)
    if 'dog_walk' not in dog.original or len(dog.d['skins']) != 1:
        raise ValueError('Expected a village Shiba GLB with dog_walk animation')
    joints = {dog.nodes[n]['name']: i for i, n in enumerate(dog.d['skins'][0]['joints'])}
    dog.d['animations'] = list(dog.original.values())
    rng = np.random.default_rng(281)
    materials = [('Guard coat', .86), ('Leather', .58), ('Eye', .16), ('Catchlight', .25)]
    dog.d['materials'] = [
        dict(name=name, doubleSided=True, pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=r),
             emissiveFactor=[.65]*3 if i == 3 else [0]*3)
        for i, (name, r) in enumerate(materials)]
    chunks = [[] for _ in materials]
    cream, red, saddle = map(rgb, ['f6ecdc', 'b57543', '67351d'])

    def add(v, f, bone, color, hair=0, mat=0, flow=(0, 1, -.45)):
        x, y, z = v.T
        if callable(color):
            c = color(abs(x), y, z)
        else:
            c = np.tile(rgb(color), (len(v), 1))
        if bone in ('head','ear.L','ear.R'):
            # Taller occiput, shorter pinnae and more volume at the whisker pads.
            v = v.copy()
            v[:,2] += .044 + .073*(z-.466) - np.maximum(z-.54,0)*.25
            v[:,0] *= 1.055 + .055*np.clip((-y-.46)*18,0,1)
            v[:,1] += .011
            v[:,1] -= .018*np.clip((z-.56)*15,0,1)
        j = np.zeros((len(v), 4), dtype=np.uint16)
        w = np.zeros((len(v), 4))
        if bone == 'body':
            # Three continuous links per limb fade into the ribcage and pelvis.
            def smooth(t):
                a = t.clip(0,1)
                return a*a*(3-2*a)
            side = x > 0
            for sign, suffix in [(True,'.L'), (False,'.R')]:
                for fore, names, transitions in [
                    (True,['paw_front','wrist','fore','spine'],[(.019,.063),(.158,.246),(.232,.392)]),
                    (False,['paw_back','hock','shin','thigh'],[(.019,.063),(.085,.168),(.164,.27)])]:
                    mask = (side==sign)&((y<0)==fore)
                    j[mask]=[joints[k+suffix if k!='spine' else k] for k in names]
                    a,b,d = [smooth((z[mask]-lo)/(hi-lo)) for lo,hi in transitions]
                    w[mask] = np.stack((1-a,a-b,b-d,d),1)
            trunk = smooth((z-.174)/.18 + (.083-abs(x))*6 + np.maximum(0,.145-abs(y))*5)
            trunk *= smooth((z-.174)/.042)
            # The medial breastbone and central abdomen belong only to the trunk.
            trunk = np.maximum(trunk, smooth((.075-abs(x))/.035))
            trunk = np.maximum(trunk, smooth((.127-abs(y))/.07))
            for front in [True,False]:
                mask = ((y<0)==front)&(z>.174)
                # Interpolate a world-space leg attachment into the two trunk joints.
                leg = np.where(x[mask]>0, joints['fore.L' if front else 'thigh.L'],
                               joints['fore.R' if front else 'thigh.R'])
                j[mask,0] = leg
                j[mask,2:] = [joints['spine'],joints['pelvis']]
                share = smooth((y[mask]+.098)/.235)
                a = trunk[mask]
                distal = w[mask,1]
                if not front:
                    distal = w[mask,2].copy()
                    j[mask,1] = np.where(x[mask]>0,joints['shin.L'],joints['shin.R'])
                w[mask] = np.stack(((1-a)*(1-distal),(1-a)*distal,a*(1-share),a*share),1)
        elif isinstance(bone, str) and bone != 'curl':
            j[:, 0], w[:, 0] = joints[bone], 1.
        elif bone == 'curl':
            j[:, :3] = [joints['tail1'], joints['tail2'], joints['tail3']]
            w[:,2] = np.clip((.273-y)*13,0,1)*np.clip((z-.455)*15,0,1)
            w[:,0] = np.clip((.564-z)*10,0,1)*(1-w[:,2])
            w[:,1] = (1-w[:,0]-w[:,2]).clip(0,1)
        else:
            a, b, t = bone
            j[:, :2] = [joints[a], joints[b]]
            w[:, 1] = np.clip(t(x,y,z), 0, 1)
            w[:, 0] = 1 - w[:, 1]
        edge = v[f[:, 1:]] - v[f[:, :1]]
        normal = np.cross(edge[:, 0], edge[:, 1])
        n = np.zeros_like(v)
        for col in f.T:
            np.add.at(n, col, normal)
        n = unit(n)
        chunks[mat].append((v, n, c, j, w, f))
        if not hair:
            return
        # Area-weighted tapered guard hairs, leaning along the local surface.
        area = np.linalg.norm(normal, axis=1) / 2
        count = int(area.sum() * 63000)
        idx = f[rng.choice(len(f), count, p=area/area.sum())]
        bc = rng.dirichlet([1]*3, count)
        def sample(a):
            return np.einsum('ij,ijk->ik', bc, a[idx])
        root, coat, normal = sample(v), sample(c), unit(sample(n))
        direction = flow + rng.normal(0, .17, root.shape)
        if bone == 'body':
            lean = ((root[:,2]-.17)*6).clip(.1,1)
            direction[:,1] *= lean
            direction[:,2] -= 1-lean
            hair = (.005+.012*lean)[:,None]
        direction -= normal * np.sum(direction * normal, axis=1, keepdims=True)
        ray = unit(unit(direction) + .48 * normal)
        side = unit(np.cross(normal, ray)) * .00083
        tip = root + ray * rng.uniform(.45, 1.35, (count, 1)) * hair
        h = np.stack((root-side, root+side, tip), 1).reshape(-1,3)
        h[:,2] = np.maximum(0,h[:,2])
        brightness = rng.uniform(.36, 1.69, (count, 1))
        colors = np.stack([coat*brightness*k for k in (.86,.86,1.18)],1).reshape(-1,3)
        chunks[0].append((h, normal.repeat(3,0), colors, j[idx[:,0]].repeat(3,0),
                          (w[idx[:,0]] if bone=="body" else sample(w)).repeat(3,0), np.arange(count*3).reshape(-1,3)[:,::-1]))

    def surface(rows, *args, **kwargs):
        m, n = rows.shape[:2]
        a = np.arange((m-1)*n)
        b = a + 1 - n*((a+1)%n == 0)
        f = np.vstack([np.stack([a,b,b+n],1), np.stack([a,b+n,a+n],1)])
        add(rows.reshape(-1,3),f,*args,**kwargs)

    def tube(points, *args, count=24, res=3, **kwargs):
        # Local section frames with a consistent lateral axis around the curled tail.
        t = np.arange(len(points))
        p = PchipInterpolator(t, points)(np.linspace(0,t[-1],res*t[-1]+1))
        d = unit(np.gradient(p[:,:3],axis=0))
        v = unit(np.cross(d,[1,0,0]))
        if np.any(abs(d[:,0])>.97):
            v = unit(np.cross(d,[0,0,1]))
        u = np.cross(v,d)
        theta = np.arange(count)*2*np.pi/count
        rows = p[:,None,:3]+(u*p[:,3,None])[:,None,:]*np.cos(theta[:,None])
        rows += (v*p[:,-1,None])[:,None,:]*np.sin(theta[:,None])
        surface(rows,*args,**kwargs)

    def oval(pos, size, *args, yaw=0, count=24, **kwargs):
        a = np.linspace(-1.57,1.57,count//2+1)[:,None]
        b = np.arange(count)*2*np.pi/count
        x,y,z = np.broadcast_arrays(np.cos(a)*np.cos(b),np.cos(a)*np.sin(b),np.sin(a))
        rows = np.stack((x,y,z),2)*size
        co, si = np.cos(yaw), np.sin(yaw)
        rows = rows @ np.array([[co,si,0],[-si,co,0],[0,0,1]])
        surface(rows+pos,*args,**kwargs)

    def trunk(x,y,z):
        stripe = np.exp(-((x-.018)/.059)**2)
        coat = mix(red,saddle, .54*stripe + (z-.399)*4 + .065*np.cos(83*y+47*z))
        belly = (.26-z)*18 + np.clip((-y-.219)*14,0,1)*2.4
        inner = ((.056-x)*52 + (.288-z)*10)
        leg = (.157-z)*14 + (.07-x)*8
        urajiro = leg+((z-.14)*8).clip(0,1)*(np.maximum(inner,belly-(x-.037)*32)-leg)
        return mix(coat,cream,urajiro+.065*np.sin(82*y+56*z))
    v, f = envelope()
    add(v,f,'body',trunk,.012)
    tube([(0,-.185,.323,.107),(0,-.227,.372,.119),(0,-.262,.41,.119),
          (0,-.294,.473,.114),(0,-.322,.509,.083)],
         ('spine','neck',lambda x,y,z:(z-.327)*8),
         lambda x,y,z: mix(red,cream,(-y-z+.144)*17),.018,count=40,flow=(0,.3,-1))
    # Ox-blood leather band, piping, buckle and a small brass name tag.
    axis = unit(np.array([0.,-.69,.72]))
    center = np.array([0.,-.266,.414])
    def band(rows, color):
        tube([(*list(center+axis*d),r) for d,r in rows], 'neck',color,mat=1,count=60,res=2)
    band([(-.018,.115),(-.017,.124),(-.014,.127),(.014,.127),(.017,.124),(.018,.115)],'5a2018')
    for side in (-1,1):
        band([(side*.013-.001,.127),(side*.013,.128),(side*.013+.001,.127)],'8b5331')
    for s in (-1,1):
        for shift in (-.015,.015):
            tube([(s*.127,-.266+shift+.7*t,.414+shift-.7*t,.0025) for t in (-.025,.025)],
                 'neck','b89455',mat=1)
            tube([(s*.127,-.266+shift+.7*t,.414-shift+.7*t,.0025) for t in (-.024,.024)],
                 'neck','b89455',mat=1)
    oval((0,-.359,.319),(.005,.005,.02),'neck','b89251',mat=1)
    oval((0,-.359,.299),(.019,.005,.019),'neck','cd9d48',mat=1)
    tail = [(.259,.41,.047),(.305,.441,.055),(.337,.489,.06),(.319,.54,.064),
            (.291,.559,.067),(.242,.569,.064),(.203,.552,.054),(.199,.527,.05),
            (.22,.51,.04),(.235,.509,.019),(.254,.52,.001)]
    tube([(0,y,z,r) for y,z,r in tail],'curl',
         lambda x,y,z: mix(red,cream,(z-.532)*16+(.246-y)*6),
         .023,flow=(0,-1,.3),count=30)
    # Sloped stop, broad cheekbones, tapering muzzle and lower mandible.
    def face(x,y,z):
        base = mix(red,saddle,(z-.506)*7)
        brow = np.hypot((x-.046)/.029,(z-.516-.15*(x-.046))/.016)
        base = mix(base,cream,(1.04-brow)*.77*np.clip((-y-.398)*100,0,1))
        return mix(base,cream,(.462-z+.22*x-.013*np.cos(x*55))*54)
    tube([(0,y,z,w,h) for y,z,w,h in [
        (-.266,.477,.006,.008),(-.294,.479,.067,.065),(-.347,.471,.108,.098),
        (-.384,.472,.111,.093),(-.415,.467,.098,.082),(-.443,.465,.072,.062),
        (-.459,.458,.053,.048),(-.481,.451,.049,.044),(-.518,.446,.041,.036),
        (-.546,.446,.026,.021),(-.553,.448,.005,.006)]],
        'head',face,.007,count=68,res=6,flow=(0,1,-.2))
    oval((0,-.463,.421),(.049,.074,.026),'head','f5e5ca',.004)
    oval((0,-.545,.457),(.029,.018,.018),'head','261f1d',mat=2,count=44)
    tube([(0,-.562,.459,.001),(0,-.56,.447,.0014),(0,-.546,.43,.0016)],'head','2d211d',mat=1,count=8)
    for s, side in ((1,'.L'),(-1,'.R')):
        def limb(name):
            return name+side
        oval((s*.013,-.558,.46),(.008,.006,.0055),'head','090707',yaw=s*.4,mat=1)
        tube([(s*x,y,z,r) for x,y,z,r in [(.001,-.548,.43,.0016),(.022,-.534,.425,.0022),
              (.039,-.512,.422,.0022),(.048,-.484,.423,.002),(.063,-.454,.43,.001)]],
             'head','301e18',mat=1,count=10)
        for k in range(8):
            y = -.529 + (k%4)*.008
            x = .037 + (k%4)*.0037
            oval((s*x,y,.439+(k//4)*.008),(.0017,.0013,.0014),'head','6c4a35',count=10)
        for k in range(3):
            tube([(s*.035,-.518+k*.01,.44,.0005),(s*.06,-.532+k*.016,.435,.0004),
                  (s*(.088+.009*k),-.54+k*.02,.428-k*.007,.0001)],'head','583e2b',count=5)
        # Almond eyelids, warm irises and glossy black pupils.
        yaw=s*.52
        for x,y,z,w,r,h,color,m in [
            (.052,-.45,.489,.024,.011,.016,'3f281f',0),(.054,-.453,.489,.020,.012,.013,'170f0d',2),
            (.056,-.458,.489,.012,.009,.011,'542a12',2),(.057,-.461,.49,.008,.008,.009,'0e0a09',2),
            (.057-s*.003,-.468,.495,.0019,.0017,.0019,'fffaff',3)]:
            oval((s*x,y,z),(w,r,h),'head',color,yaw=yaw,mat=m)
        for k in [-1,1]:
            tube([(s*(.054+.020*t),-.465+.011*t,.489+.004*t+k*.012*(1-t*t),.0017)
                  for t in np.linspace(-1,1,7)],'head','241712',mat=1,count=8)
        tube([(s*x,y,z,w,r) for x,y,z,w,r in [
            (.061,-.339,.516,.048,.035),(.069,-.34,.552,.047,.032),(.078,-.343,.596,.033,.023),
            (.084,-.354,.635,.011,.011),(.084,-.355,.642,.001,.001)]],
            limb('ear'),lambda x,y,z:mix(red,rgb('683222'),(z-.56)*12),.006,flow=(0,.2,1))
        tube([(s*x,y,z,w,r) for x,y,z,w,r in [
            (.07,-.37,.542,.014,.003),(.07,-.37,.562,.031,.007),(.078,-.364,.593,.022,.006),
            (.084,-.366,.625,.002,.001)]],limb('ear'),
            lambda x,y,z:mix(rgb('523127'),cream,(.57-z)*19),.004,flow=(0,0,1))
        for x,y,b in [(.083,-.224,'paw_front'),(.086,.217,'paw_back')]:
            paw=limb(b)
            for t in [-1.5,-.5,.5,1.5]:
                offset=y-.055+.009*abs(t)
                oval((x*s+t*.016,offset-.016,.011),(.003,.006,.004),paw,'6b513c',count=12)
    prim = []
    for mat, parts in enumerate(chunks):
        offsets=np.cumsum([0]+[len(p[0]) for p in parts[:-1]])
        f=np.vstack([p[-1]+i for p,i in zip(parts,offsets)])
        v,n,c,j,w=(np.vstack(column) for column in list(zip(*parts))[:-1])
        def gl(a):
            return a[:,[0,2,1]]*[1,1,-1]
        att=dict(POSITION=dog.add(gl(v),'VEC3',limits=True),NORMAL=dog.add(gl(n),'VEC3'),
                 COLOR_0=dog.add(np.clip(c,0,1),'VEC3'),JOINTS_0=dog.add(j,'VEC4',5123),
                 WEIGHTS_0=dog.add(w,'VEC4'))
        prim.append(dict(attributes=att,indices=dog.add(f,'SCALAR',5125),material=mat))
    dog.d['meshes']=[dict(name='Shiba',primitives=prim)]
    output.parent.mkdir(parents=True,exist_ok=True)
    dog.save(output)


if __name__ == '__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source',type=Path)
    parser.add_argument('output',type=Path)
    args=parser.parse_args()
    if args.source.resolve()==args.output.resolve():
        parser.error('Use a separate output file')
    make(args.source,args.output)
