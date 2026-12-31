"""LN121/135/141: roof junction, upper house stair and its doorstep."""
import numpy as np
from shapely.geometry import LineString, Point
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section
from locked import constants
from survey import world
from west_turn import set_rows


def doorstep(g,nodes,edge):
    # HydrangeaHouse.BASE and local frame. Stop outside the entrance.
    outward=np.array([-.801,-.598])
    outward/=np.linalg.norm(outward)
    side=outward[::-1]*[-1,1]
    rows=[]
    for run,width,h,k in [(.65,.40,45.167,0),(1.44,.43,45.167,0),
                          (1.90,.48,45.167,0),(2.11,.46,45.167,0),
                          (2.38,.39,44.974,1),(2.65,.39,44.78,1),
                          (2.92,.39,44.587,1),(3.17,.39,44.587,0)]:
        p=[184.08,264.02]+run*outward
        # B1973 projects into the western edge of the top landing.
        inset=np.interp(run,[.65,1.44,1.90,2.11,2.38],[.37,.27,.20,.23,.38])
        rows.append(section(p+side*width,p-side*inset,h,k,center=p))
    relocate(g,nodes,edge['nodes'][0],rows[0][:3])
    rows.append(section([181.70,261.74],[181.01,262.25],44.587))
    rows.append(section([181.65,261.63],[180.77,261.94],44.587))
    rows.append(section([181.63,261.55],[180.66,261.73],44.58))
    rows.append(section([181.62,261.48],[180.65,261.46],44.57))

    # Recover the 39 original station intervals, including the two long
    # treads. Preserve the GSI margin on each side of the roof corner.
    lane=next(l for l in world['lanes'] if l['id']=='LN135')
    axis=LineString(lane['pts'])
    survey=np.array(edge['rows'])
    along=[axis.project(Point(p[:2])) for p in survey]
    assert min(np.diff(along))>0
    run=lane['segs'][0]
    for i,t in enumerate(run['edges_t'][1:],1):
        a,b=np.array([np.interp(t,along,survey[:,j]) for j in range(3,7)]).reshape(2,2)
        rows.append(section(a,b,44.57-i*6.54/39,1))
    return rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'LN135' not in by:return
    school,house,lower=[by[k] for k in ('LN121','LN135','LN141')]
    n=lower['nodes'][0]
    ref=constants('ridge_forks',['JUNCTION','DOWN','RIM','TREADS'])
    def xy(d,s):
        return np.round(ref['JUNCTION']+d*np.array(ref['DOWN'])+s*np.array(ref['RIM']),3).tolist()
    # Two perpendicular runs share the diagonal between the corners
    # of successive L-shaped treads. No duplicate surface at the seam.
    ring=[xy(1.96,-.21),xy(1.88,1.42),xy(.82,1.41),xy(.82,-.14),xy(1.57,-.14)]
    relocate(g,nodes,n,[*xy(1.28,.54),36.53])
    arm=junction(g,nodes[n],ring,'ridge_forks.TREADS / roof landing estimated',[0,2,3])
    away=lower['rows'][5:]
    for r in away:
        if r[0]<199.8:
            r[2]=round(float(np.interp(r[0],[194.4,195,196,197,198,199,199.8],
                                      [36.53,36.48,36.51,36.55,36.53,36.46,36.39])),3)
    # Correct the inherited centreline offset beyond the tile cut.
    # Keep the 2221 edges and the level shared mouth intact.
    for r in away[:23]:
        r[:2]=section(r[3:5],r[5:7],r[2])[:2]
    arm(lower,0,away,lower['nodes'][1])
    lower['source']+=' / N027 ridge_lane.WAY'
    a=school['rows'][:8]
    a.extend([section(xy(-3.06,.30),xy(-2.80,1.74),37.14),
              section(xy(-2.28,.13),xy(-2.04,1.59),37.12),
              section(xy(-1.55,-.19),xy(-1.31,1.48),37.10),
              section(xy(-.82,-.72),xy(-.68,1.41),37.095),
              section(xy(-.37,-1.33),xy(-.37,1.41),37.095)])
    b=doorstep(g,nodes,house)
    b.extend([section([189.54,249.52],[188.99,249.06],37.99),
              section([189.94,249.02],[189.39,248.59],37.90),
              section([190.30,248.55],[189.75,248.14],37.74,1),
              section(xy(.77,-3.82),xy(.07,-3.82),37.63),
              section(xy(.82,-3.37),xy(.06,-3.37),37.46,1),
              section(xy(.92,-2.81),xy(.02,-2.81),37.37),
              section(xy(1.08,-2.36),xy(-.06,-2.36),37.21,1),
              section(xy(1.24,-1.96),xy(-.18,-1.96),37.15),
              section(xy(1.38,-1.33),xy(-.37,-1.33),37.095)])
    for (d,t,_),h,w in zip(ref['TREADS'],[36.905,36.715,36.53],[1.46,1.51,1.55],strict=True):
        a.append(section(xy(d,t),xy(d,1.41),h,1))
        b.append(section(xy(w,t),xy(d,t),h,1))
    a.append(section(xy(.73,-.23),xy(.73,1.41),36.53))
    b.append(section(xy(1.56,-.23),xy(.73,-.23),36.53))
    cap(nodes,school,ring,2,a)
    cap(nodes,house,ring,3,b)
    school['kind']='계단'
    school['source']+=' / ridge_forks.TREADS'
    house['source']='GSI 2221 / world_v11 LN135 / HydrangeaHouse / ridge_forks.TREADS estimated'
    house['step_source']='CheckRoute 39 + 3 entry / LN135 lower grade estimated / ridge_forks'
    for edge in (school,house,lower):
        set_rows(edge,edge['rows'],edge['source'].removeprefix('field: '))


