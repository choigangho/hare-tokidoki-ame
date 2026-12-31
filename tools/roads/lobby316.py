"""End of the surveyed coastal street. No continuation across the crop."""
import numpy as np
from court330 import geo, local

# Along street, inland kerb and paint, sea paint and kerb, north/south
# limits. The garage to the south opens up beyond the tiled footway.
PROFILE=np.array([
    (12.42,3.789,2.27,-3.77,-5.059,7.33,-7.523),
    (13.46,3.687,2.251,-3.796,-5.145,6.95,-7.771),
    (14.875,3.742,2.291,-3.747,-5.169,6.465,-7.736),
    (15.42,3.735,2.317,-3.705,-5.157,6.452,-7.717),
    (16.622,3.789,2.353,-3.68,-5.138,6.394,-7.716),
    (17.44,3.85,2.373,-3.617,-5.131,6.364,-11.451),
    (18.537,3.883,2.389,-3.579,-5.132,6.353,-11.478),
    (19.447,3.898,2.403,-3.562,-5.142,6.393,-11.552),
    (20.53,3.945,2.422,-3.551,-5.068,6.497,-11.571),
    (21.253,3.975,2.425,-3.56,-5.12,6.547,-11.586),
    (22.515,4.034,2.39,-3.59,-5.246,6.609,-11.627),
    (23.399,4.027,2.354,-3.637,-5.257,6.66,-8.057),
    (24.573,3.986,2.307,-3.676,-5.264,6.711,-8.072),
    (25.67,3.831,2.27,-3.702,-5.288,6.765,-8.082),
    (26.993,3.673,2.21,-3.756,-5.36,6.779,-8.117),
    (28.815,3.602,2.128,-3.817,-5.401,6.735,-8.154),
    (30.19,3.553,2.079,-3.869,-5.296,6.716,-8.115)])


# Lift at kerb tops relative to the running surface. The dropped
# southern driveway interrupts the higher edge on both sides.
UP_N=[0,.012,.028,.034,.044,.064,.062,.066,.064,.055,.047,.053,.060,.042,.035,.042,.046]
UP_S=[0,.002,0,.011,.043,.011,0,0,.003,.013,.041,.026,.025,.031,.062,.084,.04]


def landing(road):
    rows=road['rows']
    # West and east ends differ both in setback and in run. Use
    # the outer taper to intersect each end of the higher nose.
    z=2.258
    grade=2.444
    lobby=2.588
    w,e=rows[33][3:5],rows[43][3:5]
    back=[r[3:5] for r in rows[34:43]]
    def along(a,b,v):
        f=(v-local(a)[1])/(local(b)[1]-local(a)[1])
        return np.round((1-f)*np.array(a)+f*np.array(b),8).tolist()
    m=along(w,back[0],6.827)
    n=along(e,back[-1],6.957)
    fronts=[[w+[grade],e+[grade]],[m+[lobby],n+[lobby]],[back[0]+[lobby],back[-1]+[lobby]]]
    panels=[]
    # The approach grade changes along the lip. Share each vertex
    # with the kerb rather than laying a slab over a sloping sidewalk.
    strips=[]
    for j in range(33,44):
        row=rows[j]
        f=road['bank_cuts'][j][0]
        a,b=np.reshape(row[3:7],(2,2))
        p=a+(b-a)*f
        t=(local(p)[0]-21.253)/(25.67-21.253)
        toe=np.array(w)+t*np.subtract(e,w)
        strips.append([p.tolist()+[road['bank_levels'][j][0]],toe.tolist()+[z]])
    for (a,b),(c,d) in zip(strips,strips[1:]):
        panels.append([.64,[a,c,d,b]])
    panels.extend([[.34,[w+[z],e+[z],e+[grade],w+[grade]]],
                   [.615,[w+[grade],e+[grade],n+[grade],m+[grade]]],
                   [.37,[m+[grade],n+[grade],n+[lobby],m+[lobby]]],
                   [.675,[m+[lobby],n+[lobby]]+[p+[lobby]for p in back[::-1]]]])
    for a,b,c in ((w,m,back[0]),(e,n,back[-1])):
        panels.extend([[.38,[a+[grade],b+[grade],b+[z],a+[z]]],
                       [.38,[b+[lobby],c+[lobby],c+[z],b+[z]]]])
    for a,b in zip(back,back[1:]):
        panels.append([.38,[a+[lobby],b+[lobby],b+[z],a+[z]]])
    road['first_bank']=dict(start=33,end=43,panels=panels,
        stairs=dict(lobby=dict(fronts=fronts,observed=['partial','partial'],grade=z)))


