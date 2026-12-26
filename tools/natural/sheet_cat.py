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
    loft([(143,103,0,3,4),(147,98,0,20,16),(159,98,0,33,36),
          (187,98,0,49,56),(211,100,0,53,55),(234,111,0,57,49),
          (255,135,0,71,50),(280,174,0,86,60),(311,194,0,86,66),
          (366,205,0,80,64),(423,207,0,80,62),(500,203,0,79,60),
          (550,199,0,79,56),(600,202,0,82,62),(651,200,0,76,62),
          (690,190,0,55,45),(713,185,0,27,24),(720,185,0,3,4)],True,9)
    # The bridge and two cheek pads join the cranium continuously.
    oval([153,116,0],[19,22,14],7)
    oval([168,117,31],[15,18,17],11)
    oval([155,130,12],[19,12.8,16],7)
    oval([163,140,0],[19,10.7,19],7)
    loft([(14,183,53,2,2),(20,185,51,6,7),(38,193,44,14,14),
          (57,197,39,19,18),(71,200,38,20,19),(88,203,36,7,7)],False,9)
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
    # Darken the inner pinna and sloped brow where the sheet is washed out.
    inner = np.exp(-((abs(z)-44)/10)**2-((y-43)/17)**2)*smooth((205-x)/13)
    c *= 1-.23*inner[:,None]
    exposed = smooth((219-x)/45)*smooth((157-y)/42)
    c *= 1-.09*exposed[:,None]
    c=np.clip(c,.022,.99)
    return np.where(c<.04045,c/12.92,((c+.055)/1.055)**2.4)


