"""Blender 4.3.2: blender -b -t 3 -P sheet_birds.py -- --refs /tmp/refs --out /tmp/birds

Model spread wings in the dorsal drawing coordinate system. The two halves of
each curved surface have independent UV projections; the head uses the side.
"""
import argparse
from pathlib import Path
import sys
import math
import bpy
import numpy as np
from mathutils import Vector
from math import pi

# Source, nominal span and length (m), dorsal and ventral bounds (centre,
# top, semi-width, length), side eye (x,y,r), head (y, radius, bill base),
# leading edge, individual primary and secondary tips in dorsal pixels,
# tail root, width, outside and inside tip.
SPECS = {
    'pigeon': ('pigeon_crow', .66, .32, (675,90,276,352), (1249,89,279,353),
               (66,117,7), (34,18,14), [(26,88),(53,91),(110,83),(151,89),(199,100)],
               [(265,118),(276,138),(273,157),(262,173),(243,185),(220,194),
                (200,200),(178,206),(157,211),(139,215),(122,221),(106,225),
                (91,227),(76,229),(61,231),(46,229),(31,224)], (188,78,306,352)),
    'crow': ('pigeon_crow',1.02,.55,(675,566,286,393),(1250,566,283,393),
             (92,612,7),(66,24,42),[(24,96),(64,102),(119,92),(153,88),(186,91)],
             [(224,73),(259,83),(277,102),(286,130),(280,158),(278,184),(262,203),
              (237,218),(210,225),(187,232),(165,238),(146,243),(129,248),(111,250),
              (94,251),(76,250),(59,247),(43,243),(27,237)], (196,89,318,393)),
    'gull': ('gull_swallow',1.22,.49,(681,72,278,354),(1244,70,277,355),
             (100,136,7),(58,19,35),[(21,106),(67,117),(107,108),(146,103),(191,111)],
             [(278,156),(275,164),(263,173),(250,181),(237,187),(223,192),(209,197),
              (194,198),(180,200),(165,199),(151,203),(135,207),(120,213),(105,219),
              (89,223),(74,229),(58,233),(42,239),(26,242)], (202,62,324,354)),
    'swallow': ('gull_swallow',.32,.18,(681,573,270,391),(1242,573,273,388),
                (76,648,7),(44,23,13),[(22,66),(46,68),(75,65),(114,75),(154,92)],
                [(270,163),(254,164),(239,164),(224,164),(208,165),(187,164),(169,163),
                 (150,161),(132,160),(115,158),(98,161),(82,167),(69,172),(55,175),
                 (40,178),(25,177)], (154,49,391,172)),
    'kite': ('kite_falcon',1.50,.58,(623,122,300,326),(1233,118,294,330),
             (64,142,6),(37,21,13),[(21,62),(52,71),(91,63),(136,49),(182,39)],
             [(242,20),(270,28),(292,43),(300,64),(296,88),(277,109),(256,129),
              (232,134),(211,141),(192,145),(174,151),(157,160),(141,172),(125,179),
              (108,184),(92,191),(75,194),(60,197),(45,197),(27,199)], (171,65,326,303)),
    'falcon': ('kite_falcon',1.03,.43,(615,585,300,341),(1231,583,298,343),
               (57,605,7),(38,25,12),[(25,66),(59,70),(92,63),(131,58),(166,61)],
               [(300,103),(292,114),(278,125),(257,132),(238,138),(216,143),(194,147),
                (172,152),(153,157),(136,163),(119,169),(100,174),(83,181),(67,186),
                (51,190),(34,195)], (171,38,323,341)),
    'sparrow': ('sparrow',.205,.14,(386,497,370,501),(1149,498,372,500),
                (296,85,11),(65,39,26),[(42,111),(85,119),(140,105),(180,105),(236,101)],
                [(350,117),(370,141),(366,166),(356,192),(337,217),(318,235),
                 (296,252),(273,266),(250,278),(228,285),(208,292),(187,296),
                 (166,302),(144,307),(121,311),(99,313),(77,310),(54,308)],(281,92,473,501))
}


