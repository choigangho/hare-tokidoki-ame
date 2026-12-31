"""Staggered mouths below the ridge. Only the main stone stair is tagged."""
import numpy as np
from east_fork572 import landing
from east_ridge530 import flight
from east_switchback import relocate
from field import section
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_680068777.0' not in by:return
    low,link,high=[by[f'osm_123167254.0:{i}'] for i in (3,4,5)]
    side=by['osm_680068776.0']
    west=by['osm_403817510.0:1']
    short=by['osm_680068777.0']
    a,b=link['nodes']
    c=short['nodes'][0]
    relocate(g,nodes,a,[565.82,443.21,40.14])
    relocate(g,nodes,b,[565.44,446.34,40.79])
    relocate(g,nodes,c,[561.21,440.225,41.27])

    def put(e,rows):
        set_rows(e,rows,'offset566 / GSI 2221 + 2711, DEM1, stagger and steps estimated / '+e['source'])
        e['keep_sections']=True

    def cut(x,y,u,v,z,step=0):
        return section([x,y],[u,v],z,step)

    def pair(x,y,u,v,z):
        r=cut(x,y,u,v,z)
        r[8]=0
        return r

    # Two lips with a level turning space at each approach.
    put(link,[cut(563.16,444.15,567.48,444.36,40.14),
              cut(563.30,444.44,567.35,444.62,40.30,1),
              cut(563.46,444.76,567.20,444.91,40.46,1),
              cut(563.61,445.06,567.06,445.21,40.62,1),
              cut(563.53,445.41,567.00,445.52,40.79,1),
              cut(563.40,445.58,566.98,445.67,40.79)])
    put(low,low['rows'][:-10]+[cut(566.68,438.98,569.74,440.91,38.889,1)]+flight([
        (566.61,439.08,569.68,441.02,38.889),
        (566.02,439.95,569.13,441.87,39.38),
        (565.29,441.03,568.33,443.09,40.14)],[0,3,8])+
        [cut(565.20,441.16,568.22,443.25,40.14)])

    # 2221 has a small square recess on the uphill side. Its outer
    # two DEM cells include the bank. Keep the return on the landing.
    assert west['rows'][6][:2]==[541.165,414.77]
    approach=west['rows'][:7]+[
        pair(541.12,416.87,542.86,416.42,44.47),
        pair(542.041,419.073,543.866,418.552,44.48),
        pair(542.648,420.062,544.361,419.602,44.48),
        pair(543.80,421.746,545.344,421.685,44.49),
        pair(546.536,425.747,548.02,425.272,44.53)]
    west.update(paving=[[542.041,419.073,44.48],[541.298,419.434,44.58],
                        [541.904,420.422,44.58],[542.648,420.062,44.48]],
                paving_sides=[0,1,2])
    # Stay between the two measured banks along the nine descending
    # lips. The outer corner turns before the little inset on the left.
    start=np.array(approach[-1][3:7])
    delta=np.array([553.234,433.917,555.596,432.10])-start
    for t,z in [(.28,44.476),(.35,44.326),(.43,44.168),(.50,44.005),
                (.57,43.842),(.64,43.678),(.71,43.515),(.78,43.354),
                (.85,43.195),(.93,43.04)]:
        approach.append(cut(*(start+t*delta),z,int(t>.28)))
    approach.extend([
        pair(552.993,433.623,555.596,432.10,43.04),
        pair(553.234,433.917,555.68,432.88,43.04),
        pair(552.862,434.159,555.75,433.53,43.04),
        pair(553.733,435.072,555.821,434.189,42.93),
        pair(556.77,438.25,558.69,436.38,42.70)])
    from crossings import sightline
    sightline(approach[-7:])
    put(west,approach+flight([
            (556.77,438.25,558.69,436.38,42.70),
            (558.04,439.39,559.99,437.37,42.11),
            (560.26,441.39,562.16,439.06,41.27)],[0,4,9])+
        [cut(560.26,441.39,562.16,439.06,41.27)])
    put(short,[west['rows'][-1].copy()]+flight([
        (560.26,441.39,562.16,439.06,41.27),
        (561.65,442.63,563.51,440.05,40.78),
        (562.70,443.57,564.79,441.03,40.14)],[0,3,7])+
        [cut(562.85,443.70,564.95,441.15,40.14)])

    # The lower two metres of the ridge widened west of the side entrance.
    put(high,[cut(562.61,446.56,565.66,449.10,40.79)]+flight([
        (562.46,446.75,565.56,449.23,40.79),
        (561.32,448.16,564.06,451.20,41.43),
        (559.36,450.57,562.24,453.58,42.60),
        (558.17,452.04,560.98,455.27,43.157)],[0,4,11,15])+high['rows'][18:])

    # DEM rises by several metres within a single cell beside the bank.
    # Use the low side of the passage through the crest, not the plateau.
    put(side,[cut(567.47,447.59,567.46,445.98,40.79)]+flight([
        (567.76,447.78,567.69,446.05,40.79),
        (568.78,448.44,569.25,446.75,41.15),
        (571.31,450.08,572.12,448.63,41.66),
        (573.91,451.76,574.72,450.33,42.31)],[0,2,5,9])+
        [cut(574.68,452.26,575.50,450.84,42.34),
         cut(576.24,453.27,576.82,451.38,42.25),
         pair(577.44,454.05,577.96,451.84,42.23),
         cut(580.14,453.48,580.18,451.87,42.39,1)]+flight([
             (580.14,453.48,580.18,451.87,42.39),
             (582.62,452.96,582.65,451.32,42.89),
             (585.52,452.34,585.49,450.69,43.05)],[0,3,4])+
        [pair(587.45,451.94,587.52,450.54,43.08),
         pair(589.64,452.15,589.81,450.25,43.13),
         pair(591.64,452.35,591.91,450.39,43.09),
         cut(592.67,452.93,593.17,450.91,43.22,1),
         cut(593.56,453.43,593.75,451.15,43.38,1),
         cut(594.09,453.73,594.96,452.30,43.36),
         cut(595.30,454.96,596.27,453.53,43.31)]+flight([
             (595.30,454.96,596.27,453.53,43.31),
             (597.12,456.81,598.21,455.37,42.84),
             (598.17,457.87,599.47,456.67,42.18)],[0,3,7])+[cut(598.19,457.89,599.48,456.76,42.18)]+side['rows'][-2:])

    landing(nodes,a,[[563.13,444.09],[567.58,444.24],[568.12,443.41],
                     [565.12,441.28],[563.00,443.84]],
            [(link,0),(low,2),(short,3)])
    landing(nodes,b,[[562.92,446.18],[566.03,448.62],[567.03,447.31],
                     [567.18,447.41],[567.19,445.84],[566.95,445.78],[563.31,445.70]],
            [(high,0),(side,3),(link,5)])
    g.mark_paired_margins(short['rows'][1:-2])
