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
    extra={}
    for v in read('foot_views'):
        k=v['edge'],int(v['row'])
        assert k in observed,k
        extra.setdefault(k,[]).append(v['view'])
    for k in keys:
        if k in observed:
            v=observed[k]
            count=len(v['lower_px'].split('|')) if v['lower_px'] else 0
            label='윗선 일부' if '실제 양끝 가림' in v['note'] else '윗선 관측'
            yield (*k,label,count,v['view'],' '.join(extra.get(k,[])),v['note'])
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
