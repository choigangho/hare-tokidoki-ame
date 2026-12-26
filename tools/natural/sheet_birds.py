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

    def vane(self,base,tip,width,thick):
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
        # Predators have one continuous closed loft from hooked tip through
        # the cere and forehead to the nape. Each row specifies transverse
        # radius and the upper and lower limits of its sagittal section.
        hawk=self.name in ('kite','falcon')
        kite=self.name=='kite'
        self.raptor=hawk
        if hawk:
            stations=np.array([
                [0, .009, -.27,-.29],
                [.015,.065,.035,-.26],
                [.048,.145,.23,-.17],
                [.11,.23,.394,.0],
                [.19,.313,.483,.017],
                [.255,.364,.536,.019],
                [.325,.422,.602,-.005],
                [.39,.465,.763,-.033],
                [.455,.57,.89,-.134],
                [.60,.693,1.034,-.369],
                [.77,.817,1.114,-.65],
                [.95,.91,1.15,-.869],
                [1.18,.968,1.18,-.937],
                [1.48,1.,1.158,-.935],
                [1.82,1.013,1.02,-.924],
                [2.18,1.01,.76,-1.05],
            ])
            if kite:
                stations[:8,2]-=[.02,.02,.034,.05,.056,.048,.042,.035]
                stations[:8,3]+=.031
                stations[9:15,2]+=.095
            eye_y=cy-.15*r
            knots=list(stations[:,0]*eye_y)+[chest,start*.87,start,start*1.24]
            widths=list(stations[:,1])+[1.46,1.39,1.05,.04]
            heights=list((stations[:,2]-stations[:,3])*.5)+[1.63,1.37,1.13,.04]
            centers=list((stations[:,2]+stations[:,3])*.5)+[-.15,-.24,-.08,.0]
        else:
            # Each species has its own culmen, gonys, forehead slope and throat.
            # Coordinates are distances from the bill tip in eye-length units.
            outline={
                'gull':[
                    [.00,.012,.12,.086],[.022,.091,.237,.08],[.108,.162,.334,.118],
                    [.212,.168,.352,.15],[.415,.207,.431,.17],[.531,.295,.536,.134],
                    [.61,.418,.807,.08],[.727,.624,1.006,-.184],[.919,.788,1.158,-.40],
                    [1.08,.897,1.185,-.612],[1.275,.907,1.093,-.656],[1.49,.813,.931,-.685],
                    [1.675,.807,.835,-.954]],
                'crow':[
                    [.00,.013,.16,.128],[.024,.102,.284,.13],[.155,.226,.502,.155],
                    [.354,.308,.674,.16],[.497,.395,.753,.116],[.561,.452,.814,.032],
                    [.663,.576,1.089,-.124],[.778,.733,1.239,-.41],[.976,.927,1.327,-.63],
                    [1.181,.97,1.286,-.761],[1.394,.91,1.086,-.865],[1.59,.98,.838,-1.04]],
                'pigeon':[
                    [.00,.01,.11,.086],[.063,.09,.219,.127],[.20,.188,.378,.11],
                    [.323,.265,.464,.156],[.407,.299,.578,.175],[.49,.416,.578,.151],
                    [.573,.553,.874,.035],[.691,.699,1.067,-.211],[.96,.91,1.321,-.424],
                    [1.174,.972,1.367,-.57],[1.439,.887,1.132,-.668],[1.694,.779,.851,-.719],
                    [2.115,.838,.643,-1.054]],
                'sparrow':[
                    [.00,.014,.245,.23],[.076,.128,.327,.222],[.227,.281,.50,.148],
                    [.371,.415,.653,.086],[.466,.561,.706,.012],[.545,.643,.832,-.228],
                    [.673,.78,1.049,-.432],[.94,1.009,1.294,-.625],[1.262,1.08,1.35,-.77],
                    [1.525,1.047,1.138,-.827],[1.817,1.056,.824,-1.046]],
                'swallow':[
                    [.00,.011,.282,.259],[.074,.142,.365,.216],[.203,.262,.425,.176],
                    [.314,.413,.479,.152],[.424,.519,.544,.082],[.526,.648,.797,-.035],
                    [.721,.818,.979,-.287],[.943,.96,1.082,-.467],[1.261,.996,1.02,-.633],
                    [1.521,.91,.781,-.69],[1.88,.88,.633,-.899]],
            }
            stations=np.array(outline[self.name])
            eye_y=cy-.15*r
            knots=list(stations[:,0]*eye_y)+[chest,start*.87,start,start*1.24]
            widths=list(stations[:,1])+[1.46,1.39,1.05,.04]
            heights=list((stations[:,2]-stations[:,3])*.5)+[1.63,1.37,1.13,.04]
            centers=list((stations[:,2]+stations[:,3])*.5)+[-.15,-.24,-.08,.0]
        if self.name in ('pigeon','gull','swallow'):
            top={'pigeon':.49,'gull':.51,'swallow':.39}[self.name]
            for j,t in enumerate(knots):
                if t<top*eye_y:
                    heights[j]*=1+(.84 if self.name=='gull' else .42)*np.sin(pi*t/(top*eye_y))
        self.bill_end={'gull':.594,'crow':.607,'swallow':.452,
                       'sparrow':.475,'pigeon':.48}.get(self.name,.41)
        def commissure(t):
            if self.name=='swallow':
                return .258-.083*t+.021*np.sin(t*5.3)
            if self.name=='gull':
                return .18+.097*t-.057*np.exp(-((t-.08)/.085)**2)
            if self.name=='crow':
                return .154+.21*t+.034*np.sin(5.9*t)
            if self.name=='pigeon':
                return .106+.143*t+.087*np.sin(3.8*t)
            return .238+.056*np.sin(4.8*t)-.062*t
        samples=np.linspace(knots[0],knots[-1],1900)
        def curve(values):
            arr=np.interp(samples,knots,values)
            for _ in range(63):
                arr[1:-1]=(arr[:-2]+arr[2:]+2*arr[1:-1])/4
            return arr*r
        sections=list(map(curve,(widths,heights,centers)))
        def profile(y):
            return tuple(np.interp(y,samples,section) for section in sections)
        self.profile=profile
        a=np.arange(144)*pi/72
        xs=np.r_[np.linspace(knots[0],cy+1.2*r,162,endpoint=False),
                 np.linspace(cy+1.2*r,knots[-1],105)]
        y=xs[:,None]+0*a
        w,z,mid=profile(y)
        h=mid+z*np.cos(a)
        side=w*np.sin(a)
        d=np.hypot((y-cy)/r+.15,h/r-.61)
        # Recess the globe and let the bony brow project past the upper lid.
        brow=np.exp(-(((y-cy)/r+.27)/.46)**2-((h/r-.83-.12*(y-cy)/r)/.125)**2)
        depth=1-.125*np.exp(-(d/.225)**2)+.018*np.exp(-((d-.26)/.08)**2)
        depth+={'falcon':.162,'kite':.143,'crow':.079,'swallow':.038,'gull':.061,'pigeon':.029,'sparrow':.046}[self.name]*brow
        if hawk:
            lip=.187-.10*((y/eye_y-.54)*2.23)**2
            depth-=.083*np.exp(-((h/r-lip)/.037)**2)*np.clip((.87-y/eye_y)/.12,0,1)
            nostril=((y/eye_y-.345)/.059)**2+((h/r-.447)/.071)**2
            depth-=.136*np.exp(-nostril)
        else:
            t=y/eye_y
            lip=commissure(t)
            depth-=.125*np.exp(-((h/r-lip)/.028)**2)*np.clip((.85-t)/.15,0,1)
            naris=((t-self.bill_end*.628)/.081)**2+((h/r-lip-.153)/.047)**2
            depth-=.119*np.exp(-naris)
        # Small directional variation in the silhouette follows the feather lay.
        grain=.004*np.sin(53*a+4*y/r)*np.cos(21*a-11*y/r)
        x=side*(depth+grain*np.clip((y/cy-.4)*3,0,1))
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
        if hawk:
            # Calibrated side-face axes. Reserve a smooth continuation of the
            # cheek below the eye and follow the real pale malar patch.
            t=ys/eye_y
            zeta=hh/r
            src_x=ex+(t-1)*(43 if not kite else 43)
            src_y=ey+(.61-zeta)*(33.0 if not kite else 31.0)
            mask=ease((1.74-t)/.68)
            prof=fetch(src_x,src_y)
            detail=fetch(ex+16+grain*12,ey-6+grain*13+dz*9)
            iris_gap=ease((1.33-np.hypot((src_x-ex)/er,(src_y-ey)/er))/.46)
            gap=np.maximum(iris_gap,ease((.68-t)/.18))
            prof+=(detail-prof)*gap[...,None]
            side_weight=mask*ease((np.sin(theta)-.14)/.32)
            color+=(prof-color)*side_weight[...,None]
            cere=([.78,.638,.361] if kite else [.96,.711,.183])
            # Intrinsic keratin change across the upper jaw, with a dark rim
            # below the cere continuing to the oral commissure.
            lip=.187-.10*((t-.54)*2.23)**2
            jaw=ease((.46-t+.07*zeta)/.081)
            line=ease((.91-t)/.09)*ease((t-.08)/.07)
            edge=np.exp(-((zeta-lip)/(.038+.012*np.sin(theta)))**2)*line
            horny=np.array([.16,.161,.187])+np.clip(zeta*.31+t*.25,.025,.21)[...,None]
            cere_mask=ease((zeta-.086)/.142)*ease((t+.09*zeta-.206)/.108)
            fleshy=ease((.58-t-(zeta-.33)**2*.47)/.12)
            cover=np.maximum(jaw,fleshy*ease((zeta-.09)/.098))*ease((.759-zeta)/.153)
            radius=np.hypot((t-.285)/.262,(zeta-.357)/.297)
            rounded=ease((1.1-radius)/.36)
            cover*=np.maximum(rounded,ease((.266-t)/.095))
            horny+=(np.array(cere)-horny)*cere_mask[...,None]
            color[:,:,:3]+=(horny-color[:,:,:3])*cover[...,None]
            gape=np.exp(-((zeta-lip-.054)/.043)**2)*line*ease((t-.22)/.17)
            color[:,:,:3]+=(np.array(cere)-color[:,:,:3])*gape[...,None]
            color[:,:,:3]*=(1-.84*edge)[...,None]
            naris=((t-.345)/.043)**2+((zeta-.447)/.052)**2
            color[:,:,:3]*=(1-.94*np.exp(-naris))[...,None]
            if not kite:
                # Ivory throat and dark malar stripe below the peregrine eye.
                chin=ease((t-.41)/.31)*ease((.085-zeta)/.19)*ease((2.05-t)/.38)
                cheek=ease((t-1.11)/.23)*ease((.4-zeta)/.35)*ease((2.04-t)/.25)
                ivory=np.array([.887,.842,.751])+grain[...,None]*.38
                mask=np.maximum(chin,cheek)[...,None]
                color[:,:,:3]+=(ivory-color[:,:,:3])*mask*.74
                stripe=.20+.134*zeta+.19*grain
                moustache=ease((stripe-abs(t-1.02+.17*zeta))/.079)
                moustache*=ease((zeta+.677+grain*.68)/.34)*ease((.665-zeta)/.21)
                color[:,:,:3]+=(np.array([.132,.144,.171])-color[:,:,:3])*moustache[...,None]*.91
        else:
            t=ys/eye_y
            zeta=hh/r
            lip=commissure(t)
            boundary=self.bill_end+.043*np.cos((zeta-lip)*6)-.13*(zeta-lip)
            mouth_width=.945 if self.name=='swallow' else .842
            jaw=ease((boundary-t+grain*.062)/.072)
            crease=ease((mouth_width-t)/.13)*np.exp(-((zeta-lip)/.022)**2)
            fold=ease((mouth_width-t)/.12)*np.exp(-((zeta-lip-.031)/.042)**2)
            tint={'gull':[.988,.719,.145],'crow':[.111,.119,.13],
                  'swallow':[.142,.135,.129],'pigeon':[.264,.24,.246],
                  'sparrow':[.162,.14,.129]}[self.name]
            keratin=np.zeros_like(color[:,:,:3])+tint
            keratin+=(.057*np.cos(theta)+grain*.18)[...,None]
            if self.name=='gull':
                keratin+=(np.array([.105,.094,.117])-keratin)*ease((.223-t)/.031)[...,None]
                keratin+=(np.array([.815,.137,.044])-keratin)*ease((.108-t)/.038)[...,None]
            if self.name=='pigeon':
                pale=ease((zeta-.321)/.09)*ease((t-.203)/.085)
                keratin+=(np.array([.822,.789,.748])-keratin)*pale[...,None]
            color[:,:,:3]+=(keratin-color[:,:,:3])*np.maximum(jaw,fold*.83)[...,None]
            color[:,:,:3]*=(1-.735*crease)[...,None]
            hole=((t-self.bill_end*.628)/.064)**2+((zeta-lip-.153)/.031)**2
            color[:,:,:3]*=(1-.87*np.exp(-hole))[...,None]
        # Directional microstructure on the crown and cheeks. Retain the
        # original sheet pigment under the fine streaks.
        feather=np.sin(u*1.27+1.85*np.sin(v*.11+u*.16)+1.1*grain)
        fade=ease((ys/cy-.75)/.21)
        feather*=np.sin(.12*v+.25*u)*fade
        color[:,:,:3]*=(1+(.07*feather+.18*grain)*ease((ys/cy-.4)/.29))[...,None]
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
        self.filaments(knots[0], focus)

    def filaments(self, start, focus):
        # Closed, tapered crown and cheek feathers share the plumage UV island.
        # Each base is buried under the skull. The distal ridge rises away
        # from the skin, catching grazing light most strongly on the nape.
        cy,r,_=self.head
        rng=np.random.default_rng(112)
        shag={'kite':1.26,'crow':1.04,'falcon':.69,'gull':.37,
              'pigeon':.66,'sparrow':.89,'swallow':.56}[self.name]
        t,b=np.mgrid[0:1:8j,0:2*pi:8j]
        b*=7/8
        for j in range(15):
            for i in range(32):
                a=(i+.52*(j%2)+rng.uniform(-.28,.28))*2*pi/32
                p=(j+rng.uniform(-.4,.4))/15
                base=cy+r*(p*1.97-.34)
                if base<cy+.14*r and abs(math.cos(a)-.48)<.53:
                    continue
                length=r*rng.uniform(.235,.43)
                y=base+length*t
                width=.069*(.01+np.sin(np.pi*t))**.53
                angle=a+width*np.sin(b)+t*.058*np.sin(a)
                w,z,h=self.profile(y)
                lift=r*(shag*(.004+.005*p)*t+.005*np.cos(b)*np.sin(pi*t)-.018*(1-t)**2)
                shell=np.stack([np.sin(angle)*(w+lift),y,h+(z+lift)*np.cos(angle)],axis=-1)
                offset=np.stack([np.sin(angle),y*0,np.cos(angle)],axis=-1)
                uv=np.stack([4.5+291*(y-start)/(focus-start),
                             4.5+291*np.arccos(np.cos(angle))/pi],axis=-1)
                self.surface(shell,uv,uv,t,offset*np.cos(b)[...,None])
        self.flush('Crown and cheek feathers')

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
        size={'sparrow':.182,'crow':.151,'falcon':.203,'kite':.183}.get(n,.163)
        for sign in [-1,1]:
            d,a=np.mgrid[0:1:23j,0:2*pi:64j]
            a*=63/64
            t=.006+1.27*d
            y=cy+r*(-.15+size*t*np.cos(a))
            h=r*(.61+size*t*(np.sin(a)*(.848 if self.raptor else .93)+.105*np.cos(a)))
            w,z,mid=self.profile(y)
            rim=w*np.sqrt(np.maximum(0,1-((h-mid)/z)**2))
            depth=np.interp(t,[0,.42,.72,.84,.93,1.12,1.276],
                            [.046,.039,.013,-.012,-.018,.006,-.087])
            pos=np.stack([sign*(rim+r*depth),y,h],axis=-1)
            self.surface(pos,pos[...,:2],pos[...,:2],t,[sign,0,0])
            self.flush_eye(sign,iris,orbit)

    def flush_eye(self,sign,iris,orbit):
        self.flush('Right eye' if sign>0 else 'Left eye')
        ob=self.objects[-1]
        ob.data.materials.clear()
        for label,tint,rough in [('Pupil',(.002,.002,.002),.235),
                                  ('Iris',iris,.165),('Limbus',(.014,.01,.008),.26),
                                  ('Eyelid',orbit,.51)]:
            ob.data.materials.append(material(label,tint,rough))
        for mat in list(ob.data.materials)[:2]:
            shader=mat.node_tree.nodes.get('Principled BSDF')
            shader.inputs['Coat Weight'].default_value=.087
            shader.inputs['IOR'].default_value=1.27
            shader.inputs['Coat Roughness'].default_value=.11
        for poly in ob.data.polygons:
            band=poly.index//64
            poly.material_index=0 if band<11 or poly.index==1408 else 1 if band<15 else 2 if band<16 else 3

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
