"""Curved flights below the hilltop forecourt, F125 through F108."""
import json
import numpy as np
from scipy.interpolate import PchipInterpolator
from survey import ROOT
from field import section,replace
from arcade_end import reverse


def ridge_flight(hill,toe):
    # K0 at the apron, K1-17 before the turn, K18-35 around it.
    # Outer endpoints, elevation, exposed face and ramp width fraction.
    # The divider and the drain at the pavement edge are different lines.
    cuts=[
        (73.938, 234.034, 77.229, 234.027, 93.856, 0.085, 0.3419),
        (73.777, 234.936, 76.657, 236.134, 94.129, 0.112, 0.3991),
        (73.614, 235.302, 76.342, 236.785, 94.393, 0.068, 0.4179),
        (73.085, 236.115, 75.709, 237.592, 94.652, 0.112, 0.4469),
        (72.503, 236.901, 75.062, 238.357, 94.949, 0.084, 0.4728),
        (71.988, 237.574, 74.563, 238.959, 95.225, 0.091, 0.4830),
        (71.534, 238.177, 74.241, 239.422, 95.517, 0.151, 0.4665),
        (71.148, 238.707, 73.948, 239.866, 95.732, 0.145, 0.4383),
        (70.837, 239.138, 73.461, 240.522, 95.931, 0.118, 0.4105),
        (70.479, 239.672, 73.054, 241.012, 96.151, 0.117, 0.3782),
        (70.158, 240.170, 72.552, 241.544, 96.353, 0.126, 0.3529),
        (69.783, 240.765, 72.102, 241.949, 96.557, 0.117, 0.3294),
        (69.388, 241.461, 71.852, 242.281, 96.757, 0.107, 0.3078),
        (69.088, 242.122, 71.665, 242.682, 96.949, 0.128, 0.3162),
        (68.872, 242.717, 71.549, 243.126, 97.115, 0.130, 0.3420),
        (68.700, 243.390, 71.514, 243.487, 97.284, 0.135, 0.3711),
        (68.586, 244.074, 71.543, 243.890, 97.480, 0.117, 0.391095),
        (68.481, 244.899, 71.706, 244.785, 97.614, 0.132, 0.385451),
        (68.421, 245.798, 72.087, 245.638, 97.768, 0.120, 0.354960),
        (68.491, 247.033, 72.226, 246.138, 98.019, 0.220, 0.349220),
        (68.921, 248.329, 72.271, 246.423, 98.278, 0.152, 0.356155),
        (69.425, 249.237, 72.503, 246.982, 98.547, 0.161, 0.356448),
        (70.029, 250.095, 72.959, 247.594, 98.758, 0.170, 0.343582),
        (70.582, 250.844, 73.456, 248.136, 98.947, 0.134, 0.327182),
        (71.048, 251.474, 73.974, 248.611, 99.092, 0.143, 0.308236),
        (71.480, 252.051, 74.466, 249.081, 99.228, 0.133, 0.293823),
        (71.907, 252.609, 74.935, 249.585, 99.374, 0.144, 0.286593),
        (72.380, 253.193, 75.364, 250.132, 99.528, 0.150, 0.289203),
        (72.944, 253.805, 75.794, 250.673, 99.685, 0.149, 0.300058),
        (73.495, 254.309, 76.313, 251.144, 99.861, 0.161, 0.310130),
        (73.982, 254.692, 76.958, 251.551, 100.036, 0.159, 0.309528),
        (74.527, 255.074, 77.573, 252.042, 100.221, 0.148, 0.312470),
        (75.143, 255.465, 78.242, 252.497, 100.422, 0.150, 0.310548),
        (75.892, 255.862, 78.862, 252.978, 100.669, 0.151, 0.324986),
        (76.713, 256.207, 79.510, 253.466, 100.902, 0.161, 0.357148),
        (77.361, 256.454, 80.058, 253.946, 101.171, 0.145, 0.4071)]
    rows=[toe]
    fractions=[.369]
    faces=[0]
    for x,y,u,v,z,h,ratio in cuts:
        rows.append(section((x,y),(u,v),z,1))
        fractions.append(ratio)
        faces.append(h)
    # No three separate faces can be identified above the last pale
    # band in F118 or F121. F116 sees a continuous apron. Ease out into
    # the existing hotel entrance without claiming a known terminal count.
    for x,y,u,v,z in [(77.696,256.960,80.666,254.317,101.447),
                      (78.023,257.536,81.270,254.726,101.734),
                      (78.356,258.121,81.838,255.161,101.990),
                      (78.700,258.750,82.380,255.620,102.200)]:
        rows.append(section([x,y],[u,v],z))
        faces.append(0)
    # The dark joint to the left of the stones does not follow their tips.
    # Offset along each cross-section, fitted to four views through K35.
    seam=[0,0,0,.116,.236,.332,.376,.383,.362,.328,.287,.242,.187,
          .113,.062,.043,.023,.006,0,.007,.029,.065,.106,.138,.153,
          .156,.148,.135,.124,.116,.112,.109,.110,.114,.119,.124,.130]
    # F118 h180. The channel turns behind the short stone at row 20.
    # The edge of the concrete and the stone tips are distinct contours.
    # Rows 29-31 taper between the shed corner B1942 and the stone.
    tips={'17':0.033, '18':0.155, '19':0.484, '20':0.844, '21':0.145,
          '22':0.208, '23':0.197, '24':0.181, '25':0.175, '26':0.157,
          '27':0.143, '28':0.129, '29':0.049, '30':0.032, '31':0.101,
          '32':0.206, '33':0.374, '34':0.350, '35':0.217}
    bends={
        '20':[[70.471,246.984],[70.635,246.915],[70.789,246.758],[70.990,246.629],
              [71.191,246.520]],
        '21':[[70.309,247.523],[70.640,247.333],[70.887,247.201],[71.095,247.121],
              [71.326,246.961],[71.766,246.632]],
        '22':[[70.636,248.516],[70.853,248.306],[71.116,248.031],[71.348,247.861],
              [71.572,247.684],[71.860,247.470],[72.063,247.294]],
        '23':[[71.309,249.071],[71.542,248.791],[71.851,248.623],[72.106,248.358],
              [72.420,248.101],[72.719,247.895]]}
    hill['paved_strip']=dict(first=1,last=len(cuts),side='left',
                             fractions=fractions,seam_m=seam,
                             short_right=tips,nose_cuts=bends,continuous_right=True)
    hill['riser_m']=faces
    replace(hill,rows,'N038 N039 N042 F125 F118 F121 F122 F116 / ramp and stair, apron above row 36 and count estimated')


