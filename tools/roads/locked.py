"""Read accepted alignments directly, without executing the production bake."""
import ast,re
from survey import *

def constants(file,names):
    src=ast.parse((ROOT/f'tools/world/{file}.py').read_text())
    result={}
    for a in src.body:
        if isinstance(a,ast.Assign) and isinstance(a.targets[0],ast.Tuple) and isinstance(a.value,ast.Tuple):
            for name,value in zip(a.targets[0].elts,a.value.elts):
                if isinstance(name,ast.Name) and name.id in names:result[name.id]=ast.literal_eval(value)
        if isinstance(a,ast.Assign) and isinstance(a.targets[0],ast.Name) and a.targets[0].id in names:
            result[a.targets[0].id]=ast.literal_eval(a.value.args[0] if isinstance(a.value,ast.Call) else a.value)
    return result

# North of the fixed cut. N116 and N111 constrain the two edges,
# N102 the final inside turn. Heights depend on the fixed ends.
# West x/y, east x/y and top. The first five only have a distant view.
STRAIGHT_NORTH = [
    (242.3, 176.7741, 243.56, 176.5741, 18.958),
    (242.3402, 177.0223, 243.6127, 176.8199, 19.1145),
    (242.3816, 177.271, 243.6626, 177.0664, 19.2698),
    (242.4242, 177.521, 243.7089, 177.3143, 19.4257),
    (242.4675, 177.7742, 243.7527, 177.5649, 19.5843),
    (242.5095, 178.0346, 243.7975, 177.8209, 19.7408),
    (242.5448, 178.308, 243.85, 178.0866, 19.9021),
    (242.5722, 178.5873, 243.9086, 178.3708, 20.0662),
    (242.5961, 178.8819, 243.9699, 178.6686, 20.2304),
    (242.6214, 179.1866, 244.0317, 178.9736, 20.3934),
    (242.6526, 179.4989, 244.093, 179.2818, 20.5551),
    (242.6896, 179.8141, 244.154, 179.5902, 20.7139),
    (242.7306, 180.1269, 244.2133, 179.8924, 20.8721),
    (242.7759, 180.4349, 244.2706, 180.1827, 21.0354),
    (242.8248, 180.7399, 244.3267, 180.4579, 21.1967),
    (242.8778, 181.0466, 244.3824, 180.719, 21.3483),
    (242.9345, 181.3574, 244.44, 180.97, 21.486),
]


# N095 to N071. Stone foot, north paving seam, and low wall foot.
# Keep the longitudinal stations and the levels from gym_lane.py.
GYM_SECTIONS = [
    (248.8551, 183.5984, 249.0069, 183.2496, 249.5592, 181.9806),
    (250.4956, 184.3134, 250.6578, 183.9406, 251.2002, 182.6941),
    (252.1294, 185.0205, 252.2955, 184.6388, 252.8351, 183.3988),
    (253.9097, 185.7857, 254.0712, 185.4147, 254.6117, 184.1726),
    (255.6806, 186.5597, 255.8341, 186.2069, 256.3746, 184.9651),
    (257.6999, 187.4413, 257.8426, 187.1133, 258.389, 185.8578),
    (259.7127, 188.3279, 259.8486, 188.0155, 260.3971, 186.7553),
    (261.7157, 189.224, 261.8466, 188.923, 262.4021, 187.6467),
    (263.724, 190.1308, 263.8676, 189.8008, 264.419, 188.5337),
    (265.7416, 191.0164, 265.891, 190.6731, 266.4402, 189.4111),
    (267.8597, 191.9076, 267.9985, 191.5888, 268.5518, 190.3174),
    (269.5377, 192.5633, 269.6789, 192.239, 270.2406, 190.9482),
]

# N071 rising towards the gate. Include the actual tread only.
GYM_STAIRS = [
    (269.8189, 192.2865, 270.4484, 191.0043, 23.3518),
    (270.1745, 192.4429, 270.78, 191.1493, 23.5157),
    (270.5384, 192.5964, 271.1222, 191.2945, 23.6769),
    (270.8921, 192.754, 271.4663, 191.443, 23.8372),
    (271.2107, 192.8775, 271.7887, 191.5878, 23.9851),
    (271.6207, 193.0553, 272.1604, 191.7332, 24.14),
]


