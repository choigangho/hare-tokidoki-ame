"""Build a skinned shorthair calico or mackerel tabby from the walking cat GLB.

python3 tools/natural/cat_detail.py /path/to/pets/cat.glb /tmp/calico.glb
python3 tools/natural/cat_detail.py /path/to/pets/cat.glb /tmp/tabby.glb --tabby
Requires NumPy, SciPy and the cat_walk output of pets.py. No external textures.
Specific to the cat_calico mesh and its 36-joint order. The old shell is trimmed
at the shoulders and hips, with procedurally skinned legs, paws and tail. The
stride, duration and cadence stay unchanged. This is a high-density preview
with overlapping body parts, not a watertight mesh or a runtime replacement.
"""
import argparse
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree
from scipy.interpolate import CubicSpline
from glb import GLB


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-10)


def smooth(x):
    t = np.clip(x, 0, 1)
    return t*t*(3-2*t)


def sculpt(points):
    x,y,z = points.T
    belly = np.exp(-((z-.019)/.125)**4)*smooth((y-.021)/.047)*smooth((.268-y)/.188)
    torso = smooth((z+.216)/.10)*smooth((.246-z)/.044)*smooth((y-.038)/.114)
    waist = np.exp(-((z-.049)/.07)**2)
    legs = smooth((.152-y)/.063)*(1-smooth((.053-y)/.03))
    head = smooth((-z-.178)/.05)*smooth((y-.2)/.07)
    ear = smooth((y-.34)/.064)
    new_x = x*(1-.341*torso-.072*waist*torso+.29*ear-.08*head)
    new_x -= legs*(x-.051*np.sign(x))*.14
    # Expand the short lower-leg region while maintaining the sole and spine.
    rise = smooth((y-.022)/.055)
    shift = np.exp(-((y-.085)/.13)**2)
    new_y = y+(.081+.014*waist)*rise*shift*(1-.85*smooth((-z-.160)/.072))+.024*belly+.015*ear
    new_z = z-.005*ear+.009*head
    return np.column_stack((new_x,new_y,new_z))


def refine(points):
    # One continuous map for the facial surface, eyelids, whiskers and nose.
    x,y,z = points.T
    skull = smooth((-z-.106)/.080)*smooth((y-.164)/.096)
    ear = smooth((y-.345)/.06)
    muzzle = np.exp(-((y-.274)/.025)**2-(x/.023)**2)*smooth((-z-.25)/.020)
    throat = np.exp(-((z+.163)/.055)**2)*smooth((y-.119)/.077)
    px = x*(1-.091*skull-.084*throat+.105*ear)
    py = y+.057*smooth((y-.026)/.154)-.079*skull*(y-.296)+.009*ear
    pz = z-.018*skull-.15*skull*(z+.220)+.001*muzzle
    # Lower the gaze as the cat watches the path, rounding the cheek transition.
    angle = .37*skull
    dy,dz = py-.357,pz+.203
    py = .357+dy*np.cos(angle)+dz*np.sin(angle)
    py -= .009*np.exp(-((y-.265)/.023)**2)*smooth((-z-.219)/.034)
    pz = -.203+dz*np.cos(angle)-dy*np.sin(angle)
    py -= .009*skull
    turn = .42*skull
    px,pz = px*np.cos(turn)+(pz+.193)*np.sin(turn), -.193+(pz+.193)*np.cos(turn)-px*np.sin(turn)
    shaped = np.column_stack((px,py,pz))
    v = points
    # Ease the skin into a cylindrical shaft below the elbow.
    for front,center_z in [(True,-.093),(False,.169)]:
        is_leg = (v[:,2]<-.043) if front else (v[:,2]>.12)
        selected = (v[:,1]<.157)&is_leg
        dx = v[selected,0]-.052*np.sign(v[selected,0])
        dz = v[selected,2]-center_z
        dist = np.hypot(dx,dz)
        radius = .021+.009*smooth((v[selected,1]-.093)/.068)
        blend = smooth((v[selected,1]-.027)/.041)*smooth((.157-v[selected,1])/.039)
        correction = (1-radius/np.maximum(.001,dist))*blend
        shaped[selected,0] -= dx*correction*.59
        shaped[selected,2] -= dz*correction*.76
    return shaped


