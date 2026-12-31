"""The upper path east of F130 is not the parallel F098 stairway."""
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from arcade_end import junction,reverse
from field import section


def hillside(g):
    by={e['id']:e for e in g.edges}
    if 'osm_308680085.0' not in by:
        return

    def node(row):
        return g.node(row[:2],row[2])[0]

    def extra(key,kind='골목'):
        e=dict(id=key,kind=kind,layer=0,steps=0)
        g.edges.append(e)
        return e

    # GSI has no paired edges on this path. Follow the terrace side
    # of the OSM turn. The DEM drops almost 5 m sideways across the
    # wall near y=247, then jumps up the other wall at y=273.
    # Each control stores centre xy, left/right half spans and elevation.
    control=np.array([
        [466.60,234.81,.913,.913,13.993],
        [470.50,236.67,.93,.95,14.14],
        [473.20,237.92,.96,.94,14.31],
        # Keep the centre on the high bench rather than above the
        # downslope cells. EPB_0011 pinches it against the wall at y251.
        [475.38,239.32,.87,.84,14.38],
        [477.43,240.94,.78,.76,14.41],
        [479.76,242.71,.74,.72,14.47],
        [481.76,245.19,.69,.67,14.48],
        [483.49,246.77,.74,.66,14.49],
        [484.42,248.31,.68,.64,14.45],
        [485.08,250.74,.51,.55,14.28],
        [484.63,253.25,.64,.63,14.36],
        [483.85,256.18,.82,.87,14.53],
        [482.95,258.86,.81,.82,14.69],
        [482.33,260.28,.75,.76,14.78],
        [481.58,261.97,.73,.70,15.28],
        [480.81,264.11,.69,.65,16.10],
        [480.42,267.55,.68,.63,17.25],
        [480.20,269.95,.70,.63,18.03],
        [480.10,271.89,.69,.60,18.66],
        [480.03,272.85,.69,.60,18.83],
        [479.76,275.42,.61,.75,18.90],
        [479.18,278.62,.58,.75,18.84],
        [478.89,280.51,.51,.70,18.62]])
    distance=np.r_[0,np.cumsum(np.linalg.norm(np.diff(control[:,:2],axis=0),axis=1))]
    curve=CubicSpline(distance,control[:,:2],bc_type='natural')
    spans=PchipInterpolator(distance,control[:,2:4])
    z=PchipInterpolator(distance,control[:,4])

    def station(s,h=None):
        c=curve(s)
        dx,dy=curve(s,1)
        normal=np.array([-dy,dx])/np.hypot(dx,dy)
        l,r=spans(s)
        return section(c+l*normal,c-r*normal,float(z(s)) if h is None else h,int(h is not None))

    # Estimate the uphill flight from the two shoulders. No direct
    # imagery in this slot. Keep the full bend clear at either end.
    foot,head=np.searchsorted(control[:,1],[260.28,271.89])
    lo,hi=distance[[foot,head]]
    rows=[station(s) for s in np.linspace(0,lo,74)[1:]]
    # Stations follow the changes in grade rather than equal increments
    # of distance. Within each group keep the smoothed terrace profile.
    lips=np.array([0,3,8,15,20,24])
    indices=np.arange(1,lips[-1]+1)
    marks=PchipInterpolator(lips,distance[foot:head+1])(indices)
    levels=PchipInterpolator(lips,control[foot:head+1,4])(indices)
    for mark,level in zip(marks,levels):
        rows.append(station(mark,float(level)))
    rows.extend(station(s) for s in np.linspace(hi,distance[-1],22)[1:])
    bank=by['osm_308680085.0']
    bank.update(rows=bank['rows'][:2]+rows,nodes=[bank['nodes'][0],node(rows[-1])],
                steps=int(lips[-1]),source='field: F130 to F090 / OSM 308680085, EPB_0011 + DEM1 terrace / access and treads estimated')

    # The western approach retains the F103 side lip and the two
    # individual corner heights there. The descent begins after the turn.
    west=by['osm_403816087.0:0']
    west['rows']=[r for r in west['rows'] if r[0]<474.3]
    for r in west['rows'][2:]:
        if r[0]>457.1:
            r[2]=round(float(np.interp(r[0],[457.1,461,466,471,474.3],
                                      [19.716,19.16,19.04,18.77,18.56])),3)
    # OSM runs up to 48 cm off the midpoint of the two 2221 edges.
    # Follow their centre and ease back to the existing F090 turning node.
    for i,r in enumerate(west['rows'][2:-1],2):
        midpoint=(np.array(r[3:5])+r[5:7])*.5
        t=min(1.,(len(west['rows'])-1-i)/8)
        r[:2]=np.round(r[:2]+t*t*(3-2*t)*(midpoint-r[:2]),3).tolist()
    west['side_heights']=west['side_heights'][:2]+[[r[2]]*2 for r in west['rows'][2:]]
    tip=west['rows'][-1]
    west['nodes'][1]=node(tip)
    turn=junction(g,[477.88,283.09,18.47],
        [[476.17,280.95],[475.03,282.91],[477.08,284.95],[478.96,283.55],
         [479.23,282.02],[478.16,281.57]],
        'F090,F085 / GSI 2221 + DEM1 / landing and rise estimated')
    turn(extra('bank:west'),0,[reverse(tip)],node(tip))
    turn(extra('bank:south'),4,[reverse(rows[-1])],node(rows[-1]))
    # F074 shows the ramp strip beside the flight on the wall side.
    stair=by['osm_403816087.0:1']
    foot=stair['rows'][-1]
    top=np.array([[477.08,284.95],[478.96,283.55]])
    bottom=np.array([[479.58,288.60],[481.38,287.36]])
    # F074 h270: the landing lip and fifteen further bands. Fit the
    # nosings along the ramp seam, not along the oblique handrail.
    # First drop starts below the 18.47 landing. Both ends stay fixed.
    lips=[(.052,18.333),(.1091,18.204),(.162,18.076),(.218,17.949),
          (.2758,17.821),(.3348,17.692),(.3935,17.562),(.4536,17.427),
          (.5178,17.290),(.5828,17.152),(.6461,17.010),(.7138,16.865),
          (.7826,16.717),(.8523,16.566),(.9274,16.416),(1.,16.273)]
    flight=[]
    for t,h in lips:
        a,b=top*(1-t)+bottom*t
        flight.append(section(a,b,h,1))
    turn(stair,2,flight+[foot],stair['nodes'][1])
    stair.update(steps=len(lips),paved_strip=dict(side='left',fraction=.18,first=2,last=1+len(lips)),
                 source='field: F074 h270 ramp seam + GSI 2221 / pose and risers estimated',
                 estimated=True)

    # F085: two offset landings at different heights. The path up to
    # the tiled lane does not run straight across the long stair.
    lower=junction(g,[481.10,288.82,16.273],
        [[481.76,287.61],[480.08,288.94],[480.80,289.90],[481.97,290.34],
         [482.14,290.38],[481.99,287.32]],
        'F085,F074 / GSI 2221 / landing width estimated')
    end=section((479.91,288.72),(481.55,287.42),16.273)
    stair['rows'][-1]=end
    stair['nodes'][1]=node(end)
    lower(extra('bank:foot'),0,[reverse(end)],node(end))
    north=by['osm_403816087.0:2']
    lower(north,2,north['rows'][1:],north['nodes'][1])
    # Keep the step faces away from the common cut.
    cut=section((482.62,290.50),(482.52,287.25),16.083)
    link=extra('bank:pair','계단')
    lower(link,4,[section((482.41,290.45),(482.32,287.29),16.083,1),cut],node(cut))
    link['steps']=1

    east=junction(g,[483.51,288.98,15.89],
        [[483.07,287.07],[483.22,290.77],[484.74,290.98],[484.72,288.39],
         [485.39,287.84],[483.47,286.06]],
        'F098,F085,F074,F071,F067 / GSI 2221 / steps and tile pitch estimated')
    pair=by['osm_308680084.0']
    east(pair,0,[section((482.74,287.17),(482.83,290.65),16.083,1),reverse(cut)],node(cut))
    pair['steps']=1
    tiles=by['osm_425895873.0']
    # Low risers separated by sloping tile runs. Beyond the dark
    # timber corner the width decreases and the path bends to the left.
    path=[]
    # The two near F074 lips are followed by the two at the brown
    # corner in F071. Read the left and right end of each independently.
    # x/y on the wall side, x/y on the rail side, tile level, rise.
    curbs=[
        (485.325,291.085,485.353,288.385,15.998,.15),
        (486.58,290.79,486.69,288.41,16.46,.165),
        (488.03,290.45,488.24,288.39,16.98,.16),
        (489.46,290.405,489.696,288.454,17.57,.152),
        (490.97,290.68,491.18,288.81,18.174,.15),
        (492.424,291.007,492.64,289.383,18.641,.15),
        (493.782,291.30,494.005,289.839,18.873,.145)]
    # The 6 cm flat before each face follows its own kerb through
    # the bend. Do not force the last few centimetres to run east.
    for i,(x,y,u,v,h,rise) in enumerate(curbs):
        lip=np.array([[x,y],[u,v]])
        toe=lip-[.06,0.]
        if i:
            prev=np.reshape(curbs[i-1][:4],(2,2))
            ahead=np.reshape(curbs[i+1][:4],(2,2)) if i+1<len(curbs) else np.array([[494.38,291.39],[494.69,289.94]])
            tangent=ahead-prev
            toe=lip-.06*tangent/np.linalg.norm(tangent,axis=1)[:,None]
        path.extend([section(*toe,h),section(*lip,h+rise,1)])
    path[0][8]=0
    # F068: past the last lip the tiles continue into the fork. Keep
    # the cut across the bend close to normal on the short inside edge.
    path.extend([section((494.38,291.39),(494.69,289.94),19.16),
                 section((495.13,291.58),(495.58,290.02),19.37),
                 section((496.01,291.81),(496.70,290.30),19.60)])
    last=section((496.80,291.99),(497.32,290.465),19.77)
    east(tiles,2,path+[last],node(last))
    tiles.update(steps=len(curbs),estimated=True,
                 source='field: F074/F071 h090 tile lips, GSI 2221 / lower treads and levels estimated')

    junction_east=junction(g,[498.86,292.44,19.98],
        [[497.96,290.91],[497.44,292.49],[497.945,293.178],[499.421,293.561],
         [500.82,294.10],[501.42,292.84],[498.84,291.24]],
        'F067 / GSI 2221 bend / end of slope and gate access estimated')
    junction_east(extra('bank:lane','비탈'),0,[reverse(last)],node(last))
    northbound=by['osm_123167464.0:3']
    tail=[section((497.19,295.22),(498.71,295.58),20.25),
          section((496.48,297.25),(497.96,297.73),20.53),
          section((495.89,299.0),(497.43,299.44),20.77)]
    tail.extend(reverse(r) for r in reversed(northbound['rows']) if r[1]>302.5)
    junction_east(northbound,2,tail,northbound['nodes'][0])
    along=by['osm_403817512.0']
    out=[section((502.26,294.66),(502.91,293.55),20.14),
         section((505.22,295.83),(505.63,294.54),20.22),
         section((508.44,297.06),(508.89,295.82),20.31)]
    out.extend(r for r in along['rows'] if r[0]>510.1)
    junction_east(along,4,out,along['nodes'][1])
    spur=extra('bank:lower','계단')
    descent=below_gate()
    junction_east(spur,6,descent,node(descent[-1]))
    spur.update(steps=sum(r[7] for r in descent),
                source='field: GSI 2221 south of F067 / DEM1, access, widths and stairs estimated')
    g.omit.append(['bank:lower-east','EPB_0179 양쪽 지리원 경계 여유 29~35cm·건물 너머 별도 진입로 미확인'])
    southeast(by['osm_425895872.0'],east)


