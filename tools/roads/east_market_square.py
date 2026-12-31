"""The staggered side streets and open forecourt along the eastern arcade."""
import numpy as np
from field import section
from west_turn import set_rows
from east_switchback import relocate


def fit(g,nodes,houses):
    by={e['id']:e for e in g.edges}
    if 'osm_465927337.0:6' not in by:return
    avenue=[by[f'osm_465927337.0:{i}'] for i in range(2,7)]
    west,link,hall,front,bank=avenue
    south,north,back,park,ramp,rail,east=[by['osm_'+k] for k in
        ('123166385.0','1463673881.0','664567546.0','663081894.0:0',
         '663081894.0:1','465927338.0:0','123167195.0:4')]
    # Local longitudinal and transverse metres. The centreline turns
    # north eastwards, so the two facade lines change independently.
    u=np.array([1.,.45])
    u/=np.linalg.norm(u)
    def xy(p):
        return np.round([407.81,130.06]+p[0]*u+p[1]*u[::-1]*[-1,1],3).tolist()
    def cut(a,b,z,paired=False):
        row=section(xy(a),xy(b),z)
        if paired:row[8]=0
        return row
    def fit_arm(e,rows,src):
        set_rows(e,rows,'east arcade / '+src+' / DEM1, clear margins estimated')
        e['keep_sections']=True
        e.pop('fan_adjusted',None)
    def fork(ring,arms):
        owner=arms[0][0]
        n=owner['nodes'][0]
        owner.update(junction=list(map(xy,ring)),open_sides=[k for e,k in arms])
        for e,k in arms:
            i=e['nodes'].index(n)
            a,b=np.array(owner['junction'][k]),np.array(owner['junction'][(k+1)%len(ring)])
            if i:a,b=b,a
            p=np.array(nodes[n][:2])
            z=nodes[n][2]
            v=.32*(a-b)/np.linalg.norm(a-b)
            guide=section(p+v,p-v,z)
            lip=section(a,b,z)
            if i:e.update(shared_end=True,end_mouth=k,rows=e['rows']+[lip,guide])
            else:e.update(shared_start=True,mouth=k,rows=[guide,lip]+e['rows'])

    # F209 shows the southern opening opposite a shop wall. Do not
    # align it to the narrow passage on the opposite side.
    src='F209 F214 F205 / 2201 2221'
    fit_arm(west,west['rows'][:5],src)
    fit_arm(south,south['rows'][:81],src)
    fit_arm(link,[cut((3.34,4.18),(3.34,-3.68),3.983)],src)
    fit_arm(north,north['rows'][:42],src)
    fit_arm(hall,[cut((12.7,4.54),(12.71,-3.68),4.0),
                  cut((16.2,4.58),(16.45,-3.83),4.04),
                  cut((25.01,4.65),(25.16,-3.98),4.16),
                  cut((32.29,4.46),(32.40,-3.96),4.20),
                  cut((36.5,4.68),(36.49,-4.02),4.19)],'F205 F202 F198')
    fork([(2.50,4.11),(2.5,-3.68),(1.71,-3.91),(-1.49,-3.85),
          (-2.52,-4.10),(-2.65,3.99)],[(link,0),(south,2),(west,4)])
    fork([(7.20,4.39),(7.25,-3.65),(4.18,-3.68),(4.17,4.13),
          (4.87,4.22),(6.08,4.23)],[(hall,0),(link,2),(north,4)])

    # The OSM return runs between the two roofs, west of the square.
    # Leave the open stone-paved area separate from the narrow return.
    relocate(g,nodes,front['nodes'][0],xy((40.55,0))+[4.17])
    src='F198 F192 F195 F201 F204 / aerial'
    fit_arm(front,[cut((47.26,4.87),(47.55,-3.51),4.204),
                   cut((53.45,5.12),(54.40,-3.22),4.25),
                   cut((60.62,5.29),(60.87,-2.89),4.30),
                   cut((65.32,5.67),(65.71,-2.55),4.36)],src)
    fit_arm(back,[cut((63.67,-20.68),(63.75,-17.85),4.04),
                  cut((54.64,-20.11),(54.55,-17.32),4.05),
                  cut((46.24,-19.93),(46.28,-17.85),4.05),
                  cut((43.01,-19.95),(43.28,-17.96),4.06),
                  cut((40.33,-19.70),(41.79,-17.81),4.055),
                  cut((40.23,-17.74),(41.37,-17.24),4.04),
                  cut((40.17,-12.82),(41.22,-12.81),4.02),
                  cut((40.09,-7.1),(41.08,-7.10),4.04),
                  cut((39.92,-6.21),(41.07,-6.21),4.06),
                  cut((39.28,-5.03),(41.03,-5.01),4.10)],src)
    fork([(42.9,4.79),(42.99,-3.88),(41.01,-4.14),(38.98,-4.14),
          (38.41,-4.04),(38.4,4.69)],[(front,0),(back,2),(hall,4)])
    bank['nodes'].reverse()
    fit_arm(bank,[cut((83.02,-1.25),(82.51,6.60),4.154),
                  cut((77.22,-2.15),(76.82,6.27),4.30)],'F190 F188')
    fit_arm(park,[cut((72.65,-6.38),(69.34,-6.49),4.23),
                  cut((73.13,-12.53),(69.19,-12.50),4.145),
                  cut((73.58,-16.32),(69.00,-16.34),4.094)],src)
    fit_arm(ramp,ramp['rows'][5:],src)
    fork([(72.19,-2.70),(68.91,-2.32),(68.55,5.82),
          (74.32,6.07),(74.53,-2.75)],[(park,0),(front,1),(bank,3)])
    fork([(72.68,-20.88),(70.03,-20.93),(68.68,-20.81),(68.61,-18.16),
          (68.87,-17.99),(73.84,-17.95),(73.92,-19.10),(72.85,-19.64)],
         [(ramp,0),(back,2),(park,4)])

    # 2201 on both banks of the lane towards the railway.
    fit_arm(rail,rail['rows'][:4]+[
        cut((90.72,16.2),(85.25,16.11),4.67,True),
        cut((90.89,11.55),(85.49,11.50),4.45,True)],'2201 / rail approach')
    fit_arm(east,east['rows'][:18]+[cut((100.71,.83),(99.76,7.86),4.12),
            cut((95.56,.05),(94.90,7.37),4.10)],'F188 east')
    fork([(85.05,-1.23),(84.29,6.84),(85.70,7.15),(91.03,7.63),
          (92.47,7.41),(93.04,-.33)],[(bank,0),(rail,2),(east,4)])

    # F192/F195 see the same open plaza from the arcade and its far
    # corner. Attach the apron to the actual section ends on three sides.
    def at(row,j):return row[j:j+2]+[row[2]]
    park['paving']=([at(r,5) for r in front['rows'][3:-1]]+
                    [at(r,5) for r in park['rows'][2:-1]]+
                    [at(r,5) for r in back['rows'][1:4]])
    park.update(separate_plaza_cut=True,paving_center=xy((61.54,-10.1))+[4.10])

    # The roof in the aerial mosaic is inconsistent with both 2025
    # views across the west side. Retain the raw feature in the input,
    # only omit its test block. This seam follows the old roof outline.
    houses.remove(next(b for b in houses if b[0]=='EPB_0997'))
    front['paving']=([at(r,5) for r in front['rows'][1:4]]+
                     [at(r,5) for r in back['rows'][3:-1]])
    front.update(separate_plaza_cut=True,paving_center=xy((47.34,-11.21))+[4.06])
    # F209 north and F214 looking back: the shop masks the back lane.
    # Only the frontage is visible, its rear depth is not surveyed.
    houses.append(['F209-estimate',4.08,[xy(p) for p in [
        (-8.78,4.55),(4.58,4.48),(4.73,11.28),(-8.71,11.48),(-8.78,4.55)]],None])

    # OSM 664567547 is a closed area, not a second path along its rim.
    # Follow the southern return to the lip above the steep DEM break.
    def level(p,z):return xy(p)+[z]
    back['paving']=([at(r,3) for r in reversed(back['rows'][1:7])]+
                    [at(r,5) for r in ramp['rows'][1:13]]+
                    [level((53.43,-26.35),3.87),level((53.36,-23.20),3.96),
                     level((41.32,-23.44),3.94),level((40.34,-22.85),3.97)])
    back.update(paving_center=level((61.6,-22.15),3.98),
                paving_sides=list(range(len(back['paving'])-5,len(back['paving']))))