def fixed(g):
    path=ROOT/'game/world/districts/east'
    tile=(path/'TilePath.gd').read_text()
    def vectors(name):
        return [tuple(map(float,p.split(','))) for p in re.findall(r'Vector2\((.*?)\)',tile.split('const '+name+' :=')[1].split(']')[0])]
    def sample(seq,y):
        x,v=np.array(seq).T
        return float(np.interp(y,v,x))
    def add(name,rows,kind,src):
        ends=[g.node(p[:2],p[2])[0] for p in [rows[0],rows[-1]]]
        g.edges.append(dict(id=name,nodes=ends,kind=kind,steps=sum(p[7] for p in rows[1:]),
                            layer=0,estimated=False,source=src,rows=rows))
    sp=constants('school_pass',{'ALLEY_Z','ROUTE','WEST','EAST','CLIMB','CLIMB_RISE','CLIMB_RUN','CLIMB_COUNT'})
    alley=constants('school_pass',{'ALLEY'})['ALLEY']
    left,right=alley[:11],alley[11:][::-1]
    route=vectors('ROUTE')
    west=vectors('WEST_FOOT')
    east=vectors('EAST_FOOT')
    # Unmodified cf7d39a4 walk.bin. Sample at ROUTE x using Walk.grid_height
    # (8 cells/m, nearest cell). ALLEY_Z starts inside, not at the entrance.
    entrance=[(131.6,11.26),(134.,11.60),(134.4,11.67),(135.3,11.84),
              (136.,12.00),(136.1,12.03),(137.,12.23),(137.6,12.38),
              (138.,12.46),(138.2,12.52),(138.3,12.52),(138.6,12.57)]
    heights=entrance+[(y,z) for y,z in sp['ALLEY_Z'] if y>138.6]
    rows=[]
    for y in sorted({p[1] for p in route+east+west+alley}|{p[0] for p in heights}|{144.2,146.1,153.}):
        if not 131.6<=y<=155.2:continue
        x=sample(route,y)
        l=sample(west,y) if y>=135.3 else x-1.2
        r=sample(east,y)
        if y>=138.3:
            l=sample(left,y)
            r=sample(right,y)
        rows.append([x,y,sample([(z,v) for v,z in heights],y),l,y,r,y,0,0])
    joint=[241.34,155.2,14.84,*rows[-1][3:]]
    rows[-1]=joint
    m=next(i for i,r in enumerate(rows) if r[1]==153.)
    add('tile-s',rows[:m+1],'비탈','TilePath.gd + school_pass.py')
    add('tile-n',rows[m:],'비탈','TilePath.gd + school_pass.py')
    lane=sp['ROUTE']
    rows=[[*joint[:3],sp['WEST'][0][0],155.2,242.25,155.2,0,0]]
    climb={round(sp['CLIMB']+i*sp['CLIMB_RUN'],5):16.83+(i+1)*sp['CLIMB_RISE'] for i in range(sp['CLIMB_COUNT'])}
    for y in sorted(set(climb)|{v for x,v,z in lane if v>155.2 and v!=169.3}|{167.399,167.6,169.75,175.4,175.95,157.,160.,163.,166.,167.,170.}):
        x=sample([(a,b) for a,b,c in lane],y)
        z=sample([(c,b) for a,b,c in lane],y)
        if 167.399<=y<167.4:z=16.83
        if 167.4<=y<=169.62:z=climb[max(k for k in climb if k<=y)]
        l=sample(sp['WEST'],y)
        r=sample([(242.25,155.2),*sp['EAST']],y)
        rows.append([x,y,z,l,y,r,y,int(y in climb),0])
    add('school-pass',rows,'계단','school_pass.py + SchoolPass.gd')
    school=g.edges[-1]
    ns=read(path/'NorthSteps.json')
    def pair(a,b,z,step=0):
        return [*(np.mean([a,b],axis=0).tolist()),* [z],*a,*b,step,0]
    stairs=[pair(s['front'][0],s['front'][1],ns['low']+s['level']*ns['rise'],1) for s in ns['steps'] if not(s['level']==22 and len(s['front'])>2)]
    lead=pair(*ns['steps'][0]['front'],ns['low'])
    lead[1]-=.12
    lead[4]-=.12
    lead[6]-=.12
    land=[pair(p[:2],p[2:4],p[4]) for p in ns['landing']]
    ramp=[pair(p[:2],p[2:4],p[4]) for p in ns['ramp']]
    # Keep section one at y=176.4 and preserve the west cut of the
    # small apron. Do not shift each riser by the same field offset.
    for j in (1,4,6):lead[j]+=1.29
    stairs[:17]=[pair([lx,ly],[rx,ry],z,1) for lx,ly,rx,ry,z in STRAIGHT_NORTH]
    # The last five rises share a bent nose. Split the routes on
    # tread 17, where the outer two panels fan out of a single point.
    # Each front is split along the same seam as HareTileSteps.turned.
    add('north-steps',[lead,*stairs[:17]],'계단',
        'field: N116 h000/045 N111 h000 N102 h315 / distant lower run, conditional heights')
    g.edges[-1].update(flush_start=True,flush_end=True)
    # N116/N111. The locked edge ends at y=176.40. The next cut is
    # oblique (176.73 / 176.53), with a much shorter gap on the right.
    # Keep both cuts unchanged and only span the opening between them.
    school['flush_end']=True
    add('pass-apron',[school['rows'][-1].copy(),lead.copy()],'골목',
        'field: N116 h000 and N111 h180 / interpolate between fixed cuts')
    g.edges[-1].update(estimated=True,keep_sections=True,flush_start=True,flush_end=True)
    add('north-left',[[*stairs[16][:7],0,0],*stairs[17:],*land[:1]],'계단','NorthSteps.json')
    g.edges[-1].update(open_right_until=5,flush_start=True)
    wing=[item for item in ns['steps'] if item['level']>=17 and len(item['front'])>2]
    fronts=[item['front'][-3:] for item in wing]+[wing[-1]['back']]
    right=[]
    for i,(l,m,r) in enumerate(fronts):
        row=pair(l,r,ns['low']+min(17+i,22)*ns['rise'],int(1<=i<=5))
        # The bisector lies on the physical nose, unlike its chord.
        row[:2]=m
        right.append(row)
    right[0][:3]=stairs[16][:3]
    right[-1][:3]=ramp[0][:3]
    add('north-right',right,'계단','NorthSteps.json')
    g.edges[-1].update(elbows=[f[1] for f in fronts],keep_sections=True,flush_end=True)
    add('north-landing',land,'비탈','NorthSteps.json')
    gym=constants('gym_lane',{'ROUTE'})['ROUTE']
    def strip(line,l,r):
        pts=np.array(line)
        n=np.gradient(pts[:,:2],axis=0)
        n=np.stack([-n[:,1],n[:,0]],1)/np.linalg.norm(n,axis=1)[:,None]
        return [[*p,*(p[:2]+l*v),*(p[:2]-r*v),0,0] for p,v in zip(pts,n)]
    gymrows=[]
    gutter=[]
    for p,edges in zip(gym[:-1],GYM_SECTIONS,strict=True):
        a,mid,b=np.array(edges).reshape(3,2)
        gymrows.append([*p,*a,*b,0,1])
        gutter.append([round(float(np.linalg.norm(mid-a)/np.linalg.norm(b-a)),5)])
    add('north-ramp',[*ramp[:-1],gymrows[0]],'비탈','NorthSteps.json + N095 mouth')
    g.edges[-1].update(flush_start=True,flush_end=True)
    add('gym',gymrows,'골목','field: N095/087/082/076/071 / stone, tile, lower foot in shade estimated')
    g.edges[-1].update(estimated=True,flush_start=True,flush_end=True,
                       bank_cuts=gutter,bank_shades=[.48,.64])
    # The strip at the north wall ends at the first nose. The two
    # sides converge differently. Do not extend the treads into it.
    foot=gymrows[-1]
    final=[*gym[-1],271.838,193.167,272.414,191.847,0,1]
    six=[pair([lx,ly],[rx,ry],z,1) for lx,ly,rx,ry,z in GYM_STAIRS]
    for row in six:row[8]=1
    add('gym-steps',[foot,*six,final],'계단','field: N071/076/082/069/066 / six noses, vertical datum assumed')
    g.edges[-1].update(estimated=True,flush_start=True,flush_end=True)
    def climb_rows(a,b,count):
        return [a,*[[*p,1,0] for p in np.linspace(a[:7],b[:7],count+2)[1:-1]],b]
    def flight(a,b,count):
        rows=climb_rows(a,b,count)
        for i,p in enumerate(rows[1:-1]):p[2]=a[2]+(i+1)*(b[2]-a[2])/count
        return rows
    top=np.array([276.0826,190.6436])
    up=np.array([-.3481,.9375])
    front=strip([[*(top-8.64*up),18.85],[*top,24.1]],1.95,2.85)
    rows=flight(*front,28)
    for i,p in enumerate(rows[1:-1]):
        v=top-(27-i)*.32*up
        p[0:2]=v
        p[3:5]=v-1.95*np.array([.9375,.3481])
        p[5:7]=v+2.85*np.array([.9375,.3481])
    for p,d in [(rows[0],-.15),(rows[-1],.15)]:
        for k in [0,3,5]:p[k:k+2]=np.array(p[k:k+2])+d*up
    add('school-stair',rows,'계단','school_front.py')
    gate=constants('shrine_yard',{'GATE','TREADS'})
    axis=np.array([.9375,.3481])
    def tread(t,z,step):
        p=gate['GATE']+t*up
        return [*p,z,*(p-axis*2.95),*(p+axis*2.95),step,0]
    rows=[tread(-2,24.14,0)]
    for a,b,z in gate['TREADS']:
        rows.append(tread(a,z,1))
    rows.append(tread(7.35,25.37,0))
    add('gate',rows,'계단','shrine_yard.py')