def lift_rig(g,extra):
    # Shift the joint pivots with their bind positions and preserve the stride.
    inverse = g.read(g.d['skins'][0]['inverseBindMatrices']).copy()
    xyz = -inverse[:,12:15]
    shift = np.zeros_like(xyz)
    shift[:,1] = .057*smooth((xyz[:,1]-.026)/.154)
    shift[7,1] -= .018
    shift[34:36,1] -= .018
    shift[7,2] = -.018
    shift[34:36,2] = -.018
    shift[9:16,2] = extra*smooth((xyz[9:16,2]-.224)/.049)
    inverse[:,12:15] -= shift
    for parent in range(len(inverse)):
        for child in g.nodes[parent].get('children',[]):
            local = g.nodes[child]['translation']
            g.nodes[child]['translation'] = (np.array(local)+shift[child]-shift[parent]).tolist()
    g.d['skins'][0]['inverseBindMatrices'] = g.add(inverse,'MAT4')
    clip = g.original['cat_walk']
    for ch in clip['channels']:
        if ch['target']['path']=='translation':
            sampler = clip['samplers'][ch['sampler']]
            pos = g.read(sampler['output'])+shift[ch['target']['node']]
            sampler['output'] = g.add(pos,'VEC3')


def coat(v, tabby):
    x,y,z = v.T
    wool = np.sin(x*183+z*120)*np.cos(y*212)+.6*np.sin(z*326+x*287+y*98)
    base = np.tile([.91,.844,.726], (len(v),1))
    def spot(field, rgb):
        mask = smooth((field+.075*wool)*4+.5)[:,None]
        base[:] += mask*(rgb-base)
    # Asymmetric saddle and rump patches, a white bib and socks.
    spot(1-((z+.048)/.112)**2-((y-.254)/.098)**2-((x+.034)/.129)**2,
         [.61,.225,.053])
    spot(1-((z-.127)/.102)**2-((y-.267)/.133)**2-((x-.012)/.135)**2,
         [.038,.026,.023])
    spot(1-((z-.164)/.067)**2-((y-.201)/.077)**2-((x+.079)/.073)**2,
         [.62,.248,.059])
    spot(1-((z+.085)/.065)**2-((y-.278)/.075)**2-((x-.063)/.115)**2,
         [.029,.023,.023])
    spot((z-.218)*29,[.041,.03,.027])
    crown = np.minimum((-z-.143)*24,(y-.326+abs(x)*.5)*40)
    spot(crown,[.613,.221,.05])
    spot(np.minimum(crown,(x-.012)*45),[.037,.026,.021])
    spot(np.minimum.reduce([(-z-.211)*45,(.018-abs(x)-.45*(y-.303))*52,(y-.25)*40]),
         [.95,.888,.813])
    # Faint orange tabby markings.
    streak = np.maximum(0,np.cos(189*z+41*y+32*x+1.3*np.sin(55*y)))**4
    base *= 1-.28*(streak*(base[:,0]>2*base[:,1]))[:,None]
    if tabby:
        grey = np.tile([.156,.115,.073],(len(x),1))
        face = smooth((-z-.151)*35)
        body = 197*z+2*np.sin(38*y+9*z)+1.2*np.sin(55*y+43*z)+1.3*np.sin(93*z)
        cheek = 214*y+116*z+2*np.cos(32*x)
        brow = 362*abs(x)+9*np.sin(22*y+41*abs(x))
        pattern = np.where(z<-.163,np.where(y>.296,brow,cheek),body)
        pattern = np.where((y<.181)|(z>.248),np.where(z>.248,z*163,y*213),pattern)
        broken = .42*np.cos(76*y+22*z)*np.sin(66*z+13*x)
        bars = smooth((np.sin(pattern+.21*wool)+broken-.03)*1.12)
        grey *= (1-.876*bars[:,None])
        grey *= (1-.6*smooth((y-.257)/.041)*smooth((.06-abs(x))/.054)*(1-face))[:,None]
        bib = smooth((.192-y)*24)*smooth((.054-abs(x))*45)
        bib = np.maximum(bib,smooth((.303-y)*51)*smooth((-.192-z)*26))
        bib = np.maximum(bib,smooth((.072-y)*49))
        ring = np.hypot((abs(x)-.035)/.020,(y-.306)/.015)
        bib = np.maximum(bib,.61*smooth((1.44-ring)*3)*smooth((-z-.23)*49))
        grey *= 1+.20*wool[:,None]
        base = grey+([.781,.714,.621]-grey)*bib[:,None]
    # Follow the actual pinna surface, including its animated edge.
    t = (y-.364)/.045
    inside = np.minimum.reduce([t,1-t,1-abs(abs(x)-(.046+.019*t))/.018-.63*t,
                                (-z-.188)*100])
    spot(inside*1.5,[.61,.281,.218])
    return np.clip(base*(1+.043*wool[:,None]),.003,1)


