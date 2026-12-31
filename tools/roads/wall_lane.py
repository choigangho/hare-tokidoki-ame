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

    # Local metres uphill from the N008 cover and towards the guard rail.
    # Use separate chainages at the two ends of each oblique section.
    frame=np.array([[.705,.709],[.709,-.705]])
    frame/=np.linalg.norm(frame[0])
    def at(s,b):
        return np.round(np.array(seat[:2])+np.array([s,b])@frame,3).tolist()
    def cut(s,b,t,c,z,step=0):
        return section(at(s,b),at(t,c),z,step)
    def shift(row,old):
        # Keep node indices and the adjacent section in sync.
        item=g.nodes.pop(tuple(old[:2]))
        g.nodes[tuple(row[:2])]=[item[0],row[2]]

    src='N008 h090/135, N003 h225/270/315 wall & post bases / GSI 2221, grade estimated'
    # Grass and net screen the mapped inset. Only the approach is visible.
    ring=[at(*p) for p in [(11.79,-1.02),(12.88,-1.06),(13.32,-.90),
                            (13.32,.984),(11.65,1.044),(11.65,-.594)]]
    arm=junction(g,(*at(12.61,-.136),48.132),ring,src)
    branch=dict(id='LN128:recess',kind='골목',steps=0,layer=0)
    g.edges.append(branch)
    tip=section((211.70,297.76),(212.55,298.26),48.06)
    arm(branch,0,[tip],g.node(tip[:2],tip[2])[0])
    wall=[seat]+[cut(*args) for args in [
        (-.28,-.725,1.591,.875,46.504),
        (.445,-.696,1.812,1.034,46.53),
        (1.21,-.60,2.025,1.149,46.574),
        (1.85,-.577,2.365,1.296,46.635),
        (2.51,-.586,2.85,1.354,46.727),
        (3.64,-.619,3.91,1.41,46.884),
        (4.95,-.639,5.04,1.437,47.043),
        (6.32,-.668,6.37,1.423,47.225),
        (7.94,-.69,8.02,1.311,47.46),
        (9.31,-.676,9.38,1.189,47.672),
        (10.56,-.588,10.65,1.107,47.91)]]
    lane.update(kind='비탈',steps=0)
    arm(lane,4,[reverse(r) for r in wall[::-1]],pin[0])
    upper=dict(id='LN128:upper',kind='비탈',steps=0,layer=0)
    g.edges.append(upper)
    # The three steps above the grating go up to the right-hand apron.
    # The through path passes to their left and rises twice by the handrail.
    fork=[at(*p) for p in [(27.02,-.528),(27.04,.147),(26.98,.248),
                             (26.446,1.238),(25.87,1.432),(25.87,-.167)]]
    center=at(26.44,.365)
    z=49.117
    src='N003 h090/135, N002 h000/045/090/180/225, grate / branch grades estimated'
    add=junction(g,(*center,z),fork,src)
    approach=[cut(*p) for p in [
        (14.16,-.961,14.25,.945,48.288),
        (15.21,-.988,15.29,.928,48.491),
        (16.41,-1.042,16.38,.984,48.677),
        (17.74,-.924,17.72,1.134,48.832),
        (18.63,-.814,18.60,1.161,48.894),
        (19.81,-.788,19.82,1.099,48.939),
        (20.86,-.63,20.94,1.07,48.972),
        (21.82,-.511,21.91,1.108,49.005),
        (23.18,-.39,23.12,1.214,49.048),
        (24.47,-.284,24.4,1.326,49.092),
        (25.31,-.21,25.33,1.47,49.107)]]
    arm(upper,2,approach+[section(fork[5],fork[4],z),
                           section(at(26.44,.045),at(26.44,.685),z)],g.node(center,z)[0])
    upper.update(shared_end=True,end_mouth=4,source='field: '+src)
    yard=dict(id='LN128:court',kind='계단',steps=3,layer=0)
    through=dict(id='LN128:rise',kind='계단',steps=2,layer=0)
    g.edges.extend([yard,through])
    cap=cut(28.68,.517,28.84,1.501,49.569)
    add(yard,2,[
        cut(27.545,.294,26.884,1.209,49.250,1),
        cut(27.720,.263,27.513,1.344,49.392,1),
        cut(28.162,.274,28.246,1.427,49.552,1),cap],g.node(cap[:2],cap[2])[0])
    end=cut(32.156,-.298,31.866,.952,50.362)
    link=edges['join27']
    shift(end,link['rows'][0])
    add(through,0,[
        cut(27.42,-.629,27.402,.145,49.201),
        cut(28.02,-.781,28.019,.132,49.317),
        cut(28.67,-.929,28.485,.138,49.447),
        cut(29.316,-.891,28.833,.167,49.664,1),
        cut(30.04,-.725,29.62,.362,49.793),
        cut(30.602,-.600,30.184,.529,49.881),
        cut(30.969,-.529,30.612,.705,50.150,1),
        end],link['nodes'][0])
    through['riser_m']=[0,0,0,0,0,.118,0,0,.194,0]

    # Climb past the second step before turning to OSM 683812577.
    following=edges['w683812577-0']
    target=cut(34.305,.434,33.84,1.803,50.80)
    shift(target,following['rows'][0])
    link.update(rows=[end,
        cut(32.76,-.148,32.46,1.166,50.49),
        cut(33.38,.072,33.035,1.415,50.61),
        cut(33.92,.278,33.48,1.591,50.722),
        target.copy()],keep_sections=True,source='field: '+src)
    rows=following['rows']
    rows[0]=target
    for r in rows[1:]:
        if r[7] or r[0]>=241.5:break
        x=r[0]
        r[2]=round(float(np.interp(x,[target[0],231.36,232.91,234.71,237.19,239.42,241.5],
                                      [target[2],51.133,51.319,51.238,50.994,50.76,50.614])),3)
    following['source']+=' / N002 h045 approach grade estimated to ridge'
