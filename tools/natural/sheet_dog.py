"""Build a static 3D Shiba from the four-view 1536 x 1024 sheet, in metres.

python3 tools/natural/sheet_dog.py shiba.png /tmp/shiba
Needs glb.py, NumPy, SciPy, Pillow and Blender 4.3.2 on PATH.
Saves dog.glb, dog.blend and dog.jpg. No input artwork is linked at runtime.
"""
import argparse
from pathlib import Path
import subprocess

import numpy as np
from PIL import Image
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import distance_transform_edt, map_coordinates
from glb import GLB


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


def rgb(code):
    return (np.array(list(bytes.fromhex(code))) / 255.) ** 2.2


def lip_profile(x,y,z):
    # The two whisker pads drape slightly over the mandible. The corners
    # disappear behind the cheeks at a steeper angle than the central cleft.
    u=np.arctan2(abs(x),262-y)
    line=364+1.4*np.exp(-(u/.23)**2)-1.9*np.exp(-((u-.79)/.5)**2)+4.4*np.clip((u-.86)/.59,0,1)**1.62
    extent=np.clip((1.43-u)/.44,0,1)*np.clip((z-336)/8,0,1)
    return z-line,extent


def refine_face(vertices,faces):
    # Refine the perioral surface. Split adjacent boundary triangles on the
    # same edges, so the transition to the neck does not open any cracks.
    for _ in range(2):
        centers=vertices[faces].mean(1)
        mask=(centers[:,1]<297)&(centers[:,2]>340)&(centers[:,2]<446)
        i=faces[mask]
        n=len(vertices)
        edges=np.vstack([i[:,[0,1]],i[:,[1,2]],i[:,[2,0]]])
        codes=np.unique(np.minimum(*edges.T)*n+np.maximum(*edges.T))
        mids=(vertices[codes//n]+vertices[codes%n])*.5
        vertices=np.vstack((vertices,mids))
        out=[]
        for a,b,c in [(0,1,2),(1,2,0),(2,0,1)]:
            code=np.minimum(faces[:,a],faces[:,b])*n+np.maximum(faces[:,a],faces[:,b])
            k=np.searchsorted(codes,code)
            split=(k<len(codes))&(codes[k.clip(0,len(codes)-1)]==code)
            if a==0:
                # Masks below are handled once after gathering all three edge IDs.
                all_edges=[]
            all_edges.append(np.where(split,n+k,-1))
        mids=np.stack(all_edges,1)
        count=(mids>=0).sum(1)
        out.append(faces[count==0])
        full=count==3
        out.append(mids[full])
        for a,b,c in [(0,1,2),(1,2,0),(2,0,1)]:
            one=(count==1)&(mids[:,a]>=0)
            two=(count==2)&(mids[:,b]<0)
            out.append(np.column_stack([faces[one,a],mids[one,a],faces[one,c]]))
            out.append(np.column_stack([mids[one,a],faces[one,b],faces[one,c]]))
            out.append(np.column_stack([faces[two,b],mids[two,c],mids[two,a]]))
            out.append(np.column_stack([faces[two,b],faces[two,c],mids[two,c]]))
            pick=full|two
            out.append(np.column_stack([faces[pick,a],mids[pick,a],mids[pick,c]]))
        faces=np.vstack(out)
    return vertices,faces


def envelope():
    # Coordinate convention for modelling: x is transverse, y along the side sheet,
    # z measured from the sole in pixels. One pixel is .54/504 m at export.
    spacing = 2.35
    origin = np.array([-122., 178., -7.])
    shape = (106, 287, 232)
    x, y, z = np.ogrid[tuple(slice(n) for n in shape)]
    x, y, z = (o + q.astype('f')*spacing for q, o in zip((x,y,z), origin))
    x = abs(x)

    def union(a,b,k):
        return np.minimum(a,b) - .25*k*np.maximum(0,1-abs(a-b)/k)**2

    def sections(coord, axis, anchors):
        a = np.asarray(anchors)
        center,r,w,h = PchipInterpolator(a[:,0],a[:,1:])(coord.clip(a[0,0],a[-1,0])).astype('f').transpose(3,0,1,2)
        distance = (np.sqrt(((x-center)/w)**2+((axis-r)/h)**2)-1)*np.minimum(w,h)
        return distance + abs(coord-coord.clip(a[0,0],a[-1,0]))

    # Side silhouette (along Y, with dorsal/ventral limits in sheet coordinates)
    # and lateral radii read from the matched top and frontal plates.
    body = sections(y,z,[(u,0,516-(t+b)*.5,w,(b-t)*.5) for u,t,b,w in [
        (201,130,138,6),(208,120,147,14),(224,113,150,22),(244,106,157,27),
        (255,90,159,38),(272,66,162,51),(286,51,175,65),(311,44,195,71),
        (331,49,244,75),(357,73,275,81),(395,103,305,88),(428,130,330,92),
        (459,147,344,91),(512,158,346,88),(567,165,340,83),
        (623,158,324,79),(659,154,309,76),(693,152,309,80),
        (731,157,311,87),(770,164,298,79),(795,182,286,58),
        (813,202,272,36),(820,222,254,17),(822,235,241,3)]])
    # Rounded whisker pads, lower jaw, zygomatic arches and orbital ridges.
    def oval_field(cx,cy,cz,w,r,h):
        return (np.sqrt(((x-cx)/w)**2+((y-cy)/r)**2+((z-cz)/h)**2)-1)*min(w,r,h)
    for part, soft in [
        ((13,227,376,16.2,24,14.5),4), ((0,241,359,19.4,26,9),4),
        ((41,287,383,25,33,28),11), ((28,270,429,18,11,6),6)]:
        body=union(body,oval_field(*part),soft)
    front = sections(z,y,[
        (10,52,396,16,17),(29,52,398,17,19),(61,52,397,18,19),
        (104,53,396,19,21),(149,54,398,21,23),(181,55,400,24,29),
        (209,55,396,28,38),(244,55,395,31,46),(280,52,397,28,43),
        (304,46,398,17,27),(322,45,399,3,6)])
    rear = sections(z,y,[
        (10,62,805,16,17),(31,62,806,16,18),(62,62,806,15,19),
        (92,63,809,17,21),(110,62,798,18,26),(131,63,782,23,35),
        (161,62,755,27,43),(202,58,746,33,62),(234,53,748,37,70),
        (262,47,749,37,68),(310,43,742,25,44),(332,40,739,4,7)])
    field = union(body,np.minimum(front,rear),25)
    for xx,yy in [(52,396),(62,805)]:
        def foot(cx,cy,cz,w,h,r):
            return (np.sqrt(((x-cx)/w)**2+((y-cy)/h)**2+((z-cz)/r)**2)-1)*r
        pad=foot(xx,yy-8,15,21,29,15)
        for k in [-1.5,-.5,.5,1.5]:
            pad=union(pad,foot(xx+k*10.6,yy-24+3*abs(k),9,6.7,13.6,10),1.7)
        field=union(field,pad,9)
    field=np.maximum(field,-z)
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
    v,faces=refine_face(v,np.vstack((q[:,[0,1,2]],q[:,[0,2,3]])))
    x,y,z=v.T
    h,gate=lip_profile(x,y,z)
    # Cut a lip groove through the muzzle and taper the lower jaw behind it.
    fold=gate*(3.3*np.exp(-(h/1.6)**2)+np.clip(-h/5,0,1)*3.2-1.05*np.exp(-((h-4.2)/3.3)**2))
    angle=np.arctan2(x,262-y)
    x-=fold*np.sin(angle)
    y+=fold*np.cos(angle)
    y+=np.exp(-(x/2.1)**2)*np.clip((z-363)/4,0,1)*np.clip((381-z)/6,0,1)*np.clip((222-y)/10,0,1)*2.2
    # Blend the face surface into an almond-shaped recessed eye socket.
    x,y,z=v.T
    u=abs(x)-26.1
    r=np.hypot(u/10.6,(z-413-.15*u)/5.2)
    weight=np.clip((2.25-r)/.93,0,1)*np.clip((299-y)/22,0,1)
    y+=weight*weight*(3-2*weight)*(263+.64*u+.28*(z-413)+1.9*(1.3-r)-.5*np.exp(-((r-1.42)/.39)**2)-y)
    return v,faces


def make(sheet, destination):
    pixels=np.asarray(Image.open(sheet).convert('RGB'),dtype='f')
    if pixels.shape!=(1024,1536,3):
        raise ValueError('Expected 1536 x 1024 Shiba reference')
    # Expand foreground colours in a temporary sampling buffer, avoiding grey fringes.
    foreground=(np.ptp(pixels,axis=2)>10)|(pixels.mean(2)<157)
    nearest=distance_transform_edt(~foreground,return_distances=False,return_indices=True)
    colors=pixels[tuple(nearest)]/255.
    def probe(u,v):
        return np.stack([map_coordinates(channel,[v,u],order=1,mode='nearest')
                         for channel in colors.transpose(2,0,1)],1)
    def coat(v,n):
        x,y,z=v.T
        side=probe(y,516-z)
        front=probe(1223+x,516-z)
        back=probe(1219-x*.92,1005-z*.935)
        top=probe(171+(y-196)*1.08,778+x*1.06)
        # Only use an end view when the feature actually faces that camera.
        def fade(t):
            return np.clip(t,0,1)
        nx,ny,nz=n.T
        f=fade(-ny*1.48-.12)*fade((435-y)*.028)
        r=fade(ny*1.53-.14)*fade((y-650)*.023)
        t=fade(nz*1.4-.28)*fade((z-250)/70)
        # The hind leg in front of the opposite leg must not borrow its pale inner fur.
        dy=np.interp(z,[0,70,103,160,220],[796,806,803,753,745])
        hind=fade((y-635)*.02)*fade((205-z)*.016)
        side+=hind[:,None]*(probe(.43*(y-dy)+dy,516-z)-side)
        f*=1-.57*fade((y-340)*.025)
        c=side.copy()
        for layer,alpha in [(front,f),(back,r),(top,t)]:
            c+=alpha[:,None]*(layer-c)
        # Exclude printed eyes and the ink on the jaw underneath the 3D inserts.
        eye=((abs(x)-31)/20)**2+((z-414)/16)**2
        blend=fade((1.45-eye)*1.6)*fade((292-y)/19)
        c+=blend[:,None]*(np.maximum(c,[.60,.39,.20])-c)
        c+=blend[:,None]*(np.array([.62,.46,.31])-c)*.55
        # Clean dark reprojections from the nose and lips beneath the sculpted muzzle.
        muzzle=fade((277-y)/38)*fade((397-z)/17)
        c+=muzzle[:,None]*(np.maximum(c,[.81,.75,.67])-c)
        brow=np.exp(-((abs(x)-27)/15)**2-((z-426)/7)**2)*fade((290-y)/14)
        c+=.24*brow[:,None]*(np.maximum(c,[.83,.70,.54])-c)
        # Backscatter falls off in the muzzle groove and under the pads.
        h,gate=lip_profile(x,y,z)
        cleft=gate*np.exp(-((h+.1)/1.34)**2)
        depth=np.clip(cleft*1.4,0,1)
        c+=depth[:,None]*(np.array([.16,.104,.077])-c)
        chin=gate*np.exp(-((h+3.6)/2.9)**2)
        c*=1-.15*chin[:,None]
        channel=np.exp(-(x/1.3)**2)*fade((z-362)/4)*fade((379-z)/7)*fade((218-y)/10)
        c+=channel[:,None]*(np.array([.24,.16,.12])-c)
        face=fade((341-y)/68)*fade((z-336)/40)
        c*=1-.075*face[:,None]
        # Re-register the frontal mask to the new stop and pads instead of
        # projecting the dark ink of the original eyes onto the new eyelids.
        ax=abs(x)
        central=fade((321-y)/43)*fade((z-335)/22)
        uv_x=1225+x*1.045
        uv_y=np.interp(z,[330,351,363,380,391,401,413,430,472],
                      [193,174,166,146,134,118,104,87,42])
        fur=probe(uv_x,uv_y)
        mask=np.maximum(fade((z-377)/24),fade((ax-24)/11))
        orbit=np.hypot((ax-26.1)/11,(z-413-.16*(ax-26.1))/6)
        w=central*mask*fade((orbit-1.12)*2)*.76
        c+=w[:,None]*(fur-c)
        forehead=np.exp(-((z-393)/10)**2)*fade((25-ax)/8)*central
        c+=forehead[:,None]*.57*(np.array([.71,.46,.27])-c)
        tear=np.exp(-((ax-16)/5)**2-((z-409)/5)**2)*central
        c+=tear[:,None]*.79*(np.array([.19,.115,.066])-c)
        flanks=np.exp(-((ax-29)/5)**2-((z-382)/13)**2)*central
        c+=flanks[:,None]*.44*(np.array([.69,.46,.27])-c)
        undernose=fade((213-y)/5)*fade((13-ax)/3)*fade((z-372)/4)*fade((393-z)/4)
        c+=undernose[:,None]*(np.array([.06,.04,.035])-c)
        c[(z<173)&(abs(x)<49)]=np.maximum(c[(z<173)&(abs(x)<49)],[.67,.53,.38])
        return np.clip(c*1.04,0,1)**2.2

    g=GLB()
    g.node('Shiba',mesh=0)
    rng=np.random.default_rng(304)
    materials=[('Coat',.84),('Nose',.31),('Eye',.31),('Catchlight',.2),('Lip',.55)]
    g.d['materials']=[dict(name=name,doubleSided=True,
        pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=roughness),
        emissiveFactor=[.72]*3 if i==3 else [0]*3) for i,(name,roughness) in enumerate(materials)]
    chunks=[[] for _ in materials]

    def add(v,f,color=None,mat=0,hair=0,flow=(0,1,-.42)):
        edge=v[f[:,1:]]-v[f[:,:1]]
        normal=np.cross(edge[:,0],edge[:,1])
        n=np.zeros_like(v)
        for col in f.T:
            np.add.at(n,col,normal)
        n=unit(n)
        if callable(color):
            c=color(v,n)
        else:
            c=coat(v,n) if color is None else np.tile(rgb(color),(len(v),1))
        chunks[mat].append((v,n,c,f))
        if not hair:
            return
        area=np.linalg.norm(normal,axis=1)/2
        count=int(area.sum()*.13)
        idx=f[rng.choice(len(f),count,p=area/area.sum())]
        bc=rng.dirichlet([1]*3,count)
        def sample(a):
            return np.einsum('ij,ijk->ik',bc,a[idx])
        root,base,normal=sample(v),sample(c),unit(sample(n))
        direction=flow+rng.normal(0,.13,root.shape)
        if color is None:
            z=root[:,2]
            lean=np.clip((z-105)/110,.12,1)
            direction[:,1]*=lean
            direction[:,2]-=1-lean
            eye_dist=np.hypot((abs(root[:,0])-27.5)/12,(z-413)/8)
            avoid=np.where(root[:,1]<290,np.clip(eye_dist-1.1,.03,1),1)
            facial=np.clip((root[:,1]-252)/157,.17,1)
            cheek=np.exp(-((abs(root[:,0])-59)/21)**2-((root[:,1]-300)/40)**2-((z-382)/37)**2)
            direction[:,2]-=.2*cheek
            hair=(hair*lean*facial*avoid+5*cheek)[:,None]
        direction-=normal*np.sum(direction*normal,axis=1,keepdims=True)
        ray=unit(unit(direction)+.44*normal)
        side=unit(np.cross(normal,ray))*.52
        tip=root+ray*rng.uniform(.48,1.4,(count,1))*hair
        h=np.stack((root+side,root-side,tip),1).reshape(-1,3)
        h[:,2]=np.maximum(0,h[:,2])
        brightness=rng.uniform(.56,1.54,(count,1))
        c=np.stack([base*brightness*k for k in (.86,.86,1.14)],1).reshape(-1,3)
        chunks[0].append((h,normal.repeat(3,0),c,np.arange(count*3).reshape(-1,3)))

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

    skin,triangles=envelope()
    add(skin,triangles,hair=10)
    tube([(0,776,306,28),(1,785,338,34),(3,779,380,40),(4,745,400,43),
          (4,712,382,39),(6,711,357,30),(9,738,350,22),(9,750,358,2)],
          count=46,res=8,hair=10,flow=(0,-1,.15))
    # Rounded trapezoid rhinarium with a shallow central groove, textured surface
    # and recessed nostrils. The nose profile slopes backwards toward the lips.
    def nose_color(v,n):
        x,y,z=v.T
        slot=np.hypot((abs(x)-6.8)/4,(z-381+.35*(abs(x)-6.8))/2.1)
        a=rng.uniform(.62,1.25,(len(v),1))
        a*=1-.92*np.clip((1.37-slot)*2.8,0,1)[:,None]
        return a*rgb('272423')
    theta=np.linspace(0,2*np.pi,84,endpoint=False)
    rings=[]
    for h in np.linspace(-.999,.999,40):
        r=(1-h*h)**.38
        x=(13.4+2.9*h)*r*np.cos(theta)
        y=205.9-3.6*h+10.6*r*np.sin(theta)
        z=380.8+10.4*h+0*x
        gap=np.exp(-((abs(x)-6.8)/3.7)**2-((z-381+.35*(abs(x)-6.8))/2.1)**2)
        y+=np.clip((205-y)/5,0,1)*(3.3*gap+.61*np.exp(-x*x/1.2))
        rings.append(np.column_stack((x,y,z)))
    surface(np.array(rings),nose_color,1)
    for s in [-1,1]:
        # Concave pinna with hair-lined rim and deep concha on the front surface.
        rows=[]
        profile=[[422,39,314,20,20],[446,44,310,24,25],[459,47,309,22,25],
                 [477,50,306,17,21],[492,53,300,11,15],[502,54,294,4,6],[503,54,294,.7,1]]
        interp=PchipInterpolator(np.array(profile)[:,0],np.array(profile)[:,1:])
        for h in np.linspace(422,503,44):
            cx,cy,w,d=interp(h)
            u=np.cos(theta)
            x=cx*s+w*u
            depth=np.sin(theta)
            bowl=np.clip((h-439)/21,0,1)*np.clip((503-h)/10,0,1)
            y=cy+d*depth+s*u*w*.26+np.maximum(-depth,0)**6*15*bowl
            z=h+1.2*u*s
            rows.append(np.column_stack((x,y,z)))
        def ear_color(v,n):
            x,y,z=v.T
            cx,cy,w,d=interp(z.clip(422,503)).T
            u=(abs(x)-cx)/w
            inner=np.clip((cy-y)/6,0,1)*np.clip((z-443)/16,0,1)*np.clip((501-z)/7,0,1)
            recess=np.clip((.81-abs(u))/.49,0,1)*inner
            c=coat(v,n)
            c+=inner[:,None]*(rgb('d9b688')-c)*.52
            c+=recess[:,None]*(rgb('65412c')-c)
            return c
        surface(np.array(rows),ear_color,0,5,flow=(0,-.22,1))

        oval((s*6.6,198.8,381.2),(3.1,1.1,1.85),'060505',4,yaw=s*.26,count=18)
        for i in range(6):
            x=26+i*1.06
            y=218+i*4.25
            z=372+(i%2)*5+i*.42
            oval((s*x,y,z),(1.,1.15,.96),'705342',4,count=10)
            tube([(s*x,y,z,.12),(s*(x+11),y-4,z+2-i*.46,.095),(s*(x+29),y-9+i*5,z+6-i*3.6,.025)],
                 'bc9e79',4,count=5)
        # A slightly hooded upper lid and a rounder lower rim meet at a
        # recessed tear duct. The transition into the orbit is a skin fold.
        t=s*theta
        def aperture(t):
            a=np.cos(t)
            b=np.sin(t)
            u=9.6*a
            v=b*(.58+.42*abs(b))*np.where(b>0,4.9,5.25)+.15*u-.94*a*a-1.28*np.maximum(-a,0)**3
            return u,v
        def eye_at(u,v):
            return 263+.64*u+.28*v-3.9+.026*(u*u+v*v)
        def cornea(t,r):
            u,v=aperture(t)
            return np.stack([s*(26.1+u*r),eye_at(u*r,v*r),413+v*r],-1)
        def iris_color(v,n):
            x=abs(v[:,0])-25.4
            h=v[:,2]-413.5
            a=np.arctan2(h,x)
            r=np.hypot(x*1.16,h)
            pupil=np.clip((r-3.41)*2.2,0,1)
            iris=pupil*np.clip((7.25-r)*1.4,0,1)
            fibers=.83+.11*np.cos(79*a+1.5*r)+.08*np.sin(48*a-r)
            light=np.clip(.54-.095*h,.15,1.35)
            return rgb('100d0b')+iris[:,None]*(light*fibers)[:,None]*rgb('54351b')
        surface(np.array([cornea(t,r) for r in np.linspace(1,.001,42)]),iris_color,2)
        u,v=aperture(t)
        arc=np.sin(t)
        rows=[]
        for step in np.linspace(0,1,15):
            a=u*(1+step*.28)
            b=v+arc*step*np.where(arc>0,4.6,3.6)
            start=eye_at(u,v)
            end=263+.64*a+.28*b+1.28
            depth=start+step*(end-start)-np.sin(step*np.pi)*np.where(arc>0,1.55,1.08)
            rows.append(np.stack((s*(26.1+a),depth,413+b),1))
        def lid_color(v,n):
            c=coat(v,n)
            band=np.linspace(0,1,len(rows)).repeat(len(t))
            wet=np.clip((.42-band)*4,0,1)
            c+=wet[:,None]*(rgb('392518')-c)
            return c
        surface(np.array(rows[::-1]),lambda v,n:lid_color(v[::-1],n[::-1])[::-1],0)
        for dx,dz,r in [(-2.2,1.36,.73),(-.6,1.54,.34)]:
            oval((s*26.1+dx,eye_at(dx*s,dz)-.13,413+dz),(r,.61*r,.8*r),'fffbed',3,yaw=.44*s,count=14)
        for x,y in [(52,396),(62,805)]:
            for t in [-1.5,-.5,.5,1.5]:
                oval((s*x+t*10.6,y-36.5+3*abs(t),4.4),(2.4,4.8,3),'6a5240',4,count=14)
    height=max(part[0][:,2].max() for pieces in chunks for part in pieces)*.54/504
    primitives=[]
    for mat,parts in enumerate(chunks):
        offsets=np.cumsum([0]+[len(p[0]) for p in parts[:-1]])
        indices=np.vstack([p[-1]+i for p,i in zip(parts,offsets)])
        v,n,c=(np.vstack(column) for column in list(zip(*parts))[:-1])
        v=(v-[0,514,0])*(.54/504)
        v[:,2]*=.54/height
        def gl(a):
            return a[:,[0,2,1]]*[1,1,-1]
        attr=dict(POSITION=g.add(gl(v),'VEC3',limits=True),NORMAL=g.add(gl(n),'VEC3'),
                  COLOR_0=g.add(np.clip(c,0,1),'VEC3'))
        primitives.append(dict(attributes=attr,indices=g.add(indices,'SCALAR',5125),material=mat))
    g.d['meshes']=[dict(name='Shiba • neutral',primitives=primitives)]
    g.save(destination/'dog.glb')


BLENDER = r"""
import bpy
import sys
from pathlib import Path
from mathutils import Vector
root=Path(sys.argv[sys.argv.index('--')+1]).resolve()
work=root/'dog_work'
samples=int(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
bpy.ops.import_scene.gltf(filepath=str(root/'dog.glb'))
dog=next(o for o in sc.objects if o.type=='MESH')
for poly in dog.data.polygons:
    poly.use_smooth=True
sc.render.engine='CYCLES'
sc.cycles.samples=samples
sc.cycles.max_bounces=3
sc.cycles.use_denoising=False
sc.render.resolution_x=640 if samples>4 else 460
sc.render.resolution_y=512 if samples>4 else 368
sc.render.resolution_percentage=100
sc.world=bpy.data.worlds.new('sky')
sc.world.color=(.74,.8,.92)
sc.view_settings.view_transform='AgX'
sc.view_settings.look='AgX - Medium High Contrast'
center=Vector((0,0,.264))
bpy.ops.object.camera_add()
sc.camera=cam=bpy.context.object
cam.data.type='ORTHO'
for co,en,sz,color in [((.8,-1.6,2),58,1.6,(1,.94,.84)),((-1,1.4,1.4),108,1.2,(1,.84,.6))]:
    bpy.ops.object.light_add(type='AREA',location=center+Vector(co))
    obj=bpy.context.object
    obj.rotation_euler=(center-obj.location).to_track_quat('-Z','Y').to_euler()
    obj.data.energy=en
    obj.data.size=sz
    obj.data.color=color
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.0001))
m=bpy.data.materials.new('Studio floor')
m.diffuse_color=(.4,.37,.32,1)
bpy.context.object.name='Studio floor'
bpy.context.object.data.materials.append(m)
bpy.ops.object.select_all(action='DESELECT')
dog.select_set(True)
bpy.context.view_layer.objects.active=dog
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        space=area.spaces.active
        space.shading.color_type='VERTEX'
        space.shading.light='STUDIO'
        space.overlay.show_overlays=False
        space.region_3d.view_perspective='CAMERA'
        space.region_3d.view_distance=1.5
        space.region_3d.view_location=center
        space.region_3d.view_camera_zoom=9
for i,(direction,size,target) in enumerate([
 ((1.3,-1.05,.26),.84,center),((2,0,0),.8,center),((0,-2,0),.79,center),
 ((-1.25,1.16,.27),.83,center),((0,2,0),.79,center),((1.15,-1.82,.15),.375,Vector((0,-.237,.401)))]):
    cam.location=target+Vector(direction)
    cam.data.ortho_scale=size
    cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=str(work/(str(i)+'.png'))
    if i==0 and samples>4:
        sc.render.filepath='//dog_render.png'
        bpy.context.preferences.filepaths.save_version=0
        bpy.ops.wm.save_as_mainfile(filepath=str(root/'dog.blend'),compress=True)
        sc.render.filepath=str(work/'0.png')
    bpy.ops.render.render(write_still=True)
"""
if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('sheet',type=Path)
    parser.add_argument('destination',type=Path)
    parser.add_argument('--mesh-only',action='store_true')
    args=parser.parse_args()
    args.destination.mkdir(parents=True,exist_ok=True)
    make(args.sheet,args.destination)
    if not args.mesh_only:
        work=args.destination/'dog_work'
        work.mkdir(exist_ok=True)
        subprocess.run(['blender','-b','-t','2','--python-exit-code','1','--python-expr',
                        BLENDER,'--',str(args.destination),'16'],check=True)
        page=Image.new('RGB',(1932,1030),'#37382f')
        for i in range(6):
            with Image.open(work/f'{i}.png') as frame:
                page.paste(frame,(646*(i%3),518*(i//3)))
        page.save(args.destination/'dog.jpg',quality=96)