def upper_lane(g, foot):
    """Replace the OSM chord through B2505 with the surveyed frontage."""
    data=constants('upper_lane',{'AT','U','N','STAIR','FIRST','LEVEL','RUN','RISE','COUNT'})
    at,u,n=[np.array(data[k]) for k in ('AT','U','N')]
    def strip(p,z,half,rise=0):
        return [*p,z,*(p-half*n),*(p+half*n),rise,0]
    def row(s,z,rise=0):
        offset,half=(.98,.62) if s<data['STAIR'] else (.81,.55)
        return strip(at+s*u+offset*n,z,half,rise)
    rows=[strip(np.array(foot),13.47,.62)]
    for a,b,z in data['FIRST']:
        rows.append(row(a,z,1))
    rows.append(row(data['FIRST'][-1][1],data['LEVEL'],1))
    for s in (0.,4.,8.,12.,16.,18.15):
        rows.append(row(s,data['LEVEL']))
    for k in range(data['COUNT']):
        rows.append(row(data['STAIR']+k*data['RUN'],data['LEVEL']+(k+1)*data['RISE'],1))
    rows.append(row(23.6,16.22))
    # Approach the existing junction on the east side of the house.
    for x,y,z in [(319.42,166.6,16.22),(319.65,169.42,16.25)]:
        rows.append([x,y,z,x-.55,y,x+.55,y,0,1])
    nodes=[g.node(p[:2],p[2])[0] for p in (rows[0],rows[-1])]
    g.edges.append(dict(id='upper-lane',nodes=nodes,kind='계단',layer=0,
                        source='upper_lane.py + w307858902',steps=sum(r[7] for r in rows),
                        estimated=True,rows=rows))

