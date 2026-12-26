"""Build flight-only plumage on animated village skeletons.

Run flight.py --out /tmp/flight, then bird_detail.py --source /tmp/flight
--out /tmp/feathered. The original five motion clips retain all keyframes.
The swallow uses the village fly cycle. The kite keeps its village mesh.
"""
import argparse
from pathlib import Path
import numpy as np
from math import pi, sin, cos
from scipy.interpolate import PchipInterpolator
from glb import GLB, R, ASSETS, rot, mul

# Half span, crown centre (forward, height), bill length, tail, breast radius, crown radius.
SHAPES = {
    'swallow': (334, 92, 123, 18, 246, 36, 26),
    'pigeon': (404, 129, 147, 28, 220, 53, 32),
    'gull': (540, 146, 143, 51, 226, 45, 31),
    'crow': (455, 141, 147, 52, 248, 53, 36),
    'falcon': (500, 131, 144, 32, 254, 53, 37),
    'sparrow': (248, 97, 142, 27, 172, 54, 38),
}
# Dorsal, belly, crown, wing coverts, primaries, tail, iris, bill.
PLUMAGE = {
    'swallow': '1c2a40 f4e7cf 152037 21324c 162034 222c42 31241b 181d27',
    'pigeon': '637084 aeb3be 485465 a2abba 364051 4d5666 f68823 4b4546',
    'gull': '657283 fcfbf7 fdfcf6 6b7787 24262a faf9f3 e9ce81 f1ae25',
    'crow': '1c222c 222631 151923 232b37 11141c 181a24 544739 191b21',
    'falcon': '38475b e3c8a0 19222f 485971 232939 34445c 532f17 cca839',
    'sparrow': '855332 d6c7ad 8c4f2c 915937 533627 6e513f 43240d 372825',
}

def rgb(hexcode):
    return (np.frombuffer(bytes.fromhex(hexcode), dtype=np.uint8) / 255.) ** 2.2


