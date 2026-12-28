"""N114: the narrow southern ascent meets a through lane below the lamp."""
from east_switchback import relocate
from field import section as s
from arcade_end import junction
from east_passage import cap
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if not all(k in by for k in ('LN047','LN087:0','LN138')):return
    stair,east,west=[by[k] for k in ('LN047','LN087:0','LN138')]
    center=nodes[stair['nodes'][1]]
    src='N114 h045/135/270 + N112 h180 + GSI 2221 / landing and rise estimated'
    ring=[[98.42,170.81],[99.32,169.15],[99.10,168.93],
          [99.00,168.64],[97.76,168.63],[97.26,168.77],
          [97.20,170.52],[97.76,170.59]]
    arm=junction(g,center,ring,src,[0,3,5])
    # Follow the tree side of the east descent before it straightens.
    tail=[s([98.79,171.05],[99.61,169.43],63.897),
          s([99.18,171.31],[99.94,169.69],63.878),
          s([99.64,171.56],[100.32,169.91],63.847),
          s([100.16,171.79],[100.73,170.08],63.823),
          s([100.65,171.99],[101.17,170.24],63.796)]
    # N112 h180 and h135: short noses under the lamp, three long
    # treads by the drain, then the landing above the lower five.
    # Heights between the fixed landing and the bend are estimates.
    flight=[
        s([100.91,172.09],[101.46,170.34],63.665,1),
        s([101.19,172.18],[101.74,170.43],63.534,1),
        s([101.51,172.26],[102.02,170.53],63.401,1),
        s([101.80,172.34],[102.31,170.61],63.270,1),
        s([102.11,172.40],[102.62,170.69],63.133,1),
        s([102.43,172.48],[102.94,170.74],62.992,1),
        s([102.73,172.56],[103.27,170.82],62.816,1),
        s([103.05,172.68],[103.59,170.90],62.620,1),
        s([103.40,172.80],[103.99,171.02],62.405,1),
        s([103.91,172.99],[104.56,171.18],62.123,1),
        s([104.53,173.16],[105.11,171.36],61.831,1),
        s([105.17,173.36],[105.71,171.57],61.54,1)]
    # Rail and drain diverge near the landing. The lower five end
    # at different angles in h135 and h180, with no bypass strip.
    lower=[
        s([106.26,173.78],[106.70,171.75],61.245,1),
        s([106.51,173.86],[106.99,171.77],61.03,1),
        s([106.74,173.93],[107.26,171.83],60.84,1),
        s([106.98,173.98],[107.49,171.97],60.65,1),
        s([107.15,174.02],[107.73,172.05],60.47,1)]
    arm(east,0,tail+flight+lower+east['rows'][-3:],east['nodes'][1])
    east['steps']=sum(r[7] for r in east['rows'])
    # N112 h180/h135: the bypass broadens at the tree, contracts
    # at the crosswise lip, then meets the landing beside the drain.
    east['paved_strip']=dict(first=2+len(tail),last=1+len(tail)+len(flight),
        side='left',fractions=[.38,.39,.40,.425,.46,.49,.52,.555,.40,.52,.55,.49,.405])
    # Keep the high landing almost level. The long treads take some
    # of the fall themselves, independently of their vertical faces.
    east['riser_m']=[0]*7+[.131,.131,.133,.131,.137,.141,.147,.155,
        .166,.158,.162,.165,.17,.17,.17,.17,.17]+[0]*3
    arm(west,5,west['rows'][1:],west['nodes'][1])
    for k in ('first','last'):west['paved_strip'][k]+=1
    # Last two noses turn slightly away from the drop. Leave the
    # horizontal top tread clear of the east arm on its short side.
    rows=stair['rows'][:103]+[
        s([97.70,167.18],[99.01,167.23],63.595,1),
        s([97.72,167.69],[98.98,167.77],63.758,1),
        s([97.75,168.30],[98.97,168.30],63.918,1)]
    # N114: the actual flight follows the bend between both banks.
    # The old guide hugged the west edge until the last three steps.
    for row in rows:
        if row[1]>158.55:
            row[:2]=[round((row[j]+row[j+2])/2,3) for j in (3,4)]
    cap(nodes,stair,ring,3,rows)

    # N185: inset the last west riser before the pole so both the
    # level passage and the flared bottom of the stair have a landing.
    left,right=by['LN013'],by['LN092-outer']
    j=stair['nodes'][0]
    relocate(g,nodes,j,[83.88,125.98,47.211])
    base=[[83.13,126.56],[84.65,126.53],[84.84,126.46],
          [84.48,125.06],[84.19,125.10],[83.82,125.08],[83.53,125.04],
          [83.22,125.13],[83.22,126.47]]
    arm=junction(g,nodes[j],base,'N185 h000/090/180 + DEM1 / pole apron estimated',[0,2,7])
    arm(stair,0,stair['rows'][1:],stair['nodes'][1])
    set_rows(stair,stair['rows'],'N185 h000/090/180/315 + world_v11 / hidden widths estimated / DEM1 + '+src)
    cap(nodes,left,base,7,left['rows'][:-4]+[
        s([82.40,126.46],[82.48,125.09],46.91,1),
        s([82.73,126.47],[82.81,125.12],47.075,1),
        s([83.03,126.47],[83.06,125.13],47.211,1),
        s([83.13,126.47],[83.15,125.13],47.211)])
    cap(nodes,right,base,2,right['rows'][:-3])
    # N185 h090/h135: the block wall bends before the hedge. The
    # 2221 fork extends into the hedge on the house side.
    from scipy.interpolate import PchipInterpolator
    from east_elbows import follow_bend
    rows=right['rows']
    assert rows[-2][3:5]==[84.48,125.06]
    ends=PchipInterpolator([57,60,63,66,69,72,75,77],
        [rows[57][3:7],[86.795,123.39,88.00,124.33],
         [85.96,124.19,86.85,125.29],[85.52,124.47,86.23,125.58],
         [85.24,124.59,85.88,125.75],[84.97,124.78,85.55,125.98],
         [84.68,124.98,85.15,126.27],rows[-2][3:7]])
    for i in range(58,77):
        x,y,u,v=ends(i)
        rows[i]=s([x,y],[u,v],rows[i][2])
    follow_bend(rows[70:])
    right['source']+=' / N185 090+135 wall; hedge estimated'
    for e in (left,right):
        set_rows(e,e['rows'],e['source'].removeprefix('field: ')+' + N185 / apron estimated')