def shade_fork(g):
    """Join the two surveyed flights to the sloping lane, preserving outer nodes."""
    f=read(ROOT/'game/world/districts/west/ShadeFork.json')
    edges={e['id']:e for e in g.edges}
    before=edges['road27:0']
    after=edges['road30']
    start=before['rows'][-1][:3]
    end=after['rows'][0][:3]
    assert before['nodes'][0]==after['nodes'][1]
    g.edges.remove(before)
    g.edges.remove(after)
    axis=np.array(f['low']['axis'])
    half=f['low']['half']
    branch=np.array(f['wood']['foot'])
    k=int(np.argmin(abs(axis[:,1]-branch[1])))
    # Relocate the sole internal split to the mouth of the wooded stair.
    old=g.nodes.pop(tuple(before['rows'][0][:2]))
    g.nodes[tuple(np.round(axis[k,:2],3))]=[old[0],round(axis[k,2],3)]
    def add(name,pts,widths,kind,estimated=False):
        pts=np.asarray(pts)
        tangent=np.gradient(pts[:,:2],axis=0)
        side=np.column_stack((-tangent[:,1],tangent[:,0]))
        side/=np.linalg.norm(side,axis=1)[:,None]
        side*=np.broadcast_to(widths,(len(pts),))[:,None]
        rows=[]
        for i,(p,v) in enumerate(zip(pts,side)):
            rise=int(kind=='계단' and i>0 and p[2]!=pts[i-1,2])
            rows.append([*p,*(p[:2]+v),*(p[:2]-v),rise,int(estimated)])
        nodes=[g.node(r[:2],r[2])[0] for r in (rows[0],rows[-1])]
        g.edges.append(dict(id='shade-'+name,nodes=nodes,kind=kind,layer=0,
                            source='ShadeFork.json',steps=sum(p[7] for p in rows),
                            estimated=estimated,rows=rows))
    def flight(name):
        row=f[name]
        a,b=np.array(row['foot']),np.array(row['top'])
        n=row['count']
        pts=np.linspace(a,b,n+2)
        pts[1:-1,2]=np.linspace(a[2],b[2],n+1)[1:]
        add(name,pts,row['half'],'계단')
    add('low',[start,*axis[6:k+1]],[.8,*half[6:k+1]],'비탈',True)
    add('middle',axis[k:],half[k:],'비탈')
    # Fan out from inside the lane to the surveyed apron boundary.
    # A full-width rectangle here would project above the downhill side.
    lip=np.array(f['apron'])
    low=g.edges[-2]['rows']
    middle=g.edges[-1]['rows']
    start=low[-1]
    l,r=middle[2],low[-2]
    add('apron',[axis[k],[*start[5:7],start[2]],branch],[.01,.82,.85],'골목',True)
    apron=g.edges[-1]
    apron['rows'][1][3:7]=[*l[5:7],*r[5:7]]
    apron['rows'][-1][3:7]=[*lip[2],*lip[3]]
    # The diagonal joint inherits the lane's crossfall at each corner.
    apron['shared_start']=True
    apron['side_heights']=[[start[2]]*2,[l[2],r[2]],[branch[2]]*2]
    flight('wood')
    cap=np.array(f['top'])
    outer=np.mean(cap[1:3],axis=0)
    add('landing',[f['wood']['top'],[*outer,f['wood']['top'][2]]],.86,'골목')
    flight('steps')
    add('high',[*f['high']['axis'],end],[*f['high']['half'],1.38],'비탈',True)

