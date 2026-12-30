"""Station square, lower bus bays and y=-56 survey cut. Units in metres."""
import numpy as np
from field import section


def bays(by,nodes):
    # Independently traced back (chain / fence) and street face. Ordinates
    # increase southwards. Vertical image pairs in bus439_relief.csv.
    rear=[(27.695,112.007),(29.34,110.48),(30.98,108.97),(32.42,107.35),
          (33.71,106.36),(35.73,105.02),(37.86,103.68),(39.10,103.04),
          (40.34,102.38),(41.75,101.61),(43.6,100.57),(45.14,99.62)]
    front=[(27,121.06),(29.12,117.76),(30.57,115.86),(31.67,115.01),
           (33,113.72),
           (34.72,112.15),(36.69,110.50),(38.22,109.39),(39.47,108.47),
           (40.59,107.71),(41.90,106.92),(43.32,106.08),(45.02,104.99),
           (46.86,103.92),(47.90,103.23),(49.32,102.4),(50.37,101.79)]
    main,exit_lane=by['road52:0'],by['road52:1']
    bus,walk=by['w558519991-0'],by['park:exit']
    path=bus['rows'][:12]
    rims=[]
    def interp(data,y):
        return np.interp(y,*np.asarray(data).T)
    for edge in (main,exit_lane):
        levels=[]
        sides=[]
        cuts=edge.get('bank_cuts',[None]*len(edge['rows']))
        for i,row in enumerate(edge['rows']):
            z=row[2]
            y=-row[6]
            if y<25.585:
                levels.append(None if cuts[i] is None else [z])
                sides.append([z,z])
                continue
            if y>=27.695:
                row[5]=round(interp(rear,y),3)
            row[8]=1
            a,b=np.array(row[3:7]).reshape(2,2)
            # Intersect each oblique cut with the kerb, keeping both ribs
            # on the same triangle strip even as the road swings west.
            lo,hi=.50,1.
            for _ in range(32):
                f=(lo+hi)/2
                x,v=a+f*(b-a)
                if x>interp(front,-v):lo=f
                else:hi=f
            rise=interp([(29.55,0),(31.1,.162),(35,.182),(37.5,.174),
                         (40,.173),(42,.16),(46,.148),(49,.145)],-v)
            high=round(z+rise,4)
            if y==25.585:high=z
            width=np.linalg.norm(a-b)
            drain=interp([(31,.32),(36,.37),(39,.46),(42,.485),
                          (47.8,.39),(49,.41)],-v)
            cuts[i]=[round(f-drain/width,8),round(f,8),round(f+.032/width,8)]
            sides.append([z,high])
            levels.append([z,z,high])
            if edge is exit_lane and i==0:continue
            kerb=a+cuts[i][-1]*(b-a)
            if y>=40.33:rims.append(row[5:7])
            # Keep the guide clear of the loading-bay columns. The full
            # usable floor, including the space next to it, is on road52.
            mid=kerb*.46+b*.54
            n=(kerb-b)*interp([(27.695,.116),(30,.18),(32,.24),(34,.20),
                             (37,.26),(40,.20),(43,.24),(45.137,.46)],y)
            if y>=25.95:path.append(section(mid+n,mid-n,high))
        edge.update(side_heights=sides,bank_levels=levels,bank_cuts=cuts,
                    bank_shades=[.50,.64,.37,.64],flush_end=True)
        edge['source']+=' / N439 N451 N459 bays 7-8, estimated grade and corner'
    # Match the end of the street strip at full precision. The road
    # centre leaves the survey before the sidewalk has reached y=-56.
    gutter=a+cuts[-1][0]*(b-a)
    foot=a+cuts[-1][1]*(b-a)
    path[-1]=[*np.round((kerb+b)/2,7),high,*kerb,*b,0,1]
    bus['rows']=path
    bus['source']+=' / N439 N459 behind the kerb, rail clearance estimated'
    # Do not interpolate across the end of the block. Left and right
    # samples fan out as the lower bus walk turns toward the chain.
    profile=[(102.91,-48.55,99.03,-46.13,3.025),
             (102.42,-49.36,98.39,-47.25,3.024),
             (101.84,-50.37,97.85,-48.28,3.028),
             (101.24,-51.47,97.22,-49.55,3.032),
             (100.94,-52.12,96.74,-50.66,3.037),
             (100.57,-52.98,96.33,-51.64,3.043),
             (100.36,-53.71,96.02,-52.64,3.046),
             (100.22,-54.31,95.79,-53.55,3.048),
             (100.06,-54.88,95.64,-54.41,3.050),
             (99.95,-55.47,95.52,-55.23,3.052),
             (99.86,-56,95.44,-56,3.055)]
    lower=[path[-1]]+[section((x,y),(s,t),h) for x,y,s,t,h in profile]
    walk.update(rows=lower,flush_start=True,source='field: N459 N463 N468 chain to drain, height and southern limit estimated')
    for i in (0,-1):nodes[walk['nodes'][i]]=lower[i][:3]
    # Complete the clipped triangular carriageway. One face per actual
    # cross-section, no duplicated upper walk at the join.
    tip=a+(b-a)*((-56-a[1])/(b[1]-a[1]))
    tip=[*tip,z]
    toe=[[*foot,z]]+[[r[3]+.035,r[4],z] for r in lower[1:]]
    top=[r[3:5]+[r[2]] for r in lower]
    drain=[[*gutter,z]]
    for v in toe[1:]:
        offset=interp([(48,.45),(50,.42),(52,.50),(54,.47),(56,.445)],-v[1])
        drain.append([v[0]+offset,v[1],z])
    panels=[]
    for i in range(len(top)-1):
        panels.append([.50,[tip,drain[i],drain[i+1]]])
        panels.append([.64,[drain[i],toe[i],toe[i+1],drain[i+1]]])
        panels.append([.37,[toe[i],top[i],top[i+1],toe[i+1]]])
    exit_lane.update(paving=[tip,drain[0],toe[0],*top,toe[-1],drain[-1]],
                     paving_panels=panels,flush_start=True,
                     paving_sides=[len(top)+i for i in (2,3,4)])
    return rims+[r[5:7] for r in lower[1:]]

