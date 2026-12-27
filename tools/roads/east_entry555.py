"""The west footpath meets the lower hillside flight above court568."""
import numpy as np
from east_fork572 import landing
from east_switchback import relocate
from field import section
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'join96' not in by:return
    south,upper=[by[f'osm_683812140.0:{i}'] for i in (0,1)]
    west,link=by['gsi_rdcl_80.0'],by['join96']
    seam,n=link['nodes']
    relocate(g,nodes,n,[555.55,327.642,19.84])

    def put(e,rows):
        source='entry555 / GSI 2221, 2711, DEM1; west margins and treads estimated'
        if e in (south,upper):source+=' / '+e['source'].removeprefix('field: ')
        set_rows(e,rows,source)
        e['keep_sections']=True

    def cut(x,y,u,v,z):
        return section([x,y],[u,v],z)

    # The old 22 cm snap overlapped both neighbouring arms. Place its
    # west end at the transition from the open court to the tree line.
    neck=cut(550.93,326.74,551.66,325.02,19.92)
    relocate(g,nodes,seam,neck[:3])
    put(west,[west['rows'][0],
              cut(532.89,318.93,533.78,316.97,20.23),
              cut(535.02,319.80,535.88,317.96,20.16),
              cut(537.48,320.81,538.20,319.07,20.10),
              cut(539.69,321.76,540.41,320.03,20.07),
              cut(541.78,322.75,542.63,320.93,20.04),
              cut(543.83,323.79,544.74,321.85,20.01),
              cut(546.09,324.81,546.99,322.90,19.99),
              cut(548.53,325.82,549.32,324.05,19.96),neck])
    put(link,[neck,cut(552.42,327.34,553.17,325.61,19.88),
              cut(553.64,327.83,554.35,326.10,19.84),
              cut(554.08,328.03,554.70,326.20,19.84),
              cut(554.30,328.17,554.94,326.23,19.84)])
    # Section centres were drifting to within 18 cm of the west bank.
    # Intersect each bank separately at the observed changes of bearing.
    def bank(y,points):
        ys,xs=zip(*points)
        return [round(float(np.interp(y,ys,xs)),3),y]
    def pair(y,v,z,step=0):
        left=bank(y,[(313.077,559.644),(329.348,554.299),
                     (332.524,552.787),(337.401,549.531)])
        right=bank(v,[(313.338,561.121),(330.464,555.398),
                      (335.591,552.633),(339.853,549.26)])
        r=section(left,right,z,step)
        r[8]=0
        return r
    put(south,south['rows'][:7]+[
        pair(314.08,314.55,19.42),pair(315.38,315.83,19.56),
        pair(317.63,318.06,19.67),pair(320.31,320.74,19.71),
        pair(323.34,323.78,19.72),pair(325.15,325.62,19.75),
        pair(325.49,325.96,19.78)])
    # DEM1 climbs at the entrance, levels out by y=331, then rises
    # more quickly around the bend. Keep the upper flight unchanged.
    put(upper,[pair(329.348,330.06,19.97),
               pair(329.83,330.464,20.13,1),
               pair(330.64,331.18,20.29,1),
               pair(332.524,333.19,20.32),
               pair(333.32,333.99,20.47,1),
               pair(333.99,334.66,20.623,1),
               pair(334.55,335.19,20.782,1),
               pair(335.02,335.591,20.945,1),
               pair(335.52,336.12,21.11,1),
               pair(336.02,336.63,21.27,1),
               pair(336.55,337.07,21.427,1),
               pair(337.06,337.52,21.58,1),
               *upper['rows'][12:]])
    north=pair(328.72,329.16,19.84)
    base=pair(325.86,326.33,19.84)
    landing(nodes,n,[north[3:5],north[5:7],base[5:7],base[3:5],
                     [555.31,326.04],[555.19,326.16],[555.08,326.21],
                     [554.45,328.33],[554.51,328.51]],
            [(upper,0),(south,2),(link,6)])
