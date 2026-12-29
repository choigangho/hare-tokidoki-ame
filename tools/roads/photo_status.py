"""Rebuild a per-step ledger. Output on stdout, no dependence on the private cache."""
import csv
import json
from pathlib import Path
import sys


def read(name):
    with Path(__file__).with_name(name+'.csv').open(encoding='utf8') as f:
        return list(csv.DictReader(f))


def ledger(edges):
    keys=[(e['id'],i) for e in edges for i,r in enumerate(e['rows']) if r[7]]
    assert len(set(keys))==len(keys)
    primary=read('photo_steps')
    observed={(v['edge'],int(v['row'])):v for v in primary}
    assert len(primary)==len(observed)
    hidden={}
    for h in read('photo_hidden'):
        assert h['reason'] and h['views'] and int(h['first_row'])<=int(h['last_row'])
        for i in range(int(h['first_row']),int(h['last_row'])+1):
            k=h['edge'],i
            assert k not in observed and k not in hidden,k
            hidden[k]=h
    assert set(hidden).union(observed)<=set(keys)
    candidates={}
    for v in read('candidate_steps'):
        k=v['edge'],int(v['row'])
        assert k in keys and k not in hidden and k not in observed
        views=candidates.setdefault(k,[])
        assert v['view'] not in views
        views.append(v['view'])
    extra={}
    for v in read('foot_views'):
        k=v['edge'],int(v['row'])
        assert k in observed,k
        if v['view'] not in extra.setdefault(k,[]):
            extra[k].append(v['view'])
    # These views have local scale only. Do not use them with the
    # through-road cameras or count the same four noses twice.
    corners=read('corner_views')
    assert len(corners)==4
    for i,v in enumerate(corners,2):
        k=v['edge'],int(v['row'])
        assert k==('N271:side',i) and k in observed
        assert v['view']=='N284_h090_p-25' and v['view'] not in extra[k]
        for field,required in [('upper_px',3),('lower_px',0 if i==5 else 2)]:
            points=v[field].split('|') if v[field] else []
            assert len(points)>=required
            for p in points:
                x,y=map(int,p.split())
                assert 0<=x<640 and 0<=y<640
        for key in ('width','face_a','face_b','run_a','run_b'):
            value=v[key+'_local_m']
            if key.startswith('run') and i==5:assert not value
            else:assert float(value)>0
        extra[k].append(v['view'])
    for k in keys:
        if k in observed:
            v=observed[k]
            count=len(v['lower_px'].split('|')) if v['lower_px'] else 0
            label='윗선 일부' if '실제 양끝 가림' in v['note'] else '윗선 관측'
            yield (*k,label,count,v['view'],' '.join(extra.get(k,[])),v['note'])
        elif k in candidates:
            yield (*k,'후보',0,'',' '.join(candidates[k]),'명암띠·윗선 후보, 단수와 미터값 추정')
        elif k in hidden:
            h=hidden[k]
            yield (*k,'가림',0,'',h['views'],h['reason'])
        else:
            yield (*k,'미기록',0,'','','')


if __name__=='__main__':
    with Path(__file__).with_name('roads.json').open(encoding='utf8') as f:
        entries=list(ledger(json.load(f)['edges']))
    writer=csv.writer(sys.stdout,lineterminator='\n')
    writer.writerow(['edge','row','status','primary_toe_px_count','view','other_views','note'])
    writer.writerows(entries)