def connect(g):
    by={e['id']:e for e in g.edges}
    hill,road=by['stone-ridge'],by['road14']
    plan=json.loads((ROOT/'game/world/districts/west/HotelYard.json').read_text())
    # LN003 and LN006 both trace parts of the same climb. F108 looks
    # straight down it. Neither an extra fork nor the 12 mm stub exists.
    obsolete=[by[k] for k in ('LN003','LN006:0','LN006:1')]
    for n in (obsolete[0]['nodes'][0],obsolete[-1]['nodes'][1]):
        obsolete.append(next(a for a in g.edges if a['nodes']==[n,road['nodes'][1]]))
    old={n for e in obsolete for n in e['nodes']}-{road['nodes'][1]}
    for e in obsolete:g.edges.remove(e)
    assert not any(old.intersection(e['nodes']) for e in g.edges if e is not hill)
    hill['nodes'][1]=road['nodes'][1]
    rows=hill['rows']
    # Match the forecourt's two sides separately around the inside turn.
    entry=reverse(rows[-1])
    g.nodes.pop(tuple(np.round(road['rows'][-1][:2],3)))
    g.nodes[tuple(entry[:2])]=[road['nodes'][1],entry[2]]
    head=[r for r in road['rows'] if r[1]>268.8]
    corners=[((74.53,268.03),(71.19,267.43),103.48),
             ((75.35,267.60),(71.63,266.22),103.40),
             ((75.80,266.30),(72.18,265.02),103.27),
             ((77.30,264.90),(73.44,263.23),103.12),
             ((80.,263.75),(75.19,262.13),102.94),
             ((82.60,263.55),(76.85,261.56),102.80),
             ((84.50,263.60),(77.93,260.72),102.67),
             ((86.32,261.81),(78.60,259.86),102.51),
             ((86.16,259.68),(78.82,259.22),102.40),
             ((84.20,257.55),(78.81,258.91),102.31)]
    # Round each corner inside its measured footprint. Interpolate both
    # sides at the same station to avoid crossing the inner fan.
    control=np.array([head[-1]]+[section(*p) for p in corners]+[entry])
    apron=[]
    for a,b,c in zip(control,control[1:],control[2:]):
        for t in (0,.25,.5,.75):
            row=(1-t)**2*(a+b)/2+2*t*(1-t)*b+t*t*(b+c)/2
            apron.append(section(row[3:5],row[5:7],row[2]))
    road.update(rows=head+apron+[entry],keep_sections=True,estimated=True,
                source='field: road14 GSI 2201/2221 + F108 HotelYard, forecourt grade estimated')
    yard_stairs(g,road)
    parking(g,road,plan)
    white_house_drive(road)


def white_house_drive(road):
    """Lower asphalt and the covered drain. Preserve both junction mouths."""
    rows=road['rows']
    east=PchipInterpolator(
        [267.25,268.24,269.93,271.03,272.86,274.68,276.84,278.15,
         280.02,281.11,282.5,283.3,285.46,287.86,289.32,291.4,293.9,296.3],
        [75.45,75.09,74.49,74.29,74.28,74.14,74.14,74.22,
         74.47,74.69,75.01,74.96,74.99,75.17,75.31,75.48,75.68,76.02])
    west=PchipInterpolator(
        [265.92,267.54,269.72,271.97,273.68,275.12,277.37,279.82,
         281.22,283.65,285.68,287.93,289.64,291.58,293.15,294.90,296.68],
        [71.77,71.63,70.98,70.62,70.54,70.70,70.89,71.09,
         71.24,71.55,72.05,72.12,72.25,72.67,73.02,73.35,73.15])
    # F075 and F094 see the same diagonal grille. Its ends are
    # staggered along the slope, not perpendicular to the centre.
    gutter=PchipInterpolator(
        [267.24,268.32,269.86,271.42,273.25,275.0,276.7,278.36,280.13,281.25,282.6,283.98],
        [.52,.51,.47,.57,.69,.56,.49,.40,.42,.43,.42,.07])
    cuts=[None]*len(rows)
    for i in range(17,86):
        l,r=rows[i][4],rows[i][6]
        if 49<=i<=55:
            l,r=[(281.47,282.02),(280.83,281.77),(280.18,281.42),
                 (279.88,281.12),(279.63,280.73),(279.18,280.11),(278.81,279.43)][i-49]
        a,b=[float(east(l)),l],[float(west(r)),r]
        rows[i]=section(a,b,rows[i][2])
    for i in range(44,87):
        a,b=np.reshape(rows[i][3:7],(2,2))
        cuts[i]=[round(float(gutter(a[1])/np.linalg.norm(a-b)),5)]
    road.update(bank_cuts=cuts,bank_shades=[.48,.64],cross_drains=[52])
    road['source']+=' / F064 F075 F094 wall, planters and covered channel, estimated margins'


