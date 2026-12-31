"""F032–F037: a paved incline with a short flight off its west side."""
import numpy as np
from east_fork572 import landing
from east_switchback import relocate
from field import section
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_683812138.0' not in by:return
    upper,south=[by[f'osm_123167464.0:{i}'] for i in (0,1)]
    west=by['osm_683812138.0']
    a,b=upper['nodes']
    relocate(g,nodes,b,[454.154,355.333,28.29])

    def point(p):
        i=g.node(p[:2],p[2])[0]
        assert i==len(nodes)
        nodes.append(list(p[:3]))
        return i

    def put(e,rows,source=''):
        set_rows(e,rows,'F032,F036,F037 / GSI 2221 + 2711, DEM1, grade estimated'+source)
        e['keep_sections']=True

    def c(x,y,u,v,h,step=0):
        return section([x,y],[u,v],h,step)

    # Eastern and western kerbs turn at different stations.
    def bank(y,points):
        ys,xs=zip(*points)
        return [round(float(np.interp(y,ys,xs)),3),y]

    def road(y,v,h):
        east=bank(y,[(349.988,459.634),(357.664,454.007),(371.658,442.027),
                     (378.116,437.399),(386.289,432.383),(392.013,427.886)])
        side=bank(v,[(349.953,456.182),(354.463,453.053),(355.441,452.673),
                     (369.075,441.56),(376.509,436.305),(383.592,432.657),
                     (389.443,428.652)])
        r=section(east,side,h)
        r[8]=0
        return r

    # The F032 270 view looks up a local entrance. The drainage slabs
    # in both views along the through road have no riser faces.
    lip=road(376.37,375.36,31.95)
    back=road(378.116,377.10,31.95)
    n=point([437.52,376.55,31.95])
    upper['nodes'][1]=n
    upper['kind']='비탈'
    middle=dict(id='osm_123167464.0:0b',nodes=[n,b],kind='비탈',layer=0)
    # Align the upper bend with 2711 instead of running across the
    # neighbouring path as the old OSM endpoint did.
    crest=by['osm_683812137.0']
    relocate(g,nodes,a,[427.148,391.882,35.47])
    put(crest,crest['rows'][:52]+[
        c(411.14,386.27,412.15,384.56,37.94),
        c(411.96,386.65,412.85,384.89,37.85),
        c(412.68,386.77,413.38,384.94,37.79),
        c(413.39,386.67,413.94,384.81,37.72),
        c(414.63,386.18,414.81,384.44,37.58),
        c(415.55,386.08,415.61,384.29,37.47),
        c(417.14,386.10,417.22,384.28,37.23),
        c(418.18,386.07,418.21,384.29,37.08),
        c(419.64,386.03,419.87,384.33,36.91),
        c(420.75,386.01,421.55,384.55,36.83),
        c(421.82,386.04,422.53,384.98,36.78),
        c(422.43,386.27,423.23,385.44,36.74),
        c(422.85,386.64,423.77,386.12,36.71),
        c(423.07,387.04,424.04,386.90,36.68),
        c(423.12,387.70,424.19,387.57,36.65),
        c(423.10,388.61,424.28,388.18,36.62),
        c(423.13,389.42,424.46,388.64,36.60),
        c(423.30,390.08,424.68,389.05,36.45,1),
        c(423.69,390.92,425.05,389.41,36.29,1),
        c(424.25,391.40,425.49,389.80,36.13,1),
        c(424.85,391.86,425.92,390.21,35.97,1),
        c(425.26,392.12,426.22,390.46,35.81,1),
        c(425.61,392.34,426.46,390.64,35.64,1),
        c(425.89,392.52,426.73,390.68,35.47,1),
        c(425.97,392.57,426.84,390.69,35.47)],' / west approach estimated')
    put(upper,[c(428.64,391.05,427.59,390.00,35.25),
               road(390.35,389.443,35.04),road(389.15,388.18,34.66),
               road(387.20,386.25,34.06),road(386.289,385.26,33.80),
               road(384.49,383.592,33.36),road(382.40,381.56,32.99),
               road(380.47,379.64,32.69),road(378.99,377.86,32.17)])
    landing(nodes,a,[[428.10,391.74],[426.93,390.69],[426.04,392.62],
                     [426.57,392.95],[427.88,392.27]],[(upper,0),(crest,1)])
    put(middle,[road(375.47,374.39,31.77),road(374.22,373.08,31.56),
                road(373.03,371.91,31.34),road(371.658,370.39,31.10),
                road(370.38,369.075,30.84),road(369.05,367.8,30.51),
                road(367.82,366.59,30.15),road(366.55,365.25,29.88),
                road(365.39,364.02,29.76),road(363.66,362.29,29.55),
                road(362.06,360.72,29.29),road(360.34,358.91,29.01),
                road(358.55,357.09,28.65),road(357.664,356.16,28.48)])
    # Only model the visible flight and the paved return. No connection
    # through the dwelling or the unverified yard beyond the top.
    # F032 h270. Back-project both ends independently onto the five
    # estimated levels. The lower tread is further along the apron and
    # the stair veers left as it rises between the two houses.
    steps=[c(436.026,376.425,435.54,377.38,32.11,1),
           c(435.785,376.292,435.32,377.21,32.275,1),
           c(435.555,376.163,435.10,377.06,32.436,1),
           c(435.286,376.029,434.88,376.93,32.59,1),
           c(435.054,375.915,434.65,376.80,32.75,1),
           c(434.69,375.97,434.43,376.91,32.77),
           c(434.17,376.06,434.06,377.01,32.82)]
    door=dict(id='F032:entry',nodes=[n,point(steps[-1])],kind='계단',layer=0)
    put(door,steps,' / F032 west entry dimensions estimated, access beyond unknown')
    g.edges.extend([middle,door])
    # Share the uphill bank at the foot. A separate short edge here
    # pinched the line of travel when approaching the first riser.
    landing(nodes,n,[lip[3:5],lip[5:7],[436.54,376.02],
                     back[5:7],back[3:5]],[(middle,0),(door,2),(upper,3)])

    # Enter the diagonal apron before turning up the flight. The shortest
    # clearance to both corners is greater than on the midpoint route.
    # Move the guide only, retaining the photographed ends of each nose.
    for row,offset in zip(door['rows'][1:4],(.21,-.13,-.04),strict=True):
        across=np.subtract(row[5:7],row[3:5])
        row[:2]=(np.mean([row[3:5],row[5:7]],axis=0)
                 +offset*across/np.linalg.norm(across)).round(4).tolist()

    # The stone garden projects towards the black fence. The west slot
    # is about 1 m wide, not a continuation of the wider paved descent.
    put(south,[road(355.14,353.70,28.22),road(353.57,352.22,27.92),
               road(352.06,350.79,27.63),*south['rows'][6:]],
        ' / '+south['source'].removeprefix('field: '))
    # The OSM dead end at the top stair is only a bend in GSI 2221.
    # Follow both margins to the oblique closed end under the trees.
    # DEM1 indicates long treads west of the first turn and shorter
    # ones beside the house. The rises and tread stations are estimated.
    start=c(423.991,350.608,424.614,350.000,33.21)
    relocate(g,nodes,west['nodes'][0],start[:3])
    back=[start]
    def drop(a,b,u,v,stations):
        for t,h in stations:
            back.append(section(np.array(a)*(1-t)+np.array(b)*t,
                                np.array(u)*(1-t)+np.array(v)*t,h,1))
    drop(start[3:5],[431.213,355.836],start[5:7],[431.467,355.102],
         [(.10,33.06),(.24,32.91),(.38,32.75),(.52,32.59),
          (.64,32.43),(.75,32.27),(.85,32.11),(.94,31.95)])
    back.extend([c(431.213,355.836,431.467,355.102,31.95),
                 c(431.63,355.935,431.79,355.194,31.95)])
    # The first inside corner is reached at 52% along the outside.
    for t,h in [(.12,31.79),(.20,31.63),(.28,31.47),(.36,31.31),(.44,31.15)]:
        back.append(c(431.213+7.012*t,355.836+1.667*t,
                      431.467+3.566*t/.52,355.102+1.019*t/.52,h,1))
    # The inner margin turns twice while the outer one stays straight.
    for t,x,y,z in [(.52,435.033,356.121,30.99),(.59,435.52,356.079,30.83),
                     (.66,436.02,356.036,30.66),(.72,436.48,355.996,30.50),
                     (.78,436.92,355.958,30.34),(.84,437.38,355.919,30.17),
                     (.90,437.82,355.881,30.01),(.96,438.28,355.841,29.84)]:
        back.append(c(431.213+7.012*t,355.836+1.667*t,x,y,z,1))
    put(west,back+[
              c(438.225,357.503,438.60,355.813,29.84),
              c(439.08,356.992,438.859,355.791,29.84),
              c(439.69,356.59,438.94,355.696,29.84),
              c(440.11,356.20,439.24,355.34,29.68,1),
              c(440.41,355.85,439.55,354.98,29.52,1),
              c(440.77,355.43,439.91,354.56,29.36,1),
              c(441.13,355.00,440.28,354.13,29.20,1),
              c(441.50,354.56,440.68,353.66,29.04,1),
              c(441.91,354.07,441.08,353.19,28.88,1),
              c(442.36,353.53,441.59,352.60,28.72,1),
              c(442.88,352.91,442.26,351.82,28.67),
              c(443.10,352.67,442.59,351.51,28.62),
              c(443.32,352.56,442.87,351.49,28.57),
              c(443.76,352.69,443.69,351.73,28.49),
              c(445.64,353.27,445.86,352.36,28.18),
              c(447.77,353.93,448.06,353.00,28.04),
              c(449.31,354.40,449.62,353.46,28.11),
              c(451.52,355.08,451.92,354.13,28.28),
              c(452.39,355.36,452.80,354.39,28.29)],' / west turn and steps estimated')
    # Use both mapped lines right up to the two breaks in bearing.
    for r in west['rows']:
        x,u=r[3],r[5]
        if 443.208<=x<=452.673 and 442.603<=u<=453.053:
            r[4]=round(352.521+(x-443.208)*2.92/9.465,3)
            r[6]=round(351.411+(u-442.603)*3.052/10.45,3)
            r[1]=round((r[4]+r[6])/2,3)
            r[8]=0
    landing(nodes,b,[[455.59,355.50],[453.39,353.98],[453.053,354.463],[452.673,355.441],
                     [454.49,357.00]],[(south,0),(west,2),(middle,3)])