def material(name, color, rough=.62):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    b=m.node_tree.nodes.get('Principled BSDF')
    b.inputs['Roughness'].default_value=rough
    if isinstance(color,bpy.types.Image):
        tex=m.node_tree.nodes.new('ShaderNodeTexImage')
        tex.image=color
        m.node_tree.nodes.active=tex
        tex.location=(-380,250)
        m.node_tree.links.new(tex.outputs[0],b.inputs[0])
    else:
        b.inputs[0].default_value=(*color,1.)
        m.diffuse_color=(*color,1.)
    return m


def load_sheet(folder,file,name):
    source=folder/(file+'.png')
    img=bpy.data.images.load(str(source.resolve()),check_existing=True)
    if tuple(img.size)!=(1536,1024):
        raise ValueError('Expected 1536 x 1024 pixels')
    # Remove unneeded sheet areas and dilate colours outside the feather edges.
    # This keeps the paper from bleeding into the texture at oblique angles.
    px=np.empty(1024*1536*4,'f')
    img.pixels.foreach_get(px)
    px=px.reshape(1024,1536,4)[::-1].copy()
    if file!='sparrow':
        if name in ('pigeon','gull','kite'):
            px[490:,:,:3]=px[0,0,:3]
        else:
            px[:535,:,:3]=px[0,0,:3]
    known=np.max(abs(px[:,:,:3]-np.median(px[:7,:,:3],axis=(0,1))),axis=2)>.061
    for spacing in [1,1,2,4,8,16,32]:
        for dy,dx in [(1,0),(0,1),(-1,0),(0,-1)]:
            take=np.roll(known,(dy*spacing,dx*spacing),(0,1)) & ~known
            iy,ix=np.nonzero(take)
            px[iy,ix]=px[(iy-dy*spacing)%1024,(ix-dx*spacing)%1536]
            known[take]=True
    # Image pixels are linear. Save a packed sRGB texture.
    atlas=bpy.data.images.new(name+' atlas',width=1536,height=1024,alpha=False)
    atlas.pixels.foreach_set(px[::-1].copy().ravel())
    atlas.update()
    atlas.pack()
    bpy.data.images.remove(img)
    return atlas


