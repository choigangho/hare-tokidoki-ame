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
    # The blended head texture is added before packing.
    bpy.data.images.remove(img)
    return atlas


class Bird:
    def __init__(self,name,refs):
        self.name=name
        (source,self.span,self.length,self.dorsal,self.ventral,self.eye,
         self.head,self.lead,self.tips,self.tail)=SPECS[name]
        self.col=bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(self.col)
        self.image=load_sheet(refs,source,name)
        self.mat=material(name+' plumage',self.image)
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
        # A rounded forehead, supraorbital ridge, short throat and a long keel.
        knots=[cy-r*.925,cy-r*.815,cy-r*.615,cy-r*.24,cy+.21*r,
               cy+.67*r,cy+1.2*r,chest,start*.87,start,start*1.24]
        def profile(y):
            samples=np.linspace(knots[0],knots[-1],512)
            def curve(values):
                arr=np.interp(samples,knots,values)
                for _ in range(63):
                    arr[1:-1]=(arr[:-2]+arr[2:]+2*arr[1:-1])/4
                return np.interp(y,samples,arr)*r
            w=curve([.15,.49,.78,.965,.99,.945,.93,1.46,1.39,1.05,.04])
            z=curve([.20,.54,.82,.99,1.02,.955,1.,1.63,1.37,1.13,.04])
            mid=curve([.36,.42,.45,.46,.45,.37,.26,-.15,-.24,-.08,.0])
            return w,z,mid
        self.profile=profile
        a=np.arange(96)*pi/48
        xs=np.r_[np.linspace(knots[0],cy+1.2*r,72,endpoint=False),
                 np.linspace(cy+1.2*r,knots[-1],105)]
        y=xs[:,None]+0*a
        w,z,mid=profile(y)
        h=mid+z*np.cos(a)
        side=w*np.sin(a)
        d=np.hypot((y-cy)/r+.15,h/r-.61)
        x=side*(1-.092*np.exp(-(d/.19)**2)+.027*np.exp(-((d-.23)/.08)**2))
        p=np.stack([x,y,h],axis=-1)
        # Bake the side, back and belly into a continuous cylindrical UV island
        # over the unused standing portrait. Sample around the original iris
        # and bill, since both are replaced by independent 3D geometry.
        img=self.image
        data=np.empty(1024*1536*4,'f')
        img.pixels.foreach_get(data)
        px=data.reshape(1024,1536,4)[::-1].copy()
        def fetch(i,j):
            xi=np.clip(i,0,1534).astype(int)
            yi=np.clip(j,0,1022).astype(int)
            tx=(i-xi)[...,None]
            ty=(j-yi)[...,None]
            return ((px[yi,xi]*(1-tx)+px[yi,xi+1]*tx)*(1-ty)
                    +(px[yi+1,xi]*(1-tx)+px[yi+1,xi+1]*tx)*ty)
        u,v=np.mgrid[0:300,0:300]
        focus=cy+2.28*r
        ys=knots[0]+(v-4)/291*(focus-knots[0])
        theta=np.clip((u-4)/291,0,1)*pi
        half,ht,md=profile(ys)
        xx=half*np.sin(theta)
        hh=md+ht*np.cos(theta)
        ex,ey,er=self.eye
        dx=(ys-cy)/r+.15
        dz=.61-hh/r
        # Adjust for the different proportions of the standing portraits.
        k={'pigeon':4.4,'crow':5.0,'falcon':4.15,'gull':4.1,'sparrow':5.1,
           'kite':4.4,'swallow':4.0}[self.name]
        i=dx*k
        j=dz*k
        # Exclude the photographed mandible below the eye and fill with cheek.
        # The bill occupies the anterior quarter in the side photograph.
        # Use the immediately adjacent cheek for this zone instead of pulling
        # the two-dimensional mouth or eye over the volume of the head.
        def ease(value):
            f=np.clip(value,0.,1.)
            return f*f*(3-2*f)
        grain=np.random.default_rng(173).normal(0,.084,i.shape)
        side_color=fetch(ex+er*i,ey+er*j)
        cheek=fetch(ex+er*(1.76-.30*i+grain),ey+er*(j*.8-.11*i+grain))
        remove=ease((1.54-np.hypot(i,j))/.62)
        remove=np.maximum(remove,ease((-i-.12)/.94)*ease((j+2.68)/1.3))
        if self.name in ('kite','falcon'):
            remove=np.maximum(remove,ease((-i+.13)/1.24))
        side_color+=(cheek-side_color)*remove[...,None]
        def project(box):
            mx,my,mw,mh=box
            return fetch(mx+.79*xx*mw/self.radius,my+np.maximum(ys,cy-.24*r)*mh/self.total)
        base=project(self.dorsal)
        ventral=project(self.ventral)
        blend=ease((np.cos(theta)+.18)/.36)[...,None]
        base=ventral*(1-blend)+base*blend
        weight=ease((np.sin(theta)-.04)/.58)*ease((focus-ys)/(1.35*r))
        weight*=ease((ys-knots[0])/(.47*r))
        anterior=ease((-dx-.28)/.40)
        if self.name in ('falcon','kite'):
            anterior=np.maximum(anterior,ease((-dx-.08)/.23)*.67)
        weight*=1-.75*anterior
        clean=fetch(ex+er*(2.05+grain+dx*.66),ey+er*(-1.2+grain+dz*1.42))
        if self.name in ('falcon','kite','crow','swallow','sparrow'):
            base+=(clean-base)*(anterior*ease((1.-abs(dz))/.55))[...,None]
        color=base+(side_color-base)*weight[...,None]
        # Fill thin areas where the two-dimensional portrait cannot cover
        # the back of the rounded head, with feather samples from the sheet.
        if self.name in ('crow','swallow'):
            light=color[:,:,:3].mean(2)
            feathers=fetch(ex+er*(1.58+.52*dx+grain),ey-er*(1.29-.4*dz+grain))
            mask=ease((light-.29)/.19)[...,None]
            color[:,:,:3]+=(feathers[:,:,:3]-color[:,:,:3])*mask
        if self.name=='swallow':
            bib=ease((dz-.09+grain*.38)/.31)*ease((.91-dx+.31*dz+grain*.64)/.29)
            blaze=ease((-.26-dx+grain*.33)/.26)*ease((-.18-dz)/.24)
            patch=fetch(ex-6+8*dx+grain*4, ey+24+4*dz+grain*7)
            russet=np.maximum(patch[:,:,:3],[.53,.195,.086])
            red=np.maximum(bib,blaze)[...,None]
            color[:,:,:3]=color[:,:,:3]*(1-red)+russet*red
        if self.name=='gull':
            # The white plumage is very close to the paper value in this scan.
            # Keep its fine feather luminance but avoid a rectangular grey seam.
            value=np.clip(color[:,:,:3].mean(2),.77,1.)
            ivory=np.stack([value*.34+.628,value*.34+.633,value*.34+.64],axis=-1)
            f=ease((focus-ys)/(.84*r))[...,None]
            color[:,:,:3]+=(ivory-color[:,:,:3])*f
        if self.name=='falcon':
            hood=ease((.03-dz+.11*dx+grain*.31)/.23)*ease((1.6-dx)/.47)
            crown=fetch(ex+2+dx*10+grain*6,ey-13+dz*4+grain*4)
            color[:,:,:3]+=(crown[:,:,:3]-color[:,:,:3])*hood[...,None]
        if self.name=='sparrow':
            bib=ease((dz-.31+grain*.29)/.25)*ease((.26-dx-.3*dz)/.28)
            color[:,:,:3]+=(fetch(ex-30+grain*8,ey+38+dx*7)[:,:,:3]-color[:,:,:3])*bib[...,None]
        px[:300,:300]=color
        img.pixels.foreach_set(px[::-1].copy().ravel())
        img.update()
        img.pack()
        top=self.project(p)
        bot=self.project(p,True)
        self.surface(p,top,bot,h-mid,np.stack([x,x*0,h-mid],axis=-1))
        _,fs,uv,_,_=self.buff[-1]
        mapping=np.stack([4.5+291*(y-knots[0])/(focus-knots[0]),
                          4.5+291*np.arccos(np.cos(a))/pi+0*y],axis=-1)
        valid=y.ravel()[fs].max(1)<=focus
        uv[valid]=mapping.reshape(-1,2)[fs[valid]]
        self.flush('Head, neck and breast')

    def ellipsoid(self,center,radii):
        a,b=np.mgrid[-1.56:1.56:16j,0:2*pi:28j]
        b*=27/28
        vec=np.stack([np.cos(a)*np.cos(b),np.cos(a)*np.sin(b),np.sin(a)],axis=-1)*radii
        p=vec+center
        self.surface(p,p[...,:2],p[...,:2],vec[...,2],vec)

    def face(self):
        cy,r,tip=self.head
        n=self.name
        iris={'pigeon':(.78,.19,.012),'gull':(.68,.49,.135),
              'falcon':(.11,.05,.009),'kite':(.125,.058,.014)}.get(n,(.046,.026,.016))
        orbit={'falcon':(.71,.39,.022),'gull':(.365,.14,.032),
               'pigeon':(.38,.29,.27)}.get(n,(.032,.022,.018))
        # One concentric cornea per side. Its outer rim follows the cheek
        # curvature so there are no stacked spheres or floating pupils.
        size={'sparrow':.19,'crow':.143,'falcon':.178,'kite':.155}.get(n,.161)
        for sign in [-1,1]:
            d,a=np.mgrid[0:1:23j,0:2*pi:64j]
            a*=63/64
            t=.006+1.27*d
            y=cy+r*(-.15+size*t*np.cos(a))
            h=r*(.61+size*t*np.sin(a)*.96)
            w,z,mid=self.profile(y)
            rim=w*np.sqrt(np.maximum(0,1-((h-mid)/z)**2))
            depth=np.interp(t,[0,.42,.72,.84,.93,1.12,1.276],
                            [.042,.038,.028,.014,.018,.025,-.04])
            pos=np.stack([sign*(rim+r*depth),y,h],axis=-1)
            self.surface(pos,pos[...,:2],pos[...,:2],t,[sign,0,0])
            self.flush_eye(sign,iris,orbit)
        # The opposing mandibles taper together. In raptors only the upper
        # mandible extends through the hook.
        hook={'kite':.45,'falcon':.49,'crow':.22,'gull':.12}.get(n,.14)
        bill={'kite':(.55,.32,.044),'falcon':(.72,.452,.032),'gull':(.96,.51,.019),
              'crow':(.024,.024,.029)}.get(n,(.078,.063,.062))
        length_factor={'crow':.47,'falcon':.49,'kite':.47,'gull':.32}.get(n,.36)
        length=max(tip+r*length_factor,cy-.45*r)
        for sign in [1,-1]:
            t,a=np.mgrid[0:1:50j,0:2*pi:36j]
            a*=35/36
            shape=.016+(1-t**(2.7 if n=='gull' else 1.65))**.69
            if sign==-1 and n in ('kite','falcon'):
                t*=.74
            x=(.425 if n in ('falcon','kite') else .356)*r*shape*np.cos(a)
            y=length*(1-t)
            z=r*(.34-hook*t**5-.062*t)
            z+=sign*r*((.27 if sign>0 else .142)*shape*(1+np.sin(a))+.009)
            pos=np.stack([x,y,z],axis=-1)
            self.surface(pos,pos[...,:2],pos[...,:2],np.sin(a),np.stack([x,x*0,sign*np.sin(a)],axis=-1))
        self.flush('Bill')
        ob=self.objects[-1]
        ob.data.materials.clear()
        for tint in [bill,(.018,.017,.023),(.59,.041,.008)]:
            ob.data.materials.append(material('Keratin',tint,.42))
        for poly in ob.data.polygons:
            d=(poly.center.y/self.scale[1]+self.total*.5)/tip
            if n in ('falcon','kite','gull') and d<(.43 if n=='gull' else .71):
                poly.material_index=2 if n=='gull' and d<.195 else 1
        if n in ('kite','falcon'):
            for sign in [-1,1]:
                self.ellipsoid([sign*.17*r,cy-.91*r,.595*r],[r*.19,r*.29,r*.18])
            self.flush('Cere',material('Cere',bill,.46))
        if n=='pigeon':
            for s in [-1,1]:
                self.ellipsoid([s*.123*r,tip*.865,r*.64],[r*.132,r*.23,r*.118])
            self.flush('Cere',material('Cere',(.58,.52,.48)))
        # Tiny recessed nares are scaled to each bill's local cross-section.
        f=.39 if n=='gull' else .455
        for sign in [-1,1]:
            shape=.016+(1-f**(2.7 if n=='gull' else 1.65))**.69
            self.ellipsoid([sign*(.42 if n in ('kite','falcon') else .352)*r*shape,length*(1-f),r*(.34-.062*f+.24*shape)],
                           [r*.021,r*.083,r*.035])
        self.flush('Nares',material('Nares',(.008,.007,.006)))

    def flush_eye(self,sign,iris,orbit):
        self.flush('Right eye' if sign>0 else 'Left eye')
        ob=self.objects[-1]
        ob.data.materials.clear()
        for label,tint,rough in [('Pupil',(.003,.003,.003),.15),
                                  ('Iris',iris,.24),('Limbus',(.014,.01,.008),.26),
                                  ('Eyelid',orbit,.51)]:
            ob.data.materials.append(material(label,tint,rough))
        for poly in ob.data.polygons:
            band=poly.index//64
            poly.material_index=0 if band<9 or poly.index==1408 else 1 if band<14 else 2 if band<16 else 3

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