def blocks(cache,houses):
    """Fill the gap in the imported footprints beside the F032 ridge."""
    from shapely.geometry import Polygon,Point
    from tiles import decode
    from survey import terrain
    # Some features also have separately encoded parts. Use the whole
    # outline that covers each interior point, never duplicate its parts.
    tile=cache/'experimental_bvmap_16_57015_26089.pbf'
    shapes=[Polygon(p) for _,p in decode(tile,57015,26089,b'building',('3101',)) if len(p)>2]
    ridge=[(417.84,389.14),(429.03,384.52),(439.86,388.46),
           (431.36,367.25),(449.25,379.72),(442.58,362.84),
           (456.51,365.91),(465.30,352.56),
           (420.46,406.36),(422.17,396.31),(441.24,410.79)]
    # Sample inside each outline on the side covered by the east DEM.
    grove=[(376.52,484.42),(378.13,467.80),(375.62,420.3),(371.0,412.0),
           (370.16,393.0),(400.32,414.12),(393.80,410.42)]
    caps=[(417.32,421.06),(421.60,432.76),(429.30,429.77),(424.29,423.15),
          (433.90,424.85),(430.94,412.91),(450.34,393.32),(453.34,404.59),(466.64,400.78)]
    for i,(x,y) in enumerate(ridge+grove+caps):
        key=f'F032-GSI-{i}' if i<len(ridge) else f'F012-GSI-{i-len(ridge)}'
        if i>=len(ridge)+len(grove):key=f'Ridge-GSI-{i-len(ridge)-len(grove)}'
        q=max((p for p in shapes if p.contains(Point(x,y))),key=lambda p:p.area)
        z=terrain(np.array([x]),np.array([y]))[0]
        houses.append([key,round(float(z),2),np.array(q.exterior.coords)[:-1].tolist(),None])
