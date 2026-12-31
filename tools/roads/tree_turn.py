"""Two staggered approaches and the return below N027. No close panorama."""
from arcade_end import junction,reverse
from field import section


def connect(g):
    by={e['id']:e for e in g.edges}
    west,way,up,flight,spur,high=[by[k] for k in (
        'road15:3','road16:0','LN113','LN032','LN104','LN140')]
    src='descent.bend / main walk grid + GSI 2221, landing margins estimated'
    def add(key):
        e=dict(id=key,kind='계단',layer=0,steps=0)
        g.edges.append(e)
        return e
    def pin(r):
        return g.node(r[:2],r[2])[0]
    def north(a,b,y,z,k=0):
        return section((a,y),(b,y),z,k)
    def across(x,z,k=0):
        return section((x,234.67),(x,236.11),z,k)
    # GSI 2221 and the ground mesh continue down to the shrine
    # without the regular steps inferred from the DEM on road16.
    foot=junction(g,[218.57,232.84,26.51],[
        [217.76,233.50],[219.13,233.50],[219.95,233.50],
        [220.13,232.69],[218.54,231.45],[217.32,231.55],[217.32,233.64]],
        src,[0,1,3,5])
    outgoing=[reverse(r) for r in west['rows'] if r[0]<216.91][::-1]
    # Spread the level landing correction over the walk-grid profile,
    # including the transition back to the untouched west alignment.
    outgoing[0]=section((216.96,231.46),(216.38,233.77),26.61)
    for r,z in zip(outgoing,[26.61,26.67,26.72,26.77,26.82,26.86,26.91,
                              26.94,26.97,27.,27.02,27.04,27.05,27.05,27.04]):
        r[2]=z
    foot(west,5,outgoing,west['nodes'][0])
    # Keep the remote end of road16 aligned with its neighbour. At
    # the foot the two sides narrow independently around the bend.
    drop=[26.33,26.11,25.89,25.67,25.45,25.24,25.03,24.84,24.65,24.49,
          24.36,24.26,24.16,24.08,23.99,23.87,23.76,23.67,23.55,23.40]
    descent=way['rows'][2:]
    assert len(descent)==len(drop)+1
    for r,z in zip(descent,drop):r[2],r[7]=z,0
    descent[0]=section((220.54,232.37),(219.42,231.25),drop[0])
    descent[-1][7]=0
    way.update(steps=0,kind='비탈')
    foot(way,3,descent,way['nodes'][1])

    # Match actual landing boundaries, splitting opposing arms on a
    # tread instead of placing two conflicting heights at one vertex.
    mid=junction(g,[218.44,235.38,27.36],[
        [217.76,234.67],[217.76,236.11],[219.13,236.11],[219.13,234.85],[219.13,234.67]],
        src,[0,2,4])
    tee=north(217.76,219.13,233.985,26.85)
    foot(up,0,[north(217.76,219.13,233.62,26.68,1),
               north(217.76,219.13,233.885,26.85,1),tee],pin(tee))
    def south(y,z):
        return section((219.13,y),(217.76,y),z,1)
    mid(add('tree:lower'),4,[south(234.63,27.19),south(234.405,27.02),
        south(234.15,26.85),reverse(tee)],pin(tee))
    east=north(219.13,219.95,234.13,26.76)
    foot(add('tree:side'),1,[north(219.13,219.95,233.69,26.58,1),
        north(219.13,219.95,233.99,26.76,1),east],pin(east))
    # Short steps on the east approach meet a small, separate landing.
    # Its southwest corner fits beside the bottom of the wider flight.
    corner=junction(g,[219.69,235.04,27.04],[
        [219.45,234.85],[219.45,236.11],[219.95,236.11],
        [219.95,234.67],[219.13,234.67],[219.13,234.85]],src,[0,3])
    lip=section((219.29,236.11),(219.29,234.85),27.18)
    mid(add('tree:east'),2,[section((219.18,236.11),(219.18,234.85),27.18,1),
                           lip],pin(lip))
    corner(add('tree:step'),0,[section((219.40,234.85),(219.40,236.11),27.18,1),
                               reverse(lip)],pin(lip))
    corner(add('tree:side-top'),3,[section((219.95,234.59),(219.13,234.59),26.95,1),
        section((219.95,234.29),(219.13,234.29),26.76,1),reverse(east)],pin(east))

    turn=junction(g,[216.09,235.31,28.04],[
        [215.31,236.11],[216.86,236.11],[216.86,234.67],[215.31,234.21]],src,[0,1])
    cross=across(217.31,27.70)
    mid(add('tree:west'),0,[across(217.70,27.53,1),across(217.46,27.70,1),cross],pin(cross))
    turn(add('LN125'),1,[section((216.95,236.11),(216.95,234.67),27.87,1),
        section((217.16,236.11),(217.16,234.67),27.70,1),reverse(cross)],pin(cross))
    g.omit[:]=[r for r in g.omit if r[0]!='LN125']
    # Six visible height transitions in walk.bin. The seventh
    # inferred drop in lane_net would cut through the 28.04 m landing.
    # 2221 turns at the head of the incline. Use its east bank from
    # the third tread; allow space for the lower transverse steps.
    def east_edge(y):
        return (215.84+(241.70-y)*4.03/7.81,y)
    join=section((214.405,239.86),east_edge(240.55),29.08)
    climb=add('tree:climb')
    turn(climb,0,[
        section((215.30,236.37),(217.40,237.12),28.19,1),
        section((215.16,236.92),(217.61,237.81),28.34,1),
        section((215.03,237.46),east_edge(238.29),28.49,1),
        section((214.90,237.98),east_edge(238.77),28.64,1),
        section((214.77,238.48),east_edge(239.22),28.79,1),
        section((214.65,238.98),east_edge(239.68),28.94,1),
        section((214.50,239.49),east_edge(240.20),28.98),join],pin(join))

    from east_elbows import follow_bend
    follow_bend(climb["rows"][:8])
    upper=junction(g,flight['rows'][0][:3],[
        [213.45,245.75],[215.56,246.55],[216.02,246.36],[216.35,245.24],
        [216.20,245.17],[213.55,245.17]],src)
    upper(high,0,high['rows'][1:],high['nodes'][1])
    upper(spur,2,[r for r in spur['rows'] if r[0]>216.5],spur['nodes'][1])
    upper(flight,4,[section((216.06,244.13),(213.59,244.12),30.08),
        section((215.86,243.12),(213.76,243.12),29.80),
        section((215.82,242.30),(213.93,242.22),29.58),
        section((215.84,241.70),(214.01,241.30),29.41),
        section(east_edge(241.36),(214.17,240.75),29.31),
        section(east_edge(240.96),(214.29,240.29),29.19),
        reverse(join)],pin(join))
    flight['kind']='비탈'
    for e in g.edges:
        if e.get('source')=='field: '+src:
            e['steps']=sum(int(r[7]) for r in e['rows'])


