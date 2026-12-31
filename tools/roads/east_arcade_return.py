"""Two lanes south of the arcade and the short return into RDCL 289."""
import numpy as np
from field import section
from east_switchback import relocate
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_308674453.0' not in by:return
    east,middle,west=[by[f'osm_123167195.0:{i}'] for i in range(3)]
    turn,short,sea=[by[f'osm_480657394.0:{i}'] for i in range(3)]
    north,lower,back,cross,quay=[by['osm_'+name] for name in
        ('308674457.0:1','308674453.0','308674460.0:2','308674460.0:3','308674472.0')]
    tail=by['gsi_rdcl_289.0']
    axis=np.array([1.,.44])
    axis/=np.linalg.norm(axis)
    def xy(u,v):
        return np.round([598.76,232.47]+u*axis+v*axis[::-1]*[-1,1],3).tolist()
    def cut(l,t,r,b,z,paired=True):
        row=section(xy(l,t),xy(r,b),z)
        if paired:row[8]=0
        return row
    def road(e,rows):
        old=e.get('source','')
        detail=' / '+old[7:] if old.startswith('field: ') else ''
        set_rows(e,rows,'arcade return / GSI 2201+2221, DEM1 / covered margins estimated'+detail)
        e['keep_sections']=True
        e.pop('fan_adjusted',None)
    def fork(ring,arms):
        owner=arms[0][0]
        n=owner['nodes'][0]
        ring=[xy(*p) for p in ring]
        owner.update(junction=ring,open_sides=[j for e,j in arms])
        for e,j in arms:
            i=e['nodes'].index(n)
            a,b=np.array(ring[j]),np.array(ring[(j+1)%len(ring)])
            if i:a,b=b,a
            point=np.array(nodes[n][:2])
            z=nodes[n][2]
            v=.31*(a-b)/np.linalg.norm(a-b)
            guide=section(point+v,point-v,z)
            lip=section(a,b,z)
            if i:e.update(shared_end=True,end_mouth=j,rows=e['rows']+[lip,guide])
            else:e.update(shared_start=True,mouth=j,rows=[guide,lip]+e['rows'])

    # Both entrances are offset: the north street flares into the arcade
    # while the far mouth, between 0257 and 0258, is barely 1.44 m.
    road(north,north['rows'][:6]+[
        cut(1.99,15.62,-1.75,15.62,4.47),
        cut(1.78,11.46,-1.81,11.46,4.32),
        cut(1.55,7.04,-1.88,7.04,4.14)])
    road(east,east['rows'][:114]+[
        cut(17.95,-3.84,18.26,2.72,4.04,False),
        cut(11.87,-4.16,12.10,3.29,4.00,False),
        cut(5.85,-4.18,5.97,3.76,3.96,False)])
    road(middle,[cut(-6.13,-4.03,-6.37,4.08,3.96,False),
                 cut(-11.74,-3.98,-11.93,3.96,4.00,False),
                 cut(-18.04,-4.19,-18.32,3.89,4.05,False)])
    road(west,[cut(-31.26,-4.66,-31.81,3.44,4.10,False),
               cut(-36.81,-4.89,-37.35,2.96,4.15,False),
               cut(-42.83,-5.34,-43.31,2.25,4.16,False),
               cut(-49.71,-6.09,-50.23,1.05,4.18,False)]+west['rows'][67:])

    road(lower,[cut(-23.99,-8.47,-26.47,-8.47,3.85),
                cut(-23.66,-13.98,-25.97,-13.98,3.57),
                cut(-23.39,-18.29,-25.55,-18.29,3.33),
                cut(-23.20,-22.21,-25.21,-22.21,3.11),
                cut(-22.87,-27.67,-24.71,-27.67,2.84),
                cut(-22.63,-31.11,-24.40,-31.11,2.71)])
    road(turn,[cut(-.97,-8.07,-2.33,-8.07,3.54),
               cut(-1.06,-13.57,-2.30,-13.57,3.26),
               cut(-.97,-16.68,-2.27,-16.68,3.10),
               cut(-.82,-21.60,-2.24,-21.60,2.86),
               cut(-.67,-26.65,-2.21,-26.65,2.62),
               cut(-.56,-30.13,-2.19,-30.13,2.55)])
    fork([(-3.41,-4.07),(-3.41,4.12),(-1.92,4.15),(1.40,4.07),
          (2.53,3.97),(2.39,-4.22),(-.91,-4.16),(-2.35,-4.07)],
         [(middle,0),(north,2),(east,4),(turn,6)])
    fork([(-28.49,-4.56),(-28.86,3.62),(-22.28,3.79),(-22.09,-4.32),
          (-24.24,-4.45),(-26.83,-4.55)],[(west,0),(middle,2),(lower,4)])

    # Two independent surveyed edges continue south from the apparent
    # T. Split 289 at the return, preserving its original east dead end.
    relocate(g,nodes,lower['nodes'][1],xy(-23.63,-34.22)+[2.55])
    relocate(g,nodes,short['nodes'][0],xy(-1.36,-32.94)+[2.52])
    relocate(g,nodes,sea['nodes'][0],xy(-.94,-39.54)+[2.42])
    spot=xy(-23.83,-44.84)
    i=g.node(spot,2.45)[0]
    assert i==len(nodes)
    nodes.append(spot+[2.45])
    spur=dict(id='gsi_rdcl_289.0:east',nodes=[i,tail['nodes'][1]],kind='골목',layer=0)
    alley=dict(id='return:289',nodes=[lower['nodes'][1],i],kind='골목',layer=0)
    g.edges.extend([spur,alley])
    tail['nodes'][1]=i
    road(spur,tail['rows'][79:])
    road(tail,tail['rows'][:60]+[cut(-26.07,-44.78,-25.94,-45.75,2.426)])
    road(alley,[cut(-23.53,-38.32,-24.78,-38.32,2.49),
                cut(-23.34,-41.41,-24.57,-41.41,2.47),
                cut(-23.25,-43.19,-24.43,-43.19,2.45)])
    road(back,back['rows'][:-1]+[
        cut(-29.32,-34.33,-29.19,-35.33,2.49),
        cut(-26.29,-33.98,-26.17,-34.96,2.52)])
    road(cross,[cut(-19.61,-33.33,-19.52,-34.65,2.54),
                cut(-13.57,-32.94,-13.48,-34.32,2.52),
                cut(-7.51,-32.54,-7.42,-34.04,2.52)])
    road(short,[cut(-.41,-35.42,-2.14,-35.42,2.50),
                cut(-.36,-37.11,-2.08,-37.11,2.46)])
    road(sea,sea['rows'][15:])
    road(quay,quay['rows'][:-9]+[cut(1.76,-40.61,1.76,-38.20,2.41)])
    fork([(-21.99,-33.49),(-21.98,-34.76),(-23.71,-34.86),(-25.03,-34.82),
          (-25.42,-34.87),(-25.48,-33.89),(-24.16,-33.73),(-22.46,-33.52)],
         [(cross,0),(alley,2),(back,4),(lower,6)])
    fork([(-22.96,-44.27),(-22.83,-45.08),(-23.94,-45.44),(-25.01,-45.60),
          (-25.11,-44.66),(-24.66,-44.60),(-24.37,-43.92),(-23.19,-43.92)],
         [(spur,0),(tail,3),(alley,6)])
    fork([(-.50,-34.33),(-2.17,-34.33),(-2.19,-33.78),(-3.01,-33.82),
          (-3.06,-32.25),(-2.18,-32.19),(-2.18,-31.73),(-.54,-31.73)],
         [(short,0),(cross,3),(turn,6)])
    fork([(.39,-41.20),(-1.95,-41.20),(-2.05,-38.19),(-.32,-38.19),
          (.93,-38.19),(.95,-40.62),(.38,-40.62)],
         [(sea,0),(short,2),(quay,4)])
    # Both openings look down the same straight passage. The original
    # OSM guide ran against the southern frontage at the narrow return.
    from crossings import sightline
    sightline(quay['rows'][1:-1])
    # The surveyed spur ends close to one wall. Keep the end cut but
    # stop between both walls rather than 13 cm from the north edge.
    r=spur['rows']
    for row in r[2:]:
        row[:2]=section(row[3:5],row[5:7],row[2])[:2]
    relocate(g,nodes,spur['nodes'][1],r[-1][:3])
    from east_elbows import follow_bend
    follow_bend(r[:9])