def lookout(g):
    """Keep the uneven stone nosings and the flat turning space before LN053."""
    data=constants('lookout_bend',{'LANE','FOOT'})
    edges={}
    for e in g.edges:edges.setdefault(e["id"],e)
    stair,descent=edges['N142'],edges['LN053']
    from field import bend_rows,replace
    replace(stair,bend_rows(stair['rows'][0]),'N142 h000/h315 / lookout_bend')
    slope=[stair['rows'][-1].copy(),
           [151.14,154.66,data['FOOT'],150.42,154.89,151.93,154.39,0,1]]
    for a,b,c,d,z in data['LANE'][:-1]:
        slope.append([round((a+c)/2,3),round((b+d)/2,3),z,a,b,c,d,0,1])
    # Split the last cross section at the survey boundary, retaining the common node.
    slope.append([151.11,160,34.44,150.49,160.27,151.73,159.73,0,1])
    descent.update(rows=slope)
    descent.update(source='lookout_bend.LANE (main, estimated)',estimated=True)

def shrine_routes(g):
    # The east gate faces diagonally out of the precinct. The apparent short
    # connection across the north wall is between two different elevations.
    edges={e['id']:e for e in g.edges}
    g.edges.remove(next(e for e in g.edges if e['source']=='snap:w680495615-0'))
    a=edges['w680495614-0']['rows'][0]
    b=edges['LN054']['rows'][0]
    exit=constants('shrine_yard',{'EXIT','DOWN','LEFT','EXIT_TOP','EXIT_LOW','EXIT_COUNT','EXIT_RUN','EXIT_AT'})
    start=exit['EXIT']
    g.add('yard-apron',[a[:2],start],1.6,'골목','shrine_yard.EXIT')
    rows=[]
    count=exit['EXIT_COUNT']
    for k in range(count+1):
        d=exit['EXIT_AT']+(k-1)*exit['EXIT_RUN'] if k else 0
        p=start+np.array(exit['DOWN'])*d
        n=np.array(exit['LEFT'])
        z=exit['EXIT_TOP']+(exit['EXIT_LOW']-exit['EXIT_TOP'])*k/count
        rows.append([*p,round(z,4),*(p+n*1.12),*(p-n*.98),int(k>0),1])
    rows.append([*b[:3],306.15,224.86,308.1,224.51,0,1])
    g.edges.append(dict(id='east-door',nodes=[g.node(start,exit['EXIT_TOP'])[0],edges['LN054']['nodes'][0]],
                        kind='계단',steps=count,layer=0,estimated=True,source='shrine_yard.EXIT',rows=rows))
    way=constants('shrine_fork',{'WAY'})['WAY']
    e=edges['LN126']
    rows=[e['rows'][0]]
    for p,q,z in way:
        rows.append([*((np.array(p)+q)/2),z,*p,*q,0,1])
    rows.append(e['rows'][-1])
    e.update(rows=rows,kind='비탈',source='shrine_fork.WAY',estimated=True,steps=0)

