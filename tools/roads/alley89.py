"""Section across road 89, from the rail road into the covered street."""
import numpy as np
from avenue73 import FRAME, ORIGIN, local

# Distance inland from the rail axis (positive to the south), outer
# west, paving west, paving east, toe, outer east, height of sill.
# Services and parked cycles mask parts of the paving, not its full width.
SECTIONS=[
    (7.578,54.164,54.82,57.19,57.25,57.31,0),
    (7.668,54.224,54.918,57.172,57.245,57.302,0),
    (8.14,54.165,54.916,57.155,57.18,57.287,0),
    (8.61,54.119,54.854,57.14,57.165,57.269,0),
    (8.87,54.105,54.682,57.12,57.152,57.261,0),
    (9.18,54.102,54.441,57.055,57.087,57.245,0),
    (9.334,54.09,54.399,56.98,57.019,57.241,0),
    (9.371,54.089,54.39,56.976,57.012,57.24,.151),
    (9.665,54.084,54.339,56.966,57.007,57.23,.15),
    (9.868,54.077,54.285,56.959,56.994,57.22,.161),
    (9.902,54.076,54.279,56.965,57.013,57.219,0),
    (10.192,54.05,54.303,56.961,57.02,57.21,0),
    (10.296,54.046,54.314,56.925,56.968,57.206,0),
    (10.338,54.044,54.32,56.92,56.96,57.205,.153),
    (10.782,54.019,54.364,56.906,56.957,57.187,.161),
    (11.153,54.004,54.381,56.888,56.937,57.178,.177),
    (11.414,53.999,54.401,56.882,56.929,57.159,.183),
    (11.451,53.998,54.403,56.856,56.942,57.158,0),
    (11.95,53.995,54.368,56.869,57.012,57.146,0),
    (12.92,53.982,54.447,56.834,57.013,57.11,0),
    (13.672,53.96,54.365,56.785,56.90,57.063,0),
    (14.932,53.958,54.267,56.584,56.752,57.018,0),
    (16.08,53.913,54.195,56.406,56.69,56.962,0),
    (17.24,53.89,54.204,56.428,56.623,56.943,0),
    (18.525,53.846,54.225,56.476,56.63,56.809,0),
    (19.98,53.765,54.309,56.46,56.594,56.736,0),
    (20.81,53.738,54.36,56.441,56.577,56.687,0),
    (21.536,53.694,54.352,56.406,56.542,56.665,0),
    (22.184,53.64,54.308,56.344,56.448,56.636,0),
    (22.232,53.633,54.302,56.364,56.517,56.632,.19),
    (22.895,53.615,54.162,56.337,56.493,56.598,.20),
    (23.72,53.556,54.097,56.262,56.439,56.546,.196),
    (24.57,53.534,54.023,56.198,56.387,56.509,.183),
    (25.224,53.541,53.998,56.16,56.351,56.482,.161),
    (25.266,53.541,53.996,56.156,56.349,56.48,0),
    (26.26,53.55,53.968,56.059,56.231,56.442,0),
    (27.204,53.571,53.995,56.118,56.215,56.394,0),
    (27.676,53.581,54.02,56.091,56.204,56.353,0),
    (28.18,53.59,53.966,55.818,55.984,56.131,0)]


def fit(by):
    if 'road89:0' not in by:return
    head,tail=by['road89:0'],by['road89:2']
    old=np.array(head['rows'][1:]+tail['rows'][-2:0:-1])
    # Retain the surveyed longitudinal grade and both ends of the
    # shared route. The skew drain uses a separate section on each side.
    distance=-local(old)[:,1]
    profiles=[]
    def xy(s,d):
        return np.round(ORIGIN+[s,-d]@FRAME,6).tolist()
    for i,(d,w,l,r,foot,e,h) in enumerate(SECTIONS):
        center=np.round([np.interp(d,distance,old[:,j])for j in range(3)],6).tolist()
        skew={7.668:.016,27.204:.158,27.676:.164}.get(d,.0)
        row=center+xy(w,d-skew)+xy(e,d+skew)+[0,1]
        if d==11.153:row[:3]=head['rows'][-1][:3]
        if i in (0,len(SECTIONS)-1):
            src=head['rows'][1] if i==0 else tail['rows'][1]
            row=src[:3]+src[5:7]+src[3:5]+src[7:] if i==0 else src[:]
            w,e=local(np.array(row[3:7]).reshape(2,2))[:,0]
        z=row[2]
        fractions=np.round((np.array([l,r,foot,foot+.014])-w)/(e-w),7).tolist()
        assert min(np.diff([0,*fractions,1]))>0
        levels=[z,z,z,round(z+h,6)]
        sides=[z,round(z+h,6)]
        profiles.append((row,fractions,levels,sides))
    split=next(i for i,s in enumerate(SECTIONS) if s[0]==11.153)
    shades=[.51,.64,.53,.39,.59]
    for edge,series,rev in ((head,profiles[:split+1],True),(tail,profiles[:split-1:-1],False)):
        start=edge['rows'][0]
        edge.update(rows=[start],bank_cuts=[None],bank_levels=[None],side_heights=[[start[2]]*2],
                    bank_shades=shades[::-1] if rev else shades,flush_end=True)
        for row,fractions,levels,sides in series:
            if rev:
                row=row[:3]+row[5:7]+row[3:5]+row[7:]
                fractions=[round(1-t,7) for t in fractions[::-1]]
                sides=sides[::-1]
                levels=levels[::-1]
            edge['rows'].append(row)
            edge['bank_cuts'].append(fractions)
            edge['bank_levels'].append(levels)
            edge['side_heights'].append(sides)
        edge['source']+=' / N166 N170 N176 N188 N194 N205 stone edges. Threshold extent estimated.'
        edge['width_source']='Street edges bounded by GSI footprints. Paving separately sampled.'
        edge['height_source']='Existing junction heights. Stone and brick sills from paired rays. South plinth estimated.'
    tail.update(cross_drains=[3],cross_shade=.34)
