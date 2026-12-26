"""Verify source coverage and cross-level separation independently of gameplay."""
from pathlib import Path
import json
import numpy as np
import networkx as nx
import shapely as sh
from survey import base,l2,east,net,read
from inspect_roads import audit

def check(d):
    roads=d['edges']
    assert not audit(d)
    assert len(set(e['id'] for e in roads))==len(roads)
    graph=nx.Graph()
    grid=np.array(d['ground']['cm'])/100
    lines=[]
    for e in roads:
        graph.add_edge(*e['nodes'])
        r=np.array(e['rows'])
        assert int(r[1:,7].sum())==e['steps'],e['id']
        assert np.all(abs(np.diff(r[:,2])[r[1:,7]==1])<=.30001),e['id']
        # Even the highest of the surrounding grid vertices must be below
        # the walking surface. Do not compare to terrain cutouts as DEM truth.
        x,y=((r[:,:2]-d['ground']['origin'])/d['ground']['spacing']).astype(int).T
        x=x.clip(0,grid.shape[1]-2)
        y=y.clip(0,grid.shape[0]-2)
        for i in [0,1]:
            for j in [0,1]:
                assert (grid[y+i,x+j]<r[:,2]).all(),e['id']
        lines.append(sh.LineString(r[:,:2]))
    assert nx.is_connected(graph) and graph.number_of_nodes()==len(d['nodes'])
    index=sh.STRtree(lines)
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
    print('eastern width resurvey')
    for mode in ['estimated','gsi']:
        counts=[0,0,0,0]
        for path in east['roads']:
            if path['width_source']!=mode:continue
            rows=[p for e in roads if e['id'].startswith(path['id']+'.') for p in e['rows']]
            if not rows:
                counts[3]+=1
            else:
                direct=sum(not p[8] for p in rows)
                counts[0 if direct==len(rows) else 1 if direct else 2]+=1
        print(mode,'all/partial/no pairs/not represented',counts)

def ledger(d):
    # Spatial correspondence does not prove access. Keep the residuals reviewable.
    region=sh.box(-26,-56,380,340)|sh.box(370,100,930,640)
    cover=sh.union_all([sh.LineString([r[:2] for r in e['rows']]).buffer(3) for e in d['edges']])
    groups=[('lane_net',net),('road_cl',l2['road_cl']),('side_paths',l2['side_paths']),
            ('base',base['paths']),('east',east['roads'])]
    result=['source,id,in_scope_m,outside_3m_m']
    for tag,group in groups:
        for i,r in enumerate(group):
            if len(r['pts'])<2:continue
            l=sh.LineString(np.array(r['pts'])[:,:2])&region
            if l.length==0:continue
            result.append(f"{tag},{r.get('id',i)},{l.length:.2f},{(l-cover).length:.2f}")
    return '\n'.join(result)+'\n'

if __name__=='__main__':
    data=read(Path(__file__).with_name('roads.json'))
    check(data)
    Path(__file__).with_name('coverage.csv').write_text(ledger(data))
