"""Compile survey lines to a single, inspectable walking graph."""
import argparse
import flights
from math import ceil
import shapely as sh
from scipy.ndimage import median_filter, gaussian_filter1d
from survey import *
from pilot import pilot

HERE=Path(__file__).parent
first=box(100,60,200,160)
pins={(172.65,182.67):29.435,(167.9,191.92):33.55,(144.24,160):37.72,(151.11,160):34.44,(119.25,83.7):29.13,(129.6,97.45):27.15,(145.35,104.45):24.20,
      (196.8,119.35):18.22,(196.8,123.04):19.325,(191.83,152.68):21.73,
      (170.95,112.75):20.78,(174.51,103.395):16.66,(151.14,154.4):35.9,(144.9,154.4):37.91,(115.2,82.1):29.6}
def segments(lines):
    return np.concatenate([np.stack([p[:-1],p[1:]],1) for p in lines if len(p)>1])
def normal(v):
    return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-8)
def stations(l,step):
    return np.linspace(0,l.length,max(2,ceil(l.length/step)+1))
def xy(l,s):
    return sh.get_coordinates(sh.line_interpolate_point(l,s))
def cross(a,b):return a[...,0]*b[...,1]-a[...,1]*b[...,0]

def unfold(e):
    """Relax only intersecting cross sections, preserving both half widths.
    A sharp bend can make adjacent inside corners reverse order at full offset.
    """
    rows=np.array(e['rows'],float)
    left=rows[:,3:5]
    right=rows[:,5:7]
    center=rows[:,:2]
    widths=np.linalg.norm(np.stack((left-center,right-center)),axis=2)
    for _ in range(120):
        shapes=sh.polygons(np.stack((left[:-1],left[1:],right[1:],right[:-1]),1))
        bad=np.flatnonzero(~sh.is_valid(shapes))
        if not len(bad):return
        assert e['id'] not in ('tile-s','tile-n','school-pass')
        e['estimated']=True
        for i in bad:
            dirs=normal(left[i:i+2]-right[i:i+2])
            aim=normal(dirs.sum(axis=0))
            for j in (i,i+1):
                n=normal(dirs[j-i]+aim)
                left[j]=np.round(center[j]+n*widths[0,j],3)
                right[j]=np.round(center[j]-n*widths[1,j],3)
                e['rows'][j][3:7]=rows[j,3:7].tolist()
                e['rows'][j][8]=1
    raise ValueError((e['id'],bad))