def meshes(path):
    from scipy.spatial import cKDTree
    v,f = sculpt()
    x,y,z=v.T
    # Pinna bowls, brow ridge and a shallow depression for each cornea.
    bowl=((abs(z)-44)/12)**2+((y-45)/22)**2
    v[:,0]+=10*np.exp(-1.18*bowl)*smooth((196-x)/8)
    # The orbital rim flows into the bridge; inset the globe behind it.
    # The temporal crest and cheek arch are oblique. Keep the bridge narrow,
    # and tuck the underside of the zygomatic arch into the masseter.
    a = abs(z)
    front = smooth((184-x)/18)
    side = smooth((a-27)/19)*smooth((228-x)/28)
    brow = np.exp(-((a-22)/16)**2-((y-84+.24*(a-22))/7.5)**2)
    cheek = np.exp(-((a-33)/17)**2-((y-111+.28*(a-33))/9)**2)
    hollow = np.exp(-((y-123)/7)**2-((a-32)/11)**2)
    eye = ((a-23.15)/12.5)**2+((y-96+.17*(a-23))/8.8)**2
    rim = np.exp(-((np.sqrt(eye)-.97)/.255)**2)
    glabella = np.exp(-(z/9)**2-((y-91)/15)**2)
    v[:,0] += (7.3*np.exp(-eye)-3.4*brow-2.3*cheek+1.2*hollow
               -1.25*rim-1.6*glabella)*front
    v[:,2] += np.sign(z)*side*(3.1*np.exp(-((y-110)/19)**2)
                 -.7*np.exp(-((y-87)/11)**2)+2*np.exp(-((y-130)/17)**2))
    snout = smooth((158-x)/13)
    # Form the mouth in the continuous skin. The lip turns under the pads
    # and fades into the cheek before reaching the whisker roots.
    groove = np.exp(-((y-131)/4.7)**2-(z/1.38)**2)
    pad = np.exp(-((a-8.2)/8.7)**2-((y-130.4)/6.1)**2)
    line = 134.7+1.62*(1-np.exp(-(a/4.4)**2))-.004*a*a
    crease = np.exp(-((y-line)/1.14)**2-(a/12.9)**4)
    chin = np.exp(-((y-141.6)/4.1)**2-(z/12.5)**2)
    v[:,0] += snout*(1.46*groove-2.65*pad+2.17*crease-2.57*chin)
    # Let the bridge roll into the top of the nose at a shallow angle.
    v[:,0] -= 1.78*snout*np.exp(-((y-120.5)/4.9)**2-(z/6.8)**2)
    v[:,1] -= 2.9*np.exp(-((x-165)/19)**2)*smooth((y-136)/11)
    # Round the lower cheek transition where the two coats meet.
    v[:,0] += .9*np.exp(-((a-31)/14)**2-((y-119)/13)**2)*front
    v[:,0] -= 1.4*np.exp(-((y-119)/9)**2-(z/8.4)**2)*snout
    a,b,c,d=v[f].transpose(1,0,2)
    normals=np.cross(d-b,c-a)
    n=np.zeros_like(v)
    for k in f.T:
        np.add.at(n,k,normals)
    n=unit(n)
    colors=pigments(path,v,n)
    # The recess carries soft pigment, without a separate stroke on the fur.
    colors *= (1-.82*snout*crease-.40*snout*groove)[:,None]
    bib = smooth((173-y)/29)*smooth((y-124)/10)*smooth((180-x)/22)
    colors += (np.array([.71,.65,.56])-colors)*(.20*bib*smooth((abs(z)-4)/6))[:,None]
    colors += (np.array([.74,.68,.60])-colors)*(.33*snout*chin)[:,None]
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
    from PIL import Image
    from scipy.ndimage import map_coordinates, gaussian_filter
    guide=np.asarray(Image.open(path).convert('RGB'),dtype=float)/255.
    for s in [-1,1]:
        u,w=np.mgrid[-1:1:57j,-1:1:35j]
        for rim in [True,False]:
            r=1.105 if rim else 1.
            # Upper lid slopes down toward the tear duct. Cornea sits just
            # inside the edge. The iris is baked from the actual front view.
            py=96.2-2.45*r*u+6.25*r*w*(1-u*u)**.75+.28*(1-u*u)-.36*np.exp(-((u-.36)/.56)**2)
            pz=s*(23.25+8.86*r*u)
            socket=gaussian_filter(depth(py,pz),1.45)
            dome=(1-u*u)*(1-w*w)
            # Eye surface bows out below the upper lid. Fit a smooth depth
            # profile instead of inheriting individual skin triangles.
            center = depth(np.array(96.),np.array(s*23.25))
            lens = center+3.5*u-1.0*w-3.3+1.65*u*u+1.45*w*w
            falloff = smooth(dome/.37)
            px = socket-(.62 if rim else .91)
            if not rim:
                px += falloff*(np.minimum(lens,socket-1.05)-px)
            p=np.stack([px,py,pz],2)
            uv=np.stack([(py-.4)*guide.shape[0]/900,(1110+pz)*guide.shape[1]/1350])
            tint=np.stack([map_coordinates(ch,uv,order=1) for ch in guide.transpose(2,0,1)],2)
            tint=np.clip(tint,.022,.98)**2.2
            shade=.53+.52*smooth((w+.88)/.92)
            tint*=shade[:,:,None]
            if rim:
                color=np.array([.046,.022,.014])*(1+.6*w[:,:,None])
            else:
                pupil=((pz-s*23.3)/1.65)**2+((py-95.7)/4.18)**2
                tint[pupil<.97]=[.007,.009,.007]
                # A compact catchlight and reflected sky beneath the brow.
                glint = np.exp(-((py-93.6)/.68)**2-((pz-s*23.25+1.56)/1.04)**2)
                sky = np.exp(-((w+.45)/.24)**2-((s*u+.14)/.63)**2)
                tint += glint[:,:,None]*[.75,.79,.85]+sky[:,:,None]*[.045,.069,.098]
                tint = np.clip(tint,0,1)
                color=tint
            indices=grid(*u.shape)
            put('Lids' if rim else 'Iris',p,indices if s>0 else indices[:,::-1],
                color.reshape(-1,3))
        # Thin skin folds taper into the inner and outer canthus.
        for upper in (True,False):
            j,h = np.mgrid[-.985:.985:55j,0:1:9j]
            pad = (1-j**2)**.74
            py = 96.2-2.45*j+(1-2*upper)*(6.25+(2.1 if upper else 1.64)*h)*pad
            py += .28*(1-j*j)-.36*np.exp(-((j-.36)/.56)**2)
            pz = s*(23.25+9*j)
            px = gaussian_filter(depth(py,pz),.96)-(.83+1.18*np.sin(np.pi*h))*pad+.37*h
            index = grid(*j.shape)
            tone = [.19,.125,.076] if upper else [.37,.27,.16]
            tint = [.032,.016,.009] + smooth((h-.12)/.84)[:,:,None]*np.array(tone)
            put('Fold',np.stack([px,py,pz],2),index if (s>0)!=upper else index[:,::-1],
                tint.reshape(-1,3))
        t=np.linspace(0,1,17)[:,None]
        for i in range(13):
            yy=124+i%5*2.25+rng.uniform(-.65,.65)
            zz=s*(10+2.95*(i%4)+rng.uniform(-.85,.85))
            x0=depth(np.array(yy),np.array(zz))
            # Pigment follows the actual roots rather than a regular dot grid.
            zone=(x<148)&(abs(y-yy)<2.8)&(abs(z-zz)<2.8)
            spot=np.exp(-((y[zone]-yy)/.72)**2-((z[zone]-zz)/1.03)**2)
            colors[zone]*=(1-.67*spot)[:,None]
            pts=np.array([x0+.53,yy,zz])+t*[-rng.uniform(2,13),rng.uniform(-19,20),s*rng.uniform(35,49)]
            pts+=t*t*[12,rng.uniform(3,17),0]
            thread(pts,rng.uniform(.13,.205),[.77,.70,.58])
        for i in range(4):
            thread([156,83,s*22]+t*[-12,-21,s*(7+i*4)]+t*t*[-6,-3,0],.155,[.84,.75,.65])
    # A rounded triangular nose leather. Sculpt both alar slits directly
    # into the front surface so they remain recessed in profile.
    lat,lon=np.mgrid[-np.pi/2:np.pi/2:81j,0:2*np.pi:161j]
    h=np.sin(lat)
    px=np.cos(lat)*np.cos(lon)
    pz=np.cos(lat)*np.sin(lon)*(1-.56*h)
    py=124.65+4.23*h
    width=abs(pz)
    slit=125.29-1.02*np.exp(-((width-.74)/.29)**2)+.12*width
    ala=np.exp(-((py-slit)/.91)**2-((width-.75)/.365)**4)*smooth(-px/.29)
    ridge=np.exp(-(pz/.11)**2)*smooth((py-124.7)/3.6)
    nx=134.6+4.44*px+1.02*ala+.26*ridge+.94*h*h
    leather=np.stack([nx,py,pz*6.91],2)
    edge=smooth((h+.92)/.47)*smooth((1.08-width)/.42)
    tint=np.array([.068,.027,.018])+edge[...,None]*[.27,.106,.066]
    tint*=1-.39*ridge[...,None]
    tint+=(np.array([.014,.006,.004])-tint)*smooth(ala/.94)[...,None]
    put('Nose',leather,grid(*lat.shape),tint.reshape(-1,3))

    # Area-weighted micro tufts, oriented with the fur rather than the camera.
    area=np.linalg.norm(normals,axis=1)
    dens = area*(1+2.95*smooth((215-a[:,0])/49))
    selected=rng.choice(len(f),182000,p=dens/dens.sum())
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
    upper=smooth((95-y)/22)
    cheeks=smooth((y-90)/20)*smooth((137-y)/14)*face
    flow[:,1] += face*(.65-1.49*upper)+.33*cheeks
    flow[:,2] += face*np.tanh(z/8)*(.69+.33*cheeks)
    flow+=rng.normal(0,.12,flow.shape)
    axis=unit(flow-normal*(normal*flow).sum(1)[:,None]+.57*normal)
    width=unit(np.cross(axis,normal))*(.285-.128*face[:,None])
    length=rng.uniform(2.1,6.2,len(p))*(1-.636*face)*(1-.69*smooth((y-406)/24))
    sockets=np.exp(-((abs(z)-23)/11)**2-((y-96)/8)**2)*face
    length*=1-.94*smooth((sockets-.21)/.15)
    muzzle=smooth((149-x)/9)*smooth((y-118)/5)*smooth((143-y)/5)
    length*=1-.68*muzzle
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
        shader.inputs['Roughness'].default_value=.193 if name=='Iris' else (.49 if name=='Nose' else .84)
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
