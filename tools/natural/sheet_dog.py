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
        (201,128,135,4),(208,120,146,15),(224,114,153,23),(244,105,157,31),
        (255,90,158,38),(272,66,159,48),(286,51,166,59),(311,45,202,69),
        (331,49,244,75),(357,73,275,81),(395,103,305,88),(428,130,330,92),
        (459,147,344,91),(512,158,346,88),(567,165,340,83),
        (623,158,324,79),(659,154,309,76),(693,152,309,80),
        (731,157,311,87),(770,164,298,79),(795,182,286,58),
        (813,202,272,36),(820,222,254,17),(822,235,241,3)]])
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
    return v, np.vstack((q[:,[0,1,2]],q[:,[0,2,3]]))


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
        mask=(eye<1.32)&(y<290)
        c[mask]=np.maximum(c[mask],[.41,.25,.125])
        c[(z<173)&(abs(x)<49)]=np.maximum(c[(z<173)&(abs(x)<49)],[.67,.53,.38])
        return np.clip(c*1.04,0,1)**2.2

    g=GLB()
    g.node('Shiba',mesh=0)
    rng=np.random.default_rng(304)
    materials=[('Coat',.84),('Nose',.31),('Eye',.15),('Catchlight',.2),('Lip',.55)]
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
            hair=(hair*lean*np.clip((root[:,1]-211)/130,.23,1))[:,None]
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

    add(*envelope(),hair=10)
    tube([(0,776,306,28),(1,785,338,34),(3,779,388,41),(4,745,414,46),
          (4,712,392,40),(6,711,366,30),(9,738,359,22),(9,750,367,2)],
          count=46,res=8,hair=19,flow=(0,-1,.15))
    oval((0,207,386),(13.8,10.8,9.2),'211f1f',1,count=50)
    tube([(0,197,386,.65),(0,201,378,1.1),(0,211,370,1.2)],'1b1815',4,count=10)
    for s in [-1,1]:
        tube([(s*x,y,z,w,r) for x,y,z,w,r in [
            (36,315,419,19,20),(42,312,444,23,27),(46,312,462,22,25),(49,308,485,14,19),
            (52,302,500,6,8),(53,299,502,.8,1)]],count=38,res=6,hair=4,flow=(0,.23,1))
        tube([(s*x,y,z,w,r) for x,y,z,w,r in [
            (41,290,447,4,2),(46,289,455,9,5),(47,286,466,12,5),(49,288,481,8,5),
            (52,293,496,2,2)]],'593623',count=24,hair=4,flow=(0,0,1))
        oval((s*6.6,198,388),(3.7,2.5,2.6),'0b0a09',1,yaw=.36*s)
        tube([(s*x,y,z,r) for x,y,z,r in [(1,209,370,1),(12,214,368,1.1),
              (22,226,366,1.25),(30,243,366,1.4),(35,255,369,1.05),(39,262,373,.45)]],
             '2e221e',4,count=10)
        for i in range(5):
            x=22+i*2.35
            y=224+i*5
            z=377+(i%2)*4
            oval((s*x,y,z),(1.25,1.35,1.2),'553722',4,count=10)
            tube([(s*x,y,z,.31),(s*(x+17),y-5,z+1,.24),(s*(x+33),y-9+i*4,z-4,.06)],
                 'a58461',4,count=5)
        for x,y,z,w,r,h,col,mat in [
            (31,264,413,12.5,7,9.1,'42291c',4),(32,262,413,11.2,7.3,8.1,'190f0a',2),
            (33,259,413,7.4,5.4,6.7,'613619',2),(34,257,413.5,5,4.5,5.6,'100b09',2),
            (34-2*s,253,416,1.2,1,1.1,'ffffff',3)]:
            oval((s*x,y,z),(w,r,h),col,mat,yaw=s*.58,count=32)
        for k in [-1,1]:
            tube([(s*(32+10*t),255.6+6*t+2*t*t,413+2*t+k*7.4*(1-t*t),1)
                  for t in np.linspace(-1,1,6)],'231a14',4,count=9)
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
