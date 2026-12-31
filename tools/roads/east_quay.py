"""Tree islands between the two banks of the waterfront promenade.

Use coordinates parallel and perpendicular to the quay. GSI 2201 marks
the building and water sides, not the margins under the trees.
"""
import numpy as np
from arcade_end import reverse
from field import section


def _layout(g,nodes):
    by={e['id'].removeprefix('osm_890077'):e for e in g.edges}
    if '581.0:3' not in by:return
    axis=np.array([19.35,10.22])
    axis/=np.linalg.norm(axis)
    def xy(u,v):
        return np.round([777.65,229.86]+axis*u+axis[::-1]*[-v,v],3).tolist()
    def cross(a,b,z):
        return section(xy(*a),xy(*b),z)
    def paired(a,b,z):
        # Only where both opposite sides of a street are mapped.
        row=cross(a,b,z)
        row[8]=0
        return row
    def passage(v,z):
        west=np.interp(v,[14.53475,34.54981],[18.43737,17.37495])
        east=np.interp(v,[13.51788,35.78760],[20.40978,19.26027])
        return paired((west,v),(east,v),z)
    def move(n,u,v,height=None):
        x,y,z=nodes[n]
        assert g.nodes.pop((x,y))[0]==n
        if height is not None:z=height
        nodes[n]=xy(u,v)+[z]
        g.nodes[tuple(nodes[n][:2])]=[n,z]
    def fork(n,ring,roads):
        # Keep the two mouths on a short link independent. The intervening
        # sloping surface ends at the lips, with flat guides over the hubs.
        owner=by[roads[0][0]]
        assert n==owner['nodes'][0]
        owner.update(junction=[xy(*p) for p in ring],open_sides=[i for k,i in roads])
        for key,i in roads:
            e=by[key]
            a,b=ring[i],ring[(i+1)%len(ring)]
            lip=cross(a,b,nodes[n][2])
            tangent=np.subtract(lip[5:7],lip[3:5])
            t=.31*tangent/np.linalg.norm(tangent)
            center=nodes[n][:2]
            guide=section(center-t,center+t,nodes[n][2])
            if n==e['nodes'][0]:
                e.update(mouth=i,shared_start=True,rows=[guide,lip]+e['rows'])
            else:
                assert n==e['nodes'][1]
                e.update(end_mouth=i,shared_end=True,rows=e['rows']+[reverse(lip),reverse(guide)])

    return by,cross,paired,passage,move,fork,xy