def below_gate():
    # A single 2221 ring runs south and then east. The width pinches
    # behind EPB_0174, opens after the turn and narrows again at x506.
    # Keep a landing across the sharp turn instead of dropping along it.
    from east_hairpin_29 import slope
    return slope([
        ([498.91,290.72],[497.98,290.55],19.92,0),
        ([499.34,289.19],[498.04,289.05],19.26,4),
        ([499.90,287.20],[498.47,287.02],18.12,7),
        ([500.51,285.05],[498.96,284.81],16.98,7),
        ([500.60,284.73],[499.11,284.40],16.98,0),
        ([500.67,284.49],[499.41,284.03],16.98,0),
        ([500.725,284.35],[499.65,283.80],16.98,0),
        ([500.79,284.26],[499.91,283.56],16.98,0),
        ([500.89,284.19],[500.32,283.17],16.98,0),
        ([501.20,284.10],[500.76,282.87],16.98,0),
        ([501.62,284.01],[501.23,282.62],16.98,0),
        ([502.55,283.74],[502.21,282.25],16.81,1),
        ([504.59,283.14],[504.38,281.55],16.19,4),
        ([505.65,282.84],[505.48,281.58],15.86,2),
        ([506.25,282.66],[506.06,281.77],15.70,1),
        ([506.49,282.58],[506.24,281.78],15.68,0),
        ([506.64,282.53],[506.37,281.74],15.66,0),
        ([506.78,282.45],[506.50,281.63],15.64,0),
        ([506.98,282.36],[506.60,281.42],15.61,0),
        ([507.83,281.97],[507.07,280.82],15.53,0),
        ([509.03,281.41],[508.15,279.96],15.50,0),
        ([510.66,280.65],[509.69,279.00],15.55,0),
        ([512.57,279.77],[511.61,278.09],15.64,0),
        ([514.26,278.95],[513.52,277.45],15.68,0),
        ([515.30,278.60],[514.45,277.10],15.69,0)])