def summit_turn(g):
    # Main hill.py and summit.FORK_TREAD turn the last two diagonal nosings
    # east before climbing north. Keep the node on the shared lower landing.
    stair=next(e for e in g.edges if e['id']=='LN013')
    rows=stair['rows']
    x,h=constants('summit',{'FORK_TREAD'})['FORK_TREAD']
    # End the angled treads before the edge of the rectangular landing.
    k=next(i for i,r in enumerate(rows) if r[0]>82)
    for r in rows[k-2:k]:
        if r[5]>x-.03:r[5]=x-.03
    rows[k:]=[[x,125.80,h,x,126.47,x,125.13,1,1],
              [82.96,125.80,47.075,82.96,126.47,82.96,125.13,1,1],
              [83.50,125.80,rows[-1][2],83.50,126.47,83.50,125.13,1,1],
              [83.90,126.42,rows[-1][2],83.90,126.53,83.90,125.13,0,1]]
    stair.update(steps=sum(r[7] for r in rows),estimated=True)


def below_lookout(g):
    """Carry the N142 descent over the pilot cut and restore LN053 courses."""
    from field import section,replace
    from shapely import Point
    edges={e['id']:e for e in g.edges}
    if 'LN053-outer' not in edges:return
    edge=edges['LN053-outer']
    end=next(e for e in g.edges if e['nodes'][0]==edge['nodes'][1] and e['id'].startswith('join'))
    lane=next(l for l in world['lanes'] if l['id']=='LN053')
    path=LineString(np.array(lane['pts'])[:,:2])
    data=constants('lookout_bend',{'LANE','JOIN','JOIN_LEVEL','KEPT'})
    a,b,c,d,z=data['LANE'][-1]
    rows=[edges['LN053']['rows'][-1].copy(),section((a,b),(c,d),z)]
    join=data['JOIN']
    p,q=(np.array(path.interpolate(join+t).coords[0]) for t in (-.30,.30))
    v=(q-p)/np.linalg.norm(q-p)
    left=np.array([-v[1],v[0]])
    # Enter along the house wall, finish parallel to the first oblique
    # tread. Interpolate the two shoulders separately, retaining the cuts.
    last=section((p+q)/2+.72*left,(p+q)/2-.68*left,data['JOIN_LEVEL'])
    foot=np.array(rows[-1][3:7])
    finish=np.array(last[3:7])
    u=foot-np.array(rows[-2][3:7])
    v=np.tile(v,2)
    for t in np.arange(1,8)/8:
        ab=(1-t)**3*foot+3*t*(1-t)**2*(foot+1.38*u)+3*t*t*(1-t)*(finish-.82*v)+t**3*finish
        rows.append(section(ab[:2],ab[2:],z+t*(data['JOIN_LEVEL']-z)))
    rows.append(last)
    # Match the oblique nosings of lookout_bend.link. For the remainder,
    # resample the paired GSI margins at the actual lane_net stations.
    rows.extend([section((151.627,164.567),(152.75,163.72),33.388,1),
                 section((151.892,164.848),(153.00,163.98),33.219,1),
                 section((152.221,165.197),(153.348,164.168),33.05,1)])
    r=np.array(edge['rows'])
    station=np.array([path.project(Point(x,y)) for x,y in r[:,:2]])
    def cut(t,h,step=0):
        ab=[np.interp(t,station,col) for col in r[:,3:7].T]
        rows.append(section(ab[:2],ab[2:],h,step,path.interpolate(t).coords[0]))
    upper,_,middle,_,foot=lane['segs']
    assert upper['edges_t'][data['KEPT']]==join
    for t,h in zip(upper['edges_t'][-2:],[32.88,32.71],strict=True):cut(t,h,1)
    # The intermediate drain and shallow sag follow main's walking grid.
    for t,h in [(9.58,32.61),(10.8,32.39),(12.3,32.20),(13.8,32.09),(14.62,31.99),(15.13,31.87)]:
        cut(t,h)
    for t,h in zip(middle['edges_t'][1:],np.linspace(*middle['z'],middle['steps']+1)[1:],strict=True):
        cut(t,h,1)
    for t,h in [(18.7,30.57),(20.3,30.51),(22.3,30.50),(24.8,30.45),(26.3,30.46),
                (28.3,30.58),(29.3,30.63),(29.8,30.64),(30.3,30.65),(30.8,30.64),
                (31.8,30.59),(32.3,30.52),(32.8,30.40)]:
        cut(t,h)
    # The sixth drop is already the first step of the N098 side flight.
    # Taper into its 1.10 m cut without changing the shared landing level.
    for i,(t,h) in enumerate(zip(foot['edges_t'][:-1],[30.26,30.09,29.92,29.76,29.59,29.435],strict=True)):
        x,y=path.interpolate(t).coords[0]
        left=(x-.12,183.112) if i==0 else (x-.09,183.2)
        right=(x+.10,181.56) if i==0 else (x+.07,2*y-183.2)
        rows.append(section(left,right,h,int(i>0),(x,y)))
    rows.append(end['rows'][0].copy())
    replace(edge,rows,'LN053 lane_net edges_t + lookout_bend / cf7d39a4 walk grid / GSI 2221')