def yard_stairs(g,road):
    """F057 to F061. The open stair stops on the fenced terrace."""
    from arcade_end import junction
    rows=road['rows']
    # Follow the middle of the asphalt, excluding the high parcel edge.
    # Retain both the northern boundary and the hotel apron tie-in.
    y=[340,335,331,326,321,317,313,309,305,301,297,292,286,280,274,269]
    z=[113.179,112.48,111.72,110.64,109.64,108.92,108.30,107.80,
       107.30,106.82,106.36,105.78,105.12,104.47,103.91,103.60]
    height=PchipInterpolator(y[::-1],z[::-1])
    for r in rows:
        if 269<=r[1]<340:r[2]=round(float(height(r[1])),3)
    # F057/061/064. The west bank follows the tile edge then curls
    # round a dirt apron. The other side is the outside of the grate.
    # Stop the offsets before the next branch in either direction.
    west=PchipInterpolator(
        [288.25,290.9,293.7,295,296.5,297.7,300.1,301.9,303.4,306.1,308.4,
         309.8,310.5,311.1,312.4,314,315.3,316.8,318.4,320.1,322.0,323.3],
        [71.82,72.59,73.34,73.49,73.14,73.27,73.54,73.33,73.32,73.56,73.59,
         73.74,74.01,74.42,75.34,76.04,76.64,77.03,77.65,78.20,78.66,79.14])
    east=PchipInterpolator(
        [296.0,298.6,300.4,302.9,305.6,306.4,307.5,308.9,310.6,311.8,
         313.1,314.6,315.8,317.3,319.1,321.3],
        [76.01,76.16,76.32,76.75,77.22,77.47,77.89,78.33,78.82,79.23,
         79.87,80.37,80.57,80.76,81.39,83.04])
    for i in range(45,131):
        l,r=rows[i][4],rows[i][6]
        if 71<=i<=78:
            l,r=[(311.59,313.25),(311.25,312.76),(310.91,312.26),
                 (310.56,311.74),(310.21,311.22),(309.85,310.69),
                 (309.48,310.16),(309.12,309.63)][i-71]
        if 45<=i<=48:
            l=[321.87,321.54,321.21,320.87][i-45]
        a=float(east(l)) if 296.1<=l<321.3 else rows[i][3]
        b=float(west(r)) if 288.25<r<323.3 else rows[i][5]
        c=rows[i]
        if i<53:
            f=(i-45)/8
            a,b=np.array([a,b])*f+np.array([c[3],c[5]])*(1-f)
        xy=np.array([(a+b)/2,(l+r)/2])
        if i<53:
            xy=xy*f+np.array(c[:2])*(1-f)
        rows[i]=section([a,l],[b,r],height(xy[1]),center=xy)
    north,south=rows[86],rows[92]
    center=rows[89][:3]
    ring=[south[3:5],south[5:7],north[5:7],north[3:5],
          [77.045,304.94],[76.78,303.62]]
    src='F057 F061 F064 / GSI 2201 + DEM1 / asphalt, tile edge and gutter estimated'
    arm=junction(g,center,ring,src)
    upper=dict(id='road14:north',kind=road['kind'],layer=0,steps=0)
    start,end=road['nodes']
    arm(road,0,rows[93:],end)
    arm(upper,2,[],start)
    upper.update(rows=rows[:87]+[reverse(upper['rows'][0])],
                 nodes=[start,road['nodes'][0]],shared_end=True,end_mouth=2)
    del upper['shared_start'],upper['mouth']
    g.edges.append(upper)
    road['rows'][1]=south
    road.pop('junction')
    road['source']+=' / F108 HotelYard'
    road.update(paving=[[*pt,h] for pt,h in zip(ring,[south[2]]*2+[north[2]]*2+[center[2]]*2)],
                paving_center=center,paving_sides=[1,3,5])
    # F061, 180 to 90 degrees. Three lips on the eastern view
    # overlap the southern one. The rail posts also appear in F064.
    flight=dict(id='F061:yard',kind='계단',layer=0,steps=13)
    cuts=[section([x,y],[u,v],h,step) for x,y,u,v,h,step in [
        (77.155,304.79,76.87,303.57,107.240,0),
        (77.286,304.71,76.987,303.518,107.357,1),
        (77.55,304.631,77.259,303.442,107.466,1),
        (77.811,304.556,77.539,303.367,107.582,1),
        (78.083,304.49,77.828,303.296,107.717,1),
        (78.365,304.441,78.123,303.229,107.841,1),
        (78.662,304.407,78.421,303.168,107.964,1),
        (78.961,304.373,78.718,303.106,108.084,1),
        (79.258,304.333,79.013,303.042,108.22,1),
        (79.552,304.285,79.304,302.976,108.345,1),
        (79.842,304.232,79.59,302.907,108.475,1),
        (80.129,304.175,79.875,302.837,108.611,1),
        (80.415,304.116,80.159,302.769,108.746,1),
        (80.7,304.055,80.444,302.702,108.888,1),
        (81.15,304.09,80.95,302.75,108.975,0),
        (81.68,304.25,81.49,302.93,109.07,0)]]
    arm(flight,4,cuts,g.node(cuts[-1][:2],cuts[-1][2])[0])
    flight['source']+=' / F061 individual lips, F064 reverse, width, height and depth estimated'
    g.edges.append(flight)
    lookout(g,flight)
    upper_park(g,upper)


