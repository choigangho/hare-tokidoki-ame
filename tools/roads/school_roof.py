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
    # A single level apron. The short return by the drain and the turn
    # under the eave do not start at the same distance along the lane.
    pad=[[212.84,258.74],[213.51,257.86],[213.18,256.71],
         [212.96,256.45],[210.71,256.03],[210.56,255.97],
         [210.48,255.84],[210.43,255.62],
         [209.56,257.15],[210.18,257.41],[210.70,257.64],
         [211.22,257.89],[211.68,258.04],[212.24,258.30]]
    arm=junction(g,nodes[n],pad,'N027 h000 h090 h135 / ridge_lane.WAY estimated',[0,3,7])
    # N027 h135/180: continuous slope by the white house. The drain
    # bank shortens first. Ease out before the flat three-way landing.
    west['source']+=' / white house drain, inside grade estimated'
    rows=[r for r in west['rows'] if r[0]<202.7]
    for x,y,u,v,h in [
        (202.82,252.51,203.73,251.27,36.035),
        (203.34,252.91,204.23,251.61,35.95),
        (203.91,253.41,204.87,251.89,35.88),
        (204.55,254,205.65,252.22,35.82),
        (205.26,254.54,206.35,252.50,35.76),
        (206.60,255.40,207.70,253.1,35.62),
        (207.72,256.04,208.84,253.63,35.37),
        (208.56,256.51,209.62,254.01,35.14),
        (209.02,256.77,210.04,254.32,34.985),
        (209.29,256.96,210.22,254.72,34.88),
        (209.44,257.06,210.34,255.12,34.828)]:
        rows.append(section([x,y],[u,v],h))
    cap(nodes,west,pad,7,rows)
    # N027 h090. Looking downhill the grooved paving is on the left
    # and the short nosings follow the white house on the right.
    rows=down['rows'][:15]
    for i,(x,y) in enumerate([(211.87,250.45),(211.86,250.89),(211.87,251.33),
                              (211.85,251.78),(211.81,252.16)],15):
        r=down['rows'][i]
        rows.append(section([x,y],r[5:7],r[2],1))
    for r in rows[2:15]:
        r[:2]=np.round((np.array(r[3:5])+r[5:7])*.5,3).tolist()
    for i,(x,y,u,v) in enumerate([
        (211.74,252.55,213.39,253.17),(211.60,252.93,213.27,253.55),
        (211.44,253.31,213.15,253.94),(211.26,253.71,213.05,254.33),
        (211.06,254.12,212.98,254.72),(210.88,254.50,212.93,255.12),
        (210.78,254.93,212.91,255.51),(210.72,255.38,212.91,255.90),
        (210.70,255.81,212.94,256.24)],20):
        rows.append(section([x,y],[u,v],down['rows'][i][2],1))
    rows.append(section([210.70,255.92],[212.95,256.35],34.79))
    down['paved_strip']=dict(first=2,last=28,side='right',fraction=.64)
    cap(nodes,down,pad,3,rows)
    down['source']+=' / N027 h090 grooved grade extent estimated'
    arm(walk,0,[],walk['nodes'][1])
    rock_fan(g,nodes,walk,east,rock)
    for e in (west,down,walk,east,rock):
        set_rows(e,e['rows'],e['source'].removeprefix('field: '))


