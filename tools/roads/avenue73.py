"""Road 73. Measure s along the rail; positive offsets face the railway."""
import numpy as np

ORIGIN=np.array([310.77,121.76])
ALONG=np.array([38.903,18.072])
ALONG/=np.linalg.norm(ALONG)
FRAME=np.array([ALONG,ALONG[::-1]*[-1,1]])

# s, grassy edge, inside of the drain, north and south toes, outer pavement.
# The shop side stops short of the proxy footprints. The parking aisle
# behind the tactile strip isn't part of the street.
PROFILE=np.array([
    [3.13,7.18,6.18,5.26,-3.523,-7.19],
    [4.47,6.867,6.251,5.341,-3.511,-7.31],
    [6.43,6.854,6.261,5.394,-3.447,-7.38],
    [8.83,6.827,6.272,5.372,-3.398,-7.424],
    [11.78,6.817,6.236,5.339,-3.392,-7.46],
    [14.57,6.841,6.277,5.375,-3.37,-7.487],
    [15.6,6.835,6.291,5.374,-3.349,-7.48],
    [17.04,6.818,6.27,5.408,-3.314,-7.477],
    [18.91,6.822,6.264,5.423,-3.355,-7.442],
    [20.64,6.887,6.253,5.406,-3.351,-7.385],
    [22.14,6.895,6.293,5.428,-3.328,-7.317],
    [23.68,6.867,6.30,5.407,-3.337,-7.294],
    [25.06,6.87,6.28,5.42,-3.39,-7.31],
    [27.82,6.776,6.21,5.389,-3.366,-7.428],
    [30.28,6.743,6.16,5.417,-3.416,-7.447],
    [32.62,6.79,6.24,5.419,-3.487,-7.47],
    [34.21,6.803,6.24,5.368,-3.557,-7.51],
    [36.34,6.724,6.19,5.294,-3.626,-7.486],
    [38.54,6.79,6.22,5.238,-3.753,-7.43],
    [39.87,6.82,6.266,5.27,-3.773,-7.434],
    [41.29,6.839,6.285,5.296,-3.765,-7.471],
    [42.31,6.812,6.235,5.295,-3.809,-7.487],
    [43.54,6.801,6.161,5.277,-3.85,-7.457],
    [45.31,6.83,6.204,5.29,-3.838,-7.398],
    [46.79,6.854,6.245,5.316,-3.811,-7.357],
    [48.53,6.788,6.24,5.29,-3.865,-7.283],
    [50.75,6.425,5.958,4.993,-3.933,-7.16]])


def local(p):
    return (np.asarray(p)[...,:2]-ORIGIN)@FRAME.T


def fit(by):
    if 'road73:rail' not in by:return
    west,east=by['road73'],by['road73:rail']
    # End of the high rail curb as seen back from N147 and N153.
    a,b=np.array(east['rows'][1][3:7]).reshape(2,2)
    t0,t1=local([a,b])[:,1]
    rim=np.round(a+(b-a)*((6.425-t0)/(t1-t0)),6).tolist()
    east['rows'][1][5:7]=rim
    east['junction'][1]=rim
    # The last cut is shared. Work in increasing chainage until both
    # profiles are complete, then turn back for the opposing graph edge.
    join=len(west['rows'])-1
    rows=west['rows']+[[*r[:3],*r[5:7],*r[3:5],*r[7:]] for r in east['rows'][-2:0:-1]]
    original=np.array(rows[join:])
    station=local(original)[:,0]
    for s in (43.73,44.94,45.39,45.79,47.51,48.51,49.71):
        t=np.searchsorted(station,s)
        u=(s-station[t-1])/(station[t]-station[t-1])
        a,b=original[t-1],original[t]
        rows.append([*np.round(a[:7]+u*(b[:7]-a[:7]),6),0,1])
    rows.sort(key=lambda r:local(r)[0])
    shades=[.43,.56,.49,.32,.64,.35,.53]
    cuts=[None]*len(rows)
    sides=[[r[2],r[2]] for r in rows]
    levels=[None]*len(rows)
    for i,r in enumerate(rows):
        s=local(r)[0]
        if i==0:continue
        z=r[2]
        north,drain,left,right,south=[np.interp(s,PROFILE[:,0],values) for values in PROFILE.T[1:]]
        if i==len(rows)-1 or cuts[i-1] is None:
            north=local(r[3:5])[1]
            south=local(r[5:7])[1]
            taper=float(i==len(rows)-1)
        else:
            for j,value in [(3,north),(5,south)]:
                along=local(r[j:j+2])[0]
                r[j:j+2]=list(np.round(ORIGIN+[along,value]@FRAME,5))
            r[8]=1
            taper=np.interp(s,[3.13,5.3],[0,1])
        # Independent returns at the two post gaps. The red bridging
        # plate is shallow. No flight of steps across either entrance.
        n=taper*np.interp(s,[4.,7.,11.2,14.6,16.8,20,24.2,27.6,30,33.2,35.4,39,41,43,47,49],
                          [.137,.158,.169,.195,.209,.198,.204,.202,.196,.206,.209,.187,.181,.199,.204,.193])
        h=taper*np.interp(s,[4,5.7,7.5,10.3,13.41,14.46,14.96,17.37,18.82,19.36,20.51,22.87,24,27.8,28.48,30.6,33.8,34.85,35.45,37.9,40,41.15,
                             41.76,42.32,44.94,45.39,45.79,47.5,49],
                          [.067,.095,.102,.101,.094,.073,.032,.021,.026,.067,.092,.087,.08,.096,.04,.042,.047,.047,.107,.079,.086,.089,
                           .068,.032,.034,.053,.109,.11,.088])
        a=z+n
        b=z+h
        x=[drain,left+.164,left+.014,left,right,right-.016]
        cuts[i]=[round((north-t)/(north-south),7) for t in x]
        levels[i]=[round(v,5) for v in (a-.028*taper,a-.014*taper,a,z,z,b)]
        sides[i]=[round(a-.023*taper,5),round(b+.017*taper,5)]
    west.update(rows=rows[:join+1],side_heights=sides[:join+1],
                bank_cuts=cuts[:join+1],bank_levels=levels[:join+1],bank_shades=shades,flush_end=True)
    def reverse(items):
        return [v[::-1] for v in items[:join-1:-1]]
    end=east['rows'][0]
    east.update(rows=[end]+[[*r[:3],*r[5:7],*r[3:5],*r[7:]] for r in rows[:join-1:-1]],
                side_heights=[[end[2]]*2]+reverse(sides),bank_levels=[None]+reverse(levels),
                bank_cuts=[None]+[[round(1-t,7)for t in v] for v in reverse(cuts)],
                bank_shades=shades[::-1],flush_end=True)
    for e in (west,east):
        e.update(estimated=True,source=e['source']+' / N156 N157 N158 N161 N162 N164 N168 N173 N177 N181: paired curbs, drain and entrances. Heights and occluded limits estimated.')
