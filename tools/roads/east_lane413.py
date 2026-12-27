"""Tiled approach, wall ramp and separate burial ground stair."""
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from east_fork572 import landing
from east_ridge530 import flight
from east_switchback import relocate
from field import section
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_403822728.0:1' not in by:return
    west,link,east=[by[f'osm_403822728.0:{i}'] for i in range(3)]
    hill,down=by['osm_599997426.1:2'],by['LN066']
    a,b=link['nodes']
    relocate(g,nodes,a,[401.44,264.45,27.04])
    relocate(g,nodes,b,[412.18,274.94,24.737])
    i=g.node([407.98,276.83],26.69)[0]
    assert i==len(nodes)
    nodes.append([407.98,276.83,26.69])
    spur=dict(id='lane413:upper',kind='계단',layer=0,nodes=[b,i])
    g.edges.append(spur)

    def put(e,rows,note):
        set_rows(e,rows,'F088 F102 F084 / GSI 2221 + 2711, DEM1 / '+note+' / '+e.get('source','visual spur'))
        e['keep_sections']=True

    def cut(x,y,u,v,z):
        return section([x,y],[u,v],z)

    def pair(*args):
        r=cut(*args)
        r[8]=0
        return r

    def ease(rows):
        # Interpolate the two banks through the surveyed bends. Keep every
        # original cut, with interpolated positions explicitly estimated.
        r=np.array(rows)
        t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(r[:,:2],axis=0),axis=1))]
        banks=CubicSpline(t,r[:,3:7],bc_type='natural')
        height=PchipInterpolator(t,r[:,2])
        out=[]
        for i,(a,b) in enumerate(zip(t,t[1:])):
            out.append(rows[i])
            for x in np.linspace(a,b,1+int(np.ceil((b-a)/.40)))[1:-1]:
                out.append(cut(*banks(x),float(height(x))))
        return out+[rows[-1]]

    # F102 looking west: the concrete incline meets the tiled lane at grade.
    put(west,west['rows'][:13]+[cut(397.20,264.36,397.63,262.32,27.56),
        cut(398.69,264.64,399.12,262.63,27.19)],'approach')
    put(hill,hill['rows'][:59]+[
        cut(401.03,279.32,399.08,280.07,31.04),
        pair(399.70,277.82,398.00,278.70,30.63),
        pair(398.85,276.46,397.14,277.10,30.30),
        pair(398.62,275.23,396.79,275.43,29.87),
        pair(399.02,272.04,397.32,272.57,29.16),
        cut(399.96,269.78,398.13,270.51,28.53),
        cut(401.22,266.77,399.25,267.67,27.69)],'upper steps estimated, lower ramp')
    link['kind']='비탈'
    put(link,[cut(403.03,266.81,404.64,264.73,26.73),
        cut(405.57,268.91,406.83,266.65,26.16),
        pair(407.54,270.53,408.91,268.81,25.73),
        pair(409.00,272.26,410.51,270.96,25.14),
        cut(409.47,273.03,410.95,271.55,24.95)],'tiled ramp')
    put(east,[cut(413.98,280.42,416.00,278.36,24.43),
        pair(415.32,281.54,417.32,279.80,24.21),
        cut(417.60,282.88,419.18,281.16,24.09)]+east['rows'][24:],'shed bend')

    # Lower treads hidden by shed. Concentrate the drop below the drain.
    put(down,[cut(413.27,273.97,412.36,273.12,24.737)]+flight([
        (413.33,273.67,412.41,272.78,24.737),
        (413.66,271.89,412.56,271.68,24.43),
        (414.10,269.55,412.95,269.43,23.56),
        (414.65,266.63,413.42,266.53,22.908)],[0,2,7,11])+
        [down['rows'][-1]],'lower steps estimated')
    put(spur,[cut(410.29,275.03,410.97,276.43,24.737)]+flight([
        (410.24,275.06,410.91,276.45,24.737),
        (409.45,275.43,410.08,276.78,25.34),
        (408.58,275.88,409.13,277.13,26.18),
        (408.05,276.10,408.54,277.35,26.69)],[0,4,9,12])+
        [cut(407.74,276.21,408.22,277.45,26.69)],'upper landing and count estimated')
    hill['rows']=hill['rows'][:58]+ease(hill['rows'][58:])
    link['rows']=ease(link['rows'])
    east['rows']=ease(east['rows'][:4])+east['rows'][4:]
    landing(nodes,a,[[402.27,266.18],[403.08,263.94],[401.45,263.11],
                     [399.89,262.79],[399.41,264.72],[400.32,264.94],[401.67,265.69]],
            [(link,0),(west,3),(hill,5)])
    landing(nodes,b,[[413.17,274.52],[412.32,273.40],[411.39,272.15],[409.93,273.78],
                     [410.61,274.90],[411.42,276.23],[412.52,278.03],[414.63,276.86]],
            [(down,0),(link,2),(spur,4),(east,6)])
