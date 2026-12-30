"""South mouth of the hotel crossing. Local axes follow the main street."""
import numpy as np


def fit(edges,nodes,houses):
    by={e['id']:e for e in edges}
    if 'road63:west' not in by:
        return
    west=by['w123167252-1']
    south=by['w123167304-0']
    ring=by['road55:0']['junction']
    origin=np.array([174.23,-44.48])
    axis=np.array([41.66,15.77])
    axis/=np.linalg.norm(axis)
    normal=np.array([-axis[1],axis[0]])

    def xy(s,t):
        return (origin+s*axis+t*normal).round(7).tolist()

    def node(p):
        nodes.append(p[:3])
        return len(nodes)-1

    def row(a,b,z,step=0):
        return [*np.mean([a,b],axis=0).round(7).tolist(),z,*a,*b,step,1]

    source='field: F345 F355 F370 N447 / slot, tiled corner, door; grade and hidden wall estimated'
    ring[3]=xy(-2.861,-3.60)
    # The tiled face is nearly parallel to the opposite facade. Split
    # only at the centre of its entrance to keep the crossing connected.
    first=row(ring[3],ring[0],2.622)
    last=row(xy(-7.713,-3.978),xy(-7.16,5.068),2.672)
    centre=row(np.mean([first[3:5],last[3:5]],axis=0).round(8).tolist(),
               xy(-5.19,5.029),2.647)
    joint=node(centre)
    junction=west['nodes'][0]
    edges.append(dict(id='F345:corner',nodes=[junction,joint],kind='찻길',source=source,
        steps=0,estimated=True,layer=0,keep_sections=True,shared_start=True,mouth=3,
        flush_end=True,rows=[west['rows'][0],first,centre],
        side_heights=[[2.622,2.622],[2.622,2.622],[2.633,2.661]]))
    del west['shared_start'],west['mouth']
    west.update(rows=[centre,last]+west['rows'][3:],flush_start=True,keep_sections=True,
                side_heights=[[2.633,2.661],[2.644,2.70]]+[[r[2]]*2 for r in west['rows'][3:]])
    west['nodes'][0]=joint

    # The left foot runs downhill to the gutter, while the opposite end
    # joins the next storefront. The black conduits are not another step.
    stub=row(xy(-4.93,.67),xy(-5.61,.67),2.647)
    stub[:3]=centre[:3]
    face=[stub,row(first[3:5],last[3:5],2.633),
          row(xy(-2.861,-3.989),xy(-7.713,-4.037),2.605),
          row(xy(-2.861,-4.175),xy(-7.713,-4.144),2.7375,1),
          row(xy(-2.880,-4.986),xy(-7.66,-4.995),2.759),
          row(xy(-2.907,-6.164),xy(-7.59,-6.188),2.79)]
    back=[xy(-7.58,-6.32),xy(-2.909,-6.32)]
    edges.append(dict(id='F345:tile',nodes=[joint,node(face[-1])],kind='계단',
        steps=1,shared_start=True,estimated=True,layer=0,keep_sections=True,rows=face,
        side_heights=[[2.647]*2,[2.622,2.644],[2.566,2.644],[2.719,2.756],[2.735,2.783],[2.758,2.822]],
        apron=[p+[z] for p,z in zip([face[-1][5:7],*back,face[-1][3:5]],
                                    [2.822,2.822,2.758,2.758])],
        source=source+' / varying lip, landing depth estimated'))

    # East wall, inside/outside of the two drains, west wall. Stations on
    # the west side meet each break in the return edge of the tiled lip.
    # The opposite entrance continues behind the white concrete wall.
    profiles=[
        [-4.79,3.275,2.995,2.58,-2.551,-2.82,-2.861,2.598,2.566],
        [-5.17,3.31,2.976,2.55,-2.556,-2.82,-2.861,2.583,2.566],
        [-5.69,3.34,2.96,2.5,-2.553,-2.854,-2.88,2.562,2.551],
        [-6.164,3.36,2.935,2.457,-2.571,-2.88,-2.907,2.552,2.537],
        [-6.32,3.378,2.932,2.45,-2.578,-2.884,-2.909,2.55,2.536],
        [-6.84,3.401,2.915,2.43,-2.59,-2.969,-3.019,2.548,2.536],
        [-7.39,3.388,2.88,2.419,-2.59,-2.942,-2.993,2.546,2.537],
        [-7.98,3.359,2.846,2.376,-2.601,-2.94,-2.981,2.544,2.54],
        [-8.574,3.357,2.788,2.347,-2.61,-2.931,-2.967,2.542,2.541],
        [-8.609,4.54,2.784,2.345,-2.61,-2.931,-2.967,2.542,2.541],
        [-9.208,4.55,2.763,2.322,-2.614,-2.925,-2.96,2.537,2.54],
        [-10.138,4.516,2.708,2.301,-2.645,-2.918,-2.952,2.532,2.539],
        [-10.17,3.322,2.706,2.3,-2.646,-2.919,-2.953,2.532,2.539],
        [-10.67,3.32,2.694,2.286,-2.667,-2.925,-2.965,2.528,2.537],
        [-11.18,3.328,2.68,2.277,-2.694,-2.927,-2.967,2.524,2.534],
        [-11.87,3.373,2.665,2.259,-2.704,-2.962,-3.002,2.52,2.531],
        [-12.39,3.402,2.65,2.251,-2.703,-2.991,-3.031,2.516,2.528]]
    old=south['rows']
    rows=[old[0],row(ring[2],ring[3],2.622)]
    cuts=[None,[.008,.021,.93,.985]]
    levels=[None,[2.622]*4]
    sides=[[2.622]*2,[2.622]*2]
    for i,(t,a,b,c,d,e,f,z,h) in enumerate(profiles):
        other=[-3.989,-4.175,-4.986][i] if i<3 else t
        r=row(xy(a,t),xy(f,other),z)
        r[:2]=xy(-.013+.025*(t+6),.5*(t+other))
        if i==len(profiles)-1:
            r[:3]=old[-1][:3]
        rows.append(r)
        cuts.append(np.round((a-np.array([b,c,d,e]))/(a-f),8).tolist())
        levels.append([round(z+.013,5),z,h,h])
        sides.append([round(z+(.045 if a>4 else .027),5),h])
    south.update(rows=rows,bank_cuts=cuts,bank_levels=levels,side_heights=sides,
                 bank_shades=[.51,.40,.64,.47,.53],keep_sections=True,source=source)
    # Missing footprint fragments at the southern crop. Close only the
    # observed sides. The rears are approximate grey occluders.
    sw=[back[0]]+[r[5:7] for r in rows[6:]]+[xy(-7.58,-10.14),back[0]]
    se=[r[3:5] for r in rows[2:]]+[xy(5.65,-12.39),xy(5.92,-5.12),rows[2][3:5]]
    houses.extend([['F345-estimate',2.536,sw,None],['F355-estimate',2.54,se,None]])
