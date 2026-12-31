"""N228 and N231: the drain runs past the high side of the steps."""
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s
from west_turn import set_rows


def slope(west,flight,nodes,ring):
    """From the N243 grate to the lower LN119 landing, in travel order."""
    import numpy as np
    from scipy.interpolate import PchipInterpolator, CubicSpline
    # Outer drain and fence toes, level and margins to the dark paving.
    # The striped pavement narrows on the inside of the first bend.
    # Between sight lines the two camera baselines disagree by ~3 m.
    stations=np.array([
        [129.935,98.108,130.858,97.110,26.972,.19,.28],
        [130.574,98.63,131.431,97.623,26.843,.16,.25],
        [131.16,99.194,132.00,98.10,26.746,.15,.23],
        [131.63,99.62,132.49,98.52,26.656,.15,.23],
        [132.31,100.18,133.15,99.06,26.505,.14,.24],
        [133.02,100.74,133.84,99.61,26.342,.13,.23],
        [133.67,101.20,134.39,100.07,26.180,.13,.25],
        [134.16,101.52,134.91,100.41,26.061,.12,.26],
        [134.70,101.81,135.36,100.70,25.937,.12,.28],
        [135.17,102.01,135.73,100.98,25.837,.12,.27],
        [135.64,102.22,136.12,101.29,25.730,.11,.19],
        [136.14,102.47,136.64,101.62,25.610,.11,.14],
        [136.80,102.91,137.29,102.01,25.423,.13,.14],
        [137.47,103.42,138.00,102.43,25.220,.16,.20],
        [138.06,103.85,138.65,102.79,25.049,.19,.26],
        [138.68,104.22,139.19,103.05,24.898,.21,.29],
        [139.27,104.47,139.76,103.27,24.760,.22,.30],
        [139.99,104.76,140.45,103.49,24.586,.22,.30],
        [140.77,104.99,141.15,103.67,24.419,.21,.29],
        [141.55,105.17,141.89,103.85,24.278,.19,.27],
        [142.26,105.28,142.59,103.99,24.151,.18,.26],
        [142.94,105.36,143.16,104.12,24.021,.19,.26],
        [143.60,105.46,143.72,104.22,23.941,.22,.24],
        [144.10,105.53,144.13,104.24,23.856,.25,.23],
        [144.53,105.59,144.48,104.18,23.786,.27,.12],
        [145.02,105.60,144.83,104.05,23.745,.29,.09],
        [145.46,105.52,145.11,103.89,23.705,.29,.09],
        [145.79,105.33,145.25,103.72,23.697,.21,.10],
        [146.00,105.01,145.37,103.49,23.688,.16,.12],
        [146.25,104.55,145.45,103.19,23.675,.14,.13],
        [146.47,104.11,145.55,102.90,23.659,.13,.12],
        [146.72,103.67,145.68,102.63,23.650,.12,.11],
        [146.91,103.32,145.81,102.41,23.643,.11,.10],
        [146.99,103.16,145.88,102.31,23.640,.11,.10],
        [*ring[7],*ring[6],23.64,.11,.10]])
    # Use the actual knot distances. Retain the last contact on the
    # shared apron and keep both banks coincident with the mesh cuts.
    center=.5*(stations[:,:2]+stations[:,2:4])
    t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(center,axis=0),axis=1))]
    parts=np.ceil(np.diff(t)/.36).astype(int)
    # The inside corner at the transverse grate is only a few
    # decimetres long. Sample its changing tangent on both sides.
    parts[25:30]=[3,5,5,3,2]
    sample=np.concatenate([np.linspace(a,b,n,endpoint=False)
                           for a,b,n in zip(t,t[1:],parts)]+[t[-1:]])
    fitted=PchipInterpolator(t,stations)(sample)
    fitted[:,:4]=CubicSpline(t,stations[:,:4],bc_type='natural')(sample)
    rows=west['rows'][:1]
    cuts=[None]
    for x,y,u,v,z,l,r in fitted:
        a,b=np.array([x,y]),np.array([u,v])
        width=np.linalg.norm(a-b)
        cuts.append([round(l/width,5),round(1-r/width,5)])
        rows.append(s(a,b,z,center=(a+b)*.5+(l-r)*.5*(b-a)/width))
    cap(nodes,west,ring,6,rows[:-1])
    west['bank_cuts']=cuts+[None]
    # The LN136 shared paving uses the same mouth as this slope.
    first=rows[1]
    flight['paving'][2:4]=[first[k:k+2]+[first[2]] for k in (5,3)]


