"""Onomichi island platform. The only street access is the subway stair."""
import numpy as np

# Distances along and to the left/right of the axis of w751921469.
# N414 covers the lift end and N380 the narrowing towards open sky.
# Behind the canopy and beyond the two views the rails constrain the envelope.
BANKS=np.array([
    [-81,9.58,2.07],[-73,8.80,1.14],[-65,7.98,.16],[-58,7.23,-.72],
    [-52,6.60,-1.44],[-47,6.11,-1.94],[-43,5.75,-2.20],
    [-40.5,5.58,-2.39],[-37.8,5.47,-2.54],[-35.6,5.34,-2.64],
    [-33.74,5.25,-2.74],[-30.9,5.14,-2.86],[-28,5.05,-2.93],
    [-25.2,4.97,-3.02],[-22,4.88,-3.11],[-17,4.75,-3.25],
    [-11,4.61,-3.39],[-6.1,4.50,-3.53],[-2.6,4.42,-3.61],
    [0,4.37,-3.65],[3,4.32,-3.69],[7,4.26,-3.72],
    [10,4.22,-3.72],[12.1,4.18,-3.71],[13,4.16,-3.70],[15.7,4.12,-3.66],
    [20,4.05,-3.59],[25,3.99,-3.52],[30,3.97,-3.50],
    [35,3.96,-3.49],[39,3.985,-3.47],[43,4.025,-3.4],
    [47,4.06,-3.31],[51,4.07,-3.18],[55,4.05,-3.00],
    [59,4.00,-2.79],[62,3.95,-2.65],[66,3.78,-2.45],
    [71,3.50,-2.21],[76,3.19,-1.83],[81,2.89,-1.27]])

def fit(edges,nodes,houses):
    stair=next((e for e in edges if e['id']=='w751921469'),None)
    if not stair:return
    top=stair['rows'][-1]
    origin=np.array(top[:2])
    normal=np.array(top[5:7])-origin
    radius=np.linalg.norm(normal)
    normal/=radius
    axis=np.array([normal[1],-normal[0]])
    level=top[2]
    def xy(x,y):
        return origin+x*axis+y*normal
    # Only a collision outline. N414 shows the face and both passages,
    # but the back is hidden. Stop the paths just short of the block.
    outline=[np.round(xy(x,y),7).tolist() for x,y in [
        (-37.77,-.81),(-33.77,-.81),(-33.77,2.05),(-37.77,2.05)]]
    houses.append(['N414-lift-estimate',level-1.45,outline,None])
    stair['flush_end']=True
    pivots={0:stair['nodes'][1]}
    def pivot(x,y):
        if x not in pivots:
            pivots[x]=len(nodes)
            nodes.append(np.round(np.r_[xy(x,y),level],7).tolist())
        return pivots[x]

    def lane(name,a,b,side=0,obstacle=None):
        # A common crosswalk on either side of an opening owns its floor.
        # The approach lines of the flanking paths are guides over that floor.
        samples=BANKS[(BANKS[:,0]>=a)&(BANKS[:,0]<=b)]
        assert samples[0,0]==a and samples[-1,0]==b
        links=[];rows=[];cuts=[]
        for x,n,s in samples:
            center=(n+s)/2 if x else 0
            if x in (a,b):
                links.append(pivot(x,center))
                if side:n,s=center+.3,center-.3
            elif side:
                if side>0:s=obstacle[0]
                else:n=obstacle[1]
                center=(n+s)/2
            # Left/right end of the danger strip and the outer platform edge.
            w=n-s
            rear,front,strip=np.interp(x,[-25.2,39],[.828,.77]),np.interp(x,[-25.2,39],[.774,.826]),np.interp(x,[-25.2,39],[.358,.38])
            f=[]
            if side and x in (a,b):f=None
            else:
                if side>=0:f.extend([rear/w,(rear+strip)/w])
                if side<=0:f.extend([1-(front+strip)/w,1-front/w])
                assert min(f)>0 and max(f)<1 and min(np.diff(f))>0
                f=np.round(f,8).tolist()
            cuts.append(f)
            rows.append(np.round(np.r_[xy(x,center),level,xy(x,n),xy(x,s),0,1],7).tolist())
        colors=[.53,.72,.63,.72,.53]
        edges.append(dict(id='island:'+name,kind='골목',layer=1,estimated=True,nodes=links,
            steps=0,keep_sections=True,flush_start=name not in ('west','lift-face'),
            flush_end=name not in ('east','lift-back'),
            shared_start=bool(side),shared_end=bool(side),rows=rows,bank_cuts=cuts,
            bank_shades=colors[:3] if side>0 else colors[2:] if side<0 else colors,
            source='field: N414 / N380 platform lips and tactile strips, assumed tile pitch; OSM rail offsets, level, occlusions and limits estimated'))

    lane('west',-81,-40.5)
    lane('lift-back',-40.5,-37.8)
    lane('lift-face',-33.74,-30.9)
    lane('hall',-30.9,-2.6)
    lane('landing',-2.6,0)
    # The lower part of the flight lies beneath the deck. The first
    # covered riser has 2.38 m overhead, including the crossing below.
    lane('return',7,10)
    lane('east',10,81)
    for side,tag in [(1,'n'),(-1,'s')]:
        lane('lift-'+tag,-40.5,-30.9,side,(2.06,-.82))
        lane('stairs-'+tag,-2.6,10,side,(radius,-radius))
