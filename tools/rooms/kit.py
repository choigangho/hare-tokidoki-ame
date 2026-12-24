"""실내 모형 만들기. 면마다 빛 그림(lightmap) 자리를 하나씩 받는다.

좌표는 방 안 기준 m: x 창을 보고 섰을 때 오른쪽, y 위, z 창에서 안쪽(복도 쪽).
색은 sRGB 16진수로 적고 꼭짓점에는 제곱근으로 담는다(셰이더에서 제곱해 되돌린다).
"""
import json
import struct
import numpy as np

DENSITY = 24.          # 빛 그림 1m 의 칸 수
FLAT = ('lino','board','slab','plank')
LAP = .01
SPARE = .045           # 때를 그리는 점을 솎을 때 봐주는 색 차이


def linear(tint):
    c = np.array([int(tint[i:i+2],16) for i in (0,2,4)])/255
    return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)


def turn(yaw=0.,pitch=0.,roll=0.):
    """yaw 위에서 볼 때 반시계(도), pitch x축, roll z축."""
    a,b,c = np.radians([yaw,pitch,roll])
    ry = np.array([[np.cos(a),0,np.sin(a)],[0,1,0],[-np.sin(a),0,np.cos(a)]])
    rx = np.array([[1,0,0],[0,np.cos(b),-np.sin(b)],[0,np.sin(b),np.cos(b)]])
    rz = np.array([[np.cos(c),-np.sin(c),0],[np.sin(c),np.cos(c),0],[0,0,1]])
    return ry@rx@rz


