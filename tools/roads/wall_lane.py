"""N008 to N002. The retaining-wall crest is not the level of the walkway."""
import numpy as np
from arcade_end import junction,reverse
from field import section,replace
from flights import profile


def wall_lane(g):
    edges={e['id']:e for e in g.edges}
    if 'LN128' not in edges:return
    stair,lane=edges['LN117'],edges['LN128']
    start=stair['rows'][0]
    # The old point was on the house side of the iron cover. The stone
    # steps broaden towards the trees before turning across the cover.
    seat=section((203.94,286.27),(206.26,286.90),46.48)
    key=tuple(stair['rows'][-1][:2])
    pin=g.nodes.pop(key)
    assert pin[0]==lane['nodes'][0]
    g.nodes[tuple(seat[:2])]=[pin[0],seat[2]]
    rows=[start]
    # Lower approach hidden by the roofs. Constrain it to the branch level
    # and DEM trend, leaving the smoother stretch visible below the pole.
    def run(cuts,heights,count,margin):
        cuts=np.array(cuts)
        mid=(cuts[:,:2]+cuts[:,2:])/2
        s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(mid,axis=0),axis=1))]
        for d,z in profile(s,heights,0,s[-1],heights[0],heights[-1],np.ones(count),margin):
            q=[np.interp(d,s,col) for col in cuts.T]
            rows.append(section(q[:2],q[2:],z,1))
        rows.append(section(cuts[-1,:2],cuts[-1,2:],heights[-1]))
    run([start[3:7],[214.24,276.58,215.53,277.52],[213.25,277.65,214.54,278.60],
         [212.37,278.88,213.49,279.71]],[start[2],40.66,41.22,41.74],10,.37)
    rows.extend([section((211.67,279.78),(212.72,280.54),41.92),
                 section((211.23,280.35),(212.31,281.09),42.05)])
    run([rows[-1][3:7],[210.12,281.52,211.20,282.19],[208.64,283.12,209.50,284.12],
         [207.30,284.17,208.11,285.55]],
        [42.05,42.91,44.18,45.22],19,.10)
    # N008 h180/225/270: seven visible noses, one uncertain joint
    # immediately below them. The descending view hides the riser bases.
    # The broad outer pair midway round the fan closes up again at the top.
    for a,b,z in [
        ((207.030,284.316),(207.643,285.744),45.356),
        ((206.758,284.408),(207.394,285.891),45.517),
        ((206.452,284.434),(207.097,285.994),45.667),
        ((206.158,284.349),(206.825,286.012),45.823),
        ((205.846,284.279),(206.594,285.998),46.012),
        ((205.392,284.707),(206.407,286.105),46.185),
        ((205.076,285.161),(206.251,286.285),46.329),
        ((204.997,285.403),(206.070,286.506),46.480)]:
        rows.append(section(a,b,z,1))
    rows.append(section((204.51,285.64),(206.117,286.71),46.48))
    rows.append(section((204.16,285.84),(206.18,286.80),46.48))
    rows.append(seat)
    # A separate inset for each side between the blind landing
    # and the pole, from N008 pavement traces. Do not use a uniform width.
    from scipy.interpolate import CubicSpline
    offsets=CubicSpline([10,12,15,21,26,30,32,34],[
        (0,0),(.137,-.085),(.102,-.221),(.061,-.299),
        (.117,-.096),(-.030,.037),(-.061,.114),(0,0)],bc_type='natural')
    for i in range(11,34):
        row=rows[i]
        left,right=np.array(row[3:7]).reshape(2,2)
        outward=left-right
        outward/=np.linalg.norm(outward)
        a,b=offsets(i)
        rows[i]=section(left+outward*a,right+outward*b,row[2],row[7])
    replace(stair,rows,'N008 h180/225/270 top traces + 2221 / DEM1, heights and hidden count estimated')

    # On both sides of the short GSI recess the rail follows continuous
    # pavement (N008 h090, N003 h270). Do not stair-step the adjacent wall.
    src='N008 h090 / N003 h090/270 / N002 h180 + GSI 2221, elevations estimated'
    ring=[[212.69,296.66],[213.30,297.28],[214.29,297.29],
          [215.28,296.13],[214.02,294.97],[212.70,295.80]]
    arm=junction(g,(213.65,296.32,47.98),ring,src)
    branch=dict(id='LN128:recess',kind='골목',steps=0,layer=0)
    g.edges.append(branch)
    tip=section((211.70,297.76),(212.55,298.26),48.06)
    arm(branch,0,[tip],g.node(tip[:2],tip[2])[0])
    wall=[seat,section((204.53,287.25),(206.33,287.26),46.5),
          section((205.36,288.12),(206.50,287.64),46.56),
          section((206.35,289.15),(207.29,288.44),46.75),
          section((207.50,290.36),(208.36,289.53),46.96),
          section((209.79,292.75),(210.77,291.98),47.36),
          section((211.73,294.78),(212.90,293.96),47.76)]
    lane.update(kind='비탈',steps=0)
    arm(lane,4,[reverse(r) for r in wall[::-1]],pin[0])
    upper=dict(id='LN128:upper',kind='계단',steps=3,layer=0)
    g.edges.append(upper)
    # Three separate lips just past the drain. The last bend lines up with
    # the smooth concrete path beyond N002.
    end=edges['join27']['rows'][0]
    arm(upper,2,[
        section((216.12,298.99),(217.17,297.87),48.39),
        section((218.46,301.16),(219.55,300.06),48.82),
        section((221.10,303.61),(222.16,302.46),49.05),
        section((223.80,306.12),(224.96,305.03),49.21),
        section((224.37,306.65),(225.49,305.53),49.25),
        section((224.59,306.86),(225.68,305.74),49.41,1),
        section((224.85,307.10),(225.92,305.96),49.56,1),
        section((225.11,307.34),(226.15,306.16),49.72,1),
        section((225.65,307.84),(226.67,307.00),49.72),
        section((225.89,308.83),(227.13,307.86),49.87),
        section((226.40,309.38),(227.22,308.51),49.99),
        end.copy()],edges['join27']['nodes'][0])

    # Beyond N002 the OSM trace starts at an angle to the surveyed lane.
    # Swing the link onto its first cut before entering the next road.
    link=edges['join27']
    target=edges['w683812577-0']['rows'][0]
    link.update(rows=[end,
        section((227.56,310.38),(227.70,309.03),50.10),
        section((228.18,310.40),(228.27,309.08),50.10),
        section((228.68,310.40),(229.00,309.09),50.10),
        section((229.11,310.44),(229.71,309.19),50.10),
        target.copy()],source='field: N002 / estimated connection to OSM 683812577')
