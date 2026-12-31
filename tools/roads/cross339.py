"""N339 zebra and both rounded returns into the N312 level crossing."""
import numpy as np
import shapely as sh
from park433 import local,xy
from curb391 import seam


# s, shop boundary, shop toe, drainage strip, north toe, paved limit.
# The south side does not break off at the crossing. The bus lay-by
# tapers beyond the surveyed curve. Its far end is a provisional tie.
BANKS=np.array([
    [-111.,-12.2,-9.52,.26,4.91,7.48],
    [-108.,-11.5,-8.36,.28,5.07,7.57],
    [-104.,-9.83,-6.85,.31,5.56,7.91],
    [-101.,-8.68,-5.69,.34,5.87,8.12],
    [-99.,-8.14,-5.21,.34,6.05,8.21],
    [-97.4,-7.83,-4.79,.326,6.19,8.266],
    [-95.,-7.64,-4.484,.31,6.327,8.362],
    [-92.53,-7.54,-4.386,.32,6.732,8.55],
    [-90.6,-7.84,-4.308,.325,7.74,8.85],
    [-87.5,-7.965,-4.228,.335,0.,0.],
    [-85.,-7.89,-4.183,.34,0.,0.],
    [-81.5,-7.677,-4.071,.36,0.,0.],
    [-79.7,-7.602,-4.027,.376,7.965,11.01],
    [-78.23,-7.556,-3.991,.396,7.584,9.95],
    [-76.45,-7.707,-3.997,.429,7.445,9.917],
    [-75.2,-8.156,-4.012,.437,7.373,9.959],
    [-73.2,-8.13,-3.963,.456,7.354,9.982],
    [-71.1,-8.117,-3.988,.45,7.402,9.9],
    [-69.86,-8.018,-3.97,.443,7.459,9.815],
    [-69.1,-7.952,-3.89,.441,7.104,9.74],
    [-68.37,-7.89,-3.839,.439,6.814,9.645],
    [-67.44,-7.911,-3.802,.44,6.406,9.484],
    [-66.48,-7.99,-3.79,.444,5.942,9.346],
    [-65.7,-8.076,-3.799,.447,5.62,9.24],
    [-64.86,-8.27,-3.843,.454,5.27,9.038],
    [-64.5,-8.333,-3.852,.456,5.204,8.996]])


def bank(s,j):
    return float(np.interp(s,BANKS[:,0],BANKS[:,j]))


def fit(edges,nodes):
    by={e['id']:e for e in edges}
    if 'N458:front' not in by:return
    west=by['road58:2']
    shades=west['park_sections']['shades']
    def profile(edge,start,last):
        rows=edge['rows']
        if edge is west:
            old=edge['park_sections']
            tail=old['rows'][last+1-old['start']:]
            levels=edge['side_heights']
        else:
            levels=edge['side_heights']=[[r[2]]*2 for r in rows]
            tail=[]
        sections=[]
        for j in range(start,last+1):
            r=rows[j]
            l,u=local(r[3:5]),local(r[5:7])
            s,t=local(r)
            # Preserve the opposite junction at road69. Move both ends
            # of each oblique cut independently, retaining the guide.
            f=min(1.,(j-1)/7.) if edge is by['road60'] else 1.
            l[1]+=f*(bank(l[0],1)-l[1])
            u[1]+=f*(bank(u[0],5)+.078-u[1])
            r[3:7]=xy(*l)+xy(*u)
            if j not in (0,len(rows)-1):
                r[:2]=xy(l[0]+(u[0]-l[0])*(t-l[1])/(u[1]-l[1]),t)
            # Keep node coordinates on the section even when the
            # road widens on just one side of the graph.
            else:
                u[0]=s+(s-l[0])*(u[1]-t)/(t-l[1])
                r[5:7]=xy(*u)
            def cut(i):
                s0=s
                for _ in range(5):
                    v=(bank(s0,i)-l[1])/(u[1]-l[1])
                    s0=l[0]+v*(u[0]-l[0])
                return v,s0
            left,a=cut(2)
            right,b=cut(4)
            back,_=cut(5)
            dist=np.linalg.norm(l-u)
            if f<1:back=1-.065/dist
            z=r[2]
            shop=round(z+f*np.interp(a,[-99,-97,-92,-86,-79,-75.12,-74.52,-69.49,-68.94,-66.],
                                       [.115,.175,.191,.195,.19,.19,.03,.031,.185,.178]),5)
            if edge is by['road60']:
                delta=np.interp(b,[-105,-99,-95.75,-95.19],[.116,.127,.12,.018])
            else:
                delta=np.interp(b,[-77.6,-75.5,-70.1,-69.68,-69.19,-67.,-65.],
                                  [.034,.027,.022,.06,.149,.16,.157])
            rail=round(z+f*delta,5)
            levels[j]=[shop,rail]
            sections.append([[left-.027/dist,left,left+bank(a,3)/dist,
                              right-.118/dist,right,right+.032/dist,back],
                             [shop,z,z,z,z,rail,rail]])
        edge.setdefault('park_sections',{}).update(start=start,rows=sections+tail,shades=shades)
        edge['source']+=' / N339 zebra, N319 N314 rail ramp and curved bus bay; height and obscured thresholds estimated'

    road,link,out=by['road58:0'],by['road58:1'],by['road60']
    profile(road,1,len(road['rows'])-1)
    profile(link,0,1)
    profile(west,0,18)
    profile(out,1,len(out['rows'])-2)
    # Match the transverse cuts on both sides of the very short
    # central link. This avoids thin cracks in the shared collision.
    for edge,next_edge in [(road,link),(link,west)]:
        next_edge['rows'][0]=edge['rows'][-1].copy()
        next_edge['side_heights'][0]=edge['side_heights'][-1].copy()
        next_edge['park_sections']['rows'][0]=edge['park_sections']['rows'][-1]
    road['flush_end']=link['flush_end']=link['flush_start']=west['flush_start']=True
    bridge(by,road,out)
    paths(by,nodes)


