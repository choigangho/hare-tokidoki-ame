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
    # F084 north. The retaining wall and the low parapet hide most of
    # the mapped corridor. Fit the clear strip between them. Distances
    # follow the visible lips, with inclined concrete between the low ones.
    approach=hill['rows'][:31]
    # Looking downhill from F062, the fence continues to the bend.
    # The grass beyond the pavement is not a second walking strip.
    for r in approach[10:]:
        w=np.interp(r[1],[293.24,295.48,298.97,300.21,301.55],[1.07,1.13,.94,.97,1.10])
        d=np.subtract(r[3:5],r[5:7])
        half=d*(.5*w/np.linalg.norm(d))
        r[3:7]=np.round(np.tile(r[:2],2)+np.r_[half,-half],3).tolist()
        r[8]=1
    for x,y,z,w,tilt,step in [
        (396.13,292.79,35.51,1.02,.56,1),(396.45,292.28,35.36,.97,.55,1),
        (396.77,291.75,35.20,.94,.53,1),(397.08,291.23,35.05,.91,.50,1),
        (397.34,290.75,34.89,.89,.47,1),(397.55,290.33,34.73,.86,.44,1),
        (397.74,289.94,34.56,.84,.42,1),(397.91,289.57,34.39,.81,.41,1),
        (398.06,289.24,34.22,.78,.39,1),(398.19,288.93,34.05,.77,.38,1),
        (398.31,288.63,33.88,.76,.36,1),(398.43,288.34,33.71,.75,.35,1),
        (398.54,288.05,33.54,.74,.35,1),(398.66,287.74,33.37,.73,.36,1),
        # F084 h000: match the visible lip *and* the bottom of the
        # face. The dark repair lies on the long sloped first tread.
        (398.76,287.36,33.244,.74,.35,1),(398.94,286.94,33.021,.745,.36,1),
        (399.12,286.42,32.772,.75,.33,1),(399.33,285.85,32.503,.76,.37,1),
        (399.43,285.58,32.383,.76,.34,0),(399.53,285.31,32.173,.76,.31,1),
        (399.70,284.78,31.927,.77,.28,1),(399.87,284.24,31.632,.77,.255,1),
        (400.23,283.27,31.482,.78,.35,0),(400.36,282.90,31.320,.77,.045,1)]:
        c=np.array([x,y])
        half=np.array([1,tilt])*(.5*w/np.hypot(1,tilt))
        approach.append(section(c+half,c-half,z,step))
    bend=len(approach)
    put(hill,approach+[
        cut(400.96,282.24,400.10,282.10,31.30),
        cut(401.24,281.66,400.11,281.55,31.29),
        cut(401.56,281.14,400.05,281.22,31.285),
        cut(401.64,280.72,399.89,280.92,31.284),
        cut(401.50,280.24,399.68,280.70,31.21),
        cut(401.03,279.32,399.08,280.07,31.04),
        pair(399.70,277.82,398.00,278.70,30.63),
        pair(398.85,276.46,397.14,277.10,30.30),
        pair(398.62,275.23,396.79,275.43,29.87),
        cut(399.02,272.04,397.53,272.05,29.07),
        # F102: cut across the incline normal to its paired 2221
        # margins. Keep the sill against the tiled street level.
        cut(399.52,270.84,397.90,271.01,28.75),
        cut(399.89,269.95,398.26,270.16,28.49),
        cut(400.30,268.97,398.82,268.76,28.16),
        cut(400.75,267.90,399.38,267.34,27.79),
        cut(401.22,266.77,399.86,266.12,27.40)],'upper steps estimated, lower ramp')
    link['kind']='비탈'
    put(link,[cut(403.03,266.81,404.64,264.73,26.73),
        cut(405.57,268.91,406.83,266.65,26.16),
        pair(407.54,270.53,408.91,268.81,25.73),
        pair(409.00,272.26,410.51,270.96,25.14),
        cut(409.47,273.03,410.95,271.55,24.95)],'tiled ramp')
    # F082 looks down a continuous channel between the two walls. The
    # inherited guide stays near the south wall even after the banks turn.
    channel=east['rows'][24:]
    for row in channel:
        if row[0]>=435:break
        # Keep the two distinct GSI 2221 bearings to the end of the
        # straight. The old transition had an inset on both banks.
        row[4]=round(281.536+(row[3]-415.322)*.58619,3)
        row[6]=round(280.333+(row[5]-417.800)*.60347,3)
        row[:2]=np.round((np.array(row[3:5])+row[5:7])/2,3).tolist()
    put(east,[cut(413.98,280.42,416.00,278.36,24.43),
        pair(415.32,281.54,417.32,279.80,24.21),
        pair(417.60,282.871,419.18,281.166,24.09)]+channel,'F082 shed bend, paired bank midpoints')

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
    hill['rows']=hill['rows'][:bend]+ease(hill['rows'][bend:])
    link['rows']=ease(link['rows'])
    east['rows']=ease(east['rows'][:4])+east['rows'][4:]
    landing(nodes,a,[[402.27,266.18],[403.08,263.94],[401.45,263.11],
                     [399.89,262.79],[399.41,264.72],[400.32,264.94],[401.67,265.69]],
            [(link,0),(west,3),(hill,5)])
    landing(nodes,b,[[413.17,274.52],[412.32,273.40],[411.39,272.15],[409.93,273.78],
                     [410.61,274.90],[411.42,276.23],[412.52,278.03],[414.63,276.86]],
            [(down,0),(link,2),(spur,4),(east,6)])

    # Descending order. Only the final eight faces can be distinguished
    # against the rail shadow. Retain the upper flight as estimated.
    rows=hill['rows']
    faces=[round(abs(r[2]-rows[j-1][2]),3) if r[7] else 0
           for j,r in enumerate(rows)]
    visible=[j for j,h in enumerate(faces) if h][-8:]
    for j,h in zip(visible,[.065,.061,.056,.050,.090,.053,.058,.115],strict=True):
        faces[j]=h
    hill['riser_m']=faces
    hill['source']+=' / F084 h000 projected lower faces and sloping treads estimated'