class Room:
    def __init__(self):
        self.parts = {}      # (물체, 재질) -> 배열 묶음
        self.charts = []     # 빛 그림 칸
        self.solids = []     # 걷는 판정: x0,z0,x1,z1. 여러 층이면 뒤에 아래·위 높이를 더한다
        self.level = None    # 지금 만드는 층의 (아래, 위) 높이
        self.at = np.zeros(3)
        self.spin = np.eye(3)
        self.object = 'room'
        self.thin = False
        self.decal = False   # 테이프나 글씨처럼 면에 딱 붙은 것. 밑의 면에 그늘을 지우지 않는다
        self.wear = 0.       # 낡은 정도 0~1. 꼭짓점 색의 알파에 담겨 셰이더가 때와 벗겨진 칠을 그린다
        self.recent = []     # 상자 하나가 막 만든 면들

    # 가구를 만들 자리를 옮긴다. with room.place(...): 안에서는 가구 기준 좌표를 쓴다.
    def place(self,x=0.,y=0.,z=0.,yaw=0.,pitch=0.,roll=0.):
        room = self
        class Spot:
            def __enter__(spot):
                spot.old = room.at,room.spin
                room.at = room.at+room.spin@np.array([x,y,z],float)
                room.spin = room.spin@turn(yaw,pitch,roll)
            def __exit__(spot,*_):
                room.at,room.spin = spot.old
        return Spot()

    def old(self,wear):
        """with r.old(.5): 안에서 만든 것은 그만큼 낡아 보인다."""
        room = self
        class Spell:
            def __enter__(spell): spell.was = room.wear; room.wear = wear
            def __exit__(spell,*_): room.wear = spell.was
        return Spell()

    def solid(self,x0,z0,x1,z1):
        p = np.array([[x,0,z] for x in (x0,x1) for z in (z0,z1)])@self.spin.T+self.at
        self.solids.append([*p[:,[0,2]].min(0).round(3).tolist(),*p[:,[0,2]].max(0).round(3).tolist(),*(self.level or ())])

    def grid(self,mat,p,n,uv,tint,density=1.,size=None,shade=None,wear=None,least=2):
        """p[행][열] 격자. 바깥쪽에서 볼 때 열은 오른쪽, 행은 위쪽. shade 와 wear 는 점마다의 밝기(색)와 낡은 정도."""
        p = np.asarray(p,float)@self.spin.T+self.at
        n = np.asarray(n,float)@self.spin.T
        rows,cols = p.shape[:2]
        if size is None:
            size = (np.linalg.norm(np.diff(p,axis=1),axis=2).sum(1).max(),np.linalg.norm(np.diff(p,axis=0),axis=2).sum(0).max())
        w,h = [int(np.clip(np.ceil(s*DENSITY*density)+1,2,420*max(1.,density))) for s in size]
        w = max(w,least)
        part = self.parts.setdefault((self.object,mat),dict(p=[],n=[],uv=[],c=[],t=[],m=[],count=0))
        base = part['count']
        color = np.empty((rows*cols,4)); color[:,:3] = linear(tint); color[:,3] = self.wear if wear is None else np.asarray(wear,float).ravel()
        if shade is not None:
            shade = np.asarray(shade,float); color[:,:3] *= shade.reshape(rows*cols,-1) if shade.ndim else shade
        color = color.clip(0,1)
        j,i = np.mgrid[0:rows,0:cols]
        self.charts.append(dict(w=w,h=h,p=p,n=n,thin=self.thin,decal=self.decal,key=(self.object,mat),
                                base=base,st=np.stack([i/max(cols-1,1),j/max(rows-1,1)],-1).reshape(-1,2)))
        part['p'].append(p.reshape(-1,3)); part['n'].append(n.reshape(-1,3)); part['uv'].append(np.asarray(uv,float).reshape(-1,2))
        part['c'].append(color); part['m'].append(np.full(rows*cols,len(self.charts)-1))
        self.recent.append((p.reshape(-1,3),n.reshape(-1,3),np.asarray(uv,float).reshape(-1,2),color,np.full(rows*cols,len(self.charts)-1)))
        k = base+(j*cols+i)[:-1,:-1].ravel()
        part['t'].append(np.stack([k,k+1,k+cols+1,k,k+cols+1,k+cols],1).reshape(-1,3))
        part['count'] += rows*cols
        return base,rows,cols

    def face(self,mat,o,du,dv,tint='ffffff',uv=None,density=1.,shift=(0.,0.)):
        """o 에서 du(오른쪽) × dv(위)로 펼친 네모. 앞면은 du × dv 쪽이다. uv 를 비우면 m 단위."""
        o,du,dv = (np.asarray(v,float) for v in (o,du,dv))
        n = np.cross(du,dv); n /= np.linalg.norm(n)
        if mat in FLAT and uv is None:
            # 바닥과 천장은 벽 속으로 조금 밀어 넣는다. 딱 맞대면 멀리서 이음매에 하얀 점이 샌다.
            a,b = du/np.linalg.norm(du)*LAP,dv/np.linalg.norm(dv)*LAP
            o,du,dv,shift = o-a-b,du+2*a,dv+2*b,(shift[0]-LAP,shift[1]-LAP)
        p = np.array([[o,o+du],[o+dv,o+du+dv]])
        if uv is None:
            a,b = np.linalg.norm(du),np.linalg.norm(dv)
            uv = [[shift,(shift[0]+a,shift[1])],[(shift[0],shift[1]+b),(shift[0]+a,shift[1]+b)]]
        else:
            u0,v0,u1,v1 = uv          # 그림의 왼쪽 위 → 오른쪽 아래
            uv = [[(u0,v1),(u1,v1)],[(u0,v0),(u1,v0)]]
        self.grid(mat,p,np.broadcast_to(n,(2,2,3)),uv,tint,density)

    @staticmethod
    def spare(look,m,k):
        """때를 그릴 칸 수. look(m,k) 는 (자리, 색 배율, 낡음)을 준다. 고르게 변하는 쪽은 칸을 넓혀도 같은 그림이 나오니 점을 아낀다."""
        def both(m,k): p,shade,wear = look(m,k); return np.concatenate([np.broadcast_to(shade,p.shape),np.broadcast_to(wear,p.shape[:2])[...,None]],-1)
        every = both(m,k)
        def few(axis,n):
            v = np.moveaxis(every,axis,0); at = np.linspace(0,1,n+1)
            for c in range(1,n):
                i = np.minimum((at*c).astype(int),c-1); f = (at*c-i)[:,None,None]; w = np.moveaxis(both(c,k) if axis else both(m,c),axis,0)
                if abs(w[i]*(1-f)+w[i+1]*f-v).max()<SPARE: return c
            return n
        return few(1,m),few(0,k)

    def rough(self,mat,o,du,dv,tint,dirt,step=.12,density=1.,shift=(0.,0.)):
        """때가 낀 넓은 면. dirt(방 안 좌표) 가 점마다 (색 배율, 낡은 정도)를 준다."""
        o,du,dv = (np.asarray(v,float) for v in (o,du,dv)); a,b = np.linalg.norm(du),np.linalg.norm(dv); n = np.cross(du,dv); n /= np.linalg.norm(n)
        if mat in FLAT:
            o,du,dv,shift = o-du/a*LAP-dv/b*LAP,du*(1+2*LAP/a),dv*(1+2*LAP/b),(shift[0]-LAP,shift[1]-LAP); a,b = a+2*LAP,b+2*LAP
        def look(m,k):
            s,t = np.meshgrid(np.linspace(0,1,m+1),np.linspace(0,1,k+1)); p = o+s[...,None]*du+t[...,None]*dv; shade,wear = dirt(p@self.spin.T+self.at)
            return s,t,p,np.broadcast_to(shade,s.shape+(3,)),np.broadcast_to(wear,s.shape)
        s,t,p,shade,wear = look(*self.spare(lambda m,k: look(m,k)[2:],int(np.ceil(a/step)),int(np.ceil(b/step))))
        self.grid(mat,p,np.broadcast_to(n,p.shape),np.stack([shift[0]+s*a,shift[1]+t*b],-1),tint,density,shade=shade,wear=wear)

    def box(self,mat,x,y,z,w,h,d,tint='ffffff',bevel=.004,skip='',density=1.,grain='x'):
        """가운데 x,z 와 바닥 y, 크기 w,h,d. skip 에 적은 면(x X y Y z Z, 소문자가 작은 쪽)은 만들지 않는다."""
        lo = np.array([x-w/2,y,z-d/2]); hi = np.array([x+w/2,y+h,z+d/2])
        b = min(bevel,w*.3,h*.3,d*.3)
        if b<=.0011: b = 0.          # 모서리 면을 안 만들 만큼 가늘면 면을 끝까지 댄다
        e = np.eye(3)
        faces = {'X':(0,1,2,1),'x':(0,-1,2,1),'Y':(1,1,0,2),'y':(1,-1,0,2),'Z':(2,1,0,1),'z':(2,-1,0,1)}
        along = {'x':0,'y':1,'z':2}[grain]
        corner = {}; self.recent.clear()
        for name,(axis,sign,ua,va) in faces.items():
            if name in skip:
                continue
            u,v = e[ua],e[va]
            if np.cross(u,v)[axis]*sign<0:
                u = -u
            c = (lo+hi)/2; c[axis] = hi[axis] if sign>0 else lo[axis]
            # 옆면을 안 만드는 쪽은 모서리를 깎지 않고 끝까지 댄다. 안 그러면 그 폭만큼 틈이 생겨 바깥이 비친다.
            def ends(k,way):
                small,large = 'xyz'[k] in skip,'XYZ'[k] in skip
                if way<0: small,large = large,small
                half = (hi-lo)[k]/2
                return half-b*(not small),half-b*(not large)
            (u0,u1),(v0,v1) = ends(ua,u[ua]),ends(va,1)
            p = np.array([[c-u*u0-v*v0,c+u*u1-v*v0],[c-u*u0+v*v1,c+u*u1+v*v1]])
            # 나뭇결은 grain 축을 따라간다. 면마다 시작을 달리해 같은 무늬가 이어지지 않게 한다.
            seed = (x*3.71+y*1.93+z*2.57+axis*.37)%7.
            q = np.stack([p@e[along],p@e[va if ua==along else ua]],-1) if along!=axis else np.stack([p@u,p@v],-1)
            base,_,_ = self.grid(mat,p,np.broadcast_to(e[axis]*sign,(2,2,3)),q+seed,tint,density)
            for r in range(2):
                for s in range(2):
                    side = tuple(1 if t>0 else -1 for t in (p[r,s]-(lo+hi)/2))
                    corner[name,side] = base+2*r+s
        if b<=.0011:
            return
        part = self.parts[self.object,mat]
        P,N,U,C,M = [np.concatenate([k[j] for k in self.recent]) for j in range(5)]
        first = part['count']-len(P)
        tri,extra = [],[]
        size = [h*d,w*d,w*h]
        names = {(a,s):n for n,(a,s,_,_) in faces.items()}
        def twin(i,of):
            """i 자리의 점을 of 가 놓인 면의 빛 그림에 붙여 새로 만든다. 모서리 면이 남의 칸을 가로지르지 않게 한다."""
            extra.append((i-first,of-first)); return part['count']+len(extra)-1
        def put(ids,out):
            real = [i-first if i<part['count'] else extra[i-part['count']][0] for i in ids]
            n = np.cross(P[real[1]]-P[real[0]],P[real[2]]-P[real[0]])
            tri.append(ids if n@(self.spin@out)>0 else ids[::-1])
        for a1 in range(3):
            for a2 in range(a1+1,3):
                a3 = 3-a1-a2
                for s1 in (-1,1):
                    for s2 in (-1,1):
                        f,g = names[a1,s1],names[a2,s2]
                        if f in skip or g in skip:
                            continue
                        # 넓은 면의 빛을 쓴다. 좁은 옆면은 틈에 묻혀 어두울 때가 많다.
                        if size[a1]<size[a2]:
                            f,g = g,f
                        side = lambda s3: tuple({a1:s1,a2:s2,a3:s3}[k] for k in range(3))
                        i0,i1 = corner[f,side(-1)],corner[f,side(1)]
                        i2,i3 = twin(corner[g,side(1)],i1),twin(corner[g,side(-1)],i0)
                        out = e[a1]*s1+e[a2]*s2
                        put([i0,i1,i2],out); put([i0,i2,i3],out)
        for s in np.ndindex(2,2,2):
            side = tuple(2*k-1 for k in s)
            ids = [corner.get((names[a,side[a]],side)) for a in range(3)]
            if None not in ids:
                ids.sort(key=lambda i:-size[[k for k in range(3) if corner[names[k,side[k]],side]==i][0]])
                put([ids[0],twin(ids[1],ids[0]),twin(ids[2],ids[0])],np.array(side,float))
        if not tri:
            return
        own,of = np.array(extra).T
        for key,a in (('p',P[own]),('n',N[own]),('uv',U[of]),('c',C[own]),('m',M[of])):
            part[key].append(a)
        part['twin'] = part.get('twin',[])+[np.stack([part['count']+np.arange(len(own)),of+first],1)]
        part['count'] += len(own)
        part['t'].append(np.array(tri))

    def tube(self,mat,points,r,tint='ffffff',seg=10,density=1.,caps=False,flat=False):
        """점을 잇는 관. r 은 숫자나 점마다의 반지름."""
        pts = np.asarray(points,float); r = np.broadcast_to(np.asarray(r,float),len(pts))
        way = np.gradient(pts,axis=0); way /= np.maximum(np.linalg.norm(way,axis=1,keepdims=True),1e-9)
        ref = np.array([0,1.,0]) if abs(way[0][1])<.9 else np.array([1.,0,0])
        a = np.linspace(0,2*np.pi,seg+1)
        ring,norm = [],[]
        for p,t,k in zip(pts,way,r):
            u = np.cross(ref,t); u /= np.linalg.norm(u); v = np.cross(t,u); ref = v if abs(t@np.array([0,1.,0]))<.999 else ref
            d = np.cos(a)[:,None]*u+np.sin(a)[:,None]*v
            ring.append(p+d*k); norm.append(d)
        run = np.r_[0,np.linalg.norm(np.diff(pts,axis=0),axis=1).cumsum()]
        uv = np.stack(np.broadcast_arrays(run[:,None],a[None]*r.mean()),-1)
        # 가는 관도 둘레를 여섯 칸은 잰다. 두 칸이면 한쪽 빛만 담겨 반쪽이 까맣다.
        self.grid(mat,ring,norm,uv,tint,density,least=6)
        if caps:
            for i,s in ((0,-1),(-1,1)):
                self.disc(mat,pts[i],way[i]*s,r[i],tint,seg)

    def disc(self,mat,at,n,r,tint='ffffff',seg=12,uv=None):
        n = np.asarray(n,float); ref = np.array([0,1.,0]) if abs(n[1])<.9 else np.array([0,0,-1.])
        u = np.cross(ref,n); u /= np.linalg.norm(u); v = np.cross(n,u)
        a = np.linspace(0,2*np.pi,seg+1)
        d = np.stack([np.cos(a),np.sin(a)],1)
        p = np.array([np.asarray(at)+0*(d@np.array([u,v])),np.asarray(at)+r*(d@np.array([u,v]))])
        t = np.stack([0*d,d*r])
        if uv is not None:
            u0,v0,u1,v1 = uv
            t = np.stack([(u0+u1)/2+t[...,0]/r*(u1-u0)/2,(v0+v1)/2-t[...,1]/r*(v1-v0)/2],-1)
        self.grid(mat,p[::-1],np.broadcast_to(n,(2,seg+1,3)),t[::-1],tint,size=(.05,.05))

    def lathe(self,mat,x,y,z,profile,tint='ffffff',seg=16,density=1.):
        """세로축으로 돌려 만든 물건. profile 은 (반지름, 높이)를 아래에서 위로."""
        prof = np.asarray(profile,float)
        a = np.linspace(0,-2*np.pi,seg+1)
        d = np.stack([np.cos(a),0*a,np.sin(a)],-1)
        p = prof[:,None,:1]*d+np.stack([0*prof[:,1],prof[:,1],0*prof[:,1]],-1)[:,None]+np.array([x,y,z])
        t = np.gradient(prof,axis=0); nr,ny = t[:,1],-t[:,0]
        k = np.maximum(np.hypot(nr,ny),1e-9)
        n = (nr/k)[:,None,None]*d+(ny/k)[:,None,None]*np.array([0,1.,0])
        uv = np.stack(np.broadcast_arrays(a[None]*prof[:,0].max(),prof[:,1][:,None]),-1)
        self.grid(mat,p,n,uv,tint,density)

    def rock(self,mat,x,y,z,r,tint,seed,flat=.7,fine=False):
        rng = np.random.default_rng(seed)
        if fine:                     # 가까이서 들여다보는 돌. 몇 군데를 평평하게 깎아 깨진 면을 낸다.
            lat,a = np.meshgrid(np.linspace(-.5*np.pi,.5*np.pi,11 if fine is True else 7),np.linspace(0,-2*np.pi,19 if fine is True else 12),indexing='ij')
            d = np.stack([np.cos(lat)*np.cos(a),np.sin(lat),np.cos(lat)*np.sin(a)],-1); cut = rng.normal(size=(11,3)); cut /= np.linalg.norm(cut,axis=1,keepdims=True)
            far = np.minimum(1.12,(rng.uniform(.62,.98,11)/np.maximum(d@cut.T,1e-3)).min(-1)); q = d*far[...,None]*[1.,flat,rng.uniform(.7,1.)]*r; q[...,1] -= q[...,1].min()
            n = np.cross(np.gradient(q,axis=1),np.gradient(q,axis=0)); k = np.linalg.norm(n,axis=2,keepdims=True); n = np.where(k>1e-9,n/np.maximum(k,1e-9),d); n *= np.sign((n*d).sum(-1,keepdims=True)+1e-9)
            return self.grid(mat,q+[x,y,z],n,q[...,:2]*3+seed%7,tint)
        lat = np.linspace(-1,1,5); prof = [(max(np.sqrt(max(1-t*t,0)),.05)*r,(t+1)*r*flat) for t in lat]
        a = np.linspace(0,-2*np.pi,8)
        k = rng.uniform(.72,1.18,(5,8)); k[:,-1] = k[:,0]
        p = np.array([[[x+q*np.cos(b)*k[i,j],y+h,z+q*np.sin(b)*k[i,j]] for j,b in enumerate(a)] for i,(q,h) in enumerate(prof)])
        c = np.array([x,y+r*flat,z]); n = p-c; n /= np.linalg.norm(n,axis=2,keepdims=True)
        self.grid(mat,p,n,p[...,:2]*3,tint)

    # ---------------------------------------------------------------- 묶기
    def pack(self,width=1024):
        """큰 칸부터 줄을 맞춰 채운다."""
        order = sorted(range(len(self.charts)),key=lambda i:(-self.charts[i]['h'],-self.charts[i]['w']))
        x = y = row = 0
        for i in order:
            c = self.charts[i]
            if x+c['w']>width:
                x,y,row = 0,y+row,0
            c['x'],c['y'] = x,y
            x += c['w']; row = max(row,c['h'])
        self.width,self.height = width,int(np.ceil((y+row)/64)*64)
        texel = []
        for i,c in enumerate(self.charts):
            t,s = np.mgrid[0:c['h'],0:c['w']]
            s,t = s/(c['w']-1),t/(c['h']-1)
            # 가장자리에서 옆 물체 속을 재지 않게 조금 안쪽에서 잰다.
            s,t = .5+(s-.5)*.985,.5+(t-.5)*.985
            rows,cols = c['p'].shape[:2]
            fi,fj = s*(cols-1),t*(rows-1)
            i0,j0 = np.minimum(fi.astype(int),cols-2),np.minimum(fj.astype(int),rows-2)
            a,b = (fi-i0)[...,None],(fj-j0)[...,None]
            mix = lambda q: q[j0,i0]*(1-a)*(1-b)+q[j0,i0+1]*a*(1-b)+q[j0+1,i0]*(1-a)*b+q[j0+1,i0+1]*a*b
            n = mix(np.broadcast_to(c['n'],c['p'].shape)); n = n/np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1e-9)
            v,u = np.mgrid[c['y']:c['y']+c['h'],c['x']:c['x']+c['w']]
            texel.append(np.concatenate([u[...,None],v[...,None],mix(c['p']),n],-1).reshape(-1,8))
        self.texels = np.concatenate(texel)
        for part in self.parts.values():
            for key in ('p','n','uv','c','m','t'):
                part[key] = np.concatenate(part[key])
            uv2 = np.zeros((part['count'],2)); part['uv2'] = uv2
        for c in self.charts:
            part = self.parts[c['key']]
            k = slice(c['base'],c['base']+len(c['st']))
            part['uv2'][k] = (np.array([c['x'],c['y']])+.5+c['st']*np.array([c['w']-1,c['h']-1]))/[self.width,self.height]
        for part in self.parts.values():
            for pair in part.get('twin',[]):
                part['uv2'][pair[:,0]] = part['uv2'][pair[:,1]]

    def write(self,path):
        """glTF 하나. 물체마다 메시 하나, 재질은 이름만 담는다."""
        blob,views,accs,meshes,mats = bytearray(),[],[],[],{}
        def add(a,comp,kind,target,normal=False):
            while len(blob)%4: blob.append(0)
            views.append(dict(buffer=0,byteOffset=len(blob),byteLength=a.nbytes,target=target))
            acc = dict(bufferView=len(views)-1,componentType=comp,count=len(a) if kind!='SCALAR' else a.size,type=kind)
            if normal: acc['normalized'] = True
            if kind=='VEC3': acc.update(min=a.min(0).tolist(),max=a.max(0).tolist())
            blob.extend(a.tobytes()); accs.append(acc)
            return len(accs)-1
        for name in dict.fromkeys(k[0] for k in self.parts):
            prims = []
            for (obj,mat),q in self.parts.items():
                if obj!=name: continue
                color = np.c_[np.sqrt(q['c'][:,:3])*255,(1-q['c'][:,3])*255].round().astype('u1')
                prims.append(dict(attributes=dict(POSITION=add(q['p'].astype('<f4'),5126,'VEC3',34962),NORMAL=add(q['n'].astype('<f4'),5126,'VEC3',34962),
                    TEXCOORD_0=add(q['uv'].astype('<f4'),5126,'VEC2',34962),TEXCOORD_1=add((q['uv2'].clip(0,1)*65535).round().astype('<u2'),5123,'VEC2',34962,True),
                    COLOR_0=add(color,5121,'VEC4',34962,True)),
                    # glTF 는 반시계가 앞면이다.
                    indices=add(q['t'].astype('<u2').ravel(),5123,'SCALAR',34963) if q['count']<65535 else add(q['t'].astype('<u4').ravel(),5125,'SCALAR',34963),material=mats.setdefault(mat,len(mats))))
            meshes.append(dict(name=name,primitives=prims))
        while len(blob)%4: blob.append(0)
        g = dict(asset=dict(version='2.0',generator='tools/rooms'),scene=0,scenes=[dict(nodes=list(range(len(meshes))))],
                 nodes=[dict(mesh=i,name=m['name']) for i,m in enumerate(meshes)],meshes=meshes,materials=[dict(name=m) for m in mats],
                 buffers=[dict(byteLength=len(blob))],bufferViews=views,accessors=accs)
        text = json.dumps(g,separators=(',',':')).encode(); text += b' '*(-len(text)%4)
        with open(path,'wb') as f:
            f.write(struct.pack('<III',0x46546C67,2,28+len(text)+len(blob))+struct.pack('<II',len(text),0x4E4F534A)+text)
            f.write(struct.pack('<II',len(blob),0x4E4942)+bytes(blob))
