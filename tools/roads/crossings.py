"""Level junctions traced along the four approach boundaries, in metres."""
import numpy as np
from field import section


def crossings(g):
    by_id={e['id']:e for e in g.edges}

    def paved(name,center,ring,arms,internal):
        # All four approaches leave the same node. Their first sections
        # describe walk paths only; the common surface is triangulated once.
        x,y,z=center
        node=g.nodes[x,y][0]
        g.nodes[x,y]=[node,z]
        # Find snaps by their source so more survey lines may be added
        # without relying on the generated join numbers.
        sources={'snap:'+k.split(':')[0] for k,*_ in arms}
        for edge in g.edges:
            if edge['source'] in sources:
                if max(np.linalg.norm(np.array(row[:2])-center[:2]) for row in edge['rows'])<7:
                    internal.add(edge['id'])
        for i,(key,reverse,side,cut) in enumerate(arms):
            e=by_id[key]
            assert not e['steps'] and not e['layer']
            if reverse:
                e['rows'].reverse()
                e['nodes'].reverse()
                for r in e['rows']:
                    r[3:7]=r[5:7]+r[3:5]
            a,b=np.array([ring[side],ring[(side+1)%len(ring)]])
            mid=(a+b)*.5
            axis=(b-a)/np.linalg.norm(b-a)
            proj=np.array([-axis[1],axis[0]])
            assert (mid-center[:2])@proj>0
            tail=next(j for j,r in enumerate(e['rows']) if (r[:2]-mid)@proj>cut)
            # Width inside the intersection is given by ring, not by the
            # two guide points used for routing to the shared center.
            rows=[section(center[:2]-axis*.25,center[:2]+axis*.25,z),
                  section(a,b,z)]
            rows.extend(e['rows'][tail:])
            if key=='w123167252-1':
                # Westbound F345 shows a continuous road. Use the northern
                # GSI line, and reflect across OSM where the south is absent.
                # Ease from the intersection width over the first 12 m.
                normal=np.array([-.34672,1.])
                normal/=np.linalg.norm(normal)
                for row in rows[2:]:
                    point=np.array(row[:2])
                    dy=15.41/43
                    half=(-40.97+dy*(point[0]-169.38)-point[1])/(normal[1]-dy*normal[0])
                    blend=max(0,1-np.linalg.norm(point-mid)/12)
                    left=point-normal*half
                    right=point+normal*half
                    left[1]+=blend*(-49.79+(left[0]-172.98)*.365-left[1])
                    row[3:7]=np.round([*left,*right],3).tolist()
                    row[8]=1
            if key=='road63:1':
                # The GSI edge grazes B2452. Ease away from that corner,
                # rather than pinching the entire entrance when trimming.
                for row in rows[2:]:
                    x0=row[3]
                    if x0>180:break
                    row[4]=round(-38.70+(x0-175.03)*.364-.32*max(0,1-abs(x0-176.51)/3.48),3)
                    row[8]=1
            e.update(nodes=[node,e['nodes'][1]],rows=rows,shared_start=True,
                     estimated=True,source='field: '+name+' / GSI 2201 / estimated tie-in',
                     mouth=side)
            if name=='F345/355':e['kind']='찻길'
            if i==0:
                e['junction']=ring
                e['open_sides']=[arm[2] for arm in arms]
        for key in sorted(internal):
            if not key.startswith('join'):
                g.omit.append([key.split(':')[0],key+' 교차로 내부를 '+name+' 공통 바닥에 통합'])
        g.edges=[e for e in g.edges if e['id'] not in internal]

    # F345/355: the SW corner has no matched GSI return. Continue the
    # southern edge from the east, estimating the width of the south street.
    paved('F345/355',(174.23,-44.48,2.622),
          [(169.38,-40.97),(175.03,-38.70),(178.21,-47.88),(172.98,-49.79)],
          [('road55:0',True,0,2.),('road63:1',False,1,2.),
           ('w123167304-0',False,2,1.5),('w123167252-1',True,3,4.)],
          {'road55:1','road63:0'})
    # N363: narrow northern passage, oblique shop entrance and a broad
    # bicycle-lot frontage. Keep the southern chamfer from the 2201 trace.
    paved('N363/375',(-10.92,21.4,2.771),
          [(-15.50,23.44),(-16.46,27.98),(-11.21,25.57),(-9.61,25.84),
           (-7.19,25.76),(-7.26,17.02),(-10.38,16.99),(-14.80,15.23),(-17.08,21.10)],
          [('road3:1',False,0,2.8),('w600003126-0',False,2,1.8),
           ('road35:0',True,4,1.),('road4',True,7,2.)],
          {'road3:0','road8','road35:1'})