def parking(g,road,plan):
    """Open the west drive opposite the hotel, above the last ramp."""
    from arcade_end import junction
    rows=road['rows']
    north,east=rows[86],rows[101]
    assert north[:2]==[73.611,266.584] and east[:2]==[79.645,262.554]
    center=[75.2,263.55,103.10]
    ring=[east[3:5],east[5:7],[76.10,260.70],[66.46,261.91],
          [69.28,264.02],north[5:7],north[3:5]]+[r[3:5] for r in rows[88:99:3]]
    arm=junction(g,center,ring,'F104/F108/F110 HotelYard / parking apron estimated',[0,2,5])
    bend=dict(id='road14:hotel',kind='찻길',layer=0,steps=0)
    # Under the hotel eave the long outer edge wraps around the short
    # corner of the parapet. Keep the 102.2 m sill level across its width.
    def crossfall(edge,left,right):
        heights=np.column_stack([left,right]).round(5).tolist()
        edge['side_heights']=[[center[2],center[2]]]+heights
        for row,pair in zip(edge['rows'][1:],heights,strict=True):
            row[2]=round(sum(pair)/2,4)

    arm(bend,0,rows[102:],road['nodes'][1])
    bend['rows'][1]=east
    # The door side passes HotelYard level marks at (84.8,262.8)
    # and (84,257.4). It drops over 11.9 m, the inside over 3.65 m.
    # Ease the inside corner into the flat top of the stone steps.
    def profile(col,stations,levels):
        bank=np.asarray(bend['rows'][1:])[:,col:col+2]
        chain=np.r_[0,np.cumsum(np.linalg.norm(np.diff(bank,axis=0),axis=1))]
        return PchipInterpolator(chain[stations],[east[2],*levels,bank_end])(chain)

    bank_end=bend['rows'][-1][2]
    crossfall(bend,profile(3,[0,4,9,16,-1],[102.70,102.62,102.39]),
              profile(5,[0,4,10,15,-1],[102.607,102.342,102.234]))
    bend.pop('junction')
    elevations=[east[2],east[2],102.89,102.89,103.15,north[2],north[2],
                103.30,103.20,103.09,102.96]
    bend.update(paving=[[*p,h] for p,h in zip(ring,elevations,strict=True)],
                paving_center=center,paving_sides=[3,4,6,7,8,9,10])
    road['nodes'][1]=bend['nodes'][0]
    road.update(rows=rows[:87]+[section([75.501,263.658],[74.899,263.442],center[2])],
                shared_end=True,end_mouth=5)
    # Follow the edge of the parked row. The connection stops on the
    # terrace; it must not continue through the drop to the stairs.
    park=dict(id='F110:parking',kind='찻길',layer=0,steps=0)
    lot=plan['yard']
    strip=[section([76.04,259.93],[66.18,260.83],102.84),
           section([76.05,259.17],[66.19,259.61],102.78),
           section([76.14,258.17],[66.28,258.54],102.71),
           section([76.25,257.268],[66.39,257.57],102.66),
           section(lot[1],lot[2],102.62)]
    arm(park,2,strip,g.node(strip[-1][:2],strip[-1][2])[0])
    park['rows'][1][2]=102.89
    # The parking lip meets the top of the ramp. Carry the actual
    # curved edge into the small infill instead of leaving a triangular pit.
    crossfall(park,[102.89,102.822,102.754,102.67,102.59,102.62],
              [r[2] for r in park['rows'][1:]])
    park['paving']=[r[5:7]+[h[1]] for r,h in zip(
        bend['rows'][1:],bend['side_heights'][1:],strict=True)]+[
        r[3:5]+[h[0]] for r,h in zip(
            park['rows'][-2:0:-1],park['side_heights'][-2:0:-1],strict=True)]
    park['paving_center']=[77.6,259.6,102.5]
    park['paving_sides']=[len(bend['rows'])-2]
    g.edges.extend([bend,park])


