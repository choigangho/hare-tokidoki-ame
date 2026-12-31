"""Verify source coverage and cross-level separation independently of gameplay."""
from pathlib import Path
import json
import numpy as np
import networkx as nx
import shapely as sh
from survey import base,l2,east,net,read
from inspect_roads import audit,bands,lip_points

def photo_pixels(points,eye,bearing,pitch=-25,size=640,roll=0):
    """Project (..., 3) game XYZ points into a square 90-degree view."""
    x,y,z=np.moveaxis(np.asarray(points)-eye,-1,0)
    a,b=np.radians([bearing,pitch])
    forward=x*np.sin(a)+y*np.cos(a)
    depth=forward*np.cos(b)+z*np.sin(b)
    assert np.all(depth>0)
    uv=np.stack([x*np.cos(a)-y*np.sin(a),forward*np.sin(b)-z*np.cos(b)],axis=-1)
    if roll:
        c,s=np.cos(np.radians(roll)),np.sin(np.radians(roll))
        uv=uv@np.array([[c,s],[-s,c]])
    return (size/2)*(1+uv/depth[...,None])


def visible_line(xyz,eye,bearing,pitch,roll):
    """Clip a finite stair edge at the camera plane before perspective division."""
    a,b=np.radians([bearing,pitch])
    depth=(xyz-eye)@np.array([np.sin(a)*np.cos(b),np.cos(a)*np.cos(b),np.sin(b)])
    if min(depth)<.05:
        assert len(xyz)==2 and max(depth)>.05
        i=int(np.argmin(depth))
        xyz=xyz.copy()
        xyz[i]+=(xyz[1-i]-xyz[i])*(.05-depth[i])/(depth[1-i]-depth[i])
    return photo_pixels(xyz,eye,bearing,pitch,roll=roll)


def nose_rows(edge):
    """Trim each cross-section to the part with an actual vertical face."""
    r=np.array(edge['rows'],dtype=float)
    if edge['id']=='north-right':
        # Only the face outside the elbow is visible in N102.
        r[:,3:5]=edge['elbows']
    strip=edge.get('paved_strip')
    if strip:
        cuts=r[strip['first']-1:strip['last']+1]
        if 'fractions' in strip:
            t=np.asarray(strip['fractions'])[:,None]
        else:
            t=strip['fraction']
        delta=t*(cuts[:,5:7]-cuts[:,3:5])
        if strip['side']!='right':cuts[:,3:5]+=delta
        if strip['side']!='left':cuts[:,5:7]-=delta
        for row,metres in strip.get('short_right',{}).items():
            i=int(row)
            assert strip['side']=='left' and strip['first']<=i<=strip['last']
            span=r[i,5:7]-r[i,3:5]
            width=np.linalg.norm(span)
            assert 0<metres<width
            r[i,5:7]-=span*(metres/width)
    return r


def view_rays(camera,xy):
    camera=np.asarray(camera)
    a,b,c=np.radians(camera[3:])
    right=np.array([np.cos(a),-np.sin(a),0])
    forward=np.array([np.sin(a)*np.cos(b),np.cos(a)*np.cos(b),np.sin(b)])
    up=np.cross(right,forward)
    x,y=(np.atleast_2d(xy).T-320)/320
    d=forward+np.outer(x*np.cos(c)+y*np.sin(c),right)+np.outer(x*np.sin(c)-y*np.cos(c),up)
    return camera[:3],d/np.linalg.norm(d,axis=1)[:,None]


def road73_west(by):
    # Restore the pre-split ordering for all curb, height and crossing
    # regressions. The road at the lot is split at an existing sample.
    west,mid=by['road73'],by['road73:parking']
    assert west['nodes'][1]==mid['nodes'][0]==by['parking-screen']['nodes'][1]
    tab=dict(west)
    for key in ['rows','side_heights','bank_levels','bank_cuts']:
        assert west[key][-1]==mid[key][0]
        tab[key]=west[key]+mid[key][1:]
    return tab


def avenue73_banks(by):
    names=['grass','drain','north_back','north_top','north','south','south_top','threshold']
    points={k:[] for k in names}
    for name in ['road73','road73:rail']:
        e=road73_west(by) if name=='road73' else by[name]
        indices=range(1,len(e['rows'])) if name=='road73' else range(len(e['rows'])-2,0,-1)
        for i in indices:
            r=e['rows'][i]
            a,b=np.array(r[3:7]).reshape(2,2)
            xx=np.r_[0,e['bank_cuts'][i],1]
            z=[e['side_heights'][i][0],*e['bank_levels'][i],e['side_heights'][i][1]]
            p=np.c_[a+xx[:,None]*(b-a),z]
            if name=='road73:rail':p=p[::-1]
            for k,v in zip(names,p,strict=True):points[k].append(v)
    return {k:np.array(v) for k,v in points.items()}


def check_avenue73(by,campus):
    from avenue73 import local
    lines=avenue73_banks(by)
    check_banks('avenue73_banks.csv','avenue73',lines,campus,773,2)
    west,east=road73_west(by),by['road73:rail']
    assert west['side_heights'][-1]==east['side_heights'][-1][::-1]
    assert west['bank_levels'][-1]==east['bank_levels'][-1][::-1]
    assert np.allclose(west['bank_cuts'][-1],1-np.array(east['bank_cuts'][-1][::-1]))
    for e in west,east:
        assert np.all(np.diff(e['bank_cuts'][1:],axis=1)>0)
        if e is west:
            assert np.allclose(e['side_heights'][1],e['rows'][1][2])
            assert np.allclose(e['bank_levels'][1],e['rows'][1][2])
        else:
            assert np.allclose(np.array(e['bank_levels'][1])-e['rows'][1][2],
                               [.088,0,0,.193,.179,.165])
    width=local(lines['north'])[:,1]-local(lines['south'])[:,1]
    assert 8.6<min(width)<8.85 and 9.1<max(width)<9.3
    for k in ['north','south']:
        dh=lines[k+'_top'][:,2]-lines[k][:,2]
        assert min(dh)>=0 and max(dh)<.24
    # Check the lowered aprons at the shutter, parking cut and garage.
    dh=lines['south_top'][:,2]-lines['south'][:,2]
    s=local(lines['south'])[:,0]
    assert np.array_equal(np.interp([11.,16.,20.,32.,37.,44.,47.],s,dh)<.06,
                          [False,True,False,True,False,True,False])
    # Recover metric estimates from the two picked y values independently of the kerb.
    path=np.array(west['rows'][1:]+east['rows'][-2:0:-1])
    check_relief('avenue73',57,path,campus)


def check_relief(region,count,path,campus):
    import csv
    from avenue73 import local,FRAME
    stations=local(path)[:,0]
    assert min(np.diff(stations))>0
    with Path(__file__).with_name(region+'_relief.csv').open(encoding='utf8') as f:
        rows=list(csv.DictReader(f))
    assert len(rows)==count
    for obs in rows:
        x,t,b=[int(obs[k]) for k in ('x_px','top_y_px','bottom_y_px')]
        assert 0<=x<640 and 0<t<b<640
        eye,(u,v)=view_rays(campus[region,obs['view']],[[x,t],[x,b]])
        h=np.interp(local(eye)[0],stations,path[:,2])
        for _ in range(9):
            foot=eye+v*((h-eye[2])/v[2])
            along,offset=local(foot)
            h=np.interp(along,stations,path[:,2])
        # Intersect the upper sight line with a vertical plane tangent to the rail.
        depth=(offset-local(eye)[1])/(u[:2]@FRAME[1])
        rise=eye[2]+u[2]*depth-foot[2]
        assert depth>0 and abs(h-foot[2])<1e-5
        assert (offset>0)==(obs['side']=='north')
        assert np.allclose([along,offset,rise],
            [float(obs[k]) for k in ('along_m','offset_m','estimated_rise_m')],atol=.00055,rtol=0)


def cross166_banks(by):
    from cross166 import section
    e=by['road73:rail']
    z=e['rows'][0][2]
    parts=[np.c_[p,z+np.array(r)] for p,r in zip(e['junction_parts'],e['junction_rises'],strict=True)]
    asphalt=parts[-1]
    points={'north':asphalt[:14].tolist(),'east':asphalt[14:28].tolist(),
            'west':asphalt[28:].tolist()}
    for name,k in [('north_top',3),('apron',1),('back',0)]:
        points[name]=[parts[i][0] for i in range(k,52,4)]+[parts[48+k][1]]
    for key,i in [('road88',2),('road88:east',1)]:
        profile=section(by[key],i)
        profile[:,2]+=by[key]['rows'][i][2]
        if key=='road88:east':profile=profile[::-1]
        for name,index in [('north',4),('east',5),('north_top',3),('apron',1),('back',0)]:
            if name=='east':points[name].insert(0,profile[index])
            else:points[name].append(profile[index])
    for k in ('east','west'):
        i=3 if k=='east' else 5
        r=by['road89:0']['rows'][2]
        p=[*r[i:i+2],r[2]]
        if k=='east':points[k].append(p)
        else:points[k].insert(0,p)
    points['stair']=np.c_[e['junction'][2:4],np.full(2,z)]
    return {k:np.array(v)for k,v in points.items()}


def check_cross166(by,campus):
    from cross166 import section
    e=by['road73:rail']
    banks=cross166_banks(by)
    check_banks('cross166_banks.csv','cross166',banks,campus,289,4)
    assert len(e['junction_grays'])==len(e['junction_parts'])==len(e['junction_rises'])
    heights={}
    def test_point(point,rise):
        key=tuple(np.round(point,6))
        assert abs(heights.setdefault(key,rise)-rise)<.00001
        assert 0<=rise<.24
    for p,r in zip(e['junction_parts'],e['junction_rises'],strict=True):
        for point,rise in zip(p,r,strict=True):test_point(point,rise)
    for edge in e['junction_skirt']:
        for x,y,h in edge:test_point([x,y],h)
    for approach in (e,by['road88']):
        for x,y,h in section(approach,1):
            assert tuple(np.round([x,y],6)) in heights
            test_point([x,y],h)
    for i in (2,3,6,7):
        assert heights[tuple(np.round(e['junction'][i],6))]==0
    assert np.allclose(section(by['road88'],2),section(by['road88:east'],2)[::-1])
    for key,lo,hi in [('road89:0',3.12,3.25),('railpass:s',2.25,2.4)]:
        lip=by[key]['rows'][1]
        assert lo<np.linalg.norm(np.subtract(lip[3:5],lip[5:7]))<hi
    assert banks['north_top'][4,2]-banks['north'][4,2]>.19
    assert np.max(banks['north_top'][7:12,2]-banks['north'][7:12,2])<.04
    path=np.array(road73_west(by)['rows'][1:]+e['rows'][-2:0:-1]+by['road88']['rows'][1:]
                  +by['road88:east']['rows'][1:2]+by['road90']['rows'][1:])
    check_relief('cross166',23,path,campus)


def alley89_banks(by):
    from cross166 import section
    banks={k:[] for k in ['west','westLane','eastLane','toe','top','east']}
    spans=[]
    for name in ['road89:0','road89:2']:
        edge=by[name]
        forward=name=='road89:0'
        seq=range(1,len(edge['rows'])) if forward else range(len(edge['rows'])-2,0,-1)
        for i in seq:
            row=section(edge,i)
            if forward:row=row[::-1]
            row[:,2]+=edge['rows'][i][2]
            for k,v in zip(banks,row,strict=True):banks[k].append(v)
            spans.append(row)
    result={k:np.array(v)for k,v in banks.items()}
    for k,a,b in [('stone',7,9),('brick',13,16),('wood',29,33)]:
        for i in ('toe','top','east'):
            result[k+'_'+i]=result[i][a:b+1]
    result['grateN']=spans[-3][1:3]
    result['grateS']=spans[-2][1:3]
    result['exit']=spans[1][[0,-1]]
    result['mouth']=spans[-1][[0,-1]]
    return result


def check_alley89(by,campus):
    from avenue73 import local
    from cross166 import section
    lines=alley89_banks(by)
    gate=cross166_banks(by)
    lines.update(curveE=gate['east'],curveW=gate['west'])
    check_banks('alley89_banks.csv','alley89',lines,campus,458,9)
    a,b=by['road89:0'],by['road89:2']
    assert np.allclose(section(a,-1),section(b,-1)[::-1])
    assert b['cross_drains']==[3]
    assert np.all(np.diff(local(lines['west'])[:,1])<0)
    assert np.all(np.diff(local(lines['east'])[:,1])<0)
    width=local(lines['eastLane'])[:,0]-local(lines['westLane'])[:,0]
    assert 1.8<min(width)<1.9 and 2.6<max(width)<2.8
    for e in a,b:
        assert all(len(e[name])==len(e['rows']) for name in ('bank_cuts','bank_levels','side_heights'))
        assert np.all(np.diff(np.c_[np.zeros(len(e['rows'])-1),e['bank_cuts'][1:],
                                      np.ones(len(e['rows'])-1)],axis=1)>0)
    for key in ('stone','brick','wood'):
        top,toe=lines[key+'_top'],lines[key+'_toe']
        assert np.all((top[:,2]-toe[:,2]>.13)&(top[:,2]-toe[:,2]<.22))
        assert np.allclose(top[:,2],lines[key+'_east'][:,2])
    # Keep the raw, separate image coordinates, even when the two
    # sight lines disagree and there is no defensible metric position.
    check_intersections(campus,'alley89',36,.10,21)


def check_intersections(campus,region,total,limit,accepted):
    import csv
    with Path(__file__).with_name(region+'_ties.csv').open(encoding='utf8') as f:
        ties=list(csv.DictReader(f))
    assert len(ties)==total
    good=0
    for tie in ties:
        def ray(frame,field):
            xy=[int(i)for i in tie[field].split()]
            assert len(xy)==2 and 0<=min(xy)<=max(xy)<640
            eye,(v,)=view_rays(campus[region,tie[frame]],xy)
            return eye,v
        p,u=ray('first','xy_px')
        q,v=ray('second','other_px')
        assert tie['first'][:4]!=tie['second'][:4]
        t,m=np.linalg.lstsq(np.array([u,-v]).T,q-p,rcond=None)[0]
        assert min(t,m)>0
        left,right=p+u*t,q+v*m
        gap=np.linalg.norm(left-right)
        angle=np.degrees(np.arccos(u@v))
        assert abs(gap-float(tie['separation_m']))<.000055 and abs(angle-float(tie['angle_deg']))<.00051
        coord=[tie[k]for k in ['east_m','north_m','z_m']]
        if gap>limit or not 12<angle<168:
            assert not any(coord) and '보류' in tie['use']
        else:
            good+=1
            assert np.allclose((left+right)*.5,np.array(coord,float),atol=.000055,rtol=0)
    assert good==accepted


def path009_banks(by):
    def line(key,side,start,end=None):
        p=[]
        e=by[key]
        for j,r in enumerate(e['rows'][:end]):
            if j<start:continue
            edge=r[side:side+2]
            if r[7]:p.append([*edge,e['rows'][j-1][2]])
            p.append([*edge,r[2]])
        return np.array(p)

    result={}
    for suffix,j in [('L',3),('R',5)]:
        west=line("LN065:west",j,1)
        south=line("LN106",8-j,1)
        # The return behind the drain cuts one side of the paving.
        a='fence' if j==5 else 'rock'
        result[a]=west[:12]
        result[a+'South']=south
        if a=='fence':result[a]=np.vstack((south[0],west[:12]))
        result['front'+suffix]=west[10:]
        result['far'+suffix]=np.vstack([line('LN065:1',8-j,0)[::-1],
                                        line('LN065:0',8-j,0)[:-1][::-1]])
    return result


def check_path009(by,campus):
    import csv
    check_banks('path009_banks.csv','path009',path009_banks(by),campus,103,5)
    def rows(name):
        with Path(__file__).with_name('path009_'+name+'.csv').open() as f:
            return list(csv.DictReader(f))
    def points(data):
        p=np.array([list(map(float,t.split()))for t in data.split('|')])
        assert p.shape[1]==2 and p.min()>=0 and p.max()<640
        return p
    fragments=rows('fragments')
    assert len(fragments)==28
    for f in fragments:
        assert f['accepted_riser']=='no' and ('path009',f['view']) in campus
        assert len(points(f['line_px']))>=2
        if f['lower_px']:assert len(points(f['lower_px']))>=2
    pairs=rows('vertical')
    assert len(pairs)==16
    for r in pairs:
        camera=campus['path009',r['view']]
        i=int(r['row'])
        flight=by[r['edge']]['rows']
        top=max(flight[i-1][2],flight[i][2])
        slopes=[]
        for name in ('upper_rays','toe_rays'):
            eye,xyz=view_rays(camera,points(r[name]))
            assert len(xyz)>=6
            slopes.append(xyz[:,2]/np.linalg.norm(xyz[:,:2],axis=1))
        diff=(slopes[1]/slopes[0]-1)*(eye[2]-top)
        values=[float(r[name]) for name in ('median_rise_m','low_decile_m','high_decile_m')]
        assert np.max(abs(np.quantile(diff,[.5,.1,.9])-values))<.0000051
        assert .06<values[0]<.2


def turn022_banks(by):
    lines={}
    for k,edge,n in [('rail','N022:return',20),('drop','LN004',19),('rise','LN106:rise',14)]:
        for side,j in [('L',3),('R',5)]:
            pts=[]
            for i,row in enumerate(by[edge]['rows'][1:n],1):
                if row[7]:
                    pts.append([*row[j:j+2],by[edge]['rows'][i-1][2]])
                pts.append([*row[j:j+2],row[2]])
            lines[k+side]=np.array(pts)
    return lines


def check_turn022(by,campus):
    import csv
    check_banks('turn022_banks.csv','turn022',turn022_banks(by),campus,114,4)
    def rows(name):
        with Path(__file__).with_name('turn022_'+name+'.csv').open() as f:
            return list(csv.DictReader(f))
    def points(data):
        p=np.array([list(map(float,t.split()))for t in data.split('|')])
        assert p.shape[1]==2 and p.min()>=0 and p.max()<640
        return p
    fragments=rows('fragments')
    assert len(fragments)==46
    for f in fragments:
        assert f['accepted_riser']=='no' and ('turn022',f['view']) in campus
        assert len(points(f['line_px']))>=2
        if f['other_boundary_px']:assert len(points(f['other_boundary_px']))>=2
    pairs=rows('vertical')
    assert len(pairs)==5
    for r in pairs:
        camera=campus['turn022',r['view']]
        i=int(r['row'])
        top=by['LN106:rise']['rows'][i][2]
        slopes=[]
        for name in ('top_sample_px','toe_sample_px'):
            eye,xyz=view_rays(camera,points(r[name]))
            assert len(xyz)>=14
            slopes.append(xyz[:,2]/np.linalg.norm(xyz[:,:2],axis=1))
        diff=(slopes[1]/slopes[0]-1)*(eye[2]-top)
        values=[float(r[name]) for name in ('median_rise_m','low_decile_m','high_decile_m')]
        assert np.max(abs(np.quantile(diff,[.5,.1,.9])-values))<.0000051
        assert values[1]<top-by['LN106:rise']['rows'][i-1][2]<values[2]+.003


def pass012_banks(by):
    a=np.asarray(by['LN126']['rows'])[47:]
    lines={'wall':a[:,[3,4,2]],'edge':a[:,[5,6,2]]}
    for name,key,i,first,end in [('west','LN041',5,13,66),('east','LN041',3,13,66),
                                 ('rail','LN028',3,18,34),('drain','LN028',5,18,34)]:
        flight=by[key]
        pts=[]
        for j in range(first,end):
            row=flight['rows'][j]
            if row[7]:
                z=row[2]+flight['riser_m'][j] if key=='LN041' else flight['rows'][j-1][2]
                pts.append([*row[i:i+2],z])
            pts.append([*row[i:i+2],row[2]])
        lines[name]=np.array(pts)
    return lines


def check_pass012(by,campus):
    check_banks('pass012_banks.csv','pass012',pass012_banks(by),campus,149,7)
    import csv
    def load(name):
        with Path(__file__).with_name('pass012_'+name+'.csv').open() as f:
            return list(csv.DictReader(f))
    def points(data):
        p=np.asarray([list(map(float,u.split())) for u in data.split('|')])
        assert p.shape[1]==2 and p.min()>=0 and p.max()<640
        return p
    pairs=load('ties')
    assert len(pairs)==40
    for r in pairs:
        a,b=[view_rays(campus['pass012',r[k]],points(r['pixel_'+k])) for k in 'ab']
        p,q=a[1][0],b[1][0]
        angle=np.degrees(np.arccos(np.clip(p@q/np.linalg.norm(p)/np.linalg.norm(q),-1,1)))
        assert .24<np.linalg.norm(a[0]-b[0])<.27 and r['accepted_m']=='no'
        assert abs(angle-float(r['angle_deg']))<.00001,(angle,r)
    fragments=load('fragments')
    assert len(fragments)==117
    for r in fragments:
        assert ('pass012',r['view']) in campus and r['interpretation']
        assert len(points(r['line_px']))>=2
        if r['possible_foot_px']:assert len(points(r['possible_foot_px']))>=2
    assert {int(r['rank']) for r in fragments if r['area']=='LN041'}==set(range(53,60))
    e=by['LN041']
    assert {int(i)for i in e['nose_cuts']}==set(range(60,65))
    assert .065<min(e['riser_m'][60:66])<max(e['riser_m'][60:66])<.12


def lobby316_banks(by):
    road=by['road93']
    banks={k:[] for k in ('north','curbN','guideN','guideS','curbS','south')}
    for j,row in enumerate(road['rows'][13:],13):
        a,b=np.reshape(row[3:7],(2,2))
        f=road['bank_cuts'][j]
        assert min(np.diff(f))>0 and 0<f[0]<f[-1]<1
        heights=road['bank_levels'][j]
        assert heights[1:5]==[row[2]]*4 and row[2]<=min(heights)<=max(heights)<row[2]+.10
        for k,i in zip(('curbN','guideN','guideS','curbS'),(0,2,3,5)):
            t=f[i]
            banks[k].append([*(a+(b-a)*t),heights[i]])
        zn,zs=road['side_heights'][j]
        if j<=33 or j in (43,44):banks['north'].append([*a,zn])
        if j<=23 or j>=37:banks['south'].append([*b,zs])
    for k,span,j in [('parking',range(46,len(road['rows'])),0),('garage',range(24,37),1)]:
        a=3+2*j
        banks[k]=[road['rows'][i][a:a+2]+[road['side_heights'][i][j]]for i in span]
    banks['garageW']=[road['rows'][23][5:7]+[road['side_heights'][23][1]],banks['garage'][0]]
    prev=road['rows'][12]
    banks['north'].insert(0,prev[3:5]+[prev[2]])
    return {k:np.asarray(p)for k,p in banks.items()}


def check_lobby316(by,campus):
    from court330 import local,T
    import csv
    traces=lobby316_banks(by)
    check_banks('lobby316_banks.csv','lobby316',traces,campus,225,7)
    check_intersections(campus,'lobby316',67,.12,39)
    width=np.linalg.norm(traces['curbN']-traces['curbS'],axis=1)
    assert 8.8<min(width)<8.86 and 9.23<max(width)<9.32
    e=by['road93']
    zone=e['first_bank']
    assert (zone['start'],zone['end'])==(33,43)
    stair=zone['stairs']['lobby']
    front=np.array(stair['fronts'])
    panels=zone['panels']
    faces=[p for shade,p in panels if shade in (.34,.37)]
    assert np.array_equal(np.asarray(faces)[:,3:1:-1],front[:2])
    curb=traces['curbN'][20:31]
    outline=sh.Polygon(np.vstack([curb[:,:2],np.array(e['rows'][33:44])[::-1,3:5]]))
    surface=[sh.Polygon(np.array(p)[:,:2]) for shade,p in panels if shade>.45]
    assert abs(sum(p.area for p in surface)-outline.area)<1e-6
    assert sh.union_all(surface).symmetric_difference(outline).area<1e-6
    for j,(shade,pts) in enumerate(panels[:10]):
        assert np.array_equal(pts[:2],curb[j:j+2])
    def load(name):
        with Path(__file__).with_name('lobby316_'+name+'.csv').open(encoding='utf8') as f:
            return list(csv.DictReader(f))
    entries=load('steps')
    assert len(entries)==14
    for row in entries:
        assert row['edge']=='road93' and row['opening']=='lobby'
        i=int(row['index'])-1
        a,b=local(front[i]),local(front[i+1])
        runs=b[:,1]-np.interp(b[:,0],*a.T)
        check_flight_observation(stair,i,row,campus['lobby316',row['view']],runs)
    for n in ['N316','N333','N324','N309']:
        for j in ('1','2'):
            assert sum(r['index']==j and r['view'][:4]==n for r in entries)==(1 if n=='N309' else 2)
    # No access through the private stair. Check the conditional
    # rays independently of the two modeled pavement risers.
    inner=load('inner')
    assert len(inner)==14
    last=front[2,0,2]
    for i,r in enumerate(inner):
        pts=np.array([list(map(int,p.split()))for p in r['pixels'].split('|')])
        assert len(pts)>=3 and pts.min()>=0 and pts.max()<640 and r['limits']
        assert int(r['band_from_bottom'])==i%10+1
        assert (r['observed']=='후보')==(6<=i<10)
        if i>=6:
            assert not any(r[k]for k in ('z_est_m','rise_est_m','next_run_est_m','plane_u_est_m'))
            continue
        eye,(ray,)=view_rays(campus['lobby316',r['view']],pts[:1])
        t=(float(r['plane_u_est_m'])-local(eye)[0])/(ray[:2]@T[0])
        p=eye+t*ray
        assert t>0 and np.allclose([p[2],p[2]-last],[float(r['z_est_m']),float(r['rise_est_m'])],rtol=0,atol=.000051)
        if i:assert abs(local(p)[1]-previous-float(inner[i-1]['next_run_est_m']))<.000051
        last,previous=p[2],local(p)[1]


def court330_banks(by):
    west,east,lane=[by[k] for k in ['road87:1','road93','road81:coast']]
    banks={k:[] for k in ['north','curbN','guideN','guideS','curbS','south']}
    def append(pts):
        for k,p in zip(banks,pts,strict=True):
            banks[k].append(p)
    def profile(row,f):
        a,b=np.array(row[3:7]).reshape(2,2)
        return [[*(a+t*(b-a)),row[2]] for t in f]
    for row,(f,z) in list(zip(west['rows'][1:],west['park_sections']['rows'],strict=True))[::-1]:
        assert z==[row[2]]*9 and min(np.diff(f))>0
        append(profile(row,[1,f[5],f[3],f[2],f[0],0]))
    parts=lane['junction_parts']
    for i in range(1,10):
        # The outside edges of the junction are polylines, not stripes.
        for k,j in [('curbN',1),('guideN',3),('guideS',4),('curbS',6)]:
            banks[k].append([*parts[j][i],lane['rows'][0][2]])
    for k,i in [('north',2),('north',3)]:
        banks[k].append([*lane['junction'][i],lane['rows'][0][2]])
    for row,f in zip(east['rows'][1:14],east['bank_cuts'][1:14],strict=True):
        assert min(np.diff(f))>0
        append(profile(row,[0,f[0],f[2],f[3],f[5],1]))
    traces={k:np.array(v) for k,v in banks.items()}
    rows=np.asarray(lane['rows'])[1:39]
    traces['wallE']=rows[:,[5,6,2]]
    traces['wallW']=rows[:,[3,4,2]]
    traces['verge']=np.array([profile(row,f)[0] for row,f in zip(rows,lane['bank_cuts'][1:39],strict=True)])
    traces['mouth']=np.array([traces[k][0] for k in ['wallW','wallE']])
    traces['rear']=np.array([traces['wallW'][-1],lane['rows'][39][3:5]+[lane['rows'][39][2]]])
    traces['carport']=np.array([east['apron'][-1],east['apron_panels'][0][1][-1]])
    return traces


def check_court330(by,campus):
    from court330 import local
    import csv
    traces=court330_banks(by)
    check_banks('court330_banks.csv','court330',traces,campus,361,7)
    check_intersections(campus,'court330',80,.12,52)
    lane=by['road81:coast']
    span=np.linalg.norm(traces['wallE']-traces['wallW'],axis=1)
    assert 6.8<span[0]<6.95 and span.max()>7.35
    assert np.all(np.diff(local(traces['wallE'])[:,1])>0)
    r=np.asarray(lane['rows'])
    assert 1<np.linalg.norm(r[40,3:5]-r[40,5:7])<1.21
    assert np.allclose(np.array(lane['through_2221']).reshape(-1,2,2)[1:].mean(1),r[2:39,:2],atol=.001,rtol=0)
    e=by['road93']
    assert e['apron'][:11]==[row[5:7]+[row[2]] for row in e['rows'][2:13]]
    apron=sh.Polygon(np.asarray(e['apron'])[:,:2])
    floor=[sh.Polygon(np.array(pts)[:,:2])for shade,pts in e['apron_panels'] if shade>.45]
    assert all(p.equals(p.convex_hull) for p in floor)
    assert abs(sum(p.area for p in floor)-apron.area)<1e-6
    assert sh.union_all(floor).symmetric_difference(apron).area<1e-6
    stair=e['door_steps']
    front=np.array(stair['fronts'])
    assert 1.46<np.linalg.norm(front[1,1]-front[1,0])<1.58
    faces=[p for shade,p in e['apron_panels'] if shade in (.36,.365)]
    assert np.array_equal(np.array(faces)[:,3:1:-1],front[:2])
    with Path(__file__).with_name('court330_steps.csv').open(encoding='utf8') as f:
        entries=list(csv.DictReader(f))
    for row in entries:
        assert row['edge']=='road93' and row['opening']=='door'
        i=int(row['index'])-1
        # Compare run in the inward direction, not the diagonal
        # between the outside corners of two unequal-width treads.
        a,b=local(front[i]),local(front[i+1])
        runs=np.interp(b[:,0],*a.T)-b[:,1]
        check_flight_observation(stair,i,row,campus['court330',row['view']],runs)
    assert len(entries)==6
    assert {(int(a['index']),a['view'][:4]) for a in entries}=={(i,n) for i in (1,2) for n in ['N316','N322','N340']}


def alcove242_banks(by):
    turn,screen=[by[k] for k in ['road79:alley','road77:screen']]
    lines={k:[] for k in ['north','seamN','seamS','south']}
    def road(e,rev):
        for i in (range(len(e['rows'])-1,0,-1) if rev else range(1,len(e['rows']))):
            if i==1 and not rev:continue
            row=e['rows'][i]
            a,b=np.array(row[3:7]).reshape(2,2)
            f=e['bank_cuts'][i]
            pts=a+np.array([0,np.mean(f[:2]),np.mean(f[2:]),1])[:,None]*(b-a)
            for k,p in zip(lines,pts[::-1] if rev else pts):
                if lines[k] and np.linalg.norm(np.subtract(lines[k][-1][:2],p))<.00001:continue
                lines[k].append([*p,row[2]])
    def seams(e,north,south):
        for i,k in [(1,'seamN'),(3,'seamS')]:
            a,b=np.split(np.array(e['junction_parts'][i]),2)
            lines[k].extend([*p,e['rows'][0][2]] for p in ((a+b[::-1])/2)[1:])
        lines['north'].extend([*e['junction'][j],e['rows'][0][2]] for j in north)
        lines['south'].extend([*e['junction'][j],e['rows'][0][2]] for j in south)
    road(turn,True)
    seams(turn,[2,3,4],[6,5])
    road(by['road77'],False)
    road(screen,True)
    seams(screen,[2],[13,12,4,3])
    lines={k:np.array(v) for k,v in lines.items()}
    r=np.array(by['road81']['rows'])[1:5]
    lines['entry']=np.stack([r[0,[5,6,2]],r[0,[3,4,2]]])
    lines['toe']=r[:,[3,4,2]]
    a=np.array(screen['junction_parts'][5])[4:0:-1]
    assert np.array_equal(a,lines['toe'][:,:2])
    lines['rim']=np.c_[a,screen['rows'][0][2]+np.array(screen['junction_rises'][5][4:0:-1])]
    lines['cycle']=np.array([[*screen['junction'][4],screen['rows'][0][2]],[*screen['junction_parts'][5][-1],screen['rows'][0][2]]])
    block=np.array(screen['junction'][5:8])
    lines['cycleBack']=np.c_[block,np.full(len(block),screen['rows'][0][2])]
    a=np.array(turn['junction_parts'][5])
    lines['grate']=np.c_[(a[[0,3]]+a[[1,2]])/2,[turn['rows'][0][2]]*2]
    bay=np.array(turn['apron'])
    lines['bayFront']=bay[[1,0,4]]
    lines['bayRear']=bay[[2,3]]
    lines['bayEnd']=bay[[4,3]]
    return lines


def check_alcove242(by,campus):
    from entry233 import in_shop
    traces=alcove242_banks(by)
    check_banks('alcove242_banks.csv','alcove242',traces,campus,406,6)
    check_intersections(campus,'alcove242',34,.12,29)
    e=by['road77:screen']
    assert len(e['junction_skirt'])==6
    for i,(a,b) in enumerate(e['junction_skirt']):
        assert a==e['junction_parts'][5][i]+[e['junction_rises'][5][i]]
        assert b==e['junction_skirt'][(i+1)%6][0]
    bay=by['road79:alley']
    assert bay['apron'][0]==bay['junction'][0]+[bay['rows'][1][2]]
    assert np.allclose(np.array(bay['apron'][4]),.296*np.array(bay['apron'][0])+
                       .704*np.array(bay['rows'][2][3:5]+[bay['rows'][2][2]]),rtol=0,atol=1e-6)
    assert 2<np.linalg.norm(np.diff(traces['bayEnd'],axis=0))<2.3
    risers=traces['rim'][:,2]-traces['toe'][:,2]
    assert .09<min(risers)<.12 and .15<max(risers)<.18
    assert np.all(np.diff(risers)>0)
    lane=by['road81']
    r=np.asarray(lane['rows'])[1:11]
    widths=np.linalg.norm(r[:,5:7]-r[:,3:5],axis=1)
    assert .54<min(widths)<.56 and .72<widths[-1]<.79
    assert np.all(np.diff(in_shop(traces['toe'])[:,1])<0)
    assert np.linalg.norm(np.diff(traces['grate'],axis=0))>2.4
    for k in ['seamN','seamS']:
        u=in_shop(traces[k])[:,0]
        assert np.all(np.diff(u)>0)
        assert np.allclose(traces[k][-1],entry233_banks(by)[k][0],rtol=0,atol=.00001)
    assert len(traces['seamN'])==len(traces['seamS'])


def entry233_banks(by):
    # The two mats, door recesses and drive interrupt the outer street
    # line. Keep those breaks when projecting the visible thresholds.
    road,west,park=[by[k] for k in ('road80','road80:west','parking-screen')]
    groups={k:[] for k in ('north','seamN','seamS','south')}
    for e,seq in [(road,range(1,len(road['rows']))),(west,[1])]:
        for i in seq:
            row=e['rows'][i]
            a,b=np.array(row[3:7]).reshape(2,2)
            t=e['bank_cuts'][i]
            pts=a+np.array([0,np.mean(t[:2]),np.mean(t[2:]),1])[:,None]*(b-a)
            for key,p in zip(groups,pts if e is road else pts[::-1]):
                groups[key].append([*p,row[2]])
    z=west['rows'][0][2]
    for k,i in [('seamN',1),('seamS',3)]:
        a,b=np.split(np.array(west['junction_parts'][i]),2)
        for p in ((a+b[::-1])/2)[1:]:
            groups[k].append([*p,z])
    groups['south'].append([*west['junction'][5],z])
    groups['north'].extend([*p,z] for p in west['junction'][2:5])
    out={k:np.asarray(v) for k,v in groups.items()}
    r=np.array(park['rows'])[1:-1]
    out['lotW']=r[:,[3,4,2]]
    out['lotE']=r[:,[5,6,2]]
    out['grate']=np.stack([out['lotW'][1:3].mean(0),out['lotE'][1:3].mean(0)])
    out['rail']=np.array(park['apron'][2:-1])
    return out


def check_flight_observation(flight,i,item,cam,runs=None):
    fronts=np.asarray(flight['fronts'])
    front=fronts[i]
    base=front.copy()
    base[:,2]=fronts[i-1,0,2] if i else flight['grade']
    h=front[0,2]-base[0,2]
    if runs is None:runs=np.linalg.norm(fronts[i+1,:,:2]-front[:,:2],axis=1)
    metrics=[h,*runs,np.linalg.norm(front[0]-front[1])]
    assert 0<h<=.30 and min(runs)>.18
    assert np.allclose(metrics,[float(item[t]) for t in ('rise_est_m','west_run_est_m','east_run_est_m','span_est_m')],atol=.000051,rtol=0)
    key=item['view']
    state=flight['observed'][i]
    assert item['visible']=={'occluded':'가림·후보 제외','uncertain':'경계 불확실','partial':'부분'}[state]
    hidden=state=='occluded' or (state=='uncertain' and key.endswith('+00'))
    assert bool(item['lower_px'])!=hidden and item['limits']
    residuals=[]
    for face,label in [(front,'upper_or_candidate_px'),(base,'lower_px')]:
        if not item[label]:continue
        pts=np.array([list(map(int,p.split())) for p in item[label].split('|')])
        assert len(pts)>=2 and pts.min()>=0 and pts.max()<640
        segment=sh.LineString(visible_line(face,cam[:3],*cam[3:]))
        residuals.extend(sh.distance(sh.points(pts),segment))
    assert abs(max(residuals)-float(item['max_px']))<.0051
    assert abs(np.median(residuals)-float(item['median_px']))<.0051


def check_entry233(by,campus):
    import csv
    from entry233 import in_shop
    lines=entry233_banks(by)
    check_banks('entry233_banks.csv','entry233',lines,campus,292,5)
    check_intersections(campus,'entry233',32,.18,15)
    for view in ['N161_h135_p-25','N161_h180_p-25','N162_h180_p-25','N158_h135_p-25']:
        assert np.array_equal(campus['entry233',view],campus['avenue73',view])
    lot=by['parking-screen']
    road=road73_west(by)
    a=lot['apron']
    assert a[2:-1]==[r[5:7]+[h[1]] for r,h in zip(road['rows'][40:77],road['side_heights'][40:77])]
    assert by['road73:parking']['flush_start'] and by['road73']['flush_end']
    assert lot['shared_end'] and lot['rows'][-1][:3]==road['rows'][65][:3]
    s=sh.Polygon(np.array(a)[:,:2])
    assert s.is_valid and s.area>8
    pieces=[sh.Polygon(np.array([a[0],p,q])[:,:2]) for p,q in zip(a[1:],a[2:])]
    assert abs(sum(p.area for p in pieces)-s.area)<1e-6
    assert sh.union_all(pieces).symmetric_difference(s).area<1e-6
    section=in_shop(lines['lotE'])-in_shop(lines['lotW'])
    assert 5.7<section[:,0].min()<5.95 and 16<section[:,0].max()<16.55
    assert min(np.diff(lines['lotW'][:,2]))>=0
    edge=by['road80']
    shoulder=edge['first_bank']
    bands=[]
    for i in range(1,len(edge['rows'])):
        a,b=np.array(edge['rows'][i][3:7]).reshape(2,2)
        bands.append([a,a+edge['bank_cuts'][i][0]*(b-a)])
    strip=sh.Polygon([p for p,q in bands]+[q for p,q in bands[::-1]])
    patches=[sh.Polygon(np.asarray(p)[:,:2]) for _,p in shoulder['panels']]
    floor=[p for p in patches if p.area>1e-9]
    assert abs(sum(p.area for p in floor)-strip.area)<1e-5
    assert sh.union_all(floor).symmetric_difference(strip).area<1e-5
    seen={}
    with Path(__file__).with_name('entry233_steps.csv').open(encoding='utf8') as f:
        for item in csv.DictReader(f):
            k,i=item['opening'],int(item['index'])-1
            key=item['view']
            assert item['edge']=='road80' and key.startswith('N233_')
            flight=shoulder['stairs'][k]
            check_flight_observation(flight,i,item,campus['entry233',key])
            seen.setdefault((k,i),set()).add(key)
    assert set(seen)=={(t,i) for t,n in [('recess',6),('tile',3)] for i in range(n)}
    assert all(len(v)==4 for v in seen.values())


def arcade196_banks(by):
    '''Rebuild all the surveyed lines from the shipped geometry.'''
    from arcade196 import WEST,GATE,EAST,FORK,SEA
    traces={key:[] for key in ['north','seamN','seamS','south']}
    def append(rows):
        for key,values in zip(traces,rows,strict=True):
            if traces[key]:
                assert np.allclose(traces[key][-1],values[0],atol=2e-6,rtol=0),key
                values=values[1:]
            traces[key].extend(values)
    def profile(e,reverse=False):
        sections=[]
        for row,f in zip(e['rows'][1:],e['bank_cuts'][1:],strict=True):
            if not f:break
            a,b=np.asarray(row[3:7]).reshape(2,2)
            z=row[2]
            pts=a+np.r_[0,np.mean(f[:2]),np.mean(f[2:]),1][:,None]*(b-a)
            sections.append(np.c_[pts,np.full(4,z)])
        v=np.asarray(sections)
        if reverse:v=v[::-1,::-1]
        append(v.transpose(1,0,2))
    def fork(e):
        edge=e['junction']
        z=e['rows'][0][2]
        def stripe(i):
            p=np.asarray(e['junction_parts'][i])
            l,r=np.split(p,2)
            assert (.047<np.linalg.norm(l-r[::-1],axis=1)).all()
            return (l+r[::-1])*.5
        def level(pts):
            return np.c_[pts,np.full(len(pts),z)]
        append([level(edge[1:5]),level(stripe(1)),level(stripe(3)),level([edge[0]]+edge[5:][::-1])])
    profile(by[WEST])
    profile(by[GATE],True)
    fork(by[GATE])
    profile(by['road92'])
    profile(by[FORK],True)
    fork(by[FORK])
    profile(by[EAST])
    result={k:np.array(v) for k,v in traces.items()}
    result['mouth']=np.array([p+[by[FORK]['rows'][0][2]] for p in by[FORK]['junction'][2:4]])
    panel=np.array(by[FORK]['junction_parts'][6])
    for key,a in [('grateIn',panel[:2]),('grateOut',panel[3:1:-1])]:
        result[key]=np.c_[a,np.full(2,by[FORK]['rows'][0][2])]
    result['grate']=(result['grateIn']+result['grateOut'])*.5
    path=[]
    for row,f in zip(by[SEA]['rows'],by[SEA]['bank_cuts'],strict=True):
        if f is None:continue
        a,b=np.asarray(row[3:7]).reshape(2,2)
        path.append(np.c_[a+np.r_[0,f,1][:,None]*(b-a),np.full(4,row[2])])
    for k,a in zip(('seaE','clearE','clearW','seaW'),np.asarray(path).transpose(1,0,2),strict=True):
        result[k]=a
    assert np.allclose(result['grateOut'],[result['clearW'][0],result['clearE'][0]],atol=.000001,rtol=0)
    return result


def check_arcade196(by,campus):
    from avenue73 import local
    lines=arcade196_banks(by)
    check_banks('arcade196_banks.csv','arcade196',lines,campus,519,4)
    check_intersections(campus,'arcade196',64,.15,56)
    for view in ('N205_h000_p-25','N205_h315_p-25'):
        assert np.array_equal(campus['arcade196',view],campus['alley89',view])
    n,s=[local(lines[k]) for k in ['seamN','seamS']]
    assert min(np.diff(n[:,0]))>0 and min(np.diff(s[:,0]))>0
    width=n[:,1]-s[:,1]
    assert 5.36<width.min()<5.45 and 5.69<width.max()<5.78
    assert 1.43<np.linalg.norm(np.diff(lines['grate'],axis=0))<1.53
    assert np.all(np.diff(lines['clearE'][:,2])<0)
    assert min(np.linalg.norm(lines['clearW']-lines['clearE'],axis=1))>1.36
    assert np.min(np.linalg.norm(lines['seaE']-lines['seaW'],axis=1))>2


def check_locked_alley(by,campus):
    """Reproduce photo discrepancies without fitting or moving the protected road."""
    import csv
    q=np.vstack([by['tile-s']['rows'],by['tile-n']['rows'][1:]])
    assert np.all(np.diff(q[:,1])>0)
    check_banks('locked_banks.csv','locked1',{'west':q[:,[3,4,2]],'east':q[:,[5,6,2]]},
                campus,183,13)

    pre=np.array(by['tile-n']['rows'])
    stairs=np.array(by['school-pass']['rows'])
    approach=np.vstack([pre,stairs[:10]])
    landing=stairs[18:]
    lines={name:line[:,[i,i+1,2]] for name,line,i in (
        ('west',approach,3),('east',approach,5),('postW',landing,3),('postE',landing,5))}
    check_banks('locked_pass.csv','lockedN',lines,campus,102,15)
    south={st for region,st in campus if region=='locked1'}
    north={st for region,st in campus if region=='lockedN'}
    assert not south&north

    def records(name,rows):
        with Path(__file__).with_name(name).open(encoding='utf8') as f:
            data=list(csv.DictReader(f))
        assert len(data)==rows
        return data

    def sight(view,xy,region='locked1'):
        return view_rays(campus[region,view],xy)

    def check(row,**values):
        for key,value in values.items():
            assert abs(float(row[key])-value)<.0006,(row,key,value)

    def intersect(eye,v,q):
        # Keep the nearest forward intersection with each piecewise linear grade.
        y0,z0=q[:-1,1],q[:-1,2]
        m=np.diff(q[:,2])/np.diff(q[:,1])
        dist=(z0-eye[2]+(eye[1]-y0)*m)/(v[:,2,None]-v[:,1,None]*m)
        y=eye[1]+dist*v[:,1,None]
        ok=(dist>0)&(y>=y0)&(y<=q[1:,1])
        assert ok.any(axis=1).all()
        t=np.where(ok,dist,np.inf).min(axis=1)
        return eye+t[:,None]*v

    for row in records('locked_tiles.csv',30):
        st=row['view']
        assert st in south|north
        lane=q if st in south else landing if st.startswith('N116_') else stairs[:10]
        l,t,r,b=map(int,row['endpoints_px'].replace('|',' ').split())
        xs=np.array(list(map(int,row['joint_x_px'].split())))
        xx=np.r_[l,xs,r]
        assert len(xs)>2 and min(np.diff(xx))>0
        ratio=(r-l)*(len(xs)-1)/(xs[-1]-xs[0])
        check(row,pitches_px_ratio=ratio,width_if_11cm_m=.11*ratio)
        # A second conditional estimate intersects the strip with the fixed longitudinal grade.
        eye,v=sight(st,np.c_[xx,t+(xx-l)*(b-t)/(r-l)],'locked1' if st in south else 'lockedN')
        assert max(v[:,2])<0
        xyz=intersect(eye,v,lane)
        s=np.linalg.norm(xyz-xyz[0],axis=1)
        y=np.mean(xyz[[0,-1],1])
        check(row,width_ray_m=s[-1],pitch_ray_cm=100*(s[-2]-s[1])/(len(xs)-1),y_ray_m=y)
        check(row,width_locked_m=np.interp(y,lane[:,1],lane[:,5]-lane[:,3]))

    for row in records('locked_ties.csv',9):
        a,u=sight(row['view'],list(map(int,row['point_px'].split())))
        b,v=sight(row['other_view'],list(map(int,row['other_px'].split())))
        left,right=np.linalg.lstsq(np.stack((u[0],-v[0]),axis=1),b-a,rcond=None)[0]
        assert min(left,right)>0
        p,q2=a+left*u[0],b+right*v[0]
        angle=np.degrees(np.arccos(u[0]@v[0]))
        gap=np.linalg.norm(p-q2)
        check(row,ray_angle_deg=angle,miss_m=gap)
        if gap<.10 and 12<angle<168:
            x,y,z=(p+q2)/2
            check(row,x_est_m=x,y_est_m=y,height_est_m=z)
        else:
            assert not any(row[key] for key in ('x_est_m','y_est_m','height_est_m'))


    # Two different conditional measurements, neither independent of the protected geometry.
    # Use observed toes at a fixed northing for rise; use each fixed altitude for run.
    from photo_status import read
    traces=[o for name in ('photo_steps','foot_views') for o in read(name)
            if o['edge']=='school-pass' and o['view'].startswith('N116_')]
    def intersect_face(o,axis,which='upper_px'):
        xy=[list(map(int,p.split())) for p in o[which].split('|')]
        eye,v=sight(o['view'],xy,'pass')
        distance=(stairs[int(o['row']),axis]-eye[axis])/v[:,axis]
        assert min(distance)>0
        return eye+v*distance[:,None]
    heights={}
    for o in traces:
        if o['lower_px']:
            top=intersect_face(o,1)[:,2]
            toe=intersect_face(o,1,'lower_px')[:,2]
            heights[int(o['row']),o['view'][6:9]]=np.median(top)-np.median(toe)
    assert {k:round(float(v),3) for k,v in heights.items()}=={
        (16,'090'):.101,(17,'000'):.125,(18,'000'):.112,(17,'045'):.093,(18,'045'):.091}
    runs=[np.median(intersect_face(next(o for o in traces if int(o['row'])==i
                and o['view'][6:9]==heading),2)[:,1])
          for i,heading in [(15,'090'),(16,'090'),(17,'090'),(17,'000'),(18,'000')]]
    assert np.allclose(np.diff(runs)[[0,1,3]],[.264,.287,.276],atol=.0006)


def check_school_banks(by,campus):
    ring=np.array(by['school-stair']['junction'])
    banks={}
    for side,c,ix in [('school',5,[9,8,7,6,5]),('wood',3,[3,4])]:
        banks[side]=np.vstack([np.c_[ring[ix],np.full(len(ix),18.85)]]+
                               [np.array(by[k]['rows'])[1:-1,[c,c+1,2]]
                                for k in ('LN051','LN051:lower')])
    check_banks('school_banks.csv','school-road',banks,campus,190,6)


def check_gate_banks(by,campus):
    gate=np.array(by['LN062:gate']['rows'])
    banks={}
    for label,i in [('north',3),('south',5)]:
        cols=[i,i+1,2]
        parts=[np.array(by['front']['rows'])[1:,cols],
               np.array(by['LN062:west']['rows'])[:0:-1,[8-i,9-i,2]]]
        if label=='north':parts.append(gate[1,[5,6,2]])
        parts.append(np.array(by['LN062']['rows'])[1:12,cols])
        banks[label]=np.vstack(parts)
    check_banks('gate_lane_banks.csv','gate-lane',banks,campus,203,8)
    # N081 looks back along the side, exposing just the outer corners.
    cam=campus['gate-lane','N081_h270_p-25']
    px=photo_pixels(gate[2:7,[5,6,2]],cam[:3],*cam[3:5],roll=cam[5])
    corners=[[260,345],[273,336],[286,328],[299,316],[319,299]]
    assert np.max(abs(px-corners))<7


def check_depot_banks(by,campus):
    west=np.asarray(by['R47']['rows'])[1:]
    east=by['road47']
    r=np.asarray(east['rows'])[1:]
    assert np.array_equal(west[-1,:3],r[-1,:3])
    assert np.all(np.diff(west[:,2])>0) and np.all(np.diff(r[:,2])<0)
    rail=r[:,[3,4,2]]
    curb=r[:,[5,6,2]]
    f=np.asarray(east['bank_cuts'][1:])
    assert np.all((0<f)&(f<1))
    gutter=rail+(curb-rail)*f
    # The far rail in N274 45/90 continues past the foot of LN094.
    lane=by['road48']
    toe=np.c_[np.asarray(lane['rows'])[1:-1,5:7],
              np.asarray(lane['side_heights'])[1:-1,1]]
    banks=dict(gutter=gutter,curb=np.vstack([west[:,[3,4,2]],curb[-2::-1]]),
               rail=np.vstack([west[:,[5,6,2]],rail[-2::-1],toe]))
    check_banks('depot_banks.csv','depot',banks,campus,262,6)


def check_rail_lane_banks(by,campus):
    e=by['road48']
    r=np.asarray(e['rows'])[1:-1]
    sides=np.asarray(e['side_heights'])[1:-1]
    curb=np.c_[r[:,3:5],sides[:,0]]
    rail=np.c_[r[:,5:7],sides[:,1]]
    f=np.asarray(e['bank_cuts'][1:-1])
    assert np.all((0<f)&(f<1))
    gutter=curb+(rail-curb)*f
    banks=dict(gutter=gutter,rail=rail,curb=curb)
    check_banks('rail_lane_banks.csv','rail-lane',banks,campus,395,5)
    widths=np.linalg.norm((gutter-rail)[:,:2],axis=1)
    assert widths[0]>2.7 and 1.8<min(widths)<1.9 and max(widths[-20:])>2.5


def check_rail_step_banks(by,campus):
    lower=np.array(by['LN073:0']['rows'])
    upper=np.array(by['LN073:1']['rows'])
    all_rows=np.vstack([lower[1:],upper[1:]])
    banks={key:all_rows[:,[col,col+1,2]] for key,col in [('W',3),('E',5),('axis',0)]}
    first=np.flatnonzero(lower[:,7])[0]
    for k,row in [('south',lower[1]),('north',lower[first-1]),('landing',upper[-2])]:
        banks[k]=np.c_[row[3:7].reshape(2,2),[row[2],row[2]]]
    check_banks('rail_step_banks.csv','rail-step',banks,campus,63,4)
    assert lower[first,2]>lower[first-1,2] and upper[-3,7]
    assert max(np.diff(lower[first:,2]))<.23 and min(np.diff(upper[1:-2,2]))>.14


def check_terrace_banks(by,campus):
    lane=np.array(by['upper-lane']['rows'])[1:-1]
    stairs=by['upper-east']
    strip=stairs['paved_strip']
    run=slice(strip['first']-1,strip['last']+1)
    face=nose_rows(stairs)[run]
    outer=np.array(stairs['rows'])[run]
    banks={'north':lane[:,[3,4,2]],'south':lane[:,[5,6,2]],
           'inside':face[:,[3,4,2]],'split':face[:,[5,6,2]],'outside':outer[:,[5,6,2]]}
    check_banks('terrace_banks.csv','terrace',banks,campus,126,5)
    widths=np.linalg.norm(face[1:,3:5]-face[1:,5:7],axis=1)
    assert .65<widths[0]<.72 and .28<widths[-1]<.33
    # The fourth tread widens at the house setback.
    assert np.argmax(widths)==3 and widths[3]-widths[2]>.06
    passage=np.linalg.norm(lane[:,3:5]-lane[:,5:7],axis=1)
    assert .60<min(passage)<.70 and max(passage)>2
    # Use the same camera for the stair, the uphill route and the east fork.
    slope=np.asarray(by['LN112']['rows'])[1:-1]
    ring=np.asarray(by['LN112']['junction'])
    lip=np.c_[ring,np.full(len(ring),slope[0,2])]
    approach=by['LN048']
    road=np.asarray(approach['rows'])
    cuts=approach['bank_cuts']
    start=next(i for i,v in enumerate(cuts) if v)
    f=np.asarray(cuts[start:-1])
    assert len(cuts)==len(road) and np.all((0<f)&(f<1))
    south=road[start:-1,[3,4,2]]
    north=road[start:-1,[5,6,2]]
    banks=dict(west=np.vstack([lip[9:],slope[:,[3,4,2]]]),
               east=np.vstack([lip[4:1:-1],slope[:,[5,6,2]]]),
               north=np.vstack([road[1:-1,[5,6,2]],lip[3:0:-1]]),
               south=np.vstack([road[1:-1,[3,4,2]],lip[[6,7]]]),
               red=south+(north-south)*f)
    check_banks('mirror_banks.csv','terrace',banks,campus,304,8)
    banks['seam']=nose_rows(approach)[1:10,[5,6,2]]
    check_banks('strip_banks.csv','strip',banks,campus,315,8)


def lamp_banks(by):
    result={}
    for side,i in [('L',3),('R',5)]:
        j=8-i
        result['field'+side]=np.array(by['road15:school']['rows'])[1:,[i,i+1,2]]
        result['slope'+side]=np.array(by['LN053-outer']['rows'])[-21:,[j,j+1,2]]
        result['fence'+side]=np.vstack([
            np.array(by['road40:1']['rows'])[1:,[i,i+1,2]],
            np.array(by['road40:0']['rows'])[-2::-1,[j,j+1,2]]])
    return result


def yard_banks(by):
    """School road, rail fork and the two separate paths at the blue sheet."""
    def part(k,j,start,end):
        return np.asarray(by[k]['rows'][start:end])[:,[j,j+1,2]]
    rise,west,east=[by[k] for k in ('R40','R41fork','R41')]
    ring=np.array(rise['paving'])
    result={}
    for j,side in [(3,'s'),(5,'n')]:
        result['spur'+side.upper()]=part('R41a',j,1,15)
        result['east' if j==3 else 'west']=np.vstack([
            part('R40',j,0,-1)[::-1],part('road40:0',8-j,1,13)])
        # At the grey gate the school frontage recedes, while the
        # edge of the stepped strip remains distinct from the ramp.
        bank=nose_rows(east)[1:6]
        result['step_'+side]=bank[:,[8-j,9-j,2]].copy()
        result['step_'+side][:,2]+=east['riser_m'][1:6]
        lip=np.array(by['bath_path']['paving'])
        turn=lip[[2,5] if j==3 else [8]]
        tail=np.vstack([turn,part('R41out',8-j,1,None)])
        if j==3:
            path=np.vstack([part('R41fork',3,1,-1)[::-1],ring[[3,2]],
                            part('R41',5,2,-1),tail])
        else:
            path=np.vstack([part('R41fork',5,1,-1)[::-1],ring[[6,7]],
                            [np.nan]*3,part('R41',3,1,-1),tail])
        result[side]=path
    result['gate']=np.array(east['paving'])[[0,7,6,5]]
    return result


def incline_banks(by):
    """Return separate bank segments. Keep the opening of road42 clear."""
    paths={}
    def segments(edge,side,start,end):
        r=np.asarray(by[edge]['rows'][start:end],float)
        i=3 if side=='left' else 5
        return r[:,[i,i+1,2]]
    spur=by['road41']['junction']
    h=by['road41']['rows'][0][2]
    for side,key,reverse in [('left','s','right'),('right','n','left')]:
        base=segments('road43',side,1,-1)
        up=segments('road41',side,1,None)
        end=segments('R41out',reverse,1,None)
        fork=segments('road42',reverse,1,-1)
        paths['spur_'+key]=fork
        # Leave a separator wherever there is no bank across the fork.
        gap=[[*spur[4],h],[np.nan]*3,[*spur[5],h]] if key=='s' else []
        paths['both_'+key]=np.vstack([base,*gap,up,end[-2::-1]])
    return paths


def mesh_banks(e):
    r=np.array(e['rows'],float)
    i,j=e['paved_strip']['first'],e['paved_strip']['last']+1
    t=nose_rows(e)[i:j]
    return dict(n=r[1:-1,[5,6,2]],s=r[1:-1,[3,4,2]],
                left=np.c_[r[i:j,5:7],r[i-1:j-1,2]],
                join=np.c_[t[:,5:7],r[i-1:j-1,2]],
                stairs_house=np.c_[t[:,3:5],r[i-1:j-1,2]])


def turn_banks(by):
    def bank(edge,col):
        return np.array(by[edge]['rows'])[1:-1,[col,col+1,2]]
    def collar(edge):
        return np.array([p+[by[edge]['rows'][0][2]] for p in by[edge]['junction']])
    a=collar('N072-bend')
    b=collar('LN089')
    return dict(n=np.vstack([bank('LN043',3),a[4:6],bank('N072-bend',3),b[4:6],bank('LN089',3)]),
                s=np.vstack([bank('LN043',5),bank('N072-bend',5),bank('LN089',5)]))


def check_house_bend(by,campus):
    road=np.array(by['LN043']['rows'])[1:-1]
    crest=by['LN048']
    z=crest['rows'][0][2]
    face,lower=crest['junction_parts']
    dz=np.array(crest['lip_offsets'])
    assert face==lower[:len(face)] and len(face)==len(dz)
    assert dz[0]==dz[-1]==dz[-2]==0 and .1>dz[1]>dz[2]>0
    line=np.array(face[1:-1])
    banks=dict(n=road[:,[3,4,2]],s=road[:,[5,6,2]],
               top=np.c_[line,z+dz[1:-1]],foot=np.c_[line,np.full(len(line),z)])
    check_banks('house_bend.csv','house-bend',banks,campus,263,9)
    check_banks('lamp_banks.csv','field98',lamp_banks(by),campus,70,6)
    check_banks('yard_banks.csv','yard',yard_banks(by),campus,319,16)
    incline=incline_banks(by)
    check_banks('climb41.csv','climb41',incline,campus,349,9)
    check_banks('climb43.csv','climb43',incline,campus,288,15)
    check_banks('mesh_banks.csv','mesh59',mesh_banks(by['LN059']),campus,417,6)
    check_banks('turn_banks.csv','turn85',turn_banks(by),campus,160,10)


def fork_banks(by):
    r=np.asarray(by['LN058']['rows'])
    noses=nose_rows(by['LN058'])
    q=np.asarray(by['LN095']['rows'])[1:]
    return dict(ramp=r[1:25,[3,4,2]],stones=noses[1:24,[3,4,2]],
                curb=r[1:27,[5,6,2]],upper_l=r[23:,[3,4,2]],
                upper_r=r[23:,[5,6,2]],sea_l=q[:,[3,4,2]],sea_r=q[:,[5,6,2]])


def ridge_banks(edge):
    r=np.asarray(edge['rows'])
    n=nose_rows(edge)
    offset=np.asarray(edge['paved_strip']['seam_m'])
    assert offset.shape==(37,) and edge['paved_strip']['first']==1
    shoulder=n[:len(offset),[3,4,2]]
    delta=r[:len(offset),[3,4,2]]-shoulder
    width=np.linalg.norm(delta,axis=1)
    assert np.all((offset>=0)&(offset<width))
    return dict(left_usable=r[:,[3,4,2]],right_usable=r[:,[5,6,2]],
                left_stair_divider=shoulder+delta*(offset/width)[:,None])


def doorstep_banks(by):
    r=np.asarray(by['w683812577-0']['rows'])
    # The channel and the wall can be seen separately in both directions.
    turn=np.argmin(abs(r[:,0]-247.04))
    end=np.argmin(abs(r[:,0]-262.75))
    return {name:r[sl][:,[i,i+1,2]] for name,i,sl in [
        ('fence',5,slice(0,turn+1)),('bush',3,slice(0,turn+1)),
        ('stone',5,slice(turn-1,end)),('eave',3,slice(turn-1,end))]}


def crest_banks(by):
    """Wall and roof side seen uphill from N008. The lawn is a side recess."""
    def section(k,side,sl=slice(1,None)):
        return np.array(by[k]['rows'])[sl][:,[side,side+1,2]]
    rail=np.vstack((section('LN128',3)[::-1],section('LN128:upper',5,slice(1,-1))))
    wall=section('LN128:upper',3,slice(1,-1))
    return {'low-wall':section('LN128',5),'low-rail':section('LN128',3),
            'net':np.vstack((section('LN128',5)[1::-1],wall[:4])),
            'rail':rail,'wall':np.vstack((wall,section('LN128:rise',3,slice(1,6)))),
            'slope-l':np.vstack((section('LN128:rise',3,slice(4,None)),
                                 section('join27',3),section('w683812577-0',3,slice(1,10)))),
            'slope-r':np.vstack((section('LN128:rise',5,slice(4,None)),
                                 section('join27',5),section('w683812577-0',5,slice(1,10))))}


def fieldbanks(by):
    # Continue across the mouths to the far bend seen from N218.
    lane=np.array(by['road28']['rows'])[1:-1]
    rim=np.array(by['LN145']['junction'])
    far=np.array(by['join21']['paving'])
    tail=np.vstack([by['road26:0']['rows'][1:]]+
                   [by[k]['rows'][1:] for k in ('road26:1','road26:2','road7:1')])
    banks={}
    for name,col,corner in [('low',3,9),('wall',5,2)]:
        cols=[col,col+1,2]
        link=far[2:4] if col==5 else np.empty((0,3))
        banks[name]=np.vstack(([*rim[corner],lane[0,2]],lane[:,cols],link,tail[:,cols]))
    return banks


def shade_banks(by):
    paths={}
    for name,col in [('house',3),('rock',5)]:
        cols=[col,col+1,2]
        paths[name]=np.vstack([np.array(by['shade-low']['rows'])[1:,cols],
                               np.array(by['shade-middle']['rows'])[1:,cols],
                               np.array(by['shade-steps']['rows'])[1:,cols]])
        paths['wood_'+name]=np.array(by['shade-wood']['rows'])[:,cols]
    for name,col in [('fence',3),('grate',5)]:
        paths[name]=np.array(by['shade-high']['rows'])[1:,[col,col+1,2]]
    return paths


def vine_banks(by):
    banks={}
    for suffix,col in [('l',3),('r',5)]:
        cols=[col,col+1,2]
        banks['side_'+suffix]=np.vstack([np.array(by['LN060']['rows'])[1:,cols],
                                        np.array(by['LN147']['rows'])[1:,cols]])
        for side in ('high','low'):
            e=by['vine-'+side]
            path=np.array(e['rows'])[1:,cols]
            if side=='low' and col==5:
                path[:,2]+=e['riser_m'][1:]
            banks[side+'_'+suffix]=path
    for side,col in [('high',5),('low',3)]:
        e=by['vine-'+side]
        path=nose_rows(e)[1:-1,[col,col+1,2]]
        if side=='low':
            path[:,2]+=e['riser_m'][1:-1]
        banks[side+'_divide']=path
    banks['mouth']=np.array(by['vine-low']['rows'])[1,3:7].reshape(2,2)
    banks['mouth']=np.c_[banks['mouth'],np.full(2,by['vine-low']['rows'][1][2])]
    return banks


def frontage_banks(by):
    """North frontage in increasing station order. Bridge the two lane openings only at their mouth chords."""
    def banks(key,col,start=0):
        return np.asarray(by[key]['rows'])[start:,[col,col+1,2]]
    w='road49:1'
    e='road49:0'
    p='w958107797-1'
    q='w958107647'
    a='road56'
    b='road56:rail'
    track=np.vstack((banks('road37',3)[:38][::-1],banks(w,3,1)[::-1],
                     [*by[e]['junction'][2],by[e]['rows'][1][2]],
                     banks(e,5,1),banks(a,3)[::-1],banks(b,3)[::-1]))
    front=np.vstack((banks('road37',5)[:38][::-1],banks(w,5,1)[::-1],
                     banks(p,3,1)[0],banks(p,5,1)[0],banks(e,3,1),
                     banks(a,5)[::-1],banks(b,5)[::-1]))
    left,right=banks(p,3),banks(p,5)
    out=dict(shop=front,track=track,west=banks(q,3,1),east=banks(q,5,1),
             mouth=np.stack((left[1],right[1])))
    strip=by[p]['paved_strip']
    idx=slice(strip['first']-1,strip['last']+1)
    toe=left[idx]+np.asarray(strip['fractions'])[:,None]*(right[idx]-left[idx])
    top=toe.copy()
    top[:,2]+=strip['raised_m']
    out['lip_toe']=np.vstack((left[idx][0],toe))
    out['lip_top']=np.vstack((left[idx][0]+[0,0,strip['raised_m'][0]],top))
    return out


def sill_heights(campus):
    """Independent top and foot x, with the toe on the apron reference plane."""
    import csv
    z0=3.686
    with Path(__file__).with_name('lip318.csv').open(encoding='utf8') as f:
        traces=list(csv.DictReader(f))
    for top,toe in zip(traces[::2],traces[1::2],strict=True):
        key=top['view']
        assert key==toe['view'] and top['bank'].replace('_top','_toe')==toe['bank']
        x,y,z,yaw,pitch,roll=campus['arc49',key]
        h,p,r=np.radians([yaw,pitch,roll])
        right=np.array([np.cos(h),-np.sin(h),0])
        forward=np.array([np.sin(h)*np.cos(p),np.cos(h)*np.cos(p),np.sin(p)])
        up=np.cross(right,forward)
        def rays(v):
            u,w=(np.array([list(map(float,q.split())) for q in v['pixels'].split('|')])/320-1).T
            return (forward+np.outer(u*np.cos(r)+w*np.sin(r),right)
                    +np.outer(u*np.sin(r)-w*np.cos(r),up))
        for i,(t,b) in enumerate(zip(rays(top),rays(toe),strict=True)):
            assert b[2]<t[2]<0
            foot=b*((z0-z)/b[2])
            point=t*(t[:2]@foot[:2])/(t[:2]@t[:2])
            gap=np.linalg.norm(point[:2]-foot[:2])
            yield (key,top['bank'].split('_')[0],i,z0,*np.round(
                [x+foot[0],y+foot[1],z+point[2]-z0,gap],4))


def check_frontage(by,campus):
    import csv
    from station_lane import along
    lines=frontage_banks(by)
    check_banks('frontage_banks.csv','arc49',lines,campus,291,4)
    # The end of the exposed front and the start of the shaded return
    # are separate observations, with no match through the worn corner.
    apron={tag+'_'+k:lines['lip_'+k][ix] for k in ('top','toe')
           for tag,ix in [('front',slice(0,2)),('return',slice(1,5))]}
    check_banks('lip318.csv','arc49',apron,campus,92,3.6)
    cuts=np.asarray(by['w958107797-1']['rows'])[2:8,5:7]
    clear=np.linalg.norm(cuts-lines['lip_toe'][1:,:2],axis=1)
    assert min(clear)>.70 and max(clear)<1.02
    with Path(__file__).with_name('lip318_heights.csv').open(encoding='utf8') as f:
        table=list(csv.reader(f))[1:]
    measurements=list(sill_heights(campus))
    assert table==[list(map(str,r)) for r in measurements]
    assert len(table)==46 and max(r[-1] for r in measurements)<.03
    assert .09<apron['front_top'][0,2]-apron['front_toe'][0,2]<.12
    banks=[along(lines[k][:,:2]) for k in ('shop','track')]
    assert all(np.all(np.diff(b[:,0])>=0) for b in banks)
    with Path(__file__).with_name('frontage_widths.csv').open(encoding='utf8') as f:
        cuts=list(csv.DictReader(f))
    assert len(cuts)==112
    for row in cuts:
        t=float(row['at_s_m'])
        shop,rail=(np.interp(t,*b.T) for b in banks)
        assert abs(shop-rail-float(row['width_model_m']))<.00051
        for label,line in [('span_m','shop_t_m'),('without_grate_m','grate_t_m')]:
            if row[label]:
                width=float(row[line])-float(row['fence_or_grass_t_m'])
                assert abs(width-float(row[label]))<.002


def station_verges(road):
    r=np.array(road['rows'])
    return dict(shop=r[:,[5,6,2]],track=r[:,[3,4,2]])


def bay439_banks(by):
    curb={k:[] for k in ('gutter','toe','front','rear')}
    for key in ('road52:0','road52:1'):
        edge=by[key]
        for i,(row,cut) in enumerate(zip(edge['rows'],edge['bank_cuts'],strict=True)):
            if not cut or len(cut)!=3 or i==0:continue
            a,b=np.asarray(row[3:7]).reshape(2,2)
            for j,k in enumerate(curb):
                if j==3:
                    curb[k].append([*b,edge['side_heights'][i][1]])
                else:
                    curb[k].append([*(a+cut[j]*(b-a)),edge['bank_levels'][i][j]])
    for shade,corners in by['road52:1']['paving_panels'][1::3]:
        curb['gutter'].append(corners[3])
        curb['toe'].append(corners[2])
    for r in by['park:exit']['rows'][1:]:
        curb['front'].append(r[3:5]+[r[2]])
        curb['rear'].append(r[5:7]+[r[2]])
    curb['high']=by['station:plaza']['paving'][3:-3]
    return {k:np.asarray(v) for k,v in curb.items()}


def relief_groups(region,campus):
    import csv
    # Intersect the lower ray with its assumed level. Read the upper
    # angle separately at that same range. No surveyed heights implied.
    groups={'curb':[],'plaza':[],'lip':[]}
    with Path(__file__).with_name(region+'_relief.csv').open(encoding='utf8') as f:
        for row in csv.DictReader(f):
            x,y,z,h,p,r=campus[region,row['view']]
            h,p,r=np.radians([h,p,r])
            right=np.array([np.cos(h),-np.sin(h),0])
            fwd=np.array([np.sin(h)*np.cos(p),np.cos(h)*np.cos(p),np.sin(p)])
            up=np.cross(right,fwd)
            u=(int(row['x_px'])-320)/320
            directions=[]
            for key in ('upper_px','foot_px'):
                v=(320-int(row[key]))/320
                directions.append(fwd+right*(u*np.cos(r)-v*np.sin(r))
                                  +up*(u*np.sin(r)+v*np.cos(r)))
            top,bottom=directions
            base=float(row['base_assumed_m'])
            assert bottom[2]<top[2]<0
            delta=bottom*((base-z)/bottom[2])
            length=np.linalg.norm(delta[:2])
            dz=z+top[2]*length/np.linalg.norm(top[:2])-base
            assert np.allclose([x+delta[0],y+delta[1],dz],
                               [float(row[k]) for k in ('east_est_m','north_est_m','rise_est_m')],
                               rtol=0,atol=.00007)
            groups[row['profile']].append(dz)
    return groups


def check_bay439(by,campus):
    import csv
    lines=bay439_banks(by)
    check_banks('bus439.csv','bus439',lines,campus,250,3)
    marks,errors=arcade_controls('bus439',campus)
    assert len(marks)==29 and len(errors)==92 and np.median(errors)<2
    assert all(len(sites)>1 for _,sites in marks.values())
    assert marks['chain_start'][0][1]<-58
    errors=[]
    with Path(__file__).with_name('bus439_spans.csv').open(encoding='utf8') as f:
        for row in csv.DictReader(f):
            camera=campus['bus439',row['view']]
            front,back=[np.array([float(row[k+'_e_est']),float(row[k+'_n_est'])])
                        for k in ('front','rear')]
            for key,point in [('front',front),('rear',back)]:
                uv=photo_pixels([*point,3.03],camera[:3],*camera[3:5],roll=camera[5])
                assert np.linalg.norm(uv-[float(row[key+'_u']),float(row[key+'_v'])])<.01
            width=np.linalg.norm(front-back)
            assert abs(width-float(row['span_est_m']))<.0002
            unit=(front-back)/width
            line=sh.LineString([back-3*unit,back+8*unit])
            a,b=[sh.LineString(lines[k][:,:2]).intersection(line) for k in ('front','rear')]
            assert abs(a.distance(b)-float(row['model_m_same_cut']))<.0003
            errors.append(abs(a.distance(b)-width))
    assert len(errors)==19 and np.median(errors)<.30
    groups=relief_groups('bus439',campus)
    assert len(groups['curb'])==43 and .14<np.median(groups['curb'])<.20
    assert len(groups['plaza'])==23 and max(groups['plaza'])>1
    west,end=by['road52:0'],by['road52:1']
    for k in ('side_heights','bank_levels','bank_cuts'):
        assert west[k][-1]==end[k][0]
    for edge in (west,end):
        for row,cut,heights,levels in zip(edge['rows'],edge['bank_cuts'],
                                         edge['side_heights'],edge['bank_levels'],strict=True):
            if cut is None or len(cut)==1:continue
            assert len(cut)==3 and min(np.diff([0,*cut,1]))>0
            assert levels==[row[2],row[2],heights[1]]
            assert 0<=heights[1]-row[2]<.20
    # Every vertical boundary sample occurs on both floors, but the
    # floors must never meet or connect via a graph shortcut here.
    rear=lines['rear'][-len(lines['high']):]
    assert np.allclose(rear[:,:2],lines['high'][:,:2])
    drop=lines['high'][:,2]-rear[:,2]
    assert .23<drop[-1]<.32 and .86<drop[0]<1.05 and max(np.diff(drop))<0
    assert np.allclose(lines['front'][-12],by['park:exit']['rows'][0][3:5]+[by['park:exit']['rows'][0][2]])
    faces=[sh.Polygon(np.array(p)[:,:2]) for shade,p in end['paving_panels']]
    outline=sh.Polygon(np.array(end['paving'])[:,:2])
    assert sh.union_all(faces).symmetric_difference(outline).area<1e-8
    assert abs(sum(sh.area(faces))-outline.area)<1e-8


def concourse_banks(by):
    r=np.asarray(by['station-s']['rows'])
    def cross(i):
        return np.c_[r[i,3:7].reshape(2,2),np.full(2,r[i,2])]
    return dict(east=r[15:,[3,4,2]],west=r[15:,[5,6,2]],door=cross(-1),gate=cross(17),
                plaza=np.asarray(by['station:plaza']['paving'][1:3]))


def check_era440(by,campus):
    marks,errors=arcade_controls('era440',campus)
    assert len(marks)==22 and len(errors)==96 and np.median(errors)<3
    assert all(len(sites)>1 for _,sites in marks.values())
    def line(*names):
        return np.asarray([marks[k][0] for k in names])
    banks=concourse_banks(by)
    banks.update(old=line('oldW','oldIn','oldInR','oldDoor','oldE'),
                 pad=line('patchNW','patchNE','patchSE','patchSW','patchNW'))
    # The 2015–16 threshold crossed what is now the concourse floor.
    # Never treat its offset from the rebuilt entrance as another stair.
    delta=sh.distance(sh.LineString(banks['door']),sh.points(banks['old']))
    assert np.all((delta>4.2)&(delta<4.6))
    check_banks('era440.csv','era440',banks,campus,120,3)


def garden_banks(by):
    e=by['LN090-high']
    r=np.array(e['rows'])
    out={}
    for i,side in [(3,'east'),(5,'west')]:
        out['hedge' if i==3 else 'gas']=r[1:21,[i,i+1,2]]
        bank=[]
        for j in range(39,len(r)-1):
            x,y,z=r[j,[i,i+1,2]]
            if r[j,7] and (i==5 or j>e['paved_strip']['last']):
                bank.append([x,y,z+e['riser_m'][j]])
            bank.append([x,y,z])
        out[side]=np.array(bank)
    return out


def check_field_stones(camera):
    # Detached from the public lane. Reconstruct each observed fragment
    # in its own assumed northing plane, not from a nominal tread size.
    import csv
    with Path(__file__).with_name('lot47.csv').open(encoding='utf8') as f:
        stones=list(csv.DictReader(f))
    assert len(stones)==5
    for i,o in enumerate(stones,1):
        assert int(o['band'])==i and o['note']
        eye=camera['garden47',o['view']]
        a,b,c=np.radians(eye[3:])
        right=np.array([np.cos(a),-np.sin(a),0.])
        forward=np.array([np.sin(a)*np.cos(b),np.cos(a)*np.cos(b),np.sin(b)])
        up=np.cross(right,forward)
        def meet(field):
            pix=np.array([list(map(int,p.split())) for p in o[field].split('|')])
            assert len(pix)>=3 and np.all((pix>=0)&(pix<640))
            x,y=(pix/320-1).T
            rays=forward+(x*np.cos(c)+y*np.sin(c))[:,None]*right+(x*np.sin(c)-y*np.cos(c))[:,None]*up
            dist=(float(o['north_assumed_m'])-eye[1])/rays[:,1]
            assert min(dist)>0
            return eye[:3]+rays*dist[:,None]
        top,foot=meet('upper_px'),meet('lower_px')
        ends=top[[0,-1],:2]
        def close(col,z):
            assert abs(float(o[col])-z)<.00051,(i,col,z)
        close('width_fit_m',np.linalg.norm(ends[0]-ends[1]))
        close('face_fit_m',np.median(top[:,2])-np.median(foot[:,2]))
        if i>1:
            for j,k in enumerate(('run_left_fit_m','run_right_fit_m')):
                close(k,np.linalg.norm(ends[j]-last[j]))
        last=ends


def fan13_banks(by):
    e=by['LN105']
    r,w,h=[np.asarray(by[k]['rows']) for k in ('LN105','LN075','LN082')]
    m=np.asarray(by['roof:west']['rows'])
    d=np.asarray(by['roof:down']['rows'])
    ring=np.asarray(by['LN075']['junction'])
    lines={'wall':np.vstack((np.c_[ring[11:],np.full(len(ring)-11,w[1,2])],w[1:-1,[3,4,2]])),
           'foot':np.vstack((m[-2:0:-1,[5,6,2]],h[-2:0:-1,[5,6,2]])),
           'rail':np.vstack((w[1:-1,[5,6,2]],m[-2:0:-1,[3,4,2]])),
           'far':h[-2:0:-1,[3,4,2]],
           'inner':d[1:11,[5,6,2]],'outer':d[1:11,[3,4,2]]}
    for i,col in [('rock',3),('door',5)]:
        path=r[1:17,[col,col+1,2]]
        toe=path.copy()
        toe[:,2]-=e['riser_m'][1:17]
        lines[i]=np.stack((toe,path),axis=1).reshape(-1,3)
    for tag,(first,last,_,_,_,samples) in zip(('low','high'),e['tracks'],strict=True):
        center,width=samples[0]
        row=r[first-1]
        first_pair=row[3:5]+(row[5:7]-row[3:5])*np.array([[center-width/2],[center+width/2]])
        strip=np.asarray([first_pair]+[e['nose_cuts'][str(i)] for i in range(first,last+1)])
        for k,side in enumerate(('l','r')):
            lines[tag+side]=np.c_[strip[:,k],r[first-1:last+1,2]]
    return lines


def roof79_banks(by):
    lines=tower66_banks(by)
    rim=np.array(by['F066:east']['paving'])
    rise=np.array(by['F060:rise']['rows'][1:-1])
    lines['wood']=np.vstack((rim[24:],rim[0],lines['east'][3:6]))
    lines['island']=np.vstack((rise[6:3:-1,[5,6,2]],rim[7:25]))
    for name in ('drain','asphalt','fence'):
        lines[name]=np.vstack((lines[name],rise[7:,[3,4,2]]))
    return lines


def rock59_banks(by):
    rock=np.array(by['F060:rock']['rows'])
    j=np.flatnonzero(rock[:,7])[-1]
    r=rock[j+1:]
    rim=r[0][[3,4,2,5,6,2]].reshape(2,3)
    drive=np.array(by['F060:drive']['rows'])
    rise=np.array(by['F060:rise']['rows'])
    return dict(east=r[:,[3,4,2]],west=np.vstack((r[:,[5,6,2]],r[-1,[3,4,2]])),
                seam=rim,side=drive[1:-1,[3,4,2]],rise=rise[1:-1,[3,4,2]])


def crest54_banks(by):
    # The paved road, walkable shoulder and outer lip of the gutter
    # follow different curves. Compare each to its own traces.
    e=by['road14:north']
    cuts=e['bank_cuts']
    assert len(cuts)==len(e['rows'])
    assert all(0<a<b<c<1 for a,b,c in filter(None,cuts))
    t=np.array(e['rows'][1:-1])
    left,right=t[:,[3,4,2]],t[:,[5,6,2]]
    frac=np.array([[0,0,1] if v is None else v for v in cuts[1:-1]])
    channel,east,west=[left+(right-left)*u[:,None] for u in frac.T]
    widths=np.linalg.norm(west-east,axis=1)
    assert 2.2<min(widths[:42])<2.5 and max(widths[11:36])<2.8
    turn=by['F047:limit']
    cap=np.array(turn['paving'])
    fan=turn['paving_panels']
    cover=[]
    for _,poly in fan:
        panel=np.asarray(poly)
        cover.append(sh.Polygon(panel[:,:2]))
        for i in range(1,len(poly)-1):
            m=panel[i:i+2]-panel[0]
            assert np.linalg.det(m[:,:2])<0
            assert np.linalg.norm(np.linalg.solve(m[:,:2],m[:,2]))<.24
    outer=sh.Polygon(cap[:,:2])
    assert sh.union_all(cover).symmetric_difference(outer).area<1e-6
    assert abs(sum(sh.area(cover))-outer.area)<1e-6
    north=np.array(turn['rows'][1:])
    rim=north[:,[3,4,2]]
    rim+=(north[:,[5,6,2]]-rim)*np.asarray(turn['bank_cuts'][1:])
    assert np.allclose(fan[0][1][0],west[0]) and np.allclose(fan[4][1][2],rim[0])
    drive=by['F060:drive']
    return dict(west=np.vstack((rim[::-1],fan[3][1][2:0:-1],west)),
                east=np.vstack((cap[3:5],east)),channel=channel,
                fork=np.vstack((cap[3],np.array(drive['rows'])[-3:0:-1,[3,4,2]])),
                south=np.vstack((cap[3:5],left[1:])),
                north=np.vstack((cap[1:3],np.array(drive['paving'])[8:17])))


def forecourt104(by):
    e=by['road14']
    h,p=by['road14:hotel'],by['F110:parking']
    rows=np.array(e['rows'])
    left,right=rows[:,[3,4,2]],rows[:,[5,6,2]]
    indices=slice(44,87)
    channel=left[indices]+(right[indices]-left[indices])*np.array(e['bank_cuts'][indices])
    strip=np.array([c[1][2] for c in h['paving_panels'][6:16:2]])
    ring=np.array(h['paving'])
    rail=np.array([r[5:7]+[z[1]] for r,z in zip(p['rows'][:0:-1],p['side_heights'][:0:-1])])
    return dict(line=np.vstack([right[1:-1],h['paving_panels'][4][1][-2:0:-1]]),rock=np.vstack([left[1:-1],ring[-4:],ring[0]]),
                drain=np.vstack([channel,strip]),rail=np.vstack([rail,ring[4]]))


def drive75_banks(by):
    e=by['road14']
    rows=np.array(e['rows'])
    left,right=rows[:,[3,4,2]],rows[:,[5,6,2]]
    assert [i for i,c in enumerate(e['bank_cuts']) if c]==list(range(44,87))
    assert e['cross_drains']==[52] and max(ramp_grades(e['rows'][1:-1]))<.21
    indices=slice(44,87)
    channel=left[indices]+(right[indices]-left[indices])*np.array(e['bank_cuts'][indices])
    grate=np.array([np.mean(channel[7:9],axis=0),np.mean(right[51:53],axis=0)])
    lower=forecourt104(by)
    return dict(east=lower['rock'],west=lower['line'],channel=lower['drain'],grate=grate)


def yard61_banks(by):
    up,low=by['road14:north'],by['road14']
    rim=np.array(low['paving'])
    def side(i,indices):
        return np.vstack([np.array(up['rows'])[1:-1,[i,i+1,2]],rim[indices],
                          np.array(low['rows'])[1:-1,[i,i+1,2]]])
    first=np.array(by['F061:yard']['rows'])[3:5,[5,6,2]]
    return dict(east=side(3,[4,5]),west=side(5,[]),toe_side=first)


def tower66_banks(by):
    def side(key,i):
        e=by['F066:'+key]
        r=np.asarray(e['rows'])
        return r[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None,[i,i+1,2]]
    def rim(key,indices):
        e=by[key]
        return np.array([e['junction'][i]+[e['rows'][0][2]] for i in indices])
    east=np.vstack((side('entry',5)[::-1],rim('F066:entry',[2]),side('east',3),
                    side('east-end',5)[0],rim('F066:west-end',[4,5]),side('view',3)))
    west=np.vstack((side('entry',3)[::-1],rim('F066:entry',[-1,-2]),side('west',5),
                    side('west-end',3)[0],rim('F066:west-end',[-1]),side('view',5)))
    left,right=side('deck',3),side('deck',5)
    deck=np.vstack((left[6:],right[:4:-1]))
    rise=np.asarray(by['F060:rise']['rows'])
    grille=np.array(by['F060:rise']['junction_parts'][0])
    inner,outer=grille[1:11],grille[:11:-1]
    assert np.all((.20<np.linalg.norm(inner-outer,axis=1))&(np.linalg.norm(inner-outer,axis=1)<.40))
    def elbow(xy):
        return np.vstack((rim('F060:rise',[3]),np.c_[xy,np.full(len(xy),rise[0,2])],
                          rim('F060:rise',[0]),rise[2:8,[3,4,2]]))
    drain=elbow((inner+outer)/2)
    lines=dict(east=east,west=west,westcorner=west,eastcorner=east,
               palm=east,deckfront=deck,drain=drain,
               asphalt=elbow(inner),fence=elbow(outer),
               entrance=np.array([right[5],left[6]]),
               south=np.vstack((side('view',3),side('view',5)[::-1])))
    # Independent silhouette check from the south, through the gap at
    # the west tab. These are underside cues, not additional nosings.
    flight=by['F066:stair']
    r=np.asarray(flight['rows'])
    lines['outer']=r[19:30,[5,6,2]]
    for i in range(24,28):
        lines['under'+str(i)]=np.c_[r[i,3:7].reshape(2,2),np.full(2,r[i-1,2]-flight['slab_depth'])]
    return lines


def white27_banks(by):
    down=by['LN140']
    a,b=[np.asarray(by[k]['rows']) for k in ('LN140','LN141')]
    q=nose_rows(down)
    ring=np.asarray(by['LN075']['junction'])
    patch=np.asarray(by['LN075']['apron'])
    # The visible groove seam is an interior reference, not a road boundary.
    # Continue to the flat mouth by interpolation. No height discontinuity.
    seam=a[24:-1,[3,4,2]].copy()
    seam[:,:2]+=(a[24:-1,5:7]-a[24:-1,3:5])*np.array(
        [1-down['paved_strip']['fractions'][-1],.28,.303,.334,.35])[:,None]
    seam=np.vstack((seam,np.r_[211.776,256.844,34.65]))
    return dict(tile=np.vstack((a[1:-1,[5,6,2]],np.c_[ring[2:0:-1],np.full(2,34.65)])),
                flower=a[1:25,[3,4,2]],slope=q[1:25,[5,6,2]],grip=seam,
                planter=patch[[-1,0,1]],
                house=np.vstack((b[1:-3,[5,6,2]],patch[0])),
                ditch=np.vstack((b[1:-1,[3,4,2]],np.c_[ring[9:12],np.full(3,34.65)])))


def sand58_banks(by):
    def arm(k,col,start=1,stop=None):
        return np.array(by[k]['rows'][start:stop])[:,[col,col+1,2]]
    link=by['w680493171-0']
    cut=link['junction_parts'][0]
    def stone(*idx):
        return [[*cut[i],link['rows'][0][2]] for i in idx]
    north,south=[np.vstack((stone(*a),arm('w680493170-0:1',k,2),
                           arm('paving-sign',8-k)[::-1],arm('paving-cross',k),
                           arm('paving-cross-back',8-k)[::-1],arm('paving-link',k),
                           arm('paving-west',8-k)[::-1],arm('paving-east',k),
                           arm('paving-return',8-k)[::-1],arm('paving-turn',k)))
                 for a,k in [([5,6,7],3),([9,8],5)]]
    def gate(t):
        end=[]
        for e,i,j in [(link,1,t),(link,2,t),(by['gate'],-2,1-t)]:
            r=np.array(e['rows'][i])
            end.append([*(r[3:5]+(r[5:7]-r[3:5])*e['bank_cuts'][i][j]),r[2]])
        return np.array(end)
    def hall(s,k):
        return np.vstack((stone(*s),arm('w680493170-0:0',k,2,4)))
    return dict(n=north,s=south,wn=np.array(stone(3,4,5,6)),ws=np.array(stone(14,13,12)),
                sw=arm('paving-shrub',3),se=arm('paving-shrub',5),
                ge=np.vstack((stone(9),gate(0))),gw=np.vstack((stone(12),gate(1))),
                hw=hall([14,15,0],3),he=hall([3,2,1],5))


def yard52_banks(by):
    def arm(key,start=1,end=None):
        return np.array(by[key]['rows'][start:end])[:,[3,4,5,6,2]]
    def back(key):
        return arm(key)[::-1,[2,3,0,1,4]]
    def banks(r):
        return r[:,[0,1,4]],r[:,[2,3,4]]
    # Pavement continues through the soil paths. At the two right
    # angles each corner has its own endpoint.
    bend=back('paving-offset')
    through=np.vstack([arm('paving-cross'),back('paving-cross-back')[1:],
                       arm('paving-link'),back('paving-west')[1:],
                       arm('paving-east'),back('paving-return')[1:],arm('paving-turn'),bend[1:3]])
    left,right=banks(through)
    dw,de=banks(np.vstack([bend[3:],arm('w680495614-0',1,6)]))
    yn,ys=banks(arm('yard-apron',1,-1))
    pw,pe=banks(arm('paving-porch'))
    mw,me=banks(arm('paving-hall'))
    rim=np.column_stack((by['paving-flower']['junction'],np.full(13,by['paving-flower']['rows'][1][2])))
    l,r=banks(arm('paving-soil'))
    br=np.vstack((r,rim[[0,12,11,10]]))
    be=np.vstack((l,rim[[1,2]]))
    bl=np.vstack((rim[3:7],banks(arm('paving-hedge'))[0]))
    return dict(br=br,be=be,bl=bl,n=left,s=right,dw=dw,de=de,yn=yn,ys=ys,pw=pw,pe=pe,mw=mw,me=me,
                mb=np.vstack((mw[-1],me[-1])))


def door_banks(by):
    through=np.vstack([by['LN055:1']['rows'][:35][::-1],
                       by['LN055:0']['rows'][1:-1][::-1]])
    south=np.array(by['LN054']['rows'][1:19])
    east=np.array(by['LN056']['rows'][1:])
    yard=np.array(by['yard-apron']['rows'][1:-1])
    def with_gap(a,b):
        return np.vstack([a,np.full(3,np.nan),b])
    # The lane edges switch hands on the far side of the crossroads.
    # Leave the opening clear rather than projecting a chord across it.
    rim=np.array(by['door-foot']['junction'])
    # Exposed edge at the shop corner, up to the eastern opening.
    return dict(nw=with_gap(through[:,[3,4,2]],south[:,[5,6,2]]),
                ne=with_gap(through[:,[5,6,2]],south[:,[3,4,2]]),
                sw=south[:,[5,6,2]],se=np.vstack(([*rim[3],south[0,2]],south[:,[3,4,2]])),
                en=east[:,[3,4,2]],es=east[:,[5,6,2]],
                yn=yard[:,[3,4,2]],ys=yard[:,[5,6,2]])


def mirror_banks(by):
    north=np.asarray(by['LN055:1']['rows'][:-1])
    south=np.asarray(by['LN055:0']['rows'][1:-1])
    lane=np.vstack((south,north))
    return dict(west=lane[:,[3,4,2]],east=lane[:,[5,6,2]])


def tile31_banks(by):
    # Bank names are geographic. The second arm runs the other way.
    lines={}
    for name,i in [('n',5),('s',3)]:
        bank=np.array(by['LN025']['rows'])[1:,[i,i+1,2]]
        if 'tile31:walk' in by:
            arm=np.array(by['tile31:walk']['rows'])[1:,[i,i+1,2]]
            bank=np.vstack((bank[:-1],arm))
        turn=np.array(by['shrine-elbow']['rows'])[-2:0:-1,[8-i,9-i,2]]
        lines['main_'+name]=lines['lower_'+name]=np.vstack((bank,turn))
    if 'tile31:east' in by:
        lines['ramp']=np.array(by['tile31:east']['rows'])[1:13,[3,4,2]]
    return lines


def tile_fork_banks(by):
    e=by['LN057']
    a,b=[np.array(by[k]['rows'])[1:] for k in ('LN083','LN025')]
    r=np.array(e['rows'])[1:16]
    out={}
    for k,m in [('rail',3),('wall',5)]:
        bank=[]
        for i,p in enumerate(r,1):
            if p[7]:bank.append([*p[m:m+2],p[2]-e['riser_m'][i]])
            bank.append([*p[m:m+2],p[2]])
        out[k]=np.array(bank)
    # The lower cross seam turns into the right wall at the first tread.
    out['apron']=np.vstack((r[0,[3,4,2]],out['wall'][:4]))
    return dict(**out,north=a[:,[3,4,2]],south=a[:,[5,6,2]],
                                                    west_n=b[:,[5,6,2]],west_s=b[:,[3,4,2]])


def clearing_banks(by):
    def margin(k,col):
        e=by['park:'+k]
        return np.array(e['rows'])[1:-1 if e.get('shared_end') else None,[col,col+1,2]]
    def joint(k):
        e=by['park:'+k]
        if 'paving' in e:return np.array(e['paving'])
        return np.array([[*p,e['rows'][0][2]] for p in e['junction']])
    c=joint('clearing')
    dr=joint('exit-east')
    n=margin('clearing',3)
    garden=margin('lower',3)
    rim=margin('lower',5)
    e=by['park:exit-east']
    left=np.array([[*r[3:5],e['rows'][i-1][2] if r[7] else r[2]] for i,r in enumerate(e['rows'][1:],1)])
    lane=joint('lawn')
    split=joint('gap')
    bench=joint('lower')
    gap=joint('lamp')
    side=np.vstack((margin('walk',3),margin('lawn',3),c[8:],n,dr[6:],dr[0],left[1]))
    garden_top=np.vstack((margin('clearing',5)[::-1],margin('head',3),margin('lamp',3),garden))
    right=margin('exit-east',5)
    shore=np.vstack((margin('walk',5),margin('rail',5),split[4],margin('shore',5),rim))
    island=np.vstack((margin('gap',3),margin('head',5)[::-1],c[4:6],
                      margin('lawn',5)[::-1],margin('rail',3),split[0]))
    strip=np.vstack((margin('gap',5),gap[2],margin('lamp',5),bench[4],
                     margin('shore',3)[::-1],split[1]))
    return dict(north=side,patch=side,east=side,south=shore,verge=island,strip=strip,
                grass=garden_top,ivy=np.vstack((rim,dr[1],right)),outer=rim,
                inner=garden,wall=left)


def park_west(by):
    r=np.asarray(by['park:west']['rows'])[1:-1]
    edge=by['park:stone']
    stone=np.array(edge['rows'][10])
    entry=edge['junction']
    return dict(field=np.vstack((r[:,[3,4,2]],[*entry[4],r[-1,2]])),
                bed=np.vstack((by['park:gate']['rows'][2][3:5]+[r[0,2]],r[:,[5,6,2]],[*entry[1],r[-1,2]])),
                step=stone[[3,4,2,5,6,2]].reshape(2,3))


def park_entry(by):
    e=by['park:rise']
    out={}
    for c,key in ((3,'rail'),(5,'hedge')):
        xyz=[]
        for i,r in enumerate(e['rows'][1:-1],1):
            if r[7]:
                bottom=r[2]-e['riser_m'][i] if 'riser_m' in e else e['rows'][i-1][2]
                xyz.append([*r[c:c+2],bottom])
            xyz.append([*r[c:c+2],r[2]])
        out[key]=np.array(xyz)
    r=np.asarray(by['LN057']['rows'])
    out['stone']=r[42:-1,[3,4,2]]
    out['bush']=r[42:-1,[5,6,2]]
    r=np.asarray(by['park:walk']['rows'])[1]
    out['park']=r[[3,4,2,5,6,2]].reshape(2,3)
    return out


def park_banks(by):
    banks={}
    for name,first,last,keys in [('park:gate',1,None,('bed','pots')),
                                  ('LN029',1,12,('gutter','high')),
                                  ('LN098',1,10,('stone','rail'))]:
        e=by[name]
        for c,k in zip([3,5],keys):
            trace=[]
            for i,r in enumerate(e['rows'][first:last],first):
                if r[7]:
                    base=r[2]-e['riser_m'][i] if 'riser_m' in e else e['rows'][i-1][2]
                    trace.append([*r[c:c+2],base])
                trace.append([*r[c:c+2],r[2]])
            banks[k]=np.array(trace)
    return banks


def arcade263_banks(by):
    west,east=by['road72'],by['road79']
    center=west['junction_parts'][0]
    rim=west['junction']
    def route(path,left,right):
        def side(edge,key):
            pts=[]
            for r,cuts in zip(edge['rows'],edge['bank_cuts']):
                if not cuts:continue
                f=[0,*cuts[:2],1][key]
                a,b=np.array(r[3:7]).reshape(2,2)
                pts.append([*(a+f*(b-a)),r[2]])
            return np.array(pts)
        w,e=side(west,left),side(east,right)
        assert np.allclose([w[0,:2],e[0,:2]],[path[0],path[-1]],atol=1e-7,rtol=0)
        return np.vstack([w[::-1],[[*pt,w[0,2]] for pt in path[1:-1]],e])
    return dict(north=route(rim[1:10],3,0),south=route([rim[0],*rim[:9:-1]],0,3),
                hill=route(center[:5],2,1),sea=route(center[:4:-1],1,2))


def arcade280_banks(by):
    west,east=by['road69:0'],by['road72']
    ring=np.array(by['road70']['paving'])
    panels=by['road70']['paving_panels']
    def lines(e,n):
        r=np.array(e['rows'][1:n])
        f=np.array(e['bank_cuts'][1:n])
        assert len(e['bank_cuts'])==len(e['rows']) and (f>0).all() and (f<=1).all()
        assert (f[:,0]<f[:,1]).all()
        s,h=r[:,[3,4,2]],r[:,[5,6,2]]
        return s,h,s+(h-s)*f[:,:1],s+(h-s)*f[:,1:2]
    _,nw,ws,wh=lines(west,5)
    se,ne,es,eh=lines(east,-1)
    assert np.array_equal([nw[0],se[-1],ne[-1]],ring[[17,8,9]])
    def seam(i):return panels[i][1][:2]
    f=np.array(east['bank_cuts'][1:-1])[:,2:]
    apron=(se+f*(ne-se))[f[:,0]<1]
    assert len(apron)>=10
    # Include the neighbouring junction for long views along the drainage.
    farther=arcade263_banks(by)
    def extend(key,start):
        pts=farther[key]
        j=np.argmin(np.linalg.norm(pts-start,axis=1))
        assert np.allclose(pts[j],start)
        return pts[j:]
    return dict(apron=apron,south=np.vstack([ring[1:8],extend('south',se[-1])]),
                ne=np.vstack([ring[11:9:-1],extend('north',ne[-1])]),nw=np.vstack([ring[14:17],nw]),
                hill=np.vstack([wh[::-1],seam(4),extend('hill',eh[-1])]),
                sea=np.vstack([ws[::-1],seam(17),extend('sea',es[-1])]))


def arcade_controls(region,campus,level=None):
    import csv
    marks={}
    errors=[]
    counts={}
    with Path(__file__).with_name(region+'_controls.csv').open(encoding='utf8') as f:
        for row in csv.DictReader(f):
            pose=campus[region,row['view']]
            xyz=[float(row[a]) for a in ('x','y')]+[level if level is not None else float(row['z'])]
            uv=photo_pixels(xyz,pose[:3],*pose[3:5],roll=pose[5])
            err=np.linalg.norm(uv-[int(row['u']),int(row['v'])])
            assert abs(err-float(row['error_px']))<.0051
            errors.append(err)
            point,sites=marks.setdefault(row['mark'],(xyz,set()))
            assert xyz==point
            sites.add(row['view'][:4])
            if 'sites' in row:
                assert counts.setdefault(row['mark'],int(row['sites']))==int(row['sites'])
    assert all(len(marks[k][1])==n for k,n in counts.items())
    return marks,errors


def porch327_banks(by):
    banks={k:[] for k in ('inlet','outlet','tan1','tan2','kerb')}
    for key in ['road87:0','road87:1']:
        edge=by[key]
        starting=key.endswith(':0')
        samples=list(zip(edge['rows'],edge['bank_cuts']))
        for row,cuts in (samples[1:] if starting else samples[:0:-1]):
            a,b=np.array(row[3:5]),np.array(row[5:7])
            if not starting:
                if row==edge['rows'][-1]:continue
                a,b=b,a
                cuts=1-np.array(cuts[::-1])
            for k,value in zip(banks,[0,*cuts]):
                banks[k].append([*(a+(b-a)*value),row[2]])
    route=np.array(by['N327:porch']['rows'])
    banks['left']=route[1:,[3,4,2]]
    banks['right']=route[1:7,[5,6,2]]
    return {k:np.asarray(v) for k,v in banks.items()}


def front402_banks(by):
    keys=['D','L','R','C']
    lines={k:[] for k in keys}
    for key,span in [('road53:doors',slice(1,None)),('road53:2',slice(1,-1))]:
        edge=by[key]
        for r,f in zip(edge['rows'][span],edge['bank_cuts'][span],strict=True):
            a,b=np.array(r[3:7]).reshape(2,2)
            for k,t in zip(keys,[*f,1],strict=True):
                lines[k].append([*(a+(b-a)*t),r[2]])
    lines['shop'],lines['walk']=[list(line) for line in by['road50']['kerbs']]
    lines['L']=lines['shop'][::-1]+lines['L'][1:]
    lines['walk'].insert(0,lines['R'][1])
    west=by['road52:0']
    lines['walk']=list(lines['walk'])
    for r,f in zip(west['rows'][2:13],west['bank_cuts'][2:13],strict=True):
        a,b=np.array(r[3:7]).reshape(2,2)
        lines['walk'].append([*(a+(b-a)*f[0]),r[2]])
    side,plate=by['road54']['junction_parts'][:2]
    for k,p in zip(['D','L'],plate[3:1:-1]):
        lines[k].append(p+[by['road54']['rows'][0][2]])
    lines['R'].append(side[-1]+[by['road54']['rows'][0][2]])
    lines['C'].append(side[0]+[by['road54']['rows'][0][2]])
    lines['tree']=by['N402:tiles']['apron'][4:]
    lines['R']=lines['walk'][:5][::-1]+lines['R'][2:]
    return {k:np.asarray(v) for k,v in lines.items()}

def check_front402(by,campus):
    lines=front402_banks(by)
    check_banks('front402.csv','front402',lines,campus,207,3)
    marks,errors=arcade_controls('front402',campus)
    assert len(marks)==12 and len(errors)==45 and np.median(errors)<3
    assert sum(len(sites)>1 for _,sites in marks.values())==10
    north,south=by['road53:doors'],by['road53:2']
    tiles,sill,turn=(by['N402:'+k] for k in ('tiles','sill','return'))
    pivot=north['nodes'][1]
    assert pivot==south['nodes'][0]==tiles['nodes'][0]==sill['nodes'][0]
    assert tiles['nodes'][1]==turn['nodes'][0] and turn['nodes'][1]==north['nodes'][0]
    front=sh.union_all([*bands(north)[1:],*bands(south)[:-1]])
    for edge,rise in [(tiles,[.046,.128,.120]),(sill,[.159])]:
        r=np.asarray(edge['rows'])
        assert np.allclose(np.diff(r[:,2])[r[1:,7]==1],rise)
        assert front.boundary.buffer(.00001).covers(sh.LineString(r[1,3:7].reshape(2,2)))
    assert tiles['rows'][-1][5:7]+tiles['rows'][-2][5:7]==turn['rows'][1][3:7]
    west=by['road52:0']['rows']
    assert turn['rows'][-2][3:7]==west[5][3:5]+west[2][3:5]
    assert all(r[2]==turn['rows'][-2][2] for r in west[2:6])
    slab=by['road50']
    panels=[sh.Polygon(np.asarray(t)[:,:2]) for _,t in slab['paving_panels']]
    outline=sh.Polygon(np.asarray(slab['paving'])[:,:2])
    assert sh.union_all(panels).symmetric_difference(outline).area<1e-6
    assert abs(sum(sh.area(panels))-outline.area)<1e-6
    for bank in slab['kerbs']:
        for a,b in zip(bank,bank[1:]):
            assert sum(a in t and b in t for _,t in slab['paving_panels'])==2
    assert slab['paving'][-6:-4]==[
        north['rows'][1][j:j+2]+[north['rows'][1][2]] for j in (3,5)]
    assert tiles['apron'][1:3]==[turn['apron'][0],turn['apron'][-1]]
    for edge in (tiles,turn):
        v=np.asarray(edge['apron'])[:,:2]
        fan=[sh.Polygon(v[[0,i,i+1]]) for i in range(1,len(v)-1)]
        assert abs(sum(sh.area(fan))-sh.Polygon(v).area)<1e-7
        assert sh.union_all(fan).symmetric_difference(sh.Polygon(v)).area<1e-7


def inn338_banks(by):
    out={name:[] for name in ('north','north_back','north_toe','south_toe','south_back','south')}
    for tag in ['road63:west','road63:drains']:
        e=by[tag]
        for i,row in enumerate(e['rows'][1:],1):
            a,b=np.asarray(row[3:7]).reshape(2,2)
            u,v=e['side_heights'][i]
            cuts=[0,*e['bank_cuts'][i],1]
            for key,f,z in zip(out,cuts,[u,*e['bank_levels'][i],v],strict=True):
                out[key].append([*(a+f*(b-a)),z])
    return {k:np.asarray(line) for k,line in out.items()}


def shutter430_banks(by):
    out={name:[] for name in ('west','west_toe','east_toe','east')}
    for tag in ('road55:0','road55:shutter'):
        e=by[tag]
        for i,row in enumerate(e['rows'][1:],1):
            if not e['bank_cuts'][i]:continue
            a,b=np.asarray(row[3:7]).reshape(2,2)
            u,v=e['side_heights'][i]
            for key,f,z in zip(out,[0,*e['bank_cuts'][i],1],[u,*e['bank_levels'][i],v],strict=True):
                out[key].append([*(a+f*(b-a)),z])
    arm=by['road54']
    z=arm['rows'][0][2]
    curb,cover,main=arm['junction_parts'][:3]
    out['west_toe'].append(curb[2]+[z])
    out['west'].append(curb[1]+[z])
    out['east_toe'].append(main[2]+[z])
    out['branch_n']=[main[-1]+[z]]
    out['branch_s']=[main[2]+[z]]
    for r,limits in zip(arm['rows'][1:-1],arm['bank_cuts'][1:-1],strict=True):
        a,b=np.array(r[3:7]).reshape(2,2)
        for name,t in zip(('branch_n','branch_s'),limits):
            out[name].append([*(a+t*(b-a)),r[2]])
    return {k:np.asarray(line) for k,line in out.items()}


def shutter430_spans(by,campus):
    banks=shutter430_banks(by)
    for path,names,stations,base,gradient,cross in [
        ('road55',('east_toe','west_toe'),np.arange(5.5,22,.5),2.57,(0.,0.),True),
        ('road54',('branch_n','branch_s'),np.arange(2.5,10.,.5),2.607,(-.018,0.),False)]:
        for row in shore_spans(banks,campus,'shutter430',names,stations,base,gradient,(0.,0.),across=cross):
            yield (path,*row)


def fork355_banks(by):
    out={name:[] for name in ('east','east_back','east_toe','west_toe','west_back','west')}
    e=by['w123167304-0']
    for i,row in enumerate(e['rows'][1:],1):
        a,b=np.asarray(row[3:7]).reshape(2,2)
        u,v=e['side_heights'][i]
        cuts=[0,*e['bank_cuts'][i],1]
        for key,f,z in zip(out,cuts,[u,*e['bank_levels'][i],v],strict=True):
            out[key].append([*(a+f*(b-a)),z])
    out['tile_side']=[r[3:5]+[z[0]] for r,z in zip(
        by['F345:tile']['rows'][3:],by['F345:tile']['side_heights'][3:])]
    out['tile_side'].append(by['F345:tile']['apron'][2])
    out['door']=[by['F345:tile']['apron'][j] for j in (1,2)]
    return {k:np.asarray(line) for k,line in out.items()}


def inn338_spans(by,campus):
    return shore_spans(inn338_banks(by),campus,'inn338',('north_toe','south_toe'),
                       range(4,31),2.62,(-.0052,0.),(0.,-.019))


def fork355_spans(by,campus):
    # Perpendicular to road 63. Both asphalt boundaries at half-metre
    # intervals. Reverse photos remain independent rows.
    return shore_spans(fork355_banks(by),campus,'fork355',('east_toe','west_toe'),
                       np.arange(-12.,-4.,.5),2.587,(0.,.005),(0.,0.),across=True)


def shore_spans(banks,campus,region,names,stations,base,gradient,vertical,across=False,frame=None,skip=()):
    """Read only observed pairs. Interpolate inside the two visible runs, not beyond."""
    import csv
    u=np.array([41.66,15.77])
    u/=np.linalg.norm(u)
    axes=np.array([u,[-u[1],u[0]]])
    origin=np.array([174.23,-44.48])
    if frame is not None:
        origin,axes=frame
    tracks={}
    with Path(__file__).with_name(region+'.csv').open(encoding='utf8') as f:
        for n,r in enumerate(csv.DictReader(f),1):
            if r['bank'] not in names or r['view'][:4] in skip:continue
            view=r['view']
            x,y,z,a,b,c=campus[region,view]
            # Inverse camera, incl. roll. Use local grade, drain offsets
            # and sensitivity to +/-10cm of camera height.
            a,b,c=np.radians([a,b,c])
            e=np.array([np.cos(a),-np.sin(a),0.])
            d=np.array([np.sin(a)*np.cos(b),np.cos(a)*np.cos(b),np.sin(b)])
            t=np.cross(e,d)
            p=np.array([list(map(int,q.split())) for q in r['pixels'].split('|')])/320-1
            ray=d+(p@np.array([[np.cos(c),-np.sin(c)],[np.sin(c),np.cos(c)]]))@np.array([e,-t])
            offset=vertical[names.index(r['bank'])]
            s=axes@([x,y]-origin)
            rate=ray[:,:2]@axes.T
            lengths=(base+offset+s@gradient-z-np.array([0,-.10,.10])[:,None])/(ray[:,2]-rate@gradient)
            assert np.min(lengths)>0
            local=s+lengths[:,:,None]*rate
            tracks[n]=(view,r['bank'],local[:,:,::-1] if across else local)
    axis=axes[::-1] if across else axes
    plus,minus=[(banks[k][:,:2]-origin)@axis.T for k in names]
    for i,(a,k,p) in tracks.items():
        if k!=names[0]:continue
        for j,(b,h,q) in tracks.items():
            if h!=names[1] or a[:4]!=b[:4]:continue
            def ordered(line):
                return line if line[0,0]<line[-1,0] else line[::-1]
            for station in stations:
                def offset(line):
                    z=ordered(line)
                    if frame is not None:
                        # Skip turns with no unique transverse intersection.
                        hits=np.flatnonzero((z[:-1,0]<=station)!=(z[1:,0]<=station))
                        if len(hits)!=1:return np.nan
                        i=hits[0]
                        (x,y),(u,v)=z[i:i+2]
                        return y+(v-y)*(station-x)/(u-x)
                    if not z[0,0]<=station<=z[-1,0]:return np.nan
                    return np.interp(station,*z.T)
                pairs=np.array([[offset(v),offset(w)] for v,w in zip(p,q)])
                if np.isnan(pairs[0]).any():continue
                widths=pairs[:,0]-pairs[:,1]
                yield (a[:4],i,j,station,*[round(x,3) if np.isfinite(x) else '' for x in
                    (*pairs[0],*widths,offset(plus)-offset(minus))])


def check_shutter430(by,campus):
    import csv
    marks,errors=arcade_controls('shutter430',campus)
    assert len(marks)==32 and len(errors)==99 and np.median(errors)<2
    assert all(len(sites)>1 for _,sites in marks.values())
    check_banks('shutter430.csv','shutter430',shutter430_banks(by),campus,232,2.5)
    with Path(__file__).with_name('shutter430_spans.csv').open(encoding='utf8') as f:
        spans=list(csv.reader(f))[1:]
    assert spans==[list(map(str,row)) for row in shutter430_spans(by,campus)]
    for tag,site,n,stations,tolerance in [('road55','N430',220,33,.15),('road54','N413',98,15,.17)]:
        subset=[r for r in spans if r[0]==tag]
        assert len(subset)==n and len({r[4] for r in subset})==stations
        assert max(abs(float(r[7])-float(r[-1])) for r in subset if r[1]==site)<tolerance
    lane,tail,steps,side=[by[k] for k in ('road55:0','road55:shutter','N430:steps','road54')]
    for field in ('rows','bank_cuts','bank_levels','side_heights'):
        assert lane[field][-1]==tail[field][0]
    for part in [lane,tail,side]:
        for cut in part['bank_cuts']:
            if cut:assert np.all(np.diff([0,*cut,1])>0)
    assert steps['nodes'][0]==lane['nodes'][1]==tail['nodes'][0]
    assert steps['rows'][1][3:7]==lane['rows'][-4][3:5]+tail['rows'][3][3:5]
    assert np.allclose(np.diff(np.asarray(steps['rows'])[1:4,2]),[.14,.166])
    a=np.asarray(steps['apron'])[:,:2]
    fan=[sh.Polygon(a[[0,i-1,i]]) for i in range(2,len(a))]
    assert abs(sum(p.area for p in fan)-sh.Polygon(a).area)<1e-7
    pieces=[*bands(lane)[1:],*bands(tail)[:-1],*bands(steps)[1:],sh.Polygon(a)]
    surface=sh.union_all(pieces)
    assert abs(surface.area-sum(p.area for p in pieces))<1e-6
    # Straight contact with multiple intermediate drain samples.
    snapped=sh.union_all(pieces,grid_size=1.e-5)
    assert snapped.geom_type=='Polygon' and not snapped.interiors


def park433_banks(by):
    road=by['road52:0']
    patch=road['park_sections']
    keys=['curb','south','drain','ditch','north','lip','grass']
    lines={k:[] for k in [*keys,'inside']}
    for i,r in enumerate(road['rows'][1:patch['start']],1):
        a,b=np.array(r[3:7]).reshape(2,2)
        foot=[*(a+road['bank_cuts'][i][0]*(b-a)),road['bank_levels'][i][0]]
        for k in ('curb','south'):lines[k].append(foot)
        lines['inside'].append(r[3:5]+[road['side_heights'][i][0]])
    for i,(cuts,levels) in enumerate(patch['rows'],patch['start']):
        r=road['rows'][i]
        lines['inside'].append(r[3:5]+[road['side_heights'][i][0]])
        a,b=np.array(r[3:7]).reshape(2,2)
        for k,t,h in zip(keys,cuts,levels,strict=True):
            lines[k].append([*(a+t*(b-a)),h])
    patch=road['first_bank']
    lines['curb'].extend(patch['lip'][1:])
    lines['drain'].extend(patch['gutter'][1:])
    lines['south'].extend([q[2] for shade,q in patch['panels'] if shade==.42])
    lines['inside'].extend(r[3:5]+[road['side_heights'][i][0]] for i,r in
                           enumerate(road['rows'][108:130],108))
    for k,j in [('north','toe'),('lip','front'),('ditch','gutter')]:
        for p in bay439_banks(by)[j]:
            if p[1]<lines[k][-1][1]-.01:lines[k].append(p)
    return {k:np.array(v) for k,v in lines.items()}


def park433_spans(banks,campus):
    import park433
    frame=park433.ORIGIN,np.array([park433.D,park433.LATERAL])
    for keys,dz in [(('north','south'),0.),(('curb','inside'),.17),(('grass','lip'),.17)]:
        for row in shore_spans(banks,campus,'park433',keys,np.arange(-6.,33.1,.5),
                               2.91,[-.0008,0.],[dz,dz],frame=frame):
            yield (keys[0],*row)


def curb391_banks(by):
    import curb391
    east,slab,west=(by[k] for k in ('road58:2','road50','road52:0'))
    right,left=slab['kerbs']
    p=slab['paving']
    posts=slab['frontage']
    end=curb391.seam(east,len(east['rows'])-2)
    assert np.allclose(end,posts['shop'][0]+posts['park'][0])
    assert np.allclose(curb391.seam(west,1)[3:],posts['park'][-1])
    before=[curb391.seam(east,i) for i in range(east['park_sections']['start'],len(east['rows'])-2)]
    after=[curb391.seam(west,i) for i in range(1,74)]
    lines={k:[r[i] for r in before]+[r[i] for r in posts['shop']]
           for i,k in enumerate(['shop','shopToe','gutter'])}
    for k in ('shop','shopToe'):
        lines[k]+=posts['drop']
    # From N395 the same gutter continues past the slab boundary.
    lines['gutter']+=right[-2::-1]+front402_banks(by)['L'][len(right):len(right)+2].tolist()
    lines.update({k:[r[i+3] for r in before]+[r[i] for r in posts['park'][:-1]]+
                  [r[i+3] for r in after] for i,k in enumerate(['drain','parkToe','park','grass'])})
    start=east['park_sections']['start']
    lines['front']=[r[3:5]+[z[0]] for r,z in zip(east['rows'][start:-2],east['side_heights'][start:-2])]+p[2:18]
    lines['gap']=[r[5] for r in before[35-start:47-start]]
    lines['corner']=posts['sweep']+[r[0] for r in after]
    lines['cornerToe']=posts['sweep']+[r[1] for r in after]
    lines['turnDrain']=left+[r[2] for r in after[1:]]
    return {k:np.asarray(b) for k,b in lines.items()}


def curb391_spans(banks,campus):
    import park433
    frame=park433.ORIGIN,np.array([park433.D,park433.LATERAL])
    for keys,dz,last in [(('parkToe','shopToe'),0.,-24.),(('grass','park'),.15,-8.),
                         (('shop','front'),.16,-24.)]:
        for row in shore_spans(banks,campus,'curb391',keys,np.arange(-38.,last+.1,.5),
                               2.93,[0.,0.],[dz,dz],frame=frame):
            yield (keys[0],*row)


def railgate_spans(banks,campus):
    import park433
    frame=park433.ORIGIN,np.array([park433.D,park433.LATERAL])
    for keys,dz in [(('parkToe','shopToe'),0.),(('grass','park'),.161),(('shop','front'),.178)]:
        for row in shore_spans(banks,campus,'railgate',keys,np.arange(-65.5,-34.9,.5),
                               2.8674,[-.0027,0.],[dz,dz],frame=frame):
            # The two footway lips are discontinuous beside the metal gate.
            # Do not interpolate a high kerb across the lowered surface.
            if 'park' in keys and -57.32<=row[3]<=-51.78:continue
            yield (keys[0],*row)


def cross339_banks(by):
    from curb391 import seam
    slab=by['road57:0']
    swept=slab['returns']
    ring=slab['paving']
    def sections(key):
        edge=by[key]
        course=edge['park_sections']
        for j in range(course['start'],course['start']+len(course['rows'])):
            r=edge['rows'][j]
            yield [r[3:5]+[edge['side_heights'][j][0]],*seam(edge,j)]
    east=list(sections('road60'))
    west=list(sections('road58:0'))[:-1]+list(sections('road58:1'))[:-1]+list(sections('road58:2'))
    shop=east+swept['shop'][-2:0:-1]+west
    lines={k:[r[i] for r in shop] for i,k in enumerate(['front','shopTop','shopToe','drain'])}
    lines.update(ramp=lines['shopToe'],gateToe=[r[5] for r in west],gateTop=[r[6] for r in west],
                 fence=ring[4:0:-1]+[r[7] for r in west],back=by['road69:2']['paving'][10:14]+[r[7] for r in east]+[ring[11]],
                 apron=swept['apron'][:0:-1]+[r[5] for r in west[:28]],
                 bus=[r[5] for r in east]+swept['bay'][1:])
    deck=by['road57:1']['rows'][1:-1]+by['road57:2']['rows']
    join=by['R57']['rows'][-2:0:-1]
    for k,j,corner in [('W',3,ring[4:6]),('E',5,ring[11:7:-1])]:
        side=[r[j:j+2]+[r[2]] for r in deck]+[r[8-j:10-j]+[r[2]] for r in join]
        lines['deck'+k]=side
        lines['rail'+('L' if k=='W' else 'R')]=corner+side[:6]
    return {k:np.array(a) for k,a in lines.items()}


def cross339_spans(banks,campus):
    import park433
    frame=park433.ORIGIN,np.array([park433.D,park433.LATERAL])
    for name,keys,lo,hi,h in [('gate',('gateToe','shopToe'),-69.5,-65.,0),
                              ('zebra',('apron','ramp'),-74.5,-69.5,0),
                              ('corner',('apron','shopToe'),-80.,-74.5,0),
                              ('stop',('bus','shopToe'),-98.5,-92.,0),
                              ('front',('shopTop','front'),-98.,-75.,.189),
                              ('paved',('fence','apron'),-79.5,-70.,.05),
                              ('track',('deckW','deckE'),13.5,23.,0)]:
        track=name=='track'
        for row in shore_spans(banks,campus,'cross339',keys,np.arange(lo,hi+.1,.5),
                               3.612 if track else 2.8674,[0.,0.] if track else [-.0027,0.],
                               [h,h],across=track,frame=frame,skip=('N321',)):
            yield (name,*row)


def slot144_spans(by,campus):
    """Compare unobscured aperture to GSI. A railing can mask the true width."""
    import csv
    rows=np.array(by['LN144']['rows'])
    sides={}
    with Path(__file__).with_name('slot144.csv').open(encoding='utf8') as f:
        for t in csv.DictReader(f):
            k=t['view']
            if not k.startswith('N312_'):continue
            p=np.array([list(map(float,v.split())) for v in t['pixels'].split('|')])
            sides.setdefault(k,{'west':[],'east':[]})[t['bank']].append(p[::-1])
    for k,marks in sides.items():
        cam=campus['railgate',k]
        for i in range(4,24):
            r=rows[i]
            banks=r[3:7].reshape(2,2)
            projected=photo_pixels(np.c_[banks,[r[2]]*2],cam[:3],*cam[3:5],roll=cam[5])
            # Sample the two traced margins only between adjacent marks.
            # Projective interpolation on the line of the 3D cross-section.
            dx=projected[1,0]-projected[0,0]
            azi,pitch=np.deg2rad(cam[3:5])
            forward=[np.sin(azi)*np.cos(pitch),np.cos(azi)*np.cos(pitch),np.sin(pitch)]
            depth=(np.c_[banks,[r[2]]*2]-cam[:3])@forward
            width=np.linalg.norm(banks[1]-banks[0])
            hits=[]
            for j,side in enumerate(('west','east')):
                y=projected[j,1]
                for p in marks[side]:
                    if not p[0,1]<=y<=p[-1,1]:continue
                    x=np.interp(y,p[:,1],p[:,0])
                    t=(x-projected[0,0])/dx
                    u=t*depth[0]/((1-t)*depth[1]+t*depth[0])
                    hits.append((x,y,u*width))
                    break
            if len(hits)==2:
                a,b=hits
                yield (k,i,*np.round([*a[:2],*b[:2]],2),*np.round([a[2],b[2]-width,b[2]-a[2],width],3))


def check_slot144(by,campus):
    import csv
    slot=np.array(by['LN144']['rows'])[1:24]
    faces={side:slot[:,[i,i+1,2]] for side,i in [('west',3),('east',5)]}
    check_banks('slot144.csv','railgate',faces,campus,148,3.1)
    with Path(__file__).with_name('slot144_spans.csv').open(encoding='utf8') as f:
        table=list(csv.reader(f))[1:]
    spans=list(slot144_spans(by,campus))
    assert table==[list(map(str,r)) for r in spans]
    assert {r[1] for r in spans}==set(range(5,24))
    assert max(abs(r[-2]-r[-1]) for r in spans)<.55


def check_cross339(by,campus):
    import csv
    from curb391 import seam
    banks=cross339_banks(by)
    check_banks('cross339.csv','cross339',banks,campus,1611,2.65)
    ties,errors=arcade_controls('cross339',campus)
    common,_=arcade_controls('railgate',campus)
    assert len(ties)==6 and len(errors)==18 and max(errors)<13
    assert all(data[0]==common[key][0] for key,data in ties.items())
    heights=relief_groups('cross339',campus)
    assert len(heights['lip'])==97 and .16<np.median(heights['lip'])<.19
    assert len(heights['curb'])==184 and .2<np.median(heights['curb'])<.23
    with Path(__file__).with_name('cross339_spans.csv').open(encoding='utf8') as f:
        table=list(csv.reader(f))[1:]
    spans=list(cross339_spans(banks,campus))
    assert len(spans)==1119 and all(a[1]!='N321' for a in spans)
    assert table==[list(map(str,r)) for r in spans]
    for tag,site,n,tolerance in [('track','N312',130,.43),('track','N308',51,2.2),
                                 ('zebra',None,112,.37),('stop',None,66,.63)]:
        sub=[r for r in spans if r[0]==tag and (not site or r[1]==site)]
        assert len(sub)==n and max(abs(r[7]-r[-1]) for r in sub)<tolerance
    slab=by['road57:0']
    triangles=[sh.Polygon(t) for _,t in slab['paving_panels']]
    outline=sh.Polygon(slab['paving'])
    assert abs(sum(t.area for t in triangles)-outline.area)<1e-7
    assert sh.union_all(triangles).symmetric_difference(outline).area<1e-7
    corners={tuple(p) for _,t in slab['paving_panels'] for p in t}
    assert len({p[:2] for p in corners})==len(corners)
    for k,j,side in [('road58:0',1,'start_points'),('road60',-2,'end_points')]:
        e=by[k]
        cuts=seam(e,j%len(e['rows']))
        assert cuts==e['park_sections'][side] and all(tuple(p) in corners for p in cuts)
        assert e['side_heights'][j]==[cuts[0][2],cuts[-1][2]]
    for k,h in [('road58:0','road58:1'),('road58:1','road58:2')]:
        a,b=by[k],by[h]
        assert a['flush_end'] and b['flush_start']
        assert a['rows'][-1]==b['rows'][0] and a['side_heights'][-1]==b['side_heights'][0]
        assert a['park_sections']['rows'][-1]==b['park_sections']['rows'][0]
    for key in ('road60','road58:0','road58:1','road58:2'):
        e=by[key]
        course=e['park_sections']
        for j,(ratios,z) in enumerate(course['rows'],course['start']):
            assert min(np.diff([0,*ratios,1]))>0
            assert z[1:5]==[e['rows'][j][2]]*4
            assert 0<=z[0]-z[1]<.2 and 0<=z[5]-z[4]<.19
    assert by['road57:1']['rows'][-1]==by['road57:2']['rows'][0]


def check_railgate(by,campus):
    import csv,park433
    banks=curb391_banks(by)
    check_banks('railgate.csv','railgate',banks,campus,976,2.35)
    marks,errors=arcade_controls('railgate',campus)
    assert len(marks)==74 and len(errors)==567 and np.median(errors)<2.1
    # The 2018 pedestrian panorama disagrees with the later vehicle
    # and trackside views. Keep its raw controls and residuals separate.
    with Path(__file__).with_name('railgate_controls.csv').open(encoding='utf8') as f:
        old=[row['view'].startswith('N321_') for row in csv.DictReader(f)]
    assert sum(old)==40
    newer=np.asarray(errors)[~np.array(old)]
    assert np.median(newer)<1.9 and np.percentile(newer,99)<9 and max(newer)<11
    assert {'stop_N','stop_S','zebraNE','zebraSE','zebraNW','zebraSW'} <= marks.keys()
    assert all(len(marks[k][1])>=4 for k in ('zebraNE','zebraNW','stop_N','stop_S'))
    assert 3.75 < np.linalg.norm(np.subtract(marks['zebraNE'][0],marks['zebraNW'][0])) < 4.55
    heights=relief_groups('railgate',campus)
    for k,n,lo,hi in [('curb',160,.185,.207),('lip',144,.145,.175)]:
        assert len(heights[k])==n and lo<np.median(heights[k])<hi
    with Path(__file__).with_name('railgate_spans.csv').open(encoding='utf8') as f:
        table=list(csv.reader(f))[1:]
    spans=list(railgate_spans(banks,campus))
    assert table==[list(map(str,row)) for row in spans]
    for k,n,limit in [('parkToe',318,.17),('shop',160,.28),('grass',354,.255)]:
        delta=[abs(r[7]-r[-1]) for r in spans if r[0]==k]
        assert len(delta)==n and np.median(delta)<limit
    assert 8.8<np.median([r[7] for r in spans if r[0]=='parkToe'])<9.1
    # Low opening between the last two guardrail uprights, seen from
    # both directions. The paved access ends at the closed railway gate.
    street=by['road58:2']
    course=street['park_sections']
    for i,(cuts,z) in enumerate(course['rows'],course['start']):
        assert len(cuts)==len(z)==7 and min(np.diff([0,*cuts,1]))>0
        assert 0<=z[0]-z[1]<.2 and z[1:5]==[street['rows'][i][2]]*4
        if 35<=i<=46:assert 0<z[5]-z[4]<.06
        if i in (34,47):assert z[5]-z[4]>.13
    lo,hi=map(park433.local,banks['gap'][[0,-1]])
    assert 4.9<hi[0]-lo[0]<5.39 and 4.7<min(lo[1],hi[1])<5.1


def check_curb391(by,campus):
    import csv
    banks=curb391_banks(by)
    check_banks('curb391.csv','curb391',banks,campus,786,2.4)
    marks,errors=arcade_controls('curb391',campus)
    assert len(marks)==37 and len(errors)==168 and np.median(errors)<1.8
    rises=relief_groups('curb391',campus)
    for k,n in [('lip',139),('curb',128)]:
        assert len(rises[k])==n and .14<np.median(rises[k])<.18
    with Path(__file__).with_name('curb391_spans.csv').open(encoding='utf8') as f:
        table=list(csv.reader(f))[1:]
    spans=list(curb391_spans(banks,campus))
    assert table==[list(map(str,row)) for row in spans]
    for k,n,limit in [('shop',116,.21),('grass',229,.09),('parkToe',113,.19)]:
        gaps=[abs(q[-1]-q[7]) for q in spans if q[0]==k and q[-1]!='']
        assert len(gaps)==n and np.median(gaps)<limit
    slab=by['road50']
    patch=slab['frontage']
    for key,side in [('shop',0),('park',2)]:
        cuts=patch[key]
        for r in cuts:
            assert 0<=r[side][2]-r[1][2]<.2
            assert np.linalg.norm(np.subtract(r[0 if side else 2][:2],r[1][:2]))>.3
    # Both meshes consume the same seam coordinates, also in float32.
    points={tuple(v) for _,panel in slab['paving_panels'] for v in panel}
    for k,name in [('road58:2','end_points'),('road52:0','start_points')]:
        ends=by[k]['park_sections'][name]
        assert len(ends)==7 and all(tuple(v) in points for v in ends)


def check_pot255(by,campus,observations):
    marks,residual=arcade_controls('pot255',campus)
    assert len(marks)==20 and len(residual)==67
    assert np.median(residual)<1.1 and max(residual)<11
    door=by['N255:door']
    landing=np.array(door['paving'])
    check_banks('pot255.csv','pot255',{'cheek':landing[7:9]},campus,23,1.5)
    assert by['R39']['nodes'][1]==door['nodes'][0]==by['R39:screen']['nodes'][0]
    r=np.array(door['rows'])
    assert len(r)==6 and door['steps']==3 and r[2:5,7].all()
    for i,n in [(2,9),(3,9),(4,6)]:
        views={o['view'] for o in observations if o['edge']==door['id'] and int(o['row'])==i}
        assert len(views)==n and len({v[:4] for v in views})>1
    # The through lane is split only on its existing cross-section.
    # The curb hangs above the upper landing along the two walkable bands.
    bank=np.array(by['R39']['rows'][-2:]+by['R39:screen']['rows'][1:2])
    assert np.allclose(bank[:,5:7],landing[4:1:-1,:2])
    drop=bank[:,2]-landing[4:1:-1,2]
    assert .20<drop.min()<=drop.max()<.26
    assert np.allclose(landing[8:11,:2],r[4:1:-1,5:7])
    assert np.allclose(landing[11:13,:2],r[1,3:7].reshape(2,2)[::-1])
    assert max(abs(landing[11:13,2]-r[1,2]))<1e-6
    assert abs(landing[10,2]-r[2,2]-door['riser_m'][2])<1e-6
    assert np.all(np.diff(np.linalg.norm(r[2:5,3:5]-r[2:5,5:7],axis=1))<0)
    apron=[sh.Polygon(p) for _,p in door['paving_panels']]
    assert sh.Polygon(landing).symmetric_difference(sh.union_all(apron)).area<1e-7
    pieces=[*apron,*bands(door)[1:],*bands(by['R39'])[-4:],*bands(by['R39:screen'])[:2]]
    whole=sh.union_all(pieces)
    assert whole.geom_type=='Polygon' and not whole.interiors
    assert abs(sum(sh.area(pieces))-whole.area)<1e-7


def check_lawn391(by,campus,observations):
    import csv
    marks,errors=arcade_controls('lawn391',campus)
    assert len(marks)==32 and len(errors)==148 and np.median(errors)<1.7 and max(errors)<11.2
    east,west,bank=(by['N391:'+key] for key in ('east','west','bank'))
    assert east['nodes'][0]==by['w465893695-0:park']['nodes'][1]
    assert bank['nodes']==[east['nodes'][1],west['nodes'][1]]
    assert sum(west['nodes'][0] in e['nodes'] for e in by.values())==1
    fill=[sh.Polygon(p) for _,p in bank['paving_panels']]
    pieces=fill+list(bands(east))[1:]+list(bands(west))
    outline=sh.Polygon(bank['paving'])
    assert outline.symmetric_difference(sh.union_all(pieces)).area<1e-6
    assert abs(outline.area-sum(p.area for p in pieces))<1e-6
    assert outline.covers(sh.union_all(bands(bank)))
    # Each endpoint observed independently from two different stations.
    ends={}
    for obs in observations:
        if obs['edge'] in (east['id'],west['id']):
            k=(obs['edge'],int(obs['row']),obs['view'])
            ends.setdefault(k,[]).extend([list(map(int,p.split())) for p in obs['upper_px'].split('|')])
    with Path(__file__).with_name('lawn391_pairs.csv').open(encoding='utf8') as f:
        pairs=list(csv.DictReader(f))
    fitted={}
    for row in pairs:
        key,i,side=row['edge'],int(row['row']),'LR'.index(row['end'])
        eyes=[]
        directions=[]
        assert row['view1'][:4]!=row['view2'][:4]
        for n in ('1','2'):
            stem=row['view'+n]
            u,v=[int(row[k+n]) for k in 'uv']
            assert [u,v]==ends[key,i,stem][-side]
            pose=campus['lawn391',stem]
            eyes.append(np.asarray(pose[:3]))
            a,b,c=np.radians(pose[3:])
            right=np.array([np.cos(a),-np.sin(a),0.])
            front=np.array([np.sin(a)*np.cos(b),np.cos(a)*np.cos(b),np.sin(b)])
            up=np.cross(right,front)
            vec=front+(u/320-1)*(np.cos(c)*right+np.sin(c)*up)
            vec+=(1-v/320)*(np.cos(c)*up-np.sin(c)*right)
            directions.append(vec/np.linalg.norm(vec))
        s,t=directions
        dist=np.linalg.lstsq(np.stack([s,-t],axis=1),eyes[1]-eyes[0],rcond=None)[0]
        assert min(dist)>0
        p,q=eyes[0]+dist[0]*s,eyes[1]+dist[1]*t
        gap=np.linalg.norm(p-q)
        angle=np.degrees(np.arccos(s@t))
        point=(p+q)*.5
        assert gap<.108 and 34<angle<51
        assert np.allclose([*point,gap,angle],[float(row[k]) for k in
                           ('east_m','north_m','z_m','gap_m','angle_deg')],atol=2e-6,rtol=0)
        assert (key,i,side) not in fitted
        fitted[key,i,side]=point
    assert len(fitted)==24
    for edge in (east,west):
        for i,r in enumerate(edge['rows']):
            if not r[7]:continue
            l,h=(fitted[edge['id'],i,j] for j in (0,1))
            assert np.allclose([*l[:2],*h[:2],(l[2]+h[2])/2],r[3:7]+[r[2]],atol=.000501,rtol=0)


def check_park433(by,campus):
    import csv
    lines=park433_banks(by)
    check_banks('park433.csv','park433',lines,campus,865,2.6)
    marks,errors=arcade_controls('park433',campus)
    assert len(marks)==49 and len(errors)==261 and np.median(errors)<2.3
    assert all(len(sites)>1 for _,sites in marks.values())
    for k in marks:
        if k.startswith('cap'):
            axis=np.subtract(marks[k][0],marks['stem'+k[3:]][0])
            assert np.linalg.norm(axis[:2])<.04 and .70<axis[2]<.84
    heights=relief_groups('park433',campus)
    assert len(heights['curb'])==40 and len(heights['lip'])==118
    for k in ('curb','lip'):
        assert .14<np.median(heights[k])<.20
    with Path(__file__).with_name('park433_spans.csv').open(encoding='utf8') as f:
        table=list(csv.reader(f))[1:]
    spans=list(park433_spans(lines,campus))
    assert table==[list(map(str,row)) for row in spans]
    for k,n,limit in [('north',512,.28),('curb',124,.35),('grass',203,.55)]:
        diffs=[abs(row[7]-row[-1]) for row in spans if row[0]==k]
        assert len(diffs)==n and np.median(diffs)<limit
    road=by['road52:0']
    patch=road['park_sections']
    assert patch['start']==1 and len(patch['rows'])==road['first_bank']['start']
    for i,(cuts,z) in enumerate(patch['rows'],patch['start']):
        assert len(z)==len(cuts)==7 and min(np.diff([0,*cuts,1]))>0
        grade=road['rows'][i][2]
        assert z[1:5]==[grade]*4 and z[5]==z[6]
        assert [z[0],z[6]]==road['side_heights'][i]
        assert all(0<=v-grade<.21 for v in (z[0],z[6]))
        if i>=90:
            assert cuts[3:6]==road['bank_cuts'][i]
            assert z[3:6]==road['bank_levels'][i]
    for k,f in [('curb','lip'),('drain','gutter')]:
        assert np.allclose(lines[k][106],road['first_bank'][f][0])


def bend460_banks(by):
    patch=by['road52:0']['first_bank']
    a=by['station:crosswalk']['paving']
    out={'gutter':patch['gutter'],'curb':patch['lip'],'turn':[patch['gutter'][-2],*by['station:crosswalk']['return_line'],*a[8:13],a[13],a[14]],
         'sill':[by['N462:sill']['rows'][-1][j:j+2]+[by['N462:sill']['rows'][-1][2]] for j in (3,5)]}
    out["wall"]=[r[3:5]+[pair[0]] for r,pair in zip(by["road52:0"]["rows"][93:130],
                 by["road52:0"]["side_heights"][93:130],strict=True)]
    return {k:np.asarray(v) for k,v in out.items()}


def bend460_spans(campus):
    """Cross the two visible traces in one panorama, including beyond the cut."""
    import csv
    traces=[]
    for file,name in [('bend460.csv','bank'),('bend460_outer.csv','part')]:
        with Path(__file__).with_name(file).open(encoding='utf8') as f:
            for i,row in enumerate(csv.DictReader(f),1):
                tag=row[name]
                if tag not in ('gutter','turn','south','wall','curb'):continue
                eye=campus['bend460',row['view']]
                xyz=np.array([list(map(int,pt.split())) for pt in row['pixels'].split('|')])
                u,v=(xyz/320-1).T
                h,p,r=np.radians(eye[3:])
                right=np.array([np.cos(h),-np.sin(h),0])
                forward=np.array([np.sin(h)*np.cos(p),np.cos(h)*np.cos(p),np.sin(p)])
                up=np.cross(right,forward)
                rays=forward+np.outer(u*np.cos(r)+v*np.sin(r),right)+np.outer(u*np.sin(r)-v*np.cos(r),up)
                # The two doorway corners give 3.03 to 3.07 m, the far
                # corner about 2.92 m. The kerb falls later than the wall.
                dz=np.array([0.,-.10,.10])[:,None]
                level={'wall':3.035,'curb':3.065}.get(tag,2.85)
                offsets=(level-eye[2]-dz)/rays[:,2]
                if tag in ('wall','curb'):
                    for _ in range(4):
                        north=eye[1]+offsets*rays[:,1]
                        if tag=='wall':
                            base=np.interp(-north,[47.75,50.52,51.2,56.02],[3.031,3.07,2.936,2.918])
                        else:
                            base=np.interp(-north,[51.6,52.62,53.68],[3.085,3.044,3.001])
                        offsets=(base-eye[2]-dz)/rays[:,2]
                assert np.min(offsets)>0
                traces.append((i,tag,row['view'][:4],eye[:2]+offsets[:,:,None]*rays[:,:2]))
    for tag,origin,direction,stations in (
        ('gutter',[120,-56],[.927,-.375],np.arange(-1.,4.,.5)),
        ('wall',[0,-47],[0,-1],np.arange(.5,6.25,.5)),
        ('turn',[127,-56.6],[.934,.357],np.arange(-1.,9.,.5))):
        t=np.asarray(direction)/np.linalg.norm(direction)
        rotation=np.column_stack((t,t[::-1]*[-1,1]))
        for i,k,site,north in traces:
            if k!=tag or tag=='wall' and site!='N451':continue
            for j,b,other,south in traces:
                if b!=('curb' if tag=='wall' else 'south') or site!=other:continue
                left,right=[(line-origin)@rotation for line in (north,south)]
                for s in stations:
                    def transverse(track):
                        z=[]
                        for (x,y),(u,v) in zip(track,track[1:]):
                            if min(x,u)<=s<max(x,u):
                                z.append(y+(v-y)*(s-x)/(u-x))
                        return z[0] if len(z)==1 else np.nan
                    widths=[transverse(a)-transverse(b) for a,b in zip(left,right)]
                    if np.isfinite(widths[0]):
                        yield (site,tag,i,j,s,*[round(w,3) if np.isfinite(w) else '' for w in widths])


def check_bend460(by,campus):
    import csv
    marks,errors=arcade_controls('bend460',campus)
    assert len(marks)==21 and len(errors)==105 and np.median(errors)<2.5
    assert all(len(sites)>1 for _,sites in marks.values())
    check_banks('bend460.csv','bend460',bend460_banks(by),campus,210,3.2)
    count=0
    with Path(__file__).with_name('bend460_outer.csv').open(encoding='utf8') as f:
        for row in csv.DictReader(f):
            points=np.array([list(map(float,p.split())) for p in row['east_north_est_m'].split('|')])
            samples=np.array([list(map(int,p.split())) for p in row['pixels'].split('|')])
            u=campus['bend460',row['view']]
            projected=photo_pixels(np.c_[points,np.full(len(points),float(row['assumed_m']))],
                                   u[:3],*u[3:5],roll=u[5])
            assert np.max(np.abs(projected-samples))<.005
            count+=len(points)
    assert count==133
    with Path(__file__).with_name('bend460_spans.csv').open(encoding='utf8') as f:
        spans=list(csv.reader(f))[1:]
    assert spans==[list(map(str,row)) for row in bend460_spans(campus)]
    assert len(spans)==283
    lines=bend460_banks(by)
    widths=[]
    for _,part,_,_,station,width,*_ in spans:
        if part!='wall':continue
        y=-47.-float(station)
        cut=sh.LineString([[115,y],[130,y]])
        ends=[sh.LineString(lines[k][:,:2]).intersection(cut) for k in ('wall','curb')]
        widths.append(abs(ends[0].distance(ends[1])-float(width)))
    assert len(widths)==26 and np.median(widths)<.23 and max(widths)<.42
    heights=relief_groups('bend460',campus)['curb']
    assert len(heights)==19 and heights[0]>.19 and heights[-1]<.03
    street=by['road52:0']
    patch=street['first_bank']
    assert .2<max(p[2]-q[2] for p,q in zip(patch['lip'],patch['gutter'],strict=True))<.23
    form=[]
    for i in range(patch['start'],patch['end']+1):
        a,b=np.asarray(street['rows'][i][3:7]).reshape(2,2)
        form.append((a,a+(b-a)*street['bank_cuts'][i][0]))
    form=np.array(form)
    for loop,panels in [(np.vstack((form[:,0],form[::-1,1])),patch['panels']),
                        (by['station:crosswalk']['paving'],by['station:crosswalk']['paving_panels'])]:
        expected=sh.Polygon(np.asarray(loop)[:,:2])
        # The first riser tapers from an inclined face to a vertical
        # one. Include its footprint, skipping only edge-on triangles.
        surfaces=[]
        for _,vertices in panels:
            for i in range(1,len(vertices)-1):
                tri=sh.Polygon(np.array(vertices)[[0,i,i+1],:2])
                if tri.area:surfaces.append(tri)
        assert expected.symmetric_difference(sh.union_all(surfaces)).area<1e-6
        assert abs(expected.area-sum(s.area for s in surfaces))<1e-6
    s=by['N462:sill']
    stair=by['N462:wood']
    assert s['steps']==1 and stair['steps']==2
    assert np.allclose(np.diff([r[2] for r in stair['rows'][1:4]]),[.112,.147])
    assert .29<s['rows'][2][2]-s['rows'][1][2]<.30


def station455_banks(by):
    out={key:[] for key in ('north','south')}
    for k in ('w123167252-1','N455:front','N455:slot','N458:front'):
        e=by[k]
        for row,pair,h in zip(e['rows'][1:],e['bank_cuts'][1:],e['bank_levels'][1:],strict=True):
            a,b=np.asarray(row[3:7]).reshape(2,2)
            for key,t,z in zip(('south','north'),pair,h,strict=True):
                out[key].append([*(a+t*(b-a)),z])
    arm=by['w123167252-1']
    out['north'][:0]=[r[5:7]+[z[1]] for r,z in
                      zip(by['F345:corner']['rows'][1:],by['F345:corner']['side_heights'][1:],strict=True)]
    out['north'].append(by['station:crosswalk']['paving'][13])
    out['garage']=[row[5:7]+[z[1]] for row,z in
                   zip(arm['rows'][7:14],arm['side_heights'][7:14],strict=True)]
    for name,i in (('hall_w',3),('hall_e',5)):
        out[name]=[q[i:i+2]+[q[2]] for q in by['N455:hall']['rows'][1:]]
    out['parking']=arm['apron'][2:]
    return {k:np.array(v) for k,v in out.items()}


def station455_spans(by,campus):
    return shore_spans(station455_banks(by),campus,'station455',('north','south'),
                       np.arange(-37.,-7.,.5),2.62,(-.0052,0.),(-.008,-.014))


def check_station455(by,campus):
    import csv
    marks,errors=arcade_controls('station455',campus)
    assert len(marks)==23 and len(errors)==103 and np.median(errors)<2
    assert all(len(sites)>1 for _,sites in marks.values())
    check_banks('station455.csv','station455',station455_banks(by),campus,215,3)
    with Path(__file__).with_name('station455_spans.csv').open(encoding='utf8') as f:
        spans=list(csv.reader(f))[1:]
    assert spans==[list(map(str,row)) for row in station455_spans(by,campus)]
    assert len(spans)==247 and len({r[3] for r in spans})==48
    assert np.median([abs(float(r[6])-float(r[-1])) for r in spans])<.15

    street=[by[k] for k in ('w123167252-1','N455:front','N455:slot','N458:front')]
    sections=[p for e in street for p in bands(e)]
    for e,b,f in zip(street,street[1:],('N455:stairs','N455:hall','N458:tiles')):
        arm=by[f]
        assert arm['nodes'][0]==e['nodes'][1]==b['nodes'][0]
        for field in ('rows','side_heights','bank_levels','bank_cuts'):
            assert e[field][-1]==b[field][0]
        assert arm['rows'][1][3:7]==b['rows'][1][5:7]+e['rows'][-2][5:7]
        assert arm['rows'][1][2]==b['side_heights'][1][1]==e['side_heights'][-2][1]
        sections.extend(bands(arm)[1:])
    apron=np.asarray(street[0]['apron'])[:,:2]
    sections.extend(sh.Polygon(apron[[0,i-1,i]]) for i in range(2,len(apron)))
    area=sh.union_all(sections)
    assert area.geom_type=='Polygon' and not area.interiors
    assert abs(area.area-sum(s.area for s in sections))<1e-6
    flight=by['N455:stairs']
    tops=np.array(flight['rows'])[3:-1]
    assert len(tops)==19 and np.all(tops[:,7])
    runs=np.linalg.norm(np.diff(tops[:,:2],axis=0),axis=1)
    assert .22<runs.min()<.24 and .26<runs.max()<.29
    assert np.ptp(np.diff(tops[:,2]))>.04
    assert by['N458:tiles']['steps']==2


def check_fork355(by,campus):
    import csv
    marks,errors=arcade_controls('fork355',campus)
    assert len(marks)==31 and len(errors)==107 and np.median(errors)<2
    assert all(len(sites)>1 for _,sites in marks.values())
    check_banks('fork355.csv','fork355',fork355_banks(by),campus,102,2)
    with Path(__file__).with_name('fork355_spans.csv').open(encoding='utf8') as f:
        spans=list(csv.reader(f))[1:]
    assert spans==[list(map(str,row)) for row in fork355_spans(by,campus)]
    assert len(spans)==28 and len({r[3] for r in spans})==15
    assert max(abs(float(r[6])-float(r[-1])) for r in spans if r[0]=='F355')<.06
    assert max(abs(float(r[6])-float(r[-1])) for r in spans if r[0]=='F370')<.35
    west,corner,tile,lane=[by[k] for k in
        ('w123167252-1','F345:corner','F345:tile','w123167304-0')]
    assert west['nodes'][0]==corner['nodes'][1]==tile['nodes'][0]
    for key in ('rows','side_heights'):
        assert west[key][0]==corner[key][-1]
    assert all(np.all(np.diff([0,*f,1])>0) for f in lane['bank_cuts'][1:])
    assert tile['rows'][1][3:7]==corner['rows'][1][3:5]+west['rows'][1][3:5]
    for i,j in [(1,1),(2,2),(3,3),(4,4),(5,5)]:
        assert tile['rows'][i][3:5]==lane['rows'][j][5:7]
    assert tile['apron'][2][:2]==lane['rows'][6][5:7]
    top=np.asarray(tile['side_heights'][3])
    assert np.allclose(top-tile['side_heights'][2],[.153,.112])
    elevations=np.asarray(lane['side_heights'])
    assert np.allclose(top[0]-elevations[3,1],.153)
    assert np.allclose(tile['apron'][2][2]-elevations[6,1],.222)
    parts=[*bands(corner)[1:],*bands(west)[:1],*bands(tile)[1:],*bands(lane)[1:]]
    surface=sh.union_all(parts)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(piece.area for piece in parts)-surface.area)<1e-6


def check_inn338(by,campus):
    import csv
    marks,errors=arcade_controls('inn338',campus)
    assert len(marks)==42 and len(errors)==149 and np.median(errors)<2
    assert all(len(sites)>1 for _,sites in marks.values())
    check_banks('inn338.csv','inn338',inn338_banks(by),campus,210,3)
    with Path(__file__).with_name('inn338_spans.csv').open(encoding='utf8') as f:
        rows=list(csv.reader(f))[1:]
    assert rows==[list(map(str,row)) for row in inn338_spans(by,campus)]
    assert len(rows)==51 and len({r[3] for r in rows})==23
    diffs=[abs(float(r[6])-float(r[-1])) for r in rows]
    assert np.median(diffs)<.13 and max(diffs)<.60
    west,middle,east=[by[k] for k in ('road63:west','road63:drains','road63:1')]
    for left,right in [(west,middle),(middle,east)]:
        assert left['nodes'][1]==right['nodes'][0]
        assert left['flush_end'] and right['flush_start']
        for field in ('rows','side_heights'):
            assert left[field][-1]==right[field][0]
    for part in (west,middle):
        for i in range(1,len(part['rows'])):
            assert np.all(np.diff([0,*part['bank_cuts'][i],1])>0)
    sill=by['F338:entry']
    rows=sill['rows']
    assert rows[1][3:7]==west['rows'][-4][3:5]+middle['rows'][3][3:5]
    assert rows[1][2]==middle['rows'][0][2]
    assert np.allclose(np.diff(np.asarray(rows)[1:4,2]),[.233,.156])
    assert sill['apron'][0][:2]==rows[-1][5:7] and sill['apron'][-1][:2]==rows[-1][3:5]


def quay418_banks(by):
    lines={k:[] for k in ('wall','ledge','plate','rim','south')}
    for tag,reverse in [('road63:1',False),('road63:quay',True)]:
        e=by[tag]
        keys=list(lines)
        if reverse:keys.reverse()
        for i in (range(len(e['rows'])-2,0,-1) if reverse else range(len(e['rows']))):
            c=e['bank_cuts'][i]
            if c is None:continue
            row=e['rows'][i]
            a,b=np.array(row[3:7]).reshape(2,2)
            p=a+np.array([0,*c,1])[:,None]*(b-a)
            h,j=e['side_heights'][i]
            for key,q,z in zip(keys,p,[h,*e['bank_levels'][i],j],strict=True):
                lines[key].append(np.r_[q,z])
    # The grating remains visible west of the door. Keep the full bank
    # in the test so the crop cannot become the nearest endpoint.
    lines['south']=[r[5:7]+[h[1]] for tag in ('road63:west','road63:drains','road63:1')
                    for r,h in zip(by[tag]['rows'][1:],by[tag]['side_heights'][1:],strict=True)]
    lines['south']+=[r[3:5]+[r[2]] for r in by['road63:quay']['rows'][-2:0:-1]]
    return {k:np.asarray(p) for k,p in lines.items()}


def check_quay418(by,campus):
    lines=quay418_banks(by)
    check_banks('quay418.csv','quay418',lines,campus,152,3)
    marks,errors=arcade_controls('quay418',campus)
    assert len(errors)==59 and np.median(errors)<4 and len(marks)==17
    assert sum(len(sites)>1 for _,sites in marks.values())==13
    west,east=by['road63:1'],by['road63:quay']
    assert west['side_heights'][-1]==east['side_heights'][-1][::-1]
    assert west['bank_levels'][-1]==east['bank_levels'][-1][::-1]
    assert np.allclose(west['bank_cuts'][-1],1-np.array(east['bank_cuts'][-1][::-1]))
    for part in (west,east):
        assert part['flush_end']
        for row,z,cuts,levels in zip(part['rows'],part['side_heights'],
                                     part['bank_cuts'],part['bank_levels'],strict=True):
            if cuts is None:
                assert levels is None and z==[row[2]]*2
                continue
            assert len(cuts)==len(levels)==3 and min(np.diff([0,*cuts,1]))>0
            if part is east:z,levels=z[::-1],levels[::-1]
            assert levels==[z[0],z[0],row[2]] and z[1]==row[2]
    depth=np.linalg.norm((lines['ledge']-lines['plate'])[:,:2],axis=1)
    face=depth>.50
    dz=(lines['plate']-lines['rim'])[:,2]
    run=np.linalg.norm((lines['plate']-lines['rim'])[:,:2],axis=1)
    assert sum(face)==10 and .06<min(dz[face])<.07 and .08<max(dz[face])<.09
    assert min(run[face])>.42 and max(run[face])<.53
    assert max(abs(dz)/run)<.21
    # Check the actual two triangles of each slope, including the flared ends.
    for a,b in zip(('wall','ledge','plate'),('ledge','plate','rim')):
        q,r=lines[a],lines[b]
        for p,s,t,u in zip(q,q[1:],r,r[1:]):
            for v in (np.array([s-p,t-p]),np.array([t-u,s-u])):
                assert np.linalg.norm(np.linalg.solve(v[:,:2],v[:,2]))<.35


def south_banks(by):
    names=('lip','bricks','outer','inner','back')
    lines={k:[] for k in names}
    for part in ('west','stairs','east'):
        e=by['south:'+part]
        for r,cut in zip(e['rows'],e['bank_cuts'],strict=True):
            a,b=np.array(r[3:7]).reshape(2,2)
            points=a+np.array([0,*cut,1])[:,None]*(b-a)
            for k,p in zip(names,points,strict=True):
                if not lines[k] or np.linalg.norm(lines[k][-1][:2]-p)>.001:
                    lines[k].append(np.r_[p,r[2]])
    return {k:np.array(p) for k,p in lines.items()}

def check_south_deck(by,rails):
    stair,hall=by['w751921465'],by['station-s']
    west,throat,east,link=[by['south:'+k] for k in ('west','stairs','east','link')]
    assert link['nodes']==[stair['nodes'][1],west['nodes'][1]]
    assert link['shared_start'] and len(link['rows'])==2
    assert west['nodes'][1]==throat['nodes'][0] and throat['nodes'][1]==east['nodes'][0]
    for incoming,outgoing in ((west,throat),(throat,east)):
        assert incoming['rows'][-1]==outgoing['rows'][0]
        assert incoming['bank_cuts'][-1]==outgoing['bank_cuts'][0]
    level=stair['rows'][-1][2]
    panels=[]
    for e in (west,throat,east):
        assert e['layer']==1 and e['estimated'] and not e['steps']
        assert all(r[2]==level for r in e['rows'])
        assert np.all(np.diff([[0,*f,1] for f in e['bank_cuts']],axis=1)>0)
        panels.extend(bands(e))
    slab=sh.union_all(panels)
    assert abs(sum(sh.area(panels))-slab.area)<1e-5
    assert slab.geom_type=='Polygon' and not slab.interiors
    assert slab.distance(rails)>1.35 and slab.bounds[1]>=-56.001
    # N432 90/135/180: a level bay sits over the lower landing.
    # It ends at the next white partition, not at the end of the roof.
    bay=sh.Point(69.19,-31.12)
    assert slab.contains(bay) and not slab.covers(sh.Point(71.79,-29.72))
    apron=sh.union_all(bands(hall)[:14])
    assert all(r[2]==level for r in hall['rows'][:15])
    assert max(ramp_grades(np.array(hall['rows'][14:18])))<.08
    assert slab.intersection(sh.union_all(bands(hall))).area<1e-6
    assert (apron|slab).buffer(.0001).covers(sh.LineString([r[:2] for r in link['rows']]))
    # The common side is the *curved* bank of the landing and the
    # entire exposed flight. Below it the subway stays passable.
    rim=sh.LineString([r[5:7] for r in hall['rows'][14:0:-1]+stair['rows'][:9:-1]])
    assert slab.boundary.buffer(.0001).covers(rim)
    for edge in (stair,by['subway-s']):
        for p,a,b in zip(bands(edge),edge['rows'],edge['rows'][1:]):
            if p.intersection(slab).area>1e-6:
                assert level-max(a[2],b[2])>2.1
    assert sh.LineString([r[:2] for r in by['subway-s']['rows']]).intersects(slab)


def island_banks(by):
    # At each split, read the outside half from the actual walkable
    # flank. Never use a guide across an apron as a measured edge.
    lines={k:[] for k in 'NnijsS'}
    for part in ('west','lift-back','lift','lift-face','hall','landing','stairs','return','east'):
        for tag in (('-n','-s') if part in ('lift','stairs') else ('',)):
            e=by['island:'+part+tag]
            keys={'':'NnijsS','-n':'Nni','-s':'jsS'}[tag]
            for row,cut in zip(e['rows'],e['bank_cuts'],strict=True):
                if cut is None:continue
                a,b=np.array(row[3:7]).reshape(2,2)
                points=a+np.array([0,*cut,1])[:,None]*(b-a)
                if tag=='-n':points=points[:-1]
                if tag=='-s':points=points[1:]
                for key,p in zip(keys,points,strict=True):
                    if not lines[key] or np.linalg.norm(lines[key][-1][:2]-p)>.001:
                        lines[key].append(np.r_[p,row[2]])
    return {k:np.asarray(p) for k,p in lines.items()}


def check_island(by,rails,houses):
    # The subway has a real exit on a separate level. There must be
    # no deck across its upper treads and no surface access via tracks.
    stairs=by['w751921469']
    assert by['island:landing']['nodes'][1]==stairs['nodes'][1]
    h=stairs['rows'][-1][2]
    pieces=[]
    for e in by.values():
        if not e['id'].startswith('island:'):continue
        assert e['layer']==1 and e['estimated'] and not e['steps']
        assert all(r[2]==h for r in e['rows'])
        assert len(e['bank_cuts'])==len(e['rows'])
        parts=bands(e)[1:-1] if e['shared_start'] else bands(e)
        pieces.extend(parts)
    slab=sh.union_all(pieces)
    assert slab.distance(rails)>1.35
    assert abs(slab.area-sum(sh.area(pieces)))<1e-5
    shell=sh.set_precision(slab,.0001)
    assert shell.geom_type=='Polygon' and len(shell.interiors)==2
    lift=sh.Polygon(next(r[2] for r in houses if r[0]=='N414-lift-estimate'))
    assert .005<slab.distance(lift)<.025
    assert any(sh.Polygon(hole).covers(lift) for hole in shell.interiors)
    mouth=sh.LineString(np.array(stairs['rows'][-1][3:7]).reshape(2,2))
    assert slab.boundary.buffer(.0001).covers(mouth)
    for lane in (stairs,by['subway-s'],by['subway-n']):
        for part,a,b in zip(bands(lane),lane['rows'],lane['rows'][1:]):
            if (part&slab).area>.002:assert h-max(a[2],b[2])>2.1
    assert all(slab.intersects(sh.LineString([r[:2] for r in by[k]['rows']]))
               for k in ('subway-s','subway-n'))


def check_porch327(by,campus):
    check_banks('porch327.csv','porch327',porch327_banks(by),campus,208,4)
    marks,errors=arcade_controls('porch327',campus)
    assert len(errors)==73 and np.median(errors)<2 and len(marks)==17
    assert sum(len(sites)>1 for _,sites in marks.values())==12
    entry=by['N327:porch']
    stairs=by['N327:steps']
    assert entry['nodes'][1]==stairs['nodes'][0] and entry['rows'][-1]==stairs['rows'][0]
    assert entry['nodes'][0]==by['road87:0']['nodes'][1]==by['road87:1']['nodes'][1]
    r=np.array(stairs['rows'])
    assert np.flatnonzero(r[:,7]).tolist()==[1,2,3,4]
    assert np.allclose(np.diff(r[:5,2]),[.243,.202,.202,.21])
    assert np.ptp(np.linalg.norm(r[1:5,3:5]-r[1:5,5:7],axis=1))>.05
    west,east=by['road87:0'],by['road87:1']
    a=np.array(west['bank_cuts'][-1])
    assert np.allclose(a,1-np.array(east['bank_cuts'][-1][::-1]))
    assert all(e['flush_end'] for e in (west,east))
    strip=sh.union_all([*bands(west)[1:],*bands(east)[1:]])
    lip=np.array(entry['rows'][1][3:7]).reshape(2,2)
    assert strip.boundary.buffer(.0001).covers(sh.LineString(lip))
    assert strip.buffer(.0001).covers(sh.LineString([row[:2] for row in entry['rows'][:2]]))
    # The level landing on the right shares the foot, not the upper lip.
    wing=entry['apron']
    assert wing[0][:2]==r[0,5:7].tolist() and wing[-1][:2]==r[1,5:7].tolist()
    assert wing[0][2]==wing[-1][2]==r[0,2]
    assert sh.Polygon(np.array(wing)[:,:2]).is_valid


def check_arcade263(by,campus):
    check_banks('arc263.csv','arc263',arcade263_banks(by),campus,313,5)
    marks,errors=arcade_controls('arc263',campus,by['road72']['rows'][0][2])
    assert len(errors)==104 and np.median(errors)<4 and len(marks)==22
    assert {m for m,(_,sites) in marks.items() if len(sites)==1}=={'H','D2'}
    assert all(len(marks[m][1])>=2 for m in ('nw','ne','sw','se','L','R'))
    check_banks('arc280.csv','arc280',arcade280_banks(by),campus,392,5)
    marks,errors=arcade_controls('arc280',campus)
    assert len(errors)==305 and np.median(errors)<3 and len(marks)==84
    assert sum(len(sites)>1 for _,sites in marks.values())==59
    panels=by['road70']['paving_panels']
    for i in range(1,6):
        color,face=panels[3+2*i]
        assert color==.79
        for corner,name in enumerate(('w%da','e%da','e%db','w%db')):
            assert np.linalg.norm(np.subtract(face[corner][:2],marks[name%i][0][:2]))<.01


def check_banks(file,region,banks,campus,count,limit):
    import csv
    residuals=[]
    with Path(__file__).with_name(file).open(encoding='utf8') as f:
        for trace in csv.DictReader(f):
            camera=campus[region,trace['view']]
            bank=banks[trace['bank']]
            points=sh.points([list(map(int,p.split())) for p in trace['pixels'].split('|')])
            a,b=np.radians(camera[3:5])
            depths=(bank-camera[:3])@[np.sin(a)*np.cos(b),np.cos(a)*np.cos(b),np.sin(b)]
            # The V views crop their parent panoramas to 40 degrees.
            # Keep both the samples and the error in native pixels.
            scale=1/np.tan(np.deg2rad(20)) if trace['view'].startswith('V') else 1
            def project(segment):
                xy=visible_line(segment,camera[:3],*camera[3:])
                return xy if scale==1 else 320+scale*(xy-320)
            lines=[sh.LineString(project(bank[i:i+2]))
                   for i in range(len(bank)-1)
                   if np.isfinite(depths[i:i+2]).all() and max(depths[i:i+2])>.05]
            error=np.min([sh.distance(points,line) for line in lines],axis=0)
            for col,val in [('fit_median_px',np.median(error)),('fit_max_px',max(error))]:
                assert abs(val-float(trace[col]))<.0051,trace
            assert list(np.flatnonzero(error>10))==list(map(int,trace['unresolved_indices_0based'].split()))
            residuals.extend(error)
    assert len(residuals)==count and np.median(residuals)<limit
    print(region,'bank samples / unresolved / median px',len(residuals),
          int(sum(np.array(residuals)>10)),round(np.median(residuals),2))


def apron44_banks(by):
    gate=by['gate']
    t=gate['junction_parts'][0]
    def row(id,i,j):
        lane=by[id]
        r=np.array(lane['rows'][i])
        a,b=r[3:5],r[5:7]
        return a+lane['bank_cuts'][i][j]*(b-a)
    def slab(*points):
        return np.array([[*p,24.14]for p in points])
    stone=nose_rows(by['school-stair'])
    return {'l':slab(row('gate',2,0),t[0],t[6],t[5],t[4],row('court-s',2,1)),
            'r':slab(row('gate',2,1),t[1],t[2],t[3],row('court-s',2,0)),
            'n':slab(row('court',2,1),t[8],t[0]),
            's':slab(row('court',2,0),t[7],t[6]),
            'w':stone[22:-1,[3,4,2]],'e':stone[22:-1,[5,6,2]]}


def check_school_pause(by,campus):
    """Check the long tread against two independently triangulated rail bends."""
    import csv
    pairs={'kink_north':[], 'kink_south':[]}
    with Path(__file__).with_name('school_apron.csv').open(encoding='utf8') as f:
        for raw in csv.DictReader(f):
            cam=campus['school-stair',raw['view']]
            xy=np.array([list(map(float,v.split())) for v in raw['trace_px'].split('|')])
            assert xy.shape[1]==2 and np.all((xy>=0)&(xy<640))
            if raw['feature'] not in pairs:continue
            a,b,l=np.radians(cam[3:])
            u,v=(xy[0]-320)/320
            x=u*np.cos(l)+v*np.sin(l)
            y=v*np.cos(l)-u*np.sin(l)
            d=np.cos(b)+y*np.sin(b)
            ray=np.array([d*np.sin(a)+x*np.cos(a),d*np.cos(a)-x*np.sin(a),np.sin(b)-y*np.cos(b)])
            pairs[raw['feature']].append((np.array(cam[:3]),ray))
    bends=[]
    for (p,u),(q,v) in pairs.values():
        i,j=np.linalg.lstsq(np.stack([u,-v],1),q-p,rcond=None)[0]
        a,b=p+i*u,q+j*v
        assert i>0 and j>0 and np.linalg.norm(a-b)<.11
        bends.append((a+b)/2)
    span=np.linalg.norm(bends[1]-bends[0])
    assert .30<span<.38 and abs(bends[1][2]-bends[0][2])<.035
    cuts=nose_rows(by['school-stair'])[2:-1]
    runs=np.linalg.norm(np.diff(cuts[:,:2],axis=0),axis=1)
    i=int(np.argmax(runs))
    assert abs(runs[i]-np.median(runs)-span)<.05
    assert np.linalg.norm(cuts[i,:2]-bends[1][:2])<.19
    assert .65<bends[1][2]-cuts[i,2]<.90
    print('school rail level span / long tread',round(span,3),round(runs[i],3))


def passage_lines(e):
    rows=np.array(e['rows'])
    lines={}
    for label,col in [('west',5),('east',3)]:
        floor=rows[:,[col,col+1,2]]
        soffit=floor+[0,0,e['bore_height']]
        lines[label+'_floor']=floor
        lines[label+'_ceiling']=soffit
        for end,k in [('north',0),('south',-1)]:
            lines[label+'_'+end]=np.array([floor[k],soffit[k]])
    return lines


def check_rail_pass(by,campus):
    """Keep ambiguous stripes and the diagonal joint out of the lip count."""
    import csv
    def bank(key,ix):
        return np.asarray(by[key]['rows'])[1:,[ix,ix+1,2]]
    banks={'east_wall':bank('railpass:east',3),'east_fence':bank('railpass:east',5)}
    for side,ix in [('wall',5),('oxide:inner',3)]:
        banks['west_'+side]=np.vstack([bank('railpass:west',ix),
                bank('railpass:apron',8-ix)[0],bank('side28',ix)])
    r=np.asarray(by['LN017:0']['rows'])
    banks.update(house_base=r[1:19,[3,4,2]],wall_cap=r[1:19,[5,6,2]])
    check_banks('pass_banks.csv','pass17',banks,campus,101,9)
    assert np.all(np.diff(r[1:-1,2])<0) and by['LN017:0']['steps']==43
    assert np.array_equal(r[2,5:7],by['LN048']['rows'][2][3:5])
    lower=np.array(by['LN017:1']['rows'])
    assert np.array_equal(lower[-1,:3],r[-1,:3])
    assert .94<np.linalg.norm(lower[-2,:2]-r[-2,:2])<1.05
    passage=by['railpass:under']
    assert 1.9<passage['bore_height']<2.05
    assert by['railpass:n']['rows'][-1][:7]==passage['rows'][0][:7]
    a=by['railpass:s']['rows'][-1]
    assert a[:3]+a[5:7]+a[3:5]==passage['rows'][-1][:7]
    assert not a[7] and by['railpass:s']['rows'][-2][7]
    check_banks('passage_lines.csv','bore',passage_lines(passage),campus,111,3)
    rows=set()
    with Path(__file__).with_name('candidate_steps.csv').open(encoding='utf8') as f:
        for o in csv.DictReader(f):
            key=o['edge']
            i=int(o['row'])
            rows.add((key,i))
            region={'LN065:0':'path009','LN041':'pass012','LN119':'fern178','LN136':'turn136','LN144':'railgate','F060:rock':'rock59','F066:stair':'lookout','school-stair':'school-stair','LN004':'mirror36','tile31:east':'tile31','tile31:west':'tile31','LN057':'fork25','LN017:0':'pass17','railpass:n':'bore','R41':'yard-step','R41b':'yard-b',
                    'LN036':'apron36','LN074':'farm142','stone-ridge':'ridge38',
                    'LN040':'fork58','w751921465':'platform432',
                    'vine-high':'vine65','vine-low':'vine65',
                    'shade-wood':'shade275','shade-steps':'shade275','LN117':'cover8','LN145':'pier145'}[key]
            cam=campus[region,o['view']]
            flight=nose_rows(by[key])
            ascent=key in ('LN144','F060:rock','F066:stair','school-stair','tile31:east','tile31:west','LN057','R41b','LN074','stone-ridge','w751921465','vine-high','shade-wood','shade-steps','LN145','LN117')
            assert flight[i,7] and (flight[i,2]>flight[i-1,2])==ascent
            z=flight[i,2] if ascent else flight[i-1,2]
            if key in ('R41','LN036','vine-low','LN004','LN041'):
                z=flight[i,2]+by[key]['riser_m'][i]
            upper=np.c_[flight[i,3:7].reshape(2,2),[z]*2]
            uv=visible_line(upper,cam[:3],*cam[3:])
            if key=='LN036':
                assert o['view']=='V10_h292.5_p+00'
            if o['view'].startswith(('V03_','V10_')):
                uv=320+(uv-320)/np.tan(np.radians(20))
            p=np.array([list(map(float,v.split())) for v in o['upper_candidate_px'].split('|')])
            assert len(p)>=3 and np.all((p>=0)&(p<640)) and o['note']
            errors=sh.distance(sh.points(p),sh.LineString(uv))
            assert abs(float(o['median_px'])-np.median(errors))<.0051,o
            assert abs(float(o['max_px'])-max(errors))<.0051,o
    assert {i for key,i in rows if key=='F066:stair'}=={*range(4,10),19,27}
    assert {i for key,i in rows if key=='F060:rock'}=={12}
    assert {i for key,i in rows if key=='LN144'}==set(range(10,24))
    assert {i for key,i in rows if key=='LN136'}=={95,96}
    assert {i for key,i in rows if key=='LN119'}=={8,22}
    assert {i for key,i in rows if key=='LN041'}==set(range(53,60))
    assert {i for key,i in rows if key=='LN065:0'}=={4}
    rows={row for row in rows if row[0] not in ('LN065:0','LN041','F066:stair','F060:rock','LN144','LN136','LN119')}
    assert rows=={('school-stair',23),('school-stair',31)}|{('LN040',i) for i in range(2,10)}|{('LN017:0',i) for i in range(8,39)}|{('railpass:n',7),('R41',2),
                                                       ('R41b',9),('LN036',82),
                                                       ('LN074',2),('LN074',3),('LN074',4),
                                                       ('stone-ridge',35),('stone-ridge',36),
                                                       ('w751921465',14),('vine-high',18),('vine-high',19),
                                                       ('vine-low',15),('vine-low',16),('vine-low',30),
                                                       ('shade-wood',13),('shade-wood',14),('shade-wood',15)
                                                       }|{('shade-steps',i) for i in (4,5,6,9,11,14)}|{('LN145',i) for i in range(17,23)}|{('LN117',35),('LN057',11),('LN057',14),('tile31:east',2),('tile31:west',2)}|{('LN004',i) for i in (30,32,34)}


def lookout_banks(by):
    entry=np.array(by['side0']['rows'])
    pad=np.array(by['side0']['paving'])
    lane=np.vstack((by['LN087:lamp']['rows'],by['LN087:1']['rows'][1:]))
    wall,curb=[],[]
    for i,r in enumerate(lane):
        for k,bank in [(3,wall),(5,curb)]:
            if r[7]:
                bank.append([*r[k:k+2],lane[i-1,2]])
            bank.append([*r[k:k+2],r[2]])
    return dict(wall=np.array(wall),curb=np.array(curb),
                slab=pad[:2],slab_foot=np.array(by['LN087:0']['rows'])[-2:,[3,4,2]],
                gate=np.c_[entry[6,3:7].reshape(2,2),[entry[6,2]]*2],
                rim=pad[[0,4,3,1]])


def pier_banks(by):
    def side(k,idx):
        a=np.array(by[k]['rows'])[1:,[idx,idx+1,2]]
        return a
    # Do not interpolate across the opening on the grass side.
    quay=by['LN007']['junction']
    ends={'sea':(3,5),'grass':(5,3)}
    result={}
    for bank,(j,k) in ends.items():
        a=side('LN093',j)[3:]
        if bank=='grass':
            a=np.vstack([by['LN093']['paving'][:3],a[-1]])
        b=side('LN093:pier',k)[-2::-1]
        c=side('LN007',j)
        if bank=='sea':
            result[bank]=np.vstack([a,b,c])
        else:
            result[bank]=np.vstack([a,b,[*quay[6],b[-1,2]],[*quay[5],b[-1,2]],
                                   [np.nan]*3,[*quay[4],c[0,2]],c])
    for bank,(j,k) in zip(('north','south'),ends.values()):
        result[bank]=np.vstack([side('LN020',j),side('LN020:pier',k)[-2::-1]])
    for bank,index in [('mouth',0),('join',-1)]:
        result[bank]=np.array([result['south'][index],result['north'][index]])
    return result


def drain_lines(by):
    e=by['LN053']
    r=np.asarray(e['rows'])
    cuts=np.asarray(e['bank_cuts'][6:21])
    v=r[6:21]
    apron=np.asarray(e['paving'])
    lip=apron[:19]
    stair=by['N142']['rows']
    base=np.array([p[3:5]+[p[2]] for p in stair[10:-1]+e['rows'][:14]])
    base=np.insert(base,1,[*base[1,:2],base[1,2]+by['N142']['riser_m'][11]],axis=0)
    lines=dict(garden=np.vstack([apron[:18:-1],r[13:,[3,4,2]]]),
               rail=r[:,[5,6,2]],top=lip,base=base,seam=base)
    for j,side in enumerate(('asphaltWest','asphaltEast')):
        lines[side]=np.c_[v[:,3:5]+cuts[:,j:j+1]*(v[:,5:7]-v[:,3:5]),v[:,2]]
    return lines


def check_farm_drain(by,campus):
    lane=by['LN053']
    lip=drain_lines(by)
    check_banks('drain53.csv','farm142',lip,campus,232,4)
    rim=lip['top']
    floor=np.delete(lip['base'],1,axis=0)
    assert np.array_equal(floor[:,:2],rim[:,:2])
    height=rim[:,2]-floor[:,2]
    assert abs(height[1]-.16)<1e-5 and np.all(np.diff(height[1:15])<0)
    assert np.all(height[14:]==0)
    assert abs(lip['base'][1,2]-rim[1,2])<1e-5
    # Check that the 2221 trace really is west of the visible stones.
    # At y=158 and 160 the map line projects behind the planting.
    from survey import gsi
    trace=next(a for a in gsi['2221'] if [149.14,155.23] in a)
    i=trace.index([149.14,155.23])
    assert trace[i+1]==[150.06,162.48]
    cam=campus['farm142','N142_h090_p-25']
    row=np.asarray(lane['rows'])
    y=np.array([158.,160.])
    x=np.interp(y,[155.23,162.48],[149.14,150.06])
    uv=photo_pixels(np.c_[x,y,np.interp(y,row[:,1],row[:,2])],cam[:3],*cam[3:5],roll=cam[5])
    assert np.max(abs(uv-[[144,408],[190,361]]))<2
    # The raised strip's projection fills the gap exactly once.
    patch=sh.Polygon(lane['paving'])
    faces=[sh.Polygon(p) for shade,p in lane['paving_panels'] if shade==.553]
    assert patch.is_valid and .59<patch.area<.61
    assert sh.union_all(faces).symmetric_difference(patch).area<1e-7
    assert abs(sum(p.area for p in faces)-patch.area)<1e-7
    assert patch.intersection(sh.union_all([*bands(by['N142'])[1:],*bands(lane)])).area<1e-7
    assert max(ramp_grades(np.asarray(lane['rows'])))<.39
    # The curb dies away before the narrowest turn. Include the
    # adjoining, almost flush strip when checking total paved width.
    width=np.linalg.norm(lip['garden'][2:14,:2]-lip['rail'][1:13,:2],axis=1)
    assert width[4]>1.2 and .82<min(width)<.87
    assert np.all(np.diff(width[:10])<0)
    assert lane['cross_drains']==[11,16] and lane['cross_shade']>lane['bank_shades'][1]
    assert not any(p[7] for p in lane['rows'])
    for j in (0,3,5):
        course=np.asarray(lane['rows'][12:]+by['LN053-outer']['rows'][1:10])
        delta=np.diff(course[:,j:j+2],axis=0)
        angle=np.unwrap(np.arctan2(delta[:,1],delta[:,0]))
        assert np.max(abs(np.diff(angle)))<np.radians(20)


def farm_banks(by):
    lines=drain_lines(by)
    e=by['N142']
    for bank,ix in [('stone_south',5),('stone_north',3)]:
        seq=[]
        for i in range(4,13):
            row=e['rows'][i]
            if row[7]:
                seq.append([*row[ix:ix+2],row[2]+e['riser_m'][i]])
            seq.append([*row[ix:ix+2],row[2]])
        lines[bank]=np.array(seq)
    far=np.array(by['LN143']['rows'])
    last=np.flatnonzero(far[:,7])[-1]
    for bank,ix in [('s_house',3),('s_rail',5)]:
        lines[bank]=far[last:-1,[ix,ix+1,2]]
    return lines


def check_wall143(by,campus):
    # Use the eye shared with the stair approach. The leaf line is an
    # exposed strip of paving, not a measurement of the full lane width.
    edge=by['LN143']
    rows=np.array(edge['rows'])
    v=rows[1:27]
    cuts=np.array(edge['bank_cuts'][1:27])
    assert cuts.shape==(26,2) and len(edge['bank_shades'])==3
    assert 0<cuts.min() and cuts.max()<1 and (np.diff(cuts,axis=1)>0).all()
    sides={'wall':rows[1:31,[3,4,2]]}
    for j,name in enumerate(('pale','leaves')):
        sides[name]=np.c_[v[:,3:5]+cuts[:,j:j+1]*(v[:,5:7]-v[:,3:5]),v[:,2]]
    check_banks('wall143.csv','wall143',sides,campus,198,3.5)
    for view,corner in [('N171_h045_p-25',[353,549]),('N171_h090_p-25',[194,588]),
                        ('N178_h090_p-25',[401,299]),('N178_h135_p-25',[147,316])]:
        p=campus['wall143',view]
        near=view.startswith('N171')
        if near:
            assert p[:3]==campus['gate167','N171_h000_p-25'][:3]
        else:
            assert p==campus['fern178',view]
        uv=photo_pixels(sides['wall'][0],p[:3],*p[3:5],roll=p[5])
        assert np.linalg.norm(uv-corner)<(2 if near else 17), (view,uv)


def check_switch71(by,campus):
    # The wall foot and both edges of bare pavement are distinct traces.
    # Four frames here share one physical eye, tied to the LN134 stairs.
    edge=by['LN071']
    r=np.asarray(edge['rows'][8:-1])
    cuts=np.array(edge['bank_cuts'][8:-1])
    assert cuts.shape==(len(r),3) and len(r)==29
    assert 0<cuts.min() and cuts.max()<1 and (np.diff(cuts,axis=1)>0).all()
    assert len(edge['bank_shades'])==4
    assert np.all(np.diff(r[:,2])<0) and max(ramp_grades(r))<.26
    for j in (0,3,5):
        run=np.diff(np.array(edge['rows'])[1:-1,j:j+2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(run[:,1],run[:,0])))))<np.radians(9)
    sides={'stone':r[:,[3,4,2]]}
    for i,k in enumerate(('inner','joint','outer')):
        sides[k]=np.c_[r[:,3:5]+cuts[:,i:i+1]*(r[:,5:7]-r[:,3:5]),r[:,2]]
    check_banks('switch71.csv','switch71',sides,campus,334,3)
    for view in ('N167_h315_p-25','N167_h000_p-25'):
        assert campus['switch71',view]==campus['gate167',view]
    # The independent pair agrees more closely than the third eye.
    marks,errors=arcade_controls('switch71',campus)
    assert len(marks)==6 and len(errors)==18 and max(errors)<21
    from photo_status import read
    seam=[o for o in read('side_fragments') if o['near']=='LN071:patch']
    assert len(seam)==4 and sum(len(o['upper_px'].split('|')) for o in seam)==21
    assert all(not o['lower_px'] and not o['rise_est_m'] for o in seam)


def check_fern178(by,campus):
    # Anchor the pair at the door rather than adjusting the doorway to
    # this flight. Two headings of N178 are still only one station.
    marks,errs=arcade_controls('fern178',campus)
    assert len(marks)==8 and len(errs)==16 and max(errs)<1.1
    for h in (225,270,315):
        assert campus['fern178',f'N171_h{h}_p-25'][:3]==[126.49,134.8,42.572]
    key='LN119'
    e=by[key]
    r=np.array(e['rows'])
    cuts=e['bank_cuts']
    assert len(cuts)==23 and all(cuts[i] is None for i in (0,6,7))
    assert len(e['odd_tread_shades'])==len(e['bank_shades'])==3
    assert all(0<c[0]<c[1]<1 for c in cuts if c)
    low,high=r[1:6,3:5],r[1:6,5:7]
    edges={}
    for j,name in enumerate(('field','wall')):
        f=np.array(cuts[1:6])[:,j:j+1]
        edges[name]=np.c_[low+f*(high-low),r[1:6,2]]
    # The end of the bare strip and a leaf silhouette don't coincide.
    # Keep all mismatches against the estimated ground plane on record.
    check_banks('fern178.csv','fern178',edges,campus,96,19)
    from photo_status import read
    seen=[v for name in ('photo_steps','foot_views','candidate_steps')
          for v in read(name) if v['edge']==key and v['view'].startswith('N178_')]
    assert len(seen)==28
    for i in [8,*range(10,23)]:
        points=[]
        for v in seen:
            if int(v['row'])!=i:continue
            cam=campus['fern178',v['view']]
            a,b=r[i,3:7].reshape(2,2)
            segment=np.c_[[a,b],[r[i-1,2]]*2]
            uv=visible_line(segment,cam[:3],*cam[3:])
            # Only use projected limits to test coverage. The hidden
            # ends are not two additional observed contour points.
            lip=sh.LineString(uv)
            inner=segment[0]+(segment[1]-segment[0])*np.array(cuts[i])[:,None]
            visible=sh.LineString(visible_line(inner,cam[:3],*cam[3:]))
            p=v.get('upper_px') or v['upper_candidate_px']
            q=sh.points([list(map(int,u.split())) for u in p.split('|')])
            assert max(sh.distance(q,lip))<3
            assert max(sh.distance(q,visible))<4
            points.append(v['view'])
        assert sorted(points)==['N178_h180_p-25','N178_h225_p-25']


def check_apron119(by,campus,houses):
    import csv
    marks,residual=arcade_controls('test119',campus)
    assert len(marks)==17 and len(residual)==64
    assert np.median(residual)<1.8 and max(residual)<10
    roof,projection=arcade_controls('block236',campus)
    assert max(projection)<9 and len(projection)==5
    base=next(h for k,h,_,_ in houses if k=='B2361')
    assert abs(roof['upper'][0][2]-base-5)<.01
    assert roof['upper'][0][2]-roof['lower'][0][2]>1
    # The alternate calibration above is a sensitivity test. Use the same
    # coordinates as the adjoining R38 and R44w for the actual noses.
    flight=by['LN119']
    r=np.asarray(flight['rows'])
    blocks={k:sh.Polygon(p) for k,_,p,_ in houses if k in ('B2351','B2360')}
    apron=sh.union_all(bands(flight)[101:-1])
    for block in blocks.values():
        assert .05<block.distance(apron)<.12
    assert np.linalg.norm(r[113,3:5]-r[112,3:5])>.42
    assert .24<np.linalg.norm(r[113,5:7]-r[112,5:7])<.26
    assert np.allclose(r[113,2]+flight['riser_m'][113]-
                       np.array(flight['side_heights'][113]),[.11,.18])
    with Path(__file__).with_name('drain119.csv').open(encoding='utf8') as f:
        pairs=list(csv.DictReader(f))
    assert [int(v['row']) for v in pairs]==list(range(105,114))
    for row in pairs:
        j=int(row['row'])
        end=np.r_[r[j,5:7],r[j,2]+flight['riser_m'][j]]
        measured=np.array([float(row[k]) for k in ('east_m','north_m','height_m')])
        assert abs(np.linalg.norm(measured-end)-float(row['distance_to_fit_m']))<.00006
        assert float(row['ray_gap_m'])<.054 and np.linalg.norm(measured-end)<.081
        for h in ('090','045'):
            key='n228_h'+h
            if not row[key+'_u']:continue
            c=campus['drain119','N228_h'+h+'_p-25']
            pix=photo_pixels(end,c[:3],*c[3:5],roll=c[5])
            err=np.linalg.norm(pix-[int(row[key+'_u']),int(row[key+'_v'])])
            assert err<7.2 and abs(err-float(row['h'+h+'_error_px']))<.0051


def check_turn136(by,campus,houses):
    # Reproject each observed corner sample twice. The second silhouette
    # is a vertical clearance block, not a fit of the inclined stone base.
    block=next(poly for k,z,poly,b in houses if k=='N243-estimate')
    checks={'cornerFit':np.array([[129.34297,98.83996,29.12],[129.57417,98.39495,27.065]]),
            'envelope':np.c_[[block[0],block[0]],[29.12,27.065]]}
    check_banks('turn136.csv','turn136',checks,campus,76,6.5)
    t=by['LN136']
    r=np.array(t['rows'])
    clearance=sh.Polygon(block).distance(sh.union_all(bands(t)[1:-1]))
    assert .045<clearance<.15
    x,y,z,heading,*_=campus['turn136','N243_h315_p+00']
    offset=(r[:,0]-x)*np.cos(np.radians(heading))-(r[:,1]-y)*np.sin(np.radians(heading))
    assert offset[100]>.20 and offset[95]<-.6 and offset[86]>.22
    assert np.min(np.linalg.norm(r[87:100,3:5]-r[87:100,5:7],axis=1))>.83
    for j in (0,3,5):
        step=np.diff(r[85:102,j:j+2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(step[:,1],step[:,0])))))<np.radians(25)


def check_photo_steps(by,houses):
    """Each published fit must still refer to the same physical nose."""
    import csv
    with Path(__file__).with_name('photo_steps.csv').open(encoding='utf8') as f:
        observations=list(csv.DictReader(f))
    ids={(o['edge'],int(o['row'])) for o in observations}
    assert len(ids)==len(observations)
    from photo_status import ledger,spans,evidence
    status=list(ledger(by.values()))
    intervals={(k,i):(j,l,r,h,n) for k,i,j,l,r,h,n,*_ in spans(by.values())}
    assert intervals['LN036',22]==(24,.368,1.085,.24,1)
    for o in observations:
        k,i=o['edge'],int(o['row'])
        if o['next_left_m']:
            assert intervals[k,i]==(i+1,float(o['next_left_m']),float(o['next_right_m']),
                                     float(o['rise_to_next_m']),0),(k,i)
    assert len(status)==sum(e['steps'] for e in by.values())
    samples=list(evidence(by.values()))
    assert [v[:3] for v in samples]==[v[:3] for v in status]
    for key,i,label,view,upper,lower,_,extra,width,face,*tail in samples:
        assert width>0 and 0<=face<=.30,(key,i,width,face)
        if label in ('후보','가림','미기록'):
            assert not upper and not lower
            if label=='후보':assert json.loads(extra)
        else:
            assert view and upper
        if key=='F061:yard':assert label=='윗선 일부' and not lower
    print('candidate steps',sum(row[2]=='후보' for row in status))
    print('occluded / unlogged steps',
          sum(row[2]=='가림' for row in status),sum(row[2]=='미기록' for row in status))
    # The primary CSV also contains tentative identifications. Count them
    # only in the candidate group, even if a second line is present.
    observed=[row for row in status if row[2].startswith('윗선')]
    print('stair upper traces / partial among them / primary toes / single toe samples',
          len(observed),sum(row[2]=='윗선 일부' for row in observed),
          sum(row[3]>1 for row in observed),sum(row[3]==1 for row in observed))
    poses={'N271_h045_p-25':((116.25732,81.96445,30.12),45.40803,-24.22766,8),
           'N271_h090_p-25':((116.25732,81.96445,30.12),89.91807,-23.21461,8),
           'N271_h135_p-25':((116.25732,81.96445,30.12),134.26518,-23.2355,8),
           'N271_h315_p-25':((116.25732,81.96445,30.12),-45.02545,-26.75979,8),
           'N271_h270_p-25':((116.25732,81.96445,30.12),-90.74357,-26.7813,8),
           'N288_h315_p-25':((93.362,71.78,31.2),-68.06347,-25.13494,7),
           'N288_h315_p+00':((93.362,71.78,31.2),-68.21516,-.13537,7),
           'N288_h045_p-25':((93.362,71.78,31.2),21.84704,-24.67498,7),
           'N288_h090_p-25':((93.362,71.78,31.2),66.7225,-24.67443,7),
           'N291_h315_p-25':((96.49164,72.04817,30.6857),-68.35908,-23.74031,9),
           'N292_h315_p-25':((97.99219,72.11998,30.50648),-67.80365,-23.07487,9),
           'N276_h090_p-25':((65.14047,81.16135,33.05),-49.3042,-25,6),
           'N276_h135_p-25':((65.14047,81.16135,33.05),-4.3042,-25,11),
           'N281_h180_p-25':((66.9687,79.5087,32.6889),332.2462,-25.2136,14),
           'N171_h000_p-25':((126.49,134.8,42.572),334,-27.5709,9),
           'N167_h045_p-25':((124.7051,137.2307,43.1126),-24.0956,-24.3323,8),
           'N167_h180_p-25':((124.7051,137.2307,43.1126),110.9044,-26.7184,10),
           'N231_h000_p+00':((146.148,103.891,25.702),5.656,0,5),
           'N231_h000_p-25':((146.148,103.891,25.702),5.656,-25,6),
           'N231_h315_p-25':((146.148,103.891,25.702),320.656,-25,6),
           'N243_h315_p-25':((129.472,97.399,29.139),313.05,-25,4),
           'N240_h270_p-25':((131.17456,98.66289,28.81466),266.64994,-30.27231,6),
           'N249_h045_p-25':((127.3668,95.4917,29.81711),44.31941,-27.30667,6),
           'N249_h000_p-25':((127.3668,95.4917,29.81711),-1.90336,-28.63732,6),
           'N256_h000_p-25':((211.325,84.791,7.974),1.193,-25,10),
           'N245_h000_p-25':((209.395,90.253,9.74),359.265,-25,6),
           'N244_h000_p-25':((207.319,97.45,11.694),1.258,-25,5),
           'N246_h000_p-25':((207.085,99.168,12.114),355.774,-25,6),
           'N185_h315_p-25':((83.8,126.12,48.74),339,-25,7),
           'N197_h000_p-25':((77.58,120.40,45.90),23,-25,11),
           'N112_h180_p-25':((109.76,172.54,62.09),281.60,-25,10),
           'N290_h000_p+00':((268.6375,74.4377,4.8487),1.3691,0,6),
           'N216_h000_p-25':((158.11,106.05,24.19),.85,-25,7),
           'N216_h270_p-25':((158.11,106.05,24.19),270.85,-25,8),
           'N216_h045_p-25':((158.11,106.05,24.19),45.85,-25,7),
           'N202_h315_p-25':((185.922,118.276,20.852),311.39,-25,4),
           'N202_h270_p-25':((185.922,118.276,20.852),266.39,-25,5),
           'N236_h315_p+00':((149.203,102.285,25.266),320.65,0,13)}
    with Path(__file__).with_name('foot_views.csv').open(encoding='utf8') as f:
        supplements=list(csv.DictReader(f))
    with Path(__file__).with_name('campus_poses.csv').open(encoding='utf8') as f:
        campus={(row['region'],row['view']):[float(row[k]) for k in
                ('x','y','z','bearing','pitch','roll')] for row in csv.DictReader(f)}
    check_locked_alley(by,campus)
    check_avenue73(by,campus)
    check_cross166(by,campus)
    check_alley89(by,campus)
    check_arcade196(by,campus)
    check_entry233(by,campus)
    check_alcove242(by,campus)
    check_court330(by,campus)
    check_lobby316(by,campus)
    check_pass012(by,campus)
    check_turn022(by,campus)
    check_path009(by,campus)
    check_school_banks(by,campus)
    check_banks('park_entry.csv','park5',park_entry(by),campus,148,5)
    check_banks('park_banks.csv','park4',park_banks(by),campus,155,4)
    check_banks('garden47.csv','garden47',garden_banks(by),campus,189,4)
    assert {i for k,i in ids if k=='LN090-high'}=={50,51,52}
    check_field_stones(campus)
    door=np.asarray(by['east-door']['rows'])
    high=door[1:4][:,[3,4,2]]
    high[:,2]=door[:3,2]
    v=campus['door49','N049_h270_p-25']
    ends=photo_pixels(high,v[:3],*v[3:5],roll=v[5])
    assert np.max(abs(ends-[[376,244],[383,277],[392,310]]))<7,ends
    lane=np.array(by['LN056']['rows'][1:-1])
    width=np.linalg.norm(lane[:,3:5]-lane[:,5:7],axis=1)
    assert .99<min(width) and max(width[:50])<1.4 and np.max(abs(np.diff(width)))<.36
    secondary={(o['edge'],o['view'],int(o['row'])) for o in supplements}
    assert all(('stone-ridge','F122_h270_p+00',i) in secondary for i in range(26,34))
    assert ('stone-ridge','F121_h090_p+00',33) in secondary
    check_banks('fan13.csv','fan13',fan13_banks(by),campus,249,5)
    check_banks('roof79.csv','roof79',roof79_banks(by),campus,122,5)
    check_banks('rock59.csv','rock59',rock59_banks(by),campus,124,8)
    check_banks('crest54.csv','crest54',crest54_banks(by),campus,200,8)
    check_banks('lot104.csv','lot104',forecourt104(by),campus,205,10)
    check_banks('drive75.csv','drive75',drive75_banks(by),campus,172,7)
    check_banks('yard61.csv','yard61',yard61_banks(by),campus,160,8)
    assert {i for k,i in ids if k=='F061:yard'}==set(range(3,16))
    for i,angle in [(12,90),(13,180),(14,180)]:
        assert ('F061:yard',f'F061_h{angle:03d}_p+00',i) in secondary
    tower=tower66_banks(by)
    check_banks('tower66.csv','lookout',tower,campus,137,4)
    check_banks('v03.csv','lookout',roof79_banks(by),campus,157,13)
    check_banks('deck66.csv','towerdeck',tower,campus,171,4)
    assert 1.17<np.linalg.norm(np.diff(tower['entrance'],axis=0))<1.72
    observed66={*range(10,17),*range(20,27),28,29}
    assert {i for k,i in ids if k=='F066:stair'}==observed66
    assert all(('F066:stair','F069_h180_p+00',i) in secondary for i in observed66)
    assert all(('F066:stair','V03_h202.5_p+00',i) in secondary for i in (26,28,29))
    check_banks('white27.csv','fan13',white27_banks(by),campus,147,6)
    assert {i for k,i in ids if k=='LN140'}==set(range(21,25))
    assert all(('LN140',view,i) in secondary for view in ('N027_h045_p-25','N027_h135_p-25') for i in range(21,25))
    assert {i for k,i,v,*_ in status if k=='LN140' and v=='가림'}==set(range(2,21))
    assert {i for k,i in ids if k=='LN105'}=={*range(2,11),*range(12,17)}
    assert {i for k,i in ids if k=='roof:down'}==set(range(2,11))
    assert all(('roof:down','N027_h000_p-25',i) in secondary for i in range(2,11))
    assert all(('roof:down','N013_h270_p-25',i) in secondary for i in range(2,7))
    assert {i for k,i,v,*_ in status if k=='LN105' and v=='가림'}=={17,18,19,20,22,23}
    assert {i for k,i,v,*_ in status if k=='roof:down' and v=='가림'}==set(range(11,15))
    check_banks('sand58.csv','sand58',sand58_banks(by),campus,272,4)
    check_banks('hall51.csv','sand58',sand58_banks(by),campus,181,5)
    assert {i for k,i in ids if k=='w680493170-0:0'}==set(range(4,12))
    assert intervals['w680493170-0:0',4]==(5,.288,.241,.139,0)
    assert intervals['w680493170-0:0',6]==(7,1.239,1.23,.193,0)
    assert all(o['lower_px'] for o in observations if o['edge']=='w680493170-0:0')
    check_banks('yard52.csv','yard52',yard52_banks(by),campus,332,4)
    assert {i for k,i in ids if k=='paving-basin'}=={3,4,5}
    assert {('paving-offset',3),('w680495614-0',5)}<=ids
    assert intervals['paving-basin',3]==(4,0.219,0.211,0.254,0)
    assert intervals['paving-basin',4]==(5,0.211,0.333,0.278,0)
    check_banks('door49.csv','door49',door_banks(by),campus,150,6)
    check_banks('mirror36.csv','mirror36',mirror_banks(by),campus,127,4)
    assert {i for k,i in ids if k=='LN004'}==set(range(36,43))
    check_banks('tile31.csv','tile31',tile31_banks(by),campus,289,6)
    for arm,start,stop in [('east',3,13),('west',3,14),('door',2,5),('end',12,15)]:
        assert {i for k,i in ids if k=='tile31:'+arm}==set(range(start,stop))
    check_banks('fork25.csv','fork25',tile_fork_banks(by),campus,253,4)
    assert {i for k,i in ids if k=='LN057'}==set(range(2,15))-{11,14}
    check_banks('park_clearing.csv','park67',clearing_banks(by),campus,283,6)
    check_banks('park_west.csv','park45',park_west(by),campus,100,5)
    for road,n in [('park:exit-east',6),('park:stone',9),('park:gate',11),('LN029',6),('LN098',5),('park:rise',5)]:
        expected=set(np.flatnonzero(np.asarray(by[road]['rows'])[:,7])[:n])
        assert {i for k,i in ids if k==road}==expected
    check_banks('apron44.csv','apron44',apron44_banks(by),campus,130,5)
    assert all(('school-stair',i) in ids for i in range(24,31))
    check_school_pause(by,campus)
    check_gate_banks(by,campus)
    check_terrace_banks(by,campus)
    check_house_bend(by,campus)
    check_rail_pass(by,campus)
    check_rail_step_banks(by,campus)
    check_rail_lane_banks(by,campus)
    check_depot_banks(by,campus)
    check_bay439(by,campus)
    check_era440(by,campus)
    check_banks('concourse_banks.csv','platform432',concourse_banks(by),campus,148,6)
    turn=np.array(by['LN117']['rows'])[1:43]
    check_banks('doorstep_banks.csv','house1',doorstep_banks(by),campus,162,6)
    check_banks('crest_banks.csv','crest3',crest_banks(by),campus,179,5)
    check_banks('cover_banks.csv','cover8',
                {'eave':turn[:,[3,4,2]],'pole':turn[:,[5,6,2]]},campus,57,8)
    assert {i for k,i in ids if k=='LN117'}==set(range(36,43))
    check_banks('field_banks.csv','rail218',fieldbanks(by),campus,127,4)
    shade=shade_banks(by)
    check_banks('shade_banks.csv','shade275',shade,campus,160,8)
    check_banks('shade_north.csv','shade275',shade,campus,43,9)
    assert {i for k,i in ids if k=='LN145'}==set(range(2,16))
    assert {i for k,i in ids if k=='shade-wood'}==set(range(1,13))
    check_banks('vine_banks.csv','vine65',vine_banks(by),campus,100,6)
    check_banks('flower_banks.csv','flower37',station_verges(by['road37']),campus,210,3)
    check_frontage(by,campus)
    check_banks('pier_banks.csv','pier93',pier_banks(by),campus,326,7)
    check_banks('fork58_banks.csv','fork58',fork_banks(by),campus,175,7)
    check_banks('ridge38_banks.csv','ridge38',ridge_banks(by['stone-ridge']),campus,98,7)
    check_banks('channel118.csv','ridge118',ridge_banks(by['stone-ridge']),campus,36,5)
    assert ('stone-ridge','F125_h180_p+00',20) in secondary
    assert all(o['view']=='F118_h180_p+00' and len(o['lower_px'].split('|'))>=7
               for o in observations if o['edge']=='stone-ridge' and 20<=int(o['row'])<=23)
    check_banks('lamp112_banks.csv','look112',lookout_banks(by),campus,69,3)
    # From below the first two long treads hide the return. From N084
    # follow the same banks through the seam, reversing the upper edge.
    bend=np.asarray(by['LN138']['rows'])
    vine=np.asarray(by['vine-low']['rows'])[-2:-7:-1]
    verges=dict(rail=bend[1:14,[3,4,2]],drain=bend[1:14,[5,6,2]],
                return_outer=np.vstack((bend[13:,[3,4,2]],vine[:,[5,6,2]])),
                return_inner=np.vstack((bend[13:,[5,6,2]],vine[:,[3,4,2]])))
    check_banks('v07.csv','turn114',verges,campus,65,6)
    check_arcade263(by,campus)
    check_porch327(by,campus)
    check_front402(by,campus)
    check_quay418(by,campus)
    check_inn338(by,campus)
    check_fork355(by,campus)
    check_shutter430(by,campus)
    check_station455(by,campus)
    check_bend460(by,campus)
    check_park433(by,campus)
    check_turn136(by,campus,houses)
    check_apron119(by,campus,houses)
    check_fern178(by,campus)
    check_wall143(by,campus)
    check_switch71(by,campus)
    assert {i for k,i,v,*_ in status if k=='LN136' and v=='가림'}==set(range(2,95))
    assert all(('LN136','N243_h000_p-25',i) in secondary for i in range(100,112))
    assert all(('LN136','N243_h315_p+00',i) in secondary for i in range(100,109))
    check_pot255(by,campus,observations+supplements)
    check_lawn391(by,campus,observations+supplements)
    check_curb391(by,campus)
    check_railgate(by,campus)
    check_cross339(by,campus)
    check_slot144(by,campus)
    assert {(k,i) for k,i,v,n,*_ in status if k.startswith('N462:') and n}=={
        ('N462:sill',2),('N462:wood',2),('N462:wood',3)}
    assert {i for k,i in ids if k=='N455:stairs'}==set(range(3,22))
    assert {i for k,i in ids if k=='N458:tiles'}=={2,3}
    assert {i for k,i,v,n,*_ in status if k=='N455:stairs' and n}==set(range(3,12))
    check_banks('south432.csv','south432',south_banks(by),campus,481,3)
    check_banks('island380.csv','island380',island_banks(by),campus,344,3)
    assert {i for k,i in ids if k=='LN138'}=={*range(2,10),11}
    assert {i for k,i,v,*_ in status if k=='LN138' and v=='가림'}==set(range(14,22))
    assert all(('LN138','N114_h180_p-25',i) in secondary for i in range(2,10))
    check_farm_drain(by,campus)
    check_banks('farm_banks.csv','farm142',farm_banks(by),campus,82,7)
    lookout=by['LN036']
    banks={}
    for side,index in [('wall',3),('fence',5)]:
        seg=[]
        for i,row in enumerate(lookout['rows'][:58]):
            if row[7]:
                seg.append([*row[index:index+2],row[2]+lookout['riser_m'][i]])
            seg.append([*row[index:index+2],row[2]])
        banks[side]=np.array(seg)
    check_banks('lookout_banks.csv','apron36',banks,campus,182,5)
    assert all(('school-stair','N044_h225_p-25',i) in secondary for i in range(24,31))
    assert all(('gate','N044_h000_p-25',i) in secondary for i in (2,4,6,9,15,16,17,18,19,20))
    assert {i for k,i in ids if k=='east-door'}==set(range(1,15))
    for h in (225,270):
        assert all(('east-door',f'N049_h{h}_p-25',i) in secondary for i in range(1,7))
    assert {i for k,v,i in secondary if k=='east-door' and 'h180' in v}==set(range(1,11))-{2}
    assert {i for k,i in ids if k=='w751921465'}==set(range(15,26))
    assert all(('w751921465','N432_h225_p-25',i) in secondary for i in range(15,26))
    # The panorama obscures the middle of certain lips. Never draw a
    # line through the blind spot to combine the two pieces.
    assert len({(o['edge'],o['view'],o['row'],o['upper_px']) for o in supplements})==len(supplements)
    assert all(k in ids for k in [('school-pass',10),('north-right',4),('north-right',5)])
    check_gym(by,campus)
    for i,row in enumerate(by['gate']['rows']):
        if row[7]:assert ('gate',i) in ids
    for k in ('N066_h315_p-25','N066_h000_p-25','N063_h270_p-25','N063_h045_p-25'):
        assert all(('gate',k,i) in secondary for i in range(15,21))
    for key,count in [('north-steps',17),('north-left',7),('gym-steps',6)]:
        assert all((key,i) in ids for i in range(1,count+1))
    for key,view,first,end in [('N271:side','N271_h135_p-25',2,6),
                               ('LN081','N271_h045_p-25',94,99),
                               ('LN127','N271_h270_p-25',73,85),
                               ('garden:hill','N291_h315_p-25',2,15),
                               ('garden:hill','N292_h315_p-25',2,15),
                               ('garden:hill','N288_h315_p+00',17,20),
                               ('garden:door','N288_h090_p-25',2,11),
                               ('garden:door','N291_h315_p-25',2,6),
                               ('garden:door','N292_h315_p-25',2,4),
                               ('LN011:1','N276_h090_p-25',59,61),
                               ('LN011:1','N281_h180_p-25',49,59),
                               ('bank171:steps','N167_h180_p-25',2,8),
                               ('LN134','N171_h000_p-25',4,19),
                               ('LN134','N171_h000_p+00',2,19),
                               ('LN134','N171_h315_p-25',2,9),
                               ('LN134','N167_h000_p-25',5,19),
                               ('LN134','N167_h045_p-25',4,5),
                               ('LN134','N167_h045_p+00',7,19),
                               ('LN134','N167_h090_p-25',4,12),
                               ('LN134','N167_h315_p-25',4,5),
                               ('LN136','N240_h270_p-25',106,112),
                               ('LN136','N249_h045_p-25',111,114),
                               ('LN136','N249_h000_p-25',111,114),
                               ('LN119','N178_h225_p-25',10,22),
                               ('LN119','N231_h000_p-25',92,102),
                               ('N110:door','N107_h090_p-25',2,6),
                               ('N110:door','N107_h090_p+00',2,6),
                               ('N110:door','N110_h090_p-25',2,6),
                               ('LN119','N231_h315_p-25',92,102)]:
        assert all((key,view,i) in secondary for i in range(first,end))
    # Do not infer a toe from the following nose in the foreshortened part.
    for o in observations+supplements:
        if o['edge']=='LN134' and int(o['row']) in (2,15,16,17,18):
            assert not o['lower_px']
    assert any(o['edge']=='LN134' and o['row']=='4' and o['view']=='N167_h000_p-25'
               and len(o['lower_px'].split('|'))==5 for o in observations)
    # In N325 the operator is west of the playable rectangle. Keep the
    # five lower steps available for scale checks, outside the model ledger.
    with Path(__file__).with_name('boundary_steps.csv').open(encoding='utf8') as f:
        clipped=[r for r in csv.DictReader(f) if r['edge']=='LN061']
    assert {int(r['ordinal']) for r in clipped}==set(range(1,6))
    for r in clipped:
        assert (float(r['left_x_fit'])+float(r['right_x_fit']))*.5 < -26
        assert ('fern325',r['view']) in campus
        assert all(len(r[k].split('|'))>=3 for k in ('upper_px','lower_px'))
    assert {i for k,i in ids if k=='LN061'}==set(range(61,70))
    assert all(('LN061','N325_h180_p+00',i) in secondary for i in range(61,70))
    assert all(('bridge-s','N301_h000_p+00',i) in secondary for i in range(29,43))
    for o in observations+supplements:
        key,i=o['edge'],int(o['row'])
        assert (key,i) in ids
        edge=by[key]
        r=nose_rows(edge)
        assert 0<i<len(r) and r[i,7] and o['note'] and o['upper_px'],(key,i)
        delta=np.diff(r[:,2],prepend=r[0,2])
        faces=np.array(edge.get('riser_m',abs(delta)*r[:,7]))
        top=r[:,2]+(delta<0)*faces
        def close(field,value):
            assert abs(float(o[field])-value)<.00051,(key,i,field,value)
        if 'width_fit_m' in o:
            close('width_fit_m',np.linalg.norm(r[i,3:5]-r[i,5:7]))
            close('vertical_fit_m',faces[i])
        if any(o.get(k) for k in ('next_left_m','next_right_m','rise_to_next_m')):
            assert (key,i+1) in ids
            for j,field in ((3,'next_left_m'),(5,'next_right_m')):
                close(field,np.linalg.norm(r[i+1,j:j+2]-r[i,j:j+2]))
            close('rise_to_next_m',abs(top[i+1]-top[i]))
        region={'LN065:front':'path009','LN065:0':'path009','LN106:rise':'turn022','LN041':'pass012','N462:sill':'bend460','N462:wood':'bend460',
                'N255:door':'pot255','N391:east':'lawn391','N391:west':'lawn391',
                'N455:stairs':'station455','N458:tiles':'station455',
                'N430:steps':'shutter430','F345:tile':'fork355','F338:entry':'inn338','N402:tiles':'front402','N402:sill':'front402',
                'N327:steps':'porch327','bridge-s':'arc280','school-pass':'pass','gym-steps':'gym-steps','gate':'gate','N110:door':'school-road',
                'school-stair':'school-stair','court-s':'school-stair',
                'LN062:gate':'gate-lane','LN073:2':'slope131',
                'N097-wall':'strip','LN048':'strip',
                'LN090':'turn85','N085-turn':'turn85',
                'LN114':'field98','LN114-lower':'field98','join18':'field98',
                'LN074-outer':'court67','LN023':'court67',
                'LN036':'apron36','LN120':'apron36',
                'N142':'farm142','LN143':'farm142','LN093':'pier93',
                'LN061':'fern325',
                'side0':'look112','LN138':'turn114','stone-ridge':'ridge38','LN058':'fork58',
                'LN128:rise':'crest3','LN128:court':'crest3',
                'tile31:east':'tile31','tile31:west':'tile31','tile31:door':'tile31','tile31:end':'tile31',
                'LN105':'fan13','roof:down':'fan13','LN140':'fan13','F066:stair':'lookout',
                'F061:yard':'yard61',
                'w680493170-0:0':'sand58','paving-basin':'yard52','paving-offset':'yard52','w680495614-0':'yard52',
                'east-door':'door49','LN004':'mirror36','LN090-high':'garden47','LN057':'fork25','park:exit-east':'park67','park:stone':'park45','park:gate':'park4','LN098':'park4','LN029':'park4','park:rise':'park5',
                'LN117':'cover8','LN145':'pier145','shade-wood':'shade275','w751921465':'platform432','vine-high':'vine65','vine-low':'vine65',
                'R41':'yard-step','R41b':'yard-b',
                'LN039':'grove179','LN059':'mesh59','railpass:n':'bore','railpass:s':'bore',
                'LN017:0':'pass17','LN017:1':'pass17','railpass:yard':'pass17',
                'upper-east':'terrace','LN073:0':'rail-step','LN073:1':'rail-step'}.get(key,'north')
        if key=='LN136' and o['view'] in ('N243_h000_p-25','N243_h315_p+00'):
            region='turn136'
        if key=='LN134':
            region='gate167'
        if key=='LN119' and 10<=i<=21:
            region='fern178'
        if key=='LN119' and i>=105:
            region='drain119'
        camera=campus.get((region,o['view']))
        if camera:
            eye=camera[:3]
            bearing,pitch=camera[3:5]
        else:
            eye,bearing,pitch,tolerance=poses[o['view']]
        for name,z in [('upper_px',top[i]),('lower_px',top[i]-faces[i])]:
            if not o[name]:continue
            p=np.array([list(map(float,v.split())) for v in o[name].split('|')])
            assert (name!='upper_px' or len(p)>=3) and p.shape[1]==2 and np.all((p>=0)&(p<640))
            if camera:
                front=list(r[i,3:7].reshape(2,2))
                front[1:1]=edge.get('paved_strip',{}).get('nose_cuts',{}).get(str(i),[])
                if 'nose_cuts' in edge:
                    front=lip_points(edge,i)
                if key=='park:gate':
                    front.insert(1,edge['elbows'][i])
                if key=='north-left' and i<=5 and o['view'].startswith('N111'):
                    arm=by['north-right']
                    front.extend([arm['elbows'][i],arm['rows'][i][5:7]])
                if key=='north-right':
                    front.insert(0,edge['rows'][i][3:5])
                xyz=np.c_[front,np.full(len(front),z)]
                if region=='drain119' and i==113 and name=='lower_px':
                    xyz[:,2]=edge['side_heights'][i]
                if key=='F345:tile':
                    xyz[:,2]=edge['side_heights'][i if name=='upper_px' else i-1]
                if key=='side0' and i==2 and name=='lower_px':
                    xyz[:,2]=edge['side_heights'][i-1]
                if key=='LN105':
                    # The groove is a ramp. Project only the visible stone
                    # fronts, never an imaginary riser across that gap.
                    a,b=np.radians([bearing,pitch])
                    depth=(xyz-eye)@[np.sin(a)*np.cos(b),np.cos(a)*np.cos(b),np.sin(b)]
                    pair=[visible_line(xyz[j:j+2],eye,bearing,pitch,camera[5])
                          for j in range(0,len(xyz),2) if max(depth[j:j+2])>.05]
                    err=np.min([sh.distance(sh.points(p),sh.LineString(v)) for v in pair],axis=0)
                    limit=10
                    if o in supplements and i in (5,9) and o['view']=='N013_h225_p-25':
                        limit=16
                    if o in supplements and i==9 and o['view']=='N027_h315_p-25':
                        assert '대응 보류' in o['note']
                        limit=26
                    assert np.median(err)<10 and max(err)<limit,(key,i,name,o['view'],err)
                    continue
                projected=visible_line(xyz,eye,bearing,pitch,camera[5])
                if o['view'].startswith('V'):
                    # Same panorama, 40-degree field. Compare in native pixels.
                    projected=320+(projected-320)/np.tan(np.radians(20))
                err=sh.distance(sh.points(p),sh.LineString(projected))
                limit=14 if key=='school-pass' else 11
                if region=='path009':limit=6 if i==2 else 2
                if region=='turn022':
                    limit=8 if o in observations else (13 if o['view']=='N022_h180_p-25' else 7)
                if region=='pass012':
                    limit=3 if o in observations else (12 if o['view']=='N012_h180_p-25' and i==64 else 8)
                if key=='bridge-s':limit=6
                if key=='N327:steps':limit=4 if o in observations else 6
                if key=='N402:tiles':limit=3 if o in observations else 6
                if region=='bend460':limit=2 if o in observations else 4
                if region=='fern178':limit=3
                if region=='gate167':limit=7
                if region=='turn136':limit=6
                if region=='drain119':limit=8 if 'h135' in o['view'] else 5
                if region=='pot255':limit=4 if o in observations else 5
                if region=='lawn391':limit=3 if o in observations else 7
                if region=='station455':limit=4 if o in observations else 8
                if key=='N430:steps':limit=3 if o in observations else 5
                if key=='F338:entry':limit=4 if o in observations else 6
                if key=='N402:sill':limit=7 if o in observations else 9
                if region=='door49' and o in observations:
                    limit=8 if '225' in o['view'] else 9
                    assert np.median(err)<4,(key,i,name,err)
                if region=='sand58':limit=4
                if key=='F066:stair':limit=5
                if key=='F061:yard':limit=2
                if key=='LN140':limit=2 if o in observations else 9
                if key=='roof:down':limit=4 if o in observations else 7
                if region=='yard52':
                    limit=9
                    assert np.median(err)<4,(key,i,name,err)
                if region=='crest3':limit=6
                if region=='park5':limit=7
                if region=='fork25':limit=6
                if region=='garden47':limit=5
                if region=='park67':limit=2
                if region=='park45':limit=4 if o in observations else 6
                if region=='park4':limit=10 if key=='park:gate' else 6
                if region=='pier145':
                    limit=6 if o in observations else 7
                if region=='shade275':
                    limit=6 if o in observations else (16 if o['view'].startswith('N278') else 10)
                if region=='vine65':
                    limit=16 if key=='vine-low' and i==9 else 10
                if key=='w751921465':
                    limit=3
                if key=='LN093':
                    limit=3 if o in observations else (15 if o['view'].startswith('F326') else 12)
                if key=='LN061':
                    limit=5 if o in observations else 7
                if key=='LN058':
                    limit=11 if o in observations else 16
                if key=='stone-ridge':
                    limit=12 if o in observations else 19
                if key=='side0':
                    limit=16 if i==2 and o['view']=='N112_h225_p-25' else 8
                if key=='N142':
                    limit=11 if o in observations else 16
                if key=='LN143':
                    limit=6
                if region=='apron36':
                    limit=15 if key=='LN036' else 13
                if key=='gym-steps':
                    limit=17 if o['view'].startswith('N069') else 5
                if key in ('school-stair','court-s'):
                    limit=9 if key=='school-stair' else 8
                if key in ('LN073:0','LN073:1'):
                    limit=7 if key=='LN073:0' else 6
                if region=='pass17':
                    limit=7 if o in observations else (20 if i==2 else 13)
                if region=='turn85':
                    limit=(7 if name=='upper_px' else 9) if o in observations else 13
                if region in ('field98','court67'):
                    primary,aux={'LN114':(7,20),'LN114-lower':(17,14),
                                 'join18':(7,16),'LN074-outer':(10,21),
                                 'LN023':(12,22)}[key]
                    limit=primary if o in observations else aux
                if key in ('R41','R41b'):
                    limit=6 if o in observations else (9 if key=='R41b' else 13)
                if region=='grove179':limit=9
                if region=='mesh59':
                    limit=7 if o in observations else 16
                if region=='bore':
                    limit=(7 if name=='upper_px' else 13) if o in observations else 15
                    if '대응 보류' in o['note']:
                        assert o in supplements and o['view'] in (
                            'N121_h270_p-25','N124_h045_p-25','N124_h315_p-25')
                        limit=33
                if key in ('N097-wall','LN048'):
                    # N094 has three conflicting sets beside the rail and wall.
                    limit=20 if '16px' in o['note'] else 16
                    if o in observations:
                        limit=6 if name=='upper_px' else 14
                if key=='upper-east':
                    limit=13 if i==6 else 10
                if key=='LN073:2':
                    limit=13 if i>=10 else 4
                if key=='LN062:gate':
                    limit=7
                if key=='N110:door':
                    limit=6 if 'h045' in o['view'] else 19
                    assert np.median(err)<6,(key,i,name,err)
                if key=='gate':
                    limit=17 if i<9 else 13
                    if i>=15 and o['view'].startswith(('N064','N066')):
                        limit=6
                        assert np.median(err)<3,(key,i,o['view'],name,err)
                assert max(err)<limit,(key,i,o['view'],name,err)
                if (key=='north-steps' and name=='upper_px') or o['view'].startswith('N129'):
                    assert np.median(err)<4.5,(key,i,o['view'],name,err)
                continue
            roll={'N271_h045_p-25':1.93244,'N271_h090_p-25':.77107,'N271_h135_p-25':-.82685,
                  'N271_h315_p-25':.85092,'N271_h270_p-25':-.79379,
                  'N288_h315_p+00':.32495,'N288_h045_p-25':.14898,'N288_h090_p-25':-.14752,
                  'N291_h315_p-25':-1.42254,'N292_h315_p-25':.02935,'N288_h315_p-25':.35893,
                  'N281_h180_p-25':2.0547,'N240_h270_p-25':-1.97014, 'N249_h045_p-25':3.15552,
                  'N249_h000_p-25':.37367}.get(o['view'],0)
            if edge.get('nose_cuts',{}).get(str(i)):
                trace=lip_points(edge,i)
                heights=np.full(len(trace),z)
                if name=='lower_px' and delta[i]<0 and 'side_heights' in edge:
                    a,b=edge['side_heights'][i]
                    span=np.subtract(trace[-1],trace[0])
                    heights=a+(b-a)*((np.array(trace)-trace[0])@span)/(span@span)
                u,v=photo_pixels(np.c_[trace,heights],eye,bearing,pitch,roll=roll).T
                if key=='LN011:1':
                    # The apron is almost parallel to the N276 h090
                    # sightline. Compare finite segments, including ends.
                    errors=sh.distance(sh.points(p),sh.LineString(np.c_[u,v]))
                    if i==60 and name=='lower_px' and o['view'].startswith('N276'):
                        # Diagonal repair seam and occluded west toe.
                        # Do not fit this line as a second riser.
                        assert max(errors)<18
                    else:
                        assert np.median(errors)<7 and max(errors)<tolerance,(key,i,name,errors)
                    continue
                if u[-1]<u[0]:u,v=u[::-1],v[::-1]
                assert min(np.diff(u))>0
                error=p[:,1]-np.interp(p[:,0],u,v)
                assert max(abs(error))<tolerance,(key,i,name,error)
                continue
            ends=[z,z]
            if name=='lower_px' and delta[i]<0 and 'side_heights' in edge:
                ends=edge['side_heights'][i]
            lines=photo_pixels(np.c_[r[i,3:7].reshape(2,2),ends],eye,bearing,pitch,roll=roll)
            if key in ('garden:hill','garden:door','LN127','LN081','N271:side'):
                err=sh.distance(sh.points(p),sh.LineString(lines))
                assert max(err)<tolerance and np.median(err)<5,(key,i,o['view'],name,err)
                continue
            (a,b),(c,d)=lines
            if key in ('N216-west','N216-east','N202-door') or o['view'].startswith(('N240_', 'N249_')):
                # The low lips cross the frame nearly vertically in h000.
                error=((p[:,1]-b)*(c-a)-(p[:,0]-a)*(d-b))/np.hypot(c-a,d-b)
                limit=min(tolerance,4) if name=='upper_px' and key!='LN136' else tolerance
                assert max(abs(error))<limit,(key,i,name,error)
                continue
            error=p[:,1]-(b+(p[:,0]-a)*(d-b)/(c-a))
            assert max(abs(error))<tolerance,(key,i,name,error)


def check_gym(by,campus):
    import csv
    from photo_return import errors
    lane,steps=by['gym'],by['gym-steps']
    assert lane['rows'][0]==by['north-ramp']['rows'][-1]
    assert lane['rows'][-1]==steps['rows'][0]
    bank=np.array(lane['rows'])
    a,b=bank[:,3:5],bank[:,5:7]
    mid=a+np.array(lane['bank_cuts'])*(b-a)
    assert np.all((np.linalg.norm(mid-b,axis=1)>1.31)&(np.linalg.norm(mid-b,axis=1)<1.44))
    front=np.array(steps['rows'][1:7])
    assert np.max(abs(np.linalg.norm(front[:,3:5]-front[:,5:7],axis=1)-1.42))<.02
    assert front[-1,2]==24.14 and steps['rows'][0][2]==23.2
    # Sample the same XYZ segments at short intervals so the near
    # clip doesn't hide an entire two-metre length of the road.
    curves=[]
    for edge in (a,mid,b):
        xyz=np.c_[edge,bank[:,2]]
        curves.append(np.concatenate([np.linspace(p,q,32,endpoint=False)
                                      for p,q in zip(xyz,xyz[1:])]+[xyz[-1:]]))
    with Path(__file__).with_name('gym_banks.csv').open(encoding='utf8') as f:
        samples=list(csv.DictReader(f))
    checks=[]
    count=0
    assert len({o['view'] for o in samples})==len(samples)==15
    for o in samples:
        pixels=np.array([[list(map(float,v.split())) for v in o[k].split('|')]
                         for k in ('north_px','seam_px','south_px')])
        assert np.all((pixels>=0)&(pixels<640)) and np.all(np.ptp(pixels[:,:,1],axis=0)==0)
        count+=pixels.shape[0]*pixels.shape[1]
        if o['view']=='N069_h225_p-25':continue  # Stairs occlude the near section.
        marks=np.c_[pixels[0,:,1],pixels[:,:,0].T]
        delta=errors(curves,np.array(campus['gym',o['view']]),marks,photo_pixels)
        checks.extend(abs(delta[np.isfinite(delta)]))
    assert len(checks)>215 and max(checks)<15 and np.median(checks)<3
    print('gym banks matched / partial or outside / median px',
          len(checks),count-len(checks),round(float(np.median(checks)),2))


def trace_segments(by,path):
    # The cut inside a shared apron is a guide. Include the actual
    # rim between the two arms, never a line across an open side.
    previous=None
    for key in path.split('|'):
        edge=by[key.lstrip('-')]
        sign=-1 if key.startswith('-') else 1
        a,b=edge['nodes'][::sign]
        if previous is not None:
            assert end==a
        end=b
        r=np.asarray(edge['rows'],float)
        delta=np.diff(r[:,2],prepend=r[0,2])
        toe=r[:,2]-np.sign(delta)*np.asarray(edge.get('riser_m',abs(delta)*r[:,7]))
        cut=slice(int(edge.get('shared_start',False)),len(r)-int(edge.get('shared_end',False)))
        current=[]
        for side,j in enumerate([3,5][::sign]):
            points=np.repeat(r[:,[j,j+1,2]][cut],2,axis=0)
            points[::2,2]=toe[cut]
            points=points[::sign]
            current.append(points[-1])
            if previous is not None:
                yield from trace_rim(by,a,side,previous[side],points[0])
            yield side,points
        previous=current


def trace_rim(by,node,side,start,finish):
    if np.allclose(start,finish):return
    for e in by.values():
        if 'junction' in e and node==e['nodes'][0]:
            ring=np.array([pt+[e['rows'][0][2]] for pt in e['junction']])
            closed=set(range(len(ring)))-set(e['open_sides'])
        elif 'paving' in e and node in e['nodes']:
            ring=np.asarray(e['paving'])
            closed=set(e['paving_sides'])
        else:continue
        idx=[]
        for point in [start,finish]:
            matches=np.flatnonzero(np.linalg.norm(ring-point,axis=1)<.002)
            if not len(matches):break
            idx.append(int(matches[0]))
        if len(idx)!=2:continue
        # Direction of the rim depends on its winding, not the order
        # of the road IDs. Left bank follows a clockwise outline.
        step=(1 if side==0 else -1)*(-1 if sh.is_ccw(sh.LinearRing(ring[:,:2])) else 1)
        i,j=idx
        while i!=j:
            k=(i+step)%len(ring)
            if (i if step==1 else k) in closed:yield side,ring[[i,k]]
            i=k
        return


def check_sheet_seams(by):
    import csv
    with Path(__file__).with_name('photo_edges.csv').open(encoding='utf8') as f:
        poses={r['view']:r for r in csv.DictReader(f)}
    with Path(__file__).with_name('photo_seams.csv').open(encoding='utf8') as f:
        observations=list(csv.DictReader(f))
    errors=[]
    for t in observations:
        e=by[t['edge']]
        cuts=np.array(e['bank_cuts'])
        assert np.all((cuts>0)&(cuts<1)) and np.all(cuts[:,1]-cuts[:,0]>.28)
        assert not any(r[7] for r in e['rows'][:len(cuts)])
        pose=poses[t['view']]
        x,y,z,yaw,pitch=[float(pose[a]) for a in ('eye_x','eye_y','eye_z','bearing','pitch')]
        r=np.array(e['rows'][:len(cuts)])
        fraction=cuts[:,('left','right').index(t['bank'])]
        xy=r[:,3:5]+fraction[:,None]*(r[:,5:7]-r[:,3:5])
        ahead=(xy-[x,y])@[np.sin(np.radians(yaw)),np.cos(np.radians(yaw))]
        line=sh.LineString(photo_pixels(np.c_[xy,r[:,2]][ahead>.05],
                                        [x,y,z],yaw,pitch,roll=ROAD_ROLL.get(t['view'],0)))
        pixels=np.array([list(map(float,v.split())) for v in t['pixels'].split('|')])
        assert len(pixels)>=3 and np.all((pixels>=0)&(pixels<640)) and t['note']
        err=sh.distance(sh.points(pixels),line)
        errors.append(np.median(err))
        assert max(err)<20 and np.median(err)<9,(t["view"],err)
    print('N281–288 drain traces / median px',len(errors),round(np.median(errors),2))
    # Same four corners in both directions. An ordinary line-distance
    # test alone can slide the patch to a different station on the strip.
    e=by['road33']
    r=np.asarray(e['rows'][:len(e['bank_cuts'])])
    assert len(r)+1==len(e['rows']) and e['shared_end']
    f=np.asarray(e['bank_cuts'])[:,1:2]
    seam=r[:,3:5]+f*(r[:,5:7]-r[:,3:5])
    near=(r[:,0]>84.49)&(r[:,0]<85.13)
    notch=np.c_[seam[near],r[near,2]]
    assert len(notch)==4 and np.max(ramp_grades(r[35:]))<.12
    for view,px in (('N294_h045_p-25',[[439,405],[465,405],[465,383],[433,383]]),
                    ('N287_h270_p-25',[[374,375],[341,367],[328,396],[356,407]])):
        t=poses[view]
        eye=[float(t[k]) for k in ('eye_x','eye_y','eye_z')]
        uv=photo_pixels(notch,eye,float(t['bearing']),float(t['pitch']),roll=ROAD_ROLL[view])
        assert max(np.linalg.norm(uv-px,axis=1))<11,(view,uv)


def check_candidates(by):
    """These are short visible traces, not independently measured risers."""
    import csv
    seen=set()
    with Path(__file__).with_name('photo_candidates.csv').open(encoding='utf8') as f:
        for obs in csv.DictReader(f):
            key=(obs['edge'],obs['view'],int(obs['trace']))
            assert key not in seen and key[0] in by and obs['note']
            seen.add(key)
            assert obs['classification'] in ('possible_nose','uncertain','joint','shadow')
            assert bool(obs['other_view'])==bool(obs['other_px'])
            for col in ('px','other_px'):
                if col=='other_px' and not obs[col]:continue
                pixels=np.array([list(map(float,v.split())) for v in obs[col].split('|')])
                assert len(pixels)>=2 and pixels.shape[1]==2 and np.all((pixels>=0)&(pixels<640))
            if key[0]=='vine-low':
                assert key[1]=='N084_h000_p-25' and key[2] in (4,5)
                assert not obs['plane_span_m'] and obs['other_view']=='N065_h045_p-25'
            elif key[0] in ('LN039','LN138'):
                # Only a thin strip of the distant second flight. The
                # tread plane cannot be identified between adjacent lips.
                assert not obs['plane_span_m'] and obs['other_px']
            else:
                assert float(obs['plane_span_m'])>0
    assert {i for e,_,i in seen if e=='LN039'}==set(range(1,10))
    assert {i for e,_,i in seen if e=='LN138'}=={10}
    assert {i for e,_,i in seen if e=='LN011:ridge'}==set(range(1,12))
    print('candidate traces, excluded from observed step count',len(seen))


# Panorama leveling from repeated corners in the N281–N300 pair fits.
ROAD_ROLL={'N281_h000_p-25':-2.0471,'N281_h180_p-25':2.0547,
           'N299_h180_p-25':1.1844,'N299_h000_p-25':-1.1804,'N300_h135_p-25':2.6846,
           'N300_h315_p-25':-2.575,'N294_h270_p-25':.21546,'N294_h225_p-25':-.07245,
           'N294_h045_p-25':.07205,'N294_h090_p-25':-.21446,'N287_h270_p-25':.4444,
           'N287_h090_p-25':-.43954,'N287_h135_p-25':-.83813,
           'N288_h270_p-25':.1483,'N288_h315_p-25':.35893}


def check_photo_edges(by):
    """Distances to the projected banks, in the order the camera sees them."""
    import csv
    with Path(__file__).with_name('photo_edges.csv').open(encoding='utf8') as f:
        observations=list(csv.DictReader(f))
    assert len({(o['path'],o['view']) for o in observations})==len(observations)
    open_views={}
    with Path(__file__).with_name('photo_differences.csv').open(encoding='utf8') as f:
        for o in csv.DictReader(f):
            assert o['reason'] and o['view'] not in open_views
            open_views[o['view']]=o
    unresolved=set()
    residuals=[]
    for o in observations:
        eye=np.array([float(o['eye_'+k]) for k in 'xyz'])
        yaw,pitch=float(o['bearing']),float(o['pitch'])
        axis=[np.sin(np.radians(yaw)),np.cos(np.radians(yaw))]
        banks=[[],[]]
        for side,points in trace_segments(by,o['path']):
            # Clip crossing segments, otherwise a long foreground
            # stretch vanishes when its near end is behind the eye.
            dist=(points[:,:2]-eye[:2])@axis
            for k in np.flatnonzero(np.maximum(dist[:-1],dist[1:])>.1):
                line=points[k:k+2].copy()
                if np.array_equal(*line):continue
                for m in (0,1):
                    if dist[k+m]<.1:
                        t=(.1-dist[k])/(dist[k+1]-dist[k])
                        line[m]=line[0]+t*(line[1]-line[0])
                banks[side].append(sh.LineString(photo_pixels(line,eye,yaw,pitch,roll=ROAD_ROLL.get(o["view"],0))))
        if o['view'] in ('N276_h045_p-25','N276_h090_p-25'):
            # At the open stair the asphalt ends at the exposed toe,
            # not at a straight segment spanning the junction mouth.
            edge=by['LN011:1']
            xy=np.asarray(lip_points(edge,len(edge['rows'])-2))
            a,b=edge['side_heights'][-2]
            axis=xy[-1]-xy[0]
            z=a+(b-a)*((xy-xy[0])@axis)/(axis@axis)
            banks[1].append(sh.LineString(photo_pixels(np.c_[xy,z],eye,yaw,pitch)))
        assert o['note']
        for lines,field in zip(banks,('left_px','right_px')):
            pixels=np.array([list(map(float,v.split())) for v in o[field].split('|')])
            assert len(pixels)>=2 and pixels.shape[1]==2 and np.all((pixels>=0)&(pixels<640))
            distances=sh.distance(sh.points(pixels),sh.MultiLineString(lines))
            median=np.median(distances)
            # The return from the bicycle passes behind a coping stone.
            limit=30 if o['view'] in ('N224_h180_p-25','N225_h180_p-25') else 15
            if median<limit and max(distances)<46:
                residuals.append(median)
                continue
            # Every mismatch is recorded by side. Moving a landmark
            # (including improvement) requires another review of that side.
            record=open_views.get(o['view'])
            assert record and record[field],(o['view'],field,distances)
            assert np.allclose([median,max(distances)],list(map(float,record[field].split())),atol=.051)
            unresolved.add((o['view'],field))
    assert unresolved=={(k,f) for k,v in open_views.items() for f in ('left_px','right_px') if v[f]}
    print('unresolved photo banks',len(unresolved),'in',len(open_views),'views')
    print('road edge traces',len(residuals),'median and worst trace px',
          np.round([np.median(residuals),max(residuals)],2))


def check_slope(by):
    import csv
    with Path(__file__).with_name('slope_views.csv').open(encoding='utf8') as f:
        observations=list(csv.DictReader(f))
    errors=[]
    for o in observations:
        edge=by[o['edge']]
        r=np.array(edge['rows'][1:-1])
        cuts=np.array(edge['bank_cuts'][1:-1])
        assert cuts.shape==(len(r),2) and np.all((cuts>0)&(cuts<1))
        width=np.linalg.norm(r[:,3:5]-r[:,5:7],axis=1)*(cuts[:,1]-cuts[:,0])
        assert width.min()>.68
        eye=np.array([float(o['eye_'+k]) for k in 'xyz'])
        yaw,pitch,roll=np.array([o[k] for k in ('bearing','pitch','roll')],float)
        axis=np.array([np.sin(np.radians(yaw)),np.cos(np.radians(yaw))])
        visible=(r[:,:2]-eye[:2])@axis>.48
        seams=np.c_[np.zeros(len(r)),cuts,np.ones(len(r))]
        if float(o['fall'])<0:seams=seams[:,::-1]
        for j,field in enumerate(('outer_left_px','inner_left_px','inner_right_px','outer_right_px')):
            pixels=np.array([list(map(float,v.split())) for v in o[field].split('|')])
            assert np.all((pixels>=0)&(pixels<640))
            pixels=pixels[pixels[:,1]>=int(o['fit_from_y'])]
            xy=r[:,3:5]+(r[:,5:7]-r[:,3:5])*seams[:,j,None]
            points=np.c_[xy,r[:,2]][visible]
            line=sh.LineString(photo_pixels(points,eye,yaw,pitch,roll=roll))
            err=sh.distance(sh.points(pixels),line)
            errors.append(np.median(err))
            assert len(pixels)>=3 and max(err)<20 and np.median(err)<9,(o['view'],field,err)
    assert len(errors)==28
    print('N243–228 outer and inner banks / median trace error px',len(errors),round(np.median(errors),2))


def check_bank_views(by):
    """Reproject each visible paving seam and both outer drain edges."""
    import csv
    with Path(__file__).with_name('photo_banks.csv').open(encoding='utf8') as f:
        observations=list(csv.DictReader(f))
    errors=[]
    for o in observations:
        edge=by[o['edge']]
        r=np.array(edge['rows'][1:-1])
        frac=np.array(edge['bank_cuts'][1:-1])
        assert frac.shape==(len(r),4) and frac.min()>0 and frac.max()<1
        assert np.min(np.diff(frac,axis=1))>.04
        assert float(o['start_m'])<float(o['end_m'])
        eye=np.array([float(o['eye_'+k]) for k in 'xyz'])
        yaw=float(o['view'][6:9])+float(o['bearing_adjust_deg'])
        axis=[np.sin(np.radians(yaw)),np.cos(np.radians(yaw))]
        for j,field in enumerate(('drain_left_px','left_px','right_px','drain_right_px')):
            pixels=np.array([list(map(float,v.split())) for v in o[field].split('|')])
            assert np.all((pixels>=0)&(pixels<640))
            # Stitch artefacts split N310 near y330. Keep the two close
            # traces in the log but do not pull the east bank towards them.
            if o['view']=='N310_h000_p-25' and j>=2 and pixels[0,1]>=330:
                continue
            xy=r[:,3:5]+(r[:,5:7]-r[:,3:5])*frac[:,j,None]
            visible=(xy-eye[:2])@axis>.1
            u,v=photo_pixels(np.c_[xy[visible],r[visible,2]],eye,yaw).T
            order=np.argsort(v)
            projected=np.interp(pixels[:,1],v[order],u[order],left=np.nan,right=np.nan)
            err=np.nanmedian(abs(pixels[:,0]-projected))
            assert np.isfinite(err)
            errors.append(err)
    print('bank traces',len(errors),'median and worst trace px',np.round([np.median(errors),max(errors)],2))
    assert np.median(errors)<5 and max(errors)<23


def check_drain_views(lower, faces, sides):
    """N231 h000/h045 share a pose. N236 h270 sees the opposite approach."""
    tops=lower[:,2]+faces
    for side,eye,heading,pitch,marks in [
        (5,(146.148,103.891,25.702),5.656,-25,
         [(263,323),(292,382),(329,463),(382,575)]),
        # N231 h135 puts the terminal corner beyond the dark spot at
        # h045 (521,472). The h090 view provides a third bearing.
        (3,(146.148,103.891,25.702),50.656,-25,
         [(229,260),(267,290),(306,315),(347,345),(383,369),
          (422,399),(459,426),(495,445),(562,488)]),
        (5,(149.203,102.285,25.266),275.65,0,
         [(547,330),(536,348),(522,365),(510,384),(498,405),
          (482,430),(472,454),(457,488),(441,523)])]:
        points=np.column_stack((lower[:,side:side+2],tops))[:len(marks)]
        error=abs(photo_pixels(points,eye,heading,pitch)-marks)
        assert error.mean()<3.5 and error.max()<14,(heading,error)


    # The first edge begins near x=270. Use x=279 there and x=269
    # below it. Check both signs of the contrast against neighbouring
    # columns. Row 113 meets a sloped toe, not a horizontal floor.
    eye=(149.203,102.285,25.266)
    sample=np.array([279]+[269]*8)
    for z,observations in [(tops,[331,344,360,380,404,433,466,509,578]),
                           (sides,[341,353,371,391,416,445,482,527,601])]:
        a,b=[photo_pixels(np.c_[lower[:,i:i+2],z if z.ndim==1 else z[:,j]],eye,320.65,0)
             for j,i in ((1,5),(0,3))]
        assert (a[:,0]<sample).all() and (b[:,0]>sample).all()
        y=a[:,1]+(b[:,1]-a[:,1])*(sample-a[:,0])/(b[:,0]-a[:,0])
        err=abs(y-observations)
        assert max(err)<2.5,err


def ramp_grades(rows,side_heights=None):
    """Steepest grade of the two rendered triangles per plain road panel."""
    cuts=np.asarray(rows)
    a,b=cuts[:-1,3:5],cuts[:-1,5:7]
    c,d=cuts[1:,5:7],cuts[1:,3:5]
    if side_heights is None:
        left=right=cuts[:,2]
    else:
        left,right=np.asarray(side_heights).T
    def grade(p,q,r,cross,rise):
        plane=np.stack((q-p,r-p),axis=1)
        rhs=np.column_stack((cross,rise))
        return np.linalg.norm(np.linalg.solve(plane,rhs[...,None])[:,:,0],axis=1)
    diagonal=right[1:]-left[:-1]
    return np.maximum(grade(a,b,c,(right-left)[:-1],diagonal),
                      grade(c,d,a,(left-right)[1:],-diagonal))


def check_strip_faces(edge):
    """Reconstruct both triangles of each side ramp in roads.gd order."""
    strip=edge['paved_strip']
    cuts=np.array(edge['rows'][strip['first']-1:strip['last']+1])
    if strip.get('continuous_right'):
        assert strip['side']=='left'
        tips=nose_rows(edge)[strip['first']-1:strip['last']+1,[5,6,2]]
        edge_r=cuts[:,[5,6,2]]
        # The concrete ends in two single triangles at zero width.
        # The stone faces must meet, but never cover, the concrete.
        for a,b,c,d in zip(tips,edge_r,edge_r[1:],tips[1:]):
            for p,q,t in [(a,b,c),(c,d,a)]:
                if np.array_equal(p,q):continue
                vectors=np.stack([q-p,t-p])
                assert np.linalg.det(vectors[:,:2])>0
                assert np.linalg.norm(np.linalg.solve(vectors[:,:2],vectors[:,2]))<1
    ratio=np.asarray(strip.get('fractions',[strip.get('fraction')]*len(cuts)))[:,None]
    for side,i,j in [('left',3,5),('right',5,3)]:
        if strip['side'] not in (side,'both'):
            continue
        ramp=cuts.copy()
        if 'raised_m' in strip:
            dz=np.asarray(strip['raised_m'])
            assert len(dz)==len(cuts) and 0<dz[0]<=.30 and dz[-1]==0
            assert side=='left' and not np.any(cuts[:,7]) and np.all((dz>=0)&(dz<=.30))
            ramp[:,2]+=dz
        outer=cuts[:,i:i+2]
        ramp[:,j:j+2]=outer+ratio*(cuts[:,j:j+2]-outer)
        left,right=ramp[:,3:5],ramp[:,5:7]
        cross=right-left
        for span,run in [(cross[:-1],np.diff(right,axis=0)),(cross[1:],np.diff(left,axis=0))]:
            area=span[:,0]*run[:,1]-span[:,1]*run[:,0]
            assert np.all(area>0),(edge['id'],side,'fold',area.argmin())
        grades=ramp_grades(ramp)
        assert max(grades)<1,(edge['id'],side,grades.argmax(),max(grades))
        if edge['id']=='school-stair':
            # Check the long tread near the rail bend separately from
            # the steeper upper run seen from N044.
            assert len(grades)==30 and grades[21]<.38 and max(grades)<.70
            assert min(grades[22:])>.50
            width=np.linalg.norm(nose_rows(edge)[2:-1,3:5]-cuts[1:,5:7],axis=1)
            assert 4.4<width[0]<4.6 and 3.38<width[-1]<3.45


def check_boulevard(by):
    keys={'osm_62102346.0:12','osm_62102346.0:15'}
    panels=[sh.Polygon(np.array(by[k]['paving'])[:,:2]) for k in keys]
    routes=[]
    for e in by.values():
        if 'DEM1 approach and kerbs' not in e['source'] and e['id'] not in (
                'osm_890077582.0:5','osm_890077584.0','osm_890077596.0:4'):continue
        assert not e['steps'] and e['estimated']
        routes.append(e)
        if 'on_paving' in e:
            assert e['on_paving'] in keys
            continue
        pieces=bands(e)
        if e.get('shared_start'):pieces=pieces[1:]
        if e.get('shared_end'):pieces=pieces[:-1]
        panels.extend(pieces)
    floor=sh.union_all(panels)
    assert len(routes)==29 and floor.geom_type=='Polygon' and not floor.interiors
    assert abs(sum(sh.area(panels))-floor.area)<1e-6
    floor=floor.buffer(.002)
    for e in routes:
        # Clip the routing guides on the two separate quay junctions too.
        skip=int(e['id'] in ('osm_62102346.0:10','osm_308674483.0:2','osm_890077579.0:2','osm_890077582.0:5','osm_890077596.0:4'))
        assert floor.covers(sh.union_all(bands(e)[skip:-1 if e['id'] in ('osm_123166874.0','osm_485587686.0:0','osm_890077584.0') else None])),e['id']


def check_arcade_forks(by):
    panels=[]
    for e in by.values():
        if 'arcade fork' not in e['source'] and e['id']!='slot796:cap':continue
        r=bands(e)
        if 'junction' in e and e['id']!='osm_123167178.0:4':
            panels.append(sh.Polygon(e['junction']))
        panels.extend(r[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    floor=sh.union_all(panels)
    assert floor.geom_type=='Polygon' and not floor.interiors
    assert abs(sum(sh.area(panels))-floor.area)<1e-6
    for key in ('osm_123166874.0','osm_123166543.0'):
        axis=np.array(by[key]['rows'])[1:-1,:2]
        v=np.diff(axis,axis=0)
        turns=np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))
        assert np.max(np.abs(turns))<np.radians(15)


def check_diagonal_228(by):
    parts=[]
    routes=[e for e in by.values() if '228 kerbs' in e['source']]
    for e in routes:
        if 'paving' in e:parts.append(sh.Polygon(np.array(e['paving'])[:,:2]))
        if 'on_paving' not in e:
            parts.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    floor=sh.union_all(parts)
    assert len(routes)==8 and floor.geom_type=='Polygon' and not floor.interiors
    assert abs(sum(sh.area(parts))-floor.area)<1e-6
    # The banks step to the same side. Joining the ends of the
    # vector tiles instead of opposing banks gave a false 7.64 m cut.
    main=np.asarray(by['osm_485587686.0:0']['rows'][1:-1])
    assert not main[:,8].any()
    across=main[:,3:5]-main[:,5:7]
    widths=np.linalg.norm(across,axis=1)
    assert 3.7<min(widths)<3.8 and 5.4<max(widths)<5.6
    assert max(abs(across.sum(axis=1))/np.sqrt(2))<.2
    path=np.diff(main[:,:2],axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(path[:,1],path[:,0])))))<np.radians(6)
    assert min(main[(main[:,0]>849)&(main[:,0]<854),2])<2.37
    link=np.asarray(by['osm_485587686.0:2']['rows'][1:-1])
    outlet=np.asarray(by['osm_485587686.0:3']['rows'][1:])
    assert not link[:,8].any() and not outlet[1:,8].any()
    # Only the junction and the survey boundary cut the road obliquely.
    assert link[0,3:7].tolist()==[877.956,368.614,880.817,366.188]
    assert outlet[0,3:7].tolist()==[891.622,382.747,896.801,382.8]
    for strip in (link[1:],outlet[1:-1]):
        assert max(abs((strip[:,3:5]-strip[:,5:7]).sum(axis=1)))<.05
    assert outlet[-1,0]==outlet[-1,3]==outlet[-1,5]==930
    assert abs(np.diff(outlet[-2:,:2],axis=0)@[1,-1]).item()<.1
    lane=by['gsi_rdcl_228.0']['rows']
    v=np.diff(np.asarray(lane)[1:,:2],axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(12)
    assert all(not row[8] for row in lane[1:])
    assert lane[-1][3:7]==[857.182,410.504,857.42,411.365]
    assert all(a[0]>b[0] and a[1]<b[1] for a,b in zip(lane,lane[1:]))
    assert by['gsi_rdcl_241.0:1']['rows'][-1][:7]==by['gsi_rdcl_141.0']['rows'][0][:7]
    floor=floor.buffer(.002)
    for e in routes:
        start=int(e['id']=='osm_485587686.0:0')
        p=sh.union_all(bands(e)[start:])
        assert floor.covers(p),e['id']


def check_hairpin(by):
    parts=[]
    routes=[e for e in by.values() if 'hairpin 29' in e['source'] or 'ridge loop' in e['source'] or e['id'] in ('osm_234829112.0:2','gsi_rdcl_115.0')]
    for e in routes:
        if 'junction' in e:parts.append(sh.Polygon(e['junction']))
        if 'paving' in e:parts.append(sh.Polygon(np.array(e['paving'])[:,:2]))
        if 'on_paving' not in e:
            parts.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    floor=sh.union_all(parts)
    # The service road encloses a house and an open island. A small
    # sliver elsewhere must not be mistaken for either one.
    assert floor.geom_type=='Polygon' and len(floor.interiors)==2
    holes=[sh.Polygon(r) for r in floor.interiors]
    assert all(any(p.contains(sh.Point(pt)) for p in holes) for pt in [(514,559),(498,550)])
    assert abs(sum(sh.area(parts))-floor.area)<1e-6
    floor=floor.buffer(.002)
    for e in routes:
        start=int(e['id']=='gsi_rdcl_92.0:0')
        p=sh.union_all(bands(e)[start:])
        assert floor.covers(p),e['id']
    lower=np.array(by['gsi_rdcl_29.0:1']['rows'])
    check_tread_skew(lower,35)
    # The lower footpath passes around the shallow bend below the road.
    turn=lower[(lower[:,3]>=443.269)&(lower[:,3]<=447.343)]
    assert len(turn)==3 and not turn[1:,7].any()
    delta=np.diff(turn[:,:3],axis=0)
    assert np.all(abs(delta[:,2])<.12*np.linalg.norm(delta[:,:2],axis=1))
    for key in ('ridge29:west','ridge29:upper','gsi_rdcl_29.0:1'):
        r=np.array(by[key]['rows'])
        mask=r[1:,7]==1
        rise=abs(np.diff(r[:,2])[mask])
        assert len(rise)>0 and max(rise)<.18 and not r[-1,7]
        v=r[1:,3:5]-r[1:,5:7]
        normal=v[:,::-1]*[1,-1]/np.linalg.norm(v,axis=1)[:,None]
        for j in (3,5):
            depth=(np.diff(r[:,j:j+2],axis=0)*normal).sum(axis=1)
            assert min(depth[mask])>.175,key
    for key in ('gsi_rdcl_38.0','gsi_rdcl_115.0','osm_234829114.0:west',
                'osm_454313735.0:west','ridge29:cross'):
        r=np.array(by[key]['rows'])
        steps=r[1:,7]==1
        assert np.max(np.abs(np.diff(r[:,2])[steps]))<.18
        normal=(r[1:,3:5]-r[1:,5:7])[:,::-1]*[1,-1]
        normal/=np.linalg.norm(normal,axis=1)[:,None]
        for j in (3,5):
            depth=(np.diff(r[:,j:j+2],axis=0)*normal).sum(axis=1)
            assert min(depth[steps])>.25,key
    from survey import terrain
    switchback=np.array(by['gsi_rdcl_38.0']['rows'])
    lips=switchback[switchback[:,7]==1]
    assert len(lips)==36
    assert np.max(abs(lips[:,2]-terrain(lips[:,0],lips[:,1])))<.25
    first=np.flatnonzero(switchback[:,7])[0]
    assert np.ptp(switchback[first-4:first,2])==0
    lower=switchback[1:14]
    assert np.array_equal(lower[0,3:7],np.array(by['join97']['paving'][-2:])[:,:2].flatten())
    assert np.all(np.diff(lower[:,2])<0) and max(ramp_grades(lower))<.22
    for start in (3,5):
        v=np.diff(lower[:,start:start+2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(11)
    assert by['gsi_rdcl_38.0']['rows'][-1]==by['gsi_rdcl_115.0']['rows'][0]
    assert by['gsi_rdcl_115.0']['rows'][-1][3:7]==[493.857,500.945,493.869,499.84]
    assert by['osm_234829114.0']['nodes'][0]==by['osm_234829112.0:2']['nodes'][0]
    assert by['ridge29:west']['rows'][-1][0]==370
    assert by['ridge29:upper']['rows'][-1][3:7]==[412.49,535.836,413.23,535.843]
    assert by['osm_160609401.0:2']['rows'][-1][2]-by['join97']['rows'][0][2]>6


def check_east_ferry(by):
    # Crosswalk up to the warehouse. No slit between the road and
    # sidewalk and no isolated drop onto the landing.
    street=np.array(by['osm_62102346.0:6']['rows'][1:-1])
    foot=np.array(by['osm_890077579.0:0']['rows'][:8])
    end=np.array(by['osm_465895939.0:0']['rows'])
    assert np.array_equal(foot[:6,[3,4,2]],street[5::-1][:,[3,4,2]])
    assert np.array_equal(end[:2,[5,6,2]],street[-2:][:,[3,4,2]])
    assert np.array_equal(foot[0,[5,6,2]],end[0,[3,4,2]])
    bank=sh.LineString([(703.495,209.349),(709.153,222.786),(710.858,224.89)])
    assert sh.LineString([end[1,3:5],*foot[:,5:7]]).covered_by(bank.buffer(.002))
    assert max(ramp_grades(end[:2]))<.08
    spur=np.array(by['osm_307664399.0']['rows'][1:8])
    v=np.diff(spur[:,:2],axis=0)
    assert np.max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(10)

    quay=by['osm_389515938.0:0']
    stage=by['osm_887936498.0:1']
    ramps=[by[f'osm_887936{i}.0'] for i in (495,494,496)]
    assert by['ferry:shore']['nodes']==[ramps[1]['nodes'][0],ramps[0]['nodes'][0]]
    assert by['osm_887936501.0']['steps']==0
    panels=[sh.Polygon(np.array(quay['paving'])[:,:2])]
    hub=stage['paving_center'][:2]
    ring=stage['paving']
    panels.extend(sh.Polygon([a[:2],b[:2],hub]) for a,b in zip(ring,ring[1:]+ring[:1]))
    for e in ramps:
        assert e['layer']==1 and not e['steps'] and e['estimated']
        panels.extend(bands(e))
    for i,owner in ((0,quay),(-1,stage)):
        rows=[e['rows'][i] for e in ramps]
        for a,b in zip(rows,rows[1:]):
            assert a[5:7]==b[3:5] and a[2]==b[2]
        for r in rows:
            for j in [3,5]:
                assert r[j:j+2]+[r[2]] in owner['paving']
    deck=sh.union_all(panels)
    assert deck.geom_type=='Polygon' and not deck.interiors
    assert abs(sh.area(panels).sum()-deck.area)<1e-6
    for e in by.values():
        if e.get('on_paving') in (quay['id'],stage['id']):
            assert deck.buffer(.001).covers(sh.union_all(bands(e))),e['id']
    west,pier=[by[f'osm_890077586.0:{i}'] for i in (1,2)]
    path=by['osm_890077581.0:0']
    assert west['on_paving']==quay['id']
    assert west['nodes'][1]==path['nodes'][1]==pier['nodes'][0]
    assert pier['rows'][-1][3:7]==[728.711,191.316,723.927,188.812]
    for edge,row in ((path,-2),(pier,1)):
        r=edge['rows'][row]
        assert panels[0].boundary.covers(sh.LineString([r[3:5],r[5:7]]))
        assert r[2]==west['rows'][-1][2]
    for key in ('osm_62102346.0:4','osm_62102346.0:6','osm_465895939.0:0',
                'osm_465895939.0:4','osm_890077586.0:2','osm_890077581.0:0','osm_307664399.0'):
        e=by[key]
        panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    turn=by['osm_62102346.0:6']
    panels.append(sh.Polygon(np.asarray(turn['paving'])[:,:2]))
    panels.extend([sh.Polygon(turn['junction']),sh.Polygon(by['osm_308674472.0']['junction'])])
    panels.extend(bands(by['osm_62102347.0:3'])[1:-1])
    joined=sh.union_all(panels)
    assert joined.geom_type=='Polygon' and not joined.interiors
    assert abs(sh.area(panels).sum()-joined.area)<1e-6


def check_waterfront(by_id):
    # The first section of a shared arm is a routing guide only.
    keys=('rail:deck','osm_1463673880.0:3','osm_680062762.0','osm_123166858.0:1','osm_123166858.0:0',
          'road73','road73:parking','road73:rail','road88','road88:east','road89:0','road90','road91:2',
          'osm_1033108545.0:11','osm_1463673881.0','rail:front','rail:approach','rail:carriageway',
          'rail:cross','osm_1463673880.0:2','osm_1033108545.0:10','osm_307662536.0',
          'road63:1','road63:quay','road64','road84','road84:plaza','road62',
          'road82','road82:bend','road83','road72','road79','road79:alley','road76:2','road76:market','road77',
          'road80:west','road80:front','road80:gate','parking-screen','road89:2','road92',
          'osm_465916998.0','osm_308674462.0','road91:1','osm_465927337.0:2',
          'road77:screen','cycle-aisle','road80','road81','road81:coast','road87:1','road93','road75:0',
          'road85:entry','road85:0','road85:mid','join80','side36','road85:1','road86',
          'road86:east','road87:0','LN020','LN020:pier','LN093','LN093:pier','LN007')
    # Follow the coast through both sides of the side street.
    through=np.array(by_id['road86:east']['rows'][:0:-1]+by_id['road87:0']['rows'])
    v=np.diff(through[:,:2],axis=0)
    assert np.max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(2)
    def paving(k):
        e=by_id[k]
        patches=list(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        if 'junction' in e:
            patches.append(sh.Polygon(e['junction']))
        if 'apron' in e:
            patches.append(sh.Polygon(np.array(e['apron'])[:,:2]))
        if k=='LN093':
            patches.append(sh.Polygon(np.array(e['paving'])[:,:2]))
            assert abs(sum(sh.area(patches))-sh.union_all(patches).area)<1e-6
        return sh.union_all(patches)
    surfaces={k:paving(k) for k in keys}
    for i,k in enumerate(keys):
        for j in keys[:i]:
            assert surfaces[k].intersection(surfaces[j]).area<1e-6,(k,j)
    for a,b in [('osm_425895873.0','bank:lane'),('osm_403816087.0:1','bank:foot'),('bank:pair','osm_308680084.0'),
                ('osm_308680085.0','bank:south'),('osm_403816087.0:0','bank:west'),
                ('osm_307662542.0','deck:court'),('osm_307662536.0', 'deck:ramp'), ('osm_307662531.0', 'deck:turn'), ('osm_680062757.0', 'osm_307662527.0'), ('rail:alley', 'osm_307858878.0:2'),
                ('osm_1033108545.0:10', 'rail:deck'), ('osm_1463673880.0:2', 'osm_1463673880.0:3'), ('osm_680062762.0', 'osm_123166858.0:1'), ('osm_307662540.0', 'osm_307662547.0'),
                ('rail:carriageway','rail:cross'),('road73:parking', 'road73:rail'), ('road88', 'road88:east'), ('road89:2', 'road89:0'), ('road91:1', 'road91:2'), ('road90', 'osm_1033108545.0:11'), ('rail:front', 'rail:approach'),
                ('road80','road80:west'),('road80:front','road80:gate'),
                ('road92','osm_465916998.0'),('road77:screen','road77'),('road81:coast','road81'),
                ('road76:market','road76:2'),('road79:alley','road79'),('road85:entry','road85:0'),
                ('road85:mid','road85:1'),('road82','road82:bend'),('road86','road86:east'),
                ('LN020','LN020:pier'),('LN093','LN093:pier'),
                ('road84','road84:plaza'),('road63:1','road63:quay')]:
        end=by_id[a]['rows'][-1]
        assert by_id[b]['rows'][-1][:7]==end[:3]+end[5:7]+end[3:5]
    assert by_id["join80"]["rows"][-1][:7]==by_id["side36"]["rows"][0][:7]
    # Verify both surveyed lips and the narrow corridor between them.
    assert by_id['road85:1']['rows'][1][3:7]==[317.91,38.61,318.77,38.99]
    for key in ('road85:1','road85:mid','road85:0'):
        for row in by_id[key]['rows'][1:]:
            if row[1]<83.7:
                assert .82<np.linalg.norm(np.subtract(row[3:5],row[5:7]))<1.12
    # The store passage and the sea lane are offset, not two ribbons
    # crossing the arcade. Check their spans and the grade behind the door.
    door=np.asarray(by_id['road75:0']['rows'])
    assert abs(np.linalg.norm(door[1,3:5]-door[1,5:7])-.92)<.002
    assert np.max(abs(np.diff(door[:,2]))/np.linalg.norm(np.diff(door[:,:2],axis=0),axis=1))<.08
    assert by_id['road85:entry']['rows'][1][3:7]==[303.64,83.76,302.78,83.38]
    r=np.array(by_id['road79']['rows'][1:])
    assert np.allclose(np.linalg.norm(r[:,3:5]-r[:,5:7],axis=1),[7.59,7.62,7.87,8.26],atol=.002)
    for row in by_id['road79:alley']['rows'][1:]:
        assert 8.1<np.linalg.norm(np.subtract(row[3:5],row[5:7]))<8.4
    # The recess below the screen is not a second route to the coast.
    blind=by_id['cycle-aisle']
    assert sum(blind['nodes'][1] in e['nodes'] for e in by_id.values())==1
    assert by_id['road81']['nodes'][0]==blind['nodes'][0]
    lip=by_id['road81']['rows'][1]
    assert .55<np.linalg.norm(np.subtract(lip[3:5],lip[5:7]))<.58
    assert by_id['road81:coast']['through_2221'][0]==[349.09,52.18,350.2,52.56]
    lane=by_id['road81']['rows'][1:]+by_id['road81:coast']['rows'][-2:0:-1]
    assert np.all(np.diff(np.array(lane)[:,2])<=0)
    assert surfaces['cycle-aisle'].distance(surfaces['road81'])>2
    # The former 5.4 m strip pinched the arcade at the survey seam.
    seam=by_id['road92']['rows'][-1]
    assert seam[0]==380 and 7.7<np.linalg.norm(np.subtract(seam[3:5],seam[5:7]))<8
    assert by_id['road91:1']['rows'][1][3:7]==[384.61,124.6,385.35,124.97]
    assert sum(by_id['parking-screen']['nodes'][1] in e['nodes'] for e in by_id.values())==3
    paved=sh.union_all(list(surfaces.values()))
    rail=by_id['osm_1033108545.0:11']['footway']
    trace=next(p for p in base['paths'] if p['id']=='w1463673880')['pts'][:4]
    assert [r[:2] for r in rail]==trace
    assert paved.difference(surfaces['osm_307662536.0']).covers(sh.LineString(trace))
    # The foot of the steel stairs is between two independent strips.
    # Check every tread for a safe margin along both walking routes.
    stairs=by_id['osm_307662540.0']
    climb=bands(stairs)[1:]
    # The flank sampled at 39 risers and its straight neighbour are
    # rounded independently to millimetres. Test inside that boundary.
    for key in ('rail:deck','osm_1463673880.0:3'):
        assert sh.disjoint(climb,surfaces[key].buffer(-.001)).all()
    assert sh.union_all(climb).intersection(paving('osm_307662547.0')).area<1e-6
    assert sh.disjoint(climb[:12],paved.buffer(-.001)).all()
    assert (np.linalg.norm(np.diff(np.array(stairs['rows'])[1:-1,:2],axis=0),axis=1)>.27).all()
    # F135 looks straight over the rails. The split stairs start only
    # after the T. Exclude the separate ground-level road below the deck.
    above=['deck:ramp','deck:turn','osm_307662531.0','osm_307662536.0','osm_680062757.0',
           'osm_307662527.0','osm_307662549.0','osm_307662547.0','osm_307858878.0:2',
           'rail:stone','rail:yard','rail:alley','osm_307858878.0:1','osm_307662542.0','deck:court','osm_679824251.0',
           'osm_679824250.0','osm_308680085.0','bank:south','bank:west',
           'osm_403816087.0:0','osm_403816087.0:1','bank:foot','bank:pair',
           'osm_403816087.0:2','osm_308680084.0','osm_425895872.0','osm_425895873.0',
           'bank:lane','bank:lower','osm_123167464.0:3','osm_403817512.0']
    # F067 southern dead end. The boundary continues around EPB_0179
    # but neither gap beside that footprint supports a through route.
    spur=by_id['bank:lower']
    # Check in mesh order on both sides of the F068 seam: reversing
    # a strip also changes the diagonal used for its two triangles.
    tiled=np.array(by_id['osm_425895873.0']['rows'][-5:])
    bend=np.array(by_id['bank:lane']['rows'][-2:])
    assert not tiled[1:,7].any() and not bend[:,7].any()
    assert max(ramp_grades(tiled))<.31 and max(ramp_grades(bend))<.31
    assert spur['nodes'][0]==by_id['bank:lane']['nodes'][0]
    assert spur['estimated'] and spur['steps']==26
    cuts=np.array(spur['rows'][1:])
    assert cuts[-1,:2].tolist()==[514.875,277.85]
    assert np.min(np.linalg.norm(cuts[:,3:5]-cuts[:,5:7],axis=1))>.8
    landing=cuts[(cuts[:,0]>=499.8)&(cuts[:,0]<=501.5)]
    assert len(landing)>=5 and not landing[:,7].any() and not np.ptp(landing[:,2])
    assert np.all(np.diff(cuts[:,2])[cuts[1:,7]==1]<0)
    # F074 h270. Project the top of each riser where it touches the
    # ramp. The rail is on the other side and partly occludes the steps.
    stair=by_id['osm_403816087.0:1']
    strip=stair['paved_strip']
    rows=np.array(stair['rows'])
    lips=np.flatnonzero(rows[:,7])
    assert strip['side']=='left' and len(lips)==16
    assert np.array_equal(lips,np.arange(strip['first'],strip['last']+1))
    seam=rows[lips,3:5]*(1-strip['fraction'])+rows[lips,5:7]*strip['fraction']
    def view(xy,levels,pose):
        px,py,eye,bearing,angle=pose
        x,y=(xy-[px,py]).T
        z=levels-eye
        yaw,pitch=np.radians([bearing,angle])
        depth=x*np.sin(yaw)+y*np.cos(yaw)
        assert np.all(depth>0)
        return 320+320*np.array([x*np.cos(yaw)-y*np.sin(yaw),
            depth*np.sin(pitch)-z*np.cos(pitch)])/(depth*np.cos(pitch)+z*np.sin(pitch))
    # F138 west. Compare the two ends of each lower lip, allowing
    # more uncertainty at the partially hidden bottom step.
    branch=by_id['rail:stone']
    assert branch['estimated'] and branch['steps']==33
    cuts=np.array(branch['rows'])
    assert cuts[2:18,7].all() and not cuts[18:21,7].any()
    assert not np.ptp(cuts[17:21,2])
    pose=(456.876,213.758,11.452,262.89,1.83)
    lip_y=np.mean([view(cuts[2:18,k:k+2],cuts[2:18,2],pose)[1] for k in (3,5)],axis=0)
    ref=[610,550,500,462,431,406,385,367,352,339,327,317,308,299,291,284]
    assert abs(lip_y[0]-ref[0])<10 and max(abs(lip_y[1:]-ref[1:]))<4
    assert all(not by_id[k]['steps'] for k in ('rail:alley','osm_307858878.0:1'))
    ramp=np.array(by_id['rail:alley']['rows'])
    gate=np.array(by_id['osm_307858878.0:2']['rows'][1])
    travel=np.diff(np.vstack([ramp[:,:2],gate[:2]]),axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(travel[:,1],travel[:,0])))))<np.radians(7)
    assert min(np.linalg.norm(ramp[1:,3:5]-ramp[1:,:2],axis=1))>.50
    assert max(ramp_grades(ramp[1:]))<.23
    assert np.argmin(ramp[:,2])==3 and np.all(np.diff(ramp[3:,2])>0)
    image=view(seam,rows[lips-1,2],(487.091,289.361,18.901,276.068,.075))
    assert max(abs(image[1]-[337,342,346,351,356,361,367,372,379,385,392,399,407,415,424,434]))<3
    assert np.max(abs(image[0,[0,-1]]-[126,242]))<4
    # F074 opposite headings share one eye. F071 picks up the two lips
    # at the timber corner that are foreshortened in F074.
    reverse=view(seam,rows[lips-1,2],(487.123,289.621,18.791,274.537,.925))
    assert np.max(abs(reverse-image))<4
    tile=np.array(by_id['osm_425895873.0']['rows'])
    cuts=tile[tile[:,7]==1]
    assert len(cuts)==7
    def nosings(pair,pose):
        return view(pair[:,3:7].reshape(-1,2),np.repeat(pair[:,2],2),pose).T
    near=nosings(cuts[3:5],(487.123,289.621,18.791,94.537,-.925))
    far=nosings(cuts[5:],(490.48,289.259,19.841,98.192,-.018))
    assert np.max(abs(near-[[184,466],[439,437],[214,359],[369,348]]))<13
    assert np.max(abs(far[1:]-[[250,477],[54,412],[224,397]]))<7
    for side in (3,5):
        delta=np.diff(tile[4:,side:side+2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(delta[:,1],delta[:,0])))))<np.radians(10)
    # Behind the gate, preserve clearance on both sides of the bend.
    from survey import terrain
    bank=np.array(by_id['osm_308680085.0']['rows'])
    bench=bank[(bank[:,1]>=238)&(bank[:,1]<249)]
    assert np.max(abs(terrain(bench[:,0],bench[:,1])-bench[:,2]))<.85
    pinch=bank[(bank[:,1]>245)&(bank[:,1]<256)]
    assert np.linalg.norm(pinch[:,3:5]-pinch[:,5:7],axis=1).min()>1.0
    for side in (3,5):
        v=np.diff(pinch[:,side:side+2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(12)
    steps=np.flatnonzero(bank[:,7])
    assert len(steps)==24 and np.all(np.diff(steps)==1)
    assert np.all((np.diff(bank[:,2])[steps-1]>=.15)&(np.diff(bank[:,2])[steps-1]<=.17))
    parts=[paving(k) for k in above]
    for j,part in enumerate(parts):
        for i in range(j):
            assert (parts[i]&part).area<1e-6,(above[i],above[j])
    for key in ['osm_680062757.0','osm_307662527.0']:
        assert not by_id[key]['steps']
        assert np.ptp(np.array(by_id[key]['rows'])[:,2])<.08
    uphill=by_id['osm_307662542.0']
    assert uphill['steps']==16 and uphill['paved_strip']['side']=='left'
    assert all(4<=i<=19 for i,r in enumerate(uphill['rows']) if r[7])
    flight=np.array(uphill['rows'][3:20])
    assert np.flatnonzero(flight[:,8]==0).tolist()==[7,8,9,14,15,16]
    split=np.array(uphill['paved_strip']['fractions'])
    divider=flight[:,3:5]+(flight[:,5:7]-flight[:,3:5])*split[:,None]
    # F132 north, 90 degree field of view. Avoid fanning the rail with the wall.
    assert max(abs(240+240*(divider[:,0]-469.23)/(divider[:,1]-217.82)-140))<2
    assert min(np.linalg.norm(flight[:,5:7]-divider,axis=1))>1.2
    # F322/325 grass seam and F333 side ramp. Keep the west bed free
    # all the way to the boardwalk, including its point behind the stair.
    bed=sh.Polygon([(256.23,-20.2),(252.58,-26.073),(254.129,-26.873),
                    (255.91,-27.965),(257.171,-28.722),(257.72,-29.061),
                    (258.19,-29.39),(258.125,-28.573),(257.855,-27.29),
                    (257.294,-25.588),(256.716,-23.883),(256.294,-22.134),
                    (255.93,-21.04),(256.573,-20.673),(256.384,-20.463),(256.224,-20.345)])
    assert bed.is_valid and bed.area>20.9
    steps=by_id['LN093']
    assert steps['steps']==3 and not steps.get('fan_adjusted')
    assert not by_id['LN020']['steps'] and not by_id['LN020:pier']['steps']
    r=np.array(steps['rows'])[1:5]
    assert np.allclose(np.diff(r[:,2]),[.157,.156,.172])
    assert np.allclose(np.linalg.norm(np.diff(r[1:,3:5],axis=0),axis=1),[.331,.190],atol=.005)
    assert np.allclose(np.linalg.norm(np.diff(r[1:,5:7],axis=0),axis=1),[.199,.282],atol=.005)
    arc=np.array(by_id['LN007']['rows'])[1:]
    assert np.all(np.diff(arc[:,1])<0) and abs(arc[-1,1]+56)<.001
    angles=np.unwrap(np.arctan2(*np.diff(arc[:,:2],axis=0).T[::-1]))
    assert max(abs(np.diff(angles)))<np.radians(7)
    for i in (3,5):
        bank=np.unwrap(np.arctan2(*np.diff(arc[:,i:i+2],axis=0).T[::-1]))
        assert max(abs(np.diff(bank)))<np.radians(8)
    assert paved.intersection(bed.buffer(-.025)).area<1e-6
    route=sh.LineString([r[:2] for r in by_id['road63:quay']['footway']])
    osm=next(p for p in base['paths'] if p['id']=='w706001191')
    assert route.hausdorff_distance(sh.LineString(osm['pts']) & sh.box(-26,-56,380,340))<.001
    assert route.difference(paved.buffer(.001)).length<.001


def check_fixed_lane(by):
    """Section 1 must survive stitching, trimming and end corrections intact."""
    from build import Graph
    from locked import fixed
    source=Graph([])
    fixed(source)
    before={e['id']:e for e in source.edges}
    for name in ('tile-s','tile-n','school-pass'):
        assert np.array_equal(by[name]['rows'],before[name]['rows']),name
        assert by[name]['steps']==before[name]['steps'] and by[name]['kind']==before[name]['kind']
    # Independent anchors from lane_lock.md. The start of the first
    # riser is at y=167.4, so sample its foot immediately to the south.
    lane=np.asarray(by['school-pass']['rows'])
    marks=np.array([(155.2,14.84),(158,15.30),(161,15.79),(164,16.28),
                    (167.399,16.83),(171.2,18.38),(173,18.62),(176.4,18.80)])
    assert np.allclose(np.interp(marks[:,0],lane[:,1],lane[:,2]),marks[:,1],rtol=0,atol=.0001)
    steps=lane[lane[:,7]==1]
    assert len(steps)==8
    assert np.allclose(steps[:,1],167.40+.2786*np.arange(8),rtol=0,atol=.0001)
    assert np.allclose(steps[:,2],16.83+.1525*np.arange(1,9),rtol=0,atol=.0001)
    # A route around the block must not mask an open joint here.
    a,b=by['school-pass'],by['north-steps']
    link=by['pass-apron']
    assert link['nodes']==[a['nodes'][-1],b['nodes'][0]]
    assert link['rows']==[a['rows'][-1],b['rows'][0]]
    assert all(r[2]==18.8 and not r[7] for r in link['rows'])
    assert a['flush_end'] and b['flush_start'] and link['flush_start'] and link['flush_end']


def check_gate(by):
    yard=sh.Polygon(by['w680493171-0']['junction'])
    assert yard.contains(sh.LineString([(271.2,205.2),(263,205.7),(265,208.2)]))
    assert yard.contains(sh.LineString([(272,207),(275.9,207.8),(276.1,205.3),(271.2,205.2)]))
    assert not yard.covers(sh.Point(270,210))
    assert not yard.covers(sh.Point(266.11,209.66))
    hall=np.asarray(by['w680493170-0:0']['rows'])
    assert len(hall)==13 and np.all(hall[4:12,7]==1)
    assert yard.covers(sh.LineString([(265,208.2),np.mean(hall[1,3:7].reshape(2,2),axis=0)]))
    # The six inner gate steps stay intact. Only the top landing is split.
    gate,link=by['gate'],by['w680493171-0']
    assert gate.get('flush_end') and link.get('flush_end')
    assert len(gate['bank_cuts'])==len(gate['rows'])
    assert not any(gate['bank_cuts'][3:-2])
    assert gate['bank_cuts'][1:3]==[[.443,.586],[.424,.601]]
    assert np.allclose(gate['bank_cuts'][-1],1-np.array(link['bank_cuts'][-1][::-1]))
    assert np.ptp(gate['bank_cuts'][-2])>.18
    assert link['junction_grays']==[.64,.42,.42,.42]
    gate=by['gate']
    cuts=np.array(gate['rows'][1:])
    idx=np.flatnonzero(cuts[:,7])
    assert len(idx)==gate['steps']==11
    dz=np.diff(cuts[:,2],prepend=cuts[0,2])[idx]
    assert np.allclose(dz[:5],[.157,.137,.091,.203,-.188],atol=.001)
    assert np.all((dz[5:]>.11)&(dz[5:]<.18))
    assert np.allclose(cuts[[0,-1],2],[24.14,25.37])
    frame=np.array([[.9375,-.3481],[.3481,.9375]])
    left=(cuts[:,3:5]-[274.202,195.8375])@frame
    right=(cuts[:,5:7]-[274.202,195.8375])@frame
    assert np.allclose((right-left)[idx[:3],0],[4.803,5.790,4.872],atol=.003)
    assert np.min(right[:,0]-left[:,0])>2.30
    # N066 (outer) and N063 (inner) show the lip projecting on both sides.
    # Check the usable strip at the measured pier feet, not the older gate axis.
    local=sh.Polygon(np.vstack((left,right[::-1])))
    assert local.is_valid
    for x0,x1,b in [(-2.08,-1.22,-.27),(1.59,2.16,-.40)]:
        assert local.disjoint(sh.box(x0,b,x1,1.31))
    for side in (-1,1):
        assert local.contains(sh.Point(2.36*side,1.84).buffer(.20))
    # Sideways flares are not tread depth. Intersect successive lips
    # along fixed tracks inside the opening, skipping the cap corners.
    runs=np.genfromtxt(Path(__file__).with_name('gate_runs.csv'),skip_header=1,
                       delimiter=',',usecols=(0,1,2,3,4))
    assert np.array_equal(runs[:,:2],np.column_stack((idx[:-1],idx[1:]))+1)
    for k,offset in enumerate((-.85,0,.85)):
        t=(offset-left[idx,0])/(right[idx,0]-left[idx,0])
        depth=np.diff(left[idx,1]+t*(right[idx,1]-left[idx,1]))
        assert np.allclose(runs[:,2+k],depth,atol=.00051)
        assert depth.min()>.20 and .25<depth[3]<.37
    assert by['court']['nodes'][0]==gate['nodes'][0]==by['court-s']['nodes'][0]
    for link,stairs in [('door-foot','east-door'),('court','gym-steps'),('court-s','school-stair'),('w680493171-0','gate')]:
        end=by[stairs]['rows'][-1]
        assert by[link]['nodes'][1]==by[stairs]['nodes'][1]
        assert by[link]['rows'][-1][:7]==end[:3]+end[5:7]+end[3:5]
    for a,b in [('w680493170-0:1','paving-sign'),('paving-cross','paving-cross-back'),
                ('paving-link','paving-west'),('paving-soil','paving-flower'),('paving-east','paving-return'),
                ('paving-turn','paving-offset')]:
        end=by[a]['rows'][-1]
        assert end[:3]+end[5:7]+end[3:5]==by[b]['rows'][-1][:7]
        assert by[a]['nodes'][1]==by[b]['nodes'][1]
    for a,b in [('LN055:0','LN055:1'),('w680495614-0','w680495615-0'),('yard-apron','east-door')]:
        assert by[a]['rows'][-1][:7]==by[b]['rows'][0][:7]
        assert by[a]['nodes'][1]==by[b]['nodes'][0]
    stair=by['school-stair']
    assert stair['steps']==30 and stair['paved_strip']['side']=='left'
    gate=by['LN062:gate']
    steps=np.array(gate['rows'])
    lips=steps[steps[:,7]==1]
    assert gate['steps']==len(lips)==6
    assert np.all(np.diff(steps[1:7,2])<=.21) and np.ptp(steps[6:11,2])==0
    assert .18<steps[11,2]-steps[10,2]<.21 and steps[12,2]==steps[11,2]
    # N091 sees five distinct noses, a landing and a separate sill.
    # N086 and N081 constrain the near and far ends of the landing.
    assert .68<np.linalg.norm(steps[11,:2]-steps[6,:2])<.93
    v=np.diff(steps[6:,:2],axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(16)
    for key in ['front','LN062:west','LN062']:
        assert not by[key]['steps']
    assert by['front']['rows'][-1][:3]==by['LN062:west']['rows'][-1][:3]
    front=np.asarray(by['front']['rows'][1:])
    width=np.linalg.norm(front[:,3:5]-front[:,5:7],axis=1)
    assert width[-1]-min(width)>.23 and 1.0<min(width)<1.13
    for col,limit in [(0,5),(5,18)]:
        v=np.diff(front[:,col:col+2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(limit)
    for r in by['LN062']['rows'][1:8]:
        assert np.linalg.norm(np.subtract(r[3:5],r[5:7]))>.94
    patches=[]
    for key in ('front','LN062:west','LN062:gate','LN062','LN051','N110:door','LN051:lower','gym-steps','school-stair','court','court-s','gate','w307858894-0',
                'w680493171-0','w680493170-0:0','w680493170-0:1','yard-apron','east-door','w680495614-0','LN054','LN055:0','LN055:1','LN056','door-foot',
                'w680495615-0',*(k for k in by if k.startswith('paving-'))):
        e=by[key]
        patches.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        if 'junction' in e:
            patches.append(sh.Polygon(e['junction']))
    assert abs(sum(p.area for p in patches)-sh.union_all(patches).area)<1e-6


def check_tree(by):
    # Each flight starts at a landing and meets its opposite at a
    # single, level cross-section. Include the short eastern return.
    for a,b in [('LN113','tree:lower'),('tree:side','tree:side-top'),
                ('tree:east','tree:step'),('tree:west','LN125'),('tree:climb','LN032')]:
        x,y=by[a],by[b]
        assert x['nodes'][1]==y['nodes'][1]
        r,s=x['rows'][-1],y['rows'][-1]
        assert r[:7]==s[:3]+s[5:7]+s[3:5]
    assert by['tree:climb']['steps']==6
    stair=np.array(by['tree:climb']['rows'])
    incline=np.array(by['LN032']['rows'])
    surveyed=sh.LineString([(219.87,233.89),(215.84,241.70)])
    right=np.vstack([stair[4:,5:7],incline[-2:-5:-1,3:5]])
    assert sh.LineString(right).covered_by(surveyed.buffer(.001))
    assert np.all(np.diff(right[:,1])>0)
    v=np.diff(stair[:,:2],axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(10)
    patches=[]
    for key in ('LN113','LN125','LN032','LN104','LN140','road15:3','road16:0',
                *(k for k in by if k.startswith('tree:'))):
        e=by[key]
        if key in ('LN032','LN104','road15:3','road16:0'):
            r=np.diff(np.array(e['rows'])[:,:3],axis=0)
            assert not e['steps'] and np.all(abs(r[:,2])<.30*np.linalg.norm(r[:,:2],axis=1))
        patches.extend(bands(e)[1:-1 if e.get('shared_end') else None])
        if 'junction' in e:patches.append(sh.Polygon(e['junction']))
    shape=sh.union_all(patches)
    assert shape.geom_type=='Polygon' and not shape.interiors
    assert abs(sum(sh.area(patches))-shape.area)<1e-6


def check_ferry(by):
    keys=['road87:0','road87:1','road81:coast','road93','w307664399-0:0',
          'w389515937-0:1','w887936475-0','w887936476-0','w887936477-0','w887936479-0']
    panels=[]
    for key in keys:
        e=by[key]
        if 'paving' in e:
            panels.append(sh.Polygon(np.array(e['paving'])[:,:2]))
        else:
            panels.extend(bands(e)[int(e.get('shared_start',False)):])
        if 'junction' in e:panels.append(sh.Polygon(e['junction']))
    floor=sh.union_all(panels)
    assert floor.geom_type=='Polygon' and not floor.interiors
    assert abs(sh.area(panels).sum()-floor.area)<1e-6
    for e in by.values():
        if e.get('on_paving') in keys:
            assert not e['steps']
            assert floor.buffer(.001).covers(sh.union_all(bands(e))),e['id']
    for side,index in [('w887936476-0',5),('w887936477-0',3)]:
        deck=by['w887936475-0']
        assert by[side]['pedestrian_strip'] and not by[side]['steps'] and not deck['steps']
        for a,b in zip(deck['rows'],by[side]['rows'],strict=True):
            assert a[2]==b[2] and a[index:index+2]==b[8-index:10-index]


def check_station_front(by):
    # N359 bin recess, N350 shop and the shutter behind the N347 pole.
    r=np.asarray(by['road37']['rows'])
    u=np.array([25.,7.])
    s=(r[:,:2]-[89.,26.1899])@u/np.linalg.norm(u)+.38
    width=np.linalg.norm(r[:,3:5]-r[:,5:7],axis=1)
    tight,front,garage=np.interp([-9.2,12.,20.],s[::-1],width[::-1])
    assert 6.35<tight<6.65 and 8.2<front<8.6 and 8.8<garage<9.2
    for k in (3,5):
        delta=np.diff(r[:,k:k+2],axis=0)
        turn=np.diff(np.unwrap(np.arctan2(delta[:,1],delta[:,0])))
        assert np.max(abs(turn[(-14<s[1:-1])&(s[1:-1]<32)]))<np.radians(18)
    assert by['road49:1']['rows'][-1]==by['road37']['rows'][0]
    swept_rows=np.array(by['road49:1']['rows'][-16:]+by['road37']['rows'][1:16])
    for i in (0,3,5):
        delta=np.diff(swept_rows[:,i:i+2],axis=0)
        assert np.linalg.norm(delta,axis=1).min()>.40
        angles=np.unwrap(np.arctan2(delta[:,1],delta[:,0]))
        assert np.abs(np.diff(angles)).max()<np.deg2rad(1)
    pieces=[*bands(by['road49:1'])[-15:],*bands(by['road37'])[:15]]
    swept=sh.union_all(pieces)
    assert swept.geom_type=='Polygon' and not swept.interiors
    assert abs(sum(sh.area(pieces))-swept.area)<1e-6
    key='station-fork'
    turn=by['LN142']
    assert turn['nodes'][1]==by[key]['nodes'][0]
    track=np.array([*by['LN010:0']['rows'][2:0:-1],*turn['rows'],*by[key]['rows'][1:3]])[:,:2]
    delta=np.diff(track,axis=0)
    assert np.abs(np.diff(np.unwrap(np.arctan2(delta[:,1],delta[:,0])))).max()<np.deg2rad(20)
    panels=[sh.Polygon(np.array(by[key]['paving'])[:,:2])]
    for name in ['road36','road37','LN010:0','LN010:1','station-n:0','LN142',key]:
        e=by[name]
        panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    assert sh.is_valid(panels).all()
    zone=sh.union_all(panels)
    assert zone.geom_type=='Polygon' and not zone.interiors
    assert abs(sum(sh.area(panels))-zone.area)<1e-6,sum(sh.area(panels))-zone.area
    rim=np.array([r[3:5] for r in by['road37']['rows'] if 44<=r[0]<52])
    dx,dy=np.diff(rim,axis=0).T
    assert np.max(abs(np.diff(np.unwrap(np.arctan2(dy,dx)))))<np.radians(12)
    guide=by['station-n:1']
    assert guide['on_paving']==key and not guide['steps']
    for e in (by[key],by['station-n:0'],guide):
        strips=bands(e)
        if e.get('shared_end'):strips=strips[-1:]
        assert zone.buffer(.001).covers(sh.union_all(strips)),e['id']
    assert not any(k.startswith(('w751921464-','side13:')) for k in by)


def check_garden_flight(hill):
    # On the N288 return the outer bank is square, the inner one
    # must not turn back across the last tread.
    flight=np.array(hill['rows'])
    for col in (0,3,5):
        v=np.diff(flight[14:17,col:col+2],axis=0)
        assert np.dot(*v)>-.002
    # Intersect each projected lip with x=324 in the 640 px downward-facing
    # camera frame. Check clear width as well as vertical separation.
    yaw,pitch=np.deg2rad([291.785,-25])
    p=flight[2:15,3:7].reshape(-1,2,2)-[93.362,71.78]
    d=p @ [np.sin(yaw),np.cos(yaw)]
    h=flight[2:15,2:3]-31.20
    depth=d*np.cos(pitch)+h*np.sin(pitch)
    x=320+320*(p @ [np.cos(yaw),-np.sin(yaw)])/depth
    y=320-320*(h*np.cos(pitch)-d*np.sin(pitch))/depth
    lip=y[:,0]+(324-x[:,0])*np.diff(y)[:,0]/np.diff(x)[:,0]
    assert np.max(abs(lip-[491,440,397,360,327,298,273,251,231,213,197,182,168]))<5
    assert np.max(abs(x[0]-[312,511]))<6


def check_wood(by):
    route=['osm_599997426.0','LN109:0','LN109:1','osm_599997426.1:1','osm_599997426.1:2']
    assert 'osm_599997426.1:0' not in by
    assert [by[k]['steps'] for k in route[:4]]==[52,4,17,34]
    # F039, F042 and F044: check the projected top lips, including
    # the longer treads. The flight runs downhill in storage order.
    upper=np.array(by[route[0]]['rows'])
    for x,y,z,heading,start,lips in [
        (372.927,347.579,56.105,321.13,24,[620,552,496,460,428,400]),
        (374.23,343.455,54.035,315.057,37,[588,520,461,421,389,366]),
        (375.78,338.614,51.662,336.156,52,[514,459,412,380,353,330])]:
        a=np.deg2rad(heading)
        idx=start-np.arange(len(lips))
        depth=(upper[idx,:2]-[x,y]) @ [np.sin(a),np.cos(a)]
        assert np.all(depth>0) and np.all(upper[idx,7])
        assert np.max(abs(320+320*(z-upper[idx-1,2])/depth-lips))<16
    from survey import terrain
    for key in route[2:4]:
        r=np.array(by[key]['rows'])
        assert np.max(abs(r[:,2]-terrain(*r[:,:2].T)))<.5
        assert np.all(np.diff(r[:,2])<=0)
    gate=np.array(by[route[3]]['rows'])
    assert np.sum(gate[(gate[:,1]>306)&(gate[:,1]<313.3),7])>=8
    # F062 h000: left and right ends of the projected upper edges,
    # plus the bottom of the short faces on the four closest steps.
    a=np.deg2rad(345.63)
    faces=by[route[3]]['riser_m']
    for i,x,y,base in [(-4,[395,252],[582,545],[596,558]),(-5,[373,273],[478,461],[486,469]),
                       (-6,[363,285],[425,408],[433,416]),(-7,[355,290],[389,380],[396,386]),
                       (-8,[350,297],[357,350],None)]:
        bank=gate[i,3:7].reshape(2,2)-[390.595,304.345]
        depth=bank @ [np.sin(a),np.cos(a)]
        px=320+320*(bank @ [np.cos(a),-np.sin(a)])/depth
        foot=320+320*(41.216-gate[i,2])/depth
        top=foot-320*faces[i]/depth
        assert max(abs(px-x))<8 and max(abs(top-y))<10
        if base is not None:
            assert max(abs(foot-base))<10 and max(foot-top)<18
        assert top[0]>top[1]
    assert gate[-1,2]==by[route[4]]['rows'][1][2]==39.49
    for k,l in zip(route,route[1:]):
        assert by[k]['nodes'][1]==by[l]['nodes'][0]
        if k!=route[3]:
            assert by[k]['rows'][-1][:7]==by[l]['rows'][0][:7]
    fan=by[route[3]]
    for p,q in zip(fan['paving'],np.roll(fan['paving'],-1,axis=0)):
        v=np.array([p,q])-fan['paving_center']
        assert np.linalg.det(v[:,:2])<0 and np.linalg.norm(np.linalg.solve(v[:,:2],v[:,2]))<.34
    for r,i in [(gate[-2],5),(by[route[4]]['rows'][1],1),(by['osm_683812578.0']['rows'][-2],3)]:
        assert fan['paving'][i][2]==r[2]==fan['paving'][(i+1)%6][2]
    plaza=sh.Polygon(np.array(fan['paving'])[:,:2])
    parts=[plaza]
    for k in route+['osm_683812578.0']:
        e=by[k]
        r=bands(e)
        if e.get('shared_start'):
            assert plaza.buffer(.001).covers(r[0])
            r=r[1:]
        if e.get('shared_end'):
            end=sh.Polygon(by["osm_403822728.0:1"]["junction"]) if k==route[-1] else plaza
            assert end.buffer(.001).covers(r[-1])
            r=r[:-1]
        parts.extend(r)
    shape=sh.union_all(parts)
    assert shape.geom_type=='Polygon' and not shape.interiors
    assert abs(sum(sh.area(parts))-shape.area)<1e-6


def check_spur(by):
    stair=by['LN107:1']
    node=stair['nodes'][0]
    link=next(e for e in by.values() if e['nodes']==[node,by['w683812578-1']['nodes'][1]])
    approach=next(e for e in by.values() if e['source'].startswith('field: F062 west') and
                  e['nodes'][1]==by['w683812578-1']['nodes'][0])
    assert stair['steps']==6 and not link['steps']
    assert sum(stair['nodes'][1] in e['nodes'] for e in by.values())==1
    parts=[sh.Polygon(stair['junction'])]
    for e in [approach,by['w683812578-1'],link,stair,by['LN107:0'],by['osm_683812578.0']]:
        parts.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    shape=sh.union_all(parts)
    assert shape.geom_type=='Polygon' and not shape.interiors
    assert abs(sum(sh.area(parts))-shape.area)<1e-6


def check_forest(by):
    # At N276 the bottom tread flares into a skew apron, not into
    # overlapping ribbons. At the other end both spur margins narrow.
    assert by['LN011:1']['rows'][-1]==by['join12']['rows'][0]
    stair=by['LN011:1']
    lower=np.array(stair['rows'][-17:-1])
    lips=np.array(stair['riser_m'][-16:-1])
    # All fifteen lips are checked in original, pitched frames above.
    # Remove the drops to check the grade independent of riser heights.
    assert len(lips)==15 and np.all(lower[1:,7])
    lower[1:,2]+=np.cumsum(lips)
    assert max(ramp_grades(lower))<.30
    assert stair['side_heights'][-1]==2*[by['join12']['rows'][0][2]]
    assert stair['flush_end']
    a,b=stair['side_heights'][-2]
    z=stair['rows'][-2][2]+lips[-1]
    assert .13<z-a<.17 and 0<z-b<.04
    assert len(by['join12']['rows'])==2 and by['join12']['shared_end']
    # The rusted fence at h045/h090 leads to road32:1.
    # Check both views and the opposing white fence in check_photo_edges.
    turn=np.asarray(by['road32:1']['rows'])
    guide=sh.LineString(turn[:,:2])
    for col in (3,5):
        bank=turn[1:-1,col:col+2]
        assert guide.distance(sh.LineString(bank))>.30
    assert np.allclose(turn[1,3:7],np.ravel(by['road32:1']['junction'][:2]))
    travel=np.diff(turn[:-1,:2],axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(travel[:,1],travel[:,0])))))<np.radians(15)
    assert max(ramp_grades(turn[1:-1]))<.20
    assert by['road32:0']['rows'][0][:3]==by['road33']['rows'][0][:3]
    # The short join at the sheet metal used to lose 17 cm in 19 cm.
    for entry in (by['road32:0']['rows'][:2],by['road33']['rows'][:10]):
        dh=np.diff(np.asarray(entry)[:,2])
        assert np.all(dh*dh[0]>0) and max(ramp_grades(entry))<.25
    spur=np.array(by['road31']['rows'][1:])
    width=np.linalg.norm(spur[:,3:5]-spur[:,5:7],axis=1)
    assert .60<width.min()<.65 and .89<width.max()<.95
    for j in (3,5):
        assert np.linalg.norm(np.diff(spur[:,j:j+2],axis=0),axis=1).min()>.25
    assert np.allclose(spur[-1,3:7],[12.90,56.14,12.40,56.50])

    parts=[sh.Polygon(by[k]['junction']) for k in ('LN145','LN145:gate','road31','road32:1')]
    for key in ('LN145','LN145:gate','LN079','LN079:door','w600003126:north','LN067','road28','road29:0','road31','road32:1','join12','road32:0','road33','shade-high','shade-steps'):
        e=by[key]
        parts.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    surface=sh.union_all(parts)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(parts))-surface.area)<1e-6
    pitch237=np.array(by['shade-high']['rows'][1:])
    assert np.all(np.diff(pitch237[:,2])<0) and max(ramp_grades(pitch237))<.44
    # H180 asphalt only. The dark drain at the fence is outside the walk.
    span237=np.linalg.norm(pitch237[:,3:5]-pitch237[:,5:7],axis=1)
    assert span237[0]>1.4 and .72<min(span237)<.76 and max(span237[1:])<.83
    # N237 h090: project the separate stone and metal boundaries,
    # including their returns onto the shared apron.
    eye=(28.289930,99.415156,30.9)
    lip=np.array(by['LN145']['junction'])
    wall=photo_pixels(np.c_[lip[[4,7,8]],np.full(3,28.55)],eye,133.254518)
    assert np.max(abs(wall-[(195,595),(385,570),(399,615)]))<3
    lane=np.array(by['road29:0']['rows'])
    for col,marks in [(3,[222,233,238,240,229]),(5,[345,328,311,297,280])]:
        projected=photo_pixels(lane[1:12][:,[col,col+1,2]],eye,133.254518)
        x,y=projected[::-1].T
        assert np.all(np.diff(y)>0)
        assert max(abs(np.interp([440,390,340,300,270],y,x)-marks))<5
    for col in (0,3,5):
        v=np.diff(lane[2:25,col:col+2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(12)
    assert by['LN145']['steps']==26 and by['LN145:gate']['steps']==6
    approach,door,tip=[by[k] for k in ('LN079','LN079:door','w600003126:north')]
    assert approach['nodes'][1]==door['nodes'][0]==tip['nodes'][0]
    assert door['steps']==4 and tip['steps']==14 and tip['estimated']
    trace=next(path['pts'] for path in base['paths'] if path['id']=='w600003126')
    assert tip['rows'][-1][:2]==trace[-1]
    assert surface.covers(sh.LineString(trace[-2:]))
    assert tip['rows'][1][3:7]==door['rows'][1][5:7]+approach['rows'][-2][5:7]
    assert tip['rows'][1][2]==tip['rows'][2][2]==approach['rows'][-1][2]
    assert 'join30' not in by and 'road29:1' not in by
    fern_hub=by['shade-low']
    rim=np.array(fern_hub['paving'])
    center=np.array(fern_hub['paving_center'])
    parts=[sh.Polygon(rim[:,:2])]
    assert parts[0].contains(sh.Point(center[:2]))
    for i in range(len(rim)):
        triangle=rim[[i,(i+1)%len(rim)]]-center
        assert np.linalg.norm(np.linalg.solve(triangle[:,:2],triangle[:,2]))<.5
    for i,key in enumerate(('shade-low','road27:2','west-spur:0')):
        arm=by[key]
        first,lip=arm['rows'][:2]
        assert arm['shared_start'] and arm['nodes'][0]==fern_hub['nodes'][0]
        assert first[:3]==center.tolist() and arm['mouth']==2*i
        assert lip[3:7]==rim[2*i:2*i+2,:2].flatten().tolist()
        assert lip[2]==rim[2*i,2]==rim[2*i+1,2]
        assert parts[0].buffer(.001).covers(sh.LineString([center[:2],lip[:2]]))
    for key in ('road27:2','join8','shade-low'):
        r=np.array(by[key]['rows'])
        assert np.all(np.abs(np.diff(r[:,2]))<.5*np.linalg.norm(np.diff(r[:,:2],axis=0),axis=1))
    for key in ('LN061','west-spur:0','road27:2','join8','shade-low'):
        edge=by[key]
        parts.extend(bands(edge)[int(edge.get('shared_start',False)):])
    surface=sh.union_all(parts)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(parts))-surface.area)<1e-6
    fern=np.array(by['LN061']['rows'])
    lip=np.flatnonzero(fern[:,7])[0]
    for col in (0,3,5):
        v=np.diff(fern[lip-2:lip+2,col:col+2],axis=0)
        assert np.linalg.norm(v[1])>.15 and np.all(np.sum(v[1:]*v[:-1],axis=1)>0)
    assert by['west-spur:0']['rows'][-1][:7]==by['LN061']['rows'][0][:7]
    assert all(by[k]['steps']==0 for k in ('road27:2','join8','shade-low'))
    assert 'join19' not in by and 'join76' not in by
    apron=by['shade-apron']
    ring=apron['paving']
    parts.extend(sh.Polygon(np.array([apron['paving_center'],a,b])[:,:2])
                 for a,b in zip(ring,ring[1:]+ring[:1]))
    for key in ('shade-middle','shade-wood','shade-landing'):
        parts.extend(bands(by[key]))
    surface=sh.union_all(parts)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(parts))-surface.area)<1e-6
    assert by['shade-wood']['steps']==18
    parts=[sh.Polygon(by['LN069']['junction'])]
    for key in ('LN069','LN130','side12','w600003126-0'):
        parts.extend(bands(by[key])[1:])
    surface=sh.union_all(parts)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(parts))-surface.area)<1e-6
    assert not by['LN130']['rows'][-1][7]
    assert 'join52' not in by
    parts=[sh.Polygon(by['road10:1']['junction'])]
    for key in ('road10:0','road10:1','w683814427-0'):
        parts.extend(bands(by[key])[1:])
    surface=sh.union_all(parts)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(parts))-surface.area)<1e-6
    assert not by['w683814427-0']['rows'][-1][7]
    flight=by['road11']
    assert flight['steps']==102 and 'road19:10' not in by
    parts=[sh.Polygon(flight['junction'])]
    for key in ('road11','road12','road13','road17:3'):
        edge=by[key]
        parts.extend(bands(edge)[int(edge.get('shared_start',False)):])
    surface=sh.union_all(parts)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(parts))-surface.area)<1e-6
    r=np.array(flight['rows'][1:])
    widths=np.linalg.norm(r[:,3:5]-r[:,5:7],axis=1)
    assert min(widths)>.59 and max(widths)<1.25
    noses=r[:,7]>0
    for i in [3,5]:
        depth=np.linalg.norm(np.diff(r[noses,i:i+2],axis=0),axis=1)
        assert min(depth)>.18
    assert flight['rows'][-1][:7]==by['road13']['rows'][0][:7]


def check_arcade_walk(by):
    # N378 looks through the crossing, as does the straight GSI
    # alignment behind the arcade. Test the walk line and both banks.
    for k in ('road59','road86'):
        r=np.array(by[k]['rows'])
        v=np.diff(r[:,:2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(.5)
    alley=np.array(by['road59']['rows'][1:26])
    assert min(np.linalg.norm(alley[:,3:5]-alley[:,5:7],axis=1))>1.85
    for j in (3,5):
        v=np.diff(alley[:,j:j+2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(4)

    north,south=by['road53:doors'],by['road53:2']
    assert north['shared_start'] and south['shared_end']
    assert north['rows'][-1]==south['rows'][0]
    assert north['bank_cuts'][-1]==south['bank_cuts'][0]
    turns=[*bands(north)[1:],*bands(south)[:-1]]
    approach,north_arm=by['road55:0'],by['road55:shutter']
    assert approach['shared_start'] and north_arm['shared_end']
    assert approach['flush_end'] and north_arm['flush_start']
    assert approach['nodes'][1]==north_arm['nodes'][0]
    assert approach['rows'][-1]==north_arm['rows'][0]
    turns.extend(bands(approach)[1:])
    turns.extend(bands(north_arm)[:-1])
    for key in ('road54','road61','road62'):
        edge=by[key]
        assert edge['shared_start'] and edge['shared_end']
        turns.extend(bands(edge)[1:-1])
    drain=np.array(by['road62']['rows'][-6:-1])[:,5:7]
    line=sh.LineString(drain[[0,-1]])
    assert max(line.distance(sh.Point(q)) for q in drain)<.01
    turns.extend(sh.Polygon(by[k]['junction']) for k in ('road54','road61'))
    joined=sh.union_all(turns)
    assert joined.geom_type=='Polygon' and not joined.interiors
    assert abs(sum(sh.area(turns))-joined.area)<1e-6

    parts=[sh.Polygon(np.array(by[k]['paving'])[:,:2]) for k in ('road50','road57:0','road69:2','road52:0','road52:1','station:plaza')]
    parts.extend(bands(by['park:exit']))
    for key in ('road57:1','road60','road52:0','road52:1','road58:0','road58:1','road58:2',
                'road53:doors','road53:2','road51:0','road59','road61'):
        e=by[key]
        parts.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        if 'junction' in e:parts.append(sh.Polygon(e['junction']))
    # Retain the sub-millimetre cuts at the shop and both returns.
    surface=sh.union_all(parts,grid_size=1e-7)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(parts))-surface.area)<1e-6
    for e in by.values():
        if e.get('on_paving')=='road50':
            assert surface.buffer(.001).covers(sh.union_all(bands(e))),e['id']
    plaza=by['station:plaza']
    assert plaza['nodes'][0]==by['station-s']['nodes'][1]
    assert set(plaza['nodes']).isdisjoint(by['park:exit']['nodes'])
    hall=np.asarray(by['station-s']['rows'])
    assert by['station-s']['rows'][-1]==plaza['rows'][0]
    widths=np.linalg.norm(hall[:,3:5]-hall[:,5:7],axis=1)
    assert 2.7<widths[17]<2.9 and 9.5<widths[-1]<9.8
    assert max(widths)>10 and sh.union_all(bands(by['station-s'])).contains(sh.Point(64.95,-46.68))
    ring=plaza['paving']
    area=sh.Polygon(np.asarray(ring)[:,:2])
    assert plaza['on_paving']==plaza['id'] and area.buffer(.001).covers(sh.union_all(bands(plaza)))
    assert 'on_paving' not in by['park:exit']
    assert area.covers(sh.LineString([(74,-55),(78.7,-53.7),(96,-48)]))
    assert area.intersection(sh.union_all(bands(by['park:exit']))).area<1e-6
    assert area.intersection(sh.union_all(bands(by['station-s']))).area<1e-6
    for a,b in zip(ring,ring[1:]+ring[:1]):
        t=np.array([plaza['paving_center'],a,b])
        delta=t[1:]-t[0]
        assert np.linalg.det(delta[:,:2])<0
        assert np.linalg.norm(np.linalg.solve(delta[:,:2],delta[:,2]))<.10
    apron=np.array(by['road52:0']['paving'])
    assert apron[1,:2].tolist()==[115.93,-23.47]
    assert sh.Polygon(apron[:,:2]).contains(sh.Point(116.05,-24.22))
    rail=np.asarray(by['w465893695-0:1']['rows'])
    rail=rail[(rail[:,0]>124.8)&(rail[:,0]<129.3)]
    assert len(rail)>8
    for j in (0,3,5):
        v=np.diff(rail[:,j:j+2],axis=0)
        assert np.max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(4)
    market=by['road69:2']
    outline=sh.Polygon(np.array(market['paving'])[:,:2])
    faces=[]
    for a,b in zip(market['paving'],market['paving'][1:]+market['paving'][:1]):
        t=np.array([market['paving_center'],a,b])
        faces.append(sh.Polygon(t[:,:2]))
        gradient=np.linalg.solve(np.c_[t[:,:2],np.ones(3)],t[:,2])[:2]
        assert np.linalg.norm(gradient)<.065
    assert abs(sum(sh.area(faces))-outline.area)<1e-6
    for e in by.values():
        if e.get('on_paving')=='road69:2':
            assert outline.buffer(.001).covers(sh.union_all(bands(e))),e['id']
    panels=[outline,*bands(by['road60'])[1:-1],*bands(by['road71'])[1:-1],*bands(by['road69:0'])[1:-1]]
    area=sh.union_all(panels)
    assert area.geom_type=='Polygon' and not area.interiors
    assert abs(sum(sh.area(panels))-area.area)<1e-6
    for a,b in [('w533075207-0','w533075210-0'),('w533075210-0','w533075210-1:0'),
                ('w465893695-0:0','w465893695-0:park'),
                ('w465893695-0:park','w465893695-0:1'),('w465893695-0:1','w558519991-0'),
                ('w558519991-0','park:exit')]:
        assert by[a]['rows'][-1][:3]==by[b]['rows'][0][:3]
    assert by['w558519991-0']['rows'][-1]==by['park:exit']['rows'][0]


def check_market_bridge(by):
    deck,stair,path=[by[k] for k in ('bridge','bridge-s','arcade-bridge')]
    assert deck['rows'][-1]==stair['rows'][0] and stair['rows'][-1]==path['rows'][0]
    assert deck['layer']==stair['layer']==1 and not path['layer']
    r=np.array(stair['rows'])
    assert stair['steps']==40 and not r[13:15,7].any()
    assert np.allclose(r[12:15,2],7.748)
    for j in (3,5):
        going=np.linalg.norm(np.diff(r[:,j:j+2],axis=0),axis=1)
        assert np.allclose(going[1:12],.2857,atol=.002)  # hidden upper flight
        assert .94<going[28]<1.09
        assert np.all((going[15:28]>.25)&(going[15:28]<.31))
        assert np.all((going[29:42]>.25)&(going[29:42]<.31))
        assert np.min(np.linalg.norm(r[:,j:j+2]-r[:,:2],axis=1))>1.24
    delta=np.diff(r[:17,:2],axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(delta[:,1],delta[:,0])))))<np.radians(5)
    # N301 sees the first fourteen top edges. For a descending strip
    # the top is at the previous row's height, not at the stored foot.
    near=r[42:28:-1].copy()
    near[:,2]=r[41:27:-1,2]
    (a,b),(c,d)=[photo_pixels(near[:,[j,j+1,2]],(265.8315,68.6625,4.8881),
                             -1.9383,0).T for j in (5,3)]
    trace=b+(350-a)*(d-b)/(c-a)
    marks=[364,358,352,346.2,341,336,331.55,327,322.75,318.2,314.2,310.95,307.2,303.8]
    assert max(abs(trace-marks))<2
    # N198 approach stays narrow until the lookout. Check both curved
    # margins independently, excluding the guide inside the parking plaza.
    walkway=np.array(deck['rows'][1:])
    widths=np.linalg.norm(walkway[:,3:5]-walkway[:,5:7],axis=1)
    distance=np.r_[0,np.cumsum(np.linalg.norm(np.diff(walkway[:,:2],axis=0),axis=1))]
    assert widths[distance<8.5].max()<3 and 7.3<max(widths)<8.1
    assert 13.5<distance[np.argmax(widths)]<15.5
    for j in (0,3,5):
        delta=np.diff(walkway[:,j:j+2],axis=0)
        heading=np.unwrap(np.arctan2(delta[:,1],delta[:,0]))
        assert np.max(np.abs(np.diff(heading)))<np.deg2rad(10)
    # Check the complete swept surfaces under the upper flight, not
    # just the projected crossing of the road and bridge centerlines.
    road=by['road71']
    base=sh.Polygon(np.array(by['road69:2']['paving'])[:,:2])
    for i,face in enumerate(bands(stair)):
        floor=max(row[2] for row in by['road69:2']['paving']) if face.intersects(base) else 0
        for j in np.flatnonzero(sh.intersects(bands(road)[1:-1],face)):
            floor=max(floor,road['rows'][j+1][2],road['rows'][j+2][2])
        if floor:assert min(r[i:i+2,2])-floor>2.1
    main=by['road70']
    lane=by['camera-lane']
    assert lane['nodes']==[by['w1463673882-2']['nodes'][1],main['nodes'][0]]
    assert lane['steps']==4 and lane['layer']==0
    for i,owner,j,k in [(1,by['road69:2'],7,6),(-2,main,13,14)]:
        a,b=[owner['paving'][n] for n in (j,k)]
        assert min(j,k) not in owner['paving_sides']
        assert lane['rows'][i][3:7]==a[:2]+b[:2]
        assert lane['side_heights'][i]==[a[2],b[2]]
    passage=sh.union_all(bands(lane)[1:-1])
    for i,face in enumerate(bands(stair)):
        if i==len(r)-2:
            assert (face & passage).equals(sh.Point(r[-1,5:7]))
            assert lane['side_heights'][-2][0]==r[-1,2]
        elif face.intersects(passage):
            assert min(r[i:i+2,2])-max(row[2] for row in lane['rows'])>2.1
    polygon=sh.Polygon(np.array(main['paving'])[:,:2])
    assert main['paving'][12][:2]+main['paving'][13][:2]==stair['rows'][-1][3:7]
    pieces=[]
    for shade,face in main['paving_panels']:
        for k in range(1,len(face)-1):
            tri=np.array([face[0],face[k],face[k+1]])
            delta=tri[1:]-tri[0]
            assert np.linalg.norm(np.linalg.solve(delta[:,:2],delta[:,2]))<.08,tri
            pieces.append(sh.Polygon(tri[:,:2]))
    assert sh.union_all(pieces).symmetric_difference(polygon).area<1e-7
    assert abs(sh.area(pieces).sum()-polygon.area)<1e-7
    for edge in (path,main):
        assert polygon.buffer(.001).covers(sh.union_all(bands(edge)))
    front=(np.asarray(by['road72']['rows'])[:,5:7]-[278.6,78])@np.array([[.9285,-.3714],[.3714,.9285]])
    shops=front[(front[:,0]>-4.7)&(front[:,0]<8),1]
    assert len(shops)>24 and 3.3<min(shops)<3.6 and 4.2<max(shops)<4.4
    assert np.abs(np.diff(shops)).max()<.45
    panels=[polygon,*bands(by['road69:0'])[1:-1],*bands(by['road72'])[-12:-1],
            *bands(by['road83'])[-12:-1]]
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(panels))-surface.area)<1e-6


def check_rail_walk(by):
    alley=by['road75:2']
    ring=sh.Polygon(np.array(alley['paving'])[:,:2])
    panels=[ring,sh.Polygon(np.array(by['road69:2']['paving'])[:,:2])]
    for key in ('road71','road74','road75:0'):
        e=by[key]
        assert e['shared_start'] and e['shared_end']
        panels.extend(bands(e)[1:-1])
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(panels))-surface.area)<1e-6
    path=by['w1463673882-2']
    assert path['nodes']==[alley['nodes'][0],by['w1463673882-3']['nodes'][0]]
    for guide in (path,alley):
        assert surface.buffer(.001).covers(sh.union_all(bands(guide))),guide['id']


def check_rail_square(by):
    # Both crossings and the adjacent market apron bound the traffic island.
    ids=['rail10:cross','osm_1384191899.0:0','osm_1384191899.0:outer',
         'osm_1151224315.0:2','osm_1151227572.0:island','osm_123167427.0:0',
         'osm_123166752.0:2','osm_1458383970.0']
    nodes={n for key in ids for n in by[key]['nodes']}
    panels=[]
    for e in by.values():
        if not nodes.intersection(e['nodes']):continue
        if 'junction' in e:panels.append(sh.Polygon(e['junction']))
        if 'paving' in e:panels.append(sh.Polygon(np.array(e['paving'])[:,:2]))
        if 'on_paving' in e:
            slab=by[e['on_paving']]['paving']
            assert sh.Polygon(np.array(slab)[:,:2]).covers(sh.union_all(bands(e))),e['id']
        else:
            panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and len(surface.interiors)==1
    assert sh.Polygon(surface.interiors[0]).contains(sh.Point(852,604))
    assert abs(sum(sh.area(panels))-surface.area)<1e-6
    # GSI measures the full road reserve here, not the carriageway.
    west=by['osm_680062761.0:7']['rows'][1:]
    road=by['osm_216643644.0']['rows'][-2::-1]
    east_walk=by['osm_1151224315.0:outer']['rows'][2:]
    for a,b,c in zip(west,road,east_walk,strict=True):
        assert a[5:7]==b[5:7] and b[3:5]==c[3:5] and a[2]==b[2]==c[2]
    for rows,j,p,q in [(west,3,[856.576,638.802],[869.709,656.856]),
                       (east_walk,5,[867.891,629.589],[878.223,644.178])]:
        end=rows[-1][j:j+2]
        assert end[1]==640 and sh.LineString([p,q]).distance(sh.Point(end))<.001
    rail=next(t for t in east['railways'] if t['id']=='gsi_rail_10')
    under=by['osm_1384191899.0:1']
    assert rail['elevated'] and under['layer']==-1 and under['kind']=='지하도'
    assert sh.LineString(rail['pts']).crosses(sh.union_all(bands(under)[1:]))
    assert under['rows'][-1]==by['osm_1384191899.0:outer']['rows'][0]
    assert by['osm_1151224315.0:2']['rows'][-1]==by['osm_1151224315.0:outer']['rows'][0]


def check_market_block(by):
    # Subtract the shared driving and pedestrian guides. The only opening
    # inside the block is the shop parcel containing EPB_0512.
    drive,walk=[by['market919:'+k] for k in ('street','walk')]
    assert drive['nodes'][0]==walk['nodes'][0]==by['osm_123166756.0:0']['nodes'][0]
    for arm in (drive,walk):
        assert arm['rows'][-1][3:7:2]==[930.,930.]
    banks=np.array(drive['rows'])[1:]
    assert not banks[:,8].any()
    line=sh.LineString([(918.797,583.221),(930,570.044)])
    assert sh.LineString(np.array(drive['rows'])[:,:2]).hausdorff_distance(line)<.7
    # Measure across the road even where the boundary cuts it obliquely.
    across=(banks[:,3:5]-banks[:,5:7])@np.array([.7546,.6562])
    assert np.all((across>4.9)&(across<5.1))
    junctions={n for key in ('osm_123166756.0:0','osm_123167178.0:7','osm_123166756.0:2',
                            'osm_1151227576.0:1','osm_1151227577.0:1',
                            'osm_1151227571.0:0','osm_1151227571.0:2','gsi_rdcl_211.0:0')
               for n in by[key]['nodes']}
    panels=[]
    for e in by.values():
        if not junctions.intersection(e['nodes']):continue
        if 'junction' in e:panels.append(sh.Polygon(e['junction']))
        if 'paving' in e:panels.append(sh.Polygon(np.array(e['paving'])[:,:2]))
        if 'on_paving' in e:
            deck=by[e['on_paving']]['paving']
            assert sh.Polygon(np.array(deck)[:,:2]).covers(sh.union_all(bands(e)))
            assert all(r[2]==deck[0][2] for r in e['rows'])
        else:
            panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and len(surface.interiors)==1
    assert sh.Polygon(surface.interiors[0]).contains(sh.Point(886,594))
    assert surface.covers(sh.LineString([(856.41,594.536),(854,593),(851,591)]))
    assert surface.contains(sh.Point(858,589))
    limit=np.array(by['osm_123166638.0']['rows'])
    assert np.all(limit[:,[3,5]]<=930)
    assert np.array_equal(limit[0,3:7],[930,527.376,930,539.942])
    assert abs(sum(sh.area(panels))-surface.area)<1e-6
    lane=by['osm_123166706.0:2']['rows'][1:-1][::-1]
    west=by['osm_1151227572.0:0']['rows'][1:1+len(lane)]
    east=by['osm_1151224315.0:0']['rows'][1:-1]
    for r,w,e in zip(lane,west,east,strict=True):
        assert r[2]==w[2]==e[2] and r[5:7]==w[5:7] and r[3:5]==e[3:5]


def check_stone_forks(by):
    assert not any(f'gsi_rdcl_79.0:{n}' in by for n in range(3))
    assert 'gsi_rdcl_79.0:3' in by
    assert not by['osm_403822729.0:1']['steps']
    assert not by['osm_1033108545.0:8']['steps']
    # F145 eastward. Equal XYZ at every shared cut and a separate check
    # against the house-side GSI boundary, including the turn at x=580.65.
    walk=by['osm_1463673880.0:4']
    carriage=by['osm_1033108545.0:9']
    cuts=np.array(walk['rows'][2:-2])
    street=np.array(carriage['rows'][2:2+len(cuts)])
    assert np.array_equal(cuts[:,[3,4,2]],street[:,[5,6,2]])
    boundary=sh.LineString([(506.96,206.86),(580.65,248.36),(588.,252.85)])
    assert np.max(sh.distance(sh.points(cuts[:,5:7]),boundary))<.001
    assert cuts[0,5]<516 and cuts[-1,5]>585
    assert sh.Polygon(np.array(walk['paving'])[:,:2]).area>.3
    assert sh.Polygon(np.array(by['osm_308674457.0:0']['paving'])[:,:2]).is_valid
    assert by['osm_403817511.0:0']['steps']==15
    # RDCL 79 between the stairheads: both 2221 banks, not the
    # oblique line between the two offset approach vertices.
    lower,upper=[by[f'osm_403817511.0:{i}']['rows'] for i in (1,2)]
    assert lower[-1]==upper[0]
    bank=np.array(lower[1:]+upper[1:-1])
    assert np.all(bank[1:-1,8]==0) and not bank[:,7].any()
    width=np.linalg.norm(bank[1:-1,3:5]-bank[1:-1,5:7],axis=1)
    assert 1.99<min(width)<2.02 and 2.06<max(width)<2.09
    assert np.all(np.diff(width)>0) and max(ramp_grades(bank))<.24
    yard=by['stone:yard']
    a,b=[by['osm_403822729.0:'+k] for k in ('0','bank')]
    assert a['nodes'][1]==yard['nodes'][0]==b['nodes'][0]
    assert a['rows'][-1][:3]==yard['rows'][0][:3]==b['rows'][0][:3]
    assert yard['rows'][-1][3:7]==[662.471,423.246,661.87,421.767]
    alley=np.array(yard['rows'][1:])
    assert not alley[:,7].any() and np.all(np.diff(alley[:,2])<=0)
    for col,p in [(3,[646.335,433.638]),(5,[645.359,432.646])]:
        margin=sh.LineString([p,alley[-1,col:col+2]])
        assert max(margin.distance(sh.Point(r)) for r in alley[:,col:col+2])<.003
    panels=[sh.Polygon(yard['junction']),*bands(yard)[1:],*bands(a)[-8:-1],*bands(b)[1:8]]
    joint=sh.union_all(panels)
    assert joint.geom_type=='Polygon' and not joint.interiors
    assert abs(sum(sh.area(panels))-joint.area)<1e-6
    stairs=np.array(b['rows'])
    assert np.array_equal(stairs[-2,3:7],[702.485,380.939,701.023,379.205])
    lower=stairs[(stairs[:,0]>696)&(stairs[:,7]==1)]
    assert len(lower)==16 and lower[0,0]>698.4
    # Sample by horizontal position so a dense cluster of stair noses
    # cannot conceal the former 2 m error at the foot of the upper run.
    from scipy.ndimage import map_coordinates
    bank=stairs[(stairs[:,0]>670.5)&(stairs[:,0]<694)]
    assert np.all(np.diff(bank[:,0])>0)
    assert np.allclose(bank[:,:2],(bank[:,3:5]+bank[:,5:7])/2,atol=.001,rtol=0)
    x=np.arange(671.,693.,.1)
    y=np.interp(x,bank[:,0],bank[:,1])
    with np.load(Path(__file__).parents[1]/'world/data/east_pagoda/dem.npz') as data:
        h=map_coordinates(data['h']*.01,[y-100,x-370],order=1)
    err=np.abs(bank[np.searchsorted(bank[:,0],x,side='right')-1,2]-h)
    assert np.median(err)<.15 and err.max()<.65
    shelf=bank[(bank[:,0]>684.8)&(bank[:,0]<685.6)]
    assert len(shelf)>=2 and not shelf[:,7].any()
    switch=np.array(by['osm_234829116.0:0']['rows'])
    assert switch[:,0].min()<597 and switch[:,0].max()>601.4
    assert switch[-1,1]>472 and np.all(np.diff(switch[:,2])>=0)
    for z in (44.22,47.23):
        assert sum(switch[:,2]==z)>=4
    side=by['ridge:blind']
    assert side['nodes'][0]==by['osm_665815456.0:0']['nodes'][1]
    assert np.allclose(side['rows'][-1][3:7],[612.46,527.07,612.236,524.858])
    # The east path descends south first and turns back into the gap.
    hairpin=np.array(by['osm_1463675969.0']['rows'])
    # At the surveyed return the outer margin is longer. Preserve the
    # inside point, but keep the extra length off the treads.
    flat=hairpin[hairpin[:,2]==19.18]
    assert np.any(np.all(flat[:,3:5]==[692.066,544.083],axis=1))
    assert np.any(np.all(flat[:,5:7]==[691.594,541.992],axis=1))
    assert flat[:,7].sum()==1
    lips=hairpin[(hairpin[:,7]==1)&(hairpin[:,2]>=17.27)]
    assert len(lips)==23
    for flight in (lips[:11],lips[11:]):
        banks=flight[:,3:7].reshape(-1,2,2)
        gaps=np.linalg.norm(np.diff(banks,axis=0),axis=2)
        assert gaps.min()>.20 and gaps.max()<.33
        assert np.max(np.linalg.norm(banks[:,0]-banks[:,1],axis=1))<1.22
    assert hairpin[:,1].min()<543.5 and hairpin[hairpin[:,0]>695,1].max()>547
    assert by['return:west']['nodes'][0]==by['osm_1463675969.0']['nodes'][0]
    upper=np.array(by['back:top']['rows'])
    lips=upper[upper[:,7]==1]
    for side in (3,5):
        assert np.min(np.linalg.norm(np.diff(lips[:,side:side+2],axis=0),axis=1))>.2
    # Two distinct south-facing mouths. The upper one is a dead end.
    upper=by['back:stone']['rows'][-1][:3]
    side=by['osm_234829116.0:1']['rows']
    outlet=by['osm_123167321.0:4']['rows']
    link=by['back:drop']['rows']
    assert upper==by['back:blind']['rows'][0][:3]==link[0][:3]==[635.44,488.35,38.499]
    assert side[-1][:3]==outlet[0][:3]==link[-1][:3]==[638.10,486.91,37.699]
    assert [r[7] for r in link]==[0,0,1,1,1,1,1,0,0]
    circuit=['back:lower','back:garden','back:top','osm_403817509.0','osm_123167321.0:4','back:drop','back:stone']
    ring=nx.Graph([by[k]['nodes'] for k in circuit])
    assert nx.is_connected(ring) and len(ring)==7 and all(n==2 for _,n in ring.degree)
    ridge=np.array(by['osm_308828080.0:0']['rows'])
    run=ridge[(ridge[:,0]>655.6)&(ridge[:,0]<670)]
    assert len(run)==35 and (np.diff(run[:,3:7],axis=0)>0).all()
    assert np.min(np.linalg.norm(run[:,3:7]-[659.912,553.329,662.144,552.125],axis=1))<.01
    cross=np.array(by['osm_308828080.0:2']['rows'])
    assert not cross[cross[:,0]<735,7].any()
    assert cross[cross[:,0]>735,7].any()
    assert by['cross:door']['rows'][-1][1]>530
    assert by['cross:porch']['nodes'][0]==by['osm_599997419.0']['nodes'][1]
    assert not by['osm_403817509.0']['steps']
    for i in range(3):
        r=np.array(by[f'osm_403817508.0:{i}']['rows'])
        widths=np.linalg.norm(r[1:-1,3:5]-r[1:-1,5:7],axis=1)
        assert widths.min()>1.9 and np.ptp(widths)>.15
    # At the garden elbow the old short bank turned back on itself
    # before reaching the narrow alley. Check both margins and the walk.
    garden=np.asarray(by['osm_403822731.0:1']['rows'])
    i,j=[np.argmin(np.linalg.norm(garden[:,:2]-p,axis=1))
         for p in [(722.585,522.047),(721.439,523.949)]]
    for key,section,margin in [('osm_123167321.0:3',slice(59,73),1.05),
                               ('osm_403822729.0:bank',slice(49,63),.29)]:
        run=np.asarray(by[key]['rows'][section])
        v=np.diff(run[:,:2],axis=0)
        assert np.max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(12)
        for col in (3,5):
            assert np.min(np.linalg.norm(run[:,:2]-run[:,col:col+2],axis=1))>margin
    # Check the full straight reach between the two house outlines.
    slot=np.asarray(by['osm_308828080.0:3']['rows'][41:82])
    east=np.interp(slot[:,4],[520.908,547.223],[766.533,771.197])
    west=np.interp(slot[:,6],[520.404,527.162,545.975],[765.305,765.976,769.237])
    assert max(abs(slot[:,3]-east))<.002 and max(abs(slot[:,5]-west))<.002
    mouth=np.asarray(by['osm_1463675969.0']['rows'][-20:])
    assert np.linalg.norm(mouth[-5,3:5]-mouth[-5,5:7])<1.10
    for trace in (slot,mouth):
        v=np.diff(trace[:,:2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(6)
        for col in (3,5):
            assert min(np.linalg.norm(trace[:-1,:2]-trace[:-1,col:col+2],axis=1))>.38
    # Do not follow the midpoint into the side streets or the hill recess.
    for run,margin in [(garden[:i+1],1.1),
                       (np.asarray(by['osm_1033108545.0:4']['rows'][:-1]),2.8),
                       (np.asarray(by['osm_234829114.0']['rows'][12:]),2.0)]:
        v=np.diff(run[:,:2],axis=0)
        assert np.max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(5)
        for col in (3,5):
            assert np.min(np.linalg.norm(run[1:-1,:2]-run[1:-1,col:col+2],axis=1))>margin
    turn=garden[i-1:j+2]
    assert len(turn)>3 and max(ramp_grades(turn))<.09
    for col in (0,3,5):
        v=np.diff(turn[:,col:col+2],axis=0)
        delta=np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))
        assert np.min(np.linalg.norm(v,axis=1))>.03
        assert np.max(abs(delta))<np.radians(13)
        assert np.max(delta)<np.radians(5)
    for col,tip,limit in [(3,(720.044,521.170),.42),(5,(721.625,523.273),.15)]:
        assert sh.LineString(turn[:,col:col+2]).distance(sh.Point(tip))<limit
    for links in (['osm_403822729.0:1'],
                  ['osm_123167321.0:4','osm_403817508.0:1','osm_403817508.0:2',
                   'osm_234829116.0:0','osm_665815456.0:0','back:stone'],
                  ['back:lower','back:top'],
                  ['osm_599997417.0:yard'],
                  ['osm_123167427.0:1','osm_123167427.0:under','osm_123167427.0:exit',
                   'osm_123167427.0:2','osm_454313736.0:0'],
                  ['osm_1463675535.0:1','osm_1463675535.0:2'],
                  ['osm_1306592138.0','osm_1306592139.0:1','osm_1306592139.0:0'],
                  ['osm_403822731.0:2','osm_308828080.0:2','cross:garden','osm_679798406.0:0'],
                  ['osm_403822732.0:1','return:lane'],
                  ['osm_308674457.0:0','osm_403817511.0:0','osm_403817511.0:2','osm_680062761.0:1']):
        nodes={n for key in links for n in by[key]['nodes']}
        panels=[]
        for e in by.values():
            if not nodes.intersection(e['nodes']):continue
            if 'paving' in e:panels.append(sh.Polygon(np.array(e['paving'])[:,:2]))
            if 'junction' in e:panels.append(sh.Polygon(e['junction']))
            panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        p=sh.union_all(panels)
        assert p.geom_type=='Polygon' and not p.interiors
        assert abs(sum(sh.area(panels))-p.area)<1e-6


def check_north_bank(by):
    bank=by['gsi_rdcl_227.0']
    assert bank['rows'][0]==by['join107']['rows'][-1]
    assert bank['steps']==2 and bank['estimated']
    assert bank['rows'][-1][3:7]==[699.554,402.267,700.405,403.503]
    surveyed=np.array([r for r in bank['rows'] if not r[8]])
    assert len(surveyed)>=15
    for col,coords in [(3,[(725.029,431.372),(708.612,408.865),(703.495,402.798),(701.662,401.183),(699.554,402.267)]),
                       (5,[(723.181,431.230),(706.761,408.968),(701.519,403.023),(700.405,403.503)])]:
        margin=sh.LineString(coords)
        assert max(margin.distance(sh.Point(p)) for p in surveyed[:,col:col+2])<.001
    apron=by['osm_234829115.0:0']
    flight=by['osm_234829115.0:1']
    assert not apron['steps'] and flight['steps']==21
    assert by['osm_1458383971.0']['steps']==9
    assert not any(by[f'osm_680062761.0:{k}']['steps'] for k in (3,4))
    r=np.array(flight['rows'])
    assert np.array_equal(r[1,3:7],[733.106,425.317,734.441,427.417])
    assert r[0,2]==6.55 and np.all(r[-4:,2]==10)
    assert np.allclose(np.diff(r[:,2])[r[1:,7]==1],[.17]*15+[.15]*6)
    # Include all incoming strips. Only the sloping verge between the
    # high footpath and carriageway should be outside the joined surface.
    ids=['osm_234829115.0:1','osm_123166675.0:1','osm_1458383969.0',
         'osm_1458383971.0','osm_123166752.0:2','join107']
    nodes={n for key in ids for n in by[key]['nodes']}
    panels=[]
    for e in by.values():
        if not nodes.intersection(e['nodes']):continue
        if 'junction' in e:panels.append(sh.Polygon(e['junction']))
        if 'paving' in e:panels.append(sh.Polygon(np.array(e['paving'])[:,:2]))
        panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and len(surface.interiors)==1
    assert sh.Polygon(surface.interiors[0]).area>100
    assert abs(sum(sh.area(panels))-surface.area)<1e-6


def check_diagonal(by):
    lane=by['osm_308674483.0:1']
    rows=np.array(lane['rows'][1:-1])
    width=np.linalg.norm(rows[:,3:5]-rows[:,5:7],axis=1)
    turn=np.argmin(width)
    assert np.allclose(rows[turn,3:5],[754.999,382.456])
    assert 1.47<width[turn]<1.50 and min(width[0],width[-1])>1.70
    grade=-np.diff(rows[:,2])/np.linalg.norm(np.diff(rows[:,:2],axis=0),axis=1)
    assert np.all((grade>0)&(grade<.12)) and grade[:12].mean()>.095
    panels=[]
    for e in by.values():
        if '483 diagonal' not in e['source'] and e['id'] not in ('osm_1463673880.0:7','osm_123167178.0:3'):continue
        if 'paving' in e:panels.append(sh.Polygon(np.array(e['paving'])[:,:2]))
        if 'junction' in e:panels.append(sh.Polygon(e['junction']))
        panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(panels))-surface.area)<1e-6

    road=by['osm_1033108545.0:4']
    walk=by['osm_1463673880.0:8']
    assert [r[2:5] for r in road['rows'][-2:1:-1]]==[r[2:5] for r in walk['rows'][2:-2]]
    corner=[]
    for e in (road,walk,by['osm_123166675.0:1'],by['osm_308674483.0:0']):
        corner.extend(bands(e)[1:-1])
        for key in ('junction','paving'):
            if key in e:corner.append(sh.Polygon(np.array(e[key])[:,:2]))
    joined=sh.union_all(corner)
    assert joined.geom_type=='Polygon' and not joined.interiors
    assert abs(sum(sh.area(corner))-joined.area)<1e-6


def check_arcade_gate(by):
    assert not {'join102','join103'}.intersection(by)
    alley=by['osm_1463673887.0:0']
    rows=np.array(alley['rows'])
    widths=np.linalg.norm(rows[-6:,3:5]-rows[-6:,5:7],axis=1)
    assert np.all(np.diff(widths)<0) and widths[0]>1.53 and widths[-1]<1.24
    assert alley['steps']==10 and np.isclose(rows[1,2]-rows[11,2],1.66)
    panels=[]
    for e in by.values():
        if 'RDCL 136' not in e['source']:continue
        if 'paving' in e:panels.append(sh.Polygon(np.array(e['paving'])[:,:2]))
        if 'junction' in e:panels.append(sh.Polygon(e['junction']))
        panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    surface=sh.union_all(panels)
    road=np.array(by['osm_1033108545.0:7']['rows'])
    walk=np.array(by['osm_1463673880.0:5']['rows'])
    assert np.array_equal(road[2:-2,[3,4,2]],walk[2:-2,[5,6,2]])
    survey=sh.LineString([(646.726,298.498),(643.399,298.219),
                          (609.174,268.656),(591.432,255.096)])
    assert sh.distance(sh.points(walk[2:-1,3:5]),survey).max()<.13
    # One block and the island where the two streets separate.
    assert surface.geom_type=='Polygon' and len(surface.interiors)==2
    assert 17<min(sh.Polygon(h).area for h in surface.interiors)<18
    assert abs(sum(sh.area(panels))-surface.area)<1e-6


def check_shelf588(by):
    west,east=[by[f'osm_123167321.0:{i}'] for i in (1,2)]
    north=by['osm_599997424.0']
    assert west['nodes'][1]==east['nodes'][0]==north['nodes'][1]
    assert north['rows'][0][4:7:2]==[640,640]
    assert max(r[2] for r in north['rows'])>70
    assert not any(r[7] for r in north['rows'] if 530<r[1]<580)
    r=np.asarray(north['rows'])
    toe=r[(r[:,1]>570)&(r[:,1]<584)]
    assert len(toe)>20 and toe[0,7]==1 and not toe[1:,7].any()
    assert max(ramp_grades(toe))<.22
    assert max(np.linalg.norm(toe[:,3:5]-toe[:,5:7],axis=1))<3.2
    pieces=[sh.Polygon(east['junction'])]
    for e in (west,east,north):
        pieces.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        r=np.array(e['rows'])
        j=np.flatnonzero(r[:,7])
        v=r[j,3:5]-r[j,5:7]
        normal=v[:,::-1]*[1,-1]/np.linalg.norm(v,axis=1)[:,None]
        for k in (3,5):
            depth=(np.diff(r[j,k:k+2],axis=0)*normal[1:]).sum(axis=1)
            assert min(depth)>.19,(e['id'],min(depth))
    shape=sh.union_all(pieces)
    assert shape.geom_type=='Polygon' and not shape.interiors
    assert abs(shape.area-sum(sh.area(pieces)))<1e-6


def check_hill626(by):
    climb,tail,porch,path=[by['hill626:'+k] for k in ('climb','tail','porch','path')]
    uphill=np.array(by['osm_123167427.0:3']['rows'])
    assert (uphill[-1,[1,4,6]]==640).all()
    assert np.min(np.linalg.norm(uphill[:,3:7]-[765.706,626.091,769.373,629.319],axis=1))<.01
    assert np.max(np.abs(uphill[:,0:2]-(uphill[:,3:5]+uphill[:,5:7])*.5))<.002
    school=np.array(by['osm_599997417.0:1']['rows'])[1:-1]
    rise=np.array(by['osm_599997417.0:2']['rows'])[1:-1]
    for rows,limit in ((school,.90),(rise,.69)):
        for j in (3,5):
            assert np.min(np.linalg.norm(rows[:,:2]-rows[:,j:j+2],axis=1))>limit
    assert np.max(np.abs(np.diff(school[:,1])/np.diff(school[:,0])))<.15
    for x,y in [(729.586,589.022),(729.695,590.373)]:
        assert np.min(np.linalg.norm(rise[:,3:5]-[x,y],axis=1))<.01
    east,north=[by[f'osm_599997417.0:{i}'] for i in (2,3)]
    south=by['osm_665815456.0:2']
    assert east['nodes'][1]==porch['nodes'][0]==climb['nodes'][0]
    assert south['nodes'][1]==tail['nodes'][0]==path['nodes'][0]
    # A longitudinally skewed section can make the triangles steeper
    # than the centreline even if the two endpoints lie on mapped banks.
    bends=np.asarray(north['rows'][1:])
    normals=bends[1:-1,3:5]-bends[1:-1,5:7]
    along=bends[2:,:2]-bends[:-2,:2]
    scale=np.linalg.norm(normals,axis=1)*np.linalg.norm(along,axis=1)
    assert max(abs((normals*along).sum(axis=1))/scale)<np.sin(np.radians(11))
    assert max(ramp_grades(bends))<.215
    tangent=np.diff(bends[:,:2],axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(tangent[:,1],tangent[:,0])))))<np.radians(9)
    assert bends[-1,1]==bends[-1,4]==bends[-1,6]==640
    assert not north['steps'] and north['estimated']
    assert climb['nodes'][1]==tail['nodes'][1]==north['nodes'][0]
    patches=[]
    link=by['osm_665815456.0:1']
    fork=by['hill626:shoulder']
    assert fork['nodes'][0]==by['osm_973877530.0']['nodes'][1]==by['hill626:hollow']['nodes'][1]
    run=np.array(by['ridge:north']['rows'][12:22])
    assert np.max(np.linalg.norm(run[:,3:5]+run[:,5:7]-2*run[:,:2],axis=1))<.004
    assert fork['nodes'][1]==by['ridge:north']['nodes'][1]==link['nodes'][0]
    assert link['nodes'][1]==south['nodes'][0]==by['osm_683812575.0']['nodes'][0]
    # Keep the walk between the two changing banks, without changing
    # the measured nose locations or straightening the final turn.
    upper=np.asarray(by['osm_683812575.0']['rows'][13:44])
    for col in (3,5):
        assert min(np.linalg.norm(upper[:,:2]-upper[:,col:col+2],axis=1))>.80
    v=np.diff(upper[:,:2],axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(5)
    # The bottom of the southbound stair opens towards the east.
    last=np.array(by['osm_683812575.0']['rows'])[-18:-3]
    assert last[:,7].all() and not last[:,8].any()
    assert last[-1,1]<540.8 and last[-1,3]>650.20
    assert np.all(np.diff(last[:,1])<-.24)
    for e in (climb,tail,porch,path,east,north,south,link,fork,by['hill626:hollow'],
              by['osm_973877530.0'],by['ridge:north'],by['osm_683812575.0']):
        if 'junction' in e:patches.append(sh.Polygon(e['junction']))
        patches.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        if not e['steps']:continue
        r=np.array(e['rows'])
        j=np.flatnonzero(r[:,7])
        # A flat tread can contain intermediate survey cuts. Measure nose to nose.
        v=r[j,3:5]-r[j,5:7]
        normal=v[:,::-1]*[1,-1]/np.linalg.norm(v,axis=1)[:,None]
        for k in (3,5):
            depth=((r[j[1:],k:k+2]-r[j[:-1],k:k+2])*normal[1:]).sum(axis=1)
            assert min(depth)>.19,(e['id'],min(depth))
    surface=sh.union_all(patches)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(surface.area-sum(sh.area(patches)))<1e-6


def check_cross502(by):
    gate,lane,track,yard,exit_path=[by['cross502:'+k] for k in ('gate','lane','track','yard','exit')]
    awning=np.array(yard['rows'])[1:]
    assert np.all(np.diff(awning[:,0])<0) and np.all(np.diff(awning[:,1])<0)
    widths=np.linalg.norm(awning[:,3:5]-awning[:,5:7],axis=1)
    assert widths.min()>.68 and widths[-1]<widths[0]-.4
    assert np.allclose(awning[-1,:2],[492.31,227.08])
    bank=np.array(by['gsi_rdcl_79.0:3']['rows'])[1:-1]
    assert not bank[1:15,8].any()
    assert bank[:,7].sum()==10 and np.all(bank[1:11,7]==1)
    assert np.allclose(np.diff(bank[:11,2]),-.163)
    assert np.all(np.diff(bank[:,0])<0)
    assert np.max(np.abs(bank[:,:2]-(bank[:,3:5]+bank[:,5:7])*.5))<.002
    shelf=bank[(bank[:,0]>503)&(bank[:,0]<570)]
    assert np.all((shelf[:,2]>6.10)&(shelf[:,2]<6.85))
    assert np.min(np.linalg.norm(shelf[:,3:5]-shelf[:,5:7],axis=1))>1.35
    assert gate['nodes'][0]==lane['nodes'][0]==by['osm_425895874.0']['nodes'][1]
    assert gate['steps']==3 and not track['steps']
    assert lane['nodes'][1]==track['nodes'][0]==by['gsi_rdcl_79.0:3']['nodes'][1]==yard['nodes'][0]
    assert track['nodes'][1]==exit_path['nodes'][0]
    edge=np.array(by['osm_680062761.0:0']['rows'][1:19])
    for j in (0,3,5):
        v=np.diff(edge[:,j:j+2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(12)
    descent=np.array(by['osm_680062761.0:2']['rows'][1:34])
    for j in (3,5):
        assert min(np.linalg.norm(descent[:,j:j+2]-descent[:,:2],axis=1))>.55
    assert exit_path['nodes'][1]==by['osm_123166858.0:1']['nodes'][0]
    assert exit_path['rows'][-3][2]==exit_path['rows'][-1][2]
    parts=[]
    for e in (gate,lane,track,yard,exit_path,by['osm_123166858.0:1'],by['osm_425895874.0'],
              by['osm_679798395.0'],by['osm_680062761.0:0'],by['gsi_rdcl_79.0:3']):
        if 'junction' in e:parts.append(sh.Polygon(e['junction']))
        parts.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    deck=sh.union_all(parts)
    assert deck.geom_type=='Polygon' and not deck.interiors
    assert abs(deck.area-sum(sh.area(parts)))<1e-6


def check_west_turns(by):
    # N185 wall foot in two adjacent views, including the landing return.
    eye=(83.8,126.12,48.74)
    flank=np.array(by['LN092-outer']['rows'])
    wall=flank[[69,76]][:,[3,4,2]]
    corner=np.c_[np.array(by['LN047']['junction'])[3:6],np.full(3,flank[-1,2])]
    for h,points,observed in [
        (114,wall,[(260,250),(277,300)]),
        (159,np.vstack([wall,corner]),[(132,243),(159,288),(167,291),(196,306),(240,318)])]:
        assert np.max(abs(photo_pixels(points,eye,h,size=390)-observed))<10
    for key,start,end,cols,limit in [
        ('LN092-outer',57,78,(0,3,5),12),
        ('LN011:0',0,8,(0,),10),('ridge-link',1,6,(0,),10),
        ('grove:foot',1,None,(3,5),25),('road23:0',1,21,(3,5),10)]:
        rows=np.array(by[key]['rows'][start:end])
        for col in cols:
            v=np.diff(rows[:,col:col+2],axis=0)
            if key in ('grove:foot','road23:0'):
                assert np.min(np.linalg.norm(v,axis=1))>.30
            angle=np.unwrap(np.arctan2(v[:,1],v[:,0]))
            assert np.max(abs(np.diff(angle)))<np.radians(limit),key


def check_f078(by):
    court,north,west,steps,hall=[by[k] for k in ('osm_307662554.0','F058:yard',
                                              'osm_403822728.0:2','osm_307662550.0','F072:hall')]
    fork=by['F058:steps']
    upper=by['osm_307662546.0']
    assert upper['nodes'][1]==north['nodes'][0]==fork['nodes'][0]
    assert fork['steps']==9 and not upper['steps'] and not north['steps']
    # F058 h000, two columns away from the obscured left side.
    climb=np.asarray(fork['rows'])
    lips=climb[climb[:,7]==1]
    assert len(lips)==9 and np.linalg.norm(climb[-1,:2]-lips[-1,:2])>.7
    yaw=np.radians(2.82)
    ends=lips[:,3:7].reshape(-1,2,2)-[450.515,306.877]
    depth=ends@[np.sin(yaw),np.cos(yaw)]
    x=320+320*(ends@[np.cos(yaw),-np.sin(yaw)])/depth
    y=320+320*(25.74-lips[:,2:3])/depth
    for col,lines in [(185,[398,389,379,371,362,353,345,339,333]),
                      (250,[391,383,376,368,359,353,346,340,334])]:
        t=(col-x[:,0])/(x[:,1]-x[:,0])
        assert np.all((t>0)&(t<1))
        error=y[:,0]+t*(y[:,1]-y[:,0])-lines
        assert max(abs(error))<4
    # F055 to F058: the two bends do not start at the same station.
    run=np.asarray(upper['rows'])
    assert not run[8:-2,8].any()
    for col,bank in [(3,[(458.434,322.481),(454.319,314.828),(452.039,308.668)]),
                     (5,[(457.313,323.574),(451.383,312.589),(450.297,310.246)])]:
        line=sh.LineString(bank)
        assert max(line.distance(sh.Point(p)) for p in run[8:-1,col:col+2])<.012
    assert max(ramp_grades(run[7:-1]))<.30
    assert np.ptp(run[2:14,2])<.13
    assert run[17,2]-run[28,2]>1
    assert np.all(np.diff(run[:,2])<=0)
    assert court['nodes'][0]==west['nodes'][1]==north['nodes'][1]==hall['nodes'][0]
    assert court['rows'][-1]==steps['rows'][0]
    assert not court['steps'] and steps['steps']==22
    hedge=np.array(north['rows'][:-1])
    approach=hedge[hedge[:,1]<310.1]
    assert np.all(np.diff(approach[:,2])<=0) and not np.any(approach[:,7])
    assert max(ramp_grades(approach))<.22
    assert np.ptp(approach[approach[:,1]<301,2])<.065
    assert [r[7] for r in hall['rows'][3:-1]]==[1,1,0,1,1,1,1,1]
    faces=[sh.Polygon(court['junction'])]
    for e in (court,north,west,steps,hall):
        faces.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    surface=sh.union_all(faces)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(surface.area-sum(sh.area(faces)))<1e-6
    assert all(surface.contains(sh.Point(x,y)) for x,y in
               [(442.80,288.54),(446.84,286.30),(447.97,283.91),(448.89,281.05)])


def check_lane413(by):
    west,link,east=[by[f'osm_403822728.0:{i}'] for i in range(3)]
    hill,up,down=[by[k] for k in ('osm_599997426.1:2','lane413:upper','LN066')]
    # F082: no sideways jump from the curved approach into the wall channel.
    channel=np.array([r for r in east['rows'] if 416<r[0]<434])
    assert len(channel)>30
    assert np.max(abs(channel[:,:2]-(channel[:,3:5]+channel[:,5:7])/2))<.002
    for column in (0,3,5):
        v=np.diff(channel[:,column:column+2],axis=0)
        assert np.max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(4)
    # F084: the first long tread must not be filled with extra steps.
    stairs=np.array(hill['rows'])
    low=stairs[(stairs[:,7]==1)&(stairs[:,1]<285.4)]
    assert len(low)==4 and np.linalg.norm(low[-1,:2]-low[-2,:2])>1.25
    clear=np.linalg.norm(low[:,3:5]-low[:,5:7],axis=1)
    assert np.all((clear>.70)&(clear<.85))
    # F084 h000. Use both edges of each visible face. The drop
    # between consecutive cuts also includes the sloping concrete.
    marks=np.array([[303,306],[313,316],[326,329],[343,346],
                    [365,371],[392,396],[428,433],[529,545]])
    indices=np.flatnonzero(stairs[:,7])[-len(marks):]
    yaw=np.radians(-9)
    depth=(stairs[indices,:2]-[400.88,280.65]) @ [np.sin(yaw),np.cos(yaw)]
    heights=np.asarray(hill['riser_m'])[indices]
    levels=stairs[indices,2,None]+heights[:,None]*[1,0]
    assert np.max(abs(320+320*(32.94-levels)/depth[:,None]-marks))<3
    assert not link['steps'] and not any(r[7] for r in hill['rows'] if r[1]<280)
    throat=stairs[:-1][stairs[:-1,1]<273]
    assert len(throat)>15 and max(ramp_grades(throat))<.35
    assert np.all(np.diff(throat[:,2])<0)
    assert up['steps'] and down['steps'] and up['rows'][-1][2]>up['rows'][0][2]>down['rows'][-1][2]
    pieces=[]
    for e in (west,link,east,hill,up,down):
        if 'junction' in e:pieces.append(sh.Polygon(e['junction']))
        pieces.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    surface=sh.union_all(pieces)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(surface.area-sum(sh.area(pieces)))<1e-6


def check_offset566(by):
    low,link,high=[by[f'osm_123167254.0:{i}'] for i in (3,4,5)]
    west=by['osm_403817510.0:1']
    recess=sh.Polygon(np.asarray(west['paving'])[:,:2])
    assert recess.contains(sh.Point(541.89,419.78))
    assert west['paving'][0]==west['rows'][8][3:5]+[west['rows'][8][2]]
    assert west['paving'][-1]==west['rows'][9][3:5]+[west['rows'][9][2]]
    lane=np.asarray(west['rows'])
    assert np.min(np.linalg.norm(lane[:,3:5]-[552.862,434.159],axis=1))<.01
    travel=np.diff(lane[:,:2],axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(travel[:,1],travel[:,0])))))<np.radians(16)
    side,short=[by[f'osm_68006877{i}.0'] for i in (6,7)]
    assert west['rows'][-1]==short['rows'][0]
    assert low['nodes'][1]==link['nodes'][0]==short['nodes'][1]
    assert side['nodes'][0]==link['nodes'][1]==high['nodes'][0]
    assert link['steps']==4 and not side['rows'][-3][7]
    pieces=[recess]
    for e in (low,link,high,west,short,side):
        if 'junction' in e:pieces.append(sh.Polygon(e['junction']))
        pieces.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        r=np.array(e['rows'])
        rises=abs(np.diff(r[:,2]))[r[1:,7]==1]
        assert max(rises)<.20
    surface=sh.union_all(pieces)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(surface.area-sum(sh.area(pieces)))<1e-6


def check_ridge530(by):
    east,west=[by[f'osm_123167254.0:{i}'] for i in (5,6)]
    south=by['osm_683812576.0']
    assert east['nodes'][1]==west['nodes'][1]==south['nodes'][0]
    panels=[sh.Polygon(south['junction'])]
    for e in (east,west,south):
        panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(surface.area-sum(sh.area(panels)))<1e-6
    for e in (east,west):
        r=np.array(e['rows'])
        i=np.flatnonzero(r[:,7])
        normal=(r[i,3:5]-r[i,5:7])[:,::-1]*[1,-1]
        normal/=np.linalg.norm(normal,axis=1)[:,None]
        for j in (3,5):
            run=((r[i,j:j+2]-r[i-1,j:j+2])*normal).sum(axis=1)
            assert run.min()>.21
        assert all(not row[7] for row in e['rows'][-3:])
    assert max(r[2] for r in south['rows'] if 470<r[1]<475)<57.2


def check_crest706(by):
    from scipy.ndimage import map_coordinates
    e=by['osm_308828080.0:1']
    assert e['estimated'] and e['steps']==28
    r=np.array(e['rows'])[1:31]
    assert r[1:-1,7].all() and not r[1:-1,8].any()
    assert (np.diff(r[:,0])>0).all()
    drop=-np.diff(r[:-1,2])
    assert drop.min()>=.1499 and drop.max()<=.1701
    # Sample the whole walk from the upper landing, not just the
    # tread centres used for the constrained fit.
    x=np.arange(694.5,710.,.05)
    y=np.interp(x,r[:,0],r[:,1])
    with np.load(Path(__file__).parents[1]/'world/data/east_pagoda/dem.npz') as data:
        h=map_coordinates(data['h']*.01,[y-100,x-370],order=1)
    err=np.abs(r[np.searchsorted(r[:,0],x,side='right')-1,2]-h)
    assert err.mean()<.10 and err.max()<.33


def check_garden730(by):
    from scipy.ndimage import map_coordinates
    west=by['osm_679798404.0']
    north,south=[by[f'osm_679798406.0:{i}'] for i in (1,2)]
    assert west['nodes'][0]==south['nodes'][0]==north['nodes'][1]
    assert west['rows'][-1][3:7]==[716.329,498.547,716.801,500.639]
    assert south['rows'][-1][3:7]==[727.093,482.823,724.991,483.415]
    panels=[sh.Polygon(west['junction']),*bands(west)[1:],*bands(south)[1:],*bands(north)[1:-1]]
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(surface.area-sum(sh.area(panels)))<1e-6

    # Check the chosen contour approximation, not the unknown real riser heights.
    stair=by['osm_680495524.0']
    assert stair['estimated'] and stair['steps']==6
    r=np.array(stair['rows'])
    i=np.flatnonzero(r[:,7])
    with np.load(Path(__file__).parents[1]/'world/data/east_pagoda/dem.npz') as data:
        h=data['h'].astype(float)/100
    for j in (3,5):
        ends=r[i,j:j+2]
        z=map_coordinates(h,[ends[:,1]-100,ends[:,0]-370],order=1)
        assert np.max(np.abs(z-(r[i,2]+r[i-1,2])/2))<.005
        assert np.linalg.norm(np.diff(ends,axis=0),axis=1).min()>.25


def check_parking826(by):
    east,west=[by[f'osm_123166752.0:{i}'] for i in (0,1)]
    north,neck=by['gsi_rdcl_211.0:1'],by['join106']
    assert north['rows'][-1]==neck['rows'][0]
    assert west['nodes'][0]==east['nodes'][1]==neck['nodes'][1]
    assert west['rows'][0][:3]==[825.7,498.8,4.79]
    panels=[sh.Polygon(west['junction'])]
    for e in (east,west,north,neck):
        panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(surface.area-sum(sh.area(panels)))<1e-6
    assert surface.boundary.distance(sh.Point(827.56,510.24))<.26
    assert surface.boundary.distance(sh.Point(824.45,500.63))<.16


def check_corner469(by):
    north,lane,slope=[by[f'osm_123167464.0:{i}'] for i in range(1,4)]
    south=by['osm_403816087.0:2']
    west=by['osm_307662546.0']
    high=by['osm_307663053.0:1']
    flight=np.asarray(high['rows'])
    run=flight[(flight[:,1]>345)&(flight[:,1]<350.6)]
    assert len(run)==10 and run[:,7].sum()>=8
    assert np.max(abs(run[:,:2]-(run[:,3:5]+run[:,5:7])/2))<.001
    delta=np.diff(run[:,:2],axis=0)
    assert max(abs(np.diff(np.arctan2(delta[:,1],delta[:,0]))))<np.radians(6)
    assert west['nodes'][0]==north['nodes'][1]==lane['nodes'][1]==south['nodes'][1]
    assert lane['nodes'][0]==high['nodes'][1]==slope['nodes'][1]
    panels=[]
    for e in (north,lane,slope,south,west,high):
        if 'junction' in e:panels.append(sh.Polygon(e['junction']))
        panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(surface.area-sum(sh.area(panels)))<1e-6
    r=np.array(lane['rows'][2:-2])
    widths=np.linalg.norm(r[:,3:5]-r[:,5:7],axis=1)
    assert widths.min()<1.4 and widths.max()>2 and not lane['steps']
    assert all(e['rows'][-3][7]==0 for e in (south,high))
    # South of the bend, both the road and its walk line follow RDCL.
    mid=np.array([r for r in slope['rows'] if 299<r[1]<324])
    axis=sh.LineString([(497.206,297.741),(494.999,303.95),(487.639,324.373)])
    assert len(mid)>=8 and np.all(np.diff(mid[:,2])>0)
    assert max(axis.distance(sh.Point(*r[:2])) for r in mid)<.20
    for col in (3,5):
        assert np.min(np.linalg.norm(mid[:,:2]-mid[:,col:col+2],axis=1))>.65


def check_hill503(by):
    west,link,south,spur,climb,east,north=edges=[by[k] for k in (
        'osm_307663053.0:0','osm_307663053.0:fork','osm_307663053.0:1','hill503:blind',
        'osm_403817510.0:0','osm_403817510.0:1','osm_683812576.0')]
    edges.extend([by['house461:east'],by['house461:cap']])
    assert by['house461:east']['nodes'][1]==link['nodes'][0]==spur['nodes'][0]
    assert link['nodes'][1]==south['nodes'][0]==climb['nodes'][0]
    below,spur530=by['osm_683812576.0:lower'],by['ridge530:spur']
    flight=np.asarray(below['rows'])[1:-1]
    assert below['steps']==35 and max(abs(np.diff(flight[:,2])))<.18
    for col,line in [(3,[(529.925,431.685),(530.477,428.53),(530.003,414.532),(527.737,407.021)]),
                     (5,[(528.02,431.40),(528.11,430.961),(528.37,429.613),(528.51,415.867),
                         (527.809,412.055),(525.158,406.013)])]:
        assert sh.LineString(line).hausdorff_distance(sh.LineString(flight[:,col:col+2]))<.09
    run=np.diff(flight[:,:2],axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(run[:,1],run[:,0])))))<np.radians(9)
    assert north['nodes'][1]==below['nodes'][0]==spur530['nodes'][0]
    assert below['nodes'][1]==east['nodes'][0]==climb['nodes'][1]
    assert spur530['rows'][-1][3:7]==[527.027,428.249,526.039,428.485]
    edges.extend([below,spur530])
    assert spur['rows'][-1][:3]==[489.105,386.315,39.04]
    through=by['house461:east']
    assert set(through['nodes'])&set(spur['nodes'])=={spur['nodes'][0]}
    run=np.asarray(through['rows'])
    start,=np.flatnonzero(np.all(run[:,:2]==[483.52,388.415],axis=1))
    assert run[start,7] and np.all(np.diff(run[start-1:start+2,0])>0)
    run=run[start:]
    assert run[1:,7].sum()==22 and np.all(run[-3:,2]==32.64)
    check_tread_skew(run,28)
    # Near-parallel arms must not touch beyond the shared landing.
    assert sh.union_all(bands(through)[1:-1]).disjoint(sh.union_all(bands(spur)[1:]))
    panels=[]
    for e in edges:
        if 'junction' in e:panels.append(sh.Polygon(e['junction']))
        panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        r=np.array(e['rows'])
        for j in (0,3,5):
            noses=r[r[:,7]==1,j:j+2]
            assert np.linalg.norm(np.diff(noses,axis=0),axis=1).min()>.25
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(surface.area-sum(sh.area(panels)))<1e-6


def check_east_elbows(by):
    for key,start,stop,limit in (
        ('gsi_rdcl_211.0:1',0,9,10),
        ('gsi_rdcl_211.0:1',179,227,4),
        ('osm_123166752.0:1',6,20,6),
        ('osm_599997417.0:0',78,98,8),
        ('osm_308828080.0:0',50,61,4),
        ('osm_403822731.0:0',0,20,5),
        ('osm_403817512.0',24,40,5),
        ('osm_403822729.0:bank',0,47,11)):
        strip=np.asarray(by[key]['rows'][start:stop])
        delta=np.diff(strip[:,:2],axis=0)
        heading=np.unwrap(np.arctan2(delta[:,1],delta[:,0]))
        assert max(abs(np.diff(heading)))<np.radians(limit),key
        assert np.min(np.linalg.norm(strip[1:-1,3:7].reshape(-1,2,2)
                                     -strip[1:-1,None,:2],axis=2))>.55,key
    link=np.array(by['osm_234829113.0:3']['rows'])
    last=np.flatnonzero(link[:,7])[-1]
    assert max(ramp_grades(link[last:last+9]))<.18
    assert link[last+2,2]==link[last,2]
    taper=link[(link[:,0]>488.8)&(link[:,0]<491.85)&(link[:,1]<615)]
    w=np.linalg.norm(taper[:,3:5]-taper[:,5:7],axis=1)
    assert np.all(np.diff(w)<.002) and np.all(abs(np.diff(w))<=.42*np.diff(taper[:,0])+.002)
    assert max(ramp_grades(by['osm_234829114.0']['rows'][1:12]))<.24
    rail=by['osm_599997417.0:0']['rows']
    k=next(i for i,r in enumerate(rail) if r[:2]==[802.313,581.493])
    assert max(ramp_grades(rail[89:97]))<.14
    assert max(ramp_grades(rail[k-4:k+21]))<.15
    landing=by['ridge29:west']
    rim=np.asarray(landing['paving'])
    assert np.all(rim[[0,1,4],2]==landing['rows'][1][2])
    assert rim[2,2]<rim[3,2]<rim[4,2]
    for a,b in zip(rim,np.roll(rim,-1,axis=0)):
        v=np.array([a,b])-landing['paving_center']
        assert np.linalg.det(v[:,:2])<0 and np.linalg.norm(np.linalg.solve(v[:,:2],v[:,2]))<.10
    west=by['osm_160609401.0:west']
    assert max(ramp_grades(west['rows'][1:-1],west['side_heights'][1:-1]))<.08
    bay=by['osm_160609401.0:bay']['rows']
    for suffix,limit in [('bay',.185),('2',.34)]:
        road=by['osm_160609401.0:'+suffix]
        r=np.array(road['rows'])[1:-1]
        z=np.array(road['side_heights'])[1:-1]
        assert np.all(z[[0,-1]]==r[[0,-1],2:3])
        assert abs(np.diff(z,axis=1)[:,0]/np.linalg.norm(r[:,3:5]-r[:,5:7],axis=1)).max()<.09
        grades=ramp_grades(r,z)
        assert max(grades)<limit
        if suffix=='2':
            assert max(grades[r[1:,0]>456])<.29
        delta=np.diff(r[:,:2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(delta[:,1],delta[:,0])))))<np.radians(11)
    upper,lower=(by[key] for key in ('osm_160609401.0:2','gsi_rdcl_29.0:1'))
    assert sh.union_all(bands(upper)[1:-1]).distance(sh.union_all(bands(lower)[1:-1]))>.35
    seam=by['osm_160609401.0:1']
    hub=np.array(seam['paving_center'])
    rim=np.array(seam['paving'])
    for lip,i in [(bay[-2],7),(by['osm_160609401.0:2']['rows'][1],1),
                  (by['gsi_rdcl_29.0:1']['rows'][1],3)]:
        pair=rim[[i,(i+1)%len(rim)]]
        assert np.all(pair[:,2]==lip[2])
        assert set(map(tuple,pair[:,:2]))=={tuple(lip[3:5]),tuple(lip[5:7])}
    for p,q in zip(rim,np.roll(rim,-1,axis=0)):
        v=np.array([p-hub,q-hub])
        assert np.linalg.det(v[:,:2])<0
        assert np.linalg.norm(np.linalg.solve(v[:,:2],v[:,2]))<.19
    north=rim[[-1,0]]-hub
    slope=np.linalg.solve(north[:,:2],north[:,2])
    for key in ('osm_160609401.0:1','gsi_rdcl_29.0:0','join93'):
        for r in by[key]['rows']:
            assert abs(r[2]-hub[2]-slope@(r[:2]-hub[:2]))<.001
    hill=by['osm_683812142.0']['rows']
    start=next(j for j,r in enumerate(hill) if r[:2]==[603.662,336.333])
    assert max(ramp_grades(hill[start-11:start+21]))<.131
    bank=np.diff(np.array(hill[start-7:start+15])[:,3:5],axis=0)
    angles=np.unwrap(np.arctan2(bank[:,1],bank[:,0]))
    assert max(abs(np.diff(angles)))<np.deg2rad(10)
    cedar=np.asarray(by['w683812577-0']['rows'])
    visible=cedar[(cedar[:,0]>=247.6)&(cedar[:,0]<=261.5)]
    width=np.linalg.norm(visible[:,3:5]-visible[:,5:7],axis=1)
    assert .64<=width.min()<.71 and .99<width.max()<1.28
    assert not visible[:,7].any() and max(ramp_grades(visible))<.135
    pivot=np.argmin(np.linalg.norm(cedar[:,:2]-[309.18,321.78],axis=1))
    assert np.all(cedar[pivot-2:pivot+2,2]==47.61)
    bank=np.diff(cedar[pivot-3:pivot+4,3:5],axis=0)
    angles=np.unwrap(np.arctan2(bank[:,1],bank[:,0]))
    assert np.all((np.diff(angles)>0)&(np.diff(angles)<np.deg2rad(23)))
    # Inspect every adjacent bank segment, including short returns at
    # the quay. A single road can contain several independent folds.
    for key,points in [
        ('osm_599997417.0:0',[(802.071,581.267)]),
        ('w683812577-0',[(307.24,326.31)]),
        ('osm_307664399.0',[(588.167,128.045)]),
        ('osm_403822730.0',[(628.5,327.752)]),
        ('osm_683812142.0',[(603.825,336.556)]),
        ('osm_234829112.0:1',[(531.773,540.961)]),
        ('osm_308828080.0:3',[(771.17,546.51)]),
        ('osm_307664399.0',[(679.46,176.14),(586.12,131.31),(581.04,129.67),
                            (579.36,132.33),(559.47,122.93),(561.14,116.86)]),
        ('osm_403822729.0:0',[(666.77,448.7)])]:
        path=np.array(by[key]['rows'])
        for point in points:
            i=np.argmin(np.linalg.norm(path[:,:2]-point,axis=1))
            assert np.linalg.norm(path[i,:2]-point)<.1
            for col in (3,5):
                v=np.diff(path[i-6:i+7,col:col+2],axis=0)
                assert np.all(np.sum(v[1:]*v[:-1],axis=1)>0),(key,i,col)


def check_court568(by):
    climb,a,b,upper=[by[f'osm_403817511.0:{i}'] for i in range(3,7)]
    east,west,ridge,spur=[by[k] for k in ('osm_403822730.0','osm_403817512.0',
                                        'osm_683812140.0:0','court568:blind')]
    assert climb['nodes'][0]==spur['nodes'][0] and spur['rows'][-1][:2]==[584.274,285.956]
    assert climb['nodes'][1]==a['nodes'][0]==east['nodes'][0]
    assert west['nodes'][1]==a['nodes'][1]==b['nodes'][0]
    # F067 east: both inside edges used to turn back on themselves.
    gate=np.array(west['rows'])
    gate=gate[(gate[:,0]>510)&(gate[:,0]<525.25)]
    for j in (3,5):
        v=np.diff(gate[:,j:j+2],axis=0)
        assert np.all(np.sum(v[1:]*v[:-1],axis=1)>0)
    lips=np.flatnonzero(gate[:,7])
    assert len(lips)==4 and np.all(np.diff(lips)==1)
    assert gate[lips[0]-2,2]==gate[lips[0]-1,2]==20.67
    assert gate[lips[-1],2]==20.02
    assert b['nodes'][1]==upper['nodes'][0]==ridge['nodes'][0]
    panels=[]
    for e in (climb,a,b,upper,east,west,ridge,spur):
        if 'junction' in e:panels.append(sh.Polygon(e['junction']))
        panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    court=sh.union_all(panels)
    assert court.geom_type=='Polygon' and not court.interiors
    assert abs(court.area-sum(sh.area(panels)))<1e-6
    r=np.array(climb['rows'][1:-1])
    assert min(np.linalg.norm(r[:,3:5]-r[:,5:7],axis=1))>1.4
    for col in (0,3,5):
        noses=r[r[:,7]==1,col:col+2]
        run=np.linalg.norm(np.diff(noses,axis=0),axis=1)
        assert run.min()>.25 and run.max()>.9


def check_limit889(by):
    east,north=[by[f'osm_123166823.0:{i}'] for i in (0,1)]
    south=by['osm_1151227577.0:0']
    assert east['nodes'][1]==north['nodes'][0]==south['nodes'][0]
    assert east['rows'][0][0:6:3]==[930,930] and east['rows'][0][5]==930
    assert north['rows'][-1][1]==640 and north['rows'][-1][4:7:2]==[640,640]
    panels=[sh.Polygon(north['junction'])]
    for e in (east,north,south):
        lo=int(e.get('shared_start',False))
        hi=-1 if e.get('shared_end') else None
        panels.extend(bands(e)[lo:hi])
        r=np.array(e['rows'][lo:hi])
        if e is south:assert np.min(np.linalg.norm(r[:-1,3:5]-r[:-1,5:7],axis=1))>6.4
        for i in (3,5):
            v=np.diff(r[:,i:i+2],axis=0)
            turn=np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))
            assert np.max(np.abs(turn))<np.radians(22)
    merged=sh.union_all(panels)
    assert merged.geom_type=='Polygon' and not merged.interiors
    assert abs(merged.area-sum(sh.area(panels)))<1e-6


def check_ridge427(by):
    north,west,end,slot=[by['ridge427:'+k] for k in ('north','west','end','slot')]
    low,old,high,east=[by[k] for k in ('osm_123167464.0:0','osm_683812137.0',
                                      'osm_307858897.0','osm_307663053.0:0')]
    alley=np.array(east['rows'])
    run=alley[(alley[:,0]>=450)&(alley[:,0]<459.6)]
    assert len(run)>20 and (np.diff(run[:,[0,3,5]],axis=0)>0).all()
    assert (np.diff(run[:,1])<0).all()
    for x,y in [(458.671,396.131),(458.676,395.64)]:
        assert np.min(np.linalg.norm(run[:,5:7]-[x,y],axis=1))<.01
    assert low['nodes'][0]==old['nodes'][1]==north['nodes'][0]==west['nodes'][0]
    assert north['nodes'][1]==by['bend444:out']['nodes'][1]==east['nodes'][0]
    assert west['nodes'][1]==end['nodes'][0]==slot['nodes'][0]
    faces=[]
    branches=[by['F012:'+key] for key in ('approach','link','garden','grove','slope','gate')]
    approach,link,garden,grove,slope,gate=branches
    for road,lo,hi in [(by['bend444:out'],21,35),(by['osm_234829115.0:2'],-10,-1)]:
        v=np.diff(np.array(road['rows'][lo:hi])[:,:2],axis=0)
        assert np.max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.deg2rad(20)
    heel=np.array(slope['rows'][:6])
    ends=np.array(slope['side_heights'][:6])
    assert abs(ends[0].mean()-heel[0,2])<.001
    assert np.all(np.diff(ends,axis=0)<0)
    assert max(ramp_grades(heel,ends))<.15
    assert np.all(heel[0,[0,3,5]]==370) and np.all(np.diff(heel[:,[0,1,3,5]],axis=0)>0)
    assert slope['nodes'][1]==gate['nodes'][0]==approach['nodes'][0]
    assert approach['nodes'][1]==garden['nodes'][0]==link['nodes'][0]
    assert link['nodes'][1]==grove['nodes'][0]==high['nodes'][0]
    assert not any(e['steps'] for e in (slope,approach,link))
    assert gate['steps']==3 and gate['rows'][-1][3:7:2]==[370,370]
    # DEM1 is near 49.7 across the fork, not the height of the wall below.
    for road,idx,sign in [(high,-1,-1),(by['grove418:east'],0,-1),(by['grove418:cap'],0,1)]:
        ridge=np.array(road['rows'])
        assert (ridge[idx,:3]==[419.52,429.73,49.76]).all()
        assert ridge[idx,2]==ridge[-2 if idx==-1 else 1,2]
        dz=sign*np.diff(ridge[:,2])
        assert np.all((dz>=0)&(dz<=.17))
        offset=np.linalg.norm(ridge[:,:2]-(ridge[:,3:5]+ridge[:,5:7])*.5,axis=1)
        if road is not by['grove418:cap']:
            corner=[392.72,418.19] if road is high else [424.83,426.89]
            k=next(i for i,r in enumerate(road['rows']) if r[3:5]==corner)
            landing=k if road is high else k+1
            assert ridge[landing,2]==ridge[landing+1,2]
            v=np.diff(ridge[k-3:k+5,:2],axis=0)
            assert np.max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(9)
            for r in ridge[k-1:k+3]:
                assert sh.LineString([r[3:5],r[5:7]]).distance(sh.Point(r[:2]))<.001
            assert max(offset[k-1:k+3])<.12
            offset=np.delete(offset,np.s_[k-1:k+3])
        assert max(offset)<.0015
    assert sum(r[8]==0 for r in high['rows'])>40
    assert garden['rows'][-1][3:7]==[383.479,405.677,382.625,404.809]
    assert grove['rows'][-1][3:7]==[381.008,478.93,381.865,479.553]
    for e,sign in [(grove,1),(garden,-1)]:
        r=np.asarray(e['rows'][1:])
        assert np.all((np.diff(r[:,2])*sign>=0)&(np.abs(np.diff(r[:,2]))<.171))
        assert np.min(np.linalg.norm(r[:,3:5]-r[:,5:7],axis=1))>.9
    for e in (north,west,end,slot,low,old,high,east,*branches,by['grove418:east'],by['bend444:out'],by['bend444:cap'],
              by['grove418:cap'],by['house461:cap'],by['house461:east']):
        if 'junction' in e:faces.append(sh.Polygon(e['junction']))
        faces.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    surface=sh.union_all(faces)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(faces))-surface.area)<1e-6
    for e in (north,west,end,slot):
        r=np.array(e['rows'])
        assert np.all((np.diff(r[:,2])>=0)&(np.diff(r[:,2])<=.17001))
        lips=r[r[:,7]>0]
        for k in (0,3,5):
            assert min(np.linalg.norm(np.diff(lips[:,k:k+2],axis=0),axis=1))>.25


def check_f037(by):
    up,mid,low=[by['osm_123167464.0:'+k] for k in ('0','0b','1')]
    entry,crest,west=[by[k] for k in ('F032:entry','osm_683812137.0','osm_683812138.0')]
    assert up['nodes'][1]==mid['nodes'][0]==entry['nodes'][0]
    assert mid['nodes'][1]==low['nodes'][0]==west['nodes'][1]
    assert crest['nodes'][1]==up['nodes'][0]
    path=np.array(west['rows'])
    assert np.array_equal(path[0,3:7],[423.991,350.608,424.614,350.0])
    # Closed 2221 lane west of the OSM endpoint: two runs and a rest.
    for col,points in [(3,[(423.991,350.608),(431.213,355.836),(438.225,357.503)]),
                       (5,[(424.614,350.),(431.467,355.102),(435.033,356.121),(438.859,355.791)])]:
        bank=sh.LineString(points)
        assert max(bank.distance(sh.Point(p)) for p in path[:25,col:col+2])<.003
    assert sum(path[:9,7])==8 and sum(path[11:24,7])==13
    assert np.ptp(path[8:11,2])==np.ptp(path[23:27,2])==0
    faces=[]
    for e in (up,mid,low,west,entry,crest):
        if 'junction' in e:faces.append(sh.Polygon(e['junction']))
        faces.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    surface=sh.union_all(faces)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(faces))-surface.area)<1e-6
    for e in (up,mid,low):
        r=np.array(e['rows'])
        assert not r[:,7].any() and np.all(np.diff(r[:,2])<=0)
    lips=np.array([r for r in entry['rows'] if r[7]])
    # F032 h270. The five visible noses taper uphill, swinging toward
    # the low roof. Check the approach as well as the step spacing.
    assert len(lips)==5 and np.all(np.diff(lips[:,1])<0)
    span=np.linalg.norm(lips[:,3:5]-lips[:,5:7],axis=1)
    assert 1.04<span[0]<1.12 and .93<span[-1]<1.02
    route=np.asarray(entry['rows'][:6])
    delta=np.diff(route[:,:2],axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(delta[:,1],delta[:,0])))))<np.radians(22)
    for side in (3,5):
        margin=sh.LineString(route[1:,side:side+2])
        assert sh.LineString(route[:,:2]).distance(margin)>.32
    apron=np.array(entry['rows'][1:3])
    assert sh.LineString(apron[:,3:5]).distance(sh.LineString(apron[:,5:7]))>.64
    assert entry['rows'][1][5:7]==up['rows'][-2][5:7]
    for k in (0,3,5):
        assert min(np.linalg.norm(np.diff(lips[:,k:k+2],axis=0),axis=1))>.25


def check_entry555(by):
    south,upper=[by[f'osm_683812140.0:{i}'] for i in (0,1)]
    west,link=by['gsi_rdcl_80.0'],by['join96']
    assert west['rows'][-1]==link['rows'][0]
    assert south['nodes'][1]==link['nodes'][1]==upper['nodes'][0]
    faces=[sh.Polygon(upper['junction'])]
    for e in (south,upper,west,link):
        faces.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    surface=sh.union_all(faces)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(faces))-surface.area)<1e-6
    flight=np.array([r for r in upper['rows'] if r[1]<338 and r[7]])
    for k in (0,3,5):
        run=np.linalg.norm(np.diff(flight[:,k:k+2],axis=0),axis=1)
        assert run.min()>.25 and run.max()>2
    for r in south['rows'][7:-1]:
        assert np.linalg.norm(np.subtract(r[3:5],r[:2]))>.60


def check_steps633(by):
    low,mid,high=[by[f'osm_123167254.0:{k}'] for k in range(3)]
    tube,west,east,link=[by[k] for k in ('osm_679798425.0','osm_403822730.0',
                                          'gsi_rdcl_73.0','join95')]
    assert tube['rows'][-1]==low['rows'][0]
    assert east['rows'][-1]==link['rows'][0]
    assert low['nodes'][1]==mid['nodes'][0]==link['nodes'][1]
    assert mid['nodes'][1]==high['nodes'][0]==west['nodes'][1]
    # Compare every pair of overlapping floor panels, including the
    # outside corners of the underpass where the centreline misses.
    overhead=by['osm_680062761.0:2']
    i,j=np.where(sh.intersects(np.array(bands(tube))[:,None],bands(overhead)))
    assert len(i)>0
    for a,b in zip(i,j):
        ceiling=min(r[2] for r in overhead['rows'][b:b+2])
        assert ceiling-max(r[2] for r in tube['rows'][a:a+2])>2.1
    faces=[]
    for e in (tube,low,mid,high,west,east,link):
        if 'junction' in e:faces.append(sh.Polygon(e['junction']))
        faces.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        rows=np.array(e['rows'])
        if e is tube:rows=rows[rows[:,1]>316]
        if e is west:rows=rows[(rows[:,0]>624)&(rows[:,1]>328.15)]
        if e is high:rows=rows[rows[:,1]<350]
        lips=rows[rows[:,7]==1]
        for k in (0,3,5):
            assert min(np.linalg.norm(np.diff(lips[:,k:k+2],axis=0),axis=1))>.25,e['id']
        if e in (west,mid,link,low):
            assert rows[-3,2]==rows[-1,2] and not rows[-3,7]
    surface=sh.union_all(faces)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(faces))-surface.area)<1e-6


def check_court589(by):
    west,blind=[by[f'osm_403817511.0:{i}'] for i in (6,7)]
    hill=by['osm_683812142.0']
    assert west['nodes'][1]==blind['nodes'][0]==hill['nodes'][0]
    faces=[sh.Polygon(blind['junction'])]
    for arm in (west,blind,hill):
        faces.extend(bands(arm)[int(arm.get('shared_start',False)):-1 if arm.get('shared_end') else None])
    surface=sh.union_all(faces)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(faces))-surface.area)<1e-6
    # Both sides of the turn must keep going uphill in plan.
    assert np.all(np.diff(np.array(hill['rows'][1:18])[:,[4,6]],axis=0)>0)


def check_gate593(by):
    west,link=[by[f'osm_683812140.0:{i}'] for i in (3,4)]
    south=by['osm_683812142.0']
    foot,middle,north=[by[f'osm_123167254.0:{i}'] for i in ('2','2b','3')]
    spur=by['gate593:east']
    from survey import terrain
    approach=np.array(south['rows'])
    # The east bank of the gate steps out, but 2711 runs through it.
    slot=approach[(approach[:,1]>341)&(approach[:,1]<353)]
    edge=sh.LineString(slot[:,5:7])
    for p in [(597.48,351.391),(597.224,352.248),(597.593,352.374)]:
        assert edge.distance(sh.Point(p))<.07
    axis=sh.LineString([(602.814,337),(596.863,351.385),(595.107,355)])
    assert max(sh.distance(axis,sh.points(slot[:,:2])))<.005
    assert max(ramp_grades(slot))<.10
    bend=approach[(approach[:,1]>374)&(approach[:,1]<382.1)]
    assert len(bend)>=6 and not bend[:,7].any() and max(ramp_grades(bend))<.12
    assert np.max(abs(bend[:,2]-terrain(bend[:,0],bend[:,1])))<.30
    assert west['nodes'][1]==south['nodes'][1]==link['nodes'][0]
    assert link['nodes'][1]==middle['nodes'][1]==north['nodes'][0]
    assert foot['nodes'][1]==middle['nodes'][0]==spur['nodes'][0]
    stone=np.asarray(foot['rows'])
    stone=stone[(stone[:,1]>=352.1)&(stone[:,1]<385.4)]
    assert np.max(np.diff(stone[:,2]))<.18
    assert np.min(np.linalg.norm(stone[:,3:5]-[622.755,351.649],axis=1))<.01
    bend=np.argmin(np.linalg.norm(stone[:,5:7]-[615.39,372.563],axis=1))
    assert abs(stone[bend,5]-615.39)<.01
    assert not stone[bend+1,7] and stone[bend+1,2]==stone[bend,2]
    delta=np.diff(stone[:,:2],axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(delta[:,1],delta[:,0])))))<np.radians(9)
    # Use tread heights between noses, not a continuous ramp.
    y=np.linspace(352.2,385,400)
    x=np.interp(y,stone[:,1],stone[:,0])
    z=stone[np.searchsorted(stone[:,1],y)-1,2]
    assert np.mean(abs(z-terrain(x,y)))<.10
    assert spur['estimated'] and spur['rows'][-1][:2]==[613.69,394.335]
    faces=[]
    for e in (west,link,south,foot,middle,north,spur):
        if 'junction' in e:faces.append(sh.Polygon(e['junction']))
        faces.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        rows=np.array(e['rows'])
        lips=rows[(rows[:,7]==1)&(rows[:,1]>352)]
        for i in (0,3,5):
            assert np.all(np.linalg.norm(np.diff(lips[:,i:i+2],axis=0),axis=1)>.25), e['id']
    surface=sh.union_all(faces)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(faces))-surface.area)<1e-6
    shelf=np.array([r for r in north['rows'] if 423.2<r[1]<430])
    assert len(shelf)>=4 and not shelf[:,7].any() and np.ptp(shelf[:,2])<.3


def check_tread_skew(bank,limit):
    direction=bank[2:,:2]-bank[:-2,:2]
    across=bank[1:-1,3:5]-bank[1:-1,5:7]
    lips=bank[1:-1,7]==1
    dot=np.sum(direction*across,axis=1)
    scale=np.linalg.norm(direction,axis=1)*np.linalg.norm(across,axis=1)
    assert np.all(abs(dot[lips])<np.sin(np.deg2rad(limit))*scale[lips])


def check_hill572(by):
    # The walls meet at different distances along the turn. A diagonal
    # across both corners is acceptable on the rest, not on the steps.
    inner=np.asarray(by['island542:inner']['rows'])
    north=np.asarray(by['island542:north']['rows'])
    west=np.asarray(by['island542:west']['rows'])
    check_tread_skew(west,22)
    assert np.allclose(west[1,5:7],[544.317,340.907])
    assert np.allclose(west[8,3:7],[542.495,338.188,542.852,339.42])
    check_tread_skew(inner,32)
    check_tread_skew(north,36)
    assert np.any(np.all(inner[:,3:5]==[543.904,345.077],axis=1))
    assert np.any(np.all(north[:,3:7]==[535.622,359.231,537.474,359.004],axis=1))
    ramp=north[(north[:,2]>=30.63)&(north[:,2]<=30.91)&(north[:,1]>359.3)]
    assert len(ramp)>=3 and not ramp[:,7].any()
    rise=np.diff(ramp[:,:3],axis=0)
    assert np.all((rise[:,2]>0)&(rise[:,2]<.12*np.linalg.norm(rise[:,:2],axis=1)))

    low=by['osm_683812140.0:2']
    up,down,spur=[by[k] for k in ('osm_683812144.0','osm_683812144.0:north','hill572:west')]
    assert up['nodes'][1]==down['nodes'][0]==spur['nodes'][0]
    assert low['nodes']==[up['nodes'][0],down['nodes'][1]]
    assert spur['rows'][-1][:2]==[525.625,378.095]
    assert np.all(np.diff(np.array(low['rows'])[:,2])<=0)
    faces=[]
    for e in (up,down,low,spur,by['osm_683812140.0:1'],by['island542:west'],
              by['island542:inner'],by['island542:north'],by['osm_683812140.0:3']):
        if 'junction' in e:faces.append(sh.Polygon(e['junction']))
        faces.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        r=np.array(e['rows'])
        noses=r[r[:,7]>0,:2]
        assert np.all(np.linalg.norm(np.diff(noses,axis=0),axis=1)>.25)
    loop=sh.union_all(faces)
    assert loop.geom_type=='Polygon' and len(loop.interiors)==2
    for pt in [(554,384),(542,342)]:
        assert any(sh.Polygon(h).contains(sh.Point(pt)) for h in loop.interiors)
    assert abs(sum(sh.area(faces))-loop.area)<1e-6


def check_arcade_return(by):
    panels=[]
    for e in by.values():
        if 'arcade return /' not in e['source']:continue
        if 'junction' in e:panels.append(sh.Polygon(e['junction']))
        panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    street=sh.union_all(panels)
    assert street.geom_type=='Polygon' and len(street.interiors)==1
    assert sh.Polygon(street.interiors[0]).contains(sh.Point(596,210))
    assert abs(sum(sh.area(panels))-street.area)<1e-6
    spur=np.array(by['gsi_rdcl_289.0:east']['rows'])
    assert np.max(abs(spur[-1,3:5]+spur[-1,5:7]-2*spur[-1,:2]))<.002
    for j in (3,5):
        assert min(np.linalg.norm(spur[1:,j:j+2]-spur[1:,:2],axis=1))>.28
    link=by['return:289']
    assert link['nodes']==[by['osm_308674453.0']['nodes'][1],by['gsi_rdcl_289.0']['nodes'][1]]
    assert link['estimated'] and by['gsi_rdcl_289.0:east']['nodes'][0]==link['nodes'][1]
    for key in ('return:289','osm_480657394.0:0','osm_308674453.0'):
        e=by[key]
        r=np.array(e['rows'][1:-1])
        grade=-np.diff(r[:,2])/np.linalg.norm(np.diff(r[:,:2],axis=0),axis=1)
        assert np.all((grade>=0)&(grade<.12)) and not e['steps']
        if key=='return:289':
            widths=np.linalg.norm(r[:,3:5]-r[:,5:7],axis=1)
            assert widths.min()>1.1 and widths.max()<1.4


def check_market_square(d):
    panels=[]
    for e in d['edges']:
        if not e['source'].startswith('field: east arcade /'):continue
        if 'junction' in e:panels.append(sh.Polygon(e['junction']))
        panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        if 'paving' in e:
            p=e['paving']
            grid=d['ground']
            ring=np.array(p+[e['paving_center']])
            coords=(ring[:,:2]-grid['origin'])/grid['spacing']
            x,y=np.floor(coords.min(axis=0)).astype(int)
            u,v=np.ceil(coords.max(axis=0)).astype(int)
            assert max(max(row[x:u+1]) for row in grid['cm'][y:v+1])<100*min(ring[:,2])
            for a,b in zip(p,p[1:]+p[:1]):
                panels.append(sh.Polygon(np.array([a,b,e['paving_center']])[:,:2]))
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(panels))-surface.area)<1e-6
    assert all(surface.contains(sh.Point(x,y)) for x,y in
               [(408.2,129.3),(443.7,146.4),(455.5,140.5),(473.7,156),(475.5,150)])
    assert any(b[0]=='F209-estimate' for b in d['houses'])
    for _,_,outline,lower in d['houses']:
        if lower is None:
            assert surface.intersection(sh.Polygon(outline).buffer(0)).area<1e-6


def check_quay(roads):
    by={e["id"]:e for e in roads}
    # The passage narrows to 1.13 m. The guide should reach the middle
    # of the mouth, with no sideways step on entering the wider street.
    north,south,side=[np.array(by['osm_890077'+k]['rows'])
                      for k in ('583.0:1','583.0:2','584.0')]
    assert np.array_equal(north[-1,:3],side[-1,:3])
    assert np.array_equal(north[-1,:3],south[0,:3])
    for route in (np.vstack([north[1:],south[1:]]),side):
        d=np.diff(route[:,:2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(d[:,1],d[:,0])))))<np.radians(4)
    assert np.min(np.linalg.norm(side[1:-1,3:7].reshape(-1,2,2)
                                 -side[1:-1,None,:2],axis=2))>.55
    for key in ("611.0","615.0","616.0"):
        e=by["osm_890077"+key]
        assert e["estimated"] and not e["steps"] and min(r[2] for r in e["rows"])>2.3
    assert by["osm_890077616.0"]["layer"]==1
    assert all(sh.LineString([r[:2] for r in e["rows"]]).length>0.5 for e in roads if "OSM east quay" in e["source"])
    limit=sh.LineString([(760.40,275.85),(796.41,300.15),(819.32,314.62)])
    frontage=sh.LineString([row[3:5] for i in (8,9,10)
                            for row in by[f'osm_62102346.0:{i}']['rows'][1:-1]])
    assert frontage.length>65 and sh.Point(796.41,300.15).distance(frontage)<.001
    assert frontage.covered_by(limit.buffer(.01))
    road=np.array(by['osm_62102346.0:9']['rows'][1:-1])
    sidewalk=np.array(by['osm_890077579.0:1']['rows'][1:-1])
    assert np.array_equal(road[:,[5,6,2]],sidewalk[:,[3,4,2]])
    quay_turn=by['osm_890077587.0:0']['rows'][1:-1]
    assert max(ramp_grades(quay_turn))<.13
    # Seven planted strips and the two blocks behind the quay. Detect extra
    # slits, or a link covering the same ground as a second pavement.
    panels=[]
    for e in roads:
        if "890077 waterfront" not in e["source"] and "OSM east quay" not in e["source"]:continue
        if 'paving' in e:panels.append(sh.Polygon(np.asarray(e['paving'])[:,:2]))
        if 'junction' in e:panels.append(sh.Polygon(e['junction']))
        panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and len(surface.interiors)==9
    pier=by['osm_890077596.0:1']
    assert max(ramp_grades(pier['rows'][2:6],pier['side_heights'][2:6]))<.05
    # Check the exposed waterline, including the inset between the two
    # long sections. The last turn at the ferry must have no triangular gap.
    shore=sh.LineString([(726.592,205.656),(729.225,201.387),(790.177,234.046),
                         (789.299,235.510),(794.205,238.138),(795.208,236.430),
                         (846.843,263.839)])
    assert surface.boundary.buffer(.01).covers(shore)
    assert surface.covers(sh.Point(727.9,205.65))
    # The turning apron should reach the surveyed block edge at EPB_0922.
    assert surface.covers(sh.LineString([(700.35,239.53),(705.658,239.076)]))
    assert surface.contains(sh.Point(702,237))
    tip=by["osm_62102347.0:3"]["paving"][2]
    assert 0 < tip[2]-by["osm_62102346.0:7"]["rows"][-3][2] < .045
    areas=sorted(sh.Polygon(h).area for h in surface.interiors)
    assert 23<areas[0]<26 and areas[1]>30
    assert abs(sum(sh.area(panels))-surface.area)<1e-6


def check_wooded_ridge(by):
    assert 'osm_1463673888.0:1' not in by
    assert by['osm_234829112.1:1']['steps']==8
    faces=[]
    for key in ('ridge390:east','ridge390:upper','ridge390:lower','gsi_rdcl_124.0','join94','osm_1463673888.0:0','osm_1463673888.0:2',
                "osm_1463673888.0:3","osm_1463673888.0:shelf","osm_234829113.0:0","ridge390:spur",
                *(f'gsi_rdcl_48.0:{i}' for i in range(4)),
                *(f'osm_234829112.1:{i}' for i in range(2)),
                *(f'osm_234829113.0:{i}' for i in range(1,5))):
        e=by[key]
        if 'junction' in e:faces.append(sh.Polygon(e['junction']))
        faces.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    joined=sh.union_all(faces)
    assert joined.geom_type=='Polygon' and len(joined.interiors)==3
    # The southern return closes the large loop around the wooded hillside.
    # The GSI 48 taper leaves 0.37 m² more exposed on the south side.
    islands=sorted(sh.Polygon(r).area for r in joined.interiors)
    assert np.allclose(islands[:2],[9.372,20.197],atol=.005,rtol=0)
    throat=np.asarray(by['gsi_rdcl_48.0:2']['rows'])[1:9]
    widths=np.linalg.norm(throat[:,3:5]-throat[:,5:7],axis=1)
    assert np.allclose(widths[[0,-1]],[1.1,2.2],atol=.002)
    assert np.all((np.diff(widths)>0)&(np.diff(widths)<.24))
    # Survey centre lines continue past the OSM hairpin to the clip edge.
    ridge=np.asarray(by['osm_234829113.0:4']['rows'])
    assert ridge[:31,7].sum()==ridge[34:,7].sum()==29
    assert np.all(ridge[30:34,2]==117.015) and not ridge[31:34,7].any()
    assert ridge[33,1]-ridge[30,1]>2
    assert max(abs(np.diff(ridge[:,2])))<.171
    for side in (0,3,5):
        assert min(np.linalg.norm(np.diff(ridge[:,side:side+2],axis=0),axis=1))>.25
    incoming=by['osm_234829113.0:0']
    east,upper,lower=[by['ridge390:'+k] for k in ('east','upper','lower')]
    assert incoming['nodes'][1]==east['nodes'][0]==upper['nodes'][0]==lower['nodes'][0]
    assert east['nodes'][1]==by['osm_234829113.0:1']['nodes'][0]
    for arm in (incoming,east,upper,lower):
        r=np.array(arm['rows'])
        j=np.flatnonzero(r[:,7])
        v=r[j,3:5]-r[j,5:7]
        normal=v[:,::-1]*[1,-1]/np.linalg.norm(v,axis=1)[:,None]
        for k in (3,5):
            depth=(np.diff(r[j,k:k+2],axis=0)*normal[1:]).sum(axis=1)
            assert min(depth)>.19,(arm['id'],min(depth))
    for arm,points in [(upper,[(370,596.527),(374.873,597.316),(376.601,597.088),
                               (384.404,593.73),(386.875,593.265),(400.69,592.791)]),
                       (lower,[(370,578.31),(378.223,583.112),(382.029,584.746),
                               (398.888,588.109),(399.989,588.979),(400.69,592.791)])]:
        assert arm['rows'][-1][3:7:2]==[370.,370.]
        assert joined.buffer(.03).covers(sh.LineString(points))
    assert upper['rows'][-1][2]-lower['rows'][-1][2]>9
    spur=by['ridge390:spur']
    assert spur['nodes'][0]==by['osm_1463673888.0:shelf']['nodes'][1]
    assert all(r[2]>=q[2] for r,q in zip(spur['rows'],spur['rows'][1:]))
    assert abs(sum(sh.area(faces))-joined.area)<1e-6


def check_ridge(by):
    lower,upper=[np.array(by[f'osm_234829112.0:{i}']['rows']) for i in (1,2)]
    assert np.array_equal(lower[-1,:7],upper[-1,[0,1,2,5,6,3,4]])
    foot=np.argmin(np.linalg.norm(lower[:,:2]-[530.6115,542.4995],axis=1))
    climb=np.vstack([lower[foot:],upper[-2:1:-1][:,[0,1,2,5,6,3,4,7,8]]])
    for col,start,end in [(3,[529.075,542.054],[521.536,567.999]),
                          (5,[532.148,542.945],[524.609,568.89])]:
        margin=climb[:,col:col+2]
        assert sh.distance(sh.points(margin),sh.LineString([start,end])).max()<.002
        assert np.min(np.linalg.norm(np.diff(margin,axis=0),axis=1))>.22
    plateau=climb[(climb[:,1]>554.8)&(climb[:,1]<557.1)]
    assert len(plateau)>=3 and np.ptp(plateau[:,2])<.16
    assert np.all((np.diff(climb[:,2])>=0)&(np.diff(climb[:,2])<.18))

    assert 'join100' not in by
    panels=[]
    for key in ('osm_234829112.0:2','osm_234829112.0:3','osm_234829112.0:4',
                'osm_454313735.0','gsi_rdcl_123.0','gsi_rdcl_124.0','ridge:south'):
        e=by[key]
        if 'junction' in e:panels.append(sh.Polygon(e['junction']))
        panels.extend(bands(e)[int(e.get('shared_start',False)):])
        rows=np.array(e['rows'])
        mask=rows[1:,7]==1
        v=rows[1:,3:5]-rows[1:,5:7]
        normal=v[:,::-1]*[1,-1]/np.linalg.norm(v,axis=1)[:,None]
        for j in (3,5):
            run=(np.diff(rows[:,j:j+2],axis=0)*normal).sum(axis=1)
            assert min(run[mask])>.18,(key,min(run[mask]))
        assert max(abs(np.diff(rows[:,2])[mask]))<.201
    for a,b in [('gsi_rdcl_123.0','gsi_rdcl_124.0'),('ridge:south','osm_234829112.0:3')]:
        p,q=by[a]['rows'][-1],by[b]['rows'][-1]
        assert p[:7]==q[:3]+q[5:7]+q[3:5] and not (p[7] or q[7])
    merged=sh.union_all(panels)
    assert merged.geom_type=='Polygon' and not merged.interiors
    assert abs(sum(sh.area(panels))-merged.area)<1e-6


def check_saddle(by):
    descent=np.asarray(by['gsi_rdcl_116.0']['rows'])
    north=descent[descent[:,1]>615.62]
    assert np.all(np.diff(north[:,2])<=0)
    for j in (3,5):
        assert np.min(np.linalg.norm(np.diff(north[:,j:j+2],axis=0),axis=1))>.20
    for y,h in [(620,74.35),(624,72.9),(631.42,67.85),(634,66.35)]:
        assert abs(np.interp(y,north[:,1],north[:,2])-h)<.26

    ridge=np.array(by['gsi_rdcl_92.0:0']['rows'][1:-1])
    shelf=ridge[(ridge[:,0]>=506.5)&(ridge[:,0]<=511.5)]
    assert len(shelf)>=5 and not shelf[1:,7].any()
    assert np.all(np.diff(shelf[:,2])<.12*np.linalg.norm(np.diff(shelf[:,:2],axis=0),axis=1))
    assert np.min(np.linalg.norm(ridge[:,3:5]-[485.192,528.474],axis=1))<.10
    assert np.min(np.linalg.norm(ridge[:,5:7]-[485.283,531.666],axis=1))<.10
    normal=(ridge[:,5:7]-ridge[:,3:5])[:,::-1]*[-1,1]
    normal/=np.linalg.norm(normal,axis=1)[:,None]
    for j in (3,5):
        for n in (normal[1:],normal[:-1]):
            assert np.min((np.diff(ridge[:,j:j+2],axis=0)*n).sum(axis=1))>.21
    assert 'join98' not in by and 'join99' not in by
    near,far,lower,upper=[by[k] for k in ('osm_123167254.0:7','osm_123167254.0:8',
                                          'osm_123167321.0:0','osm_234829112.0:0')]
    for a,b in ((near,far),(lower,upper)):
        p,q=a['rows'][-1],b['rows'][-1]
        assert p[:7]==q[:3]+q[5:7]+q[3:5]
    assert near['steps']==far['steps']==0
    assert lower['steps']==13 and upper['steps']==27
    for run in [near['rows'][1:],lower['rows'][-4:],by['osm_234829112.0:1']['rows'][2:18]]:
        v=np.diff(np.array(run)[:,:2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(7)
        for r in run:
            assert min(np.linalg.norm(np.array(r[:2])-r[j:j+2]) for j in (3,5))>.49
    # Project each margin onto the tread normal. A mean run can conceal
    # a nearly vertical inner corner on these two slanting flights.
    for e in (upper,lower):
        rows=np.array(e['rows'])[1:]
        v=rows[1:,3:5]-rows[1:,5:7]
        normal=v[:,::-1]*[1,-1]/np.linalg.norm(v,axis=1)[:,None]
        for j in (3,5):
            run=abs((np.diff(rows[:,j:j+2],axis=0)*normal).sum(axis=1))
            assert min(run[rows[1:,7]==1])>.21,(e['id'],min(run))
    panels=[]
    for key in ('gsi_rdcl_92.0:0','osm_123167254.0:6','osm_123167254.0:7','osm_123167254.0:8',
                'osm_123167321.0:0','osm_123167321.0:1','osm_234829112.0:0','osm_234829112.0:1',
                'saddle:north','gsi_rdcl_116.0','saddle:elbow','saddle:toe'):
        e=by[key]
        if 'junction' in e:panels.append(sh.Polygon(e['junction']))
        panels.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(panels))-surface.area)<1e-6


def check_bath_fork(by):
    up,mid,down,path=[by[k] for k in ('R41','R41out','road41','bath_path')]
    ring=path['paving']
    faces=[]
    for a,b in zip(ring,ring[1:]+ring[:1]):
        t=np.array([path['paving_center'],a,b])
        faces.append(sh.Polygon(t[:,:2]))
        grade=np.linalg.solve(np.c_[t[:,:2],np.ones(3)],t[:,2])[:2]
        assert np.linalg.norm(grade)<.30,grade
    pieces=[*faces,*bands(up)[1:-1],*bands(mid)[1:],*bands(path)[1:8],*bands(down)[-12:]]
    union=sh.union_all(pieces)
    assert union.geom_type=='Polygon' and not union.interiors
    assert abs(sum(sh.area(pieces))-union.area)<1e-6
    a,b=mid['rows'][-1],down['rows'][-1]
    assert a[:7]==b[:3]+b[5:7]+b[3:5]
    street=np.array(up['rows']+mid['rows'][1:]+down['rows'][-2:-14:-1])
    assert np.all(np.diff(street[:,2])<0)
    rise,west,north=[by[k] for k in ('R40','R41fork','road40:0')]
    assert rise['rows'][0][:7]==north['rows'][0][:3]+north['rows'][0][5:7]+north['rows'][0][3:5]
    climb=rise['rows'][-2::-1]+north['rows'][1:8]
    assert np.all(np.diff(np.asarray(climb)[:,2])>0)
    panels=[*bands(rise)[:-1],*bands(west)[1:-1],*bands(up)[1:-1],*bands(north)]
    panels.append(sh.Polygon(np.array(west['paving'])[:,:2]))
    apron=up['paving']
    for a,b in zip(apron,apron[1:]+apron[:1]):
        t=np.array([up['paving_center'],a,b])
        panels.append(sh.Polygon(t[:,:2]))
        m=np.c_[t[:,:2],np.ones(3)]
        assert np.linalg.det(m)>.1 and np.linalg.norm(np.linalg.solve(m,t[:,2])[:2])<.4
    # Four noses occupy the north strip only. Keep the ramp continuous.
    assert up['steps']==4 and up['paved_strip']['side']=='right'
    assert max(ramp_grades(up['rows'][1:6]))<.7
    assert all(not r[7] for r in by['R41a']['rows'][:8])
    flight=np.array(by['R41b']['rows'])
    turn=flight[(flight[:,2]>=26.49)&(flight[:,2]<=28.849)&(flight[:,7]==1)]
    assert len(turn)==16
    for j in (3,5):
        assert np.min(np.linalg.norm(np.diff(turn[:,j:j+2],axis=0),axis=1))>.20
    south=np.asarray(by['R41a']['rows'][1:])
    assert np.max(np.linalg.norm(south[:,:2]-(south[:,3:5]+south[:,5:7])/2,axis=1))<.004
    delta=np.diff(south[1:,:2],axis=0)
    assert np.max(abs(np.diff(np.unwrap(np.arctan2(delta[:,1],delta[:,0])))))<np.radians(6)
    for k in ('R41a','R41b'):
        panels.extend(bands(by[k])[1:])
    ring=rise['paving']
    for a,b in zip(ring,ring[1:]+ring[:1]):
        t=np.array([rise['paving_center'],a,b])
        panels.append(sh.Polygon(t[:,:2]))
        grade=np.linalg.solve(np.c_[t[:,:2],np.ones(3)],t[:,2])[:2]
        assert np.linalg.norm(grade)<.30,grade
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(panels))-surface.area)<1e-6


def check_bath_mouths(by):
    panels=[]
    delta=np.diff(np.array(by['road42']['rows'][1:23])[:,:2],axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(delta[:,1],delta[:,0])))))<np.radians(5)
    for key in ('R44e','bath_path','bath_steps','R44out','road42','BathLane','N202-door','bath-lower','bath-exit','road45:0','road45:1'):
        e=by[key]
        pieces=bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None]
        panels.extend(pieces)
        if key in ('R44out','R44e','bath-lower'):panels.append(sh.Polygon(e['junction']))
        if key!='road45:0':continue
        ring=e['paving']
        for a,b in zip(ring,ring[1:]+ring[:1]):
            t=np.array([e['paving_center'],a,b])
            panels.append(sh.Polygon(t[:,:2]))
            grade=np.linalg.solve(np.c_[t[:,:2],np.ones(3)],t[:,2])[:2]
            assert np.linalg.norm(grade)<.40,(key,grade)
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(panels))-surface.area)<1e-6
    assert by['bath_path']['rows'][-1]==by['bath_steps']['rows'][0]
    assert [r[1] for r in by['bath_steps']['rows'] if r[7]]==[122.56,122.21,121.86,121.51,121.16,120.81]
    grade=np.diff(np.array(by['road45:0']['rows'])[:,:3],axis=0)
    assert np.all(abs(grade[:,2])<.48*np.linalg.norm(grade[:,:2],axis=1))
    assert by['bath-lower']['rows'][-1]==by['bath-exit']['rows'][0]
    # The red facade stays beside the gutter all the way to the crest.
    bend=np.asarray(by['bath-exit']['rows'][:-1])
    for j in (0,3,5):
        delta=np.diff(bend[:,j:j+2],axis=0)
        angle=np.degrees(np.arctan2(delta[:,1],delta[:,0]))
        assert np.all(delta[:,0]>0) and max(abs(np.diff(angle)))<14
    axis=np.gradient(bend[:,:2],axis=0)
    normal=axis[:,::-1]*[-1,1]/np.linalg.norm(axis,axis=1)[:,None]
    widths=((bend[:,3:5]-bend[:,5:7])*normal).sum(axis=1)
    throat=widths[bend[:,0]<193.5]
    assert len(throat)>=5 and .79<min(throat)<=max(throat)<.91
    assert .90<widths[-1]<1.03
    uphill=np.array(by['road45:0']['rows'])
    descent=np.array(by['road45:1']['rows'])
    assert np.array_equal(uphill[-1],descent[0])
    # A smooth cut through the ramp, with one T at the top only.
    for j in (0,3,5):
        line=np.vstack([uphill[-6:,j:j+2],descent[1:6,j:j+2]])
        delta=np.diff(line,axis=0)
        assert np.all(delta[:,1]<0)
        angles=np.unwrap(np.arctan2(delta[:,1],delta[:,0]))
        assert max(abs(np.diff(angles)))<np.radians(23)
    assert max(ramp_grades(descent[:8]))<.56
    # The two ends of the black patch coincide in the N224 and N225 views.
    patch=descent[descent[:,1]<106.7]
    assert len(patch)>=5
    assert np.all(np.diff(patch[:,2]) < 0) and not patch[:,7].any()
    assert max(ramp_grades(patch)) < .32
    for r in (uphill[1:-1],descent[1:8]):
        for j in (0,3,5):
            length=np.linalg.norm(np.diff(r[:,j:j+2],axis=0),axis=1)
            assert np.all(np.abs(np.diff(r[:,2]))<.56*length)



def check_ridge_steps(by):
    low,high=by['bank171:steps']['nodes']
    assert low!=high and low==by['LN119']['nodes'][0]==by['LN143']['nodes'][0]
    assert high==by['LN071']['nodes'][1]==by['LN134']['nodes'][0]
    assert by['bank171:steps']['steps']==6
    rail=np.array(by['LN143']['rows'][1:14])
    rail_width=np.linalg.norm(rail[:,3:5]-rail[:,5:7],axis=1)
    assert .65<min(rail_width)<.68 and 1.28<rail_width[-1]<1.31
    assert np.argmin(rail_width)==4 and np.all(np.diff(rail_width[4:])>0)
    for guide in (rail,np.array(by['LN071']['rows'][1:19])):
        delta=np.diff(guide[:,:2],axis=0)
        assert np.max(abs(np.diff(np.unwrap(np.arctan2(delta[:,1],delta[:,0])))))<np.radians(12)
    rest=np.asarray(by['LN134']['rows'][18:23])
    assert rest[:,7].tolist()==[1,0,0,0,1] and np.ptp(rest[:-1,2])==0
    assert rest[3,3:7].tolist()==[121.9,142.31,123.01,141.83]
    assert np.all(np.diff(rest[:,4])>0) and np.all(np.diff(rest[:,6])>0)
    turn=by['LN119']['rows']
    assert not any(r[7] for r in turn[:7])
    assert max(ramp_grades(turn[1:7]))<.23
    assert [r[7] for r in turn[7:11]]==[1,1,0,1]
    assert max(ramp_grades(turn[8:10]))<.24
    # check_fern178 reprojects all samples at native size with roll.
    cuts=np.asarray(turn[9:22])
    assert cuts[1:,7].all()
    for j in (0,3,5):
        delta=np.diff(np.asarray(turn[2:10])[:,j:j+2],axis=0)
        yaw=np.unwrap(np.arctan2(delta[:,1],delta[:,0]))
        assert max(abs(np.diff(yaw)))<np.radians(23)
    run=np.diff(cuts[:,:2],axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(run[:,1],run[:,0])))))<np.radians(5)
    panels=[]
    for key in ('LN092','LN092-outer','LN071','LN136','R38','R39:screen','LN134','LN119','LN143','bank171:steps'):
        e=by[key]
        pieces=bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None]
        if key in ('LN092-outer','LN119','LN134','LN143','R38'):pieces=pieces[:12]
        if key=='R39:screen':pieces=pieces[-10:]
        panels.extend(pieces)
        if 'paving' in e:
            p=e['paving']
            panels.extend(sh.Polygon([e['paving_center'],a,b]) for a,b in zip(p,p[1:]+p[:1]))
        if 'junction' in e:panels.append(sh.Polygon(e['junction']))
    surface=sh.union_all(panels)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(panels))-surface.area)<1e-6
    assert by['LN092']['rows'][-1]==by['LN092-outer']['rows'][0]
    assert by['LN092']['steps']==4 and by['LN071']['steps']==0
    assert not any(r[7] for r in by['LN071']['rows'])
    stair=np.array(by['LN136']['rows'])
    assert by['LN136']['steps']==4+91+14
    assert np.max(np.abs(np.diff(stair[:,2])))<.18
    assert sum(np.linalg.norm(np.diff(stair[5:97,:2],axis=0),axis=1)>.72)==5
    assert not np.any(stair[97:100,7]) and np.all(stair[100:114,7])
    assert not np.any(stair[114:,7])
    heights=np.array(by['LN136']['side_heights'])
    faces=np.array(by['LN136']['riser_m'])
    assert np.allclose(heights.mean(axis=1),stair[:,2])
    assert np.allclose(stair[113,2]+faces[113]-heights[113],[.135,.015])
    assert np.allclose(heights[114],np.array(by['LN136']['paving'])[-2:,2])
    # N243 315° down 25°. Project the wall and pipe ends independently.
    marks=np.array([[228,567,474,576],[236,495,461,503],[245,440,449,446],
                    [251,392,436,398],[257,355,425,361],[263,320,419,324],
                    [271,288,414,291],[275,260,414,263],[279,233,411,237],
                    [282,212,409,216],[284,193,410,196],[287,179,408,181]])
    yaw,pitch=np.radians([313.05,-25])
    for col,ref in [(5,marks[:,:2]),(3,marks[:,2:])]:
        x,y=(stair[100:112,col:col+2][::-1]-[129.472,97.399]).T
        z=(stair[100:112,2]+faces[100:112])[::-1]-29.139
        f=x*np.sin(yaw)+y*np.cos(yaw)
        depth=f*np.cos(pitch)+z*np.sin(pitch)
        pos=np.vstack((x*np.cos(yaw)-y*np.sin(yaw),f*np.sin(pitch)-z*np.cos(pitch)))
        assert np.max(abs(320+320*(pos/depth).T-ref))<4


def check_west_turn(by):
    pieces=[]
    for key in ('road28','road26:0','road26:1','road26:2','road7:1','join21','LN097','LN146:0','LN102'):
        e=by[key]
        pieces.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        if 'paving' in e:
            ring=e['paving']
            for a,b in zip(ring,ring[1:]+ring[:1]):
                parts=np.array([e['paving_center'],a,b])
                pieces.append(sh.Polygon(parts[:,:2]))
    merged=sh.union_all(pieces)
    assert merged.geom_type=='Polygon' and not merged.interiors
    assert abs(sum(sh.area(pieces))-merged.area)<1e-6
    for a,b in [('road26:0','road26:1'),('road26:1','road26:2'),('road26:2','road7:1'),('join21','LN097')]:
        assert by[a]['rows'][-1]==by[b]['rows'][0]
    foot=by['join21']
    assert foot['steps']==15 and foot['rows'][-1][2]==31.69
    flight=np.array(by['LN097']['rows'])
    assert np.allclose(flight[-4:-2,1:3],[[158.51,45.39],[158.87,45.57]])
    assert np.all(np.diff(flight[:,2])>=0)
    assert np.all(np.diff([p[2] for k in ('road26:1','road26:2','road7:1')
                           for p in by[k]['rows'][1:]])>0)


def check_rail_frontage(by):
    north,link,south=[np.array(by[f'osm_1151227572.0:{i}']['rows']) for i in (2,3,4)]
    # Retain the two surveyed frontages without reintroducing a zigzag
    # at either of the old narrow pavement centres.
    for rows,ends in [(north[-5:-2],[(801.198,507.269),(815.844,534.177)]),
                      (south[1:19],[(799.871,504.432),(789.093,485.174)])]:
        assert sh.distance(sh.points(rows[:,3:5]),sh.LineString(ends)).max()<.19
    path=np.concatenate([north[-5:-1],link,south[1:5]])[:,:2]
    delta=np.diff(path,axis=0)
    heading=np.unwrap(np.arctan2(delta[:,1],delta[:,0]))
    assert np.max(abs(np.diff(heading)))<np.deg2rad(7)


def check_east_walk_bends(roads):
    """Only the reviewed runs. Real switchbacks elsewhere are legitimate."""
    by={e['id']:e['rows'] for e in roads}
    for key,start,end,clearance in (
        ('osm_403816087.0:2',29,39,.44),('house461:east',62,73,.35),
        ('island542:north',46,53,.53),('osm_123166488.0:0',85,93,2.7),
        ('osm_123166675.0:1',0,4,.31),('osm_234829113.0:4',0,5,.31),
        ('osm_308828080.0:2',18,27,.55),('osm_403822730.0',138,145,.42),
        ('osm_403822732.0:0',11,19,.83),('osm_683812142.0',14,37,.30),
        ('osm_683812576.0',23,34,.59)):
        r=np.asarray(by[key][start:end])
        assert len(r)==end-start
        for col in (3,5):
            assert min(np.linalg.norm(r[:,:2]-r[:,col:col+2],axis=1))>=clearance,key
        v=np.diff(r[:,:2],axis=0)
        turns=np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))
        for a,b in zip(turns,turns[1:]):
            assert a*b>=0 or min(abs(a),abs(b))<np.radians(15),key


def check_mouth_guides(roads):
    """The centre walk must not double back across a junction lip."""
    count=0
    for e in roads:
        if e.get('on_paving'):continue
        for end,step in [('shared_start',1),('shared_end',-1)]:
            if not e.get(end) or len(e['rows'])<3:continue
            a,b,c=e['rows'][::step][:3]
            lip=sh.LineString([b[3:5],b[5:7]])
            assert lip.distance(sh.Point(b[:2]))<.003,(e['id'],end)
            first,second=np.diff(np.array([a[:2],b[:2],c[:2]]),axis=0)
            assert first@second>0,(e['id'],end,first,second)
            count+=1
    print('forward junction guides',count)


def check_band_contacts(roads):
    # Omit guide strips inside shared plazas. Their per-plaza tests check
    # the paving itself. Compare real road bands and junctions across IDs.
    edges=[e for e in roads if not e.get('on_paving')]
    footprints=[]
    for e in edges:
        faces=list(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        if 'junction' in e:faces.append(sh.Polygon(e['junction']))
        if 'apron' in e:faces.append(sh.Polygon(np.asarray(e['apron'])[:,:2]))
        footprints.append(sh.union_all(faces))
    for i,j in sh.STRtree(footprints).query(footprints).T:
        if i<=j or edges[i]['layer']!=edges[j]['layer']:continue
        area=(footprints[i]&footprints[j]).area
        assert area<1e-6,(edges[i]['id'],edges[j]['id'],area)


def check_nose_spacing(edges):
    """Distance from each walking margin to the neighbouring stair lip."""
    pairs=0
    short={}
    # Screening threshold only. N013 has a photographed fan at the rail.
    checked={'park:gate':.15,'osm_403817508.0:2':.25,'osm_403822729.0:0':.17,
             'osm_1463673888.0:2':.15,'back:stone':.18,
             'side5':.16,'w683812577-0':.17,'island542:west':.23,'back:drop':.19,'osm_123167321.0:4':.19}
    for edge in edges:
        if edge['steps']<2:continue
        rows=np.asarray(edge['rows'])
        mask=rows[:,7]==1
        parts=[rows[mask,3:5],rows[mask,5:7]]
        if 'elbows' in edge:
            parts.insert(1,np.asarray(edge['elbows'])[mask])
        if 'nose_cuts' in edge:
            assert not {'elbows','paved_strip'} & edge.keys()
            assert 'tracks' not in edge or edge['id']=='LN105'
            if 'side_heights' in edge:
                # A sloped toe can only modify an actual descending
                # face or the shared exit, never the tread above.
                assert edge['id']=='LN011:1'
                assert np.all(np.asarray(edge['side_heights'][:-2])==rows[:-2,2:3])
            for k in edge['nose_cuts']:
                assert mask[int(k)]
            lines=np.array([sh.LineString(lip_points(edge,i)) for i in np.flatnonzero(mask)])
            assert sh.is_simple(lines).all()
            spacing=sh.distance(lines[1:],lines[:-1])
            if edge['id']=='LN105':
                assert min(spacing)>.15
            elif edge['id']=='bank171:steps':
                # The chipped wall end and last shallow lip pinch in.
                assert np.all(spacing>[.17,.24,.20,.21,.14])
            elif edge['id']=='LN011:1':
                # Two shallow stone sills in front of the first broad
                # tread. Check their tapered ends as well as the flight.
                assert spacing[-1]>.08 and min(spacing[:-1])>.13
                assert np.all(spacing[-6:-1]>.19)
            elif edge['id']=='LN039':
                # Keep the existing blind upper turn. Its inside corner
                # tapers to 113 mm. Both walking lines must clear 200 mm.
                assert min(spacing[:18])>.195 and spacing[20]>.11
                assert min(np.delete(spacing,20))>.18
            elif edge['id']=='LN134':
                # Fourth and fifth visible noses meet the wall on a bias.
                assert spacing[3]>.165 and min(np.delete(spacing,3))>.18
            elif edge['id']=='LN023':
                # At the small lamp the outside tips of 6 and 7 pinch in.
                assert len(spacing)==34 and .17<spacing[-6]<.18
                assert min(np.delete(spacing,-6))>.19
            else:
                assert spacing.min()>.18
            panels=bands(edge)[int(edge.get('shared_start',False)):-1 if edge.get('shared_end') else None]
            assert sh.is_valid(panels).all()
            assert abs(sh.area(panels).sum()-sh.union_all(panels).area)<1e-6
        elif 'nose_cuts' in edge.get('paved_strip',{}):
            strip=edge['paved_strip']
            assert strip['side'] in ('left','right') and not edge.get('tracks')
            r=nose_rows(edge)
            cuts=strip['nose_cuts']
            assert all(mask[int(k)] and strip['first']<=int(k)<strip['last'] for k in cuts)
            contours=[[r[i,3:5],*cuts.get(str(i),[]),r[i,5:7]] for i in np.flatnonzero(mask)]
            lines=np.array([sh.LineString(p) for p in contours])
            assert sh.is_simple(lines).all() and min(sh.distance(lines[:-1],lines[1:]))>.15
            for lip in contours:
                assert min(np.diff(lip,axis=0)@(lip[-1]-lip[0]))>0
            # Check the thin apron past each short tip as well as the
            # portion of the tread which is reached by stepping up.
            rims=[list(p) for p in contours]
            for k in strip.get('short_right',{}):
                rims[int(k)-strip['first']].append(rows[int(k),5:7])
            panels=[sh.Polygon(p[::-1]+q) for p,q in zip(rims[:-1],rims[1:])]
            assert sh.is_valid(panels).all()
            assert abs(sh.area(panels).sum()-sh.union_all(panels).area)<1e-6
        else:
            lines=sh.linestrings(np.stack(parts,axis=1))
        for side in (.15,.85):
            feet=sh.line_interpolate_point(lines,side,normalized=True)
            width=np.minimum(sh.distance(feet[1:],lines[:-1]),sh.distance(feet[:-1],lines[1:]))
            key=edge['id']
            assert np.all(np.isfinite(width)) and np.all(width>0),key
            if key=='LN039':assert min(width)>.2
            if key in checked:
                assert min(width)>=checked[key],(key,min(width))
            if min(width)<.15:
                short[key]=min(short.get(key,.15),round(float(min(width)),4))
        pairs+=len(lines)-1
    print('stair pairs',pairs,'short margins',short)


def check(d):
    check_nose_spacing(d['edges'])
    check_band_contacts(d['edges'])
    check_mouth_guides(d['edges'])
    check_east_walk_bends(d['edges'])
    roads=d['edges']
    assert not audit(d)
    lot=next((e for e in d['edges'] if e['id']=='parking-screen'),None)
    if lot:
        fan=sh.Polygon(np.array(lot['apron'])[:,:2])
        assert not any(fan.intersects(sh.Polygon(h[2])) for h in d['houses'])
    assert len(set(e['id'] for e in roads))==len(roads)
    by_id={e['id']:e for e in roads}
    check_photo_steps(by_id,d['houses'])
    check_slope(by_id)
    check_candidates(by_id)
    check_photo_edges(by_id)
    import photo_return
    photo_return.check(by_id,photo_pixels)
    check_sheet_seams(by_id)
    check_bank_views(by_id)
    check_arcade_walk(by_id)
    check_market_bridge(by_id)
    # Check the underpass in plan and in height separately. The high
    # landing must stay clear of the overhead block, even in projection.
    room=next(h for h in d['houses'] if h[0]=='B2583')
    floor=np.array(by_id['N327:porch']['rows'])[1:]
    assert 2.15<room[3]-floor[:,2].max()<2.4
    assert sh.Polygon(room[2]).covers(sh.LineString(floor[2:6,:2]))
    assert sh.Polygon(room[2]).disjoint(sh.union_all(bands(by_id['N327:steps'])))
    wing=sh.Polygon(np.array(by_id['N327:porch']['apron'])[:,:2])
    for _,_,patch,ceiling in d['houses']:
        if ceiling is None:assert sh.Polygon(patch).buffer(0).intersection(wing).area<1e-6
    check_rail_walk(by_id)
    check_saddle(by_id)
    check_wooded_ridge(by_id)
    check_ridge(by_id)
    check_arcade_return(by_id)
    check_hill572(by_id)
    for key,marks in [('osm_234829116.0:1',[(621.449,467.753),(636.921,486.199)]),('back:blind',[(634.221,484.945),(632.978,485.914)]),
                      ('osm_403822729.0:0',[(673.878,453.435),(658.308,444.561),(647.652,437.456)])]:
        r=np.array(by_id[key]['rows'])
        banks=np.vstack((r[:,3:5],r[:,5:7]))
        for xy in marks:
            assert np.min(np.linalg.norm(banks-xy,axis=1))<.002
        assert np.linalg.norm(r[:,3:5]-r[:,5:7],axis=1)[1:-1].min()>.95
    check_gate593(by_id)
    check_court589(by_id)
    check_steps633(by_id)
    check_entry555(by_id)
    check_f037(by_id)
    check_ridge427(by_id)
    for key,tip in [('slot796',[785.077,443.768,785.563,444.509]),
                    ('bend444',[455.973,418.934,458.346,416.012])]:
        cap=by_id[key+':cap']
        assert cap['estimated'] and cap['rows'][-1][3:7]==tip
        assert cap['nodes'][0]==by_id[key+':out']['nodes'][0]
    cap_rows=np.array(by_id['bend444:cap']['rows'])
    check_tread_skew(cap_rows,12)
    # The asymmetric tip must not pull the last treads towards the wall.
    lips=cap_rows[1:,7]>0
    assert lips.sum()==26 and not lips[-1]
    delta=cap_rows[1:,3:5]-cap_rows[1:,5:7]
    normal=delta[:,::-1]*[1,-1]/np.linalg.norm(delta,axis=1)[:,None]
    for j in (3,5):
        depth=(np.diff(cap_rows[:,j:j+2],axis=0)*normal).sum(axis=1)
        assert np.all(depth[lips]>.22)
    descent=np.array(by_id['bend444:out']['rows'][1:24])
    assert descent[:,7].sum()==22
    assert np.linalg.norm(np.diff(descent[:,:2],axis=0),axis=1).min()>.20
    assert np.max(np.abs(np.diff(descent[:,2])))<.171
    for key,tip in [('steps633:yard',[635.896,356.938,636.749,357.929]),
                    ('grove418:cap',[416.964,435.353,419.053,436.111]),
                    ('house461:cap',[459.583,403.505,461.556,403.525])]:
        spur=by_id[key]
        assert spur['rows'][-1][3:7]==tip and spur['estimated']
        r=np.array(spur['rows'][1:])
        assert (np.diff(r[:,2])>=0).all() and max(np.diff(r[:,2]))<.171
        assert r[-1,7]==0 and r[-1,2]==r[-2,2]
    first=np.array(by_id['steps633:yard']['rows'])
    assert np.linalg.norm(first[np.flatnonzero(first[:,7])[0],:2]-first[1,:2])>5
    assert len([h for h in d['houses'] if h[0].startswith('F032-GSI-')])==11
    check_limit889(by_id)
    check_shelf588(by_id)
    check_hill626(by_id)
    check_cross502(by_id)
    check_lane413(by_id)
    check_f078(by_id)
    assert {'F072-GSI','F078-bell-est'}<={h[0] for h in d['houses']}
    check_offset566(by_id)
    check_ridge530(by_id)
    check_crest706(by_id)
    check_garden730(by_id)
    check_parking826(by_id)
    check_corner469(by_id)
    check_hill503(by_id)
    check_east_elbows(by_id)
    check_court568(by_id)
    check_market_square(d)
    check_quay(roads)
    check_arcade_gate(by_id)
    check_diagonal(by_id)
    check_north_bank(by_id)
    check_stone_forks(by_id)
    check_market_block(by_id)
    check_rail_square(by_id)
    viaduct=next(t for t in east['railways'] if t['id']=='gsi_rail_9')
    under=by_id['osm_123167427.0:under']
    assert viaduct['elevated'] and under['layer']==-1 and under['kind']=='지하도'
    assert sh.LineString(viaduct['pts']).crosses(sh.union_all(bands(under)))
    assert under['rows'][0]==by_id['osm_123167427.0:1']['rows'][-1]
    assert under['rows'][-1]==by_id['osm_123167427.0:exit']['rows'][0]
    assert max(row[2] for row in under['rows'])<6.1
    passage=by_id['osm_1306592138.0']
    bank=np.array(by_id['osm_1306592139.0:1']['rows'])
    assert np.flatnonzero(bank[:,8]==0).tolist()==list(range(24,30))
    widths=np.linalg.norm(bank[24:30,3:5]-bank[24:30,5:7],axis=1)
    assert min(widths)>4.20 and max(widths)<4.25
    assert passage['layer']==-1 and passage['estimated']
    assert passage['rows'][0]==by_id['osm_1306592139.0:1']['rows'][-1]
    assert passage['rows'][-1]==by_id['osm_403822731.0:0']['rows'][0]
    # F133 looks down the upper flight through a gate, not a solid wall.
    gate={h[0]:h for h in d['houses'] if h[0].startswith('EPB_0010')}
    yard=by_id['rail:yard']
    assert yard['nodes'][0]==by_id['rail:stone']['nodes'][1]
    assert yard['rows'][0]==by_id['rail:stone']['rows'][-1]
    deck=gate['EPB_0010']
    assert deck[3]-max(r[2] for r in yard['rows'])>2.1
    walk=sh.union_all(bands(yard))
    assert walk.intersection(sh.Polygon(deck[2])).area>3.8
    for side in ('east','west'):
        wing=gate['EPB_0010:'+side]
        assert wing[3] is None and walk.distance(sh.Polygon(wing[2]))>.16
    assert not yard["steps"] and yard["rows"][-1][0]<428.0 and walk.is_valid
    building={h[0]:h for h in d['houses'] if h[0].startswith('EPB_1047')}
    deck=building['EPB_1047']
    assert deck[3]-max(row[2] for row in passage['rows'])>=2.4
    floor=sh.union_all(bands(passage))
    assert floor.intersection(sh.Polygon(deck[2])).area>10
    for side in ('north','south'):
        wing=building['EPB_1047:'+side]
        assert abs(wing[1]+5-deck[3])<.001
        assert not floor.intersects(sh.Polygon(wing[2]))
    check_bath_fork(by_id)
    lane=by_id['LN059']
    tiles=[*bands(by_id['tile-s']),*bands(by_id['tile-n'])]
    assert sh.union_all(tiles).buffer(.001).covers(sh.union_all(bands(by_id['entry'])))
    ring=lane['paving']
    pieces=tiles+list(bands(lane)[1:-1])+[sh.Polygon(lane['junction'])]
    pieces.extend(bands(by_id['LN051'])[1:-1])
    pieces.extend(bands(by_id['LN051:lower'])[1:-1])
    pieces.append(sh.Polygon(by_id['N110:door']['junction']))
    pieces.extend(bands(by_id['N110:door'])[1:])
    upper=by_id['LN073:2']
    pieces.extend(bands(upper)[:-1])
    steps=np.array(upper['rows'][:-1])
    noses=np.flatnonzero(steps[:,7])
    assert len(noses)==upper['steps']==21
    assert np.allclose(steps[noses[-1],:3],[290.742,161.609,16.927],atol=.01)
    slope=steps[noses[-1]:]
    assert 5.8<np.linalg.norm(np.diff(slope[:,:2],axis=0),axis=1).sum()<6.5
    for col in (3,5):
        run=np.linalg.norm(np.diff(slope[:,col:col+2],axis=0),axis=1)
        assert np.all((np.diff(slope[:,2])>0)&(np.diff(slope[:,2])<.25*run))
    for a,b in zip(ring,ring[1:]+ring[:1]):
        pieces.append(sh.Polygon(np.array([a,b,lane['paving_center']])[:,:2]))
    union=sh.union_all(pieces)
    assert union.geom_type=='Polygon' and not union.interiors
    assert abs(sum(sh.area(pieces))-union.area)<1e-6
    strip=lane['paved_strip']
    assert lane['steps']==12 and strip['side']=='right'
    assert [i for i,r in enumerate(lane['rows']) if r[7]]==list(range(strip['first'],strip['last']+1))
    check_bath_mouths(by_id)
    check_ridge_steps(by_id)
    check_west_turn(by_id)
    check_waterfront(by_id)
    check_boulevard(by_id)
    check_arcade_forks(by_id)
    check_diagonal_228(by_id)
    check_hairpin(by_id)
    check_rail_frontage(by_id)
    check_east_ferry(by_id)
    check_tree(by_id)
    check_ferry(by_id)
    check_station_front(by_id)
    check_wood(by_id)
    check_spur(by_id)
    check_forest(by_id)
    arm=by_id['w1463673886-0']
    head=by_id['LN131']['on_paving']
    terrace=sh.Polygon(np.array(by_id[head]['paving'])[:,:2])
    parts=[*bands(by_id['LN039']),terrace,*bands(arm)]
    surface=sh.union_all(parts)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(parts))-surface.area)<1e-6
    assert not arm['steps'] and arm['nodes'][1]==by_id[head]['nodes'][0]
    offsets=np.diff(np.array(arm['rows'])[:,:3],axis=0)
    assert np.all(abs(offsets[:,2])<.12*np.linalg.norm(offsets[:,:2],axis=1))
    for k in ('LN034','LN131',head):
        assert by_id[k]['on_paving']==head
        assert surface.buffer(.001).covers(sh.union_all(bands(by_id[k]))),k
    for e in roads:
        if 'on_paving' in e:
            assert e['on_paving'] in (head,'N391:bank','station:crosswalk','station:plaza','join97','osm_160609401.0:1','join108','osm_485587686.0:1','osm_62102346.0:12','osm_62102346.0:15','osm_887936498.0:1','osm_389515938.0:0','tile-s','shade-apron','road71','road75:2','road70','road69:2','road50','road57:0','station-fork','w389515937-0:1','w887936479-0','road93','rail10:cross','osm_1384191899.0:0','osm_1151227571.0:0','osm_123167178.0:7','osm_1151227576.0:1')
    incoming,outgoing,turn=(by_id[k] for k in ('road52:0','road52:1','w123167252-0'))
    assert incoming['rows'][-1][:7]==outgoing['rows'][0][:7]
    surface=sh.union_all([*bands(incoming),*bands(outgoing)])
    assert turn['shared_start'] and len(turn['rows'])==2
    assert surface.covers(bands(turn)[0])
    bank=np.array(incoming['rows'])[:,3:5]
    nose=bank[(bank[:,1]>-50.5)&(bank[:,1]<-46.9)]
    vec=np.diff(nose,axis=0)
    assert len(nose)>=7 and np.max(np.abs(np.diff(np.unwrap(np.arctan2(vec[:,1],vec[:,0])))))<np.deg2rad(16)
    assert [126.38,-56.38] in bank.tolist()
    assert surface.covers(sh.Point(125,-55)) and not surface.covers(sh.Point(126,-54))
    crossing=by_id['station:crosswalk']
    apron=sh.Polygon(np.array(crossing['paving'])[:,:2])
    east_arm=by_id['N458:front']
    through,plate,exit_lane=(by_id[k] for k in ('N460:through','N462:plate','N462:exit'))
    assert crossing['nodes'][0]==turn['nodes'][1]
    for arm,other,k in ((crossing,through,'N460:turn'),(through,plate,'N462:sill'),(plate,exit_lane,'N462:wood')):
        assert arm['rows'][-1]==other['rows'][0]
        assert arm['nodes'][1]==other['nodes'][0] and arm['nodes'][1] in by_id[k]['nodes']
    assert exit_lane['nodes'][1]==east_arm['nodes'][1]
    assert by_id['N460:turn']['nodes'][0]==by_id['w533075207-0']['nodes'][0]
    approaches=sh.union_all([*bands(incoming)[1:],*bands(east_arm)])
    assert apron.is_valid and apron.intersection(approaches).area<1e-6
    joined=apron.union(approaches)
    assert joined.geom_type=='Polygon' and not joined.interiors
    for guide in (crossing,through,plate,exit_lane,by_id['N460:turn']):
        assert joined.covers(sh.union_all(bands(guide)))
    treads=[*bands(by_id['N462:sill'])[1:],*bands(by_id['N462:wood'])[1:]]
    total=sh.union_all([joined,*treads])
    assert total.geom_type=='Polygon' and not total.interiors
    assert abs(total.area-joined.area-sum(p.area for p in treads))<1e-6
    assert sh.union_all(bands(by_id['road64'])[1:]).covers(sh.LineString(
        [(215,-55.75),(222.7,-51.6),(227.3,-43.9),(232,-36.1)]))
    check_fixed_lane(by_id)
    check_gate(by_id)
    assert by_id['LN126']['steps']==0 and by_id['east-door']['steps']==14
    door=np.array(by_id['east-door']['rows'])
    span=np.linalg.norm(door[:,3:5]-door[:,5:7],axis=1)
    assert 3.29<span[1:-1].min()<3.32 and 3.58<span[1]<3.62 and 3.5<span[-2]<3.6
    distance=np.linalg.norm(np.diff(door[14:0:-1,:2],axis=0),axis=1)
    assert .27<distance[3]<.29 and .51<distance[10]<.54
    assert all(e['steps']==0 for e in roads if e['id'].startswith('LN055:'))
    assert by_id['LN128']['steps']==0 and by_id['LN128:upper']['steps']==0
    upper=by_id['LN128:upper']
    rise,yard=by_id['LN128:rise'],by_id['LN128:court']
    assert rise['steps']==2 and yard['steps']==3
    assert upper['nodes'][1]==rise['nodes'][0]==yard['nodes'][0]
    assert len(set(rise['nodes']+yard['nodes']))==3
    assert rise['riser_m'][5]<rise['riser_m'][8]
    # Verify the three actual strips, not the chord across a winding nose.
    ns=read(Path(__file__).resolve().parents[2]/'game/world/districts/east/NorthSteps.json')
    trunk,left,right,ramp=[by_id['north-'+k] for k in ('steps','left','right','ramp')]
    assert [e['steps'] for e in (trunk,left,right)]==[17,7,5]
    assert left['rows'][0][:3]==right['rows'][0][:3]==trunk['rows'][-1][:3]
    assert right['rows'][-1][:3]==ramp['rows'][0][:3]
    assert right['elbows'][-1]+right['rows'][-1][5:7]==ramp['rows'][0][3:7]
    for j in range(6):
        a,b=left['rows'][j],right['rows'][j]
        assert a[5:7]==b[3:5] and a[2]==b[2]==ns['low']+(17+j)*ns['rise']
        line=[a[3:5],a[5:7],right['elbows'][j],b[5:7]]
        expected_line=ns['steps'][16+j]['front'] if j<5 else ns['steps'][20]['back']
        if j==0:
            # N102 h315 and N099 h270 put the inside corner farther
            # up the wall. The other three fan points remain fixed.
            expected_line=[[242.9345,181.3574],*expected_line[1:]]
            assert left['rows'][0][3:7]==trunk['rows'][-1][3:7]
        assert line==expected_line
    assert right['rows'][-1][3:5]==ns['steps'][22]['back'][0]
    fan=[*bands(trunk),*bands(left),*bands(right),*bands(ramp)]
    surf=sh.union_all(fan)
    assert surf.geom_type=='Polygon' and not surf.interiors
    assert abs(sum(sh.area(fan))-surf.area)<1e-6
    assert surf.intersection(sh.Polygon(ns['plinth'])).area<1e-7
    assert 'north-exit' not in by_id
    apron=by_id['north-landing']['rows']
    road=by_id['road16:2']['rows']
    assert apron[-1]==road[0]
    assert np.all(np.diff([r[1] for r in apron+road[1:]])>0)
    outer=by_id['LN053-outer']
    assert outer['steps']==13 and not any(p[7] for p in outer['rows'][-13:])
    side=np.array(by_id['join18']['rows'])
    assert side[:,7].sum()==by_id['join18']['steps']==9
    for j in (3,5):
        depths=np.linalg.norm(np.diff(side[2:-1,j:j+2],axis=0),axis=1)
        assert depths.argmax()==6 and depths.min()>.18 and depths[6]>.85
    return98=np.array(outer['rows'][-13:])
    assert np.all(np.diff(return98[:,2])<0) and max(ramp_grades(return98))<.45
    assert outer['rows'][0]==by_id['LN053']['rows'][-1]
    assert outer['rows'][-1][:7]==by_id['join18']['rows'][-1][:3]+by_id['join18']['rows'][-1][5:7]+by_id['join18']['rows'][-1][3:5]
    assert all(not r[7] for r in outer['rows'] if 160.4<r[0]<169.25 or r[1]<164.1)
    forks=[sh.Polygon(by_id[k]['junction']) for k in ('LN117','LN044')]
    for k in ('LN021','LN026','LN044','LN105','LN117'):
        e=by_id[k]
        forks.extend(bands(e)[1:-1 if e.get('shared_end') else None])
    high,low=by_id['LN091'],by_id['LN045']
    forks.extend([sh.Polygon(high['junction']),*bands(high)[1:],*bands(low)[:-1]])
    assert high['steps']==17 and low['steps']==10
    assert max(ramp_grades(low['rows'][11:18]))<.36
    assert not any(r[7] for r in low['rows'][:7])
    assert all(r[7] for r in low["rows"][-11:-3])
    from survey import gsi
    area=sh.box(228,277,242,294)
    banks=sh.union_all([sh.LineString(l) for l in gsi['2221']
                        if len(l)>1 and sh.LineString(l).intersects(area)])
    for arm in (high['rows'][1:],low['rows'][:-1]):
        ends=np.array(arm)[:,3:7].reshape(-1,2)
        assert sh.distance(sh.points(ends),banks).max()<.04
    # LN044: preserve the landing, then one lip and a continuous ramp.
    head=np.array(by_id['LN044']['rows'][-8:])
    boundary=sh.box(204,269,209,274)
    sides=sh.union_all([sh.LineString(l) for l in gsi['2221']
                        if len(l)>1 and sh.LineString(l).intersects(boundary)])
    assert sh.distance(sh.points(head[:,3:7].reshape(-1,2)),sides).max()<.02
    assert head[:,7].tolist()==[1,0,0,1,0,0,0,0] and head[0,2]==head[1,2]
    assert np.all(np.diff(head[3:,2])>0) and max(ramp_grades(head[3:]))<.15
    assert np.linalg.norm(head[-1,3:5]-head[-1,5:7])>1.45
    saddle=sh.union_all(forks)
    assert saddle.geom_type=='Polygon' and not saddle.interiors
    assert abs(sum(sh.area(forks))-saddle.area)<1e-6
    link=np.array(by_id['LN021']['rows'])
    assert not link[4:6,7].any() and np.ptp(link[4:6,2])<.02
    assert np.linalg.norm(link[5,:2]-link[4,:2])>1.20
    assert link[-3,2]==link[-2,2]==link[-1,2]
    # N008: the middle two treads of the fan spread on the cover side. Check
    # depth at both ends, not just the turn of the walking line.
    stair=np.asarray(by_id['LN117']['rows'])
    lip=np.flatnonzero(stair[:,7])[-1]
    run=stair[lip-6:lip+1]
    assert run[1:,7].all() and np.all(stair[lip:,2]==46.48)
    outside,inside=[np.linalg.norm(np.diff(run[:,j:j+2],axis=0),axis=1) for j in (3,5)]
    assert np.all(outside[-3:-1]>.5) and np.all(inside[-3:-1]<.27)
    assert .23<outside[-1]<.29 and outside[-1]<inside[-1]
    n=(run[:,5:7]-run[:,3:5])[:,::-1]*[-1,1]
    n/=np.linalg.norm(n,axis=1)[:,None]
    for j in (3,5):
        delta=np.diff(run[:,j:j+2],axis=0)
        assert min(np.min((v*delta).sum(axis=1)) for v in [n[1:],n[:-1]])>.19
    lower=by_id['LN117']['rows'][-1]
    assert lower[:3]+lower[5:7]+lower[3:5]==by_id['LN128']['rows'][-1][:7]
    for a,b in [('LN128:rise','join27'),('join27','w683812577-0')]:
        assert by_id[a]['rows'][-1][:7]==by_id[b]['rows'][0][:7]
        assert sh.area(sh.intersection(sh.union_all(bands(by_id[a])),sh.union_all(bands(by_id[b]))))<1e-7
    bend=np.array(by_id['N142']['rows'])
    assert by_id['N142']['rows'][-1]==by_id['LN053']['rows'][0]
    noses=bend[bend[:,7]==1]
    assert np.ptp(np.diff(noses[:,0]))>.2 and np.ptp(np.diff(noses[:,2]))>.015
    assert len(noses)==10
    assert abs(noses[-2,3]-noses[-2,5])>.30 and .21<noses[0,5]-noses[0,3]<.25
    # The lid has a long tread followed by a fan of stone steps.
    widths=np.linalg.norm(noses[:,3:5]-noses[:,5:7],axis=1)
    # Both level views show the metal lid projecting over the narrow
    # curb on the south side. Its front extends beyond the next stone.
    assert 1.00<widths[2]<1.03 and .87<widths[3]<.90
    assert noses[3,6]-noses[2,6]>.08
    assert .53<noses[2,0]-noses[1,0]<.56 and 1.16<max(widths)<1.17
    assert noses[0,0]>147.5 and 147.10<bend[0,0]<147.45
    slope=np.array(by_id['LN053']['rows'])
    widths=np.linalg.norm(slope[:,3:5]-slope[:,5:7],axis=1)
    # Clear of the raised edge. check_farm_drain also measures the full apron.
    assert widths[5]>1.10 and .58<min(widths)<.61 and min(widths[14:])>.78
    upper,lamp,lower,door=[by_id[k] for k in ('LN087:0','LN087:lamp','LN087:1','side0')]
    # N114 h135/h180: the first noses end closer to the rail
    # than the one at the lamp. The outer drain remains continuous.
    west114=by_id['LN138']
    ramp=west114['paved_strip']
    assert ramp['side']=='right'
    at=np.array(west114['rows'][ramp['first']-1:ramp['last']+1])
    span=np.linalg.norm(at[:,3:5]-at[:,5:7],axis=1)
    noses=span*(1-np.array(ramp['fractions']))
    assert np.allclose(noses[1:7],[.75,.76,.90,.86,.94,.97],atol=.012)
    assert ramp['last']==len(west114['rows'])-1 and set(ramp['nose_cuts'])=={'8','9'}
    assert not at[9,7] and .62<noses[7]<.67 and 1.28<noses[8]<1.36
    assert min(span-noses)>.48
    # At N112 the lamp is visible beyond the T. The next six steps
    # are the same ones as N114, not an extra run on the east arm.
    visible=nose_rows(west114)[2:8]
    for k,marks in [(3,[(144,114),(141,107),(139,101),(139,96),(143,92),(147,88)]),
                    (5,[(181,115),(181,108),(182,103),(181,98),(184,94),(185,89)])]:
        screen=photo_pixels(visible[:,[k,k+1,2]],(109.76,172.54,62.09),281.6)
        assert np.max(abs(screen-marks))<8
    strip112=upper['paved_strip']
    assert strip112['side']=='left' and upper['steps']==10
    first,last=strip112['first'],strip112['last']
    # Keep the angled walk beside the upper five, followed by a sloped
    # pad and the five full-width lips. Two flat cuts shape the grade.
    run112=nose_rows(upper)
    steps=np.flatnonzero(run112[:,7])
    assert steps.tolist()==[3,4,5,6,8,10,11,12,13,14]
    pitch112=np.linalg.norm(np.diff(run112[steps,:2],axis=0),axis=1)
    assert pitch112[4]>.95 and max(pitch112[5:])<.36
    drain=np.array(upper['rows'][first-1:last+1])
    drain[:,5:7]=run112[first-1:last+1,3:5]
    assert max(ramp_grades(drain))<.60
    south=np.array(by_id['LN047']['rows'][-11:-1])
    assert not south[3:,7].any() and max(ramp_grades(south[3:]))<.36
    # LN087 walking guide must cross the last nose on the way to LN036.
    a,b,c=np.array(lower['rows'][-3:])[:,:2]
    assert 0 < (b-a)@(c-a) < (c-a)@(c-a)
    assert sh.Point(b).distance(sh.LineString([a,c])) < .001
    assert upper['rows'][-1]==lamp['rows'][0] and lamp['rows'][-1]==lower['rows'][0]
    assert door['rows'][1][3:7]==lamp['rows'][0][3:5]+lamp['rows'][1][3:5]
    assert lamp['kind']=='비탈' and lamp['steps']==0
    assert max(ramp_grades(lamp['rows']))<.45
    widths=np.linalg.norm(np.array(lamp['rows'])[:,3:5]-np.array(lamp['rows'])[:,5:7],axis=1)
    assert np.all((widths[2:]>1.95)&(widths[2:]<2.22))
    assert door['steps']==28 and door['rows'][-1][2]==64.8
    r=np.array(door['rows'])
    assert door['side_heights'][1]==[lamp['rows'][j][2] for j in (0,1)]
    assert np.allclose(r[2,2]-door['side_heights'][1],[.115,.265])
    assert np.allclose(np.diff(r[2:7,2]),[.146,.142,.121,.131])
    pad=np.array(door['paving'])
    assert np.all(pad[:,2]==r[3,2])
    assert np.array_equal(pad[-3:,:2],r[2:5,3:5])
    parts=[*bands(door)[1:],*bands(lamp),*bands(upper)[-3:],*bands(lower),
           sh.Polygon(pad[:,:2])]
    shape=sh.union_all(parts)
    assert shape.geom_type=='Polygon' and not shape.interiors
    assert abs(sh.area(parts).sum()-shape.area)<1e-6
    assert np.min(np.linalg.norm(np.diff(r[r[:,7]==1,:2],axis=0),axis=1))>.16
    assert upper['shared_start'] and by_id['LN047']['shared_end']
    assert by_id['LN138']['shared_start']
    # N197 gate: all three paths meet at the same level, with no
    # step across the glass-block frontage and five by the downpipe.
    front=by_id['LN013']
    foot=np.array(front['rows'])
    assert np.all(foot[2:7,7]) and not foot[7,7]
    # N191 and N197 agree on a worn riser before the drain and
    # a smooth pad immediately above the diagonal lip.
    assert foot[8,7] and not foot[14,7] and foot[13,7] and foot[15,7]
    assert .07 < front['riser_m'][8] < .09
    assert np.linalg.norm(foot[9,:2]-[79.92,123.70])<.06
    assert foot[9,7] and not foot[10:13,7].any()
    # N197 at the glass blocks. The first three noses are nearly
    # horizontal in the front view, with no pinch on the gate side.
    ends197=np.stack([foot[2:5][:,[i,i+1,2]] for i in (3,5)],axis=1)
    lips=photo_pixels(ends197,(77.58,120.40,45.90),23)[...,1]
    assert np.max(abs(lips-[[304,301],[278,277],[255,256]]))<9
    assert np.max(np.ptp(lips,axis=1))<10
    assert np.min(np.linalg.norm(np.diff(foot[2:7,5:7],axis=0),axis=1))>.16
    # N191: narrow ramp by the drain, then a widening turn.
    width191=np.linalg.norm(foot[9:18,3:5]-foot[9:18,5:7],axis=1)
    assert np.all((width191[:4]>1.04)&(width191[:4]<1.20))
    assert np.all(np.diff(width191[3:])>0) and width191[-1]<1.50
    assert np.max(np.abs(np.diff(width191)))<.15
    assert not any(r[7] for r in by_id['LN011:ridge']['rows'][:8])
    for k in ('LN011:ridge','LN013'):
        r=np.array(by_id[k]['rows'][1:-1])
        v=np.diff(r[:,:2],axis=0)
        assert np.abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))).max()<np.radians(25)
    check_west_turns(by_id)
    panels=[sh.Polygon(by_id['LN047']['junction']),*bands(by_id['LN047'])[1:-1],
            sh.Polygon(front['junction']),*bands(front)[1:-1],*bands(by_id['LN012'])[1:-1],
            *bands(by_id['LN011:ridge'])[1:-1],*bands(by_id['LN092-outer'])[-12:-1],
            *bands(by_id['LN138'])[1:],
            sh.Polygon(upper['junction']),*bands(upper)[1:],*bands(lamp),*bands(lower),*bands(door)[1:]]
    landing=sh.union_all(panels)
    assert landing.geom_type=='Polygon' and not landing.interiors
    assert abs(sum(sh.area(panels))-landing.area)<1e-6
    # LN134 crosses the tile boundary on a rest and reaches one
    # shared floor, with no upper step across the west walking line.
    base_flight,climb,east_flight=[by_id[k] for k in ('LN134','LN134-outer','LN036')]
    for segment,limit in [(climb['rows'][29:40],22),(by_id['park:west']['rows'][1:14],15),(by_id['LN139']['rows'][1:14],15)]:
        v=np.diff(np.array(segment)[:,:2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(limit)
    # Compare on a fixed vertical scanline between the wall and rail.
    # Positions only, no private images needed for regression checks.
    n167_rows=np.asarray(base_flight['rows'][2:19])
    assert np.all(n167_rows[:,7]==1) and not base_flight['rows'][19][7]
    def scanline(first,eye,yaw,pitch,column):
        result=[]
        for i in range(first,19):
            cut=lip_points(base_flight,i)
            points=[[*xy,base_flight['rows'][i][2]] for xy in cut]
            x,y=photo_pixels(points,eye,yaw,pitch).T
            assert x[0]<column<x[-1] and min(np.diff(x))>0
            result.append(np.interp(column,x,y))
        return np.array(result)
    near=scanline(4,(124.7051,137.2307,43.1126),-24.0956,-24.3323,275)
    far=scanline(2,(126.49,134.80,42.572),334,-27.5709,265)
    assert max(abs(near-[636,546,466,409,362,321,284,251,222,196,170,156,134,120,104]))<7,near
    assert max(abs(far-[270,251,233,218,203,190,177,165,153,142,131,121,108,101,91,83,74]))<6,far
    ridge_path=np.array(east_flight['rows'])
    # The diagonal nose at the tree is much closer to the preceding
    # one on the wall side. Two long sloping shelves separate short runs.
    assert list(np.flatnonzero(ridge_path[:58,7]))==[6,7,9,10,13,15,16,20,21,22,24,36,37,38]
    diagonals=np.linalg.norm((ridge_path[24,3:7]-ridge_path[22,3:7]).reshape(2,2),axis=1)
    assert np.allclose(diagonals,[.37,1.09],atol=.015)
    assert 2.86<np.linalg.norm(ridge_path[20,:2]-ridge_path[16,:2])<2.97
    for x,y in [(136.822,192.242),(134.939,188.167),(137.41,195.34)]:
        assert any(panel.covers(sh.Point(x,y)) for panel in bands(east_flight))
    assert base_flight['rows'][-1]==climb['rows'][0]
    assert lower['rows'][-1]==east_flight['rows'][0] and climb['shared_end']
    assert climb['rows'][-2][3:7]==lower['rows'][-2][5:7]+east_flight['rows'][1][5:7]
    surfaces=[*bands(lower),*bands(east_flight)[:16],*bands(climb)[:-1],*bands(base_flight)[8:]]
    hill=sh.union_all(surfaces,grid_size=.001)
    assert hill.geom_type=='Polygon' and not hill.interiors
    assert abs(sum(sh.area(surfaces))-hill.area)<1e-6
    # N009, including the lower house return and both approaches.
    assert by_id['LN065:front']['steps']==3 and by_id['LN065:0']['steps']==2
    from survey import world
    door=next(h for h in world['houses'] if h['id']=='B2098')['door']
    stair=door['stair']
    path=by_id['side5']
    lower_flight=np.asarray(path['rows'][-stair['nst']-2:])
    assert lower_flight[-1,2]==door['z']==26.65
    assert lower_flight[0,2]==stair['z0']
    assert np.all(lower_flight[1:-1,7]==1) and not lower_flight[-1,7]
    steps=bands(path)[-stair['nst']-1:]
    assert sh.union_all(steps[:-1]).hausdorff_distance(sh.Polygon(stair['poly']))<.002
    assert steps[-1].hausdorff_distance(sh.Polygon(stair['landing']))<.022
    assert steps[-1].distance(sh.Point(door['at']))<.03
    assert by_id['LN139']['steps']+by_id['LN139:toe']['steps']==31
    panels=[sh.Polygon(by_id['LN106']['junction'])]
    for key in ('LN065:west','LN065:0','LN065:1','LN065:front','side5','LN106','LN139','LN139:toe'):
        arm=by_id[key]
        panels.extend(bands(arm)[int(arm.get('shared_start',False)):])
    joined=sh.union_all(panels)
    assert joined.geom_type=='Polygon' and not joined.interiors
    assert abs(sum(sh.area(panels))-joined.area)<1e-6
    assert by_id['LN127']['steps']==73 and by_id['ridge-link']['steps']==10
    assert by_id['ridge-link']['rows'][-1]==by_id['LN127']['rows'][0]
    for key in ('R33w','R33e','R39','LN081','LN127'):
        e=by_id[key]
        strip=bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None]
        assert sh.is_valid(strip).all()
    seam=np.asarray(by_id['R33w']['rows'][1:18])
    assert np.max(abs(seam[:,:2]-(seam[:,3:5]+seam[:,5:7])/2))<.001
    pole=np.asarray(by_id['R33w']['rows'][:-1])
    widths=np.linalg.norm(pole[:,3:5]-pole[:,5:7],axis=1)
    # N292: the fence falls back after the joint. N289: a narrow
    # turn at the pole before the apron opens towards the N271 flight.
    assert .78<min(widths)<.90 and max(widths[pole[:,0]<113])<1.15
    assert np.all(np.diff(pole[:,2])<=0)
    assert np.all(np.diff(np.array(by_id['R33e']['rows'])[:,2])<=0)
    assert max(ramp_grades(pole))<.19
    for col in (0,3,5):
        v=np.diff(pole[:,col:col+2],axis=0)
        assert np.max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(10)
    # N267 to the N249 screens. The white line is inside the drain.
    import pot255
    combined=pot255.ridge(by_id)
    ridge=np.asarray(combined['rows'])
    width=np.linalg.norm(ridge[:,3:5]-ridge[:,5:7],axis=1)
    cuts=np.array(combined['bank_cuts'])
    assert cuts.shape==(len(ridge)-1,2)
    assert np.all((cuts[:,0]>0)&(cuts[:,0]<cuts[:,1])&(cuts[:,1]<1))
    inside=width[:-1]*(1-cuts[:,0])
    assert .77<min(inside[6:18])<.87 and 1.04<max(inside[6:18])<1.15
    assert 1.36<width[24:31].min()<1.45<width[24:31].max()<1.64
    assert np.all(np.diff(ridge[1:,2])<0)
    assert max(ramp_grades(ridge[1:12]))<.12
    for col in (0,3,5):
        strip=ridge[1:-1] if col else ridge
        v=np.diff(strip[:,col:col+2],axis=0)
        assert np.max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(10)
    assert by_id['LN000']['rows'][-1]==by_id['bay-back']['rows'][0]
    assert not by_id['LN046']['steps']
    assert [by_id[k]['steps'] for k in ('bay-back','LN000','LN081')]==[4,45,94]
    sweep=np.asarray(by_id['LN081']['rows'])
    distances=np.linalg.norm(np.diff(sweep[:,:2],axis=0),axis=1)
    assert min(distances[sweep[1:,7]==1])>.20
    bend=(sweep[1:,0]>124.4)&(abs(sweep[1:,1]-77.3)<.5)
    assert distances[bend & (np.diff(sweep[:,2])==0)].sum()>.58
    for key in ('LN000','LN081','bay-back'):
        e=by_id[key]
        trace=np.array(e['rows'][int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        for col in (0,3,5):
            vx,vy=np.diff(trace[:,col:col+2],axis=0).T
            assert max(abs(np.diff(np.unwrap(np.arctan2(vy,vx)))))<np.deg2rad(21)
    # The occupied old footprint used to block the entire yard.
    assert not any(h[0]=='B2508' for h in d['houses'])
    assert by_id['terrace-steps']['steps']==31 and by_id['upper-east']['steps']==11
    assert by_id['upper-east']['paved_strip']['side']=='right'
    terrace=by_id['terrace-steps']['rows']
    assert terrace[-1][:3]==by_id['side27']['rows'][-1][:3]
    assert sum(r[7] for r in terrace if r[2]>=11.87)==14
    assert sum(r[7] for r in terrace if r[2]<11.87)==17
    joined=[]
    for key in ('LN048','upper-lane','upper-east','terrace-steps','side27','LN112','LN050','LN062','LN078','LN033'):
        e=by_id[key]
        pieces=bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None]
        if key=='LN033':pieces=pieces[:9]
        if key=='LN078':pieces=pieces[-18:]
        joined.extend(pieces)
        if key in ('upper-east','LN112','LN050','LN033'):joined.append(sh.Polygon(e['junction']))
    whole=sh.union_all(joined)
    assert whole.geom_type=='Polygon' and not whole.interiors
    assert abs(sum(sh.area(joined))-whole.area)<1e-6
    # N118 starts level; N109 and N105 are already on the slope.
    ascent=np.asarray(by_id['LN112']['rows'])
    assert ascent[0,2]==ascent[1,2] and not np.any(ascent[:18,7])
    tangent=np.diff(ascent[1:11,:2],axis=0)
    grades=np.diff(ascent[1:11,2])/np.linalg.norm(tangent,axis=1)
    assert 0<grades[0]<.04 and np.max(abs(np.diff(grades)))<.07
    assert np.max(abs(np.diff(np.unwrap(np.arctan2(tangent[:,1],tangent[:,0])))))<np.radians(9)
    pair=np.array([np.interp([173.6,175.24],ascent[:,1],ascent[:,j]) for j in range(3)])
    delta=pair[:,1]-pair[:,0]
    assert .16<delta[2]/np.linalg.norm(delta[:2])<.20
    low=by_id['LN011:0']['rows']
    assert by_id['side11']['rows'][1][3:7]==low[-1][5:7]+low[-2][5:7]
    woods=[*bands(by_id['N271:side'])[1:],sh.Polygon(by_id['R33e']['junction']),sh.Polygon(by_id['R39']['junction']),
           *bands(by_id['R33w'])[:-1],*bands(by_id['R33e'])[1:-1],*bands(by_id['R39'])[1:10],
           *bands(by_id['LN127'])[:-1],*bands(by_id['LN081'])[1:-1],
           sh.Polygon(by_id['LN081']['junction']),*bands(by_id['LN046'])[1:],*bands(by_id['LN000'])[1:],
           *bands(by_id['bay-back'])[:-1],sh.Polygon(by_id['w958107797-west']['junction']),
           *bands(by_id['w958107797-west'])[1:],*bands(by_id['w958107797-1'])[1:-1],
           sh.Polygon(by_id['ridge-link']['junction']),*bands(by_id['ridge-link'])[1:],
           *bands(by_id['LN011:ridge'])[1:-1],*bands(by_id['LN011:0'])[1:],*bands(by_id['LN011:1']),*bands(by_id['side11'])[1:]]
    path=sh.union_all(woods)
    assert path.geom_type=='Polygon' and not path.interiors
    assert abs(sum(sh.area(woods))-path.area)<1e-6
    port=np.array(by_id['LN011:1']['rows'])[-16:-1]
    # Depth difference across the lowest sill in the calibrated
    # N276 view, independent of the frame's absolute north.
    axis=np.radians(-4.3042)
    # The east tip turns back. Measure the full footprint and
    # require the return, not just the chord between the two ends.
    edge=by_id['LN011:1']
    depth=np.array(lip_points(edge,len(edge['rows'])-2))@[np.sin(axis),np.cos(axis)]
    assert port[:,7].sum()==15 and np.ptp(depth)>.8
    assert depth[0]-depth[1]>.06 and depth[-1]-depth[0]>.75
    approach=by_id['road15:school']
    bend=by_id['road15:3']
    assert 'road15:1' not in by_id and 'road15:2' not in by_id
    end=bend['rows'][-1]
    assert approach['rows'][-1][:7]==end[:3]+end[5:7]+end[3:5]
    turn=np.array(approach['rows'][-42:]+[
        r[:3]+r[5:7]+r[3:5]+r[7:] for r in bend['rows'][-2:-5:-1]])
    for j in (0,3,5):
        delta=np.diff(turn[:,j:j+2],axis=0)
        bearings=np.unwrap(np.arctan2(delta[:,1],delta[:,0]))
        assert abs(np.diff(bearings)).max()<np.deg2rad(5)
    panels=[*bands(approach),*bands(bend)[1:]]
    shape=sh.union_all(panels)
    assert shape.geom_type=='Polygon' and not shape.interiors
    assert abs(sum(sh.area(panels))-shape.area)<1e-6
    assert by_id['road32:0']['steps']==0 and by_id['LN114-lower']['nodes'][0]==by_id['road15:school']['nodes'][0]
    assert np.all(np.diff(np.array(outer['rows'][-13:])[:,2])<0)
    school=[sh.Polygon(approach['junction'])]
    for key in ('LN053-outer','join18','LN114','LN114-lower','road15:school','road40:1','road40:0','LN042'):
        arm=by_id[key]
        school.extend(bands(arm)[int(arm.get('shared_start',False)):])
    apron=sh.union_all(school)
    assert apron.geom_type=='Polygon' and not apron.interiors
    assert abs(sum(sh.area(school))-apron.area)<1e-6
    lower=by_id['LN114-lower']['rows']
    # N098: the porch is above four distinct flights. Do not
    # collapse the short third landing into a continuous staircase.
    from itertools import groupby
    assert [sum(1 for _ in group) for step,group in groupby(lower,key=lambda r:r[7])
            if step]==[5,3,3,5]
    for col in (0,3,5):
        for bank in (np.array(lower[6:-1]),np.array(by_id['LN023']['rows'][-5:-1])):
            v=np.diff(bank[:,col:col+2],axis=0)
            assert np.min(np.linalg.norm(v,axis=1))>.18
            assert np.all(np.sum(v[1:]*v[:-1],axis=1)>0)
    assert by_id['LN042']['rows'][1][3:7]==lower[-2][3:5]+lower[-1][3:5]
    park=[]
    for key in ('LN029','LN057','LN133','park:west','park:stone','LN139','LN098','park:gate','park:walk','park:rise',
                'park:lawn','park:rail','park:gap','park:shore','park:head','park:lamp','park:lower','park:clearing','park:exit-east'):
        e=by_id[key]
        park.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        if 'junction' in e:park.append(sh.Polygon(e['junction']))
    outside=by_id['park:exit-east']
    ring=outside['paving']
    park.append(sh.Polygon(np.asarray(ring)[:,:2]))
    for p,q in zip(ring,np.roll(ring,-1,axis=0)):
        v=np.array([p,q])-outside['paving_center']
        assert np.linalg.det(v[:,:2])<0 and np.linalg.norm(np.linalg.solve(v[:,:2],v[:,2]))<.25
    forest=by_id['LN029']
    ring=forest['paving']
    park.append(sh.Polygon(np.asarray(ring)[:,:2]))
    for p,q in zip(ring,np.roll(ring,-1,axis=0)):
        v=np.array([p,q])-forest['paving_center']
        assert np.linalg.det(v[:,:2])<0 and np.linalg.norm(np.linalg.solve(v[:,:2],v[:,2]))<.34
    # Match the lower exposed ends beside the drain in N004 h045.
    a=np.array(forest['rows'])
    lips=a[a[:,7]==1][:5]
    yaw=np.radians(3.5)
    right,fwd=np.array([[np.cos(yaw),-np.sin(yaw)],[np.sin(yaw),np.cos(yaw)]])@(lips[:,3:5]-[337.235,298.745]).T
    pixels=320+320*np.c_[right,37.976-lips[:,2]]/fwd[:,None]
    assert np.max(abs(pixels-[[470,518],[351,417],[253,382],[204,354],[173,336]]))<20
    assert max(forest['riser_m'][2:8])<.14
    assert max(ramp_grades(by_id['LN133']['rows'][1:-1]))<.23
    # Check the staggered sill and sloping treads separately. A
    # height difference between two lips includes the entire tread.
    for key,start,end,grade in [('LN057',51,-1,.44),('park:rise',1,-1,.30)]:
        e=by_id[key]
        rows=np.array(e['rows'])[start:end]
        for i,face in enumerate(e['riser_m'][start:end][1:]):
            panel=rows[i:i+2].copy()
            panel[1,2]-=face
            assert max(ramp_grades(panel))<grade,(key,i)
    gate=by_id['park:gate']
    assert gate['steps']==11 and gate['exposed_left']
    assert gate['elbows']==[r[:2] for r in gate['rows']]
    assert gate['rows'][-1][2]==gate['rows'][-2][2]==37.602
    surface=sh.union_all(park)
    # The three islands correspond to visible grass. Catch unintentional
    # slivers or a broken shortcut, including the one beside the lamp.
    assert surface.geom_type=='Polygon' and len(surface.interiors)==3
    assert abs(sum(sh.area(park))-surface.area)<1e-6
    islands=[sh.Polygon(r) for r in surface.interiors]
    probes=sh.points([[352,288],[352,284],[360,285]])
    assert np.all(sh.contains(islands,probes[:,None]).sum(axis=0)==1)
    assert np.all(surface.contains(sh.points([[368.082,292.005],[355.7,289.345]])))
    for walk in ['walk lawn clearing','walk rail shore lower','walk rail gap lamp lower','walk lawn head lamp lower']:
        route=[by_id['park:'+k] for k in walk.split()]
        assert all(not e['steps'] for e in route)
        for e,f in zip(route,route[1:]+[outside]):
            assert e['nodes'][1]==f['nodes'][0] and e['rows'][-1][:3]==f['rows'][0][:3]
    assert outside['steps']==6
    ridge=[by_id[k] for k in ('LN029','join13','w683812577-0')]
    panels=[p for e in ridge for p in bands(e)[int(e.get('shared_start',False)):]]
    walk=sh.union_all(panels)
    assert walk.geom_type=='Polygon' and not walk.interiors
    assert abs(sum(sh.area(panels))-walk.area)<1e-6
    assert ridge[0]['rows'][-1]==ridge[1]['rows'][0]
    assert ridge[1]['rows'][0][2]==45.15 and ridge[1]['steps']>0
    assert ridge[2]['rows'][-1][:3]==ridge[1]['rows'][-1][:3]
    def widths(key):
        r=np.array(by_id[key]['rows'])
        return np.linalg.norm(r[:,3:5]-r[:,5:7],axis=1)
    climb=np.array(by_id['LN047']['rows'][:-2])
    climb=climb[climb[:,1]>158.55]
    assert len(climb)>=19
    assert np.max(abs(climb[:,:2]-(climb[:,3:5]+climb[:,5:7])/2))<.002
    pole=widths('LN047')
    assert pole[2]>1.45 and pole[7]<1.1
    assert .84<pole[5]<.95 and np.max(np.diff(pole[5:16]))<.16
    faces=np.array(by_id['LN047']['rows'])[2:10]
    # N185 right stone ends 6–8 in two 485px views, same camera.
    ends185=faces[5:8][:,[5,6,2]]
    for angle,xref,yref in [(339,[360,344,335],[171,143,124]),
                            (24,[152,133,120],[170,142,123])]:
        x,y=photo_pixels(ends185,(83.8,126.12,48.74),angle,size=485).T
        assert np.max(abs(x-xref))<12 and np.max(abs(y-yref))<15
    station=np.argmin(abs(np.array(by_id['LN126']['rows'])[:,0]-248.1))
    # N012 225 and N010 135 separate the narrowest lip from the second.
    assert np.allclose(widths('LN041')[-4:-1],[.8755,.8427,.7334],atol=.0002)
    assert widths('LN126')[station]<1.3
    assert not any(by_id[k]['steps'] for k in ('LN075','LN082','LN148'))
    ridge=by_id['LN105']
    assert ridge['shared_start'] and ridge['steps']==20
    # The first turn is visible behind the rail in N027. Check the actual
    # drain edges and each adjacent stone panel, not the endpoint chord.
    r=np.asarray(ridge['rows'])
    assert [(t[0],t[1]) for t in ridge['tracks']]==[(2,7),(12,15)]
    assert set(map(int,ridge['nose_cuts']))=={*range(2,8),*range(12,16)}
    for first,last,_,_,_,samples in ridge['tracks']:
        u,w=np.array(samples).T
        assert len(u)==last-first+2 and np.all((u>w/2)&(u<1-w/2))
        cuts=r[first-1:last+1].copy()
        a,b=cuts[:,3:5],cuts[:,5:7]
        pair=a[:,None,:]+(b-a)[:,None,:]*np.stack((u-w/2,u+w/2),axis=1)[:,:,None]
        pair[1:]=[ridge['nose_cuts'][str(j)] for j in range(first,last+1)]
        panels=np.concatenate((a[:,None],pair,b[:,None]),axis=1)
        for v,q in zip(panels,panels[1:]):
            for k in range(3):
                patch=sh.Polygon([v[k],q[k],q[k+1],v[k+1]])
                assert patch.is_valid and patch.equals(patch.convex_hull)
                assert not patch.exterior.is_ccw and patch.area>.01
        cuts[:,3:7]=pair.reshape(-1,4)
        assert max(ramp_grades(cuts))<1
        axis=pair.mean(axis=1)
        length=np.linalg.norm(pair[:,1]-pair[:,0],axis=1)
        assert min(length)>.215 and max(length)<.43
        assert np.all(np.diff(axis,axis=0)@(axis[-1]-axis[0])>0)
    assert np.linalg.norm(r[12,:2]-r[10,:2])>1
    eave=np.array(by_id['roof:down']['rows'])
    assert by_id['roof:west']['nodes']==[by_id['LN082']['nodes'][1],ridge['nodes'][0]]
    assert by_id['roof:down']['nodes'][0]==by_id['roof:west']['nodes'][0]
    assert np.flatnonzero(eave[:,7]).tolist()==list(range(2,15))
    assert np.all((np.diff(eave[1:15,2])<-.11)&(np.diff(eave[1:15,2])>-.21))
    assert np.min(np.linalg.norm(eave[1:,3:5]-eave[1:,5:7],axis=1))>.65
    assert by_id['LN140']['shared_end'] and by_id['LN140']['steps']==23
    grooved=by_id['LN140']
    strip=grooved['paved_strip']
    assert strip['side']=='right' and strip['first']==2 and strip['last']==24
    # Four short noses on the planter side, then continuous paving.
    tread=nose_rows(grooved)
    assert np.flatnonzero(tread[:,7]).tolist()==list(range(2,25))
    tips=tread[21:25,3:7].reshape(4,2,2)
    assert np.all((.30<np.linalg.norm(tips[:,0]-tips[:,1],axis=1))&
                  (np.linalg.norm(tips[:,0]-tips[:,1],axis=1)<.39))
    assert max(ramp_grades(grooved['rows'][24:-1]))<.56
    start=np.asarray(by_id['LN141']['rows'][:25])
    assert np.max(abs(start[:,3:5]+start[:,5:7]-2*start[:,:2]))<.002
    approach=by_id['LN141']['rows'][-8:-1]
    dz=np.diff(np.asarray(approach)[:,2])
    assert np.all(dz[:-2]<0) and np.all(dz[-2:]>0)
    assert max(ramp_grades(approach))<.34
    ridge_lane=[sh.Polygon(by_id[key]['junction']) for key in ('LN075','LN105','roof:down')]
    patch=np.asarray(by_id['LN075']['apron'])
    ridge_lane.append(sh.Polygon(patch[:,:2]))
    assert ridge_lane[-1].is_valid and ridge_lane[-1].area>1.35
    assert not any(ridge_lane[-1].intersection(sh.Polygon(p).buffer(0)).area>1e-6 for _,_,p,_ in d['houses'])
    assert np.array_equal(patch[1:3],np.array(approach)[-3:-1,[5,6,2]])
    assert np.array_equal(patch[3:7,:2],np.asarray(by_id['LN075']['junction'])[7:3:-1])
    assert np.all(patch[3:7,2]==approach[-1][2])
    assert np.array_equal(patch[7:],tread[27:23:-1,[3,4,2]])
    for a,b in zip(patch[1:-1],patch[2:]):
        v=np.array([a,b])-patch[0]
        assert np.linalg.det(v[:,:2])<0 and np.linalg.norm(np.linalg.solve(v[:,:2],v[:,2]))<.65
    for key in ('LN141','LN140','LN075','LN082','LN105','roof:west','roof:down'):
        road=by_id[key]
        ridge_lane.extend(bands(road)[int(road.get('shared_start',False)):-1 if road.get('shared_end') else None])
    surface=sh.union_all(ridge_lane)
    assert surface.geom_type=='Polygon' and not surface.interiors
    assert abs(sum(sh.area(ridge_lane))-surface.area)<1e-6
    # RidgeGoods route past the drain and the gate.
    for p in [(207.2,254.2),(210.4,256.2),(210.8,255.5),(211.59,257.42),(213.2,258.6),(215.4,260.05),
              (217.32,261.25),(218.4,261.6),(219.7,261.2),(220.8,261.5),(222.4,262)]:
        assert surface.covers(sh.Point(p)),p
    lane=by_id['LN082']['rows']
    turn=by_id['LN148']['rows']
    assert lane[0][:3]+lane[0][5:7]+lane[0][3:5]==turn[0][:7]
    south=by_id['LN126']['rows']
    assert turn[-1][:7]==south[0][:7]
    assert max(ramp_grades(turn))<.25
    for rows in (lane[:9][::-1]+turn[1:9],turn[-8:]+south[1:7]):
        path=np.array(rows)
        v=np.diff(path[:,:2],axis=0)
        angles=np.unwrap(np.arctan2(v[:,1],v[:,0]))
        assert max(abs(np.diff(angles)))<np.deg2rad(14)
        for k in (3,5):
            assert min(np.linalg.norm(path[:,:2]-path[:,k:k+2],axis=1))>.55
    assert np.ptp(np.array(lane)[:,2])<=.2
    assert ridge['rows'][1][2:5]==by_id['LN075']['rows'][-2][2:5]
    assert ridge['rows'][1][5:7]==by_id['roof:west']['rows'][-2][5:7]
    # Check the same location even if a nearby bend gains extra sections.
    station=np.argmin(abs(np.array(by_id['R38']['rows'])[:,0]-134.331))
    assert widths('R38')[station]<1.35 and np.ptp(widths('LN112'))>.85
    # There must be one common landing rather than a short snap triangle.
    approach=by_id['bath-exit']
    assert approach['nodes'][-1]==by_id['R44out']['nodes'][0]
    assert by_id['R44out']['nodes'][1]==by_id['road45:0']['nodes'][0]
    assert by_id['road45:0']['nodes'][1]==by_id['road45:1']['nodes'][0]
    assert not approach['steps'] and not any(e['source']=='snap:bath-exit' for e in roads)
    assert approach['rows'][0][2]-approach['rows'][-1][2]<1.5
    descent=np.array(by_id['road45:1']['rows'])
    assert not descent[:,7].any()
    assert np.all(np.diff(descent[:,2])<0)
    assert max(ramp_grades(descent[1:]))<.56
    top=by_id['LN094']['rows'][-1]
    assert by_id['road45:1']['rows'][-1][3:7]==top[5:7]+top[3:5]
    # LN094: sight the same four spaced edges from the cone (N257)
    # and the repair patch (N245). Count the other groups separately:
    # the old global count allowed a full flight over inclined pavement.
    rail_rows=np.asarray(by_id['LN094']['rows'])
    stair=rail_rows[rail_rows[:,7]==1]
    assert len(stair)==by_id['LN094']['steps']
    cut_ids=sorted(map(int,by_id['LN094']['nose_cuts']))
    assert cut_ids==[2,3,4,5,6,7,8,13,23,25,27,28,29]
    for i in cut_ids:
        lip=lip_points(by_id['LN094'],i)
        chord=sh.LineString([lip[0],lip[-1]])
        deviation=sh.distance(sh.points(lip),chord).max()
        assert .002<deviation<.11
    assert np.histogram(stair[:,1],[-np.inf,89,98,100.5,103,np.inf])[0].tolist()==[7,4,2,3,0]
    spaced=stair[7:11]
    assert np.min(np.diff(spaced[:,1]))>1.
    assert max(ramp_grades(rail_rows[9:13]))<.35
    for x,y,z,heading,size,lips,target in [
        (209.395,90.253,9.74,359.265,480,spaced,[282,186,148,131]),
        (210.02,88.502,9.22,357.885,480,spaced,[189,147,122,111]),
        (207.085,99.168,12.114,355.774,640,stair[13:16],[287,264,243])]:
        a,t=np.deg2rad([heading,-25])
        f=(lips[:,0]-x)*np.sin(a)+(lips[:,1]-y)*np.cos(a)
        h=lips[:,2]-z
        depth=f*np.cos(t)+h*np.sin(t)
        assert min(depth)>0
        v=size*.5*(1+(f*np.sin(t)-h*np.cos(t))/depth)
        assert max(abs(v-target))<11
    assert np.min(np.linalg.norm(stair[:,3:5]-stair[:,5:7],axis=1))>.81
    assert 'rail-foot' not in by_id
    rail=[sh.Polygon(by_id[k]['junction']) for k in ('road47','road41')]
    plaza=by_id['road43']
    # N180. Keep the actual triangle grades in check over the whole
    # inside turn, even when the sampling of the two banks changes.
    entry=plaza['rows']
    bend=next(i for i,row in enumerate(entry) if row[3]==229.4)
    assert np.all(np.diff(np.array(entry[1:-1])[:,2])>0)
    assert max(ramp_grades(entry[bend:-1]))<=.21
    assert max(ramp_grades(entry[1:bend+1]))<=.30
    assert max(ramp_grades(by_id['road42']['rows'][-12:-1]))<=.37
    high,low=by_id['N179:upper'],by_id['N189:lot']
    assert high['nodes'][0]==low['nodes'][0]==plaza['nodes'][0]
    assert high['nodes'][1]!=low['nodes'][1]
    assert high['rows'][-1][2]-low['rows'][-1][2]>2.8
    for branch in (high,low):
        assert max(ramp_grades(branch['rows'][1:]))<.20
        rail.append(sh.Polygon(np.asarray(branch['paving'])[:,:2]))
    for drive_rows in (by_id['road67']['rows'],by_id['road68']['rows'][:8],by_id['road68']['rows'][-4:]):
        v=np.diff(np.asarray(drive_rows)[:,:2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(15)
    rail.append(sh.Polygon(np.array(plaza['paving'])[:,:2]))
    for p,q in zip(plaza['paving'],np.roll(plaza['paving'],-1,axis=0)):
        v=np.array([p,q])-plaza['paving_center']
        assert np.linalg.det(v[:,:2])<0 and np.linalg.norm(np.linalg.solve(v[:,:2],v[:,2]))<.24
    parking=by_id['road68']
    rail.append(sh.Polygon(np.array(parking['paving'])[:,:2]))
    lane=by_id['road48']
    rail.append(sh.Polygon(np.asarray(lane['paving'])[:,:2]))
    assert not any(h[0]=='B2490' for h in d['houses'])
    assert rail[-1].contains(sh.Point(238,109))
    assert max(ramp_grades(lane['rows'][86:-1],lane['side_heights'][86:-1]))<.13
    assert lane['paving'][4:11]==[r[3:5]+[r[2]] for r in parking['rows'][7:0:-1]]
    assert lane['paving'][11]==parking['paving'][5]
    assert lane['paving'][11:]==[lane['rows'][i][3:5]+[lane['side_heights'][i][0]]
                                for i in range(92,57,-1)]
    for a,b in zip(lane['paving'],np.roll(lane['paving'],-1,axis=0)):
        v=np.array([a,b])-lane['paving_center']
        assert np.linalg.det(v[:,:2])<0 and np.linalg.norm(np.linalg.solve(v[:,:2],v[:,2]))<.25
    for p,q in zip(parking['paving'],np.roll(parking['paving'],-1,axis=0)):
        v=np.array([p,q])-parking['paving_center']
        assert np.linalg.det(v[:,:2])<0 and np.linalg.norm(np.linalg.solve(v[:,:2],v[:,2]))<.21
    for k in ('LN094','road47','road48','road68','bridge','road43','road67','road41','road42','N179:upper','N189:lot'):
        edge=by_id[k]
        rail.extend(bands(edge)[int(edge.get('shared_start',False)):-1 if edge.get('shared_end') else None])
    joint=sh.union_all(rail)
    assert joint.geom_type=='Polygon' and not joint.interiors
    assert abs(sum(sh.area(rail))-joint.area)<1e-6
    # N271. The former 13 equal cuts included the landing.
    tile=np.asarray(by_id['LN127']['rows'])
    assert np.all(tile[58:72,7]) and not tile[72,7] and np.all(tile[73:85,7])
    assert np.linalg.norm(tile[71,:2]-tile[73,:2])>1.4
    for j in (3,5):
        spacing=np.linalg.norm(np.diff(tile[73:85,j:j+2],axis=0),axis=1)
        assert .17<spacing.min()<.21 and .37<spacing.max()<.44
    heights=by_id['LN127']['riser_m'][73:85]
    assert .09<min(heights)<.11 and .155<max(heights)<=.17
    # N202 h270, pitch -25. Compare wall feet with the strip of
    # visible asphalt, not the elevated railing beside the stair.
    lower=np.asarray(by_id['R44e']['rows'][-22:-1])
    t,a=np.deg2rad([266.39,-25])
    for col,target in [(5,[202,189,155,127]),(3,[245,269,324,349])]:
        x,y=(lower[:,col:col+2]-[185.922,118.276]).T
        f=x*np.sin(t)+y*np.cos(t)
        z=lower[:,2]-20.852
        depth=f*np.cos(a)+z*np.sin(a)
        u=320*(1+(x*np.cos(t)-y*np.sin(t))/depth)
        v=320*(1+(f*np.sin(a)-z*np.cos(a))/depth)
        assert np.all(np.diff(v)>0)
        assert max(abs(np.interp([264,323,463,566],v,u)-target))<12
    assert min(np.linalg.norm(lower[:,3:5]-lower[:,5:7],axis=1))>.78
    landing=by_id['R44e']['nodes'][1]
    assert by_id['bath-lower']['nodes']==[landing,approach['nodes'][0]]
    assert by_id['N202-door']['nodes'][0]==landing and by_id['N202-door']['steps']==21
    garden=np.array(by_id['N202-door']['rows'])
    spans=np.linalg.norm(garden[3:,3:5]-garden[3:,5:7],axis=1)
    assert spans.min()>.78 and np.max(np.abs(np.diff(spans)))<.09
    assert by_id['road45:0']['steps']==0
    assert 'chimney' not in by_id
    assert by_id['BathLane']['nodes'][1]==by_id['R44e']['nodes'][0]==by_id['chimney-in']['nodes'][0]
    assert by_id['R44w']['nodes'][1]==by_id['BathLane']['nodes'][0]==by_id['N216-apron']['nodes'][0]
    for suffix,n in [('west',17),('east',18)]:
        side=by_id['N216-'+suffix]
        assert side['nodes'][0]==by_id['N216-apron']['nodes'][1] and side['steps']==n
    assert by_id['chimney-stop']['rows'][-1][:2]==[175.54,99.52]
    # Inspect actual walking margins too. A short drop between two
    # continuous triangles can pass a per-tick step test.
    for name,limit in [('chimney-stop',.28),('chimney-in',.56),('R44e',.26)]:
        road=by_id[name]
        cuts=np.array(road['rows'][1:-1 if road.get('shared_end') else None])
        for j in (0,3,5):
            run=np.linalg.norm(np.diff(cuts[:,j:j+2],axis=0),axis=1)
            assert np.all(abs(np.diff(cuts[:,2]))<limit*run),name
    # Only physical sections belong here. The two short guides at the
    # foot of the stairs lead across different level junction surfaces.
    rear=[]
    for key in ('R44w','R44e','chimney-in','chimney-stop',
                'BathLane','N216-apron','N216-west','N216-east'):
        e=by_id[key]
        rear.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        if key in ('R44e','BathLane','N216-west'):
            rear.append(sh.Polygon(e['junction']))
    floor=sh.union_all(rear)
    assert floor.geom_type=='Polygon' and not floor.interiors
    assert abs(sum(sh.area(rear))-floor.area)<1e-6
    assert np.min(widths('N216-east')[-4:])>.80
    assert np.allclose(widths('N216-apron')[1:-1],.64,atol=.005)
    inlet=np.array(by_id['chimney-in']['rows'])
    assert np.all(np.diff(inlet[:,2])<=0)
    assert .95<widths('LN004')[-2]<1.17 and widths('LN028').max()<2.6
    turn=by_id['N022:return']
    for i,keys,h in [(0,('LN004','LN106:rise'),28.49),(-1,('LN016','LN028'),32.55)]:
        corner=turn['rows'][i]
        assert corner[2]==h and not corner[7]
        assert all(by_id[k]['rows'][0][:3]==corner[:3] for k in keys)
    assert turn['rows'][-3][2]==turn['rows'][-2][2]==32.55
    toe=np.array(by_id['LN106:rise']['rows'])
    assert np.flatnonzero(toe[:,7]).tolist()==[2,3]
    assert np.all(np.diff(toe[3:,2])>0)
    # Pixel anchors on the damaged wall side. Use the same survey
    # frame as the two other arms, including the visible chipped tail.
    lip=photo_pixels(toe[2:4,[5,6,2]],[297.64,260.9,30.09],59,-25)
    assert np.max(abs(lip[0]-[435,551]))<4
    toe_end=photo_pixels(np.array([[*toe[3,5:7],toe[2,2]]]),[297.64,260.9,30.09],59,-25)
    assert np.max(abs(toe_end-[392,469]))<8
    top=photo_pixels(np.array([*by_id['LN106:rise']['nose_cuts']['3'][-1],toe[3,2]])[None,:],
                     [297.64,260.9,30.09],59,-25)
    assert np.max(abs(top-[378,457]))<5
    assert min(r[0] for r in turn['rows'])<290.7
    assert not any(r[7] for r in turn['rows'][:10])
    # Preserve the surveyed west corner and the taper of the upper run.
    bank=np.asarray(turn['rows'])
    assert any(np.array_equal(r[3:5],[289.64,260.01]) and r[2]==30.52 for r in bank)
    top_run=bank[(bank[:,2]>30.52)&(bank[:,7]==1)]
    widths_turn=np.linalg.norm(top_run[:,3:5]-top_run[:,5:7],axis=1)
    assert len(top_run)==12 and widths_turn.min()>.74 and widths_turn[-1]>1.3
    check_tread_skew(bank,35)
    # All three flights around the ridge landing share full edges.
    ridge=by_id['LN022']
    assert ridge['rows'][-1]==by_id['side2']['rows'][0]
    assert by_id['LN108']['rows'][-1][3:7]==[273.15,293.72,274.99,294.47]
    patches=[sh.Polygon(ridge['junction']),*bands(ridge)[1:],*bands(by_id['LN108'])[1:],
             *bands(by_id['LN041'])[1:12],*bands(by_id['side2'])]
    joint=sh.union_all(patches)
    assert joint.geom_type=='Polygon' and not joint.interiors
    assert abs(sum(sh.area(patches))-joint.area)<1e-6
    for key,start,end in [('LN041',6,17),('LN057',18,30)]:
        cuts=np.asarray(by_id[key]['rows'][start:end])
        delta=np.diff(cuts[:,:2],axis=0)
        angles=np.unwrap(np.arctan2(delta[:,1],delta[:,0]))
        assert max(abs(np.diff(angles)))<np.radians(3),key
        assert np.min(np.linalg.norm(cuts[:,3:7].reshape(-1,2,2)
                                     -cuts[:,None,:2],axis=2))>.65,key
    upper=by_id['LN041']
    assert upper['shared_end']
    west=by_id['LN028']['rows']
    assert upper['rows'][-2][3:7]==west[-2][5:7]+west[-1][5:7]
    parts=[*bands(upper)[1:-1],*bands(by_id['LN028'])[1:],*bands(by_id['LN126'])]
    rest=sh.union_all(parts)
    # The camera and the western approach stand on the paved shoulder.
    assert rest.covers(sh.Point(282.99,267.66).buffer(.28))
    assert rest.covers(sh.Point(284.24,267.42).buffer(.28))
    assert rest.covers(sh.Point(283.37,267.77).buffer(.28))
    neck=np.array(upper['rows'][-19:-9])
    widths041=np.linalg.norm(neck[:,3:5]-neck[:,5:7],axis=1)
    assert max(abs(np.diff(widths041)))<.34
    for col,limit in [(0,10),(3,24),(5,24)]:
        v=np.diff(neck[:,col:col+2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(limit)
    # Paved bypass touches the stair side along two complete treads.
    shoulder=np.array(by_id['LN126']['rows'][-3:])
    toes=np.array(upper['rows'][-4:-1])
    assert np.array_equal(toes[:,5:7],shoulder[:,3:5])
    assert np.all(toes[:,7]==1) and np.all(shoulder[:,7]==0)
    assert np.max(toes[:-1,2]-shoulder[1:,2])<.21
    assert np.all(np.linalg.norm(np.diff(toes[:,:2],axis=0),axis=1)>.20)
    # Both banks turn gradually around the surveyed notch. Every
    # group of stairs must still have a distinct landing.
    profile=np.asarray(west[1:])
    assert np.min(np.linalg.norm(profile[:,3:5]-[286.61,267.09],axis=1))<.10
    from itertools import groupby
    assert [len(list(group)) for stair,group in groupby(profile[:,7]) if stair]==[8,7,8]
    for col in (0,3,5):
        # The north wall ends at the exact LN041 corner on the
        # level apron. Keep that square corner out of the stair turn.
        bank=profile[:,col:col+2]
        if col==5:
            assert np.array_equal(bank[-2:],toes[-1,3:7].reshape(2,2))
            assert profile[-3,2]==profile[-2,2]==profile[-1,2]
            a,b=np.diff(bank[-3:],axis=0)
            assert abs(a@b)<.22*np.linalg.norm(a)*np.linalg.norm(b)
            bank=bank[:-1]
        tangent=np.diff(bank,axis=0)
        angle=np.unwrap(np.arctan2(tangent[:,1],tangent[:,0]))
        assert np.max(np.abs(np.diff(angle)))<np.deg2rad(30)
    # Project the upper eight treads into N012 h315, pitch -25.
    # A two metre width spills out of the strip beside the rail.
    flight=profile[profile[:,7]==1][-8:]
    width=np.linalg.norm(flight[:,3:5]-flight[:,5:7],axis=1)
    assert .8<width.min()<.92 and 1<width.max()<1.15
    # Refit N012 to the upper flight as well as the first worn lip.
    yaw,pitch=np.deg2rad([105,-25])
    for j,low,high in [(3,186,242),(5,110,141)]:
        x,y=(flight[:,j:j+2]-[283.521937,267.675563]).T
        depth=(x*np.sin(yaw)+y*np.cos(yaw))*np.cos(pitch)+(flight[:,2]-37.99)*np.sin(pitch)
        px=220*(1+(x*np.cos(yaw)-y*np.sin(yaw))/depth)
        assert np.all((px>low)&(px<high))
    assert rest.geom_type=='Polygon' and not rest.interiors
    assert abs(sum(sh.area(parts))-rest.area)<1e-6
    assert by_id['LN106']['steps']==3 and by_id['LN106:rise']['steps']==2
    joint=by_id['LN106']['rows'][-1]
    assert joint[2]==30.32 and by_id['LN106:rise']['rows'][-1][:7]==joint[:3]+joint[5:7]+joint[3:5]
    apron=np.asarray(by_id['LN004']['paving'])
    panels=[sh.Polygon(apron[:,:2]),sh.Polygon(by_id['LN028']['junction'])]
    assert max(ramp_grades(by_id['LN004']['rows'][1:7]))<.46
    for a,b in zip(apron,np.roll(apron,-1,axis=0)):
        v=np.array([a,b])-by_id['LN004']['paving_center']
        assert np.linalg.norm(np.linalg.solve(v[:,:2],v[:,2]))<.45
    for key in ('LN004','LN016','LN028','LN106:rise','LN106','N022:return'):
        panels.extend(bands(by_id[key])[1:-1 if by_id[key].get('shared_end') else None])
    path=sh.union_all(panels)
    assert path.geom_type=='Polygon' and not path.interiors
    assert abs(sum(sh.area(panels))-path.area)<1e-6
    mirror=np.asarray(by_id['LN004']['rows'])
    # The seventh lip is north of the old 248.35 cut. Keep the full
    # flight, both feet of its landing and the independent side runs.
    lower=mirror[36:43]
    assert lower[:,7].all() and lower[-1,2]==23.06 and not mirror[43,7]
    faces=np.asarray(by_id['LN004']['riser_m'])[36:43]
    assert np.all((.19<faces)&(faces<.23)) and np.ptp(faces)>.014
    for side in (3,5):
        v=lower[:,side:side+2]
        runs=np.linalg.norm(np.diff(v,axis=0),axis=1)
        assert runs.min()>.30 and runs.max()<.42 and np.ptp(runs)>.03
    assert not mirror[35,7] and abs(mirror[35,2]-lower[0,2]-faces[0])<.001
    assert np.linalg.norm(mirror[36,:2]-mirror[35,:2])>.30
    assert not mirror[28:30,7].any()
    approach=np.asarray(by_id['LN055:1']['rows'])
    width=np.linalg.norm(approach[:,3:5]-approach[:,5:7],axis=1)
    assert .93<width[:-1].min()<1.04 and width[-2]>2 and np.all(approach[:,7]==0)
    assert np.all(np.diff(approach[:-1,1])>0)
    assert by_id['LN004']['rows'][13][2]==by_id['LN004']['rows'][14][2]==26.43
    descent=np.diff(np.array(by_id['LN051']['rows'][1:11])[:,:2],axis=0)
    assert np.max(abs(np.diff(np.unwrap(np.arctan2(descent[:,1],descent[:,0])))))<np.radians(9)
    for key in ('LN051','LN051:lower'):
        assert max(ramp_grades(by_id[key]['rows'][1:-1]))<.20
    side=by_id['LN048']
    wall97=by_id['N097-wall']
    assert wall97['nodes'][0]==side['nodes'][0] and wall97['mouth']==1
    assert side['rows'][1][5:7]==wall97['rows'][1][3:5]
    assert wall97['rows'][1][5:7]==by_id['LN043']['rows'][1][3:5]
    stairs97=np.array(wall97['rows'][1:])
    assert wall97['steps']==19 and np.all(stairs97[1:-1,7]==1)
    rises=np.diff(stairs97[:-1,2])
    assert min(rises)>.14 and max(rises)<.20 and np.ptp(rises)>.05
    assert stairs97[-1,2]==stairs97[-2,2] and .29<np.linalg.norm(stairs97[-1,:2]-stairs97[-2,:2])<.38
    strip=side['paved_strip']
    assert (strip['side'],strip['first'],strip['last'])==('right',2,9)
    ramp=np.array(side['rows'][1:10])
    assert np.all(ramp[1:,7]==1) and max(np.diff(ramp[:,2]))<.18
    nose=ramp[:,3:5].copy()
    ramp[:,3:5]=ramp[:,5:7]+(nose-ramp[:,5:7])*np.array(strip['fractions'])[:,None]
    widths97=np.linalg.norm(nose-ramp[:,3:5],axis=1)
    assert 1.15<widths97[1]<1.19 and .67<widths97[-1]<.72
    assert np.all(np.diff(widths97[2:])<0)
    assert .53<max(ramp_grades(ramp))<.56
    assert min(np.linalg.norm(np.diff(ramp[:,3:5],axis=0),axis=1))>.28
    cuts=by_id['road41']['rows'][1:]
    assert np.all(np.diff(np.array(cuts)[:,2])>0)
    assert max(ramp_grades(cuts))<=.32
    assert not by_id['road41']['steps'] and np.ptp(widths('road41'))>.25
    assert all(by_id[k]['kind']=='비탈' and not by_id[k]['steps'] for k in ('road42','road43'))
    assert by_id['road40:0']['rows'][-1][:7]==by_id['road40:1']['rows'][-1][:3]+by_id['road40:1']['rows'][-1][5:7]+by_id['road40:1']['rows'][-1][3:5]
    assert not by_id['road40:1']['steps']
    grove=by_id['LN039']
    risers=np.flatnonzero(np.array(grove['rows'])[:,7])
    assert len(risers)==64 and risers[19]-risers[18]>2
    assert by_id['join15']['nodes']==[grove['nodes'][0],by_id['tile-s']['nodes'][0]]
    apron=sh.Polygon([p[:2] for p in by_id['join15']['apron']])
    assert apron.is_valid and apron.area>1
    fan=np.asarray(by_id['join15']['apron'])
    assert np.all(fan[:2,:2].flatten()==grove['rows'][0][3:7])
    assert not any(apron.intersection(p).area>1e-7 for p in
                   [*bands(grove),*bands(by_id['road67'])[1:],*bands(by_id['tile-s'])])
    for a,b in zip(fan[1:-1],fan[2:]):
        v=np.array([a,b])-fan[0]
        assert np.linalg.det(v[:,:2])<0 and np.linalg.norm(np.linalg.solve(v[:,:2],v[:,2]))<.71
    shoulder=by_id['join15']['paving_panels']
    pieces=[sh.Polygon(p) for _,p in shoulder]
    patch=sh.union_all(pieces)
    assert patch.equals(sh.Polygon(by_id['join15']['paving']))
    assert abs(sum(p.area for p in pieces)-patch.area)<1e-8 and patch.area>.078
    assert not any(patch.intersection(p).area>1e-7 for p in [apron,*bands(grove),*bands(by_id['tile-s'])])
    for _,triangle in shoulder:
        v=np.diff(triangle,axis=0)
        assert np.linalg.det(v[:,:2])<0 and np.linalg.norm(np.linalg.solve(v[:,:2],v[:,2]))<.86
    assert not any(apron.intersection(sh.Polygon(p).buffer(0)).area>1e-6 for _,_,p,_ in d['houses'])
    lower,upper=by_id['osm_307662526.0'],by_id['osm_307662550.0']
    entry=by_id['osm_679824251.0']['rows']
    gate=by_id['osm_679824250.0']['rows']
    assert entry[-1]==gate[0] and gate[-1]==lower['rows'][0]
    recess=sh.Polygon(np.array(by_id['osm_679824250.0']['paving'])[:,:2])
    assert recess.is_valid and recess.contains(sh.Point(458.14,240.18))
    assert not recess.contains(sh.Point(457.9,241.3))
    assert recess.intersection(sh.union_all(bands(by_id['osm_679824250.0']))).area<1e-6
    assert lower['rows'][2][2]-gate[-1][2]<.22
    assert np.max(np.diff(np.array(lower['rows'])[4:30,2]))<.18
    path=np.array(entry[1:-1]+gate+lower['rows'][1:5])
    widths=np.linalg.norm(path[:,3:5]-path[:,5:7],axis=1)
    assert 3.5<min(widths)<3.7 and np.all(np.diff(widths[3:])>0)
    assert sh.Polygon(np.vstack((path[:,3:5],path[::-1,5:7]))).is_valid
    assert np.all(np.diff(path[:,2])>=0)
    # F119: the outer margins diverge slightly toward the two pillars.
    banks=np.array(lower['rows'][4:30])
    spans=np.linalg.norm(banks[:,3:5]-banks[:,5:7],axis=1)
    assert not banks[:,8].any() and np.all(np.diff(spans)>0)
    assert 6.9<spans[0]<6.95 and 7.05<spans[-1]<7.11
    assert lower['rows'][-1][3:7]==upper['rows'][-1][5:7]+upper['rows'][-1][3:5]
    side=by_id['osm_403816087.0:0']
    assert side['shared_start']
    assert side['rows'][1][3:7]==lower['rows'][-2][5:7]+lower['rows'][-3][5:7]
    assert side['side_heights'][1]==[row[2] for row in lower['rows'][-3:-1][::-1]]
    assert side['rows'][1][3:7]==[455.132,271.262,455.768,269.427]
    # lane_net extends beyond the old DEM. Its eastern heights clamp
    # to x=380. Check against the local east raster, including both landings.
    from survey import terrain
    for e in (lower,upper,side):
        profile=np.array(e['rows'])
        assert np.max(np.abs(profile[:,2]-terrain(*profile[:,:2].T)))<.65
    arm=np.array(side['rows'][1:8])
    assert np.all(np.diff(arm[:,[0,1,3,4,5,6]],axis=0)>0)
    assert np.all(np.diff(arm[:,2])<0)
    for flight in (lower,upper):
        strip=flight['paved_strip']
        assert strip['side']=='both' and 0<strip['fraction']<.5
        assert [i for i,row in enumerate(flight['rows']) if row[7]]==list(range(strip['first'],strip['last']+1))
    bamboo=by_id['LN058']
    summit=by_id['stone-ridge']
    assert bamboo['rows'][-1]==summit['rows'][0]
    forecourt,driveway,park=[by_id[k] for k in ('road14:hotel','road14','F110:parking')]
    assert forecourt['nodes'][0]==driveway['nodes'][1]==park['nodes'][0]
    # The curved drive and the parking strip have transverse fall.
    # Test the rendered triangles and both shared lips at their own heights.
    for edge,limit in [(forecourt,.22),(park,.10)]:
        cuts=edge['rows'][1:]
        heights=edge['side_heights'][1:]
        assert max(ramp_grades(cuts,heights))<limit
        assert np.allclose(np.mean(heights,axis=1),np.asarray(cuts)[:,2],atol=.0001,rtol=0)
    assert forecourt['side_heights'][-1]==[102.2,102.2]
    assert park['paving']==[r[5:7]+[h[1]] for r,h in zip(
        forecourt['rows'][1:],forecourt['side_heights'][1:],strict=True)]+[
        r[3:5]+[h[0]] for r,h in zip(park['rows'][-2:0:-1],park['side_heights'][-2:0:-1],strict=True)]
    assert max(ramp_grades(by_id['w958107797-west']['rows'][1:]))<.22
    lip=np.asarray(park['paving'])
    for a,b in zip(lip,np.roll(lip,-1,axis=0)):
        v=np.array([a,b])-park['paving_center']
        assert np.linalg.det(v[:,:2])<0 and np.linalg.norm(np.linalg.solve(v[:,:2],v[:,2]))<.24
    ring=np.asarray(forecourt['paving'])
    shade=np.array(forecourt['paving_panels'][0][1])
    assert np.allclose(shade[0],forecourt['paving_center'])
    apron=sh.Polygon(ring[:,:2])
    assert apron.is_valid and np.array_equal(ring[39:74],np.array(driveway['rows'])[52:87,[5,6,2]])
    assert ring[74].tolist()==driveway['rows'][86][3:5]+[driveway['rows'][86][2]]
    assert ring[:2].tolist()==[forecourt['rows'][1][i:i+2]+[102.801] for i in (3,5)]
    panels=[]
    for value,corners in forecourt['paving_panels']:
        for a,b in zip(corners[1:],corners[2:]):
            t=np.array([corners[0],a,b])
            v=t[1:]-t[0]
            assert np.linalg.det(v[:,:2])<0 and np.linalg.norm(np.linalg.solve(v[:,:2],v[:,2]))<.21
            panels.append(sh.Polygon(t[:,:2]))
    assert sum(p.area for p in panels)-apron.area<1e-6
    assert sh.union_all(panels).symmetric_difference(apron).area<1e-6
    house=next(h for h in d['houses'] if h[0]=='B1937')
    assert house[3]-ring[:,2].max()>2.3 and 24<apron.intersection(sh.Polygon(house[2])).area<25
    assert not any(apron.intersection(sh.Polygon(p)).area>1e-6 for k,_,p,height in d['houses'] if k!='B1937')
    assert summit['nodes'][1]==forecourt['nodes'][1]
    top,drive=summit['rows'][-1],forecourt['rows'][-1]
    assert top[3:7]==drive[5:7]+drive[3:5]
    assert summit['steps']==36 and len(set(summit['riser_m'][1:9]))>=7
    assert all(r[7]==0 for r in summit['rows'][37:])
    assert max(ramp_grades(summit['rows'][36:]))<.56
    flight=nose_rows(summit)
    assert summit['paved_strip']['continuous_right']
    assert set(map(int,summit['paved_strip']['nose_cuts']))=={20,21,22,23}
    assert .8<np.linalg.norm(flight[20,5:7]-summit['rows'][20][5:7])<.9
    width=np.linalg.norm(flight[:,3:5]-flight[:,5:7],axis=1)
    assert 1.6<width[20]<1.7 and 2.3<width[21]<2.4
    assert width[1]>2.1 and width[6]<1.52 and width[29]>2.9
    assert .29<max(np.diff(flight[:,2])[flight[1:,7]>0])<=.30
    assert max(ramp_grades(bamboo['rows'][-7:]))<.6
    # F066/069/093. Check the walkable width under the stair, not just
    # the crossing of two centre lines. Account for the sloping underside.
    park_edges=[e for e in roads if e['id'].startswith('F066:')]
    base_parts=[]
    high=[]
    for part in park_edges:
        if part['layer']:continue
        start=int(part.get('shared_start',False))
        end=-1 if part.get('shared_end') else None
        base_parts.extend(bands(part)[start:end])
        high.extend(max(a[2],b[2]) for a,b in zip(part['rows'][start:],part['rows'][start+1:end]))
        if 'junction' in part:
            base_parts.append(sh.Polygon(part['junction']))
            high.append(part['rows'][0][2])
    # The pocket stops at the boulder. Its two open sides reuse the
    # section endpoints and z of the park entrance and first incline.
    east_pocket=by_id['F066:east']
    shoulder=np.array(east_pocket['paving'])
    tracks=by_id['F066:entry']['rows'][1:-1]+by_id['F060:rise']['rows'][1:5]
    assert shoulder[:7].tolist()==[r[5:7]+[r[2]] for r in tracks]
    assert east_pocket['paving_sides']==list(range(6,len(shoulder)))
    fan=shoulder-east_pocket['paving_center']
    for a,b in zip(fan,np.roll(fan,-1,axis=0)):
        m=np.array([a,b])
        assert np.linalg.det(m[:,:2])<0 and np.linalg.norm(np.linalg.solve(m[:,:2],m[:,2]))<.25
    pocket=sh.Polygon(shoulder[:,:2])
    assert pocket.is_valid and pocket.covers(sh.LineString([(94,297),(97.5,301.95),(92.7,302.4)]))
    assert not pocket.contains(sh.Point(95.1,303.2))
    assert pocket.covers(sh.Point(90.66,305.15))
    assert not any(pocket.intersection(sh.Polygon(p)).area>1e-6 for _,_,p,_ in d['houses'])
    assert pocket.intersection(sh.union_all([*bands(by_id['F060:rise'])[1:-1],
        sh.Polygon(by_id['F060:rise']['junction'])])).area<1e-6
    base_parts.append(pocket)
    high.append(max(shoulder[:,2]))
    court=sh.union_all(base_parts)
    assert court.geom_type=='Polygon' and len(court.interiors)==1
    # Both north camera centres must lie on the ground. Their difference
    # in eye height is substantial. Check the south drain corner as well.
    for spot in [(86.666,297.627),(87.324,297.485),(85.669,272.211),(82.47,272.60)]:
        assert court.covers(sh.Point(spot)),spot
    assert abs(court.area-sum(sh.area(base_parts)))<1e-6
    up,roof=by_id['F066:stair'],by_id['F066:deck']
    assert up['rows'][-1]==roof['rows'][0] and up['steps']==24
    flight66=np.asarray(up['rows'])
    assert np.flatnonzero(flight66[:,7]).tolist()==[*range(4,17),*range(19,30)]
    assert np.ptp(flight66[16:19,2])==0
    first=flight66[16,:2]-flight66[4,:2]
    last=flight66[29,:2]-flight66[19,:2]
    angle=np.rad2deg(np.arccos(first@last/np.linalg.norm(first)/np.linalg.norm(last)))
    assert 39<angle<49 and flight66[19,2]-flight66[18,2]<=.26
    assert up['layer']==roof['layer']==1
    support=next(h for h in d['houses'] if h[0]=='B1939')
    assert min(r[2] for r in roof['rows'])>support[1]+5
    assert sh.union_all(bands(roof)).contains(sh.Polygon(support[2]).centroid)
    assert not court.intersects(sh.Polygon(support[2]))
    for part in (up,roof):
        for j,panel in enumerate(bands(part)):
            if j==0 and part.get('shared_start'):continue
            below=sh.area(sh.intersection(base_parts,panel))>1e-6
            if not below.any():continue
            low=min(r[2] for r in part['rows'][max(0,j-1):j+1])-part['slab_depth']
            assert low-np.max(np.array(high)[below])>2.1,(part['id'],j,low)
    approach,stair=by_id['road14:north'],by_id['F061:yard']
    assert approach['nodes'][1]==driveway['nodes'][0]==stair['nodes'][0]
    gutter=np.asarray(approach['rows'])[16:24,3:5]
    corner=sh.Polygon(next(h[2] for h in d['houses'] if h[0]=='B1932'))
    assert .19<corner.distance(sh.LineString(gutter))<.30
    v=np.diff(gutter,axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(9)
    assert max(ramp_grades(approach['rows'][57:72]))<.21
    # F047 to F066 is a continuous slope. F059's separate turn is
    # steeper. No stairs on the lane alongside the yellow building.
    path,drive,rock,toe=[by_id['F060:'+k] for k in ('rise','drive','rock','toe')]
    # The parking apron must meet the drive without covering B1933
    # or inventing a northern continuation beyond the tree line.
    apron=np.asarray(drive['paving'])
    assert apron[:8].tolist()==[r[5:7]+[r[2]] for r in drive['rows'][6:-1]]
    assert apron[8,:2].tolist()==[103.18,334.83]
    fan=apron-drive['paving_center']
    for a,b in zip(fan,np.roll(fan,-1,axis=0)):
        panel=np.array([a,b])
        assert np.linalg.det(panel[:,:2])<0
        assert np.linalg.norm(np.linalg.solve(panel[:,:2],panel[:,2]))<.13
    shoulder=sh.Polygon(apron[:,:2])
    road=sh.union_all(bands(drive)[1:-1])
    assert shoulder.intersection(road).area<1e-6
    assert shoulder.union(road).covers(sh.LineString([(95,332),(103.7,330.3),(101,325.5)]))
    assert path['nodes'][0]==toe['nodes'][0]==by_id['F066:entry']['nodes'][1]
    assert path['nodes'][1]==drive['nodes'][0]==rock['nodes'][0]
    assert drive['nodes'][1]==approach['nodes'][0]==by_id['F047:limit']['nodes'][0]
    assert toe['nodes'][1]==stair['nodes'][1]
    assert rock['estimated'] and rock['steps']==8 and not toe['steps']
    deck59=np.asarray(rock['rows'])
    assert np.flatnonzero(deck59[:,7]).tolist()==list(range(5,13))
    assert max(np.diff(deck59[:,2]))<.17
    assert 1.81<np.linalg.norm(deck59[12,3:5]-deck59[12,5:7])<1.89
    assert max(np.linalg.norm(deck59[:,3:5]-deck59[:,5:7],axis=1))>5.2
    gravel=sh.union_all(bands(rock)[12:])
    assert gravel.covers(sh.LineString([(94.85,309.6),(97.1,309.32),(98.91,310.3)]))
    assert sh.Polygon(drive['junction']).covers(sh.LineString([(94.54,317.48),(98.55,316.9)]))
    assert np.allclose(toe['rows'][-1][:7],stair['rows'][-1][:3]+stair['rows'][-1][5:7]+stair['rows'][-1][3:5])
    for part in (path,drive,rock):
        line=np.array(part['rows'])[1:-1 if part.get('shared_end') else None]
        for col in (3,5):
            vec=np.diff(line[:,col:col+2],axis=0)
            angle=np.unwrap(np.arctan2(vec[:,1],vec[:,0]))
            assert np.max(abs(np.diff(angle)))<np.deg2rad(20)
            grade=np.abs(np.diff(line[:,2]))/np.linalg.norm(vec,axis=1)
            assert max(grade[line[1:,7]==0])<.25
        if part!=rock:
            assert not part['steps'] and min(np.diff(line[:,2]))>=0
    t=np.asarray(stair['rows'])
    assert np.flatnonzero(t[:,7]).tolist()==list(range(3,16))
    rises=np.diff(t[2:16,2])
    assert np.all((.10<rises)&(rises<.16))
    widths=np.linalg.norm(t[3:16,3:5]-t[3:16,5:7],axis=1)
    assert 1.20<min(widths)<1.25 and 1.35<max(widths)<1.40
    for i in (0,3,5):
        bend=np.diff(np.array(approach['rows'])[33:-1,i:i+2],axis=0)
        assert np.max(abs(np.diff(np.unwrap(np.arctan2(bend[:,1],bend[:,0])))))<np.deg2rad(20)
        assert max(abs(np.diff(np.array(approach['rows'])[33:-1,2]))/np.linalg.norm(bend,axis=1))<.25
    assert abs(t[-1,2]-109.05)<.05 and t[-1,0]>81
    panels=np.concatenate([bands(summit),bands(forecourt)[1:],bands(approach)[1:-1],
                           bands(by_id['F047:limit'])[1:],[sh.Polygon(np.asarray(by_id['F047:limit']['paving'])[:,:2])],
                           bands(stair)[1:],bands(driveway)[1:-1],bands(park)[1:],[sh.Polygon(np.asarray(park["paving"])[:,:2])],
                           [sh.Polygon(np.asarray(driveway['paving'])[:,:2]),sh.Polygon(ring[:,:2])]])
    lot=sh.union_all(panels)
    assert lot.geom_type=='Polygon' and not lot.interiors
    for pt in [(75.1,262.9),(73.6,260.7),(71.5,258.5)]:
        assert lot.covers(sh.Point(pt))
    assert sh.is_valid(panels).all()
    assert abs(sum(sh.area(panels))-sh.union_all(panels).area)<1e-6
    assert by_id['join3']['rows'][-1][3:7]==by_id['LN040']['rows'][-1][5:7]+by_id['LN040']['rows'][-1][3:5]
    # Separate the three fan-shaped lips from the following flight.
    # The second stops 199 mm short; the patch rises from the previous
    # corner without narrowing the next fan tread.
    for arm,count in [(bamboo,22),(summit,36)]:
        strip=arm['paved_strip']
        assert arm['steps']==count and strip['side']=='left'
        ratios=np.array(strip['fractions'])
        assert np.all((ratios>0)&(ratios<.5))
        assert all(0<arm['riser_m'][i]<=.30 for i,r in enumerate(arm['rows']) if r[7])
        assert [i for i,r in enumerate(arm['rows']) if r[7]]==list(range(strip['first'],strip['last']+1))
    assert bamboo['paved_strip']['last']==23
    run=np.array(bamboo['rows'])
    front=nose_rows(bamboo)
    assert np.allclose(np.linalg.norm(front[2:5,3:5]-front[2:5,5:7],axis=1),
                       [1.627,1.425,1.92],atol=.035)
    a,b=run[2:4,5:7]
    c=front[3,5:7]
    assert abs(np.linalg.norm(c-b)-.199)<.001
    assert np.linalg.det([b-a,c-a])>0
    assert np.linalg.norm(np.linalg.solve([b-a,c-a],[run[3,2]-run[2,2]]*2))<.45
    assert max(ramp_grades(run[23:]))<.49
    # Exclude shadows of the handrail. All segments must go forwards
    # on both sides even where the spacing changes at the turn.
    for bank in (run[5:24,3:5],run[5:24,5:7],front[5:24,3:5]):
        delta=np.diff(bank,axis=0)
        assert np.all(delta[:,0]>0)
        assert np.linalg.norm(delta,axis=1).min()>.19
    assert np.ptp(np.diff(run[8:24,2]))>.015
    southeast=np.asarray(by_id['LN095']['rows'])
    assert not np.any(southeast[:13,7])
    assert max(ramp_grades(southeast[1:13]))<.48
    assert np.linalg.norm(southeast[12,:2]-southeast[1,:2])>11
    for name,side,count,other in [('vine-low','left',26,'LN138'),('vine-high','right',15,'LN095')]:
        e=by_id[name]
        strip=e['paved_strip']
        assert e['steps']==count and strip['side']==side and 'riser' not in strip
        assert max(e['riser_m'])<=.17 and len(set(e['riser_m']))>9
        steps=nose_rows(e)
        lips=steps[steps[:,7]>0]
        span=np.linalg.norm(lips[:,3:5]-lips[:,5:7],axis=1)
        assert min(span)>.80 and np.ptp(span)>.45
        # Check the sloping strip itself, including the first return.
        run=np.array(e['rows'][strip['first']-1:strip['last']+1])
        seam=3 if side=='left' else 5
        run[:,8-seam:10-seam]=steps[strip['first']-1:strip['last']+1,seam:seam+2]
        assert max(ramp_grades(run))<(.60 if name=='vine-low' else .50)
        if name=='vine-high':
            assert span[1]>span[0]+.25 and span[8]<1.05
            assert len(strip['nose_cuts'])==4
        assert all(strip['first']<=i<=strip['last'] for i,r in enumerate(e['rows']) if r[7])
        assert e['rows'][-1][3:7]==by_id[other]['rows'][-1][5:7]+by_id[other]['rows'][-1][3:5]
    assert by_id['LN060']['rows'][-1]==by_id['LN147']['rows'][0]
    assert 'LN086' not in by_id and 'LN096' not in by_id
    assert by_id['annex-end']['rows'][-1][3:7]==[183.4,230.7,182.16,231.54]
    assert sum(r[7] for r in by_id['LN120']['rows'] if r[0]>177.15)==2
    assert not any(e['id'].split(':')[0] in ('LN008','LN063','LN122') for e in roads)
    pad=sh.union_all([sh.union_all(bands(by_id[k])) for k in ('R57','road57:1','road57:2')])
    for lane in net:
        if lane['id']=='LN122':
            # N312 045 and 090 put the first vertex on ballast. Only
            # the initial stub may fall outside, never a middle gap.
            line=sh.LineString(np.asarray(lane['pts'])[:,:2])
            tail=line-pad
            assert tail.geom_type=='LineString' and .6<tail.length<1.2
            assert tail.covers(sh.Point(line.coords[0]))
            assert pad.buffer(.001).covers(sh.LineString(np.asarray(lane['pts'])[2:,:2]))
        if lane['id'] in ('LN008','LN063'):
            assert pad.buffer(.2).covers(sh.LineString(np.asarray(lane['pts'])[:,:2])),lane['id']
    tip=by_id['R47']['rows'][-1]
    assert by_id['road47']['rows'][-1][:7]==tip[:3]+tip[5:7]+tip[3:5]
    assert by_id['R56']['rows'][-1][:7]==by_id['road56:rail']['rows'][0][:7]
    # The parking entrance must meet both halves of the same gutter.
    rail=by_id['road56:rail']['rows']
    shop=by_id['road56']['rows']
    assert rail[-1]==shop[0]
    lip=by_id['w958107647']['rows'][1]
    # N311 wall foot to parking return, excluding the car bays.
    assert 1.58 < np.linalg.norm(np.subtract(lip[3:5],lip[5:7])) < 1.71
    assert lip[3:7]==shop[1][5:7]+rail[-2][5:7] and lip[2]==rail[-2][2]==shop[1][2]
    parts=[sh.Polygon(by_id['road49:0']['junction'])]
    for key in ('road49:0','road49:1','road56','road56:rail','w958107647','w958107797-1','w958107797-west'):
        edge=by_id[key]
        parts.extend(bands(edge)[int(edge.get('shared_start',False)):-1 if edge.get('shared_end') else None])
    parts.append(sh.Polygon(by_id['w958107797-west']['junction']))
    street=sh.union_all(parts,grid_size=.001)
    assert street.geom_type=='Polygon' and not street.interiors
    assert abs(sum(sh.area(parts))-street.area)<1e-6
    curve=np.array(rail[-4:-1]+shop+by_id['road49:0']['rows'][-2:-12:-1])
    curve[-10:,3:7]=curve[-10:,[5,6,3,4]]
    for col in (0,3,5):
        dx,dy=np.diff(curve[:,col:col+2],axis=0).T
        assert np.max(abs(np.diff(np.unwrap(np.arctan2(dy,dx)))))<np.radians(1.5)
    tip=by_id['R57']['rows'][-1]
    assert by_id['road57:2']['rows'][-1][:7]==tip[:3]+tip[5:7]+tip[3:5]
    alley=np.array(by_id['LN144']['rows'])
    assert by_id['LN144']['steps']==14 and by_id['LN144']['estimated']
    assert np.array_equal(np.flatnonzero(alley[:,7]),np.arange(10,24))
    assert alley[10,1]<78.3 and np.all(alley[23:,2]==alley[23,2])
    span=np.linalg.norm(alley[10:24,3:5]-alley[10:24,5:7],axis=1)
    assert 1.24<span[0]<1.28 and np.all(np.diff(span[:8])<0) and np.all(abs(span[8:]-1)<.04)
    assert np.all((np.diff(alley[9:24,2])>.12)&(np.diff(alley[9:24,2])<.23))
    assert len({by_id[k]['nodes'][0] for k in ('road73','road74','LN073:0','road76:2')})==1
    track=np.asarray(by_id['LN073:0']['rows'])
    # Both side paths emerge from one landing surface each.
    for lower,upper,spur in [('LN073:0','LN073:1','side27'),('LN073:1','LN073:2','upper-lane')]:
        a,b,c=[by_id[k]['rows'] for k in (lower,upper,spur)]
        assert by_id[spur]['shared_start'] and a[-1][:7]==b[0][:7]
        assert a[-2][2]==a[-1][2]==b[1][2]==c[1][2]
        assert c[1][3:7]==b[1][5:7]+a[-2][5:7]
        faces=np.concatenate([bands(by_id[lower])[-5:],bands(by_id[upper])[:5],bands(by_id[spur])[1:6]])
        faces=sh.set_precision(faces,.001)
        landing=sh.union_all(faces,grid_size=.001)
        assert landing.geom_type=='Polygon' and not landing.interiors
        assert abs(sum(sh.area(faces))-landing.area)<1e-6
    apron=track[track[:,1]<137.8]
    # Entry kinks can pass a collision test when the whole forecourt
    # is paved. Check actual direction and clearance to both banks.
    for key,limit,clear in [('LN073:0',5,1.1),('R56',1,3.3),('osm_308674472.0',5,.70)]:
        lane=by_id[key]
        cuts=apron if key=='LN073:0' else np.asarray(lane['rows'])
        guide=sh.LineString(cuts[:,:2])
        v=np.diff(cuts[:,:2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(limit),key
        banks=cuts[1:-1 if lane.get('shared_end') else None]
        assert all(guide.distance(sh.LineString(banks[:,i:i+2]))>clear for i in (3,5)),key
    assert max(ramp_grades(apron[1:]))<.20
    assert not apron[:,7].any() and np.max(np.abs(np.diff(apron[:,2]))/np.linalg.norm(np.diff(apron[:,:2],axis=0),axis=1))<.20
    for low,high,z in [(131.3,133.5,4.91),(134.8,137.4,5.025)]:
        deck=apron[(apron[:,1]>=low)&(apron[:,1]<=high)]
        assert len(deck)>=4 and np.allclose(deck[:,2],z)
    # The island platform has just one exit. No ground-level shortcuts
    # may cross a track anywhere between the station entrances.
    assert 'station-w' not in by_id
    rails=sh.union_all([sh.LineString(r['pts']) for r in base['rails']])
    check_south_deck(by_id,rails)
    check_island(by_id,rails,d['houses'])
    # Only the below-grade corridor should cut the two rail axes.
    surfaces=[]
    for key in ('LN048','N097-wall','LN043','LN017:0','LN017:1','side28','railpass:east','railpass:yard','railpass:apron','railpass:west','railpass:n',
                'railpass:under','railpass:s','road73:rail'):
        e=by_id[key]
        if 'junction' in e:surfaces.append(sh.Polygon(e['junction']))
        panels=bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None]
        tracks=sh.union_all(panels).intersection(rails)
        if key=='railpass:under':
            assert e['layer']==-1 and e['kind']=='지하도'
            assert len(sh.get_parts(tracks))==2
            assert max(r[2] for r in e['rows'])+2.1<5.18
        else:
            assert tracks.is_empty,key
        surfaces.extend(panels)
    merged=sh.union_all(surfaces)
    assert merged.geom_type=='Polygon' and not merged.interiors
    assert abs(merged.area-sum(sh.area(surfaces)))<1e-6
    assert by_id['side28']['steps']==0 and 'join79' not in by_id
    zone=sh.box(42,-34,77,7)
    for e in roads:
        path=sh.LineString([r[:2] for r in e['rows']])
        if path.intersects(zone) and path.intersects(rails.intersection(zone)):
            assert e['id'] in ('subway-s','subway-n') and e['layer']==-1,e['id']
    for a,b in [('subway-s','w751921465'),('subway-n','w751921467'),
                ('w751921465','station-s'),('w751921467','station-n:0')]:
        incoming,outgoing=by_id[a],by_id[b]
        assert incoming['rows'][-1][:7]==outgoing['rows'][0][:7]
        assert sh.intersection(bands(incoming)[-1],bands(outgoing)[0]).area<1e-7
    # A convex fan can still turn its inner edge back along itself.
    for name in ('station-s','station-n:0'):
        r=np.array(by_id[name]['rows'][:14])
        for col in (0,3,5):
            v=np.diff(r[:,col:col+2],axis=0)
            theta=np.unwrap(np.arctan2(v[:,1],v[:,0]))
            assert np.max(abs(np.diff(theta)))<np.deg2rad(15)
    for key in ('w751921465','w751921467','w751921469'):
        r=np.array(by_id[key]['rows'])
        steps=r[r[:,7]==1]
        assert np.all(np.diff(steps[:,2])>0)
        assert np.max(np.linalg.norm(np.diff(steps[:,:2],axis=0),axis=1))>=1.14
    west=by_id['road35:0']['rows'][-1]
    assert by_id['road35:park']['rows'][-1][:7]==west[:3]+west[5:7]+west[3:5]
    assert by_id['LN010:1']['rows'][1][3:7]==[11.32,16.96,8.73,17.06]
    bank=by_id["side3"]
    assert "join72" not in by_id and bank["steps"]==12
    assert all(r[2]>=25.25 and not r[7] for r in bank["rows"] if r[0]>=238)
    surfaces=[*bands(by_id["road16:0"])[1:],*bands(by_id["road16:1"]),*bands(bank)[1:]]
    merged=sh.union_all(surfaces)
    assert merged.geom_type=="Polygon" and not merged.interiors
    assert abs(merged.area-sum(sh.area(surfaces)))<1e-6
    ridge=by_id["side8"]
    assert ridge["steps"]==38 and ridge["rows"][-1][2]==54.5
    # The landing should turn gradually on BOTH banks before the
    # first door step. Convex panels alone allow a reverse cusp.
    flat=np.array([r for r in ridge["rows"] if r[2]==53.71])
    assert len(flat)>=4
    for col in (0,3,5):
        v=np.diff(flat[:,col:col+2],axis=0)
        assert np.all(np.sum(v[1:]*v[:-1],axis=1)>0)
    assert np.all(np.diff(flat[:,5])>=0)
    assert "join74" not in by_id
    surfaces=[sh.Polygon(by_id["LN146:0"]["junction"])]
    for key in ("LN146:0","LN146:1","side8"):
        surfaces.extend(bands(by_id[key])[1:-1 if by_id[key].get("shared_end") else None])
    merged=sh.union_all(surfaces)
    assert merged.geom_type=="Polygon" and not merged.interiors
    assert abs(merged.area-sum(sh.area(surfaces)))<1e-6
    patches=[e for e in roads if 'junction' in e or ('paving_center' in e and 'open_sides' in e)]
    coast=[]
    for key in ('LN146:1','LN124','LN111','LN012','LN064'):
        e=by_id[key]
        coast.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        if 'junction' in e:coast.append(sh.Polygon(e['junction']))
    joined=sh.union_all(coast)
    assert joined.geom_type=='Polygon' and not joined.interiors
    assert abs(sum(sh.area(coast))-joined.area)<1e-6
    west=np.asarray(by_id['LN146:0']['rows'][9:17])
    assert max(abs(west[:,4]-np.interp(west[:,3],[3.72,8.66,12.99],[159.4,158.59,156.42])))<.002
    assert max(abs(west[:,6]-np.interp(west[:,5],[1.73,8.77,11.99],[160.97,159.94,158.26])))<.002
    eastern=np.asarray(by_id['LN146:1']['rows'][34:46])
    assert max(ramp_grades(eastern[:-2]))<.151
    assert np.allclose(eastern[-2:,[2,3,4]],[[47.36,34.25,142.73],[47.18,34.58,142.30]])
    v=np.diff(eastern[:,:2],axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(6)
    assert by_id['LN124']['steps']==25 and by_id['LN146:1']['steps']==2
    assert by_id['LN012']['steps']==6 and by_id['LN064']['rows'][7][2]==46.54
    climb=np.array(by_id['LN064']['rows'])
    risers=np.flatnonzero(climb[:,7])
    assert len(risers)==95 and risers[6]>risers[5]+1
    assert np.max(np.diff(climb[:,2])[risers-1])<=.18
    assert np.linalg.norm(climb[risers[6],:2]-climb[risers[5],:2])>4.5
    forks=[]
    for key in ('LN043','LN090','LN090-high','needle','LN078','LN089','N072-bend','N085-turn'):
        e=by_id[key]
        forks.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        if 'junction' in e:forks.append(sh.Polygon(e['junction']))
    fork=sh.union_all(forks)
    assert fork.geom_type=='Polygon' and not fork.interiors
    assert abs(sum(sh.area(forks))-fork.area)<1e-6
    # The field is across a drain. Do not restore the uniform 19-step
    # flight through the N047 gate, or the eight lips below N025.
    high=by_id['LN090-high']
    a=np.asarray(high['rows'])
    assert not any(k=='B2195' for k,*_ in d['houses'])
    assert not by_id['LN089']['steps'] and by_id['LN090']['steps']==15
    assert list(np.flatnonzero(a[:,7]))==[*range(19,26),50,51,52,81,82,83,*range(87,92)]
    assert max(ramp_grades(a[52:81]))<.35 and max(ramp_grades(a[1:19]))<.5
    noses=nose_rows(high)
    assert .58<np.linalg.norm(noses[51,3:5]-noses[51,5:7])<.64
    assert all(np.linalg.norm(noses[i,3:5]-noses[i,5:7])>1 for i in (50,52))
    assert .62<min(np.linalg.norm(a[2:18,3:5]-a[2:18,5:7],axis=1))<.68
    flight=np.array(by_id['LN090']['rows'])
    assert flight[-12,7]==0 and np.all(flight[-11:-2,7]==1)
    assert abs(by_id['N072-bend']['rows'][0][2]-by_id['LN089']['rows'][0][2])<.07
    assert by_id['N085-turn']['steps']==11
    short=by_id['needle']
    assert short['nodes']==[by_id['LN078']['nodes'][0],by_id['LN090']['nodes'][0]]
    assert short['steps']==14 and by_id['LN078']['steps']==10
    assert short['rows'][0][3:7]==by_id['LN078']['rows'][0][5:7]+by_id['LN078']['rows'][0][3:5]
    cross=np.array(short['rows'])[1:-1]
    assert np.min(np.linalg.norm(cross[:,3:5]-cross[:,5:7],axis=1))>.74
    terrace=[]
    for key in ('LN036','LN023','LN120','LN074-outer','LN114'):
        e=by_id[key]
        terrace.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        if key in ('LN023','LN114'):terrace.append(sh.Polygon(e['junction']))
    joined=sh.union_all(terrace)
    assert joined.geom_type=='Polygon' and not joined.interiors
    assert abs(sum(sh.area(terrace))-joined.area)<1e-6
    # The sloping apron between the four weathered noses and the grate.
    west=by_id['LN036']
    shelf=sh.union_all(bands(west)[-9:-5])
    assert all(shelf.covers(sh.Point(pt)) for pt in
               [(157.55,205.02),(157.98,205.65),(158.60,206.10),(159.35,205.31)])
    assert [r[7] for r in west['rows'][-9:-2]]==[1,0,0,0,1,1,1]
    cleft=np.array(by_id['LN120']['rows'][-10:-3])
    widths=np.linalg.norm(cleft[:,3:5]-cleft[:,5:7],axis=1)
    assert np.all(cleft[:,7]) and np.all(np.diff(widths)>0)
    assert .8<widths[0]<.84 and 1.28<widths[-1]<1.33
    # Two distinct inclined landings seen from N067. Probe both sides
    # of the path between the faces rather than testing the old level.
    pads=bands(by_id['LN023'])
    for i,probes in [
            (-8,[(167.6,196.1),(166.96,196.2),(166.46,196.8),(167.51,197.18)]),
            (-14,[(166.14,198.57),(166.48,198.77),(165.82,198.4),(166.62,198.78)])]:
        landing=sh.union_all(pads[i:i+2])
        assert all(landing.covers(sh.Point(pt)) for pt in probes),i
    apron=[sh.Polygon(by_id['LN074']['junction'])]
    for key in ('LN143','LN074','N142'):
        e=by_id[key]
        apron.extend(bands(e)[1:-1 if e.get('shared_end') else None])
    union=sh.union_all(apron)
    assert union.geom_type=='Polygon' and not union.interiors
    assert abs(sum(sh.area(apron))-union.area)<1e-6
    apron_start,apron_end,lip=by_id['LN023']['rows'][-15:-12]
    assert not apron_end[7] and lip[7] and apron_end[2]==35.454
    grade=(apron_start[2]-apron_end[2])/np.linalg.norm(np.subtract(apron_start[:2],apron_end[:2]))
    assert .26 < grade < .29
    roof=np.array(by_id['LN074-outer']['rows'])
    toe=roof[roof[:,7]==1][-3:]
    for j in (3,5):
        assert np.linalg.norm(np.diff(toe[:,j:j+2],axis=0),axis=1).min()>.15
    ridge=roof[(roof[:,1]>=163.59)&(roof[:,1]<175.5)]
    assert ridge[:,2].min()>=39.09 and not ridge[:,7].any()
    grade=np.diff(roof[:,:3],axis=0)
    limits=np.where(roof[1:,7],.18,.20*np.linalg.norm(grade[:,:2],axis=1))
    # Thirteen measured lips below the upper sloping apron.
    assert roof[-15:-2,7].sum()==13
    limits[-15:-2]=.221
    limits[-20:-15]=.26*np.linalg.norm(grade[-20:-15,:2],axis=1)
    assert np.all(abs(grade[:,2])<=limits),np.where(abs(grade[:,2])>limits)
    assert by_id['LN143']['steps']==10 and by_id['LN074-outer']['steps']==30
    roof_pad=[sh.Polygon(by_id['LN141']['junction'])]
    for key in ('LN121','LN135','LN141'):
        e=by_id[key]
        roof_pad.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    upper=by_id['LN135']['rows']
    entry=next(i for i,r in enumerate(upper) if r[2]==44.57)
    foot=next(i for i,r in enumerate(upper) if r[2]==38.03)
    assert sum(r[7] for r in upper[:entry])==3 and foot-entry==39
    assert all(r[7] for r in upper[entry+1:foot+1])
    for a,b in zip(by_id['LN121']['rows'][-7:-1],upper[-7:-1],strict=True):
        assert a[2:5]==[b[2],*b[5:7]]
    joined=sh.union_all(roof_pad)
    assert joined.geom_type=='Polygon' and not joined.interiors
    assert abs(sum(sh.area(roof_pad))-joined.area)<1e-6
    # Cover the actual paved parts only. The short guide inside each
    # junction is not a second slab. Require both forks to be watertight.
    for owner,arms in [('LN118',('LN033','LN054','LN118')),
                       ('shrine-elbow',('LN004','LN055:1','shrine-elbow','tile31:walk'))]:
        surfaces=[sh.Polygon(by_id[owner]['junction'])]
        for arm in arms:
            e=by_id[arm]
            physical=bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None]
            surfaces.extend(physical)
        union=sh.union_all(surfaces)
        assert union.geom_type=='Polygon' and not union.interiors
        assert abs(sum(sh.area(surfaces))-union.area)<1e-6
    # Both stair arms begin on the same tiled landing. The upper
    # threshold divides into a recessed doorway and a narrow through run.
    tiles=[]
    for key in ('LN025','tile31:walk','tile31:west','tile31:east','tile31:door','tile31:end'):
        e=by_id[key]
        tiles.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
        if 'junction' in e:tiles.append(sh.Polygon(e['junction']))
    union=sh.union_all(tiles)
    assert union.geom_type=='Polygon' and not union.interiors
    assert abs(sum(sh.area(tiles))-union.area)<1e-6
    for arm,count in [('LN033',5),('LN054',7),('LN118',3)]:
        r=np.array(by_id[arm]['rows'])
        assert r[:,7].sum()==count
        assert abs(np.diff(r[:,2])).max()<.18
        treads=np.linalg.norm(np.diff(r[:,:2],axis=0),axis=1)[r[1:,7]==1]
        assert treads.min()>.18 and np.ptp(treads)>.02
    assert by_id['shrine-elbow']['rows'][-1][:3]==by_id['tile31:walk']['rows'][-1][:3]
    # At N231 the two routes run alongside one another. Joining at
    # the upper platform instead leaves the lower stairs inaccessible.
    slope,steps,bend=[by_id[k] for k in ('R38','LN119','R44w')]
    assert slope['nodes'][1]==steps['nodes'][1]==bend['nodes'][0]
    apron=sh.Polygon(bend['junction'])
    assert apron.contains(sh.Point(147.44,102.46))
    lower=np.asarray(steps['rows'][-12:-3])
    assert lower[:,7].sum()==9 and np.all(np.diff(lower[:,2])<0)
    check_drain_views(lower,steps['riser_m'][-12:-3],np.array(steps['side_heights'][-12:-3]))
    assert all(not r[7] for r in steps['rows'][-15:-12])
    assert np.linalg.norm(np.subtract(steps['rows'][-13][:2],steps['rows'][-16][:2]))>1.4
    west_lip=sh.LineString(np.asarray(slope['rows'][-6:-1])[:,3:5])
    assert max(west_lip.distance(sh.Point(r[5:7])) for r in lower[-4:])<.18
    faces=[apron,*bands(slope)[1:-1],*bands(steps)[1:-1],*bands(bend)[1:]]
    joined=sh.union_all(faces)
    assert joined.geom_type=='Polygon' and not joined.interiors
    assert abs(sum(sh.area(faces))-joined.area)<1e-6
    # The north landing must not pull the walking line towards the
    # outside of the last stair while the banks run almost straight.
    run=np.array(by_id['road17:1']['rows'][1:]+by_id['road17:2']['rows'][1:])
    assert np.max(abs(run[:,0]-(run[:,3]+run[:,5])/2))<.001
    delta=np.diff(run[:,:2],axis=0)
    assert np.max(abs(np.diff(np.unwrap(np.arctan2(delta[:,1],delta[:,0])))))<np.radians(10)
    forest=by_id['grove:lower-spur']
    assert forest['nodes'][0]==by_id['road23:0']['nodes'][0]==by_id['grove:foot']['nodes'][0]
    assert by_id['grove:foot']['steps']+by_id['road23:0']['steps']==47
    assert forest['rows'][-1][3:7]==[-8.66,163.94,-8.66,163.45]
    assert forest['estimated'] and not forest['rows'][-1][7]
    assert len(patches)==330 and all('junction' in by_id[k] for k in ('LN105','LN128:rise','park:stone','park:clearing','paving-flower'))
    assert all('junction' in by_id[k] for k in ('F058:steps','osm_683812576.0:lower','N110:door'))
    # Harbour junctions. The footway has the same kerb as the road,
    # including across every junction, and no overlaid walking surfaces.
    drive=[by_id[f'osm_62102346.0:{i}'] for i in range(5)]
    drive.insert(3,by_id['harbour555:shore'])
    kerb=drive[0]['rows'][-3:-1]
    for e in drive[1:-1]:
        kerb+=e['rows'][1:-1]
    kerb+=drive[-1]['rows'][1:7]
    foot=by_id['osm_465895939.0:4']['rows']
    shore=sh.LineString([(487.248,96.181),(520.031,110.14),(648.001,173.431),(688.854,193.978)])
    for row in foot[1:-1]:
        gap=shore.distance(sh.Point(row[3:5]))
        if 508<=row[5]<=518:
            assert .10<gap<.35  # EPB_1040 facade takes precedence
        else:
            assert gap<.001
    assert sh.LineString([r[3:5] for r in foot]).is_simple
    assert [r[5:7]+[r[2]] for r in kerb]==[r[5:7]+[r[2]] for r in reversed(foot)]
    quay=np.array(by_id['osm_308674460.0:2']['rows'][:-1])
    for col in (3,5):
        assert np.min(np.linalg.norm(quay[:,:2]-quay[:,col:col+2],axis=1))>.45
    assert by_id['osm_308674460.0:1']['rows'][-1]==quay[0].tolist()
    port=[*drive,*(by_id["harbour555:"+k] for k in ("north","south","row","shops")),by_id["osm_308674460.0:3"],by_id["return:289"],by_id["gsi_rdcl_289.0:east"],by_id['gsi_rdcl_289.0'],by_id['osm_308674460.0:1'],by_id['osm_308674460.0:2'],
          by_id['gsi_rdcl_279.0:0'],by_id['gsi_rdcl_279.0:1'],by_id['join112'],by_id['gsi_rdcl_283.0'],by_id['osm_465895939.0:4'],
          by_id['osm_663081894.0:1'],by_id['osm_480657394.0:2'],by_id['osm_308674460.0:0'],
          by_id['osm_123166858.0:0'],*(by_id[f'osm_123166595.0:{i}'] for i in range(4)),
          *(by_id[f'osm_123167195.0:{i}'] for i in (2,3,4)),
          *(by_id[f'gsi_rdcl_282.0:{i}'] for i in range(2))]
    deck=[sh.Polygon(e['junction']) for e in port if 'junction' in e]
    corner=sh.Polygon(np.asarray(drive[0]['paving'])[:,:2])
    assert corner.is_valid and corner.bounds[1]==100 and corner.covers(sh.Point(462,101))
    assert corner.intersection(sh.union_all(bands(drive[0]))).area<1e-8
    deck.append(corner)
    for e in port:
        deck.extend(bands(e)[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None])
    joined=sh.union_all(deck)
    # Two new north-south arms divide two of the original three blocks.
    assert joined.geom_type=="Polygon" and len(joined.interiors)==5
    path=sh.LineString([(550.03,167.278),(555.052,158.491),(564.484,140.543)])
    assert joined.covers(path)
    north,south=[by_id['harbour555:'+k] for k in ('north','south')]
    assert north['nodes'][1]==south['nodes'][0]==by_id['harbour555:shops']['nodes'][0]
    for arm in (north,south):
        sections=np.array(arm['rows'])[1:-1]
        widths=np.linalg.norm(sections[:,3:5]-sections[:,5:7],axis=1)
        assert widths.min()>.92 and widths.max()<1.18
    for xy in ((544,157),(551,147),(583,183),(558,168),(566,154)):
        assert sum(sh.Polygon(r).contains(sh.Point(xy)) for r in joined.interiors)==1
    assert abs(sum(sh.area(deck))-joined.area)<1e-6
    hill,door,lane=[by_id['garden:'+k] for k in ('hill','door','lane')]
    assert [hill['steps'],door['steps']]==[41,12]
    assert not any(r[7] for r in hill['rows'][15:17])
    check_garden_flight(hill)
    # The top of the low cheek wall is visible at N288 h045. Keep
    # the one-sided recess without following its shape up each step.
    flight=np.array(door['rows'])
    marks=photo_pixels(flight[[9,10,11,13]][:,[3,4,2]],(93.362,71.78,31.2),21.785)
    assert np.max(abs(marks-[(273,299),(259,275),(219,250),(198,206)]))<10
    v=np.diff(flight[6:15,:2],axis=0)
    assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(13)
    # N288: check the rebuilt house frame, not the superseded survey door.
    landing=sh.union_all(bands(door)[-3:])
    assert landing.covers(sh.Point(94.77,75.57))
    assert landing.distance(sh.Point(95.06,75.69))<.12
    red=sh.Polygon(next(h[2] for h in d['houses'] if h[0]=='B2284'))
    assert red.distance(landing)>.05
    assert red.exterior.distance(sh.Point(95.06,75.69))<.01
    assert lane['rows'][-1]==by_id['R33w']['rows'][0]
    assert np.all(np.diff(np.array(lane['rows'][1:])[:,2])<0)
    approach=np.array(by_id['road33']['rows'])
    t=approach[(approach[:,0]>85)&(approach[:,0]<89)]
    assert len(t)>=8 and np.max(np.abs(t[:,:2]-(t[:,3:5]+t[:,5:7])/2))<.002
    garden=[sh.Polygon(hill['junction']),*bands(by_id['road33'])[:-1],
            *bands(hill)[1:],*bands(door)[1:],*bands(lane)[1:],*bands(by_id['R33w'])[:-1]]
    joined=sh.union_all(garden)
    assert joined.geom_type=='Polygon' and not joined.interiors
    assert abs(sum(sh.area(garden))-joined.area)<1e-6
    # N025 h000 / h315 in native pixels are checked above. The
    # distance from nose to nose includes the grade of the tread.
    flight=by_id['LN057']
    north=np.array(flight['rows'][2:15])
    assert np.all(north[:,7]==1)
    assert np.max(np.linalg.norm(north[:,3:5]-north[:,5:7],axis=1))<1.12
    for j in (3,5):
        run=np.linalg.norm(np.diff(north[:,j:j+2],axis=0),axis=1)
        assert .45<min(run[:4]) and max(run[4:])<.32
    for i,rise in enumerate(flight['riser_m'][2:15],1):
        panel=np.array(flight['rows'][i:i+2])
        panel[1,2]-=rise
        assert 0<rise<.22 and max(ramp_grades(panel))<.36
    for k,span in [('LN025',39),('LN083',17)]:
        r=np.asarray(by_id[k]['rows'][1:span])
        delta=np.diff(r[:,:2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(delta[:,1],delta[:,0])))))<np.radians(9),k
    assert by_id['tile31:walk']['rows'][-1][:3]==[313.599,248.704,23.194]
    ridge=by_id['LN083']
    ridge_out=by_id['osm_403822728.0:0']
    assert ridge['rows'][-1]==ridge_out['rows'][0] and not ridge['steps']
    faces=[*bands(ridge)[1:],*bands(ridge_out)[:-1]]
    joined=sh.union_all(faces)
    assert joined.geom_type=='Polygon' and not joined.interiors
    assert abs(sum(sh.area(faces))-joined.area)<1e-6
    uphill=np.array(by_id['osm_680062782.0']['rows'])
    mid=np.argmax(uphill[:,6])
    assert np.max(np.abs(uphill[2:,:2]-(uphill[2:,3:5]+uphill[2:,5:7])/2))<.001
    # The narrow stone opening visible from F148 is distinct from
    # the wider path higher up. Check both, including the first lip.
    # Preserve the changing width above the stair, including both
    # transitions from paired banks to estimated margins.
    paired=uphill[uphill[:,8]==0]
    width=np.linalg.norm(paired[:,3:5]-paired[:,5:7],axis=1)
    assert len(width)==23 and 1.85<min(width)<1.87 and 2.34<width[-1]<2.37
    for j in (3,5):
        v=np.diff(uphill[6:mid-4,j:j+2],axis=0)
        assert max(abs(np.diff(np.unwrap(np.arctan2(v[:,1],v[:,0])))))<np.radians(8)
    half=np.linalg.norm(uphill[1:,:2]-uphill[1:,5:7],axis=1)
    assert half[:9].min()>.59 and half[9:].min()>.75
    assert np.flatnonzero(uphill[:,7]).tolist()==[2,3,4,5,6]
    assert .08<uphill[2,2]-uphill[1,2]<.12
    assert max(ramp_grades(uphill[6:16]))<.31
    assert max(ramp_grades(uphill[mid-12:mid+6]))<.25
    # Calibrated F148 270° west, 640px / 90°. Check both endpoints
    # against the visible bottom corners, not only the midpoint.
    angle=np.radians(281.7)
    forward=np.array([np.sin(angle),np.cos(angle)])
    delta=uphill[2,3:7].reshape(2,2)-[422.1,204.13]
    z=delta@forward
    image=320+320*np.column_stack((delta@(forward[::-1]*[1,-1]),
                                    np.full(2,14.23-uphill[1,2])))/z[:,None]
    assert min(z)>0 and np.max(abs(image-[[292,431],[333,464]]))<7
    inside=uphill[mid-5:mid+6,3:5]
    assert (np.diff(inside,axis=0)@(inside[-1]-inside[0])>0).all()
    for owner in patches:
        n=owner['nodes'][0]
        graded='junction' not in owner
        outline=[p[:2] for p in owner['paving']] if graded else owner['junction']
        if graded:
            assert owner['paving_center']==d['nodes'][n]
        surface=sh.Polygon(outline)
        if 'junction_parts' in owner:
            parts=[sh.Polygon(p) for p in owner['junction_parts']]
            assert len(parts)=={'w680493171-0':4,'gate':3,'F060:rise':3,'road72':3,'road54':5,
                                'road73:rail':103,'road80:gate':5,'road80:west':5,'road77:screen':6,'road79:alley':8,'road81:coast':7,'osm_465916998.0':9}.get(owner['id'],2)
            assert sh.is_valid(parts).all()
            assert sh.union_all(parts).symmetric_difference(surface).area<1e-7
            for i,part in enumerate(parts):
                assert all(part.intersection(other).area<1e-8 for other in parts[:i])
        assert surface.is_valid and surface.contains(sh.Point(d['nodes'][n][:2]))
        arms=[e for e in roads if n in e['nodes']]
        expected={'osm_1463673880.0:6':3,'gsi_rdcl_123.0':3,'osm_234829112.0:2':4,'osm_234829114.0:west':3,'osm_454313735.0:west':3,'saddle:north':3,'osm_123167321.0:0':3,'LN092':3,'LN022':3,'LN146:0':3,'LN106':3,'road47':3,'LN145:gate':3,'shade-low':3,'LN069':3,'road10:1':3,'road11':3,'LN107:1':3,'tree:step':2,'tree:west':3,'tree:climb':2,'LN140':3,'osm_680062782.0':3,'school-stair':3,'LN062:gate':3,'LN128:recess':3,'road17:1':3,'bank:lane':4,'bank:foot':3,'osm_308680084.0':3,'bank:west':3,'deck:court':3,'deck:ramp':3,'deck:turn':3,'osm_307858878.0:2':3,
                  'LN058':3,'LN060':3,'LN120':3,'w751921469':3,'road35:park':3,
                  'paving-sign':3,'paving-cross-back':3,'paving-west':3,'paving-return':3,'paving-offset':3,'paving-flower':4,
                  'w680493171-0':3,'road84:plaza':3,'road63:quay':5,'LN007':3,'road86':3,'road86:east':3,'road85:mid':3,'road79:alley':3,'road81:coast':3,
                  'road49:0':3,'road51:0':3,'side28':3,'LN048':4,'LN017:1':4,'road73:rail':4,'road88:east':3,'osm_1033108545.0:11':3,'rail:approach':3,
                  'road80:west':3,'road80:gate':3}
        expected.update({'osm_890077'+k:3 for k in ('581.0:0','581.0:1','581.0:3','582.0:2',
                                                   '587.0:0','587.0:1','587.0:2','587.0:3','587.0:5')})
        expected['osm_890077582.0:0']=5
        expected.update({k:3 for k in ("osm_123167195.0:2","gsi_rdcl_289.0:east","osm_480657394.0:1","osm_480657394.0:2")})
        expected.update({f"osm_465927337.0:{i}":3 for i in range(3,7)})
        expected.update({f"osm_663081894.0:{i}":3 for i in range(2)})
        expected.update({"osm_890077"+k:3 for k in ("582.0:3","582.0:4","583.0:2","587.0:6","596.0:0","596.0:1","596.0:4")})
        expected['osm_123166543.0']=3
        expected['ridge29:west']=expected['ridge29:upper']=3
        expected.update({'park:'+k:3 for k in ('lawn','gap','lamp','lower','clearing','exit-east')})
        expected["park:gate"]=expected["park:rise"]=expected["park:stone"]=3
        expected["LN091"]=expected["R44w"]=expected["R44out"]=3
        expected.update({k:3 for k in ("R44e","bath-lower","BathLane","N216-west")})
        expected["LN111"]=expected["LN064"]=3
        expected["LN090"]=expected["N072-bend"]=expected["LN089"]=3
        expected["LN075"]=expected["LN141"]=expected["LN074"]=expected["LN023"]=expected["LN114"]=3
        expected["LN117"]=expected["LN044"]=3
        expected["LN059"]=expected["road31"]=expected["road32:1"]=3
        expected["road61"]=expected["road54"]=3
        expected["road68"]=expected["road41"]=3
        expected["road43"]=5
        expected["osm_308674483.0:0"]=3
        expected["osm_123166675.0:1"]=expected["osm_1033108545.0:4"]=4
        expected["osm_234829115.0:2"]=3
        expected["osm_1151227572.0:4"]=3
        expected["osm_1033108545.0:2"]=3
        expected["osm_403822729.0:1"]=3
        expected["island542:inner"]=expected["island542:north"]=3
        expected["bank171:steps"]=expected["LN134"]=3
        expected["slot796:cap"]=expected["bend444:cap"]=3
        expected["house461:cap"]=expected["grove418:cap"]=3
        expected["steps633:yard"]=expected["stone:yard"]=expected["F012:garden"]=expected["F012:grove"]=expected["F012:gate"]=3
        expected["osm_403817511.0:3"]=4
        expected["osm_123167464.0:2"]=3
        expected["osm_123166752.0:1"]=3
        expected["osm_679798404.0"]=3
        expected["osm_683812576.0"]=3
        expected["osm_683812576.0:lower"]=3
        expected.update({k:3 for k in ("osm_123167254.0:4","osm_123167254.0:5")})
        expected.update({k:3 for k in ("hill503:blind","osm_403817510.0:0","osm_403817510.0:1")})
        expected.update({f"osm_403817511.0:{i}":3 for i in (4,5,6)})
        expected["back:drop"]=expected["osm_123167321.0:4"]=3
        expected["osm_234829116.0:1"]=3
        expected["osm_123167321.0:3"]=3
        expected["ridge:north"]=expected["return:lane"]=3
        expected.update({k:3 for k in ("back:lower","back:garden","back:top")})
        expected["osm_308828080.0:1"]=3
        expected["osm_308828080.0:2"]=expected["osm_403822731.0:2"]=3
        expected.update({k:3 for k in ("cross:garden","osm_403822731.0:1","osm_680495524.0")})
        expected.update({f"osm_403817508.0:{i}":3 for i in range(3)})
        expected['osm_890077583.0:0']=3
        expected['osm_62102346.0:6']=expected['osm_308674472.0']=3
        expected['osm_62102346.0:7']=expected['osm_890077585.0:0']=3
        expected.update({k:3 for k in ('osm_1463675537.0','osm_1463675536.0','osm_599997417.0:1')})
        expected.update({k:3 for k in ('osm_123167427.0:2','osm_123167427.0:3',
                                        'osm_454313736.0:1','osm_599997417.0:yard','osm_599997417.0:2')})
        expected.update({k:3 for k in ('osm_123166756.0:0','osm_123166756.0:1','osm_1151227577.0:1')})
        expected.update({k:3 for k in ('R33e','ridge-link','LN081','w958107797-west','LN112','LN050','LN033','upper-east','LN118','shrine-elbow','LN087:0','LN047','LN013')})
        expected.update({k:3 for k in ("osm_308674460.0:1","osm_62102346.0:1","osm_62102346.0:2","osm_62102346.0:3","osm_62102346.0:4","osm_123166595.0:1","osm_123166595.0:2")})
        expected.update({"gsi_rdcl_48.0:1":3,"gsi_rdcl_48.0:2":3,"osm_234829113.0:1":3,"osm_234829113.0:2":3,"osm_234829113.0:3":3,"osm_234829113.0:4":3})
        expected.update({k:3 for k in ("osm_683812140.0:2","osm_683812140.0:3","osm_683812144.0:north")})
        expected.update({k:3 for k in ("osm_683812140.0:4","osm_123167254.0:3","osm_123167254.0:2b")})
        expected["osm_403822728.0:1"]=3
        expected.update({k:3 for k in ("osm_665815456.0:1","osm_665815456.0:2","hill626:shoulder")})
        expected["osm_123167321.0:2"]=3
        expected["cross502:gate"]=3
        expected.update({k:3 for k in ("hill626:porch","hill626:tail","osm_599997417.0:3")})
        expected["osm_123166858.0:1"]=5
        expected["osm_123166823.0:1"]=3
        expected["osm_403817511.0:7"]=3
        expected["osm_683812140.0:1"]=3
        expected.update({"osm_123167464.0:0":4,"osm_123167464.0:0b":3,"osm_123167464.0:1":3})
        expected.update({"osm_123167254.0:1":3,"osm_123167254.0:2":3})
        expected.update({"ridge427:end":3,"osm_307663053.0:0":3})
        expected.update({"osm_234829113.0:0":4,"osm_1463673888.0:shelf":2})
        expected.update({'F060:rise':3,'F060:drive':3,'F047:limit':3,'F066:entry':4,'F066:west-end':3,'rail:stone':3,'LN004':3,'LN028':3,'road14':3,'road14:hotel':3})
        expected.update({"harbour555:row":3,"harbour555:shore":3})
        expected["F058:steps"]=3
        expected["road23:0"]=3
        expected["N110:door"]=3
        expected["LN128:rise"]=3
        expected['LN105']=expected['roof:down']=3
        expected["tile31:door"]=3
        mouths=[e['mouth' if e['nodes'][0]==n else 'end_mouth'] for e in arms]
        assert len(arms)==expected.get(owner['id'],4) and sorted(mouths)==sorted(owner['open_sides'])
        grid=d['ground']
        lo,hi=(np.array(surface.bounds).reshape(2,2)-grid['origin'])/grid['spacing']
        x,y=np.floor(lo).astype(int)
        u,v=np.ceil(hi).astype(int)
        assert max(max(row[x:u+1]) for row in grid['cm'][y:v+1]) < d['nodes'][n][2]*100
        for arm,i in zip(arms,mouths):
            if arm['nodes'][0]==n:
                assert arm['shared_start']
                start,lip=arm['rows'][:2]
            else:
                assert arm['shared_end'] and arm['nodes'][1]==n
                start,lip=arm['rows'][-1:-3:-1]
                lip=lip[:3]+lip[5:7]+lip[3:5]+lip[7:]
            assert lip[3:7]==outline[i]+outline[(i+1)%len(outline)],(arm['id'],lip)
            if graded:
                levels=[lip[2],lip[2]]
                if 'side_heights' in arm:
                    levels=(arm['side_heights'][1] if arm['nodes'][0]==n else
                            arm['side_heights'][-2][::-1])
                assert levels==[owner['paving'][i][2],owner['paving'][(i+1)%len(outline)][2]]
            else:
                assert lip[2]==start[2]
            assert surface.buffer(.001).covers(sh.LineString([start[:2],lip[:2]]))
            assert not (sh.area(sh.intersection(surface,bands(arm)[int(arm.get('shared_start',False)):-1 if arm.get('shared_end') else None]))>1e-6).any()
    graph=nx.Graph()
    grid=np.array(d['ground']['cm'])/100
    lines=[]
    for e in roads:
        graph.add_edge(*e['nodes'])
        panels=bands(e)
        assert sh.is_valid(panels).all(),e['id']
        # Left bank forward, right bank back in east/north coordinates.
        assert not sh.is_ccw(sh.get_exterior_ring(panels)).any(),e['id']
        # Straight strips need both triangle diagonals. An explicitly
        # traced lip uses a strip of triangles spanning consecutive fronts.
        ordinary=panels
        if 'nose_cuts' in e:
            cuts=set(map(int,e['nose_cuts']))
            ordinary=panels[[i not in cuts and i+1 not in cuts for i in range(len(panels))]]
            for k in cuts:
                pts=np.asarray(lip_points(e,k))
                assert min(np.diff(pts,axis=0)@(pts[-1]-pts[0]))>0
                assert 0<k<len(panels) and panels[k-1].intersection(panels[k]).equals(sh.LineString(pts))
        assert np.all(sh.equals(ordinary,sh.convex_hull(ordinary))),e['id']
        i,j=sh.STRtree(panels).query(panels,predicate='intersects')
        select=i<j
        assert not np.any(sh.area(sh.intersection(panels[i[select]],panels[j[select]]))>1e-7),e['id']
        if e.get('rounded_corners'):
            assert e['estimated'] and 0<=e['measured_sections']<=e['survey_sections']<len(e['rows'])
            assert e['id'] not in ('tile-s','tile-n','school-pass')
            assert not e['layer'] and not e.get('paved_strip')
        r=np.array(e['rows'])
        strip=e.get('paved_strip',{})
        if strip:
            check_strip_faces(e)
        if 'fractions' in strip:
            assert 'fraction' not in strip
            assert 1<=strip['first']<=strip['last']<len(r)
            ratios=np.asarray(strip['fractions'])
            assert ratios.shape==(strip['last']-strip['first']+2,)
            assert np.all((ratios>0)&(ratios<(.5 if strip['side']=='both' else 1)))
        if 'riser_m' in e:
            faces=np.array(e['riser_m'])
            assert len(faces)==len(r) and np.array_equal(faces>0,r[:,7]>0)
            assert min(faces)>=0 and np.max(faces[1:]-abs(np.diff(r[:,2])))<=.001
            if e['id'] in ('LN114','LN114-lower','LN023'):
                assert max(faces)<={'LN114':.21,'LN114-lower':.185,'LN023':.228}[e['id']]
                if e['id']=='LN023':
                    assert faces[27]==.228 and max(np.delete(faces,27))<=.206
            elif e['id']=='N142':
                assert faces[10]==.177 and max(np.delete(faces,10))<=.16
            elif e['id']=='LN061':
                assert max(faces[:-10])<=.177
                assert np.allclose(faces[-10:],[.159,.169,.188,.189,.221,.129,.170,.183,.164,0])
                # The two long treads slope down in addition to the face.
                for side in (3,5):
                    run=np.linalg.norm(np.diff(r[-10:-1,side:side+2],axis=0),axis=1)
                    assert np.array_equal(np.flatnonzero(run>1),[4,7])
                    assert run[7]>1.3 if side==3 else run[7]<1.1
            elif e['id']=='LN128:rise':
                # The second exposed face beside the handrail is taller.
                assert np.array_equal(faces[faces>0],[.118,.194])
            elif e['id']=='LN036':
                assert faces[38]==.203 and max(np.delete(faces,38))<=.19
                assert max(faces[-30:])<=.161
            elif e['id']=='R41':
                assert np.array_equal(faces[2:6],[.143,.166,.172,.146])
                assert max(faces)<=.172
            elif e['id']=='LN105':
                assert max(faces[:17])<=.188 and max(faces)<=.207
                assert np.allclose(faces[17:],np.diff(r[16:,2])*r[17:,7])
            elif e['id']=='LN004':
                # Only the seven lower faces are fitted separately.
                assert max(faces[36:])<=.22 and max(faces[:36])<=.225
                assert np.allclose(faces[1:36],abs(np.diff(r[:36,2]))*r[1:36,7])
            elif e['id']=='LN138':
                assert max(faces[:14])<=.17 and max(faces[14:])<=.19
                assert np.allclose(faces[14:],abs(np.diff(r[13:,2]))*r[14:,7],atol=1e-6)
            elif e['id']=='LN136':
                assert max(faces[100:])<=.17 and max(faces[:100])<=.175
                assert np.allclose(faces[1:100],abs(np.diff(r[:100,2]))*r[1:100,7])
            elif e['id']=='LN090':
                assert max(faces[:-11])<=.17 and max(faces[-11:])<=.181
            elif e['id']=='LN057':
                # Only the fifth riser has a tall face. Both lines
                # were sampled, including the reflection on the left.
                assert max(max(faces[:6]),max(faces[7:]))<=.17 and faces[6]<=.22
            elif e['id']=='stone-ridge':
                # Lower edge behind the grass at the F118 bend.
                assert faces[20]==.220 and max(np.delete(faces,20))<=.17
            elif e['id']=='N085-turn':
                assert max(faces)<=.197 and len(faces)==15
            elif e['id']=='LN047':
                # The unmeasured upper steps used the whole level change
                # before adding riser_m. Do not flatten those to 17 cm.
                assert max(faces[:12])<=.17
                assert np.allclose(faces[12:],abs(np.diff(r[11:,2]))*r[12:,7],atol=1e-6)
                assert max(faces[12:])<=.192
            else:
                assert max(faces)<=.17
        assert np.isin(r[:,7],[0,1]).all(),e['id']
        assert int(r[1:,7].sum())==e['steps'],e['id']
        assert np.all(abs(np.diff(r[:,2])[r[1:,7]==1])<=.30001),e['id']
        # A near-vertical strip between height sources is still a continuous
        # mesh and can pass the per-frame step check. Exclude junction guides.
        floor_rows=r[int(e.get('shared_start',False)):-1 if e.get('shared_end') else None]
        run=np.linalg.norm(np.diff(floor_rows[:,:2],axis=0),axis=1)
        rise=np.abs(np.diff(floor_rows[:,2]))
        ramp=floor_rows[1:,7]==0
        assert np.all(rise[ramp]<=run[ramp]+.001),e['id']
        if e['id'] in ('LN025','tile31:walk'):
            seam=(floor_rows[1:,0]>=319)&(floor_rows[1:,0]<=330)
            assert np.all(ramp[seam]) and np.all(rise[seam]<.11*run[seam])
        # Even the highest of the surrounding grid vertices must be below
        # the walking surface. Do not compare to terrain cutouts as DEM truth.
        points=np.stack([r[:,:2],r[:,3:5],r[:,5:7]])
        levels=np.broadcast_to(r[:,2],points.shape[:2]).copy()
        if 'side_heights' in e:
            levels[1:]=np.asarray(e['side_heights']).T
        cell=((points-d['ground']['origin'])/d['ground']['spacing']).astype(int)
        x=cell[...,0].clip(0,grid.shape[1]-2)
        y=cell[...,1].clip(0,grid.shape[0]-2)
        highest=np.maximum.reduce([grid[y+i,x+j] for i in (0,1) for j in (0,1)])
        assert np.all(highest<levels),(e['id'],np.min(levels-highest))
        lines.append(sh.LineString(r[:,:2]))
    assert nx.is_connected(graph) and graph.number_of_nodes()==len(d['nodes'])
    index=sh.STRtree(lines)
    # Distinct levels and tiny shared landing links may project together.
    for i,j in zip(*index.query(lines,predicate='dwithin',distance=.25)):
        if i>=j or roads[i]['layer']!=roads[j]['layer']:continue
        if min(lines[i].length,lines[j].length)<.30:continue
        assert lines[i].hausdorff_distance(lines[j])>.25,(roads[i]['id'],roads[j]['id'])
    for i,j in zip(*index.query(lines,predicate='crosses')):
        if i>=j or set(roads[i]['nodes'])&set(roads[j]['nodes']):continue
        for pt in sh.get_parts(lines[i]&lines[j]):
            def height(k):
                r=np.array(roads[k]['rows'])
                return np.interp(lines[k].project(pt),np.r_[0,np.cumsum(np.linalg.norm(np.diff(r[:,:2],axis=0),axis=1))],r[:,2])
            gap=abs(height(i)-height(j))
            print('crossing',roads[i]['id'],roads[j]['id'],round(gap,2))
            assert gap>2.1 and roads[i]['layer']!=roads[j]['layer']
    for a,b in [('road90','osm_1033108545.0:11'),('road92','osm_465916998.0')]:
        ends=[set(e['nodes']) for e in roads if e['id'] in [a,b]]
        assert len(ends)==2 and ends[0]&ends[1]
    print('total metres',round(sum(l.length for l in lines)))
    print('estimated edges',sum(e['estimated'] for e in roads))
    # A surveyed cross section does not establish the elevation or
    # count of the risers. Never promote the entire edge on that basis.
    for name,paired in [('osm_307662550.0',21),('osm_234829112.0:0',8),
                        ('osm_680068777.0',7),('osm_403817508.0:2',34)]:
        e=by_id[name]
        assert e['estimated'] and sum(not r[8] for r in e['rows'])>=paired,name
    print('eastern width resurvey')
    region=survey_region()
    omitted={key.split('.')[0] for key,reason in d['excluded'] if reason.strip()}
    ids={e['id'] for e in roads}
    assert {p['width_source'] for p in east['roads']}=={'estimated','gsi'}
    for mode in ['estimated','gsi']:
        counts=[0]*6
        for path in east['roads']:
            if path['width_source']!=mode:continue
            parts=[e for e in roads if e['id'].startswith(path['id']+'.')]
            if not parts:
                key=path['id']
                trace=sh.LineString(np.asarray(path['pts'])[:,:2])
                if not (trace & region).length:
                    counts[3]+=1
                elif trace.is_ring and key in omitted and key in ('osm_664379243','osm_664567547'):
                    counts[4]+=1
                elif key=='osm_1463673879' and 'road89:2' in ids:
                    counts[5]+=1
                elif key=='osm_890077612' and key in omitted:
                    counts[5]+=1
                else:
                    raise AssertionError(('unaccounted eastern road',key))
            else:
                direct=sum(e.get('measured_sections',sum(not p[8] for p in e['rows'])) for e in parts)
                surveyed=sum(e.get('survey_sections',len(e['rows'])) for e in parts)
                counts[0 if direct==surveyed else 1 if direct else 2]+=1
        print(mode,'all/partial/no pairs/outside/perimeter/merged',counts)

def pavement_index(edges):
    # Plan projection of road_lab/roads.gd. Guide strips in shared plazas
    # and at forks do not add walking surface. Ignore 25 mm seam skirts.
    pieces=[]
    for e in edges:
        if 'paving' in e:
            pieces.append(sh.Polygon(np.asarray(e['paving'])[:,:2]))
        if 'on_paving' in e:continue
        for key in ('junction','apron'):
            if key in e:pieces.append(sh.Polygon(np.asarray(e[key])[:,:2]))
        parts=bands(e)
        start=int(e.get('shared_start',False))
        end=len(parts)-int(e.get('shared_end',False))
        pieces.append(sh.union_all(parts[start:end]))
    return sh.STRtree(pieces)


def pavement_gap(index,line):
    hits=index.query(line,predicate='intersects')
    gaps=sh.get_parts(line-sh.union_all(index.geometries[hits]))
    gaps=[g for g in gaps if g.length>1e-6]
    if not gaps:return '0.00,0.00,,'
    longest=max(gaps,key=lambda g:g.length)
    mid=longest.interpolate(.5,normalized=True)
    return f'{sum(g.length for g in gaps):.2f},{longest.length:.2f},{mid.x:.2f},{mid.y:.2f}'


def survey_region():
    return sh.box(-26,-56,380,340)|sh.box(370,100,930,640)


def edge_gaps(index,lines):
    # Clip each source independently. Noding nearly coincident updates
    # together would split a long omission into many tiny fragments.
    region=survey_region()
    raw=[sh.LineString(t) for t in lines if len(t)>1]
    traces=sh.line_merge(sh.union_all(raw) & region)
    for line in [*sh.get_parts(traces),*sh.get_parts(sh.intersection(raw,region))]:
        if line.length<4:continue
        hits=index.query(line,predicate='dwithin',distance=1.25)
        cover=sh.union_all(index.geometries[hits]).buffer(1.25,quad_segs=10)
        for gap in sh.get_parts(line-cover):
            if gap.length>=4:yield gap


def check_map_edges(data,cache=None):
    """Look for unmodelled spurs, including those with no centreline."""
    from survey import gsi
    sources=[gsi]
    if cache is not None:
        from tiles import squares,tile,more
        required={(int(i)//4,int(j)//4) for x,y in squares(True)
                  for a in (x,x+100) for b in (y,y+100) for i,j in [tile(a,b,18)]}
        for x,y in required:
            path=cache/f'experimental_bvmap_16_{x}_{y}.pbf'
            assert path.is_file() and path.stat().st_size>0,path
        sources.append(more(cache))
        # Recheck the final geometry, including endpoints moved by
        # junction fitting. A direct cut must touch both mapped banks.
        ids={p['id'] for p in east['roads']}
        index=sh.STRtree([sh.LineString(line) for code in ('2201','2221')
                          for line in sources[-1][code] if len(line)>1])
        for e in data['edges']:
            if e['id'].split('.')[0] not in ids and e['id']!='back:stone':continue
            cuts=[r[3:7] for r in e['rows'] if not r[8]]
            if e['id'] in ('osm_123167321.0:3','back:stone'):assert len(cuts)>=19
            if e['id']=='osm_308828080.0:0':
                bend=[r for r in e['rows'] if r[0]>=673 and r[7]]
                assert len(bend)==33 and all(not r[8] for r in bend)
                assert max(r[4] for r in bend)>567.39
            if not cuts:continue
            pts=sh.points(np.array(cuts).reshape(-1,2))
            assert max(sh.distance(pts,index.geometries[index.nearest(pts)]))<=.01,e['id']
        # Include the staggered widening on both sides and the final
        # narrow neck, not just the distance at selected stations.
        trace=next(line for line in sources[-1]['2201'] if [881.571,388.904] in line)
        outline=trace[trace.index([890.646,381.755]):trace.index([891.622,382.747])+1]
        alley=next(e for e in data['edges'] if e['id']=='gsi_rdcl_228.0')
        pavement=sh.union_all(list(bands(alley))[1:])
        assert pavement.symmetric_difference(sh.Polygon(outline)).area<.35
        # At the hairpin, a stair endpoint cannot borrow the edge of
        # the higher service road even where their banks nearly touch.
        for code,counts in [('2221',{'gsi_rdcl_29.0:1':106}),
                            ('2201',{'osm_160609401.0:west':17,'osm_160609401.0:bay':4,
                                     'osm_160609401.0:2':18})]:
            layer=sh.STRtree([sh.LineString(line) for line in sources[-1][code] if len(line)>1])
            for key,count in counts.items():
                edge=next(e for e in data['edges'] if e['id']==key)
                cuts=[r[3:7] for r in edge['rows'] if not r[8]]
                assert len(cuts)>=count and edge['estimated'],key
                pts=sh.points(np.array(cuts).reshape(-1,2))
                assert max(sh.distance(pts,layer.geometries[layer.nearest(pts)]))<=.01,key
        bank=[e for e in data['edges'] if e['id'] in ('osm_403817511.0:1','osm_403817511.0:2')]
        cuts=np.unique([r[3:7] for e in bank for r in e['rows'] if not r[8]],axis=0)
        margins=next(l for l in sources[-1]['2221'] if [581.912,269.606] in l)
        assert len(cuts)==7
        assert max(sh.distance(sh.points(cuts.reshape(-1,2)),sh.LineString(margins)))<.001
        # Both F151 banks belong to one returning 2221 trace. Compare
        # the actual exported endpoints to the unmodified vector tiles.
        lane=next(e for e in data['edges'] if e['id']=='osm_680062782.0')
        ends=np.array([r[3:7] for r in lane['rows'] if not r[8]]).reshape(-1,2)
        trace=next(line for line in sources[-1]['2221'] if [408.041,221.438] in line)
        assert max(sh.distance(sh.points(ends),sh.LineString(trace)))<.001
    # Limits are the bounding boxes and longest individual unmatched
    # line lengths from the reinspection in SURVEY.md. Closed edges
    # may include both banks. They do not measure missing route length.
    reviewed=[
        # N142 h090: this part of the west 2221 edge projects into
        # the planted terrace. Bound only this return, not other spurs.
        ('N142-field',149.40,157.34,150.06,162.41,5.09),
        ('N048',42,222,48,228,8.1),
        # The map edge projects into the bamboo beyond the right rail
        # in N048 h270. See fork58_banks.csv and the offset in SURVEY.
        ('N048-bamboo',46.98,213.40,53.94,218.77,8.77),
        # The higher 2221 line projects beyond the wall at the tree.
        ('N112-lamp',112.05,176.70,118.58,179.50,7.09),
        ('LN036',126,183,140,202,23.3),
        # Two 2221 versions of the same south boundary. At the level of
        # the treads this projects behind the N080 fence (see SURVEY.md).
        ('LN036-house',125.51,176.25,132.05,182.93,9.35),
        ('N098',170,188,174,193,4.8),
        # The old 2221 pair is north of the sheet-metal wall path.
        # N098 h135 has a solid retaining face here, not a third turn.
        ('N098-metal',164.34,177.95,169.96,182.82,7.61),
        ('N098-wall',166.63,181.05,171.06,183.38,4.99),
        # The two parallel 2221 edges are displaced together north
        # of the N095–071 lane (see SURVEY.md and gym_banks.csv).
        ('gym',246.58,184.57,270.72,194.51,26.10),
        # With the white-house registration, the north 2221 boundary
        # projects across the rock under the pole and behind the block
        # wall in N013 h270 and h225. See the pixel pairs in SURVEY.
        ('N013-pole',218.52,263.23,224.23,264.83,5.94),
        ('N012',284.96,269.15,287.70,272.98,4.65),
        # The same fence, pipe and wall are visible from the two ends.
        # Bound the two remaining west-bank offsets independently.
        ('LN112_mirror',316.05,167.53,318.03,172.97,5.77),
        ('LN112_pole',313.33,176.72,314.72,181.01,4.49),
        ('F117',496,241,505,247,17.7),
        ('EPB_0179',507,268,529,279,40.8),
        ('EPB_1047',749,514,759,518,10.8)]
    index=pavement_index(data['edges'])
    seen={}
    pending=set()
    for layer in sources:
        for code in ('2201','2221'):
            assert layer[code],code
            for gap in edge_gaps(index,layer[code]):
                # N114: the south lip below the lamp projects into foliage
                # across the white rail. Match only this mapped polyline.
                if (code=='2221' and sh.box(89.79,164.89,97.99,169.37).covers(gap)
                        and gap.length<=11.91 and all(gap.distance(sh.Point(x,y))<.01
                        for x,y in [(97.98,166),(97.84,168.33),(94.63,167.81),
                                    (91.42,168.39),(90.18,168.99)])):
                    seen['N114']=round(gap.length,2)
                    continue
                # N009 h000/h315: the mapped line lands past the metal
                # panel and below the fence. Keep the traced paving edge.
                if (code=='2221' and sh.box(306.08,272.15,309.95,279.31).covers(gap)
                        and gap.length<=8.14 and all(gap.distance(sh.Point(x,y))<.01
                        for x,y in [(306.085,272.156),(306.53,272.82),(309.943,279.308)])):
                    seen['N009-panel']=round(gap.length,2)
                    continue
                # At DEM height these vertices project onto the tree,
                # wall and hedge beyond the red fence, not the treads.
                if (code=='2221' and sh.box(282.12,269.55,287.402,277.63).covers(gap)
                        and gap.length<=9.67 and all(gap.distance(sh.Point(x,y))<.01
                        for x,y in [(282.122,277.628),(285.57,271.99),(287.399,269.551)])):
                    seen['N012-fence']=round(gap.length,2)
                    continue
                # N148/149: the mapped edge follows the parking court
                # below the white rail. No through road across the drop.
                if (code=='2201' and sh.box(174.05,142.79,176.52,146.74).covers(gap)
                        and gap.length<=5.29):
                    seen['N149-parking']=round(gap.length,2)
                    continue
                # N359 h180: this GSI return falls on the green bin net
                # and the sign behind the curb. See flower_banks.csv.
                if (code=='2201' and sh.box(75.70,17.75,80.89,19.92).covers(gap)
                        and gap.length<=6.20):
                    seen['N359-rail']=round(gap.length,2)
                    continue
                for name,x,y,u,v,limit in reviewed:
                    if code=='2221' and sh.box(x,y,u,v).covers(gap) and gap.length<=limit:
                        seen[name]=max(seen.get(name,0),round(gap.length,2))
                        break
                else:
                    pending.add((code,tuple(round(v,2) for v in gap.bounds),round(gap.length,2)))
    assert not pending,('review GSI edges',sorted(pending))
    print('GSI edge sheets',len(sources),'reviewed gaps (m)',seen)


def ledger(d):
    # Spatial correspondence does not prove access. Keep the residuals reviewable.
    region=survey_region()
    cover=sh.union_all([sh.LineString([r[:2] for r in e['rows']]).buffer(3) for e in d['edges']])
    groups=[('lane_net',net),('road_cl',l2['road_cl']),('side_paths',l2['side_paths']),
            ('base',base['paths']),('east',east['roads'])]
    aliases={'LN003':'stone-ridge','LN006':'stone-ridge','road30':'shade-middle/steps/high','road38':'R38','road39':'R39 / R39:screen',
             'road44':'R44w/e/out','road46':'N312 공통 바닥','osm_1463673879':'road89:2',
             'LN038':'LN066 / osm_403822728','LN084':'osm_403822728',
             'LN080':'osm_307662550 / osm_403816087','LN085':'osm_307662542 / osm_307858878',
             'LN103':'osm_680062782','LN132':'osm_599997426'}
    for key in ('LN001','LN037','LN110','LN123'):aliases[key]='osm_307858878'
    for key in ('LN070','LN077'):aliases[key]='osm_307662550'
    def root(key):
        return key.split(':')[0].split('.')[0].split('-')[0]
    included={root(e['id']) for e in d['edges']}
    why={}
    for k,reason in d['excluded']:
        key=root(k)
        if reason not in why.get(key,''):
            why[key]=(why.get(key,'')+' / '+reason).strip(' /')
    why['gsi_rdcl_92']='서쪽 굽이에서 2221 양쪽 경계로 이동·지도 가운데선의 남쪽 2.52m는 별도 통로 미확인'
    why['osm_599997424']='북쪽 굽이와 경계 끝을 GSI 2201 양쪽 선 안으로 이동·기존 OSM 선의 별도 통로는 미확인'
    why['w599997939']='R39·R38·R44w/e·road42로 연결, N267~N249는 포장 가장자리 안으로 조정'
    why.update({'w599997942':'LN028·LN041·LN108에 대응·지리원 끝선 북쪽 4.1m는 수관 아래 통행 미확인',
                'w958107595':'굴뚝 서쪽 GSI 끝까지 반영·선로 쪽 미확인 연장 제외',
                'w751921468':'B2305 역 실내 corridor 외부 연결 미확인',
                'w958105876':'LN144 굽이까지 반영·서쪽 연장은 B2385 관통으로 제외',
                'w958107647':'N311 주차면 옆 틈으로 이동·B2368 뒤 연장 미확인'})
    for key in ('osm_403817511','osm_403822730'):
        why[key]='EPB_0210 내부 통행 미확인·건물 서쪽 공동 통로와 북쪽 갈림으로 이동'
    why.update({'w600003122':'LN143·N142·LN053 포장과 나란한 옛 선·별도 통로 미확인',
                'w600003131':'LN136과 나란한 옛 선·집 옆 계단으로 통합',
                'w600003126':'LN079 위쪽 북단은 OSM 끝까지 추정 복원·통행 미확인',
                'w307858894':'체육관 뒤 타일과 시멘트 띠를 따라 gym에 통합',
                'w600003116':'남쪽 LN061과 통합·북단 B2250 옆 통행 미확인',
                'w600003128':'N275 난간 뒤 B2250·B2254 사이 연결 미확인',
                'w403807204':'N338 앞 B2403과 겹치는 부분은 별도 통로 미확인'})
    why.update({
        'road33':'N288~N284 양방향 돌담·울타리 발치와 전주 옆 굽이를 따름·옛 중심선이 석축 쪽으로 벗어남',
        'road32':'N276 돌담 발치와 배수로를 따라 남쪽으로 조정·옛 중심선 일부가 철판 담 쪽으로 벗어남',
        'LN112':'N118 돌담과 N109 흰 난간의 실제 연결에 따라 동쪽으로 옮김·서쪽 병행 통로 미확인',
        'w403822728':'N024·025에서 담과 생울타리 사이 LN083 포장으로 통합',
        'osm_403822728':'서쪽은 N024 타일 길 LN083으로 통합·x380에서 동쪽 길로 연결',
        'w307858892':'N182·184·186에서 확인한 한 곳의 건널목으로 통합·동쪽에 나란한 별도 선로 횡단 없음',
        'w307858891':'N025 북쪽 부분은 LN057로 통합·상단 폭은 추정',
        'osm_683812576':'지리원 2221 안쪽 계단을 따라 보정·서쪽 막다른 갈래는 ridge530:spur로 연결',
        'osm_403817510':'지리원 2221의 옆 홈과 2711 계단을 따라 연결·EPB_0149 옆 OSM 직선에 별도 길 미확인',
        'osm_425895873':'F074·071 타일 턱과 담 사이 포장으로 이동·지도 중심선에 별도 길 미확인',
        'osm_308680085':'F130 철문 뒤는 건물과 비탈 사이 높은 대지를 따라 이동·F090 접속과 계단 및 출입 가능 여부 추정',
        'osm_683812140':'서쪽 집 앞 세 갈래와 위쪽 계단을 지리원 2221과 2711에 맞춰 연결·직선 지름길 미확인',
        'osm_683812142':'담 옆 굽이와 지리원 경계로 이동·두 번째 모퉁이와 위쪽 계단 높이는 추정',
        'gsi_rdcl_38':'지도 가운데선이 굽이 안쪽을 가로질러 지리원 2221 두 경계 사이로 연결·단 위치 추정',
        'LN053':'N098 흰 집 옆 계단 join18로 연결·북쪽 원선은 두 계단 사이를 가로질러 제외',
        'LN106':'N022 사거리와 동쪽 저점을 지리원 경계 사이로 연결·원선 별도 통로 미확인',
        'LN145':'N237 하단 난간과 오른쪽 석축을 따라 단별로 굽이 이동·서쪽 별도 계단 미확인',
        'w680493170':'N058·059 모래마당과 판석 갈림으로 통합·북쪽 화단을 통과하는 직선은 제외',
        'w465893695':'N417·423·427 공원 울타리와 지리원 2201을 따라 road52 보도 안으로 옮김',
        'w683812578':'N004 돌담 모서리에서 지리원 2221 사이의 LN098로 돌아 join22에 연결',
        'osm_683812578':'서쪽 w683812578과 겹침·LN098과 join22로 동쪽 연결',
        'w683812577':'LN105·021·117·128·029 지리원 경계 우선·N001 집 앞 포장으로 이동·수관 아래 별도 길 미확인',
        'LN036':'N080·070 계단과 물길 옆 굽이로 이동·기존 중심선의 별도 통로 미확인',
        'osm_307858897':'F012·014의 벽과 비탈 및 북쪽 2221 갈림의 경계를 따름·원선 단독 통로 미확인',
        'osm_308828080':'철길 서쪽 두 건물 사이 지리원 골목 경계에 맞춤',
        'osm_403822729':'건물 모서리를 피해 계단을 옮기고 북쪽 2221 막다른 길은 stone:yard로 연결',
        'osm_599997417':'수목 아래 지리원 2221 계단과 북쪽 2201 산길의 양쪽 선을 따로 대조',
        'osm_307858878':'경계의 LN089 동쪽 굽이를 지리원 양쪽 선에 맞춤'})
    pavement=pavement_index(d['edges'])
    result=['source,id,in_scope_m,outside_3m_m,off_pavement_m,longest_gap_m,gap_x,gap_y,disposition']
    for tag,group in groups:
        for i,r in enumerate(group):
            if len(r['pts'])<2:continue
            l=sh.LineString(np.array(r['pts'])[:,:2])&region
            if l.length==0:continue
            k=r.get('id',('side' if tag=='side_paths' else 'road')+str(i))
            parts=['포함'] if k in included else []
            if k=="osm_1463673888":parts.append("북측 비탈에 놓인 OSM 선을 2201 평탄부와 회차부로 이동·평행 보행로 미확인")
            if k=="osm_234829116":parts.append("남쪽 골목을 OSM보다 동쪽 2221 양 경계와 2711에 맞춰 아래 참에 연결·위 막다른 입구 분리")
            if k=="osm_234829113":parts.append("서쪽 삼거리를 2701과 DEM 평탄부에 맞춤·남쪽 구간은 OSM보다 동쪽 2201 경계 사이로 이동·서쪽 두 갈래 복원")
            if k=="osm_123167464":parts.append("F032·F037 원본의 비탈과 지리원 양쪽 경계로 이동·옛 선 별도 통로 미확인")
            if k=="osm_123167427":parts.append("고가 서쪽 굽이는 GSI 양쪽 경계에 맞춰 북쪽으로 이동")
            if k=="gsi_rdcl_228":parts.append("건물을 가로지르는 원선 대신 GSI 양쪽 경계 사이로 이동·건물 뒤 회차 근거 없음")
            if k=="side28":parts.append("N122·124 철길 옆 평길로 이동·계단 중간 연결 제외")
            if k in aliases:parts.append('통합 '+aliases[k])
            if k in why:parts.append(why[k].replace(',','·'))
            if tag=='side_paths' and not parts and l.within(sh.box(100,60,200,160)):
                parts.append('첫 칸 가상 현관길·통행 근거 없음')
            assert parts,(tag,k)
            if tag=='east' and k in ('osm_890077612','osm_1463673879'):
                hits=pavement.query(l,predicate='intersects')
                assert (l-sh.union_all(pavement.geometries[hits])).length<1e-6,k
            result.append(f"{tag},{r.get('id',i)},{l.length:.2f},{(l-cover).length:.2f},{pavement_gap(pavement,l)},{' / '.join(parts)}")
    return '\n'.join(result)+'\n'

if __name__=='__main__':
    data=read(Path(__file__).with_name('roads.json'))
    import argparse
    parser=argparse.ArgumentParser()
    parser.add_argument('--edge-cache',type=Path,help='include cached GSI tiles for the east extension')
    args=parser.parse_args()
    check(data)
    check_map_edges(data,args.edge_cache)
    Path(__file__).with_name('coverage.csv').write_text(ledger(data))