def bridge(by,road,out):
    slab,approach=by['road57:0'],by['road57:1']
    # The two yellow bounds end at different northings. Fit the
    # transition to the tracks without extending either curb across them.
    rows=approach['rows']
    for r,(s,t,v,w,z) in zip(rows[1:-1],[
            (-80.53,12.68,-90.53,10.92,3.399),
            (-80.79,13.05,-90.14,11.3,3.45),
            (-81.02,13.46,-89.82,11.75,3.504),
            (-81.21,13.86,-89.6,12.23,3.551),
            (-81.34,14.21,-89.48,12.79,3.581),
            (-81.44,14.68,-89.46,13.39,3.603),
            (-81.51,15.16,-89.52,13.98,3.624),
            (-81.60,15.61,-89.60,14.5,3.64),
            (-81.66,16.11,-89.69,14.97,3.654),
            (-81.74,16.61,-89.76,15.45,3.66),
            (-81.81,17.08,-89.84,15.92,3.66)],strict=True):
        r[3:7]=xy(s,t)+xy(v,w)
        r[:3]=xy(s+.453*(v-s),t+.453*(w-t))+[z]
    # The two rails seen on each side of the middle blocks provide
    # a second width check. The far crossing still ties into R56.
    middle,far=by['road57:2'],by['R57']
    mouth=by['R56']['junction']
    mouth[8:10]=[xy(-91.32,23.97),xy(-83.086,23.81)]
    far['rows'][1][3:7]=mouth[8]+mouth[9]
    far['rows'][1][:2]=xy(-87.203,23.89)
    # Each section uses the opposite row order on the return.
    def extend(r,cols):
        for col,limits in zip(cols,[
                [-81.87,-82.04,-82.24,-82.55,-82.934],
                [-90.07,-90.25,-90.49,-90.72,-91.132]]):
            t=local(r[col:col+2])[1]
            r[col:col+2]=xy(np.interp(t,[17.55,18.76,19.92,21.21,22.97],limits)
                            if t>=17.55 else limits[0]+(17.55-t)*.157,t)
    for r in middle['rows']:extend(r,(3,5))
    for r in far['rows'][2:]:extend(r,(5,3))
    rows[-1]=middle['rows'][0].copy()
    middle['source']='field: N312 plate edges / crossfall and tie heights estimated'
    middle['flush_start']=middle['flush_end']=approach['flush_end']=far['flush_end']=True
    approach['source']+=' / N312 N314 yellow blocks either side of rail approach; crown inferred'
    def section(edge,j):
        r=edge['rows'][j]
        a,b=edge['side_heights'][j]
        return [r[3:5]+[a],*seam(edge,j),r[5:7]+[b]]
    w,e=section(road,1),section(out,len(out['rows'])-2)
    road['park_sections']['start_points']=w[1:-1]
    out['park_sections']['end_points']=e[1:-1]
    def xyz(s,t,z):return xy(s,t)+[z]
    # Each row spans from the building line to the carriageway.
    shop=[w[:4]]
    for s,z,h in [(-79.7,3.117,.19),(-81.5,3.114,.193),(-84.,3.118,.195),
                  (-85.,3.12,.195),(-87.5,3.119,.196),(-90.6,3.12,.193),(-91.6,3.121,.192)]:
        t=bank(s,2)
        shop.append([xyz(s,bank(s,1),z+h),xyz(s,t-.027,z+h),xyz(s,t,z),xyz(s,t+bank(s,3),z)])
    shop.append(e[:4])
    # The white tiled footway only reaches the west end. On the east,
    # the flush curve borders dark asphalt and a second, higher bus curb.
    a=rows[1][3:5]+[rows[1][2]]
    b=rows[1][5:7]+[rows[1][2]]
    rail_w=[w[8],xyz(-78.13,9.96,3.189),xyz(-78.59,10.132,3.206),
            xyz(-79.12,10.56,3.236),xyz(-79.65,11.022,3.282),xyz(-80.12,11.89,3.326),a]
    rail_e=[b,xyz(-90.94,10.259,3.304),xyz(-91.44,9.765,3.242),
            xyz(-92.03,9.216,3.19),xyz(-92.84,8.594,3.145),e[8]]
    apron=[w[5],xyz(-78.18,7.556,3.12),xyz(-78.85,7.711,3.123),
           xyz(-79.52,7.906,3.126),xyz(-80.15,8.193,3.133),xyz(-80.76,8.596,3.14),
           xyz(-81.22,9.097,3.17),xyz(-81.57,9.832,3.212),xyz(-81.91,10.58,3.271)]
    bay=[e[5],xyz(-93.43,6.52,3.119),xyz(-92.77,6.64,3.118),xyz(-92.14,6.842,3.119),
         xyz(-91.61,7.091,3.123),xyz(-91.126,7.442,3.135),xyz(-90.72,7.864,3.161),
         xyz(-90.34,8.493,3.181),xyz(-89.97,9.446,3.231)]
    panels=[]
    def tile(path,shade):
        p=sh.Polygon(path)
        assert p.is_valid,(sh.is_valid_reason(p),path)
        for tri in sh.constrained_delaunay_triangles(p).geoms:
            panels.append([shade,[list(q) for q in list(tri.exterior.coords)[:3]]])
    for u,v in zip(shop,shop[1:]):
        for i,shade in enumerate([.67,.35,.44]):
            tile([u[i],u[i+1],v[i+1],v[i]],shade)
    tile(w[5:8]+rail_w[:5]+apron[:0:-1],.67)
    tile(e[5:8]+rail_e[:3:-1]+bay[:0:-1],.59)
    tile([r[3] for r in shop]+[e[4]]+bay+rail_e[4::-1]+rail_w[:3:-1]+apron[::-1]+[w[4]],.50)
    ring=rail_w+rail_e+[r[0] for r in reversed(shop)]
    slab.update(paving=ring,paving_panels=panels,
                paving_sides=[i for i in range(len(ring)-1) if i not in (len(rail_w)-1,len(rail_w)+len(rail_e)-1)],
                returns=dict(shop=shop,apron=apron,bay=bay))
    slab['source']+=' / N339 N331 N320 N319 N314 N313 N312 crossing; gradient behind fence estimated'