def lookout(g,flight):
    """F066 looks south to the round tower, F093 back along both paths."""
    from arcade_end import junction
    src='F061 F066 F069 F093 / B1939 + DEM1 / park limits, turns and surface estimated'
    def edge(name):
        e=dict(id='F066:'+name,kind='골목',layer=0,steps=0)
        g.edges.append(e)
        return e
    def cuts(points):
        return [section([x,y],[u,v],z) for x,y,u,v,z in points]
    def join(e,arm,mouth,rows):
        arm(e,mouth,rows,g.node(rows[-1][:2],rows[-1][2])[0])

    # Hold the footpath inside the fence, leaving the east planting bed
    # and the tree clump between the plateau and the adjacent lower road.
    # The taps at the yellow shed, pole and the two lids identify
    # the same court in F066 and F069. The stair starts obliquely.
    north=junction(g,[86.80,292.31,109.04],
        [[81.03,295.02],[91.28,294.27],[91.67,292.80],
         [92.39,290.37],[89.69,290.17],[89.42,290.05],[88.54,290.04],
         [83.10,290.10],[80.93,290.18],[80.90,291.65],[80.98,293.25]],
        src,[0,3,5,7])
    throat=cuts([
        (82.03,304.14,81.85,302.83,109.08),
        (82.62,304.02,82.13,302.63,109.10),
        (83.32,303.84,82.35,302.31,109.12),
        (84.13,303.57,82.47,301.88,109.14),
        (84.96,303.02,82.49,301.27,109.15),
        (85.81,302.09,82.12,300.40,109.14),
        (86.50,301.04,81.47,299.32,109.12),
        (87.13,299.71,80.72,298.37,109.11),
        (87.57,298.37,80.35,297.12,109.09),
        (89.72,296.13,81.27,296.09,109.07)])
    north(edge('entry'),0,[reverse(r) for r in [flight['rows'][-1],*throat][::-1]],flight['nodes'][1])

    # The west side skirts the projecting stair. The east side follows
    # a curb in the trees, not a concentric offset of the footprint.
    west=cuts([
        (82.94,288.96,80.94,289.27,109.03),
        (82.79,288.16,80.97,288.30,109.01),
        (82.74,287.44,81.02,287.38,109.00),
        (82.98,286.91,81.06,286.32,108.98),
        (83.31,286.33,81.09,285.34,108.96),
        (83.51,285.38,81.12,284.41,108.94),
        (83.47,284.43,81.16,283.40,108.94),
        (83.38,283.59,81.21,282.28,108.95),
        (83.45,282.59,81.24,281.17,108.96),
        (83.78,281.66,81.29,280.17,108.97),
        (84.33,280.80,81.34,279.22,108.98),
        (84.95,280.17,81.40,278.17,108.99)])
    east=cuts([
        (92.78,289.02,90.04,288.64,109.04),
        (93.16,287.72,90.36,287.60,109.04),
        (93.52,286.23,90.54,286.42,109.03),
        (93.75,284.80,90.69,285.10,109.03),
        (93.91,283.53,90.72,283.72,109.02),
        (93.97,282.33,90.62,282.55,109.02),
        (93.84,281.18,90.22,281.33,109.01),
        (93.59,280.03,89.64,280.42,109.00),
        (93.32,279.05,89.20,279.75,109.00)])
    south=junction(g,[86.25,275.64,109.0],
        [[81.53,277.07],[85.31,279.39],[88.61,279.19],
         [92.96,277.92],[92.41,276.67],[91.88,275.53],[91.48,274.54],
         [81.98,274.54],[81.76,275.65]],src,[0,2,6])
    for side,i,j,path in [('west',7,0,west),('east',3,2,east)]:
        join(edge(side),north,i,path)
        join(edge(side+'-end'),south,j,[reverse(path[-1])])
    join(edge('view'),south,6,cuts([
        (91.08,273.46,82.16,273.53,109.01),
        (90.59,272.66,82.30,272.45,109.00),
        (89.73,272.31,82.87,272.16,108.99),
        (88.04,271.97,83.47,271.89,108.98)]))

    # F066 180/270, F069 180 and F093 000. Positions reconstructed
    # from the visible lips and faint bands. See photo_steps.csv and
    # candidate_steps.csv. The far ends and heights are inferred.
    # V03 at 40 degrees resolves the dark upper treads through the
    # balusters. The outer edge sweeps back into the deck at the top.
    stair=edge('stair')
    run=cuts([(89.22,289.12,88.48,289.84,109.04),
              (88.76,288.78,88.37,289.76,109.04)])
    run.extend(section([x,y],[u,v],h,1) for x,y,u,v,h in [
        (88.481,288.677,88.271,289.7,109.1),
        (88.198,288.615,87.987,289.639,109.232),
        (87.898,288.548,87.687,289.575,109.365),
        (87.629,288.487,87.418,289.518,109.495),
        (87.363,288.425,87.151,289.46,109.625),
        (87.045,288.349,86.831,289.39,109.764),
        (86.756,288.267,86.536,289.318,109.891),
        (86.456,288.196,86.252,289.257,110.056),
        (86.146,288.13,85.932,289.195,110.22),
        (85.832,288.06,85.604,289.124,110.395),
        (85.556,288.008,85.304,289.066,110.576),
        (85.29,287.954,85.049,289.017,110.746),
        (85.044,287.896,84.824,288.971,110.921)
        ])
    run.extend(cuts([(84.59,287.74,83.94,288.75,110.921),
                     (84.355,287.467,83.598,288.19,110.921)]))
    run.extend(section([x,y],[u,v],h,1) for x,y,u,v,h in [
        (84.273,287.24,83.448,287.837,111.149),
        (84.059,286.995,83.198,287.598,111.344),
        (83.817,286.783,82.953,287.388,111.531),
        (83.602,286.554,82.733,287.157,111.715),
        (83.386,286.326,82.509,286.927,111.896),
        (83.215,286.075,82.317,286.67,112.081),
        (83.034,285.819,82.139,286.417,112.261),
        (82.849,285.548,81.967,286.142,112.462),
        (82.714,285.281,81.831,285.867,112.652),
        (82.598,284.985,81.693,285.607,112.851),
        (82.479,284.775,81.556,285.326,113.049)
        ])
    # End the last riser before the shared cross-section. Only the
    # stair owns the lip where it reaches the deck.
    run.append(section([82.39,284.60],[81.34,285.12],113.049))
    join(stair,north,5,run)
    stair.update(steps=sum(row[7] for row in run),kind='계단',layer=1,slab_depth=.10,
                 source=src+' / F066 F069 V03 oblique flights, partial lips, uncertain count and rise')
    roof=[run[-1]]+cuts([
        (82.41,284.54,81.15,284.76,113.049),
        (82.44,284.50,81.02,284.03,113.049),
        (82.49,284.49,81.22,283.83,113.049),
        (82.55,284.50,82.18,283.71,113.049),
        (82.67,284.62,82.68,283.65,113.049),
        (82.76,285.03,82.70,283.57,113.049),
        (82.89,285.37,82.71,283.13,113.049),
        (82.99,285.60,82.78,282.63,113.049),
        (83.11,285.81,82.93,282.19,113.049),
        (83.30,286.10,83.23,281.65,113.049),
        (83.61,286.43,83.61,281.08,113.049),
        (84.08,286.92,84.08,280.58,113.049),
        (84.43,287.20,84.43,280.25,113.049),
        (85.01,287.57,85.01,279.84,113.049),
        (85.49,287.75,85.49,279.61,113.049),
        (86.09,287.93,86.09,279.47,113.049),
        (86.53,288.02,86.53,279.39,113.049),
        (87.56,288.01,87.56,279.37,113.049),
        (88.49,287.79,88.49,279.57,113.049),
        (89.23,287.46,89.23,279.97,113.049),
        (89.64,287.22,89.64,280.28,113.049),
        (89.98,286.91,89.98,280.52,113.049),
        (90.52,286.22,90.52,281.15,113.049),
        (91.02,285.31,91.02,282.06,113.049),
        (91.29,284.25,91.29,283.13,113.049)])
    edge('deck').update(rows=roof,layer=1,slab_depth=.34,estimated=True,keep_sections=True,
        nodes=[stair['nodes'][1],g.node(roof[-1][:2],roof[-1][2])[0]],
        source='field: F066 F069 F077 F081 F087 F093 / B1939 deck lip and entrance from curb, height estimated')


