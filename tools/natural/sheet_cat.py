"""Create a static cat mesh from the four-view tabby guide.

python3 tools/natural/sheet_cat.py path/to/cat.png out_folder
Requires NumPy, SciPy, Pillow and Blender 4.3 on PATH. Uses the layout of the
provided sheet. Positions below refer to a normalized 1350 x 900 design grid.
"""
import os
import sys
from pathlib import Path

import numpy as np


def unit(v):
    return v / np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)


def smooth(t):
    t = np.clip(t,0,1)
    return t*t*(3-2*t)


def sculpt():
    from scipy.interpolate import PchipInterpolator
    # Smooth union in a distance volume. Only visit each part's bounding box.
    h = 1.43
    start = np.array([110,0,-83],np.float32)
    field = np.full((578,330,118),200,np.float32)
    def add(lo,hi,fn,k):
        l = np.maximum(0,np.floor((np.asarray(lo)-start)/h).astype(int))
        r = np.minimum(field.shape,np.ceil((np.asarray(hi)-start)/h).astype(int))
        sl = tuple(slice(a,b) for a,b in zip(l,r))
        coords = np.ogrid[sl]
        x,y,z = [start[i]+a.astype('f')*h for i,a in enumerate(coords)]
        a = field[sl]
        b = fn(x,y,abs(z))
        a[:] = np.minimum(a,b)-np.maximum(0,k-abs(a-b))**2/(4*k)
    def oval(c,s,k):
        def fn(x,y,z):
            return (np.sqrt(sum(((p-a)/b)**2 for p,a,b in zip((x,y,z),c,s)))-1)*min(s)
        lower=np.array(c)-s-2*k
        lower[2]=-c[2]-s[2]-2*k
        add(lower,np.array(c)+s+2*k,fn,k)
    def loft(rows,along_x,k):
        d = np.array(rows,float)
        interp = PchipInterpolator(d[:,0],d[:,1:])
        def fn(x,y,z):
            u,v = (x,y) if along_x else (y,x)
            a,b,r,s = np.moveaxis(interp(u.clip(d[0,0],d[-1,0])).astype('f'),-1,0)
            return np.maximum((np.sqrt(((v-a)/r)**2+((z-b)/s)**2)-1)*np.minimum(r,s),
                              np.maximum(d[0,0]-u,u-d[-1,0]))
        lo,hi = d[0,0]-k,d[-1,0]+k
        v,w = min(d[:,1]-d[:,3])-k*2,max(d[:,1]+d[:,3])+k*2
        add((lo,v,-83) if along_x else (v,lo,-83),
            (hi,w,83) if along_x else (w,hi,83),fn,k)
    # Profile station, centre height, lateral shift, sagittal and lateral radii.
    loft([(140,109,0,2,3),(146,104,0,20,24),(159,99,0,35,43),
          (187,98,0,49,55),(211,100,0,52,54),(234,111,0,57,49),
          (255,135,0,71,50),(280,174,0,86,60),(311,194,0,86,66),
          (366,205,0,80,64),(423,207,0,80,62),(500,203,0,79,60),
          (550,199,0,79,56),(600,202,0,82,62),(651,200,0,76,62),
          (690,190,0,55,45),(713,185,0,27,24),(720,185,0,3,4)],True,9)
    # The bridge and two cheek pads join the cranium continuously.
    oval([153,117,0],[19,22,19],6)
    oval([150,133,10],[15,12,14],5)
    oval([160,140,0],[16,10,17],5)
    loft([(14,181,54,1,1),(20,184,52,6,5),(38,193,46,15,13),
          (57,201,40,18,17),(74,204,37,14,13),(82,203,36,4,5)],False,6)
    # Front leg, shoulder to wrist. Near and far paws share the same rest pose.
    loft([(140,326,32,6,5),(181,320,35,38,25),(224,322,35,46,29),
          (272,331,33,39,26),(317,331,31,29,21),(365,329,28,22,18),
          (400,324,26,19,17),(427,319,25,18,17),(441,315,25,9,11)],False,14)
    loft([(144,633,33,7,5),(177,640,35,52,28),(225,646,36,66,32),
          (276,640,36,52,29),(310,652,37,45,24),(349,686,39,34,20),
          (364,694,39,29,18),(391,687,39,23,16),(427,668,39,18,15),
          (442,663,39,9,9)],False,15)
    for x,z in [(310,25),(663,39)]:
        oval([x+3,436,z],[22,13,17],5)
        for i in range(-1,2):
            oval([x-12+abs(i)*3,439,z+i*11],[12,11,8.6],2.2)
    # Tapered tail with rings perpendicular to a curved centreline.
    from scipy.interpolate import CubicSpline
    tail=CubicSpline(np.arange(9),[[662,165,26],[707,179,23],[739,218,21],
        [763,275,20],[787,333,19],[818,371,18],[863,398,17],[893,410,14],[901,413,8]])
    for x,y,r in tail(np.linspace(0,8,63)):
        oval([x,y,0],[r,r,r],2.1)
    return surface_nets(field,h,start)


