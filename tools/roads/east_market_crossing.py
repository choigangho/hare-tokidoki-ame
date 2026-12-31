"""The shopping walk crosses the eastern arterial at grade.

Local u follows the arterial northwest. v points toward the shop block.
The GSI edges include both sidewalks, not just the vehicle lanes.
"""
import numpy as np
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s


def xy(u,v):
    scale=np.hypot(.65,.76)
    return [round(895.44+(-.65*u+.76*v)/scale,3),
            round(563.21+(.76*u+.65*v)/scale,3)]


def row(left,right,z):
    return s(xy(*left),xy(*right),z)


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_123166706.0:2' not in by:return
    def chain(key,*ids):return [by[f'osm_{key}.0:{i}'] for i in ids]
    lower=by['osm_123166638.0']
    next_road,road=chain(123166706,1,2)
    northeast,arc,right=chain(123166756,0,1,2)
    southwest,left=chain(123167178,6,7)
    east,following=chain(1151224315,0,1)
    west=chain(1151227572,0)[0]
    back,link=chain(1151227576,0,1)
    curve,rear=chain(1151227577,0,1)
    source='GSI 2201 / OSM pedestrian and footway / DEM1 estimated kerbs'
    a,b=left['nodes']
    c=right['nodes'][0]
    d,e=link['nodes']
    f,h=rear['nodes']
    def move(n,u,v,z):relocate(g,nodes,n,[*xy(u,v),z])
    move(a,-.86,-4.39,4.52)
    move(b,0,-.76,4.52)
    move(c,0,2.36,4.52)
    move(d,38.29,5.18,5.18)
    move(e,39.0,-.70,5.18)
    move(f,37.87,19.14,5.54)
    move(h,-.08,17.78,4.45)

    def guide(n,lip):
        x,y,z=nodes[n]
        delta=np.subtract(lip[3:5],lip[5:7])
        delta*=.29/np.linalg.norm(delta)
        return s([x,y]+delta,[x,y]-delta,z)

    def start(edge,lip,tail):
        edge.update(shared_start=True,rows=[guide(edge['nodes'][0],lip),lip]+tail)

    def end(edge,tail,lip):
        edge.update(shared_end=True,rows=tail+[lip,guide(edge['nodes'][1],lip)])

    # The through routes on a crossing are walk guides. Only its perimeter
    # emits a mesh so neither kerb creates a second collision surface.
    def across(edge,owner):
        p,q=[np.array(nodes[n]) for n in edge['nodes']]
        t=(q-p)[:2]
        delta=np.array([-t[1],t[0]])*.70/np.linalg.norm(t)
        edge.update(on_paving=owner['id'],rows=[s(r[:2]+delta,r[:2]-delta,r[2]) for r in (p,q)])

    def floor(owner,coords,walls):
        z=nodes[owner['nodes'][0]][2]
        owner.update(paving=[[*xy(*pt),z] for pt in coords],paving_sides=walls)

    across(left,left)
    across(right,left)
    across(link,link)
    floor(left,[(-5.35,-5.44),(2.03,-5.61),(3.10,-5.59),(3.10,-3.89),
                (3.10,1.39),(3.10,3.16),(-3.17,3.91),(-5.35,4.27)],[1,6])
    end(lower,lower['rows'][:118],row((-5.35,-5.44),(-5.35,4.27),4.52))
    end(southwest,southwest['rows'][:232]+[
        row((.35,-9.49),(-5.03,-8.36),4.46)],row((2.03,-5.61),(-5.35,-5.44),4.52))

    # Longitudinal sections are shared exactly on both sides of the asphalt.
    # The western curb fans out at the approach to the traffic island.
    sections=[
        # u, west limit, west kerb, east kerb, east limit, elevation
        (3.1,-5.59,-3.89,1.39,3.16,4.52),
        (5.58,-5.97,-4.17,1.20,2.92,4.56),
        (10.6,-6.74,-4.75,1.47,3.34,4.65),
        (17.23,-7.75,-5.39,1.93,3.90,4.78),
        (23.75,-9.04,-5.86,2.34,4.45,4.91),
        (28.80,-10.04,-6.13,2.84,4.88,5.01),
        (32.49,-10.77,-6.28,3.21,5.19,5.10),
        (33.71,-11.01,-6.31,3.52,6.22,5.14),
        (34.77,-11.22,-6.3,3.94,9.35,5.18)]
    lane=[row((u,r),(u,l),z) for u,_,l,r,_,z in sections]
    high=[row((u,r),(u,y),z) for u,_,_,r,y,z in sections]
    low=[row((u,x),(u,l),z) for u,x,l,_,_,z in sections]
    start(road,lane[-1],lane[-2:0:-1])
    end(road,road['rows'],lane[0])
    start(east,high[0],high[1:-1])
    end(east,east['rows'],high[-1])
    # The next crosswalk includes the short RDCL connector to the island.
    # Six existing routing nodes share the same grade, including join105.
    off,skip,on=chain(1151227571,0,1,2)
    span,path=chain(1151227572,1,2)
    branch=by['gsi_rdcl_211.0:0']
    return_path=by['gsi_rdcl_211.0:1']
    snap=by['join105']
    highway=chain(123166706,0)[0]
    verge=chain(1151224315,2)[0]
    for node in (*off['nodes'],*on['nodes'],*branch['nodes']):
        x,y,_=nodes[node]
        nodes[node]=[x,y,5.41]
        g.nodes[(x,y)][1]=5.41
    for guide_edge in (off,skip,on,span,branch,snap):
        across(guide_edge,off)
    floor(off,[(48,-9.3),(50.35,-9.30),(53.37,-7.05),(55.47,-5.27),
               (55.43,-2.20),(55.43,5.94),(55.43,11.06),
               (48,9.93),(48,5.25),(48,-3.76)],[1,3])
    start(return_path,row((48,-9.30),(50.35,-9.30),5.41),return_path['rows'][11:])
    start(path,row((53.37,-7.05),(55.47,-5.27),5.41),path['rows'][8:])
    start(west,low[0],low[1:]+[
        row((35.86,-11.44),(35.86,-6.26),5.18),
        row((40.25,-11.04),(40.25,-5.81),5.18),
        row((43.22,-10.21),(43.22,-5.36),5.18),
        row((45.65,-9.67),(45.65,-4.61),5.31)])
    end(west,west['rows'],row((48,-9.3),(48,-3.76),5.41))
    floor(link,[(34.77,-6.30),(35.86,-6.26),(40.25,-5.81),(43.22,-5.36),
                (43.22,5.02),(43.22,9.20),(34.77,9.35),(34.77,3.94)],[])
    start(next_road,row((48,5.25),(48,-3.76),5.41),
          [row((45.65,5.14),(45.65,-4.61),5.31)])
    end(next_road,next_road['rows'],row((43.22,5.02),(43.22,-5.36),5.18))
    start(following,row((43.22,5.02),(43.22,9.2),5.18),[
        row((45.65,5.14),(45.65,9.57),5.31)])
    end(following,following['rows'],row((48,5.25),(48,9.93),5.41))
    end(highway,highway['rows'][:22]+[row((59.38,6.49),(59.38,-1.88),5.63)],
        row((55.43,5.94),(55.43,-2.20),5.41))
    start(verge,row((55.43,5.94),(55.43,11.06),5.41),
          [row((59.38,6.49),(59.38,12.28),5.63)]+verge['rows'][20:])

    # The small road behind the shopping block has two distinct T ends.
    corners=[xy(*p) for p in [(-3.0,14.76),(3.95,13.46),(6.54,15.14),
                                (3.36,21.25),(-3.0,21.15)]]
    j=junction(g,nodes[h],corners,source,[0,2,3])
    j(arc,0,[row((-3.42,10.1),(3.60,9.25),4.49)],c)
    end(arc,arc['rows'],row((-3.17,3.91),(3.10,3.16),4.52))
    # The 2701 line reaches the boundary twice. The SE street between
    # two 2201 banks is absent from the OSM shopping walk.
    from east_fork572 import landing
    def node(x,y,z):
        n=g.node([x,y],z)[0]
        assert n==len(nodes)
        nodes.append([x,y,z])
        return n
    tee=node(918.797,583.221,4.56)
    start=northeast['nodes'][0]
    northeast['nodes'][0]=tee
    cap(nodes,northeast,corners,3,[s([915.79,576.54],[911.72,581.47],4.50)])
    # One bank enters the clip edge sooner than the other.
    limit=dict(id='market919:walk',kind='골목',layer=0,nodes=[tee,start],steps=0,
               rows=[s([922.06,589.73],[925.95,584.64],4.66),
                     s([926.12,593.05],[929.44,587.87],4.72),
                     s([930.,595.92],[930.,588.27],4.752)])
    drive=dict(id='market919:street',kind='찻길',layer=0,steps=0,
               nodes=[tee,node(930.,569.481,5.07)],rows=[])
    for u,v,z in [(925.52,921.60,4.77),(927.90,924.01,4.94),
                  (929.25,925.34,4.99),(930.,930.,5.07)]:
        r=s([u,581.179-(u-923.134)*1.15],[v,578.07-(v-919.22)*1.1494],z)
        r[8]=0
        drive['rows'].append(r)
    for e in (limit,drive):
        e.update(keep_sections=True,estimated=True,
                 source='field: GSI 2701 / 2201 southeast banks / DEM1 estimated junction')
        g.edges.append(e)
    landing(nodes,tee,[[919.31,587.54],[923.64,582.47],[923.134,581.179],
                       [919.22,578.07],[918.13,578.51],[914.12,583.58]],
            [(northeast,4),(limit,0),(drive,2)])
    drive['rows'][1][8]=0
    end_corners=[xy(*p) for p in [(34.14,21.59),(33.9,16.51),(34.12,14.70),
                                   (41.30,14.70),(41.65,17.38),(42.53,20.73),(37.31,23.58)]]
    j=junction(g,nodes[f],end_corners,source,[0,2,5])
    j(rear,0,[row((28,21.97),(28,16.21),5.29),row((18,21.75),(18,15.71),4.99),
              row((10,21.45),(10,15.31),4.73)],h)
    cap(nodes,rear,corners,2,rear['rows'])
    j(back,2,[row((34.47,11.85),(41.85,11.82),5.33)],d)
    end(back,back['rows'],row((34.77,9.35),(43.22,9.2),5.18))
    cap(nodes,curve,end_corners,5,curve['rows'][:64])
    for edge in (lower,next_road,road,northeast,arc,right,southwest,left,east,
                 following,west,back,link,curve,rear,off,skip,on,span,path,
                 branch,return_path,snap,highway,verge):
        for key in ('rounded_corners','measured_sections','survey_sections','fan_adjusted'):
            edge.pop(key,None)
        edge.update(source='field: '+source,estimated=True,keep_sections=True)

    # The two banks hit x=930 at different stations. Keep the original
    # centre at grade, clipping the northern return at the boundary
    # and extending the southern 2201 edge to its actual intersection.
    rows=lower['rows']
    first=next(i for i,r in enumerate(rows) if r[5]<930)
    a,b=np.array(rows[first-1][5:7]),np.array(rows[first][5:7])
    north=a+(930-a[0])/(b[0]-a[0])*(b-a)
    rows[0][3:7]=[930.,527.376,930.,round(north[1],3)]
    lower['rows']=rows[:1]+rows[first:]
    lower['source']+=' / GSI 2201 oblique cut at x=930, crossfall estimated'