def gate(g,nodes):
    """N197 glass blocks, N191 red sheet corner and the run up to N185."""
    by={e['id']:e for e in g.edges}
    if 'LN011:ridge' not in by:return
    climb,down,west=[by[k] for k in ('LN013','LN011:ridge','LN012')]
    src='N197 h000/045 + N191 h315 + N185 h180 / lips and landing estimated'
    ring=[[78.19,122.92],[78.87,121.85],[78.64,121.75],
          [78.52,121.60],[77.34,121.69],[77.18,121.73],
          [77.06,121.80],[77.67,123.20],[77.88,123.09]]
    arm=junction(g,nodes[climb['nodes'][0]],ring,src,[0,3,6])
    # The roof side of the west approach swings out first. Keep the
    # widening towards the old GSI edge instead of a notch at the corner.
    tail=[s([76.80,121.77],[77.49,123.40],44.64),
          s([76.50,121.74],[77.27,123.58],44.61),
          s([76.22,121.78],[77.09,123.73],44.58),
          s([75.91,121.85],[76.82,123.92],44.54),
          s([75.47,122.00],[76.40,124.16],44.48)]
    arm(west,6,tail+west['rows'][12:],west['nodes'][1])
    set_rows(west,west['rows'],'N191 h180 / summit.LOWER + GSI 2221 / inside bend estimated')
    # From the gate the pavement descends past the glass blocks before
    # reaching the stairs below. Keep the reverse view open at the bend.
    tail=[s([78.56,121.36],[77.39,121.32],44.62),
          s([78.60,120.98],[77.39,121.02],44.53),
          s([78.62,120.54],[77.36,120.68],44.45),
          s([78.58,120.03],[77.31,120.31],44.34),
          s([78.48,119.53],[77.21,119.86],44.25),
          s([78.34,119.10],[77.08,119.51],44.10),
          s([78.21,118.71],[76.93,119.18],43.94,1),
          s([78.08,118.35],[76.76,118.85],43.78,1),
          s([77.96,117.98],[76.60,118.54],43.62,1),
          s([77.82,117.59],[76.42,118.25],43.46,1),
          s([77.64,117.17],[76.23,117.96],43.30,1)]
    # The lane_net centre runs west of both midpoint traces, then
    # doubles back at the ridge link. Follow the actual stair centre.
    for row in down['rows'][17:-4]:
        tail.append(s(row[3:5],row[5:7],row[2],row[7]))
    arm(down,3,tail+down['rows'][-4:],down['nodes'][1])
    set_rows(down,down['rows'],'N191 h090 + N197 h225 / lane_net + ridge_link / glass wall end estimated')
    # Five compact noses alongside the drain, then two longer inclined
    # pads, with a diagonal break under the sheet wall. The last three
    # risers and the junction at the pole retain the N185 alignment.
    # N197 h000 and h045: the gate side projects farther along the
    # stair than the pipe side. The skew eases before the first pad.
    tail=[s([78.50,122.97],[79.46,122.36],44.84,1),
          s([78.63,123.14],[79.57,122.51],44.99,1),
          s([78.77,123.32],[79.68,122.65],45.15,1),
          s([78.94,123.51],[79.80,122.78],45.30,1),
          s([79.15,123.68],[79.94,122.90],45.46,1),
          s([79.36,123.79],[80.15,123.01],45.51),
          s([79.55,123.99],[80.38,123.08],45.61),
          # At N191 h315 the narrow paving runs from the sheet drain
          # to the block wall. The riser by the wall is farther away.
          s([79.81,124.17],[80.70,123.42],45.77,1),
          s([80.04,124.40],[80.88,123.68],45.87),
          s([80.28,124.62],[81.12,123.93],46.00),
          s([80.47,124.82],[81.35,124.16],46.12),
          s([80.60,125.04],[81.64,124.38],46.30,1),
          s([80.81,125.31],[81.79,124.54],46.45,1),
          s([81.04,125.64],[81.96,124.67],46.60,1),
          s([81.47,126.05],[82.20,124.85],46.75,1),
          s([82.06,126.36],[82.47,124.99],46.91,1),
          s([82.62,126.45],[82.81,125.10],47.075,1)]
    arm(climb,0,tail+climb['rows'][20:],climb['nodes'][1])
    climb.pop('fan_adjusted',None)
    set_rows(climb,climb['rows'],src+' / summit.FORK_TREAD')