def quay(g,nodes):
    layout=_layout(g,nodes)
    if not layout:return
    by,cross,paired,passage,move,fork,xy=layout
    # Orient the outer approaches away from their junction.
    for key in ('osm_62102346.0:6','osm_62102346.0:7','581.0:0','581.0:1','582.0:0','585.0:1','587.0:0','587.0:1','587.0:2','587.0:3'):
        e=by[key]
        e['nodes'].reverse()
        e['rows']=[reverse(r) for r in e['rows'][::-1]]
    west,low=by['581.0:1'],by['587.0:0']
    # 2201 turns sharply at (-1.46,13.60). Leave that corner on the
    # outside. Round the inside separately, following the crown of the tree.
    bend=by['581.0:3']['nodes'][1]
    seam=cross((-1.46,13.60),(2.65,9.54),nodes[bend][2])
    move(bend,.595,11.57)
    move(by['581.0:3']['nodes'][0],-.01,3.65)
    move(by['582.0:0']['nodes'][0],19.64,11.62)
    by['581.0:3']['flush_end']=by['582.0:0']['flush_end']=True
    move(west['nodes'][1],-53.36,3.56)
    move(by['585.0:1']['nodes'][1],18.65,37.35,2.38)
    # The south edge of the avenue includes a public footway. Give
    # the overlapping part to the footway, meeting at common vertices.
    # Northern GSI 2201 line in quay coordinates. Keep the shallow turn
    # at (796.41,300.15) and the two junction outlines on that same line.
    def frontage(u):
        return (u,np.interp(u,[6.22536,49.41571,76.43160],[48.72256,53.39204,55.48746]))
    t=(49.41571-41.62)/(52.40-41.62)
    kerb=(42.02+10.93*t,40.73+1.11*t)
    avenue=by['osm_62102346.0:7']
    foot=by['579.0:0']
    boundary=[(-65.32,28.36),(-61.10,30.63),(-53.85,30.84),(-45.12,31.31),
              (-37.38,31.56),(-29.84,31.86),(-26.80,32.25),(-22.25,34.56),
              (-17.62,35.29),(-9.54,36.12),(-1.30,36.96)]
    south=[(-64.62,26.41),(-60.55,28.02),(-53.79,28.42),(-45.04,28.73),
           (-37.32,28.97),(-29.75,29.31),(-26.42,29.52),(-21.66,32.60),
           (-17.57,33.25),(-9.44,34.14),(-1.11,34.99)]
    north=[(-66.37,37.41),(-62.40,40.97),(-54.62,41.86),(-46.22,42.78),
           (-38.18,43.69),(-30.72,44.42),(-27.25,44.85),(-23.19,45.26),
           (-18.62,45.88),(-10.61,46.78),(-1.30,47.84)]
    walk=[cross(a,b,2.382) for a,b in zip(boundary,south)]
    drive=[cross(a,b,2.382) for a,b in zip(boundary,north)]
    move(by['579.0:1']['nodes'][1],62.6,41.43,2.394)
    end=by['osm_62102346.0:10']['rows'][-1]
    strips={
        'osm_62102346.0:10':[cross((72.65,52.04),(73.1,43.50),2.35),end],
        '579.0:2':[cross((73.1,43.50),(73.50,40.40),2.35),
                   section(end[5:7],xy(79.56,41.06),end[2])]+by['579.0:2']['rows'][45:],
        '583.0:0':[],
        '583.0:1':by['583.0:1']['rows'][8:],
        'osm_62102346.0:7':drive[-2:0:-1],
        'osm_62102346.0:8':[cross(frontage(11.47),(11.88,38.49),2.382)],
        'osm_62102346.0:9':[cross(frontage(27.1),(27.81,39.49),2.382),
                          cross(frontage(41.62),(42.02,40.73),2.387),
                          cross(frontage(49.41571),kerb,2.390),
                          cross(frontage(52.40),(52.95,41.84),2.391)],
        'osm_123166488.0:0':by['osm_123166488.0:0']['rows'][22:],
        '581.0:0':[paired((-56.45,2.44),(-56.45,4.41),2.203),
                   paired((-59.0,2.45),(-59.0,4.39),2.18),
                   paired((-60.62,2.46),(-60.62,4.38),2.15),
                   cross((-61.27,2.36),(-61.83,4.34),2.137),
                   cross((-61.83,2.04),(-62.76,4.20),2.131),
                   by['581.0:0']['rows'][-1]],
        'osm_62102346.0:6':by['osm_62102346.0:6']['rows'][15:],
        'osm_62102347.0:2':by['osm_62102347.0:2']['rows'][:110],
        'osm_62102347.0:3':[],
        'osm_308674472.0':by['osm_308674472.0']['rows'][19:],
        '579.0:0':[reverse(by['osm_465895939.0:0']['rows'][0])]+foot['rows'][1:12]+walk+[
            cross((7.39,37.94),(7.62,35.36),2.383),
            cross((11.88,38.49),(12.03,35.89),2.382)],
        '579.0:1':[cross((27.81,39.49),(28.02,36.35),2.382),
                   cross((42.02,40.73),(42.18,37.58),2.387),
                   cross(kerb,(42.18+10.93*t,37.58+1.15*t),2.390),
                   cross((52.95,41.84),(53.11,38.73),2.391)],
        '585.0:0':[],
        '587.0:5':by['587.0:5']['rows'][6:],
        '582.0:2':by['582.0:2']['rows'][6:],
        '594.0':[cross((50.5,2.47),(48.49,2.48),2.38)],
        '581.0:1':[cross((-35,2.86),(-35,4.57),2.22),cross((-45,2.75),(-45,4.5),2.24)],
        '581.0:2':[cross((-13,4.64),(-13,2.92),2.31),
                   cross((-5,4.68),(-5,2.71),2.36)],
        '581.0:3':[cross((-1.38,7.68),(1.71,7.41),2.33),
                   cross((-1.44,10.48),(1.96,8.47),2.29),
                   cross((-1.45,12.26),(2.21,9.08),2.27),seam],
        '582.0:0':[cross((11.84,9.35),(11.84,13.57),2.23),
                   cross((6.76,9.47),(6.76,13.58),2.24),
                   cross((4.62,9.76),(2.25,13.59),2.25),
                   cross((3.36,9.78),(.34,13.60),2.26),reverse(seam)],
        '582.0:1':[cross((29.7,14.06),(30.01,9.98),2.23),
                   cross((37.4,14.48),(37.05,9.73),2.24),
                   cross((42.85,14.80),(38.49,9.43),2.25),
                   cross((43.01,12.02),(38.90,8.71),2.26),
                   cross((43.22,8.26),(39.35,5.02),2.27),
                   cross((44.88,8.24),(41.70,4.35),2.28),
                   cross((46.01,8.29),(45.91,4.02),2.28)],
        # The 1 m chamfer at EPB_0972 leads into a narrow 2201 pair.
        '585.0:1':[passage(20.5,2.36),passage(27.06,2.54),
                   passage(34.54,2.32)],
        '587.0:0':[cross((-36,-1.14),(-36,1.26),2.42),
                   cross((-50.54,-1.07),(-50.45,1.20),2.4),
                   # Spread the fall before the turn. The last 33 cm
                   # along the trees must not absorb a 13 cm drop.
                   cross((-52.64,-1.03),(-51.84,1.39),2.375),
                   cross((-54.16,.16),(-52.16,1.93),2.32)],
        '587.0:1':[cross((-8,-1.13),(-8,1.19),2.44),
                   cross((-16,-1.06),(-16,1.08),2.43)],
        '587.0:2':[cross((5.51,-1.14),(5.51,1.36),2.44)],
        '587.0:3':[cross((21.11,-1.23),(21.11,1.61),2.45),
                   cross((18.56,-.41),(18.56,1.85),2.45),
                   cross((14,-.44),(14,1.42),2.45)],
        '587.0:4':by['587.0:4']['rows'][6:-6],
        '588.0':[cross((16.89,5.67),(14.57,6.87),2.35)],
        '589.0':[cross((25.20,6.71),(22.85,5.31),2.31)],
        '592.0':[], '593.0':[]}
    for key,rows in strips.items():
        e=by[key]
        assert not e['steps']
        e.update(rows=rows,estimated=True,keep_sections=True,
                 source='field: GSI 2201 + RDCL, OSM 890077 waterfront / DEM1, tree-side margins inferred')
        for tag in ('measured_sections','survey_sections','rounded_corners','fan_adjusted'):
            e.pop(tag,None)

    fork(west['nodes'][0],[(-23.36,3.12),(-23.36,4.69),(-20.57,4.67),(-20.57,3.07),
                          (-20.92,2.75),(-22.88,2.75)],
         [('581.0:1',0),('581.0:2',2),('593.0',4)])
    fork(by['581.0:3']['nodes'][0],[(-1.34,5.11),(1.59,5.08),(1.30,3.04),
                                  (1.01,2.62),(-1.04,2.62),(-1.57,2.71),(-1.57,4.70)],
         [('581.0:3',0),('592.0',3),('581.0:2',5)])
    fork(by['582.0:0']['nodes'][0],[(16.48,9.39),(16.48,13.56),(17.66,13.56),
                                  (18.44,14.53),(20.36,14.55),(20.41,13.52),
                                  (22.27,13.63),(22.57,9.65),(22.12,9.13),
                                  (20.18,8.00),(18.71,8.13),(16.96,9.17)],
         [('582.0:0',0),('585.0:1',3),('582.0:1',6),('589.0',8),('588.0',10)])
    fork(low['nodes'][0],[(-23.41,-.98),(-23.41,1.05),(-22.88,1.53),
                         (-20.91,1.53),(-20.35,1.06),(-20.35,-1.02)],
         [('587.0:0',0),('593.0',2),('587.0:1',4)])
    fork(by['587.0:1']['nodes'][0],[(-1.61,-1.09),(-1.61,1.22),(-1.00,1.62),
                                   (1.03,1.62),(1.55,1.24),(1.55,-1.12)],
         [('587.0:1',0),('592.0',2),('587.0:2',4)])
    fork(by['587.0:2']['nodes'][0],[(9.52,-1.16),(9.52,1.31),(10.91,1.96),
                                   (12.46,1.96),(12.94,1.46),(12.94,-.44)],
         [('587.0:2',0),('588.0',2),('587.0:3',4)])
    fork(by['587.0:3']['nodes'][0],[(26.13,-1.08),(26.13,1.31),(26.04,1.56),
                                   (28.28,2.24),(29.69,1.09),(29.69,-.99)],
         [('587.0:3',0),('589.0',2),('587.0:4',4)])

    fork(west['nodes'][1],[(-54.94,2.60),(-54.94,4.42),(-51.83,4.44),
                          (-51.83,2.66),(-52.24,2.24),(-54.25,2.15)],
         [('581.0:0',0),('581.0:1',2),('587.0:0',4)])
    fork(by['579.0:1']['nodes'][0],[(20.48,38.61),(20.64,36.50),(19.26,35.79),
                                   (17.33,35.63),(16.83,36.10),(16.72,39.10),
                                   (17.97,38.95),(19.88,39.01)],
         [('579.0:1',0),('585.0:1',2),('579.0:0',4),('585.0:0',6)])
    fork(by['582.0:2']['nodes'][0],[(51.26,8.24),(51.32,3.86),(50.53,3.29),
                                   (48.51,3.30),(47.78,4.00),(47.79,8.34)],
         [('582.0:2',0),('594.0',2),('582.0:1',4)])
    fork(by['587.0:5']['nodes'][0],[(51.24,1.02),(51.24,-1.04),(47.71,-1.03),
                                   (47.71,1.03),(48.48,1.59),(50.49,1.57)],
         [('587.0:5',0),('587.0:4',2),('594.0',4)])

    fork(avenue['nodes'][0],[(-1.30,36.96),(-1.30,47.84),(-.12,47.98),
                            (6.22,48.72),frontage(7.35),(7.39,37.94)],
         [('osm_62102346.0:7',0),('osm_123166488.0:0',2),('osm_62102346.0:8',4)])
    fork(by['585.0:0']['nodes'][0],[(20.03,39.81),(17.97,39.72),(17.97,38.95),(16.72,39.10),
                                 frontage(16.31),frontage(22.14),(20.48,38.61),(19.88,39.01)],
         [('585.0:0',0),('osm_62102346.0:8',3),('osm_62102346.0:9',5)])

    # Two junctions share a short throat at the western end of the avenue.
    fork(by['osm_62102346.0:6']['nodes'][0],
         [(-71.43,25.02),(-77.36,30.68),(-78.15,35.45),(-77.91,36.24),
          (-67.28,37.21),(-66.37,37.41),(-65.32,28.36)],
         [('osm_62102346.0:6',0),('osm_62102347.0:3',3),('osm_62102346.0:7',5)])
    fork(by['osm_308674472.0']['nodes'][0],
         [(-79.50,39.60),(-79.38,42.64),(-79.37,43.15),(-66.19,43.48),
          (-66.28,40.50),(-67.14,39.49),(-78.21,38.54)],
         [('osm_308674472.0',0),('osm_62102347.0:2',2),('osm_62102347.0:3',5)])

    fork(by['583.0:0']['nodes'][0],
         [(64.53,43.65),(60.28,43.32),(60.25,42.52),(58.61,42.36),
          frontage(57.79),frontage(65.79),(66.32,43.12),(64.64,42.86)],
         [('583.0:0',0),('osm_62102346.0:9',3),('osm_62102346.0:10',5)])
    fork(by['579.0:2']['nodes'][0],
         [(66.32,43.12),(66.52,40.19),(65.09,39.93),(59.02,38.92),
          (58.89,39.50),(58.61,42.36),(60.25,42.52),(64.64,42.86)],
         [('579.0:2',0),('583.0:1',2),('579.0:1',4),('583.0:0',6)])


