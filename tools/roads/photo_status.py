"""Rebuild a per-step ledger. Output on stdout, no dependence on the private cache."""
import csv
import json
from pathlib import Path
import sys


def read(name):
    with Path(__file__).with_name(name+'.csv').open(encoding='utf8') as f:
        return list(csv.DictReader(f))


# These notes identify uncertainty about the lip itself. A candidate
# shadow or a possible extra line below a known lip is a different case.
def primary_status(note):
    if any(text in note for text in ('짧은 윗선 후보','원거리 선 후보','위쪽 흐린 후보',
                                      '문턱 후보','참 이음매 후보','그늘·후보')):
        return '후보'
    if any(text in note for text in ('실제 양끝 가림','끝 가림','양끝 불명','가운데 촬영 이음 가림',
                                      '윗선 일부','끝 일부','끝 추정','실제 끝은 추정',
                                      '끝은 가려','왼쪽 잘림','양끝 일부 손실','가로대 뒤 일부',
                                      '난간 가림','레일과 잎 가림','중앙 파노라마 가림',
                                      '가운데 합성 가림','중간 합성 가림','석축 뒤 가림')):
        return '윗선 일부'
    # An upper trace alone never certifies both ends or a metric dimension.
    return '윗선 관측'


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
            label=primary_status(v['note'])
            yield (*k,label,count,v['view'],' '.join(extra.get(k,[])),v['note'])
        elif k in candidates:
            yield (*k,'후보',0,'',' '.join(candidates[k]),'명암띠·윗선 후보, 단수와 미터값 추정')
        elif k in hidden:
            h=hidden[k]
            yield (*k,'가림',0,'',h['views'],h['reason'])
        else:
            yield (*k,'미기록',0,'','','')


def spans(edges):
    """Chord between successive observed noses in road order, including landings.

    Never span an unmeasured step. For bent landings this is not travel
    distance. The rise between two tops includes any slope on the tread.
    """
    from math import dist
    from audit import nose_rows
    primary={(p['edge'],int(p['row'])):p for p in read('photo_steps')}
    recorded={k for k,i in primary}
    for edge in edges:
        if edge['id'] not in recorded:
            continue
        key=edge['id']
        r=nose_rows(edge)
        def top(i):
            z=r[i,2]
            if z<r[i-1,2]:
                return z+float(primary[key,i]['vertical_fit_m'])
            return z
        steps=[i for i,row in enumerate(r) if row[7]]
        for i,j in zip(steps,steps[1:]):
            if (key,i) not in primary or (key,j) not in primary:
                continue
            lengths=[round(dist(r[i,k:k+2],r[j,k:k+2]),3) for k in (3,5)]
            yield (key,i,j,*lengths,round(abs(top(j)-top(i)),3),j-i-1,
                   primary[key,i]['view'],primary[key,j]['view'])


def evidence(edges):
    """One row per model step. Pixel traces can be missing even when a mesh exists."""
    from audit import nose_rows
    from math import dist
    from collections import defaultdict
    prim={(r['edge'],int(r['row'])):r for r in read('photo_steps')}
    extra=defaultdict(list)
    for name in ('foot_views','corner_views','candidate_steps'):
        for r in read(name):
            extra[r['edge'],int(r['row'])].append(dict(
                view=r['view'],upper=r.get('upper_px',r.get('upper_candidate_px','')),
                lower=r.get('lower_px',''),note=r['note']))
    states={(k,i):(label,v,views,note) for k,i,label,_,v,views,note in ledger(edges)}
    for e in edges:
        key=e['id']
        steps=[i for i,r in enumerate(e['rows']) if r[7]]
        if not steps:continue
        r=nose_rows(e)
        for n,i in enumerate(steps):
            label,v,views,note=states[key,i]
            sample=prim.get((key,i),{})
            upper=sample.get('upper_px','')
            lower=sample.get('lower_px','')
            candidate=label=='후보'
            if candidate:
                # Keep the raw traces but do not credit them as observed lips.
                if sample:
                    extra[key,i].insert(0,dict(view=v,upper=upper,lower=lower,note=note))
                upper=lower=''
            tags=json.dumps(extra[key,i],ensure_ascii=False,separators=(',',':'))
            face=e['riser_m'][i] if 'riser_m' in e else abs(r[i,2]-r[i-1,2])
            width=dist(r[i,3:5],r[i,5:7])
            j=steps[n+1] if n+1<len(steps) else None
            gaps=[round(dist(r[i,k:k+2],r[j,k:k+2]),3) for k in (3,5)] if j else ['','']
            yield (key,i,label,v,upper,lower,views,tags,round(width,3),round(face,3),
                   j or '',*gaps,e.get('step_source',''),note)


if __name__=='__main__':
    with Path(__file__).with_name('roads.json').open(encoding='utf8') as f:
        edges=json.load(f)['edges']
    writer=csv.writer(sys.stdout,lineterminator='\n')
    if sys.argv[1:]==['--evidence']:
        writer.writerow(['edge','row','status','primary_view','upper_px','lower_px',
                         'other_views','other_or_candidate_px_json','model_chord_m','model_face_m',
                         'next_row','model_next_left_chord_m','model_next_right_chord_m',
                         'step_source','note'])
        writer.writerows(evidence(edges))
    elif sys.argv[1:]==['--spans']:
        writer.writerow(['edge','row','next_row','left_chord_fit_m','right_chord_fit_m',
                         'top_difference_fit_m','intermediate_sections','view','next_view'])
        observed={(key,i) for key,i,label,*_ in ledger(edges) if label.startswith('윗선')}
        writer.writerows(v for v in spans(edges)
                         if (v[0],v[1]) in observed and (v[0],v[2]) in observed)
    else:
        writer.writerow(['edge','row','status','primary_toe_px_count','view','other_views','note'])
        writer.writerows(ledger(edges))