def east_bank(g):
    """West of B2085. Rise concentrated at the bank, not across the yard."""
    from field import section,replace
    by={e['id']:e for e in g.edges}
    if 'join72' not in by:return
    north,south,path=[by[k] for k in ('road16:0','road16:1','side3')]
    g.edges.remove(by['join72'])
    g.omit.append(['join72','학교 동쪽 길 가장자리에서 바로 오르는 side3에 포함'])
    seam=north['rows'][-1]
    z=seam[2]
    lip=section((234.38,213.31),(233.10,212.78),z)
    seam[3:7]=[234.77,212.44,233.46,211.94]
    north['rows'].insert(-1,lip)
    south['rows'][:2]=[seam]
    south.update(keep_sections=True,source='field: road16 GSI 2221 / side3 shared mouth')
    # The grid reads 24.70 near x=235.75 and 25.30 by x=239.
    # Avoid copying the steepest DEM gradient directly onto the treads.
    rows=[section((233.99,212.85),(234.25,212.27),z),
          section(lip[3:5],seam[3:5],z)]
    for i,(x,y,dx,dy) in enumerate([
        (234.80,212.98,.20,.43),(235.02,213.08,.20,.43),
        (235.24,213.18,.20,.43),(235.46,213.28,.19,.43),
        (235.68,213.38,.18,.43),(235.91,213.47,.16,.44),
        (236.15,213.55,.14,.45),(236.41,213.62,.11,.45),
        (236.69,213.68,.08,.46),(237,213.72,.04,.46),
        (237.36,213.74,.02,.46),(237.79,213.75,0,.46)],1):
        rows.append(section((x-dx,y+dy),(x+dx,y-dy),z+(25.26-z)*i/12,1))
    for x,y,h,dx,dy in [
        (238.95,213.75,25.30,0,.46),(240.47,213.75,25.34,0,.46),
        (241.08,213.79,25.36,.09,.45),(241.60,213.93,25.39,.21,.42),
        (242.04,214.22,25.42,.31,.34),(243.49,215.66,25.50,.32,.33),
        (243.94,216.01,25.53,.22,.41),(244.47,216.20,25.54,.10,.45),
        (245.08,216.25,25.55,0,.46),(246.5,216.25,25.54,0,.45),
        (248.3,216.25,25.49,0,.45),(250,216.25,25.48,0,.45)]:
        rows.append(section((x-dx,y+dy),(x+dx,y-dy),h))
    path.update(nodes=[north['nodes'][1],path['nodes'][1]],shared_start=True,keep_sections=True)
    replace(path,rows+[path['rows'][-1]],'B2085 L2 side path / DEM1 and main walk grid, bank steps estimated')
