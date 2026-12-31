"""The dropped crossing between the rail subway and N166, in road 73 axes."""
import numpy as np
from avenue73 import local, ORIGIN, FRAME


def plan(s,t):
    return np.round(ORIGIN+[s,t]@FRAME,6).tolist()


def section(edge,idx):
    row=edge['rows'][idx]
    a,b=np.array(row[3:7]).reshape(2,2)
    profile=np.r_[0,edge['bank_cuts'][idx],1]
    heights=[edge['side_heights'][idx][0],*edge['bank_levels'][idx],edge['side_heights'][idx][1]]
    return np.c_[a+(b-a)*profile[:,None],np.round(np.array(heights)-row[2],6)]


def fit(by):
    if 'road73:rail' not in by:return
    owner=by['road73:rail']
    mouth=owner['junction']
    # The photographed upper opening flares west, while the first
    # visible step below is already confined between the abutments.
    mouth[2],mouth[3]=plan(61.256,6.84),plan(63.565,6.85)
    def connect(edge,i):
        row=edge['rows'][1]
        row[:2]=np.mean(mouth[i:i+2],axis=0).round(6).tolist()
        row[3:7]=mouth[i]+mouth[i+1]
    connect(by['railpass:s'],2)
    by['railpass:s']['source']+=' / N140+N146 splayed landing. Flight not widened.'
    # The street narrows after the curve, beside B2595. Keep both
    # building footprints and the axis of the alley beyond this cut.
    mouth[6],mouth[7]=plan(57.436,-7.053),plan(54.275,-7.411)
    spur=by['road89:0']
    connect(spur,6)
    spur['source']+=' / N166 corner, east toe constrained by B2595'
    north_end=by['road88']
    reverse=by['road88:east']
    shades=[.43,.56,.49,.32,.64,.35,.53]
    # Stations 64-66. Match the opposing sections on the seam exactly.
    for e,back in [(north_end,False),(reverse,True)]:
        e.update(bank_levels=[None],side_heights=[[e['rows'][0][2]]*2],
                 bank_cuts=[None],bank_shades=shades[::-1] if back else shades,flush_end=True)
        for idx,r in enumerate(e['rows'][1:],1):
            a,b=local(np.array(r[3:7]).reshape(2,2))[:,1]
            if back:a,b=b,a
            if idx==2:n,s,dh,h,dr=5.025,-4.067,.151,.036,6.479
            elif not back:n,s,dh,h,dr=5.013,-4.041,.063,.031,6.526
            else:n,s,dh,h,dr=5.054,-4.108,0.,0.,6.501
            cuts=[(a-t)/(a-b) for t in [dr,n+.168,n+.016,n,s,s-.018]]
            offsets=[dh*.84,dh*.92,dh,0,0,h]
            lips=[dh*.86,h*1.12]
            if back:
                cuts=[1-v for v in cuts[::-1]]
                offsets.reverse()
                lips.reverse()
            e['bank_cuts'].append(np.round(cuts,7).tolist())
            e['bank_levels'].append(np.round(np.array(offsets)+r[2],5).tolist())
            e['side_heights'].append(np.round(np.array(lips)+r[2],5).tolist())
        e['source']+=' / N140 and N146 rail curb. End taper estimated.'
    # All vertices of the patch are relative to the four-way junction.
    parts,levels,grays=[],[],[]
    def panel(shade,*points):
        parts.append([list(p[:2]) for p in points])
        levels.append([round(float(p[2]),6) for p in points])
        grays.append(shade)
    west=section(owner,1)[::-1]
    east=section(north_end,1)
    stations=local(mouth)
    def apron(s,t,dr,rise,back):
        i=1 if s<=stations[2,0] else 2 if s<=stations[3,0] else 3
        f=(s-stations[i,0])/(stations[i+1,0]-stations[i,0])
        outside=np.array(mouth[i])+f*(np.array(mouth[i+1])-mouth[i])
        return [[*outside,back],[*plan(s,dr),rise*.84],[*plan(s,t+.165),rise*.91],
                [*plan(s,t+.015),rise],[*plan(s,t),0.]]
    # The high face disappears at the zebra. Keep the back of the
    # landing flush with the subway. Do not insert a speculative step.
    north=[west[:5].tolist()]
    for row in [
            (51.86,4.861,5.956,.188,.164),(53.56,4.83,5.97,.202,.18),
            (54.86,4.815,6.05,.211,.186),(55.51,4.84,6.112,.21,.18),
            (56.42,4.864,6.123,.156,.149),(57.27,4.894,6.378,.067,.101),
            (57.91,4.943,6.328,.029,.081),(59.87,5.043,6.285,.023,.05),
            (60.96,5.033,6.262,.026,.02),(stations[2,0],5.008,6.245,.029,0.),
            (63.26,5.01,6.231,.032,0.),(stations[3,0],5.018,6.39,.047,0.)]:
        north.append(apron(*row))
    north.append(east[:5].tolist())
    skirt=[]
    for i,(a,b) in enumerate(zip(north,north[1:])):
        for j in range(4):
            panel(shades[j],a[j],b[j],b[j+1],a[j+1])
        if a[0][2] or b[0][2]:skirt.append([a[0],b[0]])
    # Each return follows a different side of the tactile paving. Fan
    # from the backs of the pavements so no panels overlap the alley.
    def turn(seed,profile,end):
        toe,top,corner=seed[5:].tolist()
        bank=[toe]
        for s,t,h in profile:
            p=[*plan(s,t),0.]
            q=[*(np.array(p[:2])*.994+np.array(corner[:2])*.006),h]
            panel(.35,toe,p,q,top)
            panel(.53,top,q,corner)
            toe,top=p,q
            bank.append(toe)
        e=[*end,0.]
        panel(.35,toe,e,top)
        panel(.53,top,e,corner)
        if corner[2]:skirt.append([corner,e])
        return bank+[e]
    left=turn(west,[(51.54,-3.97,.079),(52.51,-4.124,.082),
        (53.21,-4.32,.072),(53.53,-4.454,.061),(53.826,-4.613,.04),
        (54.028,-4.782,.027),(54.181,-5.028,.023),(54.255,-5.31,.019),
        (54.295,-5.696,.014),(54.291,-6.516,.012),(54.284,-7.008,.009)],mouth[7])
    right=turn(east,[(62.61,-4.063,.034),(60.87,-4.043,.039),
        (59.41,-3.986,.044),(58.81,-4.016,.049),(58.403,-4.095,.042),
        (58.038,-4.232,.033),(57.75,-4.449,.026),(57.551,-4.71,.021),
        (57.424,-5.03,.018),(57.381,-5.339,.013),(57.379,-5.987,.011),
        (57.432,-6.691,.008)],mouth[6])
    panel(.64,*[a[-1] for a in north],*right,*left[::-1])
    owner.update(junction_parts=parts,junction_grays=grays,junction_rises=levels,
                 junction_skirt=skirt)
    owner['source']+=' / N140 N146 N147 N153 N166 crossing. Slopes estimated.'