def eastern(g,nodes):
    """Quay east of the last broad tree island, after the boulevard fit."""
    layout=_layout(g,nodes)
    if not layout:return
    by,cross,paired,_,move,fork,xy=layout
    def path(key,rows):
        e=by[key]
        e.update(rows=rows,estimated=True,keep_sections=True,
                 source='field: GSI 2201 / OSM east quay, DEM1 and tree margins estimated')
        for tag in ('measured_sections','survey_sections','rounded_corners','fan_adjusted'):
            e.pop(tag,None)

    # At the narrow passage 2201 puts the two corners only 1.13 m
    # apart. Downstream the carriageway fans out towards the tree belt.
    path('583.0:1',by['583.0:1']['rows'][:-8])
    path('584.0',by['584.0']['rows'][:-8])
    path('583.0:2',[paired((68.49,20.12),(61.00,20.12),2.21),
                    paired((69.25,15.42),(61.31,15.42),2.22),
                    paired((69.94,11.17),(61.55,11.17),2.22)])
    # Intersection of the 2201 carriageway midline with the narrow
    # passage axis. The old OSM point was 92 cm toward the east kerb.
    move(by['583.0:2']['nodes'][0],64.1815,25.0795)
    for key in ('583.0:1','584.0'):
        for row in by[key]['rows'][2:]:
            row[:2]=np.mean([row[3:5],row[5:7]],axis=0).round(4).tolist()
    fork(by['583.0:2']['nodes'][0],
         [(67.93,23.60),(60.84,23.62),(60.55,26.89),(67.31,26.90),
          (67.43,26.16),(67.69,25.06)],
         [('583.0:2',0),('583.0:1',2),('584.0',4)])

    # Offset the two junction cuts. Each link shares a lip, but the
    # crossing to the quay starts east of the centre of the side street.
    move(by['582.0:3']['nodes'][0],66.22,6.41)
    move(by['582.0:4']['nodes'][0],70.43,6.38)
    path('582.0:2',by['582.0:2']['rows'][:5]+[
         cross((56.16,8.65),(56.14,3.90),2.268),
         cross((59.92,8.77),(59.81,3.96),2.246)])
    path('582.0:3',[])
    path('582.0:4',[cross((74.61,9.61),(74.60,4.02),2.215),
                    cross((77.12,9.57),(77.16,3.97),2.206)])
    path('582.0:5',[
         paired((83.65,11.34),(87.44,6.24),2.21),
         paired((86.21,14.00),(92.46,8.91),2.22),
         paired((88.43,16.31),(96.75,11.19),2.24),
         paired((90.68,17.91),(96.77,13.68),2.25),
         paired((92.37,19.11),(96.79,15.59),2.267),
         paired((92.02,23.17),(97.77,19.37),2.282)
    ]+by['582.0:5']['rows'][-2:])
    path('595.0',[cross((70.86,2.53),(68.89,2.52),2.33)])
    fork(by['582.0:3']['nodes'][0],
         [(70.18,9.69),(67.92,3.91),(61.25,3.99),(61.14,8.80),
          (61.68,8.82),(61.61,10.01),(70.09,10.25)],
         [('582.0:3',0),('582.0:2',2),('583.0:2',5)])
    fork(by['582.0:4']['nodes'][0],
         [(72.45,9.65),(72.21,3.95),(70.86,3.48),
          (68.94,3.48),(68.71,3.89),(70.63,9.68)],
         [('582.0:4',0),('595.0',2),('582.0:3',4)])
    path('587.0:5',by['587.0:5']['rows'][:-5])
    path('587.0:6',[cross((75.40,1.13),(75.34,-1.22),2.436)])
    path('596.0:0',[cross((83.24,2.32),(79.77,2.37),2.32)])
    # The end of the quay projects out over the water. 2201 records a
    # square outside corner, not a constant-radius bend around the shed.
    # Follow the two parallel kerbs to the break at the pier approach.
    path('596.0:1',[
        paired((82.97,-3.44),(77.09,-3.44),2.50),
        paired((82.88,-5.43),(77.19,-6.13),2.56),
        cross((82.86,-5.81),(77.31,-9.31),2.61),
        paired((85.16,-5.82),(85.16,-9.30),2.676),
        paired((90.04,-5.84),(90.04,-9.29),2.69),
        paired((94.71,-5.85),(94.71,-9.29),2.65),
        paired((99.51,-5.87),(99.51,-9.28),2.62),
    ])
    fork(by['596.0:0']['nodes'][0],
         [(83.27,2.81),(79.69,3.35),(78.65,3.93),(78.72,9.54),
          (81.86,9.48),(85.09,5.00),(83.95,4.39)],
         [('596.0:0',0),('582.0:4',2),('582.0:5',4)])
    fork(by['587.0:6']['nodes'][0],
         [(71.66,1.09),(71.65,-1.09),(68.27,-1.03),(68.29,1.04),
          (68.87,1.59),(70.87,1.61)],
         [('587.0:6',0),('587.0:5',2),('595.0',4)])
    fork(by['596.0:1']['nodes'][0],
         [(83.03,-2.27),(77.05,-2.27),(77.07,-1.17),(77.06,1.16),
          (79.73,1.62),(83.21,1.65)],
         [('596.0:1',0),('587.0:6',2),('596.0:0',4)])

    # The raw split was just 1 cm east of the crossing. Put it at
    # the first continuous pair of banks beyond the pier instead.
    move(by['596.0:2']['nodes'][1],108.01,-7.64,2.66)
    seam=paired((108.01,-5.90),(108.01,-9.38),2.66)
    path('596.0:2',[seam])
    path('596.0:3',[seam,paired((114.93,-5.93),(114.93,-9.33),2.69),
         paired((126.11,-5.96),(126.11,-9.32),2.72),
         cross((130.62,-5.98),(133.89,-9.32),2.70),
         paired((130.35,-1.0),(133.65,-1.0),2.67),
         paired((130.03,4.83),(133.47,4.83),2.51)])
    path('596.0:4',[paired((129.82,14.51),(133.19,14.51),2.40),
         paired((129.19,21.55),(133.00,21.55),2.36),
         paired((128.85,26.35),(132.84,26.35),2.30)]+by['596.0:4']['rows'][-2:])
    by['596.0:2']['flush_end']=by['596.0:3']['flush_start']=True

    # The DEM samples water below both decks. Use the bank level as
    # the anchor; neither the covered berth nor the footbridge has a
    # surveyed deck profile or a stair tag at the entrance.
    move(by['611.0']['nodes'][0],103.46,-10.45,2.57)
    move(by['611.0']['nodes'][1],103.55,-23.91,2.52)
    lip=cross((100.76,-10.45),(106.16,-10.45),2.57)
    path('613.0:0',[lip])
    path('611.0',[cross((106.16,-10.45),(100.76,-10.45),2.57),
                  cross((106.24,-23.91),(100.86,-23.91),2.52)])
    by['613.0:0']['flush_start']=by['611.0']['flush_start']=True
    path('613.0:1',by['613.0:1']['rows'][-1:])
    fork(by['596.0:2']['nodes'][0],
         [(106.57,-5.89),(106.57,-9.33),(106.12,-9.44),(100.79,-9.44),
          (100.34,-9.28),(100.34,-5.87),(102.51,-5.84),(104.41,-5.84)],
         [('596.0:2',0),('613.0:0',2),('596.0:1',4),('613.0:1',6)])

    walk=by['616.0']
    move(walk['nodes'][0],135.35,10.0,2.41)
    move(walk['nodes'][1],149.95,11.23,2.37)
    seam=cross((135.27,10.95),(135.43,9.05),2.41)
    path('615.0',[seam])
    by['615.0'].update(kind='골목',steps=0,flush_end=True)
    path('616.0',[seam,cross((149.87,12.18),(150.03,10.28),2.37)])
    walk.update(kind='육교',flush_start=True)
    fork(by['596.0:4']['nodes'][0],
         [(129.68,11.64),(133.27,11.64),(133.30,10.93),
          (133.35,9.03),(133.37,8.47),(129.83,8.47)],
         [('596.0:4',0),('615.0',2),('596.0:3',4)])

    _water_edge(by)

    # At the shed the inner kerb travels just 38 cm while the outer
    # edge runs 3.2 m. DEM1 on the outer corner samples the drop to
    # water, so retain the quay profile there and fit only the inside.
    bend=by['596.0:1']
    banks=[[r[2],r[2]] for r in bend['rows']]
    for i,z in enumerate((2.586,2.590,2.618),3):
        banks[i][0]=z
        bend['rows'][i][2]=round(sum(banks[i])/2,4)
    bend['side_heights']=banks
    bend['source']+=' / inner quay DEM1, water edge level estimated'