def build(g, tabby=False):
    rng = np.random.default_rng(24)
    skin = g.d['meshes'][0]['primitives'][0]
    att = skin['attributes']
    v = sculpt(g.read(att['POSITION']))
    extra = .211 if tabby else .16
    original = g.read(att['POSITION'])
    # Retract the old legs into the ribcage. New limbs overlap under the coat.
    low = smooth((.11-original[:,1])/.053)
    hip = smooth((abs(v[:,2]-.03)-.066)/.039)
    v[:,1] = np.maximum(v[:,1], .145+.01*hip*low)
    v[:,0] *= 1-.34*hip*low
    v[:,2] = np.where(v[:,2]>.218,.218+.01*np.tanh((v[:,2]-.218)/.028),v[:,2])
    lift_rig(g,extra)
    tri = g.read(skin['indices']).reshape(-1,3).astype(int)
    normal = np.zeros_like(v)
    shaped = refine(v)
    a,b,c = shaped[tri].transpose(1,0,2)
    normals = np.cross(b-a,c-a)
    for idx in tri.T:
        np.add.at(normal,idx,normals)
    normal = unit(normal)
    tree = cKDTree(v)
    joints = g.read(att['JOINTS_0'])
    weights = g.read(att['WEIGHTS_0'])
    collapse = (original[:,1]<.116)|(original[:,2]>.209)
    joints[collapse,0] = np.where(v[collapse,2]<-.06,4,1)
    weights[collapse] = [1,0,0,0]
    att['JOINTS_0'] = g.add(joints,'VEC4',5123)
    att['WEIGHTS_0'] = g.add(weights,'VEC4')
    att['POSITION'] = g.add(shaped,'VEC3',limits=True)
    att['NORMAL'] = g.add(normal,'VEC3')
    att['COLOR_0'] = g.add(coat(v,tabby),'VEC3')
    att.pop('TANGENT',None)
    # Replace the game shader shells by explicit surfaces. Preserve the skin morphs.
    for name in ['Eyes','Whiskers','Fur','Shade']:
        g.nodes[g.ids[name]].pop('mesh')
        g.nodes[g.ids[name]].pop('skin')
    g.d['meshes'] = g.d['meshes'][:1]
    clip = g.original['cat_walk']
    clip['channels'] = [ch for ch in clip['channels']
                        if ch['target']['path']!='weights' or ch['target']['node']==g.ids['Skin']]
    g.d['animations'] = [clip]
    layers = {}
    def surface(name,verts,norms,faces,color,bind=7):
        direct = isinstance(bind,tuple)
        pts = verts.reshape(-1,3) if direct else refine(verts.reshape(-1,3))
        if direct:
            j,w = bind
        elif isinstance(bind,np.ndarray):
            j,w = joints[bind],weights[bind]
        else:
            j = np.tile([bind,0,0,0],(len(pts),1))
            w = np.tile([1.,0,0,0],(len(pts),1))
        layers.setdefault(name,[]).append((pts,norms.reshape(-1,3),faces,
                                            np.broadcast_to(color,pts.shape),j,w))

    def grid(n,m):
        k = np.arange(n*m).reshape(n,m)[:-1,:-1].ravel()[:,None]
        return np.vstack([k+[0,1,m],k+[1,m+1,m]])
    def oval(loc,size,color,bind=7,name='Velvet',taper=0):
        lat,lon = np.mgrid[-np.pi/2:np.pi/2:15j,0:2*np.pi:25j]
        d = np.stack([np.cos(lat)*np.cos(lon),np.sin(lat),np.cos(lat)*np.sin(lon)],2)
        d[:,:,0] *= 1+taper*d[:,:,1]
        surface(name,loc+d*size,unit(d/size),grid(15,25)[:,::-1],color,bind)

    def line(points,radius,color,bind=7):
        tangent = unit(np.gradient(points,axis=0))
        p = unit(np.cross(tangent,[0,0,1]))
        q = np.cross(tangent,p)
        t = np.linspace(0,2*np.pi,7)[None,:,None]
        d = np.cos(t)*p[:,None,:]+np.sin(t)*q[:,None,:]
        r = np.linspace(radius,radius*.19,len(points))[:,None,None]
        surface('Velvet',points[:,None,:]+r*d,d,grid(len(points),7),color,bind)

    brown = [.028,.013,.008]
    white = [.95,.906,.812]

    oval([0,.261,-.252],[.020,.017,.020],[.68,.61,.54])
    oval([0,.279,-.271],[.010,.007,.009],[.29,.104,.081],taper=.55)
    for sign in [-1,1]:

        oval([sign*.006,.279,-.278],[.0035,.0018,.0019],brown)
        t = np.linspace(0,1,18)
        line(np.array([sign*t*.014,.268-.011*np.sin(t*2.3),-.273+.005*t]).T,.00086,brown)
        for i in range(10):
            p = np.array([sign*(.021+.004*(i%3)),.261+.002*(i%6),-.268+.003*(i%3)])
            oval(p,[.00088]*3,[.105,.063,.04])
            line(p+t[:,None]*[sign*rng.uniform(.067,.110),rng.uniform(-.013,.024),-.023]
                 +t[:,None]**2*[0,-.01,rng.uniform(-.012,.028)],.00049,white)
        # Oriented almond surface with a convex cornea and raised lid.
        u,h = np.mgrid[-1:1:49j,-1:1:35j]
        for lid in [True,False]:
            scale = 1.15 if lid else 1.
            x = u*scale
            y = h*(1-u**2)**.76*scale
            depth = .005*(1-u*u)*(1-h*h)+(.00145 if not lid else 0)
            pts = np.stack([sign*(.032+.016*x),.304+.010*y+.003*x,
                            -.249+.005*x-.002*y-depth],2)
            n = unit(np.cross(np.gradient(pts,axis=1),np.gradient(pts,axis=0)))*sign
            r = np.hypot(x*1.31,y)
            spokes = np.sin(np.arctan2(y,x)*46+r*4)**2
            col = np.broadcast_to([.395,.281,.071],pts.shape).copy()
            col *= (.67+.4*spokes+.22*r-.23*y)[:,:,None]
            col[(x/.251)**2+(y/.86)**2<1]=[.004,.008,.005]
            col[r>.87]=[.052,.084,.035]
            col[((x+.23*sign)**2+(y-.37)**2)<.024]=[1,1,1]
            col[((x-.16*sign)**2+(y+.39)**2)<.006]=[.84,.94,.86]
            faces = grid(*x.shape)
            surface('Lids' if lid else 'Iris',pts,n,faces if sign==1 else faces[:,::-1],
                    [.049,.032,.021] if lid else col.reshape(-1,3))
        for i in range(4):
            p = np.array([sign*(.021+i*.005),.317+i*.001,-.249])
            line(p+t[:,None]*[sign*.027,.029+i*.004,-.007]+t[:,None]**2*[0,0,.018],
                 .00031,white)
    def tube(path, radii, bones, tail=False):
        # Section centres and radii are interpolated independently at the bends.
        knots = np.arange(len(path))
        u = np.linspace(0,len(path)-1,79)
        xyz = CubicSpline(knots,path)(u)
        r = CubicSpline(knots,radii)(u).clip(.0001)
        xyz[:,1] += .0026*smooth((.055-xyz[:,1])/.027)
        forward = unit(np.gradient(xyz,axis=0))
        side = unit(np.cross(forward, [1,0,0]))
        across = np.cross(side,forward)
        phi = np.linspace(0,2*np.pi,33)
        offset = np.cos(phi)[None,:,None]*across[:,None,:]*r[:,None,:1]
        offset += np.sin(phi)[None,:,None]*side[:,None,:]*r[:,None,1:]
        verts = xyz[:,None,:]+offset
        n = unit(np.cross(np.gradient(verts,axis=1),np.gradient(verts,axis=0)))
        f = grid(len(u),len(phi))
        uv = np.repeat(u,len(phi))
        pts = verts.reshape(-1,3)
        normal = n.reshape(-1,3)
        j = np.zeros((len(pts),4),int)
        w = np.zeros((len(pts),4))
        left = np.floor(uv).astype(int).clip(0,len(path)-2)
        j[:,0],j[:,1] = np.array(bones)[left],np.array(bones)[left+1]
        w[:,1] = smooth(uv-left)
        w[:,0] = 1-w[:,1]
        # A white sock and darker, narrow rings on the distal tail.
        def tint(q,p):
            if tail:
                tone = np.array([.147,.103,.068] if tabby else [.041,.032,.024])
                band = .37+.44*np.cos(4*q)**2 if tabby else .9
                return tone*np.broadcast_to(band,(len(p),))[:,None]*(1-.76*smooth((q-6.4)/.8))[:,None]
            x,y,z = p.T
            white = smooth((.098+.009*np.sin(85*x)-y)/.034)
            stripe = .41+.31*np.sin(144*y+23*z+2*np.sin(69*x)) if tabby else np.ones(len(x))
            pigment = np.array([.23,.164,.098]) if tabby else np.array([.87,.797,.74])
            blend = smooth((y-.165)/.073)[:,None]
            undercoat = pigment*stripe[:,None]*(1-white[:,None])+np.array([.834,.775,.68])*white[:,None]
            return undercoat*(1-blend)+coat(p,tabby)*blend
        surface('Contours',pts,normal,f,tint(uv,pts),(j,w))
        ids = rng.integers(0,len(pts),9000)
        root = pts[ids]
        axis = forward[ids//len(phi)]
        tip = root+unit(axis+.52*normal[ids]+rng.normal(0,.17,axis.shape))*rng.uniform(.003,.007,(len(ids),1))
        tip[:,1] = np.maximum(root[:,1]-.00015,tip[:,1])
        width = unit(np.cross(axis,normal[ids]))*.00037
        hair = np.stack([root-width,root+width,tip],1)
        shade = (tint(uv[ids],root)*rng.uniform(.57,1.37,(len(ids),1))).clip(0,1)
        surface('Coat',hair,np.repeat(normal[ids],3,0),np.arange(3*len(ids)).reshape(-1,3),
                np.repeat(shade,3,0),(np.repeat(j[ids],3,0),np.repeat(w[ids],3,0)))

    for s,base in [(-1,17),(1,26)]:
        tube([[s*x,y,z] for x,y,z in [
            (.032,.306,-.087),(.035,.263,-.103),(.041,.214,-.100),
            (.052,.177,-.083),(.052,.122,-.086),(.050,.075,-.091),
            (.050,.040,-.094),(.050,.017,-.105),(.050,.013,-.122),(.050,.012,-.135)]],
            [[.009,.009],[.029,.036],[.025,.032],[.021,.025],[.019,.021],
             [.019,.018],[.017,.018],[.021,.015],[.022,.013],[.001,.001]],
            [base-1,base,base,base+1,base+1,base+1,base+2,base+2,base+3,base+3])
        tube([[s*x,y,z] for x,y,z in [
            (.035,.323,.155),(.038,.278,.157),(.043,.224,.140),
            (.048,.18,.131),(.052,.143,.155),(.054,.093,.183),
            (.055,.051,.177),(.055,.023,.168),(.055,.014,.149),(.055,.012,.133)]],
            [[.009,.009],[.038,.052],[.034,.050],[.029,.039],[.023,.027],
             [.019,.02],[.016,.016],[.021,.019],[.022,.014],[.001,.001]],
            [1,base+4,base+4,base+5,base+5,base+6,base+6,base+6,base+7,base+7])
    tube([[0,.287,.194],[0,.293,.217],[0,.303,.251],[0,.317,.296],
          [-.004,.333,.337],[-.015,.347,.382],[-.036,.346,.420],
          [-.073,.331,.448],[-.101,.311,.459],[-.110,.302,.464]],
         [[r,r] for r in [.024,.024,.021,.019,.018,.017,.017,.017,.013,.001]],
         [8,10,12,13,13,14,14,15,15,15],True)

    # Seed fur on the skin, combing backwards on the back and down on the flanks.
    indices = rng.choice(len(tri),85000,p=np.linalg.norm(normals,axis=1)/np.linalg.norm(normals,axis=1).sum())
    uv = rng.dirichlet([1,1,1],len(indices))
    point = (v[tri[indices]]*uv[:,:,None]).sum(1)
    n = unit((normal[tri[indices]]*uv[:,:,None]).sum(1))
    x,y,z = point.T
    cheek = smooth((-z-.18)/.037)
    legs = smooth((.145-y)/.058)
    tail = smooth((z-.241)/.046)
    comb = unit(np.stack([x*cheek*13,-.63+cheek*.13+.67*tail,
                          .94-.87*legs+.13*cheek],1)+rng.normal(0,.13,(len(x),3)))
    axis = unit(comb-(comb*n).sum(1)[:,None]*n+.51*n)
    side = unit(np.cross(axis,n))*.00035
    length = rng.uniform(.003,.0089,len(point))*np.where((z<-.188)|(y<.076),.37,1)
    strand = np.stack([point-side,point+side,point+axis*length[:,None]],axis=1)
    tint = coat(point,tabby)*rng.uniform(.45,1.56,(len(point),1))
    surface('Coat',strand,np.repeat(n,3,axis=0),np.arange(len(point)*3).reshape(-1,3),
            np.repeat(tint.clip(0,1),3,axis=0),np.repeat(tree.query(point)[1],3))

    for name,parts in layers.items():
        pos,norm,idx,color,j,w = zip(*parts)
        bases = np.cumsum([0]+[len(p) for p in pos[:-1]])
        ids = np.vstack([f+b for f,b in zip(idx,bases)])
        attributes = dict(POSITION=g.add(np.vstack(pos),'VEC3',limits=True),
                          NORMAL=g.add(np.vstack(norm),'VEC3'),
                          JOINTS_0=g.add(np.vstack(j),'VEC4',5123),
                          WEIGHTS_0=g.add(np.vstack(w),'VEC4'),
                          COLOR_0=g.add(np.vstack(color),'VEC3'))
        mat = dict(name=name,doubleSided=True,
                   pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.17 if name=='Iris' else .86))
        g.d['materials'].append(mat)
        primitive = dict(attributes=attributes,indices=g.add(ids,'SCALAR',5125),
                         material=len(g.d['materials'])-1)
        g.node(name,'cat_calico',mesh=len(g.d['meshes']),skin=0)
        g.d['meshes'].append(dict(name=name,primitives=[primitive]))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source',type=Path)
    parser.add_argument('output',type=Path)
    parser.add_argument('--tabby', action='store_true')
    args = parser.parse_args()
    if args.source.resolve()==args.output.resolve():
        parser.error('Input and output must be different paths')
    model = GLB(args.source)
    if ('cat_walk' not in model.original or model.ids.get('head') != 7 or
            model.ids.get('Skin') != 36 or model.ids.get('earR') != 35):
        parser.error('Expected the cat_calico walk generated by pets.py')
    build(model,args.tabby)
    model.save(args.output)
