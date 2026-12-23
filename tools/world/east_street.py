"""본통 동쪽 구간(EastStreet.gd, EastSouth.gd). 새 앞면 앞의 옛 차양·간판·처마를 걷고 집 두 채를 헌다.
B2539는 주차장(N222 북쪽), B2547은 아래가 뚫린 통로(N242·N233 남쪽)가 된다.
자리는 Arcade.gd와 같다. a는 N277에서 길을 따라 동쪽, s는 남쪽 거리(m)."""
import json
import numpy as np
from shapely import Polygon,box,contains_xy,unary_union
import school_pass

START = np.array((278.6,78.))
EAST = np.array((.9285,.3714))
SOUTH = np.array((.3714,-.9285))
RAZED = ('B2539','B2547')
# 집 앞벽(a 시작, a 끝, 벽 s, 새 앞면 s). 새 앞면 앞으로 나오는 옛 것을 걷는다.
FRONTS = [(32.0,35.95,-5.03,-4.1),(36.78,40.8,-4.8,-4.1),(40.7,45.5,-4.82,-4.1),(48.44,49.8,-4.48,-4.1),(49.8,56.1,-4.5,-4.1),(56.2,60.5,-4.33,-4.1),
          (60.65,63.7,-4.54,-4.1),(63.9,70.4,-4.11,-3.88),(70.75,76.6,-4.36,-4.1),(30.1,45.25,8.26,8.2),(45.32,48.84,4.33,4.05),(49.2,57.2,4.1,3.95),(63.86,70.17,4.38,4.0),(70.55,76.5,4.36,4.0),(76.72,84.25,4.54,4.15)]
ROOF = ('H_roof','H_soffit','H_fascia','H_ridge','H_gutter')


def place(a,s):
    return START+EAST*a+SOUTH*s


def area(a0,a1,s0,s1):
    return Polygon([place(a0,s0),place(a1,s0),place(a1,s1),place(a0,s1)])


def local(x,y):
    dx,dy = x-START[0],y-START[1]
    return dx*EAST[0]+dy*EAST[1],dx*SOUTH[0]+dy*SOUTH[1]


# 헐린 집이 차지하던 자리(처마까지)와 이웃집 벽 안쪽
HOLES = [(76.6,85.2,-15.5,-2.2),(58.0,63.6,2.4,12.44)]
# 뒤쪽 s=-7.9부터는 AvenueCorner.gd가 지은 붉은 건물이다.
LOT = area(77.1,84.1,-7.9,-4.1)
PASS = area(58.42,63.4,4.2,12.4)
# 길 쪽 처마를 자르는 띠
STRIPS = unary_union([area(a0-.3,a1+.3,min(wall,wall+d*1.6),max(wall,wall+d*1.6)) for a0,a1,wall,new in FRONTS for d in [np.sign(new-wall)] if wall!=8.26])
STREET = ((26.,3.21),(33.,3.25),(47.,3.32),(57.,3.43),(70.,3.46),(80.,3.46),(92.,3.54))


def street(a):
    return np.interp(a,*zip(*STREET))


def covers(q):
    """(삼각형, 꼭짓점 3, xyz) 가운데 새 앞면 앞이나 헐린 집에 든 것."""
    a,s = local(q[...,0],-q[...,2]); y = q[...,1]
    gone = np.zeros(len(q),bool)
    for a0,a1,wall,new in FRONTS:
        d = (s-wall)*np.sign(new-wall)
        gone |= ((a>a0-.08)&(a<a1+.08)&(d>-.03)&(d<1.6)&(y>3.0)&(y<15.)).all(1)
    for a0,a1,s0,s1 in HOLES:
        gone |= ((a>a0)&(a<a1)&(s>s0)&(s<s1)&(y>2.4)&(y<14.)).all(1)
    # 골목 모퉁이 낮은 가게의 서쪽 벽
    gone |= ((a>47.0)&(a<48.52)&(s>-9.2)&(s<-3.5)&(y>3.38)&(y<7.6)).all(1)
    return gone


def clear(name,pos,normals,uv,tri):
    if not name.startswith(('H_','B_')) or not len(tri):
        return pos,normals,uv,tri
    hit = covers(pos[tri])
    if name.startswith(('H_wall','H_found')):
        a,s = local(pos[tri][...,0],-pos[tri][...,2])
        hit = np.zeros(len(tri),bool)
        for a0,a1,s0,s1 in HOLES:
            hit |= ((a>a0)&(a<a1)&(s>s0)&(s<s1)).all(1)
    if name.startswith(('H_wall','H_found','H_shutter')) and len(tri)%2==0:
        # 벽과 덧문은 네모 한 장이 삼각형 둘이다(finishes.py). 한쪽만 남기지 않는다.
        hit = hit.reshape(-1,2).any(1).repeat(2)
    tri = tri[~hit]
    if name.startswith(ROOF):
        pos,normals,uv,tri = school_pass.cut(name,pos,normals,uv,tri,STRIPS)
    return pos,normals,uv,tri