def upper_park(g,upper):
    """F066 north to the car park; raised spur at F059 and F060."""
    from arcade_end import junction
    src='F047 F059 F060 F066 / GSI 2201, DEM1 / access width, rises and rock margins estimated'
    def edge(key,kind='골목'):
        e=dict(id=key,kind=kind,layer=0,steps=0)
        g.edges.append(e)
        return e
    def attach_end(e,arm,mouth,tail):
        temp={}
        arm(temp,mouth,[],e['nodes'][0])
        e.update(shared_end=True,end_mouth=mouth,nodes=[e['nodes'][0],temp['nodes'][0]],
                 rows=tail+[reverse(r) for r in temp['rows'][::-1]])
    def cuts(data):
        return [section([x,y],[u,v],z) for x,y,u,v,z in data]

    entry=next(e for e in g.edges if e['id']=='F066:entry')
    old=entry['rows']
    lower=junction(g,[83.65,300.48,109.22],
        [[85.39,301.70],[89.32,302.17],[88.46,298.63],[82.08,297.64],
         [82.18,298.74],[82.36,299.82],[82.60,301.09],[82.76,301.73],
         [82.13,302.63],[82.62,304.02],[83.41,303.12],[84.10,302.26],[84.64,301.72]],src,[0,2,8])
    toe=edge('F060:toe')
    lower(toe,8,old[-2:],entry['nodes'][1])
    toe['source']+=' / F069 drain corner estimated'
    attach_end(entry,lower,2,old[:3])
    toe['rows'][2][2]=109.14
    apron=junction(g,[94.54,317.48,111.72],
        [[91.65,319.05],[95.20,319.05],[97.72,318.98],[98.56,318.77],
         [99.00,318.31],[99.10,317.49],[99.02,316.23],[96.92,316.45],
         [96.37,316.31],[95.38,315.90],[94.90,315.56],[92.13,315.04],
         [89.04,315.95],[89.58,316.57],[90.13,317.02]],src,[0,6,11])
    # The fence follows the long side of B1938. Ease east before its
    # corner, keeping the grade of the lane below the rocky knoll.
    up=edge('F060:rise','비탈')
    lower(up,0,[],g.node([94.54,317.48],111.72)[0])
    # V03 270–337.5. The drain turns across the gate. Its two seams
    # belong to the same flat as the spur, not the walkable perimeter.
    inner=[[82.45,297.85],[82.53,298.23],[82.57,298.95],[82.71,299.63],[82.78,299.79],
           [82.92,300.52],[83.04,301.37],[83.96,301.04],[84.54,301.37],[85.41,301.22]]
    outer=[[82.18,297.91],[82.26,298.25],[82.35,298.96],[82.45,299.66],[82.50,299.85],
           [82.63,300.60],[82.83,301.67],[84.08,301.27],[84.57,301.67],[85.23,301.57]]
    rim=up['junction']
    up['junction_parts']=[[rim[3],*inner,rim[0],*outer[::-1]],
                          [*rim[:4],*inner],[*rim[3:],rim[0],*outer[::-1]]]
    up['source']+=' / V03 F066 F069 drain elbows fitted; level and covered ends estimated'
    # Interpolate between the two flats, checking the shorter edge of
    # each oblique cut. The DEM at the east edge includes the rock.
    attach_end(up,apron,11,up['rows']+cuts([
        (85.68,303.87,89.97,303.34,109.36),
        (85.85,304.65,90.46,304.81,109.54),
        (86.14,305.67,90.86,306.06,109.77),
        (86.38,306.74,91.10,307.52,110.01),
        (86.74,308.32,91.32,309.12,110.35),
        (87.12,310.04,91.53,310.70,110.69),
        (87.53,311.77,91.72,312.24,111.05),
        (87.91,313.33,91.89,313.49,111.35),
        (88.32,314.55,92.01,314.26,111.53),
        (88.68,315.38,92.08,314.72,111.64)]))

    # F079 looks down from the roof, not the lower east path. Ground
    # views F066 and F069 show a pocket between the boulder and railing.
    # Share the first six segments with the forecourt and rising lane.
    pocket=next(e for e in g.edges if e['id']=='F066:east')
    rim=[r[5:7]+[r[2]] for r in entry['rows'][1:-1]+up['rows'][1:5]]
    rim.extend([
        [91.17,306.20,109.765],[91.51,306.29,109.74],[91.91,306.32,109.695],
        [91.98,306.30,109.69],[92.08,306.29,109.68],[92.16,306.25,109.68],
        [92.22,306.19,109.68],[92.26,306.09,109.67],
        [92.36,305.62,109.64],[92.67,304.69,109.56],[93.26,303.84,109.47],
        [93.96,303.16,109.40],[94.73,302.78,109.35],[95.55,302.62,109.34],
        [96.31,302.67,109.34],[97.28,302.83,109.35],[97.85,302.79,109.37],
        [98.04,302.74,109.37],[98.18,302.65,109.37],[98.28,302.52,109.37],
        [98.33,302.36,109.36],[98.32,302.18,109.36],
        [98.13,301.82,109.35],[97.41,300.62,109.34],[96.32,298.80,109.32],
        [95.34,297.22,109.29],[94.22,295.57,109.25],[93.47,294.76,109.21],
        [92.69,294.18,109.18],[92.08,294.01,109.16],[91.53,294.07,109.10]])
    pocket.update(paving=rim,paving_center=[92.14,299.21,109.22],
                  paving_sides=list(range(6,len(rim))))
    pocket['source']+=' / F079 F066 F069 boulder turnout and tree edge estimated'

    # F059 west and F060 north see the same stone across the mouth.
    # The two eyes are almost coincident. Neither looks under this lip.
    # Infer the obscured run between the two surveyed levels, keeping
    # the turn in the parking apron, not through the hidden staircase.
    ledge=cuts([(98.99,315.99,96.90,316.22,111.725),
                (98.97,315.80,96.90,316.01,111.735),
                (98.95,315.62,96.89,315.83,111.740)])
    top_z=113.020
    count=round((top_z-ledge[-1][2])/.16)
    first=np.array([98.93,315.40,96.89,315.61])
    last=np.array([98.68,313.237,96.86,313.526])
    for endpoints,z in zip(np.linspace(first,last,count),
                           np.linspace(ledge[-1][2],top_z,count+1)[1:]):
        ledge.append(section(endpoints[:2],endpoints[2:],z,1))
    # The gravel widens past the stone. F059 north and east, F060 east
    # and west: the outside lip curves around, beyond both cameras.
    ledge.extend(cuts([
        (98.66,313.079,96.85,313.232,113.02),
        (98.66,313.043,96.84,313.197,113.02),
        (98.67,313.007,96.82,313.161,113.02),
        (98.69,312.977,96.79,313.134,113.02),
        (98.72,312.952,96.75,313.115,113.02),
        (98.76,312.936,96.70,313.105,113.02),
        (98.86,312.918,96.54,313.090,113.021),
        (99.00,312.883,96.24,313.041,113.026),
        (99.11,312.815,95.87,312.910,113.034),
        (99.19,312.724,95.69,312.773,113.046),
        (99.24,312.622,95.56,312.598,113.061),
        (99.27,312.438,95.38,312.178,113.08),
        (99.29,312.11,95.16,311.76,113.09),
        (99.36,311.38,94.81,311.19,113.11),
        (99.48,310.50,94.42,310.57,113.13),
        (99.57,309.76,94.22,310.08,113.15),
        (99.53,309.13,94.16,309.59,113.16),
        (99.39,308.64,94.17,309.08,113.16),
        (99.19,308.21,94.23,308.43,113.16),
        (98.91,307.83,94.32,307.99,113.15),
        (98.53,307.51,94.49,307.65,113.14),
        (98.08,307.31,94.75,307.38,113.13),
        (97.52,307.225,95.10,307.20,113.12),
        (97.00,307.15,95.54,307.14,113.12)]))
    # Keep the guide away from the abrupt widening at the upper stone.
    axis=PchipInterpolator([307.145,307.66,309.05,310.52,311.93,312.68,313.16,313.382],
                           [96.27,96.54,96.78,96.98,97.27,97.61,97.75,97.77])
    for row in ledge[11:-1]:
        left,right=np.reshape(row[3:7],(2,2))
        mid=np.array(row[:2])
        for _ in range(4):
            mid=left+(right-left)*((axis(mid[1])-left[0])/(right[0]-left[0]))
        row[:2]=np.round(mid,3).tolist()
    spur=edge('F060:rock','계단')
    apron(spur,6,ledge,g.node(ledge[-1][:2],ledge[-1][2])[0])
    spur.update(steps=count)
    spur['source']+=' / F059 F060 upper lip candidate only, hidden count and treads inferred from estimated landing levels'

    # F047. The light pole separates the paved turn from the lower
    # roadside shoulder. Keep the short continuation to the survey limit.
    r=upper['rows']
    a,b=r[2],r[10]
    # F047 east: pull the splitter up to the gutter below the red lamp,
    # leaving the north turn open. Place the fan centre inside the elbow
    # so the rising northern lip does not meet a near-vertical sliver.
    fork=junction(g,[91.50,336.98,112.94],
        [a[5:7],a[3:5],[96.52,337.40],[93.44,336.28],b[3:5],b[5:7]],src)
    fork(edge('F047:limit','찻길'),0,[reverse(r[1]),reverse(r[0])],upper['nodes'][0])
    fork(upper,4,r[11:],upper['nodes'][1])
    # Carry the original graded foot of the T at F061.
    top=next(e for e in g.edges if e['id']=='F047:limit')
    outline=top.pop('junction')
    top['rows'][1]=reverse(a)
    upper['rows'][1]=b
    # F054/F052: the dark lane narrows *inside* the mapped 2201
    # edges. Follow the east gutter, asphalt and west verge separately
    # from the crest back down to the apron. All remain walkable.
    # At each section: east gutter and asphalt insets from the east,
    # west inset from the west, in metres along the oblique section.
    margins=np.array([
        (1, .025,.13,.43),
        (3, .06,.62,.33),
        (6, .10,1.23,.23),
        (9, .12,1.68,.12),
        (13,.20,1.85,.07),
        (16,.27,1.89,.06),
        (19,.34,1.84,.07),
        (22,.45,1.90,.08),
        (25,.59,1.92,.09),
        (28,.67,1.81,.16),
        (31,.56,1.68,.22),
        (34,.46,1.53,.29),
        (37,.39,1.28,.36),
        (40,.23,.88,.33),
        (43,.045,.40,.12),
        (46,.035,.19,.05),
        (49,.06,.27,.04),
        (52,.34,.53,.035),
        (55,.39,.64,.025),
        (58,.24,.49,.02),
        (61,.10,.25,.02)])
    inset=PchipInterpolator(margins[:,0],margins[:,1:])(np.arange(1,62))
    bank=[None]*len(upper['rows'])
    for i,(drain,lane,verge) in enumerate(inset,1):
        row=upper['rows'][i]
        w=np.linalg.norm(np.subtract(row[5:7],row[3:5]))
        bank[i]=np.round([drain/w,lane/w,1-verge/w],5).tolist()
    upper.update(bank_cuts=bank,bank_shades=[.40,.51,.64,.51])
    upper['source']+=' / F047 F052 F054 east gutter and paved edges estimated'
    top.update(paving=[[*pt,h] for pt,h in zip(outline,[a[2],a[2],112.94,112.94,b[2],b[2]])],
               paving_center=top['rows'][0][:3],paving_sides=[1,3,5])
    # F047 north: asphalt turns away from the gravel apron. Split
    # each fan sector in its own plane, including both shared mouths.
    outline3=np.asarray(top['paving'])
    hub=np.asarray(top['paving_center'])
    a,b,c,d,e,f=outline3
    def mix(p,q,fraction):
        return p+(q-p)*fraction
    outer=mix(f,e,1-bank[1][2])
    inner=mix(f,hub,.119)
    near=mix(a,hub,.228)
    far=mix(a,b,.203)
    top.update(paving_panels=[[shade,np.asarray(points).tolist()] for shade,points in [
        (.51,[outer,f,inner]), (.64,[hub,e,outer,inner]),
        (.51,[inner,f,a,near]), (.64,[hub,inner,near]),
        (.51,[near,a,far]), (.64,[hub,near,far,b]),
        (.64,[hub,b,c]), (.64,[hub,c,d]), (.64,[hub,d,e])]],
        bank_cuts=[None,[.203],[.217],[.221]],bank_shades=[.51,.64])
    top['source']+=' / F047 north apron and fork estimated near coverage limit'
    parking=edge('F060:drive','찻길')
    apron(parking,0,[],upper['nodes'][0])
    attach_end(parking,fork,2,parking['rows']+cuts([
        (91.82,320.09,95.76,320.03,111.88),
        (92.08,321.56,96.46,321.41,112.06),
        (92.4,323.14,96.91,323.05,112.27),
        (92.74,324.60,97.17,324.37,112.40),
        (92.84,325.90,97.54,325.96,112.51),
        (92.47,327.61,98.02,327.50,112.64),
        (91.96,329.13,98.27,329.54,112.74),
        (91.59,330.56,98.41,331.48,112.83),
        (91.62,331.65,98.24,333.34,112.87),
        (91.97,332.67,97.92,334.88,112.92),
        (92.76,333.90,97.23,336.35,112.94)]))
    # F047 east: parking opens beyond the light pole. Keep the drive
    # through the junction and grade its outer apron separately. At
    # x=103.18 the 2201 line turns north into the wooded bank.
    lip=[r[5:7]+[r[2]] for r in parking['rows'][6:-1]]
    rim=[[103.18,334.83,112.82],[103.93,334.45,112.78],
         [104.49,333.92,112.74],[104.81,333.29,112.72],
         [104.94,332.52,112.71],[105.12,329.64,112.65],
         [105.13,326.78,112.49],[104.98,325.76,112.44],
         [104.56,325.08,112.41],[103.92,324.67,112.39],
         [102.99,324.55,112.39],[100.2,324.80,112.42],
         [98.84,325.03,112.44],[98.12,325.41,112.47]]
    parking.update(paving=lip+rim,paving_center=[103.7,330.3,112.706],
                   separate_plaza_cut=True,paving_sides=list(range(len(lip)-1,len(lip+rim))))