def plaza(edges,nodes,lip):
    by={e['id']:e for e in edges}
    back=bays(by,nodes)
    # No gate through this edge. The lower path stays below the plaza
    # at both stops, with the first bollard opening south of the clip.
    heights=[(40.336,3.969),(42.146,3.92),(44.56,3.835),(46.57,3.735),
             (47.39,3.665),(49.79,3.545),(51.28,3.478),(53.52,3.395),
             (55.39,3.345),(56,3.316)]
    ring=[lip[5:7]+[lip[2]],lip[3:5]+[lip[2]],[95.86,-38.77,3.937]]
    ring+=[[x,y,round(np.interp(-y,*np.asarray(heights).T),4)] for x,y in back]
    ring+=[[90,-56,3.525],[78,-56,3.725],[71.96,-56,3.855]]
    hub=[88,-50.49,3.731]
    def level(x,y):
        for a,b in zip(ring,ring[1:]+ring[:1]):
            t=np.array([hub,a,b])
            weights=np.linalg.solve(np.c_[t[:,:2],np.ones(3)].T,[x,y,1])
            if min(weights)>=-1e-6:return round(weights@t[:,2],3)
        raise ValueError((x,y))
    turns=[(69.46,-54.11),(69.98,-54.75),(70.68,-55.16),
           (71.48,-55.33),(72.32,-55.33),(73.5,-55.19),(75.37,-54.82),
           (77,-54.32),(81,-53.06),(84.25,-52.37),(86.5,-52.25),
           (88.5,-52.47),(90.6,-53.07),(92.1,-53.8),(93.1,-54.55),
           (93.65,-55.28),(93.9,-55.84)]
    route=np.array([lip[:3]]+[[x,y,level(x,y)] for x,y in turns])
    v=np.gradient(route[:,:2],axis=0)
    n=v[:,::-1]*[-1,1]*.42/np.linalg.norm(v,axis=1)[:,None]
    normal=np.subtract(lip[3:5],lip[5:7])
    n[1]=normal*.42/np.linalg.norm(normal)
    n[-1]=[.42,0]
    rows=[section(p[:2]+a,p[:2]-a,p[2]) for p,a in zip(route,n)]
    rows[0]=lip
    gate=by['station-s']['nodes'][1]
    nodes.append(rows[-1][:3])
    edges.append(dict(id='station:plaza',kind='골목',layer=0,steps=0,estimated=True,
                      source='field: N443 F417 opening, N439 N459 N463 plaza edge / interior path and slope estimated',
                      nodes=[gate,len(nodes)-1],rows=rows,on_paving='station:plaza',
                      paving=ring,paving_center=hub,paving_sides=list(range(1,len(ring)))))