def surface_nets(field,h,start):
    # One vertex per intersected cube. Each crossing edge connects four cubes.
    from scipy.sparse import coo_matrix
    inside = field<0
    crossings = []
    corners = []
    for axis in range(3):
        edges = np.stack(np.where(np.diff(inside,axis=axis)),axis=1).astype('i')
        a,b,c = np.roll(np.eye(3,dtype='i'),axis,axis=1)
        rings = edges[:,None,:]-np.array([b+c,c,b,[0,0,0]])[[0,1,3,2]]
        flip = inside[tuple(edges.T)]
        rings[flip] = rings[flip,::-1]
        lo,hi = field[tuple(edges.T)],field[tuple((edges+a).T)]
        crossings.append(edges+(lo/(lo-hi))[:,None]*a)
        corners.append(np.ravel_multi_index(tuple(rings.transpose(2,0,1)),field.shape))
    ids,idx = np.unique(np.vstack(corners),return_inverse=True)
    f = idx.reshape(-1,4).astype('i')
    merge = coo_matrix((np.ones(f.size),(f.ravel(),np.repeat(np.arange(len(f)),4))),
                       shape=(len(ids),len(f))).tocsr()
    v = (merge@np.vstack(crossings))/merge.sum(axis=1).A
    v = v*h+start
    i,j = f.ravel(),np.roll(f,1,axis=1).ravel()
    adj = coo_matrix((np.ones(len(i)),(i,j)),shape=(len(v),len(v))).tocsr()
    count = adj.sum(axis=1).A
    for _ in range(3):
        v = .48*v+.52*(adj@v)/count
    return v,f


def pigments(path,v,n):
    from PIL import Image
    from scipy.ndimage import map_coordinates,distance_transform_edt,binary_erosion
    im=np.asarray(Image.open(path).convert('RGB').resize((1350,900),Image.Resampling.LANCZOS))/255.
    # Propagate the coat across the silhouette, avoiding grey fringes at seams.
    mask=(im.max(2)-im.min(2)>.055)|(im.mean(2)<.63)
    mask=binary_erosion(mask,iterations=2)
    ids=distance_transform_edt(~mask,return_distances=False,return_indices=True)
    padded=im[tuple(ids)]
    def sample(u,w):
        return np.array([map_coordinates(ch,[w,u],order=1,mode='nearest')
                         for ch in padded.transpose(2,0,1)]).T
    x,y,z=v.T
    nx,ny,nz=n.T
    # A single front projection crosses the eye sockets. Side image is masked
    # here to prevent duplicate pupils when the forehead curves out of view.
    face=smooth((195-x)/29)*smooth((174-y)/34)
    ear=smooth((80-y)/26)*smooth((238-x)/28)
    side=sample(x,y)
    front=sample(1110+z,y)
    rear=sample(1107-z,451+.953*y)
    back=sample(105+(x-130)*1.055,678+z)
    upper=smooth((-ny-.46)/.51)*smooth((239-y)/100)*smooth((x-237)/51)*smooth((750-x)/60)
    frontal=np.maximum(face,np.maximum(smooth((-nx-.38)/.59)*smooth((320-x)/74),
                                     ear*smooth((-nx+.47)/1.2)))
    behind=smooth((nx-.37)/.62)*smooth((x-583)/67)*smooth((766-x)/51)
    c=side+(back-side)*upper[:,None]
    c+=(front-c)*frontal[:,None]
    c+=(rear-c)*behind[:,None]
    # Both fore and hind paws have white socks, even where the reference paper
    # and white fur are indistinguishable.
    white=smooth((y-419)/14)*smooth((738-x)/40)
    c+=(np.array([.91,.89,.858])-c)*white[:,None]
    c=np.clip(c,.022,.99)
    return np.where(c<.04045,c/12.92,((c+.055)/1.055)**2.4)