class Bird:
    def __init__(self,name,refs):
        self.name=name
        (source,self.span,self.length,self.dorsal,self.ventral,self.eye,
         self.head,self.lead,self.tips,self.tail)=SPECS[name]
        self.col=bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(self.col)
        self.mat=material(name+' plumage',load_sheet(refs,source,name))
        self.objects=[]
        self.radius=self.dorsal[2]
        self.total=self.dorsal[3]
        self.scale=np.array((self.span/(2*self.radius),self.length/self.total,self.span/(2*self.radius)))
        self.buff=[]

    def surface(self,p,top,bottom,axis,guide):
        # Closed ring sweep with caps and a UV cut between back and belly.
        h,w=p.shape[:2]
        ids=np.arange(h*w).reshape(h,w)
        a=ids[:-1]
        b=np.roll(a,-1,axis=1)
        faces=np.stack([a,b,b+w,a+w],axis=-1).reshape(-1,4)
        points=p.reshape(-1,3)
        aa,bb,cc=points[faces[:,:3]].transpose(1,0,2)
        outward=np.broadcast_to(guide,p.shape).reshape(-1,3)
        flip=np.sum(np.cross(bb-aa,cc-aa)*outward[faces[:,0]])<0
        if flip:
            faces=faces[:,::-1]
        mask=np.broadcast_to(axis,p.shape[:2]).ravel()[faces].mean(1)>=0
        uv=np.where(mask[:,None,None],top.reshape(-1,2)[faces],bottom.reshape(-1,2)[faces])
        ends=[ids[0,::-1],ids[-1]]
        if flip:
            ends=[e[::-1] for e in ends]
        self.buff.append((points,faces,uv,ends,top.reshape(-1,2)))

    def flush(self,label,mat=None):
        vs=[];fs=[];uv=[];base=0
        for p,faces,mapping,ends,full in self.buff:
            vs.append(p)
            fs.extend((faces+base).tolist())
            uv.append(mapping.reshape(-1,2))
            for ring in ends:
                fs.append((ring+base).tolist())
                uv.append(full[ring])
            base+=len(p)
        xyz=(np.vstack(vs)-[0,self.total/2,0])*self.scale
        mesh=bpy.data.meshes.new(label)
        mesh.from_pydata(xyz.tolist(),[],fs)
        mesh.update()
        tex=np.vstack(uv)/[1536,1024]
        tex[:,1]=1-tex[:,1]
        layer=mesh.uv_layers.new()
        layer.data.foreach_set('uv',tex.astype('f').ravel())
        mesh.polygons.foreach_set('use_smooth',np.ones(len(mesh.polygons),dtype=bool))
        mesh.materials.append(mat or self.mat)
        ob=bpy.data.objects.new(label,mesh)
        self.col.objects.link(ob)
        self.objects.append(ob)
        self.buff.clear()

    def project(self,p,other=False):
        x,y,w,h=self.ventral if other else self.dorsal
        return p[...,:2]*[w/self.radius,h/self.total]+[x,y]

    def vane(self,base,tip,width,thick,section=0):
        t,a=np.mgrid[0:1:28j,0:2*pi:16j]
        a*=15/16
        d=np.array(tip)-base
        side=np.array([-d[1],d[0],0])/np.linalg.norm(d[:2])
        shape=(np.sin(.11+3.01*t)**(.46 if self.name not in ['crow','kite'] else .65))
        u=np.cos(a);v=np.sin(a)
        center=base+t[...,None]*d
        center[...,2]+=1.9*np.sin(pi*t)-thick*u*u*shape
        p=center+(width*shape*u)[...,None]*side
        p[...,2]+=v*shape*thick
        sample=p.copy()
        sample[...,0]*=.987
        sample[...,1]+=(self.lead[1][1]+30-sample[...,1])*.036
        self.surface(p,self.project(sample),self.project(sample,True),v,p-center)

    def wing(self,s):
        leading=np.array(self.lead)
        xw,yw=leading[-1]
        chord=self.tips[-1][1]-self.lead[0][1]
        dihedral=self.radius*.055
        t,a=np.mgrid[0:1:52j,0:2*pi:40j]
        a*=39/40
        x=8+t*(xw-8)
        edge=np.interp(x,leading[:,0],leading[:,1])
        u=np.cos(a);v=np.sin(a)
        depth=chord*(.54-.34*t**2)
        y=edge+depth*(1+u)*.5
        z=dihedral*x/self.radius+6+v*(.127*chord*(1-.84*t))-.8*u
        p=np.stack([x*s,y,z],axis=-1)
        proj=p.copy();proj[:,:,1]+=3
        self.surface(p,self.project(proj),self.project(proj,True),v,np.stack([x*0,u,v],axis=-1))
        for j,(tx,ty) in enumerate(self.tips):
            hand=j<8
            v=j/(len(self.tips)-1)
            bx=xw*(.86-.20*j/8) if hand else tx*.77
            by=np.interp(bx,leading[:,0],leading[:,1])+chord*(.12+.15*v)
            thick=chord*.015
            width=chord*(.106 if hand else .113)
            if self.name in ('kite','crow') and j<6:width*=.77
            self.vane([s*bx,by,4+dihedral*bx/self.radius-j*.18],
                      [s*tx,ty,dihedral*tx/self.radius-3-j*.21],width,thick)
        # Coverts overlap the flight feathers in a second relief layer.
        for j in range(18):
            q=(j+.5)/18
            x=xw*q+7
            y=np.interp(x,leading[:,0],leading[:,1])
            self.vane([s*x*.91,y+7,7+dihedral*q*.55],
                      [s*x*1.13,y+chord*(.67-.38*q**3),4+dihedral*q*.55],
                      chord*.069,chord*.011)
        self.flush('Right wing' if s>0 else 'Left wing')

    def torso(self):
        cy,r,tip=self.head
        start,width,_,_=self.tail
        chest=self.lead[0][1]+.24*(start-self.lead[0][1])
        knots=[tip*.69,cy-r*.7,cy,cy+r*.78,chest,start*.87,start,start*1.24]
        xs=np.linspace(knots[0],knots[-1],134)
        def curve(values):
            arr=np.interp(xs,knots,values)
            for _ in range(9):
                arr[1:-1]=(arr[:-2]+arr[2:]+2*arr[1:-1])/4
            return arr[:,None]
        w=curve([.09,.67,1,.86,1.46,1.39,1.05,.04])*r
        z=curve([.12,.79,1.08,.94,1.63,1.37,1.13,.04])*r
        mid=curve([.28,.4,.42,.37,-.15,-.24,-.08,.0])*r
        a=np.arange(80)*pi/40
        x=w*np.sin(a)
        y=xs[:,None]+0*x
        h=mid+z*np.cos(a)
        p=np.stack([x,y,h],axis=-1)
        top=self.project(p)
        bot=self.project(p,True)
        ex,ey,er=self.eye
        face_x=ex+(y-cy+r*.17)*er/(.265*r)
        face_y=ey+(.56*r-h)*er/(.265*r)
        side=np.stack([face_x,face_y],axis=-1)
        # Retain the cheek and neck markings from the corresponding side view.
        border=np.clip((cy+1.19*r-y)/(.23*r),0,1)
        aa=abs(np.sin(a))
        use=(aa>.46)&(border>.42)
        # UV seams must follow face boundaries, not blend across the atlas.
        self.surface(p,top,bot,h-mid,np.stack([x,x*0,h-mid],axis=-1))
        _,fs,uv,_,_=self.buff[-1]
        valid=use.ravel()[fs].mean(1)>.49
        uv[valid]=side.reshape(-1,2)[fs[valid]]
        self.flush('Head, neck and breast')

    def ellipsoid(self,center,radii):
        a,b=np.mgrid[-1.56:1.56:16j,0:2*pi:28j]
        b*=27/28
        vec=np.stack([np.cos(a)*np.cos(b),np.cos(a)*np.sin(b),np.sin(a)],axis=-1)*radii
        p=vec+center
        self.surface(p,p[...,:2],p[...,:2],vec[...,2],vec)

    def face(self):
        cy,r,tip=self.head
        iris={'pigeon':(.69,.21,.016),'gull':(.78,.56,.19),
              'falcon':(.16,.075,.018),'kite':(.21,.105,.025)}.get(self.name,(.078,.036,.012))
        orbit=(.88,.58,.036) if self.name=='falcon' else tuple(v*.48 for v in iris)
        for offset,scale,col,label in [(.935,.255,orbit,'Orbital ring'),
                                       (.984,.194,iris,'Iris'),(1.045,.12,(.004,.003,.004),'Pupil')]:
            for sign in [-1,1]:
                self.ellipsoid([sign*r*offset,cy-.17*r,.56*r],[r*.087,r*scale,r*scale])
            self.flush(label,material(self.name+' '+label,col,.21))
        for sign in [-1,1]:
            self.ellipsoid([sign*r*1.12,cy-.225*r,.61*r],[r*.024]*3)
        self.flush('Catchlight',material('Corneal glint',(.92,.9,.87),.13))
        hook={'kite':.64,'falcon':.72,'crow':.27,'gull':.24}.get(self.name,.20)
        bill={'kite':(.87,.55,.07),'falcon':(.97,.66,.035),'gull':(1.,.62,.03),
              'crow':(.028,.026,.028)}.get(self.name,(.13,.101,.085))
        for sign in [1,-1]:
            t,a=np.mgrid[0:1:40j,0:2*pi:28j]
            a*=27/28
            shape=.019+(1-t**1.6)**.65
            if sign==-1:shape*=np.clip((.96-t)*8,.05,1.)
            x=.38*r*shape*np.cos(a)
            y=(tip+.38*r)*(1-t)
            z=r*(.34-hook*(t**4)-.12*t)
            z+=sign*r*((.29 if sign>0 else .148)*shape*(1+np.sin(a))+.012)
            pos=np.stack([x,y,z],axis=-1)
            self.surface(pos,pos[...,:2],pos[...,:2],np.sin(a),np.stack([x,x*0,sign*np.sin(a)],axis=-1))
        self.flush('Bill')
        ob=self.objects[-1]
        ob.data.materials.clear()
        for tint in [bill,(.014,.013,.018),(.7,.035,.006)]:
            ob.data.materials.append(material('Keratin',tint,.41))
        for poly in ob.data.polygons:
            d=(poly.center.y/self.scale[1]+self.total*.5)/tip
            if self.name in ('falcon','kite','gull') and d<.52:
                poly.material_index=2 if self.name=='gull' and d<.21 else 1
        if self.name=='pigeon':
            for s in [-1,1]:
                self.ellipsoid([s*.16*r,tip*.88,r*.64],[r*.147,r*.30,r*.16])
            self.flush('Cere',material('Cere',(.7,.66,.60)))

    def tailfan(self):
        root,width,outer,inner=self.tail
        for sign in [-1,1]:
            for j in range(7):
                f=(j+.46)/6.46
                y=inner+(outer-inner)*f**(4 if self.name=='swallow' else 2)
                self.vane([sign*width*.18*f,root,1-j*.35],
                          [sign*width*f,y,-6-j*.55],width*(.091 if self.name=='swallow' and j>4 else .148),1.6)
        self.flush('Tail')
        for sign in [-1,1]:
            for j in range(3):
                r=self.head[1]
                self.ellipsoid([sign*r*(.39+.13*j),root*.99,-r*.96],[r*.072,r*.65,r*.11])
        color=(.62,.31,.04) if self.name in ('kite','falcon','gull') else (.118,.072,.049)
        self.flush('Tucked feet',material('Scales',color))

    def build(self):
        self.torso()
        self.face()
        self.wing(-1)
        self.wing(1)
        self.tailfan()
        # Fit the feather edges exactly to the nominal dimensions.
        bpy.context.view_layer.update()
        xyz=np.vstack([[v[:] for v in ob.bound_box] for ob in self.objects])
        factors=np.array([self.span,self.length])/np.ptp(xyz[:,:2],axis=0)
        for ob in self.objects:
            ob.scale=(factors[0],factors[1],1)
            ob.select_set(True)
        return self.objects