def trim(groups):
    """창·발처럼 묶음으로 바로 들어간 것도 같은 기준으로 뺀다."""
    cut = 0
    for key,rows in groups.items():
        if not 270<=key[0]*48+24<=400 or not -170<=key[1]*48+24<=-40:
            continue
        for i,row in enumerate(rows):
            verts,index = row[:2]
            index = np.asarray(index).reshape(-1,3)
            gone = covers(np.asarray(verts)[index][...,:3])
            if key[2] in ('Soil','Paving','Wall','Blockwork','Masonry','Asphalt'):
                continue
            if gone.any():
                cut += gone.sum(); rows[i] = (verts,index[~gone].ravel(),*row[2:])
    print('[town12] 본통 동쪽 새 앞면 앞의 옛 창·발 삼각형',cut,'개 제거')


def lower(name,pos):
    if name not in ('T_ground','T_terrace','W_ishizumi','W_rc') or not len(pos):
        return pos
    x,y = pos[:,0],-pos[:,2]
    a,_ = local(x,y)
    hit = contains_xy(unary_union([LOT.buffer(.35),area(76.6,84.6,-4.6,-3.4),PASS.buffer(.35)]),x,y)&(pos[:,1]>street(a)-.12)&(pos[:,1]<5.2)
    if hit.any():
        pos = pos.copy(); pos[hit,1] = street(a[hit])-.12
    return pos


def paving(z,mask,x0,y0,scale):
    left,low = 300,66
    iy,ix = np.indices((62*scale,66*scale))
    iy += round((low-y0)*scale); ix += round((left-x0)*scale)
    x,y = ix/scale+x0,iy/scale+y0
    a,s = local(x,y)
    row,col = iy.ravel(),ix.ravel()
    # 새로 여는 자리는 길 가운데 높이를 그대로 잇는다.
    walk = [(77.3,83.9,-7.5,-3.),(58.4,63.2,3.,7.1),(40.7,45.2,3.,7.6)]
    for a0,a1,s0,s1 in walk:
        hit = (a>a0)&(a<a1)&(s>s0)&(s<s1)
        mid = np.stack([START+EAST*v for v in a[hit]])
        z[iy[hit],ix[hit]] = z[np.round((mid[:,1]-y0)*scale).astype(int),np.round((mid[:,0]-x0)*scale).astype(int)]
        mask[iy[hit],ix[hit]] = False
    # 새 앞면, 가림벽, 울타리와 그 안쪽
    # 가림벽의 작은 문은 열려 있어 큰길 쪽 틈으로 이어진다.
    shut = [(26.5,27.1,-4.5,-3.85),(27.85,32.05,-4.5,-3.85),(76.9,84.3,-14.6,-7.4),(76.9,77.4,-14.6,-4.),(83.8,84.3,-14.6,-4.),(58.2,62.6,6.95,12.5),(58.2,58.5,4.1,7.2),(63.15,63.5,4.1,12.5),
            (29.3,40.75,4.2,8.3),(40.4,45.35,7.5,8.3),(45.1,45.4,4.0,8.3)]
    shut += [(a0-.04,a1+.04,min(wall,new+.2*np.sign(new-wall)),max(wall,new+.2*np.sign(new-wall))) for a0,a1,wall,new in FRONTS if wall!=8.26]
    for a0,a1,s0,s1 in shut:
        hit = (a>a0)&(a<a1)&(s>s0)&(s<s1)
        mask[iy[hit],ix[hit]] = True


def plants(path):
    rows = json.loads(path.read_text())
    zone = unary_union([LOT,PASS.buffer(.2),area(29.,91.,-4.9,4.9),area(40.6,45.2,4.,8.)])
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3])]
    # 울타리 안 큰 나무와 그 밑의 덤불(N252 남서)
    for kind,a,s,size,turn in [('kusu',37.4,6.4,.50,.7),('kusu',33.0,6.6,.42,2.1),('shrub',39.3,5.6,1.1,.4),('shrub',35.1,5.5,1.2,1.9),('shrub',31.0,5.6,1.0,2.6),('ajisai',38.4,5.3,1.0,.2),('ajisai',34.0,5.3,1.0,1.2)]:
        x,y = place(a,s)
        keep.append([kind,*np.round([x,street(a)-.05,-y,size,turn],3).tolist()])
    print('[town12] 본통 동쪽 식물',len(rows)-len(keep)+7,'포기 제거')
    path.write_text(json.dumps(keep,separators=(',',':')))