def meshes(path):
    from scipy.spatial import cKDTree
    v,f = sculpt()
    x,y,z=v.T
    # Pinna bowls, brow ridge and a shallow depression for each cornea.
    bowl=((abs(z)-44)/12)**2+((y-45)/22)**2
    v[:,0]+=8*np.exp(-bowl)*smooth((200-x)/8)
    eye=((abs(z)-23.5)/13)**2+((y-96)/10)**2
    v[:,0]+=2.6*np.exp(-eye)*smooth((173-x)/13)
    a,b,c,d=v[f].transpose(1,0,2)
    normals=np.cross(d-b,c-a)
    n=np.zeros_like(v)
    for k in f.T:
        np.add.at(n,k,normals)
    n=unit(n)
    colors=pigments(path,v,n)
    rng=np.random.default_rng(82)
    pieces=[]
    # Input coordinates are side-view x, down y and lateral z. Blender looks -Y.
    def put(name,p,faces,tint,normal=None):
        points=p.reshape(-1,3)
        pieces.append((name,points,faces,np.broadcast_to(tint,points.shape),
                       np.zeros_like(points) if normal is None else normal))
    put('Pelt',v,f,colors,n)

    def grid(m,k):
        j=np.arange(m*k).reshape(m,k)[:-1,:-1].ravel()[:,None]
        return j+[0,1,k+1,k]

    def pearl(name,center,r,color,taper=0):
        lat,lon=np.mgrid[-np.pi/2:np.pi/2:19j,0:2*np.pi:33j]
        off=np.stack([np.cos(lat)*np.cos(lon),np.sin(lat),
                      np.cos(lat)*np.sin(lon)*(1-taper*np.sin(lat))],2)
        put(name,center+off*r,grid(19,33)[:,::-1],color)

    def thread(p,r,color):
        t=unit(np.gradient(p,axis=0))
        cross=unit(np.cross(t,[0,1,0]))
        ortho=np.cross(t,cross)
        angle=np.linspace(0,2*np.pi,6)[None,:,None]
        off=cross[:,None]*np.cos(angle)+ortho[:,None]*np.sin(angle)
        p=p[:,None]+off*np.linspace(r,.043,len(p))[:,None,None]
        put('Filaments',p,grid(len(p),6)[:,::-1],color)

    # The face is rounded. Interpolate its actual depth before raising eyelids.
    mask=(x<180)&(y>68)&(y<151)
    tree=cKDTree(v[mask,1:])
    def depth(py,pz):
        ds,j=tree.query(np.stack([py,pz],-1),k=10)
        weights=1/(ds+.7)**2
        return (v[mask,0][j]*weights).sum(-1)/weights.sum(-1)
    for s in [-1,1]:
        u,w=np.mgrid[-1:1:49j,-1:1:33j]
        for rim in [True,False]:
            r=1.13 if rim else 1
            py=96-2.9*r*u+7.35*r*w*(1-u*u)**.72
            pz=s*(23.5+9.8*r*u)
            px=depth(py,pz)-(1.2 if rim else 2.05)-3.1*(1-u*u)*(1-w*w)
            p=np.stack([px,py,pz],2)
            a0=np.arctan2(py-96,pz-s*23.5)
            dist=np.hypot((py-96)/8,(pz-s*23.5)/8)
            tint=np.array([.48,.33,.074])*(.79+.16*np.sin(a0*55+dist*5)+.25*dist)[:,:,None]
            tint[dist>1.01]=[.044,.022,.013]
            tint[((pz-s*23.5)/2.55)**2+((py-96)/6.9)**2<1]=[.004,.004,.003]
            tint[(py-93.3)**2+(pz-s*23.5+1.9)**2<1.45]=[1,1,1]
            indices=grid(*u.shape)
            put('Lids' if rim else 'Iris',p,indices if s>0 else indices[:,::-1],
                [.018,.009,.006] if rim else tint.reshape(-1,3))
        t=np.linspace(0,1,17)[:,None]
        for i in range(13):
            yy=124+i%5*2.25
            zz=s*(11+2.8*(i%4))
            x0=depth(np.array(yy),np.array(zz))
            pts=np.array([x0+1,yy,zz])+t*[-rng.uniform(-4,12),rng.uniform(-19,23),s*rng.uniform(35,49)]
            pts+=t*t*[7,rng.uniform(4,23),0]
            thread(pts,.39,[.91,.83,.7])
        for i in range(4):
            thread([155,83,s*22]+t*[-22,-26,s*(5+i*4)]+t*t*[-6,-3,0],.28,[.84,.75,.65])
        pearl('Nostrils',[130.5,124,s*5],[1.1,1.3,2],[.018,.009,.008])
        line=130+6*np.sin(t[:,0]*2.6)
        zz=s*11*t[:,0]
        thread(np.stack([depth(line,zz)-.55,line,zz],1),.95,[.053,.025,.018])
    pearl('Nose',[134.3,124,0],[4.2,5.45,8.1],[.33,.128,.081],.49)

    # Area-weighted micro tufts, oriented with the fur rather than the camera.
    area=np.linalg.norm(normals,axis=1)
    selected=rng.choice(len(f),145000,p=area/area.sum())
    ids=f[selected]
    a,b=rng.random((2,len(ids)))
    weights=np.stack([(1-a)*(1-b),a*(1-b),a*b,(1-a)*b],1)
    interp=lambda array:(array[ids]*weights[:,:,None]).sum(1)
    p=interp(v)
    normal=unit(interp(n))
    tone=interp(colors)*rng.uniform(.63,1.5,(len(p),1))
    x,y,z=p.T
    face=smooth((218-x)/47)
    legs=smooth((y-251)/66)*smooth((743-x)/30)
    tail=smooth((x-703)/45)
    flow=np.stack([1-legs,.45+legs+.65*tail-.56*face,z*.025*face],1)
    flow+=rng.normal(0,.17,flow.shape)
    axis=unit(flow-normal*(normal*flow).sum(1)[:,None]+.57*normal)
    width=unit(np.cross(axis,normal))*.315
    length=rng.uniform(2.1,6.2,len(p))*(1-.76*face)*(1-.69*smooth((y-406)/24))
    hair=np.stack([p+width,p-width,p+axis*length[:,None]],1)
    hair[:,:,1]=np.minimum(hair[:,:,1],449.73)
    put('Guard hairs',hair,np.arange(len(p)*3).reshape(-1,3),np.repeat(tone.clip(0,1),3,0),
        np.repeat(normal,3,0))
    low=np.min([p.min(0) for _,p,*_ in pieces],0)
    high=np.max([p.max(0) for _,p,*_ in pieces],0)
    center=(low+high)*.5
    center[1]=high[1]
    scale=np.array([.574,-.320,.103])/(high-low)
    for name in dict.fromkeys(item[0] for item in pieces):
        subset=[q for q in pieces if q[0]==name]
        _,p,faces,col,norm=zip(*subset)
        points=((np.vstack(p)-center)*scale)[:,[2,0,1]]
        vector=unit(np.vstack(norm)/scale)[:,[2,0,1]]
        offsets=np.cumsum([0]+[len(a) for a in p[:-1]])
        indices=np.vstack([r+b for r,b in zip(faces,offsets)])
        yield name,points,indices,np.vstack(col),vector


