"""Inside margins at the ridge, tunnel, quay and EPB_0272."""
import numpy as np
from field import section


def narrow_gate(rows):
    """Reconcile the 2221 east setback with the through 2711 alignment."""
    from shapely.geometry import LineString
    from east_elbows import follow_bend

    end=next(i for i,r in enumerate(rows) if r[3:5]==[596,351.38])
    axis=LineString([(602.814,337),(596.863,351.385),(595.107,355)])
    # The setback ends at a short outward lip. Keep a separate cut on
    # either side instead of turning the whole passage into the recess.
    rows[end:end+1]=[
        section([596,351.376],[597.265,352.111],20.576),
        section([595.862,351.662],[597.265,352.211],20.58),
        section([595.742,351.912],[597.35,352.291],20.583),
        section([595.64,352.123],[597.515,352.348],20.584),
        section([595.55,352.31],[597.563,352.434],20.587)]
    for i in range(end-33,end+5):
        r=rows[i]
        a,b=r[3:5],r[5:7]
        if i<end:
            t=np.clip((a[1]-337.65)/2.7,0,1)
            t=t*t*(3-2*t)
            x=596+(351.376-a[1])*(601.97136-596)/(351.376-337)
            y=min(b[1],351.391)
            u=597.48+(351.391-y)*(603.65613-597.48)/(351.391-337)
            a=[a[0]+t*(x-a[0]),a[1]]
            b=[b[0]+t*(u-b[0]),y]
        hit=axis.intersection(LineString([a,b]))
        rows[i]=section(a,b,r[2],center=hit.coords[0])
    follow_bend(rows[end-36:end-24])


def fit(edges):
    by={e['id']:e for e in edges}
    from rail_entry import spread_rise
    def inside(key,anchor,pts,col=5):
        if key not in by:return
        road=by[key]
        rows=road['rows']
        i=next(j for j,r in enumerate(rows) if r[:2]==list(anchor))
        for row,p in zip(rows[i:i+len(pts)],pts,strict=True):
            row[col:col+2]=list(p)
        if 'inner return estimated' not in road['source']:
            road['source']+=' / inner return estimated'
        road['estimated']=True

    # Short reversals missed by a 4 cm minimum chord. Only the inside
    # end changes, keeping the opposite bank and individual step heights.
    inside('osm_599997417.0:0',(802.313, 581.493),[
        (801.105, 582.78),(801.124, 582.728),(801.136, 582.685),
        (801.144, 582.647),(801.145, 582.62),(801.14, 582.6),
        (801.133, 582.587),
    ],5)
    # The GSI corner runs beside the house. Take the small elevation
    # change along the approach instead of the centimetre-wide inner tip.
    if 'osm_599997417.0:0' in by:
        rail=by['osm_599997417.0:0']['rows']
        k=next(i for i,r in enumerate(rail) if r[:2]==[802.313,581.493])
        spread_rise(rail,k-4,k+20,.145)
    inside('w683812577-0',(306.96, 326.28),[
        (307.027, 325.544),(307.069, 325.552),(307.096, 325.547),
    ],5)
    # The lower level landing hooks back by 4cm between the last
    # southbound and first eastbound nose. Follow their tangents.
    inside('w683812577-0',(308.94,321.99),[
        (309.506,322.454),(309.543,322.425),(309.604,322.404),
    ],3)
    inside('osm_307664399.0',(588.568, 128.25),[
        (588.408, 129.225),(588.373, 129.223),(588.352, 129.23),
        (588.336, 129.237),(588.329, 129.242),(588.325, 129.25),
        (588.319, 129.26),(588.314, 129.27),
    ],5)
    inside('osm_403822730.0',(628.145, 327.193),[
        (626.758, 328.017),(626.79, 328.067),(626.813, 328.131),
        (626.822, 328.195),(626.822, 328.27),(626.791, 328.4),
    ],3)
    # The GSI line ends at the north arm. Blend the inside bank
    # into the unmapped west approach, without the thin spur between
    # the two earlier returns. Station by the outside bank's arc.
    if 'osm_683812142.0' in by:
        gate=by['osm_683812142.0']
        hill=gate['rows']
        k=next(j for j,r in enumerate(hill) if r[:2]==[603.662,336.333])
        cuts=np.array(hill[k-7:k+15])
        p,q=cuts[[0,-1],3:5]
        run=np.linalg.norm(np.diff(cuts[:,5:7],axis=0),axis=1)
        t=np.cumsum(run[:-1])[:,None]/run.sum()
        curve=((1-t)**3*p+3*(1-t)**2*t*(p+[.211,.185])
               +3*t*t*(1-t)*(q+[.082,-.196])+t**3*q)
        inside(gate['id'],hill[k-6][:2],curve.round(3).tolist(),3)
        spread_rise(hill,k-11,k+20,.13)
        narrow_gate(hill)
    # Preserve the opening between EPB_0422 and EPB_0434 above the tunnel.
    inside('osm_308828080.0:3',(770.308,546.75),[
        (769.945,545.814),(769.965,545.808),(769.986,545.8),
        (770.005,545.785),(770.018,545.766),(770.027,545.74),
        (770.031,545.714),(770.031,545.689),(770.026,545.643)])
    # No GSI pair on the quay. Follow the curve of the paved finger.
    inside('osm_307664399.0',(679.393,176.583),[
        (678.417,176.603),(678.399,176.413),(678.319,176.309)])
    # The quay has two separate doglegs. Keep their outer lips fixed.
    quay='osm_307664399.0'
    inside(quay,(586.349, 130.942),[(585.694, 130.132), (585.656, 130.148), (585.618, 130.144)],3)
    inside(quay,(581.438, 129.731),[(581.501, 130.765), (581.465, 130.777), (581.429, 130.808)],5)
    inside(quay,(579.734, 131.742),[(579.03, 131.09), (579.018, 131.109), (579.001, 131.119), (578.98, 131.12)],3)
    inside(quay,(559.865, 123.127),[(560.647, 122.428), (560.629, 122.398), (560.624, 122.355)],3)
    inside(quay,(560.952, 117.529),[(559.971, 117.409), (559.949, 117.388), (559.921, 117.37), (559.895, 117.348), (559.82, 117.31)],5)