def north_through(g):
    """Road 16 reached south of the landing, making a 1.8 m return lap."""
    from field import section
    from arcade_end import reverse
    edges={e['id']:e for e in g.edges}
    landing,road=edges['north-landing'],edges['road16:2']
    link=edges['north-exit']
    assert link['nodes']==[landing['nodes'][1],road['nodes'][1]]
    g.edges.remove(link)
    g.omit.append(['road16','북 187.6~189.4의 중복 바닥을 NorthSteps 층계참으로 통합'])
    # Keep every original NorthSteps cut. The east boundary narrows more
    # quickly than the west as it joins the narrower GSI 2221 shoulders.
    # Interpolate only between the recorded sections. The west wall
    # flares out just before y=187.4, then runs straight to the exit.
    from scipy.interpolate import PchipInterpolator
    anchors=np.array(landing['rows'])
    survey=PchipInterpolator(anchors[:,1],anchors[:,2:7])
    smooth=[landing['rows'][0]]
    for a,b in zip(landing['rows'],landing['rows'][1:]):
        for y in np.linspace(a[1],b[1],6)[1:-1]:
            z,lx,ly,rx,ry=survey(y)
            smooth.append(section((lx,ly),(rx,ry),z))
        smooth.append(b)
    landing.update(rows=smooth,estimated=True,source='field: NorthSteps.json + interpolated margins')
    left=landing['rows'][-1]
    rows=[left.copy(),section((240.72,189.77),(243.21,189.89),22.904),
          section((240.63,190.09),(242.89,190.27),22.891),
          section((240.45,190.59),(242.45,190.79),22.872),
          section((240.27,191.04),(242.10,191.38),22.854)]
    assert not road['steps']
    rows.extend(reverse(r) for r in reversed(road['rows']) if r[1]>191.65)
    road.update(nodes=[landing['nodes'][1],road['nodes'][0]],rows=rows,estimated=True,
                source='field: NorthSteps 189.4 / GSI 2221 + DEM1, taper estimated')


