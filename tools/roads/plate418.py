"""N418 / N424 / N428. A shallow plate in front of a recessed doorway."""
import numpy as np


def fit(edges,houses):
    by={e['id']:e for e in edges}
    if 'road63:quay' not in by:return
    west,east=by['road63:1'],by['road63:quay']
    block=next(b for b in houses if b[0]=='B2456')
    outline=block[2]
    origin=np.array(outline[3])
    u=np.array(outline[2])-origin
    u/=np.linalg.norm(u)
    normal=np.array([-u[1],u[0]])
    def plan(x,y):
        return np.round(origin+u*x+normal*y,7).tolist()

    # Leave the blank shop volume in place. Only the sheltered threshold
    # is walkable, stopping at the closed inner edge. N418 is just inside.
    jambs=[]
    # x, limit at facade, tile to plate, plate to asphalt, rise (m).
    # Keep the GSI bank along the parking lot. The iron cover descends
    # across the street rather than adding a riser along its full length.
    profiles=np.array([
        [-5.8,-.34,-.38,-.49,0],[-3.9,-.285,-.33,-.50,0],
        [-2,-.163,-.21,-.48,.004],[-.3,-.123,-.17,-.495,.009],
        [.49,-.105,-.15,-.525,.037],[1.39,-.069,-.126,-.542,.061],
        [1.7,-.062,-.119,-.545,.078],[1.85,.532,-.115,-.549,.082],
        [2.15,.529,-.114,-.55,.081],[2.64,.522,-.115,-.555,.079],
        [3.32,.508,-.120,-.56,.073],[3.84,.498,-.107,-.577,.072],
        [4.64,.490,-.097,-.606,.066],[4.79,-.048,-.093,-.608,.066],
        [5.4,-.059,-.116,-.615,.066],[6.8,-.11,-.17,-.639,.043],
        [9.8,-.275,-.318,-.581,.016],[12.4,-.434,-.48,-.624,0]])
    def xof(row):return (row[3:5]-origin)@u
    def profile(x):return [np.interp(x,profiles[:,0],p) for p in profiles.T[1:]]
    # Two short cuts at the door jambs are necessary to avoid smearing
    # the setback over the long sections on the return side.
    def between(a,b,x):
        f=(x-xof(a))/(xof(b)-xof(a))
        row=np.round(np.array(a)*(1-f)+np.array(b)*f,7).tolist()
        row[7:]=[0,1]
        return row
    rows=west['rows']
    for x in (1.70,1.85,2.15,2.64,3.32):
        i=next(i for i,r in enumerate(rows) if xof(r)>x)
        if x-xof(rows[i-1])>.06 and xof(rows[i])-x>.06:
            rows.insert(i,between(rows[i-1],rows[i],x))
    shore=east['rows']
    rotate=lambda r:r[:3]+r[5:7]+r[3:5]+r[7:]
    ordered=[rotate(r) for r in shore[:0:-1]]
    a,b=ordered[:2]
    ordered[1:1]=[between(a,b,x) for x in (4.64,4.79,5.4,6.8,9.8)]
    join=len(rows)-1
    rows=rows+ordered[1:]
    cuts=[];heights=[];levels=[]
    for i,r in enumerate(rows):
        x=xof(r)
        base=r[2]
        rise=0
        cut=level=None
        if -5.8<x<12.41:
            y,plate,verge,rise=profile(x)
            if x<-5.34 or x>12.3:
                y=(r[3:5]-origin)@normal
                rise=0
            else:
                r[3:5]=plan(x,y)
                r[8]=1
            sill=y
            if 0<x<5.11:
                y=.74 if 1.8<x<4.7 else 0
                if 1.68<x<4.8:jambs.append(plan(x,y))
                y-=.001
                r[3:5]=plan(x,y)
            else:
                sill=plate+.64*(y-plate)
            top=base+rise
            width=y-(r[5:7]-origin)@normal
            cut=np.round([(y-sill)/width,(y-plate)/width,(y-verge)/width],8).tolist()
            level=[round(top,6),round(top,6),base]
            assert 0<cut[0]<cut[1]<cut[2]<1
        heights.append([round(base+rise,6),base])
        cuts.append(cut)
        levels.append(level)
    outline[3:3]=jambs[::-1]
    west.update(rows=rows[:join+1],side_heights=heights[:join+1],
                bank_cuts=cuts[:join+1],bank_levels=levels[:join+1],
                bank_shades=[.49,.30,.435,.64],flush_end=True)
    east.update(rows=[shore[0]]+[rotate(r) for r in rows[:join-1:-1]],
                side_heights=[[shore[0][2]]*2]+[h[::-1] for h in heights[:join-1:-1]],
                bank_cuts=[None]+[None if p is None else [round(1-f,8) for f in p[::-1]]
                                  for p in cuts[:join-1:-1]],
                bank_levels=[None]+[None if p is None else p[::-1] for p in levels[:join-1:-1]],
                bank_shades=[.64,.435,.30,.49],flush_end=True)
    for e in (west,east):
        e['source']+=' / N418 N424 N428 ramp to tile; scale, rise, ends and covered portions estimated'