def southeast(e,arm):
    # Paired map edges turn independently above F098. The first run
    # bends by the masonry corner. Lower treads are further apart.
    # Align cross cuts with the visible paving rather than joining
    # unrelated vertices on opposite sides of a bend.
    cuts=np.array([
        [485.39,287.84,483.47,286.06],
        [486.66,287.29,484.65,284.88],
        [489.27,284.99,485.98,283.09],
        [490.54,281.69,487.33,280.13],
        [491.55,279.61,487.85,277.94],
        [492.07,276.63,488.51,275.37],
        [492.34,274.22,488.94,273.12],
        [492.76,269.44,489.75,268.42],
        [493.04,266.00,490.39,264.70]])
    # DEM1 samples along the alley, away from the retaining wall.
    heights=[15.89,15.27,14.15,13.04,12.25,11.29,10.65,9.54,8.859]
    # F097 and F098 show inclined treads. Use relative nose spacing
    # within each view, constrained to the mapped turning points.
    # The horizon intercepts are fitted estimates, not camera metadata.
    def runs(noses,limit):
        lengths=-np.diff(1/(np.array(noses)-limit))
        return lengths/lengths.mean()

    bend=runs([249,256,266,274,286,300,313,334,360,399,460,590],194)
    lower=runs([275,289,305,325,352,384,432,521],213)
    groups=[np.ones(4),np.ones(6),bend[:5],bend[5:8],np.r_[bend[8:],1.],
            lower[:3],np.r_[lower[3:],1.],np.ones(3)]
    face=[.145,.155,.153,.148,.141,.128,.116,.12]
    rows=[]
    risers=[0,0]  # routing guide and mouth
    knots=np.r_[0,np.cumsum([len(group) for group in groups])]
    edges=CubicSpline(knots,cuts,bc_type='natural')
    for i,group in enumerate(groups):
        for u in np.cumsum(group)/group.sum():
            a,b=edges(knots[i]+len(group)*u).reshape(2,2)
            h=(1-u)*heights[i]+u*heights[i+1]
            rows.append(section(a,b,h,1))
            risers.append(face[i])
    rows.extend([section((493.10,264.44),(490.55,263.35),8.709,1),e['rows'][-1]])
    arm(e,4,rows,e['nodes'][1])
    e.update(steps=len(rows)-1,riser_m=risers+[.115,0])