def fit(g,nodes,houses):
    by={e['id']:e for e in g.edges}
    if 'R44w' not in by:return
    west,north,east=[by[k] for k in ('R38','LN119','R44w')]
    # N231 looks past the drain onto a landing between two houses.
    # Limit the outline correction to the two corners facing the stairs.
    blocks={house[0]:house for house in houses}
    # N231 and N236 both see B2361 near eye level, not below R44w.
    # Use the ridge elevation as the top of its clearance block.
    blocks['B2361'][1]=25.35-5
    roof=blocks['B2360'][2].copy()
    roof[1:2]=[[148.659,102.835],[148.436,103.653],[147.514,105.829]]
    blocks['B2360'][2]=roof
    wall=blocks['B2351'][2]
    tip=[145.456,106.325]
    blocks['B2351'][2]=[tip,[145.472,105.690],[143.821,105.610],*wall[1:-1],
                         [144.330,106.940],tip]
    j=east['nodes'][0]
    src='N228 h090 + N231 h000/045/090 + B2360 + DEM1 / drain and noses estimated'
    # The drain crosses the slope, not the upper landing. Join the two
    # near-parallel arms at the orange cover before the tiled roof.
    relocate(g,nodes,j,[147.44,102.46,23.64])
    ring=[[148.61,102.33],[148.38,100.76],[147.84,100.82],
          [147.29,101.00],[146.77,101.30],[146.34,101.68],
          [145.94,102.24],[147.03,103.03],[147.06,103.04],
          [148.337,103.190],[148.38,102.931],[148.44,102.65]]
    arm=junction(g,nodes[j],ring,src,[0,6,8])
    arm(east,0,east['rows'][32:],east['nodes'][1])
    set_rows(east,east['rows'],src+' / pilot GSI east')
    slope(west,by['LN136'],nodes,ring)
    from tile_return import landing
    landing(by["R39"],west,by["LN136"])
    set_rows(west,west['rows'],'N243/240/228 outer and asphalt banks, middle interpolated / '+src)
    # The cat is standing on an uninterrupted platform. Keep the higher
    # stairs back in the gap between the houses, away from the lower run.
    # Occluded turn. Ease the lane_net spine onto N231 without
    # treating the measured aperture through the foliage as a width.
    rows=north['rows'][:82]
    for x,y,dx,dy,z in [
        (140.645,113.670,.486,.470,28.126),
        (140.993,113.353,.462,.489,27.984),
        (141.412,113.042,.416,.519,27.843),
        (141.864,112.757,.371,.538,27.701),
        (142.334,112.496,.335,.548,27.560),
        (142.813,112.241,.310,.543,27.419),
        (143.285,111.984,.300,.517,27.278),
        (143.743,111.706,.317,.477,27.136),
        (144.180,111.387,.360,.426,26.995),
        (144.564,111.008,.420,.357,26.854)]:
        rows.append(s((x+dx,y+dy),(x-dx,y-dy),z,1))
    # N231. Bottom two faces visible, above them only the lip.
    # Last five distant marks are candidates; keep the same count.
    for x,y,dx,dy,z in [
        (144.863,110.578,.488,.262,26.711),
        (145.044,110.306,.514,.221,26.572),
        (145.175,110.012,.525,.177,26.420),
        (145.290,109.738,.522,.143,26.288),
        (145.365,109.481,.513,.119,26.158),
        (145.438,109.190,.508,.091,26.011),
        (145.485,108.925,.508,.077,25.906),
        (145.532,108.643,.508,.061,25.757),
        (145.570,108.359,.520,.074,25.639),
        (145.610,108.094,.530,.086,25.475)]:
        rows.append(s((x+dx,y+dy),(x-dx,y-dy),z,1))
    rows.extend([s([146.526,107.541],[145.159,107.214],25.400),
                 s([146.924,106.785],[145.534,106.332],25.236),
                 s([147.286,106.040],[145.830,105.450],25.120)])
    # Clockwise downhill in map space. Each lip follows the house on
    # one side and the exposed stair stringer on the other.
    # The last face splays towards the house. N231 at 135° shows
    # the corner beyond the stain visible at 45°. Its sill slopes up
    # to the house in N236, with a triangular apron before the street.
    noses=[
        ((147.433,105.769),(146.027,105.109),25.120,.125),
        ((147.524,105.485),(146.140,104.887),24.969,.122),
        ((147.617,105.212),(146.256,104.650),24.808,.111),
        ((147.718,104.942),(146.376,104.404),24.645,.113),
        ((147.821,104.693),(146.498,104.172),24.480,.120),
        ((147.927,104.450),(146.626,103.939),24.309,.115),
        ((148.041,104.216),(146.756,103.735),24.143,.118),
        ((148.164,103.986),(146.886,103.543),23.976,.136),
        ((148.273,103.565),(147.041,103.344),23.833,.145)]
    for a,b,top,face in noses:
        rows.append(s(a,b,top-face,1))
    rows.append(s([148.305,103.384],[147.046,103.191],23.664))
    cap(nodes,north,ring,8,rows)
    set_rows(north,north['rows'],'N167/171/178 + GSI / '+src+
             ' / N178 paired with N171 door, exposed margins only, rows 8/22 uncertain, level and scale estimated, N231 upper 10 candidate lips, N228/231/236 lower 9 + sloped last toe, outline and scale estimated, hidden stretch estimated')
    cuts=north['rows']
    faces=[0]+[round(abs(b[2]-a[2]),3) if b[7] else 0
               for a,b in zip(cuts,cuts[1:])]
    faces[100:102]=[.118,.149]
    faces[-12:-3]=[q[3] for q in noses]
    north['riser_m']=faces
    heights=[[row[2]]*2 for row in cuts]
    heights[-4]=[23.723,23.653]
    heights[-3]=[23.680,23.648]
    north['side_heights']=heights