def mix(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[..., None]


def mesh_normals(p, triangles):
    a, b, c = p[triangles].transpose(1, 0, 2)
    area = np.cross(b - a, c - a)
    normals = np.zeros_like(p)
    for i in triangles.T:
        np.add.at(normals, i, area)
    bad = np.linalg.norm(normals, axis=1) < 1e-14
    normals[bad, 1] = 1
    return normals / np.linalg.norm(normals, axis=1)[:, None]


class Bird:
    def __init__(self, g, name):
        self.g, self.name = g, name
        self.span, self.hx, self.hy, self.bill, self.tail, self.radius, self.hr = SHAPES[name]
        self.back, self.belly, self.cap, self.coat, self.primary, self.rump, self.iris, self.beak = map(rgb, PLUMAGE[name].split())
        self.parts = []
        self.rng = np.random.default_rng(579)
        # Design the head in flight space. Undo the resting neck and head angles
        # per vertex before saving so every original animation channel still works.
        self.pivots = {}
        self.bind = {}
        for j in g.d['skins'][0]['joints']:
            node = g.nodes[j]
            parent = next((k for k in self.pivots if j in g.nodes[k].get('children', [])), None)
            pivot = np.array(node['translation']) * 1000 + self.pivots.get(parent, 0)
            self.pivots[j] = pivot
            a = {'neck': -25, 'head': 23, 'legL': -94, 'legR': -94}.get(node['name'], 0)
            local = np.eye(4)
            local[:3, :3] = R.from_euler('x', a, degrees=True).as_matrix()
            local[:3, 3] = pivot - local[:3, :3] @ pivot
            self.bind[j] = self.bind.get(parent, np.eye(4)) @ local

    def surface(self, p, color, bone, outward, periodic=True):
        # Grids are ordered by longitudinal section and circumference.
        rows, cols, _ = p.shape
        v = p.reshape(-1, 3)
        k = np.arange(rows * cols).reshape(rows, cols)[:-1]
        j = np.roll(k, -1, axis=1)
        if not periodic:
            k, j = k[:, :-1], j[:, :-1]
        tri = np.stack([k, j, k + cols, j, j + cols, k + cols], axis=-1).reshape(-1, 3)
        a, b, c = v[tri].transpose(1, 0, 2)
        if (np.cross(b - a, c - a) * np.broadcast_to(outward, p.shape).reshape(-1, 3)[tri[:, 0]]).sum() < 0:
            tri = tri[:, ::-1]
        ids = np.zeros((len(v), 4), dtype=np.uint16)
        weights = np.zeros((len(v), 4))
        if isinstance(bone, int):
            bone = {bone: 1.}
        mat = np.zeros((len(v), 4, 4))
        for i, (index, weight) in enumerate(bone.items()):
            ids[:, i] = index
            weights[:, i] = np.broadcast_to(weight, p.shape[:2]).ravel()
            mat += self.bind[index] * weights[:, i, None, None]
        v = np.linalg.solve(mat[:, :3, :3], (v - mat[:, :3, 3])[:, :, None])[:, :, 0]
        self.parts.append((v / 1000, np.broadcast_to(color, p.shape).reshape(-1, 3), ids, weights, tri))

    def oval(self, ctr, radii, color, bone=4, angle=0):
        lat, lon = np.mgrid[-1.55:1.55:11j, 0:2*pi:20j]
        lon *= .95
        unit = np.stack([np.cos(lat) * np.cos(lon), np.sin(lat), np.cos(lat) * np.sin(lon)], axis=-1)
        p = (unit * radii) @ R.from_euler('x', angle, degrees=True).as_matrix().T
        self.surface(p + ctr, color, bone, p)

    def body(self):
        n = self.name
        r, h, x, y = self.radius, self.hr, self.hx, self.hy
        z = np.linspace(-x - h, self.tail * .68, 142)[:, None]
        a = np.arange(84) * pi / 42
        # Neck, keel and tapered rump form one uninterrupted surface.
        knots = [-x-h, -x-.72*h, -x, -x+.7*h, -.55*x, -.18*x, .24*x, .75*x, self.tail*.68]
        ctrl = [[.3, .5, y], [.69*h, .74*h, y], [h, h, y], [.87*h, .91*h, y-5],
                [.83*r, .82*r, 117], [r, r, 106], [.90*r, .82*r, 110],
                [.57*r, .48*r, 115], [.6, .6, 113]]
        width, ht, mid = PchipInterpolator(knots, ctrl)(z).transpose(2, 0, 1)
        u = np.cos(a)
        noise = self.rng.normal(0, .08, (len(z), len(a)))
        grain = np.sin(.69*z + 1.45*np.cos(28*a + .15*z))
        xx = (width + noise) * np.sin(a)
        yy = mid + (ht + noise + .14*grain) * u
        zz = np.broadcast_to(z, xx.shape)
        pos = np.stack([xx, yy, zz], axis=-1)
        head = np.clip((-z - .47*x) / (.41*x), 0, 1)
        neck = np.clip((-z - .16*x) / (.29*x), 0, 1) * (1-head)
        col = mix(self.belly, self.back, (u-.22)*3)
        col = mix(col, self.cap, head)
        if n == 'pigeon':
            tint = mix(rgb('305f56'), rgb('694768'), .55+.55*np.sin(z*.09+u*3))
            col = mix(col, tint, .88*np.exp(-((z+.61*x)/26)**2))
        elif n == 'gull':
            col = mix(col, self.belly, np.clip((-z-30)/42,0,1))
        elif n == 'falcon':
            mask = ((zz < -72) & (yy > 134+6*np.sin(.05*zz))) | ((abs(zz+x-6)<9) & (yy>105))
            col = mix(self.belly, self.back, (u-.31)*6+z*0)
            col[mask] = self.cap
            bars = (np.cos(.58*zz + 6*u) > .53) & (u < .29) & (zz>-31)
            col[bars] *= .18
        elif n == 'swallow':
            col[(zz < -83) & (yy < 124)] = rgb('aa4c2c')
            col[(zz < -57) & (zz >= -83) & (yy < 122)] = self.back
            col[(zz < -108) & (yy > 129)] = rgb('ad5837')
        elif n == 'sparrow':
            col = mix(col, rgb('efe5d2'), head * (u < .48))
            col[((zz+x-13)**2 + (yy-y+10)**2 < 78) | ((zz < -78) & (yy < 120))] = rgb('201918')
            col[(abs(yy-y-4)<6) & (zz < -x+5)] = rgb('261e17')
            col[(u>.52)&(zz>-48)&(np.sin(22*a+.04*z)>.42)] *= .37
        col *= np.clip(1 + noise*1.2 + .065*grain, .64, 1.3)[...,None]
        self.surface(pos, col, {2:1-head-neck, 3:neck, 4:head}, pos - np.stack([0*z, mid, z], axis=-1))

    def face(self):
        n = self.name
        r, h, b = self.hr, self.hx, self.bill
        size = {'sparrow': 7.3, 'falcon': 7.2, 'crow': 5.7}.get(n, 5)
        ring = {'pigeon':'c8a68e', 'falcon':'e6b72c', 'gull':'ba4330'}.get(n,'292323')
        eye = -h - .28*r
        for side in [-1,1]:
            for off, scale, shade in [(.92, 1.23, rgb(ring)), (.956, 1, self.iris), (.999, .67, rgb('0a0a10'))]:
                self.oval([side*r*off, self.hy+5, eye], [size*.39, size*scale, size*scale], shade)
            self.oval([side*(r+.35*size), self.hy+size*.35+5, eye-.27*size], [size*.14]*3, rgb('fffcf4'))
        self.bill_start = len(self.parts)
        # Upper and lower mandibles meet at a dark commissure.
        t, a = np.mgrid[0:1:34j, 0:2*pi:24j]
        a *= 23/24
        hook = {'falcon': 17, 'crow': 11, 'gull': 6}.get(n, 3)
        height = {'crow': 17, 'sparrow': 12, 'gull': 10, 'falcon': 13}.get(n, 8)
        bend = self.hy - 4 - 4*t - hook*t**5
        z = -h - .65*r - (b+.35*r)*t
        for up in [1,-1]:
            profile = np.maximum(.012, 1-t**(2 if n in ('gull','crow','falcon') else 1))**.76
            if up < 0:
                profile *= np.clip((.96-t)*7,.02,1)
            x = np.cos(a)*profile*height*.76
            y = (1+np.sin(a))*profile*height*(.54 if up>0 else .27)
            y = bend + up * (y+.21)
            col = np.ones(x.shape + (3,))*self.beak
            if n=='gull':
                col[t>.69] = rgb('221f1c')
                col[t>.84] = rgb('cd422a')
            elif n=='falcon':
                col[t>.54] = rgb('4d535a')
                col[t>.74] = rgb('201f24')
            col[np.sin(a)<-.8] *= .3
            pos = np.stack([x,y,z],axis=-1)
            self.surface(pos, col * (1 if up>0 else .68), 4, np.stack([x, up*np.sin(a)*height, 0*z],axis=-1))
        for side in [-1, 1]:
            if n=='pigeon':
                self.oval([side*3,self.hy+1,-h-r-2],[4.2,4.4,8],rgb('e4dfd4'),4,-16)
            self.oval([side*height*.62,self.hy-.8,-h-r-4],[1.25,1.6,3.6],rgb('161414'),4,-12)

    def feather(self, start, end, width, shade, bone, special='', thick=1.):
        # Cupped vanes, raised central shaft, fine notches on both edges.
        t, a = np.mgrid[0:1:19j, 0:2*pi:14j]
        a *= 13/14
        d = np.array(end)-start
        perp = np.array([-d[2], 0, d[0]]) / np.linalg.norm(d[[0,2]])
        w = np.sin(.06+3.06*t)**(.49 if special!='point' else .81)
        u = np.cos(a)
        p = np.array(start) + d*t[...,None] + perp*(u*width*w*(1+.019*np.sin(51*t)))[...,None]
        p[:,:,1] += thick*(np.sin(a)*w + 1.3*np.sin(t*pi) - 1.6*u*u*w)
        col = np.ones(p.shape)*shade*self.rng.uniform(.84,1.13)
        col *= (1+.23*(abs(u)<.16)+.08*np.cos(52*t+u*3)-.22*u*u)[...,None]
        if self.name=='gull':
            if special=='tail':
                col[(t>.66)&(t<.92)] = rgb('222328')
            elif special=='point':
                col[:] *= .63
                col[t>.98] = rgb('f6f6ef')
            elif special=='secondary':
                col[t>.83] = rgb('f9f8f5')
        elif self.name=='pigeon':
            if special=='tail':
                col[(t>.67)&(t<.93)] *= .21
            elif special=='secondary':
                col[((t>.53)&(t<.68)) | ((t>.80)&(t<.92))] *= .13
        elif self.name=='falcon':
            col[np.cos(26*t)>.39] *= .49
            if special=='tail':
                col[t>.92] = rgb('e7d7bd')
        elif self.name=='sparrow':
            col[abs(u)>.88] = rgb('b89067')
            if special=='secondary':
                col[t>.86] = rgb('e0cfaf')
        center = np.array(start) + d*t[...,None]
        self.surface(p, col, bone(p) if callable(bone) else bone, p-center)

    def wings(self):
        n = self.name
        for side, arm in [(-1,6),(1,9)]:
            base, y, z = self.pivots[arm]
            wx, _, wz = self.pivots[arm+1]
            L = self.span - abs(wx)
            breadth = {'crow':152,'falcon':149,'gull':121,'pigeon':122,'sparrow':79,'swallow':78}[n]
            def skin(p):
                f = np.clip(.5+(abs(p[:,:,0])-abs(wx))/(.32*L), 0, 1)
                return {arm: 1-f, arm+1: f}
            # Rounded leading edge carried by both forearm and wrist.
            t,a = np.mgrid[0:1:41j,0:2*pi:30j]
            a *= 29/30
            xx = base*.64+(wx+side*L*.64-base*.64)*t
            f = np.clip((abs(xx)-abs(wx))/L, 0, 1)
            w = .34*breadth*(1-.9*f)
            zz = wz - 9 + w*(1+np.cos(a))+L*.27*f*f
            yy = y+np.sin(a)*(13-9*t)
            pos = np.stack([xx,yy,zz],axis=-1)
            shade = mix(self.coat, self.belly, -.8*np.sin(a))
            shade *= (1+.06*np.sin(89*t+4*np.cos(a)))[...,None]
            if n=='gull':
                shade = mix(shade, self.primary, (f-.20)*6)
            self.surface(pos,shade,skin(pos),np.stack([0*t, np.sin(a),np.cos(a)],axis=-1))
            for j in range(14):
                p = j/13
                x = base+(wx-base)*p
                self.feather([x,y,wz], [x+side*L*(.03+.16*p),y-6,wz+breadth*(1-.13*p)],
                             abs(wx-base)/11, self.coat, skin,'secondary',2.3)
            for j in range(10):
                u = j/9
                reach = {'crow':1-.81*u**1.82, 'falcon':1-.80*u**.83, 'swallow':1-.80*u**.69}.get(n,1-.81*u**1.45)
                far = wz + breadth*(.24+.66*u) + (.05*L if n=='gull' else 0)
                if n=='swallow':
                    far += (1-u)*64
                if n=='crow':
                    far += 10*sin(pi*u)
                    reach -= .064 if j==0 else 0
                self.feather([wx+side*L*.07,y+1-j*.27,wz+u*.22*breadth],
                             [wx+side*L*reach,y-4-j*.41,far], breadth*(.085+.079*u),
                             self.primary if j<7 else self.coat*.67,skin,'point',1.6)
            # Smaller feathers cover the wrist and secondary roots.
            for j in range(17):
                p = j/16
                x = base+(wx-base)*p
                self.feather([x,y+7,wz+14], [x+side*.29*L*p,y+2,wz+.63*breadth],
                             breadth*.082,self.coat,skin,'covert',2.1)
            for j in range(6):
                u = (.5+j)/5.5
                x = side*u*self.radius
                self.feather([x*.24,109, self.pivots[5][2]*.7],
                             [x*({'gull':1.13,'swallow':1.72}.get(n,.95)),110-3*u,self.tail-19*u*u if n!='swallow' else 157+89*u**5],
                             self.radius*.21,self.rump,5,'tail',1.45)
            # The tarsus extends into the belly and the toes lie against the rump.
            foot_y = 112 - .54*self.radius
            self.oval([side*15,foot_y+7,46],[6,7,22],rgb('493624'),arm+2,16)
            for j in range(3):
                self.oval([side*(12+3*j),foot_y,66],[2,2.5,14],rgb('493624'),arm+2,-9)

    def primitive(self, parts, material):
        g = self.g
        verts, colors, ids, weights, tri = zip(*parts)
        offsets = np.cumsum([0] + list(map(len, verts)))
        faces = np.vstack([f + offset for f, offset in zip(tri, offsets)])
        p = np.vstack(verts)
        assert len(p) < 65535
        attributes = dict(
            POSITION=g.add(p, 'VEC3', limits=True),
            NORMAL=g.add(mesh_normals(p, faces), 'VEC3'),
            JOINTS_0=g.add(np.vstack(ids), 'VEC4', 5123),
            WEIGHTS_0=g.add(np.vstack(weights), 'VEC4'),
            COLOR_0=g.add(np.clip(np.vstack(colors), 0, 1), 'VEC3'),
        )
        return dict(attributes=attributes, indices=g.add(faces, 'SCALAR', 5123), material=material)

    def finish(self):
        g = self.g
        self.body()
        self.wings()
        first_eye = len(self.parts)
        self.face()
        groups = [
            ('Plumage', .78, self.parts[:first_eye]),
            ('Eyes', .19, self.parts[first_eye:self.bill_start]),
            ('Bill', .49, self.parts[self.bill_start:]),
        ]
        materials, primitives = [], []
        for i, (name, roughness, parts) in enumerate(groups):
            pbr = dict(metallicFactor=0, roughnessFactor=roughness)
            materials.append(dict(name=name, doubleSided=True, pbrMetallicRoughness=pbr))
            primitives.append(self.primitive(parts, i))
        for node in g.nodes:
            if 'mesh' in node:
                node.pop('mesh')
                node.pop('skin')
        g.nodes[g.ids['Skin']].update(mesh=0,skin=0)
        g.d['meshes'] = [dict(name=self.name, primitives=primitives)]
        g.d['materials'] = materials
        g.d['animations'] = list(g.original.values())
        print(self.name, sum(len(part[0]) for part in self.parts), 'vertices', flush=True)


def coastal_bird(name):
    """Four seconds of banking flight on the two existing coastal bird skeletons."""
    kite = name == 'kite'
    g = GLB(ASSETS / ('kite.glb' if kite else 'bird_swallow.glb'))
    scale = 1 if kite else .51
    g.nodes[-1]['scale'] = [scale]*3
    def frame(u):
        t = u*4
        pose = g.sample(g.original['glide' if kite else 'fly'], u if kite else t*3.72 % 1)
        bank = (20 if kite else 34)*sin(t*(1.41 if kite else 3.28))
        pose['root','rotation'] = rot(3*cos(2*t), 0, bank)
        pose['root','translation'] = [0,.05*sin(3*t),-t*(10 if kite else 12)/scale]
        pose['head','rotation'] = mul(rot(-7 if kite else 0, 0, -.74*bank),pose['head','rotation'])
        return pose
    g.bake(name+'_flight',frame,4,96)
    if not kite:
        g.original = {name+'_flight':g.d['animations'][0]}
        Bird(g,name).finish()
    return g


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source',type=Path,required=True)
    parser.add_argument('--out',type=Path,required=True)
    parser.add_argument('--species',nargs='+',choices=[*SHAPES,'kite'],default=[*SHAPES,'kite'])
    args = parser.parse_args()
    if args.source.resolve()==args.out.resolve():
        parser.error('Choose a separate output directory.')
    args.out.mkdir(parents=True,exist_ok=True)
    for name in args.species:
        if name in ['kite','swallow']:
            glb = coastal_bird(name)
        else:
            glb=GLB(args.source/(name+'.glb'))
            Bird(glb,name).finish()
        glb.save(args.out/(name+'.glb'))