def tiled_corner(g,nodes):
    """N027 / N013: drain by the white house, then the long tiled eave."""
    by={e['id']:e for e in g.edges}
    if 'LN075' not in by:return
    west,down,walk,east,rock=[by[k] for k in ('LN141','LN140','LN075','LN082','LN105')]
    n=walk['nodes'][0]
    # N027 h045~180. The white house is west of the narrow descent.
    # Anchor both cameras to the same roof corner and 2221 boundaries.
    relocate(g,nodes,n,[211.30,257.04,34.65])
    pad=[[211.43,258.36],[212.004,257.378],[212.22,256.87],
         [212.27,256.69],[211.35,256.45],[211.08,256.09],
         [210.73,255.67],[210.38,255.21],
         [210.04,256.026],[210.40,256.33],[210.65,256.75],
         [210.854,257.23],[210.888,257.63],[210.83,257.99]]
    arm=junction(g,nodes[n],pad,'N027 h090 h135 h180 / white house and tile corner estimated',[0,3,7])
    west['source']+=' / N027 h135 h180 drain and planter / grade estimated'
    rows=[r for r in west['rows'] if r[0]<202.7]
    for x,y,u,v,h in [
        (202.73,252.27,203.57,251.23,36.015),
        (203.31,252.61,204.11,251.66,35.87),
        (203.94,252.94,204.71,252.04,35.69),
        (204.61,253.21,205.28,252.49,35.50),
        (205.27,253.52,205.93,252.90,35.32),
        (205.94,253.85,206.57,253.23,35.145),
        (206.65,254.22,207.25,253.54,34.975),
        (207.31,254.60,207.85,253.81,34.825),
        (207.98,254.89,208.57,254.06,34.705),
        (208.60,255.16,209.13,254.34,34.605),
        (209.12,255.42,209.65,254.49,34.545),
        (209.58,255.68,210.04,254.89,34.585)]:
        rows.append(section([x,y],[u,v],h))
    cap(nodes,west,pad,7,rows)
    # N027 h090: grooved concrete on the roof side, short pale stone
    # noses by the planter. The upper stretch before the cover is smooth.
    rows=down['rows'][:15]
    for r in rows[2:]:
        r[:2]=np.round((np.array(r[3:5])+r[5:7])*.5,3).tolist()
    for x,y,u,v,h in [
        (211.91,250.49,214.02,251.32,32.69),
        (211.93,250.94,213.88,251.74,32.84),
        (211.98,251.42,213.72,252.15,32.99),
        (212.03,251.94,213.50,252.51,33.14),
        (212.00,252.59,213.29,252.96,33.29),
        (211.91,253.26,213.09,253.52,33.44),
        (211.77,253.99,212.96,254.24,33.60),
        (211.68,254.31,212.89,254.61,33.745),
        (211.60,254.67,212.78,254.99,33.91),
        (211.53,254.98,212.65,255.29,34.06)]:
        rows.append(section([x,y],[u,v],h,1))
    rows.extend([section([211.50,255.41],[212.52,255.74],34.205),
                 section([211.46,255.79],[212.41,256.08],34.37),
                 section([211.42,256.13],[212.33,256.41],34.515)])
    down['paved_strip']=dict(first=2,last=24,side='right',
        fractions=[.64,.64,.64,.64,.64,.64,.64,.64,.64,.64,.64,.64,.64,.64,
                   .65,.67,.69,.70,.71,.713,.706,.714,.71,.724])
    cap(nodes,down,pad,3,rows)
    down['source']+=' / N027 h045 h090 h135 four pale noses / lower count estimated'
    arm(walk,0,[],walk['nodes'][1])
    # The uncovered fan between the two approaches is continuous pavement.
    # Its hub is the exposed planter toe, not the top of the stair.
    walk['apron']=[[210.19,254.55,34.527]]
    walk['apron'].extend(r[5:7]+[r[2]] for r in west['rows'][-4:-2])
    walk['apron'].extend(p+[34.65] for p in pad[7:3:-1])
    walk['apron'].extend(r[3:5]+[r[2]] for r in down['rows'][27:23:-1])
    rock_fan(g,nodes,walk,east,rock)
    for e in (west,down,walk,east,rock):
        set_rows(e,e['rows'],e['source'].removeprefix('field: '))