class Graph:
    def __init__(self,extra=()):
        self.edges=[]
        self.nodes={}
        self.lines=segments(gsi['2221']+gsi['2201']+list(extra))
        self.tree=sh.STRtree(sh.linestrings(self.lines))
        self.omit=[]
    def mark_paired_margins(self,rows):
        """For hand-traced cross cuts, distinguish mapped ends from inferred bends."""
        ends=sh.points(np.array(rows)[:,3:7].reshape(-1,2))
        dist=sh.distance(ends,self.tree.geometries[self.tree.nearest(ends)])
        for r,pair in zip(rows,dist.reshape(-1,2),strict=True):
            r[8]=int(max(pair)>.01)

    def measure(self,p,n,w):
        # Intersect each side separately, ignore end caps and crossing streets.
        rays=sh.linestrings(np.stack([p-n*w,p+n*w],1))
        i,k=self.tree.query(rays)
        a,b=self.lines[k].transpose(1,0,2)
        v=b-a
        den=cross(n[i],v)
        good=(np.abs(den)>.54*np.linalg.norm(v,axis=1))
        den=np.where(good,den,1)
        t=cross(a-p[i],v)/den
        u=cross(a-p[i],n[i])/den
        sides=[]
        for sign in [1,-1]:
            dist=np.full(len(p),np.inf)
            ok=good&(u>=0)&(u<=1)&(t*sign>.16)&(t*sign<max(w*.97,1.5))
            np.minimum.at(dist,i[ok],t[ok]*sign)
            sides.append(dist)
        m=np.array(sides).T
        ok=np.isfinite(m).all(1)&(m.sum(1)>=max(.62,w*.39))&(m.sum(1)<=max(3,w*1.65))
        for j in [0,1]:
            m[:,j]=np.interp(np.arange(len(m)),np.where(ok)[0],m[ok,j]) if ok.any() else w*.5
        return median_filter(m,(3,1),mode='nearest'),ok
    def node(self,p,z):
        k=tuple(np.round(p,3))
        if k not in self.nodes:self.nodes[k]=[len(self.nodes),round(float(pins.get(k,z)),3)]
        return self.nodes[k]
    def add(self,key,path,width,kind='',source='pilot',layer=0):
        l=LineString(path)
        s=stations(l,.45)
        p=xy(l,s)
        n=normal(np.diff(np.vstack([p[0],p]),axis=0)+np.diff(np.vstack([p,p[-1]]),axis=0))
        n=np.stack([-n[:,1],n[:,0]],1)
        measured,ok=self.measure(p,n,width)
        if source=='lanes_l2.side_paths' or source.startswith('snap:side'):
            measured[:]=width/2
            ok[:]=False
        h=terrain(*p.T)
        missing=~np.isfinite(h)
        h[missing]=np.interp(s[missing],s[~missing],h[~missing]) if (~missing).any() else 3.1
        h=median_filter(h,5,mode='nearest')
        i,z0=self.node(path[0],h[0])
        j,z1=self.node(path[-1],h[-1])
        if key in ['bath_path','bath_steps','w958107647']:
            measured[:]=width/2
            ok[:]=False
        # Local widths follow the visible paving, not the whole surveyed parcel.
        if key=='R38':
            x=p[:,0]
            near=(x>130)&(x<144)
            measured[near,0]=np.interp(x[near],[130,132,134,135.6,137,139.5,144],[.96,.74,.59,.54,.57,.73,.84])
            measured[near,1]=np.interp(x[near],[130,132,134,136.4,138.9,144],[.97,.77,.65,.53,.70,.83])
            ok[near]=False
            source='field: N240 h045/h225 + pilot / GSI'
        if key=='LN112':
            y=p[:,1]
            near=(y>170)&(y<181)
            measured[near,0]=np.interp(y[near],[170,172,174,175.4,177,178.5,181],[1.18,1.29,1.12,.86,.72,.73,1.18])
            measured[near,1]=np.interp(y[near],[170,172.4,174,175.6,177.7,181],[1.18,1.13,1.04,.82,.67,1.19])
            ok[near]=False
            source='field: N105/109 + gable_lane.py'
        ref=np.linspace(z0,z1,len(h))
        h=gaussian_filter1d(median_filter(h,7,mode='nearest'),3)
        h+=np.linspace(z0-h[0],z1-h[-1],len(s))
        # Preserve sustained hills. A short DEM spike next to a retaining wall
        # is less reliable than the grades on either side.
        rolling=gaussian_filter1d(median_filter(h,15,mode='nearest'),4)
        relief=key!='west-spur' and l.length>16 and layer==0 and not kind in ('찻길','비탈','골목') and np.max(abs(rolling-ref))>1.2
        if relief:
            h=rolling+np.linspace(z0-rolling[0],z1-rolling[-1],len(s))
        else:
            h=ref+np.clip(h-ref,-.8,.8)
        if layer!=0 or l.length<6:h=ref
        if key.startswith('osm_679798425'):
            h=np.interp(s,[0,1.4,4.45,10.1,l.length-1.3,l.length],[z0,z0,4.18,4.18,z1,z1])
        if kind in ['비탈','골목','찻길']:
            h=ref+.25*(h-ref)
        if key.startswith(('road59','LN106')):h=ref
        if kind=='찻길' and l.length>5:
            h=np.interp(np.clip(s,1.6,l.length-1.6),[1.6,l.length-1.6],[z0,z1])
        if key.startswith(('LN060','LN086','LN096')):h=ref
        if key=='osm_403816087.0:0':
            # Continue across the widened T before descending the side street.
            h=np.interp(s,[0,3,7,s[-1]],[z0,19.98,19.52,z1])
            kind='비탈'
        if key.startswith('LN055:'):
            import locked
            gate=locked.constants('gate_lane',{'LEVEL_Y','LEVEL_Z'})
            h=np.interp(p[:,1],gate['LEVEL_Y'],gate['LEVEL_Z'])
            h[0],h[-1]=z0,z1
            kind='골목'
        if key=='LN025':
            import locked
            turn=locked.constants('shrine_corner',{'LEVEL_X','LEVEL_Z'})
            # N033/032: the paving continues past the end of shrine_corner.
            # The high north DEM samples include the wall and side stairs.
            # Use the centre east of the wall spike and return to the
            # original profile at the first shallow crest, not in one cut.
            x=p[:,0]
            match=np.argmin(abs(x-340.73))
            mask=x<x[match]
            h[mask]=np.interp(x[mask],
                [*turn['LEVEL_X'],324.,329.1,333.5,337.,x[match]],
                [*turn['LEVEL_Z'],23.39,23.17,23.19,23.18,h[match]])
            h[-1]=z1
        if key=='LN112':
            import locked
            lane=locked.constants('gable_lane',{'NORTH','LEVEL'})
            h=np.interp(p[:,1],[p[-1,1],*lane['NORTH'],p[0,1]],[z1,*lane['LEVEL'],z0])
        if source.startswith('features:') and width<3 and not key.startswith(('osm_307662526.','osm_307662550.')):
            ok[np.any(measured>max(1.1,width*.9),axis=1)]=False
            measured=np.minimum(measured,max(1.1,width*.9))
        if key.startswith(('osm_88793649','osm_88793650','gsi_rdcl_79','gsi_rdcl_124.0:0')):
            h=ref
        # Restrict the apron only where a neighbouring flight would be buried.
        if key.startswith(('osm_23482911','gsi_rdcl_48','gsi_rdcl_124','osm_403822732','osm_403817511','osm_599997426','LN109')) or source.startswith('snap:osm_599997426'):
            mask=np.minimum(s,s[-1]-s)<3.2
            measured[mask]=np.minimum(measured[mask],.55)
            ok[mask]=False
        if key.startswith(('osm_234829112.0:4','osm_234829113.0:5','gsi_rdcl_123.','gsi_rdcl_124.')):
            measured=np.minimum(measured,.58)
            ok[:]=False
        if key=='osm_1033108545.0:6':
            # Reserve the portal along the north side of the carriageway.
            measured[:,1]=np.minimum(measured[:,1],1.15+.6*(s[-1]-s))
            ok[s[-1]-s<5]=False
        if key=='LN106':
            # The southern edge stops at the first nosing of the back stairs.
            tip=s[-1]-s<2
            measured[tip,0]=np.minimum(measured[tip,0],.68+.30*(s[-1]-s[tip]))
            ok[tip]=False
        if key=='LN087:0':
            # Do not assign the LN138 junction opening to the eastbound lane.
            tip=s<2
            measured[tip]=np.minimum(measured[tip],np.mean(measured[(s>2)&(s<3.5)],axis=0))
            ok[tip]=False
        if key=='LN016':
            measured=np.minimum(measured,1.23)
            ok[:]=False
        if key.startswith('road40:') or key in ('road42','road43'):
            # N098 looks along a paved school fence. Two sets of steps
            # branch off this road, neither of them crosses its surface.
            survey_id=int(key.split(':')[0][4:])
            # N180 shows the narrow paved spur beside the parking space.
            # N172 sees the continuous service road toward the same mirror.
            kind='비탈'
            reference='N180 / w599997939' if key=='road42' else 'N169/172 / w392650469'
            if survey_id==40:reference='N098 / school fence'
            source='field: '+reference+' + lanes_l2 '+key+' / GSI'
            surveyed=np.array(l2['road_cl'][survey_id]['pts'])
            # The imported centerline is clipped at the pilot cell border.
            # Project each station instead of stretching the entire profile.
            axis=LineString(surveyed[:,:2])
            dist=sh.line_locate_point(axis,sh.points(p))
            ticks=np.r_[0,np.cumsum(np.linalg.norm(np.diff(surveyed[:,:2],axis=0),axis=1))]
            h=np.interp(dist,ticks,surveyed[:,2])
            transition=min(3,s[-1]*.4)
            h+=np.interp(s,[0,transition,s[-1]-transition,s[-1]],[z0-h[0],0,0,z1-h[-1]])
        if key=='road41':
            # N143/144/155: continuous paving around the mirror, with a
            # flat shoulder beside the timber building before the descent.
            kind='비탈'
            source='field: N143/144/155 + lanes_l2 road41 / GSI'
            surveyed=np.array(l2['road_cl'][41]['pts'])
            distance=np.r_[0,np.cumsum(np.linalg.norm(np.diff(surveyed[:,:2],axis=0),axis=1))]
            height=np.interp(s,distance,surveyed[:,2])
            h=height+np.interp(s,[0,3,s[-1]-3,s[-1]],[z0-height[0],0,0,z1-height[-1]])
            at=(p[:,0]>208)&(p[:,1]>150.)
            stations_at=[150.,152.,153.5,154.45]
            measured[at,0]=np.interp(p[at,1],stations_at,[1.28,1.36,1.45,1.57])
            measured[at,1]=np.interp(p[at,1],stations_at,[1.32,1.48,1.57,1.68])
            ok[at]=False
        if key=='road45:0':
            # N203/204 look past the pole on continuous pavement. No stair
            # tag on w600003124. Retain the steep upper profile as estimated.
            kind='비탈'
            source='N203/204 + lanes_l2 road45 / DEM1'
            h=np.interp(p[:,1],[112.262,113.2,114.19,115.19,116.18,117.17,118.16,119.16,119.75],
                        [z1,15.09,15.47,15.85,16.23,16.63,17.04,17.45,z0])
            h[0],h[-1]=z0,z1
        if key=='bath_steps':kind='계단'
        # Regular spans ending on a level landing at nodes and sharp turns.
        corners=np.where(np.sum(n[2:]*n[:-2],axis=1)<.78)[0]+1
        if relief:
            # Split the longitudinal section where a chord misses it by > 0.65 m.
            profile=LineString(np.stack([s,h],1)).simplify(.65)
            corners=sorted(set(corners)|{int(np.argmin(abs(s-v))) for v,_ in list(profile.coords)[1:-1]})
        cuts=[0]
        for k in [*corners,len(s)-1]:
            if s[k]-s[cuts[-1]]>=3 and s[-1]-s[k]>=3 or k==len(s)-1:cuts.append(k)
        under=key.startswith('osm_679798425')
        if under:
            cuts=[0,*[int(np.argmin(abs(s-v))) for v in [1.4,4.45,10.1,l.length-1.3]],len(s)-1]
            h[cuts]=[z0,z0,4.18,4.18,z1,z1]
        rows=[]
        count=0
        def emit(d,z,step=0):
            x,y=xy(l,np.array([d]))[0]
            left,right=[np.interp(d,s,m) for m in measured.T]
            a,b=normal(np.array([np.interp(d,s,v) for v in n.T]))
            rows.append([round(float(v),3) for v in (x,y,z,x+a*left,y+b*left,x-a*right,y-b*right)]+[step,int(not ok[np.argmin(abs(s-d))])])
        emit(0,z0)
        spans=flights.stations(key,l.length,z0,z1)
        if spans:
            kind='계단'
            for start,end,z,weights in spans:
                zstart=rows[-1][2]
                if weights is None:
                    for t in s[(s>start+.08)&(s<end-.08)]:
                        emit(t,zstart+(t-start)/(end-start)*(z-zstart))
                else:
                    margin=min(.35,(end-start)*.07)
                    if key=='LN004':
                        margin=.175 if start>0 else .81
                    for t,level in flights.profile(s,h,start,end,zstart,z,weights,margin):
                        emit(t,level,1)
                    count+=len(weights)
                emit(end,z)
        else:
            for aa,bb in zip(cuts,cuts[1:]):
                length=s[bb]-s[aa]
                dz=h[bb]-h[aa]
                slope=abs(dz)/length
                stairs=kind=='계단' or ((not kind or under) and slope>=.12)
                if stairs and abs(dz)>.095:
                    steps=6 if key=='bath_steps' else max(1,round(abs(dz)/.16))
                    count+=steps
                    margin=min(1.65 if key.startswith(('road31','LN004')) else .65,length*.16)
                    if source.startswith('features:') or key.startswith('LN109'):
                        margin=min(2.25,length*.24)
                        if key.startswith(('osm_1463675969','gsi_rdcl_79')):margin=min(2.55,length*.35)
                    if under:margin=.1
                    prev=s[aa]
                    for d,level in flights.profile(s,h,s[aa],s[bb],h[aa],h[bb],np.ones(steps),margin):
                        if relief:
                            for t in s[(s>prev+.08)&(s<d-.08)]:emit(t,rows[-1][2])
                        emit(d,level,1)
                        prev=d
                    if relief:
                        for t in s[(s>prev+.08)&(s<s[bb]-.08)]:emit(t,h[bb])
                    emit(s[bb],h[bb])
                else:
                    for k in range(aa+1,bb+1):emit(s[k],h[k])
        if not kind:
            kind='계단' if count else ('비탈' if abs(z0-z1)>.04*l.length else '골목')
        self.edges.append(dict(id=key,nodes=[i,j],kind=kind,layer=layer,steps=count,
                          source=source,estimated=bool(not ok.all() or missing.any()),rows=rows))
    def trim(self,houses):
        outlines=[Polygon(p).buffer(0) for _,_,p,h in houses if h is None]
        walls=[p.buffer(.19) for p in outlines]
        tree=sh.STRtree(walls)
        for e in self.edges:
            if "elbows" in e or e["id"] in ["tile-s","tile-n","school-pass"] or (e['layer'] and not e['id'].startswith(('osm_1306592138','osm_307662546.'))):continue
            # B2098 and B2511 both have steps up to the threshold.
            # Keep its full width only if every band clears all footprints.
            if e['id'] in ('side5','N097-wall'):
                from row_lane import check_door_fit
                check_door_fit(e,outlines)
                continue
            rows=np.array(e['rows'])
            for a in [3,5]:
                lines=sh.linestrings(np.stack([rows[:,:2],rows[:,a:a+2]],1))
                ids,js=tree.query(lines,predicate='intersects')
                for i,j in zip(ids,js):
                    p=rows[i,:2]
                    dist=walls[j].distance(sh.Point(p))
                    if dist<.03:continue
                    v=rows[i,a:a+2]-p
                    rows[i,a:a+2]=p+normal(v)*min(dist,np.linalg.norm(v))
                    rows[i,8]=1
                    e['estimated']=True
            # Clip spans that straddle a house corner between two stations.
            for _ in range(6):
                bands=sh.polygons(np.stack((rows[:-1,3:5],rows[1:,3:5],rows[1:,5:7],rows[:-1,5:7]),axis=1))
                ids,js=tree.query(bands,predicate='intersects')
                if not len(ids):break
                for i,j in zip(ids,js):
                    for r in rows[i:i+2]:
                        side=min([3,5],key=lambda k:walls[j].distance(sh.Point(r[k:k+2])))
                        if np.linalg.norm(r[side:side+2]-r[:2])>.22:
                            r[side:side+2]=r[:2]+.82*(r[side:side+2]-r[:2])
                            e['estimated']=True
                            r[8]=1
            # Restore a pedestrian-width strip when the two conservative
            # corner buffers overlap. The independent polygon audit still
            # checks the unbuffered building outlines.
            for r in rows:
                v=r[3:5]-r[5:7]
                # Preserve the closed GSI spur down to its 49 cm tip.
                if np.linalg.norm(v)<.64 and e["id"]!="grove:lower-spur":
                    n=normal(v)
                    r[3:5]=r[:2]+n*.32
                    r[5:7]=r[:2]-n*.32
                    r[8]=1
                    e['estimated']=True
            # The symmetric minimum strip can still nick an unbuffered corner.
            # Slide width to the free side without moving a junction or its height.
            spans=sh.polygons(np.stack((rows[:-1,3:5],rows[1:,3:5],rows[1:,5:7],rows[:-1,5:7]),axis=1))
            ids,js=tree.query(spans,predicate='intersects')
            for i,j in zip(ids,js):
                wall=outlines[j]
                if not wall.intersects(spans[i]):continue
                dist=wall.distance(sh.LineString(rows[i:i+2,:2]))
                for r in rows[i:i+2]:
                    side=min((3,5),key=lambda k:wall.distance(sh.Point(r[k:k+2])))
                    v=r[side:side+2]-r[:2]
                    shift=normal(v)*max(0,np.linalg.norm(v)-dist+.006)
                    r[side:side+2]-=shift
                    if np.linalg.norm(r[3:5]-r[5:7])<.64:
                        r[8-side:10-side]-=shift
                    r[8]=1
                    e['estimated']=True
            for orig,r in zip(e['rows'],rows):
                if r[8]:orig[3:7]=r[3:7].round(3).tolist();orig[8]=1
    def save(self,area,cache=None):
        nodes=[[float(x),float(y),z] for (x,y),(i,z) in sorted(self.nodes.items(),key=lambda item:item[1][0])]
        houses=[]
        for b in base['buildings']+east['buildings']:
            if b.get('ft',b.get('ft_code'))==3111:continue
            if b['id']=='EPB_1026' and any(e['id']=='osm_683812140.0:1' for e in self.edges):
                # OSM rectangle overlaps EPB_0143 and the 2711 return.
                # GSI 3101, tile 57016/26089, only a small shed here.
                b=dict(b,id='GSI-shed542',poly=[[536.437,339.722],[536.664,341.689],
                                               [537.405,341.574],[537.178,339.607]])
            if b['id']=='B2232' and any(e['id']=='road15:school' for e in self.edges):
                # Same 14% tip setback along the wall as school_turn._marks.
                b=dict(b,poly=[[170.199,184.592] if x==171.04 and y==185.03 else [x,y] for x,y in b['poly']])
            # Only the grey lab copy. N047 h000/045/090 and the aerial
            # show the open plot all the way from the drain to the bank.
            if b['id']=='B2195' and any(e['id']=='LN090' for e in self.edges):continue
            # N223: the 2025 photos and the main CarPark apron both
            # replace the old footprint. Keep it in builds without the N223 road.
            if b['id']=='B2490' and any(e['id']=='road48' for e in self.edges):continue
            # HillTerrace and check_upper_lane both replace B2508 with a yard.
            if b['id']=='B2508' and any(e['id']=='upper-lane' for e in self.edges):continue
            if b['id']=='B2367' and any(e['id']=='LN011:0' for e in self.edges):
                # bay_stairs.setback plus 4 cm clearance at the stair lip.
                poly=b['poly'].copy()
                poly[0]=poly[-1]=[149.34,61.86]
                poly[-2]=[147.42,68.75]
                b=dict(b,poly=poly)
            if b['id']=='B2284' and any(e['id']=='R33w' for e in self.edges):
                from red_fork import red_outline
                b=dict(b,poly=red_outline(b['poly']))
            if b['id']=='B2505' and any(e['id']=='LN073:2' for e in self.edges):
                # Black tile corner seen across the folding gate at N137 and N131.
                poly=b['poly'].copy()
                poly[7]=[297.65,156.52]
                # N127 h045. The door behind the plinth sits back
                # from the house line, leaving a bend at the drain.
                poly[3:4]=[[311.488,163.093],[311.232,163.366],
                           [310.717,163.258],[308.238,161.954]]
                b=dict(b,poly=poly)
            if b['id']=='B2354' and any(e['id']=='R33w' for e in self.edges):
                # N271 h135: the corner visible behind the side steps.
                poly=b['poly'].copy()
                poly[3]=[118.51,80.67]
                b=dict(b,poly=poly)
            if b['id']=='B2286' and any(e['id']=='R33w' for e in self.edges):
                # N292 and N289. Leave the back of the outline fixed.
                # North corners are estimated just behind the exposed brick.
                poly=b['poly'].copy()
                poly[2:4]=[[100.79,71.54],[102.31,71.81]]
                b=dict(b,poly=poly)
            if b['id']=='B2539' and any(e['id']=='parking-screen' for e in self.edges):
                from arcade_end import rear
                b=dict(b,poly=rear(b['poly']))
            if b['id']=='B2547':
                from quay import cycle_outline
                b=dict(b,poly=cycle_outline())
            poly=Polygon(b['poly']).buffer(0)
            if not area.intersects(poly):continue
            c=poly.representative_point()
            h=terrain(np.array([c.x]),np.array([c.y]))[0]
            if b['id']=='B1939' and any(e['id']=='F066:deck' for e in self.edges):
                # F093 north: the round support spans about 210 of the
                # 275 px of the overhang. The west tab is open staircase.
                ring=np.asarray(b['poly'])
                center=np.array([87.0,283.68])
                footprint=center+.76*(np.delete(ring,[12,13],axis=0)-center)
                b=dict(b,poly=footprint.round(3).tolist())
                deck=next(e for e in self.edges if e['id']=='F066:deck')
                h=deck['rows'][0][2]-.06-5
            if b['id']=='B2081' and any(e['id']=='LN041' for e in self.edges):
                # N012 h000/h045: footprint unchanged. Match the lower
                # roof in ShrineFork.roofs_below (block top = base + 5).
                h=34.70-5
            if np.isfinite(h):houses.append([b['id'],round(float(h),2),b['poly'],{'B2000':21.6,'B2087':28.0,'B2326':6.0,'B2327':6.45}.get(b['id'])])
        if any(e['id']=='parking-screen' for e in self.edges):
            # N196/217: missing footprint between survey extents. Keep the
            # visible corner only, aligned to the east edge of the alley.
            houses.append(['N196-estimate',3.70,[[385.30,115.67],[391.20,117.87],
                           [394.98,109.83],[389.31,107.19],[385.30,115.67]],None])
        for edge in self.edges:unfold(edge)
        if any(e['id']=='rail:yard' for e in self.edges):
            from east_wall import open_gate
            open_gate(houses)
        self.trim(houses)
        import bends
        bends.apply(self.edges,houses)
        if any(e['id']=='road14:north' for e in self.edges):
            from ridge_yard import gutter
            gutter(self.edges,houses)
        import grove_landing
        grove_landing.hill_mouth(self.edges)
        import east_wall
        east_wall.uphill_elbow(self,nodes)
        import station_front
        station_front.frontage(self.edges,nodes)
        import arcade_walk
        arcade_walk.market_edges(self.edges)
        import market_bridge
        market_bridge.apron(self.edges)
        import rail_walk
        rail_walk.fit(self.edges)
        import field
        field.bath_fork(self.edges,nodes,l2['road_cl'][41]['pts'])
        field.gym_alley(self.edges)
        field.cemetery_ridge(self,nodes)
        import east_saddle
        east_saddle.saddle(self,nodes)
        import east_ridge
        east_ridge.ridge(self,nodes)
        import east_quay
        east_quay.quay(self,nodes)
        import east_arcade_gate
        east_arcade_gate.gate(self,nodes)
        import east_diagonal
        east_diagonal.connect(self,nodes)
        import east_bank_steps
        east_bank_steps.fit(self,nodes)
        import east_stone_fork
        east_stone_fork.fit(self,nodes)
        import east_hill_run
        east_hill_run.fit(self,nodes)
        import east_switchback
        east_switchback.fit(self,nodes)
        import east_return
        east_return.fit(self,nodes)
        import east_back_lane
        east_back_lane.fit(self,nodes)
        import east_cross_lane
        east_cross_lane.fit(self,nodes)
        import east_passage
        east_passage.fit(self,nodes,houses)
        from rail_front import gate_walk
        gate_walk(self,nodes)
        import east_viaduct
        east_viaduct.fit(self,nodes)
        import east_market_crossing
        east_market_crossing.fit(self,nodes)
        import east_rail_square
        east_rail_square.fit(self,nodes)
        import rail_entry
        rail_entry.fit(self,nodes)
        import shrine_top
        shrine_top.fit(self,nodes)
        import west_port
        west_port.fit(self,nodes)
        import north_saddle
        north_saddle.fit(self,nodes)
        north_saddle.crest(self,nodes)
        import park_corner
        park_corner.fit(self,nodes)
        import west_ridge
        west_ridge.lookout(self,nodes)
        import east_wall
        east_wall.stair_forks(self,nodes)
        import school_lookout
        school_lookout.fit(self,nodes)
        import school_roof
        school_roof.fit(self,nodes)
        school_roof.tiled_corner(self,nodes)
        import south_lane
        south_lane.fit(self,nodes)
        field.yard_slope(self.edges,nodes,l2['road_cl'][40]['pts'])
        import ridge_steps
        ridge_steps.fit(self,nodes,net,houses)
        import west_turn
        west_turn.fit(self.edges,nodes)
        import locked
        import rail_ridge
        rail_ridge.fit(self,nodes)
        import red_fork
        red_fork.fit(self,nodes)
        import east_port_approach
        east_port_approach.fit(self,nodes)
        import east_ferry
        east_ferry.fit(self,nodes)
        import east_boulevard
        east_boulevard.fit(self,nodes)
        east_quay.eastern(self,nodes)
        import east_arcade_forks
        east_arcade_forks.fit(self,nodes)
        import east_diagonal_228
        east_diagonal_228.fit(self,nodes)
        import east_hairpin_29
        east_hairpin_29.fit(self,nodes)
        import east_hill_loop
        east_hill_loop.fit(self,nodes)
        import east_tree_ridge
        east_tree_ridge.fit(self,nodes)
        east_tree_ridge.terrace(self,nodes)
        import east_market_square
        east_market_square.fit(self,nodes,houses)
        import east_arcade_return
        east_arcade_return.fit(self,nodes)
        import east_fork572
        east_fork572.fit(self,nodes)
        import east_gate593
        east_gate593.fit(self,nodes)
        import east_limit889
        east_limit889.fit(self,nodes)
        import east_court568
        east_court568.fit(self,nodes)
        import east_hill503
        east_hill503.fit(self,nodes)
        import east_corner469
        east_corner469.fit(self,nodes)
        import east_parking826
        east_parking826.fit(self,nodes)
        import east_garden730
        east_garden730.fit(self,nodes)
        import east_ridge530
        east_ridge530.fit(self,nodes)
        import east_offset566
        east_offset566.fit(self,nodes)
        import east_lane413
        east_lane413.fit(self,nodes)
        import east_cross502
        east_cross502.fit(self,nodes)
        import east_hill626
        east_hill626.fit(self,nodes)
        import east_shelf588
        east_shelf588.fit(self,nodes)
        import east_pier720
        east_pier720.fit(self,nodes)
        import east_court589
        east_court589.fit(self,nodes)
        import east_steps633
        east_steps633.fit(self,nodes)
        import east_entry555
        east_entry555.fit(self,nodes)
        import east_f037
        east_f037.fit(self,nodes)
        import east_ridge427
        east_ridge427.fit(self,nodes)
        import east_f078
        east_f078.fit(self,nodes,cache,houses)
        if cache is not None:east_f037.blocks(cache,houses)
        import gable_forks
        gable_forks.fit(self,nodes)
        import temple_turn
        temple_turn.fit(self,nodes)
        import tile31
        tile31.fit(self,nodes)
        import mirror36
        mirror36.fit(self.edges)
        import hill_forks
        hill_forks.fit(self,nodes)
        hill_forks.gate(self,nodes)
        import drain_fork
        drain_fork.fit(self,nodes,houses)
        import bath_forks
        bath_forks.fit(self,nodes)
        import east_elbows
        east_elbows.fit(self.edges)
        east_stone_fork.yard(self,nodes)
        import east_f012
        east_f012.fit(self,nodes)
        east_steps633.blind636(self,nodes)
        east_ridge427.short_returns(self,nodes)
        import east_caps
        east_caps.fit(self,nodes)
        east_fork572.triangle(self,nodes)
        east_hill_run.south_bend(self.edges)
        east_elbows.stone_banks(self.edges)
        market_bridge.camera_lane(self,nodes)
        locked.shade_lip(self.edges,nodes)
        # Share actual terminal sections after all local bank fits. At N224
        # the top landing of LN094 fixes the angle, not the descending strip.
        by={e['id']:e for e in self.edges}
        from field import shrine_toe,pass_walk
        pass_walk(by,nodes)
        shrine_toe(by,nodes)
        if 'road45:1' in by and 'LN094' in by:
            top=by['LN094']['rows'][-1]
            end=by['road45:1']['rows'][-1]
            assert top[:3]==end[:3]
            end[3:7]=top[5:7]+top[3:5]
        # Millimetre rounding on the two independently sampled banks.
        for before,after in [('osm_425895872.0','osm_425895874.0'),
                             ('gsi_rdcl_234.0','gsi_rdcl_156.0')]:
            if before in by and after in by:
                head,tail=by[after]['rows'][0],by[before]['rows'][-1]
                assert head[:3]==tail[:3] and np.max(np.abs(np.subtract(head[3:7],tail[3:7])))<.002
                head[3:7]=tail[3:7]
        station_front.south_square(self.edges,nodes)
        if 'road47' in by and 'R47' in by:
            rail_entry.depot_banks(by)
        station_front.bus_corner(self.edges)
        import shrine_rail
        shrine_rail.flights({e["id"]:e for e in self.edges})
        import porch327
        porch327.fit(self.edges,nodes,houses)
        import island380
        island380.fit(self.edges,nodes,houses)
        import plate418
        plate418.fit(self.edges,houses)
        import inn338
        inn338.fit(self.edges,nodes,houses)
        import fork355
        fork355.fit(self.edges,nodes,houses)
        import front402
        front402.fit(self.edges,nodes,houses)
        import shutter430
        shutter430.fit(self.edges,nodes,houses)
        import station455
        station455.fit(self.edges,nodes,houses)
        if 'park:exit' in by:
            import bus439
            bus439.plaza(self.edges,nodes,by['station-s']['rows'][-1])
        if 'w751921465' in by:
            import south432
            south432.fit(self.edges,nodes,by)
        import bend460
        bend460.fit(self.edges,nodes,houses)
        import lawn391
        import curb391
        curb391.fit(self.edges,nodes,houses)
        lawn391.fit(self.edges,nodes)
        import cross339
        cross339.fit(self.edges,nodes)
        import pot255
        pot255.fit(self.edges,nodes)
        import avenue73
        avenue73.fit(by)
        import cross166
        cross166.fit(by)
        import alley89
        alley89.fit(by)
        import arcade196
        arcade196.fit(by,houses)
        import entry233
        entry233.fit(by,houses)
        import alcove242
        alcove242.fit(by,houses)
        import court330
        court330.fit(by,houses)
        import turn022
        turn022.fit(by,nodes)
        import path009
        path009.fit(by,nodes)
        import pass012
        pass012.fit(by,houses)
        import lobby316
        lobby316.fit(by,houses)
        import lot222
        lot222.fit(by,self.edges,houses,nodes)
        for e in self.edges:
            key=e['id']
            if key=='LN073:0':
                # Fit the decks after the final plan bend resamples the approach.
                from crossings import shrine_decks
                shrine_decks(e)
            rows=np.array(e['rows'])
            measured=rows[:,8]==0
            fixed=e['source'].startswith('field:') or key.startswith('shade-') or key in {'east-door','LN126','N142','LN053','upper-lane','tile-s','tile-n','school-pass','north-steps','north-ramp','north-left','north-right','north-landing','gate','gym','gym-steps','school-stair','LN094'}
            e['width_source']=e['source'] if fixed else ('GSI 2201/2221' if e.get('measured_sections',measured.any()) else 'fallback')
            e['height_source']=e['source'] if fixed else 'DEM1 + junction profile'
            if key=='LN073:0':
                e['height_source']='main walk grid cf7d39a4 decks + N182/184/186 relative bands / grade estimated'
            if key.startswith('LN055:'):e['height_source']='gate_lane.LEVEL_Z + junction'
            if key=='road45:0':
                e['estimated']=True
                e['height_source']='lanes_l2 road45 / junction'
            if key=='LN013':
                e['width_source']+=' + summit.FORK_TREAD'
                e['height_source']+=' + summit.FORK'
            if key=='LN025':e['height_source']='N026/028 tile margins + shrine_corner.LEVEL_Z + N032/033 paved lane, DEM1 transition estimated'
            if key=='tile-s':e['height_source']='cf7d39a4 walk.bin + school_pass.ALLEY_Z'
            if key.startswith(('osm_307662526.','osm_307662550.')):
                e['width_source']='GSI 2221 + estimated stair margins'
                e['estimated']=True
            if e['layer']:
                e['height_source']=e['source'] if key.startswith('osm_887936') or 'on_paving' in e and e['on_paving']=='osm_887936498.0:1' else 'level-specific estimate'
            if key.startswith('north-') or key=='tile-s':
                e['estimated']=True
            if key.startswith(('join','side')) or 'detour' in e['source'] or e['layer']:
                e['estimated']=True
            if not fixed:
                z=terrain(*rows[:,:2].T)
                mask=np.isfinite(z)
                delta=abs(rows[:,2]-z)
                e['max_dem_delta']=round(float(max(delta[mask],default=0)),2)
                iy=np.clip(np.rint(rows[:,1]-100).astype(int),0,de.shape[0]-1)
                ix=np.clip(np.rint(rows[:,0]-370).astype(int),0,de.shape[1]-1)
                if not mask.all() or inland[iy,ix].any():
                    e['height_source']+=' / gap'
                    e['estimated']=True
                if e['max_dem_delta']>1:e['estimated']=True
            if e['steps']:
                spans=np.diff(rows[:,:3],axis=0)
                grade=abs(rows[-1,2]-rows[0,2])/max(.001,np.linalg.norm(spans[:,:2],axis=1).sum())
                if key=='LN062:gate':
                    # Exclude the common forecourt and level doorstep.
                    noses=rows[rows[:,7]==1,:3]
                    run=np.diff(noses,axis=0)
                    grade=np.abs(run[:,2]).sum()/np.linalg.norm(run[:,:2],axis=1).sum()
                e['tread']='긴 디딤' if grade<=.25 else '일반'
                e['step_source']=e['source'] if fixed or key=='bath_steps' else 'DEM1 slope + source tags (estimated)'
                if not fixed and key in ('LN028','LN047','LN087:0','LN087:1'):
                    e['step_source']='world_v11.edges_t + DEM1 / estimated'
                    e['height_source']='world_v11.segs + junction'
                if not fixed:e['estimated']=True
        # Later clipping and junction edits can move an interpolated
        # tread off a surveyed bank. Only downgrade previously paired
        # cuts here, never promote an inferred width by proximity.
        east_ids={p['id'] for p in east['roads']}
        for edge in self.edges:
            if edge['id'].split('.')[0] in east_ids:
                cuts=[r for r in edge['rows'] if not r[8]]
                if cuts:self.mark_paired_margins(cuts)
        from ground import relief
        out=dict(ground=relief(self.edges,area),columns='x y height left_x left_y right_x right_y riser estimated_width',
                 nodes=nodes,edges=self.edges,houses=houses,excluded=self.omit)
        (HERE/'roads.json').write_text(json.dumps(out,ensure_ascii=False,separators=(',',':'),allow_nan=False).replace('},{','},\n{')+'\n')
        print(len(nodes),'nodes',len(self.edges),'edges',len(houses),'footprints')
if __name__=='__main__':
    g=Graph()
    g.omit.append(["w958107647","OSM 선이 B2372·B2373을 종단하고 GSI 대응선 없음. 통행 미확인"])
    pilot(g.add)
    g.save(first)