def export_blender(cache,out):
    import bpy
    from mathutils import Vector
    bpy.ops.wm.read_factory_settings(use_empty=True)
    world=bpy.data.worlds.new('Skylight')
    world.color=(.56,.60,.64)
    scene=bpy.context.scene
    scene.world=world
    cat=bpy.data.collections.new('Tabby')
    scene.collection.children.link(cat)
    data=np.load(cache)
    for i in range(len(data.files)//5):
        name=str(data['name'+str(i)])
        pos,faces,color,norm=[data[k+str(i)] for k in 'pfcn']
        mat=bpy.data.materials.new(name)
        mat.use_nodes=True
        tree=mat.node_tree
        attr=tree.nodes.new('ShaderNodeVertexColor')
        attr.layer_name='Coat'
        shader=tree.nodes.get('Principled BSDF')
        shader.inputs['Roughness'].default_value=.21 if name=='Iris' else .84
        tree.links.new(attr.outputs['Color'],shader.inputs['Base Color'])
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata(pos.tolist(),[],faces.tolist())
        mesh.update()
        mesh.polygons.foreach_set('use_smooth',np.ones(len(mesh.polygons),bool))
        if np.any(norm):
            mesh.normals_split_custom_set_from_vertices(norm.tolist())
        c=mesh.color_attributes.new(name='Coat',type='FLOAT_COLOR',domain='POINT')
        c.data.foreach_set('color',np.column_stack([color,np.ones(len(color))]).astype('f').ravel())
        mesh.materials.append(mat)
        obj=bpy.data.objects.new(name,mesh)
        cat.objects.link(obj)
        obj.select_set(True)
    bpy.context.view_layer.objects.active=cat.objects['Pelt']
    bpy.ops.export_scene.gltf(filepath=str(out/'cat.glb'),export_format='GLB',
                              export_animations=False,use_selection=True,export_yup=True)
    bpy.ops.object.select_all(action='DESELECT')
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='VIEW_3D':
                space=area.spaces.active
                space.shading.color_type='VERTEX'
                space.overlay.show_overlays=False
                rv=space.region_3d
                rv.view_location=Vector((0,0,.16))
                rv.view_distance=.84
                rv.view_rotation=Vector((1.4,-1.2,.37)).to_track_quat('Z','Y')
                rv.view_perspective='ORTHO'
    # Materials live entirely in the mesh. Add photo staging only after saving.
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'cat.blend'),compress=True)
    scene.render.engine='CYCLES'
    scene.cycles.samples=12
    scene.cycles.use_denoising=False
    scene.cycles.max_bounces=2
    scene.render.resolution_percentage=100
    scene.view_settings.view_transform='AgX'
    scene.view_settings.look='AgX - Medium High Contrast'
    bpy.ops.mesh.primitive_plane_add(size=120)
    plane=bpy.context.object
    floor=bpy.data.materials.new('Limestone')
    floor.diffuse_color=(.44,.404,.354,1)
    plane.data.materials.append(floor)
    def aim(obj,center):
        obj.rotation_euler=(Vector(center)-obj.location).to_track_quat('-Z','Y').to_euler()
    for loc,size,power in [((.54,-.58,.97),1.03,21),((-.42,.31,.74),.55,17)]:
        bpy.ops.object.light_add(type='AREA',location=loc)
        light=bpy.context.object
        light.data.shape='DISK'
        light.data.size=size
        light.data.energy=power
        aim(light,(0,0,.15))
    bpy.ops.object.camera_add()
    camera=scene.camera=bpy.context.object
    camera.data.type='ORTHO'
    for frame,(position,center,width,scale) in enumerate([
        ((1.38,0,.205),(0,0,.16),960,.654),
        ((0,-1.30,.263),(0,0,.16),520,.375),
        ((1.12,-1.27,.47),(0,-.013,.153),960,.639),
        ((-.49,-1.37,.488),(0,-.231,.254),520,.174)]):
        scene.render.resolution_x=width
        scene.render.resolution_y=558
        scene.render.filepath=str(cache.parent/f'angle{frame}.png')
        camera.location=position
        aim(camera,center)
        camera.data.ortho_scale=scale
        bpy.ops.render.render(write_still=True)


