"""신사 아랫마당(ShrineYard.gd). 돌문을 지나는 돌단과 모래 마당. a는 돌문 가운데에서 동쪽, b는 안쪽이다."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy,unary_union

GATE = np.array([274.55,194.9]); A = np.array([.9375,.3481]); B = np.array([-.3481,.9375])
TREADS = [(-1.75,-1.40,23.55),(-1.40,-1.05,23.70),(-1.05,1.0,23.90),(1.0,5.9,24.08),(5.9,6.26,24.238),(6.26,6.62,24.396),(6.62,6.98,24.554),(6.98,7.34,24.712),(7.34,7.70,24.87),(7.70,8.35,25.03)]


def spot(a,b):
    return GATE+a*A+b*B


AREA = Polygon([spot(-2.95,-1.72),spot(2.95,-1.72),spot(2.95,8.1),spot(-2.95,8.1)])
# 모래가 드러난 마당
COURT = Polygon([(262.2,203.4),(267.6,199.8),(271.2,201.9),(274.2,203.4),(276.8,204.8),(277.0,209.3),(279.6,211.3),(287.8,213.4),(291.0,219.2),(287.6,221.4),(279.0,216.2),(270.2,212.9),(263.8,214.3),(260.4,209.0)])
BEDS = [LineString([(268.4,212.6),(272.2,211.6),(276.4,213.6),(281.5,215.8)]),LineString([(277.3,204.2),(277.2,208.6)]),LineString([(261.8,203.8),(266.4,200.4)])]


def paving(z,mask,x0,y0,scale):
    left,low = 268,191
    iy,ix = np.indices((14*scale,14*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    e = np.stack([ix/scale+x0,iy/scale+y0],-1)-GATE; a,b = e@A,e@B
    shut = (abs(a)<3.2)&(b>-.75)&(b<8.0)
    mask[iy[shut],ix[shut]] = True
    level = np.full(a.shape,np.nan)
    for lo,hi,h in TREADS:
        wide = 1.32 if -.75<=lo+1e-6 or hi<=1.0 and lo>-1.1 else 2.8
        if hi>1.0:
            wide = 2.15
        level[(b>=lo)&(b<hi)&(abs(a)<wide)] = h
    # 앞 디딤단은 돌문 기둥 바깥까지 넓다.
    level[(b>=-1.05)&(b<-.85)&(abs(a)<2.8)] = 23.90
    ok = np.isfinite(level)
    z[iy[ok],ix[ok]] = level[ok]; mask[iy[ok],ix[ok]] = False


def wear(field,scale,origin):
    """숲길 자국(trails.py)에 마당을 더한다. 가장자리 60 cm에 걸쳐 흐려진다."""
    import shapely
    l,b,r,t = COURT.bounds
    x0,x1 = int((l-1-origin[0])*scale),int((r+1-origin[0])*scale); y0,y1 = int((b-1-origin[1])*scale),int((t+1-origin[1])*scale)
    y,x = np.mgrid[y0:y1,x0:x1]
    p = shapely.points(x/scale+origin[0],y/scale+origin[1])
    edge = shapely.distance(COURT.exterior,p)*np.where(shapely.contains(COURT,p),1,-1)
    wave = .22*np.sin(x/scale*2.3)+.18*np.sin(y/scale*3.1+x/scale)
    field[y0:y1,x0:x1] = np.maximum(field[y0:y1,x0:x1],np.clip((edge+.25+wave)/.62,0,1)*.93)


def plants(path):
    rows = json.loads(path.read_text()); rng = np.random.default_rng(58)
    zone = AREA.buffer(.5)
    inner = COURT.buffer(-.15)
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3]) and not (r[0] in ('sedge','bloom','ajisai','shrub') and contains_xy(inner,r[1],-r[3]))]
    print('[town12] 신사 아랫마당의 풀',len(rows)-len(keep),'포기 제거')
    for line in BEDS:
        for t in np.arange(0,line.length,.34):
            x,y = np.array(line.interpolate(t).coords[0])+rng.normal(0,.28,2)
            kind = rng.choice(['shrub','ajisai','fern','sedge'],p=[.34,.16,.25,.25])
            keep.append([str(kind),*np.round([x,25.18 if y>210 else 25.05,-y,rng.uniform(.45,.85) if kind=='shrub' else rng.uniform(.7,1.2),rng.uniform(-3,3)],3).tolist()])
    path.write_text(json.dumps(keep,separators=(',',':')))