def _water_edge(by):
    """Keep the inland tree strip and follow both quay faces up to the piers."""
    routes=[by[f'587.0:{i}'] for i in range(7)]
    # GSI 2201 steps inland beside the opening between the two tree rows.
    west=np.array([[729.225,201.387],[790.177,234.046]])
    east=np.array([[795.208,236.43],[846.843,263.839]])
    moved={}
    for i,e in enumerate(routes):
        rows=e['rows']
        for j in range(1,len(rows)-1):
            row=rows[j]
            a,b=row[3:5],row[5:7]
            water,trees=(a,b) if i<4 else (b,a)
            if i==0 and j==len(rows)-2:continue
            if i==0 and j==len(rows)-3:
                point=west[0]
            elif i==3 and j==len(rows)-2:
                point=[789.299,235.51]
            elif i==3 and j==len(rows)-3:
                continue  # superseded by the junction return below
            elif i==3 and j==len(rows)-4:
                point=[794.205,238.138]
            else:
                start,end=west if i<3 else east
                axis=end-start
                point=start+axis*np.clip((water-start)@axis/(axis@axis),0.,1.)
            moved[tuple(water)]=np.round(point,3).tolist()
            sides=(point,trees) if i<4 else (trees,point)
            rows[j]=section(*sides,row[2])
        if i==0:
            # Curve the walking line inside the broad corner, away from
            # the point of the quay. Keep each guide on its own cut.
            # Shift the pairing by one sample on the tree side only.
            # Keep the curb vertices opposite the longer waterline.
            elbow=rows[-4][5:7]
            inner=rows[-3][5:7]
            rows[-4]=section(rows[-4][3:5],[731.78,207.104],rows[-4][2])
            rows[-3]=section(rows[-3][3:5],elbow,rows[-3][2],center=[730.564,205.182])
            rows.insert(-2,section([727.54,204.13],inner,2.255,
                                   center=[729.831,206.413]))
        if i==3:
            # The recessed edge returns along the junction itself.
            # A separate sliver here would double back across its own lip.
            rows.pop(-3)
            routes[2]['junction'].append(west[1].tolist())
            rows.insert(3,section(east[0],[793.76,240.41],2.45,
                                  center=[794.231,239.116]))
        e['source']+=' / GSI 2201 waterside; tree gaps estimated'
    for e in [*routes,by['596.0:1']]:
        if 'junction' in e:
            e['junction']=[moved.get(tuple(p),p) for p in e['junction']]

    # The street and the returning promenade share a paved corner at
    # the slip. Use the heights of both lips, not a level extension.
    approach=by['581.0:0']['rows']
    turn=routes[0]['rows']
    routes[0]['paving']=[r[3:5]+[r[2]] for r in
                         (approach[2],approach[1],turn[-2],turn[-3])]
    routes[0]['paving_sides']=[3]