def gutter(edges,houses):
    carport(houses)
    south_lot(next(e for e in edges if e['id']=='road14'),
              next(e for e in edges if e['id']=='road14:hotel'))
    upper=next(e for e in edges if e['id']=='road14:north')
    rows=upper['rows']
    start=next(i for i,r in enumerate(rows) if r[:2]==[85.181,330.077])
    upper['source']+=' + F052 gutter near B1932 estimated'
    # F052 shows the drain continuing past the corner. Restore the
    # east shoulder after the footprint clip and hotel approach split.
    for row,bank in zip(rows[start:start+4],[(87.278,328.810),(87.035,328.460),
                                     (86.829,328.063),(86.630,327.656)]):
        row[3:5]=bank
        row[8]=1


def carport(houses):
    # Keep the overhead outline of B1937. The 2025 views show daylight
    # across the south side, not a wall down to the white parking stripe.
    roof=next(b for b in houses if b[0]=='B1937')
    roof[3]=106.86
    houses.append(['B1937:rear',101.86,[[60.76,273.4],[65.35,273.32],
                  [65.62,281.19],[60.93,281.38],[60.76,273.4]],None])


def south_lot(road,bend):
    """Use the stripe as a seam. Connect to the lower lot on its full edge."""
    r=road['rows']
    ring=bend['paving']
    # F100 sees the white line leaving the bottom of the frame just
    # beyond the first lamp, while F104 sees it behind the parked cars.
    end=[(74.47,269.99,70.94,269.63),(74.54,269.60,71.00,269.30),
         (74.61,269.18,71.09,269.04),(74.72,268.75,71.19,268.61),
         (74.85,268.37,71.31,268.19),(74.97,268.14,71.41,267.93),
         (75.10,267.94,71.54,267.61),(75.23,267.73,71.67,267.29),
         (75.36,267.52,71.82,266.93),(75.51,267.31,71.97,266.53),
         (75.63,267.10,72.14,266.13)]
    for i,(x,y,u,v) in enumerate(end,76):
        r[i]=section([x,y],[u,v],r[i][2])
    ring[5],ring[6]=[r[86][5:7]+[r[86][2]],r[86][3:5]+[r[86][2]]]
    hub=bend['paving_center']
    # The drain follows each side of the point below the lamp. The
    # inner margin crosses the existing junction, without a second floor.
    road['bank_cuts'][76:87]=[[f] for f in (.123,.116,.106,.112,.119,.118,.12,.127,.134,.14,.144)]
    ring[7:]=[[76.08,266.40,103.30],[76.78,265.56,103.24],
              [78.42,264.98,103.12],[80.12,264.31,102.98]]
    inner=[(np.array([*r[86][3:5],r[86][2]])*(1-road['bank_cuts'][86][0])+
                    np.array([*r[86][5:7],r[86][2]])*road['bank_cuts'][86][0]).tolist(),
           [75.39,266.14,103.26],[76.45,265.10,103.19],
           [78.11,264.45,103.09],[79.93,263.79,102.93],ring[0]]
    panels=[[.64,[hub,a,b]] for a,b in zip(ring[:5],ring[1:6])]
    panels.append([.64,[hub,ring[5],inner[0]]])
    for i,(a,b) in enumerate(zip(inner,inner[1:])):
        panels.append([.64,[hub,a,b]])
        frame=[a,ring[6+i],ring[(7+i)%len(ring)]]
        if i<4:frame.append(b)
        panels.append([.48,frame])
    # West of the painted curve, level with the drive along its whole length.
    # Stop short of the shutter and the private rear of the carport.
    x=PchipInterpolator([266.13,267.9,269.76,271.8,273.38,276.65,278.72,279.43,280.7,281.11],
                        [66.91,66.38,66.26,66.16,66.08,66.44,66.68,69.44,69.59,71.29])
    stripe=[row[5:7]+[row[2]] for row in r[52:87]]
    edge=[stripe[0]]+[[round(float(x(y)),3),y,z] for _,y,z in stripe[1:]]
    edge[1]=[71.13,280.87,104.467]
    for i in range(1,len(edge)):
        panel=[edge[i],edge[i-1],stripe[i-1],stripe[i]]
        if i==1:panel.pop(1)
        panels.append([.53,panel])
    panels.append([.53,[ring[4],edge[-1],stripe[-1]]])
    # The stripe fades beyond the last complete road section. Keep the
    # return on the same triangle plane without a sharp point in the drive.
    _,(center,heel,tip)=panels[4]
    plane=np.linalg.solve([[x,y,1] for x,y,z in (center,heel,tip)],
                          [p[2] for p in (center,heel,tip)])
    curve=[heel]+[[x,y,float(plane@[x,y,1])] for x,y in
                  [(71.17,264.27),(71.86,264.45),(72.23,264.65),
                   (72.43,264.90),(72.48,265.15),(72.42,265.47)]]+[tip]
    panels[4]=[.64,[center,*curve]]
    panels.append([.53,[heel,*curve[:0:-1]]])
    bound=ring[:5]+edge[::-1]+stripe[1:]+ring[6:]
    road["end_mouth"]=len(bound)-6
    bend["open_sides"]=[0,2,road["end_mouth"]]
    bend.update(paving=bound,paving_panels=panels,
                paving_sides=[*range(3,5+len(edge)-1),*range(len(bound)-5,len(bound))])
    bend['source']+=' / F100 F101 F104 F108 F110 parking curve, garage and lamp, depth under roof estimated'