def shade_lip(edges):
    """Match the N275 stair apron to each vertex of the rising outer curb."""
    by={e['id']:e for e in edges}
    low,mid,apron,wood,cap=[by['shade-'+k] for k in ('low','middle','apron','wood','landing')]
    mid['rows'][0][3:7]=low['rows'][-1][3:7]
    foot=wood['rows'][0]
    # Clear the uphill curb beside the first tread and meet the upper flight.
    foot[4]=82.90
    mid['rows'][-1][3:7]=by['shade-steps']['rows'][0][3:7]
    mid['flush_end']=by['shade-steps']['flush_start']=True
    rim=[[*p[5:7],p[2]] for p in [low['rows'][-2],*mid['rows'][:3]]]
    rim.extend([ [*foot[3:5],foot[2]], [*foot[5:7],foot[2]] ])
    apron['rows'][1][3:7]=rim[3][:2]+rim[0][:2]
    apron['rows'][-1][3:7]=foot[3:7]
    apron.update(paving=rim,paving_center=[17.15,81.89,21.115],paving_sides=[3,5],
                 on_paving=apron['id'],source='ShadeFork.json / N275 h045 h090 sloping lip')
    apron['side_heights'][1]=[rim[3][2],rim[0][2]]
    apron.pop('fan_adjusted',None)
    cap['rows'][0][3:7]=wood['rows'][-1][3:7]
    # N275 h090 -25: visible nosings near the right rail. Fit distances
    # relative to the first and seventh levels, keeping the recorded run.
    rows=wood['rows']
    slope=np.tan(np.arctan((320-np.array([464,412,369,330,299,272,248]))/320)-np.radians(25))
    run=np.linalg.norm(np.array([p[:2] for p in rows[1:8]])-rows[1][:2],axis=1)
    near=(rows[7][2]-rows[1][2]-run[-1]*slope[-1])/(slope[-1]-slope[0])
    levels=rows[1][2]+(near+run)*slope-near*slope[0]
    for p,h in zip(rows[2:7],levels[1:-1]):
        p[2]=round(float(h),4)
    for p in rows:p[8]=1
    wood.update(estimated=True,source='ShadeFork.json / N275 h090 lower 7 relative levels, upper estimated')
    for a,b in ((low,mid),(apron,wood),(wood,cap)):
        a['flush_end']=b['flush_start']=True