def fit(by,houses):
    if 'road81:coast' not in by:return
    road=by['road93']
    road['source']+=' / N316 N333 N324 N309 coastal kerbs, two street risers. Recess depths and clipped ends estimated.'
    r=road['rows']
    levels=[[a[2]]*2 for a in r]
    # The controls closest to the turn set a local bearing. Do not
    # change the shared approach to N340 or move the end node.
    for j in range(14,len(r)):
        row=r[j]
        u,v=local(row)
        u={23:16.722,24:17.247,33:21.253,34:21.682,37:23.012,42:25.196,43:25.67}.get(j,u)
        north,a,b,south,top,bot=[np.interp(u,PROFILE[:,0],y) for y in PROFILE.T[1:]]
        if 34<=j<=42:top=8.373+.1815*(u-21.682)
        if j==44:top=6.794
        if j==45:top=7.26
        if j>=46:top=11.36-.046*(u-27.075)
        if j==23:bot=-7.759
        if 24<=j<=35:bot=-11.512-.023*(u-17.247)
        if j==36:bot=-11.636
        if j==37:bot=-8.041
        row[3:7]=geo(u,top)+geo(u,bot)
        if j<len(r)-1:row[:2]=geo(u,v)
        cuts=np.array([north,a+.125,a,b,b-.122,south])
        road['bank_cuts'][j]=((cuts-top)/(bot-top)).round(9).tolist()
        levels[j]=[round(np.interp(u,[12.42,15,18,20,21.253,25.67,26.6,30.2],
                                   [2.132,2.163,2.201,2.2,2.258,2.258,2.212,2.183]),5),
                   round(np.interp(u,[12.42,16.64,17.33,22.7,23.15,30.19],
                                   [2.132,2.21,2.267,2.294,2.209,2.205]),5)]
        if 33<=j<=43:levels[j][0]=2.258
    road['bank_levels']=[None]+[[row[2]]*6 for row in r[1:]]
    for j in range(14,len(r)):
        u=local(r[j])[0]
        for k,lift in [(0,UP_N),(-1,UP_S)]:
            road['bank_levels'][j][k]=round(r[j][2]+np.interp(u,PROFILE[:,0],lift),5)
    for j in range(46,len(r)):
        levels[j][0]=round(2.389+.003*(j-46),5)
    road['side_heights']=levels
    landing(road)
    for k,_,p,_ in houses:
        if k=='B2624':
            # The forecourt behind the accordion gate is closed.
            p[:2]=[geo(19.66,18.957),geo(15.063,18.767)]
            p[-1]=p[0]
        if k=='B2625':
            p[0:2]=[geo(36.5,11.18),geo(26.96,11.747),geo(26.425,9.66),geo(25.228,9.157),
                    geo(21.509,8.484),geo(21.115,7.398),geo(20.191,7.478)]
        if k=='B2664':
            p[2:4]=[geo(17.084,-11.835),geo(22.941,-11.898)]
    # B2665's centre lies outside the requested rectangle but its
    # street-side corner is still visible from this pavement.
    if not any(h[0]=='B2665' for h in houses):
        from survey import base
        from shapely import Polygon, box
        shape=next(h['poly'] for h in base['buildings'] if h['id']=='B2665')
        clipped=Polygon(shape).intersection(box(-26,-56,380,340))
        houses.append(['B2665',2.33,np.array(clipped.exterior.coords).round(6).tolist(),None])