def rock_fan(g,nodes,walk,east,rock):
    # The grate, the white rail and the corner by the gate occur in
    # both panoramas. Give the stair its own oblique, level entrance.
    base=walk['nodes'][1]
    relocate(g,nodes,base,[215.712,259.786,34.55])
    pad=[[214.842,259.736],[216.247,260.762],[216.639,259.816],[215.174,258.98]]
    source='N013 / N027 grate, roof and stone stair; scale and hidden corners estimated'
    join=junction(g,nodes[base],pad,source,[0,1,3])
    walk['source']+=' / '+source
    # Retain the roof landing. Narrow the exposed pavement at the post.
    cap(nodes,walk,pad,3,walk['rows'][:2]+[
        section([211.857,258.649],[212.433,257.69],34.648),
        section([212.29,258.943],[212.915,257.934],34.626),
        section([212.884,259.31],[213.399,258.175],34.60),
        section([213.491,259.716],[213.949,258.369],34.575),
        section([214.021,260.044],[214.478,258.577],34.56),
        section([214.349,260.253],[214.88,258.792],34.55)])
    east['source']+=' / '+source
    roof_descent(g,nodes,east,pad)

    # Left and right ends, stone top, exposed face. Treads themselves
    # rise gently. The drain-side second lip is clearest from N027.
    seen=[
        (214.753,259.903,216.109,260.892,34.738,0.188),
        (214.832,261.028,216.414,261.474,34.851,0.072),
        (214.729,261.593,216.489,261.631,34.964,0.113),
        (214.614,261.979,216.677,261.809,35.189,0.115),
        (214.527,262.222,216.853,262.029,35.363,0.111),
        (214.444,262.529,217.002,262.305,35.513,0.098),
        (214.363,263.003,217.12,262.522,35.642,0.091),
        (214.384,263.172,216.623,262.925,35.832,0.083),
        (214.262,263.368,216.399,263.153,35.999,0.135),
        (214.063,264.511,215.836,264.1,36.278,0.167),
        (213.859,264.799,215.639,264.529,36.449,0.092),
        (213.652,265.073,215.479,264.951,36.591,0.105),
        (213.399,265.307,215.336,265.375,36.732,0.101),
        (213.096,265.5,215.257,265.802,36.884,0.108),
    ]
    # Six further rises have no individual correspondences above the
    # return. Join the upper fork at its existing elevation.
    blind=[
        (213.14,266.04,215.24,266.27,37.082),
        (213.19,266.53,215.25,266.73,37.288),
        (213.23,267.00,215.27,267.20,37.49),
        (213.24,267.47,215.28,267.69,37.692),
        (213.20,268.48,215.23,268.80,37.921),
        (213.08,268.91,215.08,269.25,38.091)]
    tail=[]
    faces=[0,0]
    for j,(x,y,u,v,z,h) in enumerate(seen,1):
        if j==10:
            tail.append(section([214.203,263.916],[216.125,263.589],36.064))
            faces.append(0)
        tail.append(section([x,y],[u,v],z,1))
        faces.append(h)
    for j,(x,y,u,v,z) in enumerate(blind):
        if j==4:
            tail.append(section([213.23,267.91],[215.26,268.14],37.731))
            faces.append(0)
        faces.append(round(z-tail[-1][2],3))
        tail.append(section([x,y],[u,v],z,1))
    tail.extend(rock['rows'][-3:])
    join(rock,0,tail,rock['nodes'][1])
    rock['riser_m']=faces+[0,0,0]
    # The two grooved strips are separated by an unbroken landing.
    # Their borders do not lie on the chords between the outer stones.
    rock['nose_cuts']={
        '2':[[215.125,260.622], [215.344,260.928]],
        '3':[[215.027,261.355], [215.326,261.542]],
        '4':[[215.126,261.646], [215.432,261.758]],
        '5':[[215.189,262.04], [215.462,262.112]],
        '6':[[215.205,262.292], [215.469,262.428]],
        '7':[[215.201,262.5], [215.446,262.645]],
        '12':[[214.673,264.628], [214.882,264.769]],
        '13':[[214.563,264.855], [214.772,265.015]],
        '14':[[214.451,265.085], [214.659,265.246]],
        '15':[[214.335,265.323], [214.548,265.47]],
    }
    rock['tracks']=[]
    for first,last,start in [(2,7,(.563,.798)),(12,15,(.349,.469))]:
        fractions=[start]
        for i in range(first,last+1):
            p=np.array(rock['rows'][i][3:7]).reshape(2,2)
            axis=p[1]-p[0]
            cuts=np.array(rock['nose_cuts'][str(i)])
            fractions.append((cuts-p[0])@axis/(axis@axis))
            # A chord midpoint can be one whole stair behind a curved lip.
            contour=np.vstack((p[0],cuts,p[1]))
            knots=[0,*fractions[-1],1]
            rock['rows'][i][:2]=[round(float(np.interp(.5,knots,k)),3) for k in contour.T]
        samples=[[round(float(a+b)/2,7),round(float(b-a),7)] for a,b in fractions]
        rock['tracks'].append([first,last,samples[0][0],samples[-1][0],samples[0][1],samples])