def preview(folder):
    from PIL import Image
    folder.mkdir(exist_ok=True)
    order=['gull','pigeon','crow','sparrow','swallow','kite','falcon']
    canvas=Image.new('RGB',(2050,2938),'#d6e0e7')
    sc=bpy.context.scene

    sc.render.engine='CYCLES'
    sc.cycles.samples=16
    sc.cycles.max_bounces=2;sc.cycles.use_denoising=False
    sc.world=bpy.data.worlds.new('sky');sc.world.color=(.44,.5,.59)
    sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
    sc.render.film_transparent=True;sc.render.resolution_percentage=100
    bpy.context.view_layer.active_layer_collection=bpy.context.view_layer.layer_collection
    bpy.ops.object.camera_add();cam=sc.camera=bpy.context.object
    cam.data.type='ORTHO';cam.data.clip_start=.001
    for pos,col,power in [((-2,-1,3),(1,.9,.76),2.64),((1,3,1),(1,.76,.46),2.15),((2,-1,2),(.74,.85,1),.75)]:
        bpy.ops.object.light_add(type='SUN',location=pos)
        sun=bpy.context.object;sun.data.energy=power;sun.data.color=col;sun.data.angle=.41
        sun.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
    for name in ['pigeon','crow','swallow','kite','gull','falcon','sparrow']:
        for col in sc.collection.children:col.hide_render=col.name!=name
        angle={'crow':50,'kite':53,'gull':29,'falcon':39,'swallow':51,'pigeon':46,'sparrow':45}[name]
        elev=math.radians({'sparrow':28,'crow':40,'kite':35,'swallow':38,'gull':38,'pigeon':37,'falcon':27}[name])
        a=math.radians(angle)
        axis=Vector((math.sin(a)*math.cos(elev),-math.cos(a)*math.cos(elev),math.sin(elev)))
        q=(-axis).to_track_quat('-Z','Y');cam.rotation_euler=q.to_euler()
        points=[]
        bpy.context.view_layer.update()
        for obj in bpy.data.collections[name].objects:
            p=np.empty((len(obj.data.vertices),3),'f')
            obj.data.vertices.foreach_get('co',p.ravel())
            points.append((p@np.array(obj.matrix_world)[:3,:3].T+np.array(obj.matrix_world)[:3,3])@np.asarray(q.to_matrix()))
        v=np.vstack(points);cen=Vector((v.max(0)+v.min(0))*.5)
        cam.location=q@cen+axis*3
        aspect=2.8 if name=='gull' else 1.4
        h=730
        sc.render.resolution_x=round(aspect*h);sc.render.resolution_y=h
        cam.data.ortho_scale=1.14*max(np.ptp(v[:,0]),np.ptp(v[:,1])*aspect)
        sc.render.filepath=str(folder/(name+'.png'))
        bpy.ops.render.render(write_still=True)
        index=order.index(name)
        x=0 if index==0 else (index-1)%2*(1022+6)
        y=((index+1)//2)*(730+6)
        with Image.open(sc.render.filepath) as tile:
            canvas.paste(tile, (x,y), tile.getchannel('A'))
    canvas.save(folder.parent/'birds.jpg',quality=96,subsampling=0)


def main(args):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc=bpy.context.scene
    bpy.context.preferences.filepaths.save_version=0
    sc.unit_settings.system='METRIC'
    args.out.mkdir(parents=True,exist_ok=True)
    for i,name in enumerate(SPECS):
        bpy.ops.object.select_all(action='DESELECT')
        bird=Bird(name,args.refs)
        bird.build()
        bpy.ops.export_scene.gltf(filepath=str(args.out/(name+'.glb')),export_format='GLB',
                                  use_selection=True,export_animations=False,export_yup=True)
        for ob in bird.objects:
            ob.location=(0,i*.74,0)
        print('Made',name,flush=True)
    bpy.ops.object.select_all(action='DESELECT')
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            view=area.spaces.active
            view.shading.type='SOLID'
            view.shading.color_type='TEXTURE'
            view.overlay.show_overlays=False
            view.region_3d.view_location=(0,2.22,0)
            view.region_3d.view_distance=6.2
            view.region_3d.view_perspective='ORTHO'
            view.region_3d.view_rotation=Vector((.22,.25,-1)).to_track_quat('-Z','Y')
    bpy.ops.wm.save_as_mainfile(filepath=str(args.out/'birds.blend'),compress=True)
    if args.preview:
        preview(args.out/'bird_work')


if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--refs',required=True,type=Path)
    ap.add_argument('--out',required=True,type=Path)
    ap.add_argument('--preview',action='store_true')
    main(ap.parse_args(sys.argv[sys.argv.index('--')+1:]))