def stone_banks(edges):
    road=next((e for e in edges if e['id']=='osm_403822729.0:0'),None)
    if not road:return
    # Continuous parallel 2221 banks across the inherited OSM joins.
    # Stop at the first cut beyond each drift, before the next bend.
    from crossings import sightline
    by={e['id']:e['rows'] for e in edges}
    # Follow the long outside bank past the change in pavement width.
    follow_bend(by['osm_123166488.0:0'][85:93])
    sightline(by['osm_123166675.0:1'])  # two facing mouths
    # At the ridge fork, enter the descending flight a little south
    # of the landing centre to clear the short inside corner.
    fork=by['osm_234829113.0:4']
    fork[1][:2]=[494.81,611.234]
    follow_bend(fork[:7])
    follow_bend(by['osm_308828080.0:2'][18:27])  # house-side setback
    follow_bend(by['osm_403822730.0'][138:145])  # retain the 2221 dogleg
    # The first tread after the turnout used to pass 17 cm from
    # the outer edge. Both banks are mapped around the bend.
    spur=by['osm_403822732.0:0']
    for row in spur[13:17]:
        row[:2]=[round((a+b)/2,3) for a,b in zip(row[3:5],row[5:7])]
    follow_bend(spur[11:19])
    follow_bend(by['osm_683812142.0'][14:37])  # wall to narrow gate
    follow_bend(by['osm_683812576.0'][23:34])  # shelf widens on one side
    # Thread the house corners, then join the narrow upper flight.
    follow_bend(by['osm_403816087.0:2'][29:39])
    # Leave the offset gradually before the first downhill riser.
    follow_bend(by['house461:east'][62:73])
    # The recess is on one side of the landing, outside the walking line.
    sightline(by['island542:north'][49:52])
    sightline(by['osm_308828080.0:0'][51:60])  # ridge descent
    sightline(by['osm_403822731.0:0'][1:19])   # tunnel approach
    sightline(by['osm_403817512.0'][25:39])    # west gate
    # North entrance across the railway square: enter slightly toward
    # the southeast half of the skew cut before joining the wall.
    alley=by['gsi_rdcl_211.0:1']
    lip=alley[1]
    lip[:2]=(.66*np.array(lip[3:5])+.34*np.array(lip[5:7])).round(4).tolist()
    follow_bend(alley[:7])
    # Straight 2201 reach to the south lot. At the west entrance the
    # facade steps back, while the opposite kerb remains continuous.
    sightline(alley[180:226])
    follow_bend(by['osm_123166752.0:1'][6:20])
    # Stay clear of the inside wall up to the portal landing. Its last
    # 14 cm rise had been concentrated on a single short strip.
    from rail_entry import spread_rise
    portal=by['osm_599997417.0:0']
    follow_bend(portal[78:98])
    spread_rise(portal,89,96,.136)
    # 2221 passes between the buildings. The square notch at x673
    # opens to the side and must not deflect the entire walking line.
    rows=road['rows']
    assert len(rows)==121 and rows[1][3:5]==[679.16,459.38]
    anchors=np.array([
        (1,*rows[1][3:7]),
        (4,678.49,458.63,677.31,459.83),
        (14,675.32,455.06,674.94,456.52),
        (17,674.48,454.11,674.10,455.54),
        (20,673.878,453.435,673.006,454.285),
        (26,671.89,451.71,671.07,452.56),
        (33,669.722,449.833,668.973,450.685),
        (39,667.026,448.21,666.522,449.187),
        (52,661.497,446.19,660.994,447.167),
        (61,658.308,444.561,657.683,445.414),
        (80,653.72,440.876,653.12,441.794),
        (101,648.401,436.605,647.652,437.456),
        (109,647.23,435.205,646.32,436.10),
        (116,646.33,434.129,645.334,435.101),
        # Carry two noses around the inside corner, leaving a short
        # flat apron to meet the side door without moving its sill.
        (117,646.325,433.97,645.107,434.87),
        (118,646.331,433.765,644.88,434.64),
        (119,*rows[-2][3:7])])
    # Both margins climb together at x658. The high reading along
    # the north wall past x654 is absent on the south side. Use one
    # terrace between this climb and the final two contour crossings.
    rise={59:24.601,61:24.766,63:24.932,65:25.098,68:25.26,71:25.423,
          98:25.594,101:25.765}
    for i,row in enumerate(rows[2:-2],2):
        if 59<=i<=108:
            row[2]=rise[max(n for n in rise if n<=i)]
            row[7]=int(i in rise)
        x,y,u,v=[np.interp(i,anchors[:,0],p) for p in anchors[:,1:].T]
        row[:]=section((x,y),(u,v),row[2],row[7])
    road['source']+=' / GSI 2221 between EPB_0272 and EPB_0106'

    # Saddle: cross the two opposing 2221 recesses without stepping
    # sideways. Higher up, turn with the stair to clear the inner lip.
    sightline(by['osm_123167254.0:7'][1:])
    sightline(by['osm_123167321.0:0'][-4:])
    climb=by['osm_234829112.0:1']
    assert climb[6][3:5]==[545.12,546.84]
    follow_bend(climb[2:18])
    # The EPB_0097 stair turns across a widening, not into its recess.
    ridge=next(e for e in edges if e['id']=='osm_123167321.0:3')
    assert np.allclose(ridge['rows'][67][3:5],[620.122,498.836],atol=.01)
    follow_bend(ridge['rows'][59:73])
    # The 70 cm throat needs its own tangent on the landing. A single
    # curve across both turns would pass within 14 cm of the edge.
    bank=next(e for e in edges if e['id']=='osm_403822729.0:bank')
    assert np.allclose(bank['rows'][55][3:5],[644.584,421.197],atol=.01)
    follow_bend(bank['rows'][49:57])
    follow_bend(bank['rows'][53:63])

    # The old guide skimmed the inner wall by 27 cm below the lip.
    # Follow both margins until the recess, then aim past the recess.
    bank=by['osm_403822729.0:bank']
    for row in bank[2:50]:
        row[:2]=[(x+y)/2 for x,y in zip(row[3:5],row[5:7])]
    follow_bend(bank[:8])
    follow_bend(bank[5:22])
    follow_bend(bank[48:60])


def follow_bend(rows):
    """Intersect the approach and exit tangent curve with each existing cut."""
    from shapely.geometry import LineString
    pts=np.asarray(rows)[:,:2]
    a,b=pts[1],pts[-2]
    tangents=np.diff(pts,axis=0)[[0,-1]]
    scale=np.linalg.norm(b-a)/3
    u,v=tangents*scale/np.linalg.norm(tangents,axis=1)[:,None]
    t=np.linspace(0,1,101)[:,None]
    path=LineString((1-t)**3*a+3*t*(1-t)**2*(a+u)+3*t*t*(1-t)*(b-v)+t**3*b)
    for row in rows[2:-2]:
        hit=path.intersection(LineString([row[3:5],row[5:7]]))
        assert hit.geom_type=='Point' and not hit.is_empty
        row[:2]=np.round(hit.coords[0],3).tolist()