def roof_descent(g,nodes,east,pad):
    # N027 looks across the narrow return to the lower entrance of B1987.
    upper=[218.833,261.076,34.53]
    # The last four treads and the extent under the eave are inferred.
    # Stop outside the building, with room to turn at the foot.
    stones=[
        (218.522,259.902,218.19,260.491,34.325),
        (218.373,259.82,218.041,260.412,34.177),
        (218.206,259.731,217.876,260.327,34.033),
        (218.025,259.642,217.704,260.242,33.889),
        (217.851,259.559,217.534,260.162,33.751),
        (217.671,259.476,217.362,260.082,33.612),
        (217.49,259.393,217.185,260.001,33.493),
        (217.311,259.311,217.01,259.921,33.373),
        (217.132,259.23,216.833,259.84,33.227),
        (216.91,259.122,216.627,259.746,33.065),
        (216.68,259.018,216.407,259.641,32.90),
        (216.46,258.913,216.176,259.527,32.74),
        (216.24,258.807,215.943,259.403,32.58)]
    tail=[section([x,y],[u,v],z,1) for x,y,u,v,z in stones]
    tail.extend([section([216.041,258.647],[215.675,259.255],32.58),
                 section([215.82,258.41],[215.43,259.062],32.58),
                 section([215.573,258.207],[215.149,258.895],32.58)])
    stop=tail[-1][:3]
    for xyz in (upper,stop):
        i=g.node(xyz[:2],xyz[2])[0]
        assert i==len(nodes)
        nodes.append(xyz)
    ring=[[218.891,260.073],[218.485,260.626],[218.372,261.973],
          [219.196,261.867],[219.229,260.281]]
    source='N027 h315/000 / N013 h270 roof steps; estimated below ninth lip'
    spur=dict(id='roof:down',kind='계단',layer=0)
    link=dict(id='roof:west',kind='골목',layer=0)
    join=junction(g,upper,ring,source,[0,1,3])
    join(spur,0,tail,len(nodes)-1)
    set_rows(spur,spur['rows'],source)
    join(link,1,[],east['nodes'][1])
    cap(nodes,link,pad,1,link['rows']+[
        section([218.221,260.563],[218.305,261.962],34.55),
        section([217.733,260.304],[217.9,262.16],34.55),
        section([217.297,260.123],[217.341,261.99],34.55),
        section([216.948,259.967],[216.832,261.669],34.55),
        section([216.806,259.91],[216.495,261.218],34.55)])
    set_rows(link,link['rows'],source)
    east['nodes'][1]=len(nodes)-2
    cap(nodes,east,ring,3,east['rows'][:-5]+[
        section([231.42,265.18],[230.81,267.40],34.58),
        section([229.84,263.92],[229.29,266.62],34.56),
        section([228.25,263.27],[227.81,265.74],34.55),
        section([226.74,262.60],[226.33,264.78],34.535),
        section([225.13,261.96],[224.73,263.65],34.52),
        section([223.73,261.49],[223.41,263.11],34.50),
        section([222.48,261.10],[222.14,262.72],34.49),
        section([220.87,260.67],[220.77,262.31],34.50),
        section([219.77,260.39],[219.66,261.99],34.512)])
    g.edges.extend((link,spur))