def paths(by,nodes):
    # The parallel walk and the two approaches to the zebra stay on
    # the same collision surface, including the dropped shoulders.
    stops=[]
    shop_paths=[]
    for k in ('road60','road58:0','road58:1','road58:2'):
        e=by[k]
        for i,q in enumerate(e['park_sections']['rows'],e['park_sections']['start']):
            row=e['rows'][i]
            stops.append((local(row)[0],q[1][0],q[1][6]))
            l,t=local(row[3:5])
            u,v=local(seam(e,i)[0])
            shop_paths.append((l+(u-l)*.5,(t+v)*.5,q[1][0]))
    stops+=[(local(r[0])[0],r[0][2],3.146) for r in by['road57:0']['returns']['shop'][1:-1]]
    s,_,w=np.array(sorted(stops)).T
    shop_paths+=[(local(r[0])[0],(local(r[0])[1]+local(r[1])[1])/2,r[0][2])
                 for r in by['road57:0']['returns']['shop'][1:-1]]
    along,middle,high=np.array(sorted(shop_paths)).T
    for k in ('w533075210-1:0','w533075210-1:1'):
        for r in by[k]['rows']:
            x,t=local(r)
            if -111.<x<-92.:
                # Keep both shoulders of the walkthrough on the pavement
                # where it bends toward the footbridge.
                weight=np.interp(x,[-111.,-107.5,-97.,-92.],[0,1,1,0])
                delta=(np.interp(x,along,middle)-t)*weight
                for col in [0,3,5]:
                    v,h=local(r[col:col+2])
                    r[col:col+2]=xy(v,h+delta)
            if along[0]<=x<-65:r[2]=round(np.interp(x,along,high),5)
    for k in ('w465893695-0:0','w465893695-0:park'):
        for r in by[k]['rows']:
            x=local(r)[0]
            if x<-65:r[2]=round(np.interp(x,s,w),5)
    for k,j,match,i in [('w562149168-1',-1,'w533075210-1:0',-1),
                        ('w562149168-0',0,'w465893695-0:park',0),
                        ('join37',0,'w465893695-0:0',0)]:
        r=by[k]['rows'][j]
        r[2]=by[match]['rows'][i][2]
        nodes[by[k]['nodes'][j]]=r[:3]