def rock_fan(g,nodes,walk,east,rock):
    # The grate, the white rail and the corner by the gate occur in
    # both panoramas. Give the stair its own oblique, level entrance.
    base=walk['nodes'][1]
    relocate(g,nodes,base,[216.77,260.88,34.55])
    pad=[[215.92,260.69],[217.14,261.93],[217.68,261.06],[216.35,260.06]]
    source='N013 / N027 grate, roof and stone stair; scale and hidden corners estimated'
    join=junction(g,nodes[base],pad,source,[0,1,3])
    walk['source']+=' / '+source
    # Retain the roof landing. Narrow the exposed pavement at the post.
    cap(nodes,walk,pad,3,walk['rows'][:2]+[
        section([213.17,259.10],[213.87,258.31],34.706),
        section([213.54,259.48],[214.31,258.61],34.639),
        section([214.06,259.97],[214.75,258.915],34.60),
        section([214.59,260.45],[215.26,259.20],34.575),
        section([215.06,260.86],[215.74,259.54],34.56),
        section([215.35,261.12],[216.10,259.83],34.55)])
    east['source']+=' / '+source
    roof_descent(g,nodes,east,pad)

    # Left and right ends, stone top, exposed face. Treads themselves
    # rise gently. The drain-side second lip is clearest from N027.
    seen=[
        (215.805,260.840,216.982,262.036,34.738,0.188),
        (215.700,261.963,217.189,262.660,34.851,0.072),
        (215.507,262.504,217.237,262.827,34.964,0.113),
        (215.331,262.866,217.394,263.033,35.189,0.115),
        (215.205,263.091,217.532,263.279,35.363,0.111),
        (215.074,263.381,217.634,263.575,35.513,0.098),
        (214.917,263.835,217.715,263.809,35.642,0.091),
        (214.910,264.006,217.159,264.126,35.832,0.083),
        (214.758,264.179,216.901,264.314,35.999,0.135),
        (214.376,265.275,216.192,265.157,36.278,0.167),
        (214.127,265.526,215.928,265.548,36.449,0.092),
        (213.879,265.762,215.701,265.939,36.591,0.105),
        (213.591,265.952,215.491,266.334,36.732,0.101),
        (213.261,266.093,215.344,266.742,36.884,0.108),
    ]
    # Six further rises have no individual correspondences above the
    # return. Join the upper fork at its existing elevation.
    blind=[
        (213.23,266.52,215.30,267.08,37.082),
        (213.30,266.94,215.32,267.43,37.288),
        (213.37,267.34,215.37,267.78,37.49),
        (213.39,267.78,215.40,268.10,37.692),
        (213.22,268.55,215.21,268.89,37.921),
        (213.08,268.91,215.08,269.25,38.091)]
    tail=[]
    faces=[0,0]
    for j,(x,y,u,v,z,h) in enumerate(seen,1):
        if j==10:
            tail.append(section([214.61,264.71],[216.56,264.70],36.064))
            faces.append(0)
        tail.append(section([x,y],[u,v],z,1))
        faces.append(h)
    for j,(x,y,u,v,z) in enumerate(blind):
        if j==4:
            tail.append(section([213.38,268.06],[215.36,268.35],37.731))
            faces.append(0)
        faces.append(round(z-tail[-1][2],3))
        tail.append(section([x,y],[u,v],z,1))
    tail.extend(rock['rows'][-3:])
    join(rock,0,tail,rock['nodes'][1])
    rock['riser_m']=faces+[0,0,0]
    # The two grooved strips are separated by an unbroken landing.
    # Their borders do not lie on the chords between the outer stones.
    rock['nose_cuts']={
        '2':[[216.055, 261.61], [216.222, 261.947]],
        '3':[[215.840, 262.317], [216.104, 262.550]],
        '4':[[215.89, 262.62], [216.174, 262.781]],
        '5':[[215.888, 263.019], [216.146, 263.135]],
        '6':[[215.863, 263.271], [216.101, 263.448]],
        '7':[[215.825, 263.475], [216.043, 263.658]],
        '12':[[214.959, 265.489], [215.142, 265.662]],
        '13':[[214.813, 265.695], [214.993, 265.887]],
        '14':[[214.665, 265.904], [214.844, 266.097]],
        '15':[[214.512, 266.12], [214.698, 266.3]],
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
    upper=[219.64,262.66,34.53]
    # The last four treads and the extent under the eave are inferred.
    # Stop outside the building, with room to turn at the foot.
    stones=[
        (219.524,261.451,219.101,261.979,34.325),
        (219.391,261.346,218.967,261.876,34.177),
        (219.240,261.231,218.818,261.766,34.033),
        (219.076,261.114,218.662,261.654,33.889),
        (218.918,261.004,218.507,261.547,33.751),
        (218.754,260.893,218.350,261.440,33.612),
        (218.589,260.781,218.189,261.332,33.493),
        (218.425,260.671,218.029,261.224,33.373),
        (218.262,260.562,217.868,261.116,33.227),
        (218.06,260.42,217.68,260.99,33.065),
        (217.85,260.28,217.48,260.85,32.90),
        (217.65,260.14,217.27,260.70,32.74),
        (217.45,260.00,217.06,260.54,32.58)]
    tail=[section([x,y],[u,v],z,1) for x,y,u,v,z in stones]
    tail.extend([section([217.28,259.81],[216.82,260.35],32.58),
                 section([217.10,259.54],[216.61,260.12],32.58),
                 section([216.89,259.30],[216.36,259.91],32.58)])
    stop=tail[-1][:3]
    for xyz in (upper,stop):
        i=g.node(xyz[:2],xyz[2])[0]
        assert i==len(nodes)
        nodes.append(xyz)
    ring=[[219.86,261.68],[219.37,262.16],[219.04,263.47],
          [219.87,263.50],[220.16,261.94]]
    source='N027 h315/000 / N013 h270 roof steps; estimated below ninth lip'
    spur=dict(id='roof:down',kind='계단',layer=0)
    link=dict(id='roof:west',kind='골목',layer=0)
    join=junction(g,upper,ring,source,[0,1,3])
    join(spur,0,tail,len(nodes)-1)
    set_rows(spur,spur['rows'],source)
    join(link,1,[],east['nodes'][1])
    cap(nodes,link,pad,1,link['rows']+[
        section([219.12,262.055],[218.97,263.48],34.55),
        section([218.68,261.72],[218.52,263.59],34.55),
        section([218.28,261.47],[218.02,263.32],34.55),
        section([217.96,261.26],[217.57,262.92],34.55),
        section([217.83,261.18],[217.31,262.42],34.55)])
    set_rows(link,link['rows'],source)
    east['nodes'][1]=len(nodes)-2
    cap(nodes,east,ring,3,east['rows'][:-5]+[
        section([228.94,265.36],[228.27,266.78],34.555),
        section([225.80,264.33],[225.13,266.03],34.52),
        section([223.24,263.23],[222.63,264.85],34.49),
        section([221.72,262.59],[221.36,264.16],34.5),
        section([220.68,262.14],[220.31,263.70],34.512)])
    g.edges.extend((link,spur))
