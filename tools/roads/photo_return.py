"""N288 to the pole. Keep the native rows, including failed correspondences."""
import csv
from pathlib import Path

import numpy as np


def banks(by):
    def strip(key,start):
        e=by[key]
        t=np.array(e['bank_cuts'])[start:]
        assert t.shape[1]==1 and np.all((t>0)&(t<1))
        r=np.array(e['rows'][start:start+len(t)])
        a=np.c_[r[:,3:5],r[:,2]]
        b=np.c_[r[:,5:7],r[:,2]]
        return np.stack([a,a+t*(b-a),b])
    # Wall, joint and opposite foot, in increasing east order even
    # when looking back. Do not treat the apron as a measured bank.
    a=strip('garden:lane',1)
    b=strip('R33w',0)
    assert np.allclose(a[:,-1],b[:,0])
    return np.concatenate((a,b[:,1:]),axis=1)


def errors(paths,pose,samples,project):
    # Intersect each projected polyline separately with the image row.
    # The three intersections do not generally form a normal section.
    yaw=np.radians(pose[3])
    forward=np.array([np.sin(yaw),np.cos(yaw)])
    result=np.full((len(samples),len(paths)),np.nan)
    for side,curve in enumerate(paths):
        keep=(curve[:,:2]-pose[:2])@forward>.15
        if keep.sum()<2:continue
        u,v=project(curve[keep],pose[:3],pose[3],pose[4],roll=pose[5]).T
        y=samples[:,0,None]
        visible=((y-v[:-1])*(y-v[1:])<=0)&(np.abs(np.diff(v))>1e-8)
        ratio=np.divide(y-v[:-1],np.diff(v),out=np.zeros_like(visible,float),where=visible)
        dx=u[:-1]+np.diff(u)*ratio-samples[:,side+1,None]
        unique=visible.sum(axis=1)==1
        result[unique,side]=(visible*dx).sum(axis=1)[unique]
    return result


def check(by,project):
    def read(file):
        with Path(__file__).with_name(file).open(encoding='utf8') as stream:
            return list(csv.DictReader(stream))
    cameras=read('return_poses.csv')
    rows=read('return_rows.csv')
    paths=banks(by)
    names={o['view'] for o in cameras}
    assert len(names)==len(cameras) and names=={r['view'] for r in rows}
    assert len({(r['view'],r['y_px']) for r in rows})==len(rows)
    accepted=[]
    doubtful=outside=0
    for item in cameras:
        subset=[r for r in rows if r['view']==item['view']]
        pose=np.array([float(item[k]) for k in ('x','y','z','bearing','pitch','roll')])
        points=np.array([[int(r[k+'_px']) for k in ('y','stone','joint','outer')] for r in subset])
        assert np.all((points>=0)&(points<640))
        delta=errors(paths,pose,points,project)
        for r,dist in zip(subset,delta):
            for i,k in enumerate(('stone','joint','outer')):
                note=r[k+'_note']
                if note:
                    if note=='범위 밖':outside+=1
                    else:doubtful+=1
                    continue
                assert abs(dist[i])<21,(item['view'],r['y_px'],k,dist[i])
                accepted.append(abs(dist[i]))
    assert len(accepted)>=470 and np.median(accepted)<6
    print('return views, samples, supported, disputed, outside, median px',
          len(names),len(rows),len(accepted),doubtful,outside,round(float(np.median(accepted)),2))