def main():
    from argparse import ArgumentParser
    from subprocess import run
    from PIL import Image
    p=ArgumentParser(description=__doc__)
    p.add_argument('sheet',type=Path)
    p.add_argument('output',type=Path)
    a=p.parse_args()
    out=a.output.resolve()
    work=out/'cat_work'
    work.mkdir(exist_ok=True,parents=True)
    cache=work/'mesh.npz'
    arrays={}
    for i,(name,*data) in enumerate(meshes(a.sheet)):
        arrays['name'+str(i)]=name
        for k,arr in zip('pfcn',data):
            arrays[k+str(i)]=arr.astype('i' if k=='f' else 'f')
    np.savez(cache,**arrays)
    run(['blender','-b','-t','2','--factory-startup','--python-exit-code','1',
         '--python',str(Path(__file__).resolve()),'--',str(cache),str(out)],check=True)
    compose(out,work)


def compose(out,work):
    from PIL import Image
    from scipy.ndimage import gaussian_filter
    sheet=Image.new('RGB',(1484,1120),'white')
    for i in range(4):
        with Image.open(work/f'angle{i}.png') as image:
            rgb=np.asarray(image.convert("RGB"),dtype="f")
            low=gaussian_filter(rgb,(.92,.92,0))
            variance=np.maximum(gaussian_filter(rgb**2,(1.12,1.12,0))-gaussian_filter(rgb,(1.12,1.12,0))**2,0)
            mix=variance.mean(axis=2,keepdims=True)
            clean=low+(rgb-low)*(mix/(mix+260))
            sheet.paste(Image.fromarray(np.uint8(clean)),(964*(i%2),562*(i//2)))
    sheet.save(out/'cat.jpg',quality=96,subsampling=0)


if __name__=='__main__':
    if '--' in sys.argv and 'bpy' in sys.modules:
        export_blender(*map(Path,sys.argv[-2:]))
    else:
        main()
