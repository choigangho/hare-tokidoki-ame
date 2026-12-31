"""Northern limit of the riverside road, clipped at y=640 and x=930."""
from east_fork572 import landing
from east_switchback import relocate
from field import section
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_123166823.0:0' not in by:return
    east,north=[by[f'osm_123166823.0:{i}'] for i in (0,1)]
    south=by['osm_1151227577.0:0']
    tip,joint=east['nodes']
    limit=north['nodes'][1]
    relocate(g,nodes,joint,[890.18,632.39,6.43])
    relocate(g,nodes,limit,[887.934,640.,6.65])
    relocate(g,nodes,tip,[930.,601.285,5.08])

    def cut(x,y,u,v,z,measured=True):
        r=section([x,y],[u,v],z)
        if measured:r[8]=0
        return r

    def road(e,rows):
        set_rows(e,rows,'limit889 / GSI 2201 + 2701 / DEM1 estimated grade and EPB_1036 setbacks')
        e['keep_sections']=True

    # Clip the full cross section rather than the centre alone. At the
    # east cut the banks meet the map edge at different stations.
    # The shop setbacks at 920, 906 and 901 are transverse jogs of
    # 35-67 cm. Ease the roadway inside the jogs, not through the shops.
    road(east,[cut(930,598.83,930,603.74,5.08),
               cut(927.27,601.64,929.02,604.75,5.23),
               cut(924.31,604.68,926.91,607.17,5.39),
               cut(920.91,608.18,923.36,611.26,5.54),
               cut(917.55,611.63,920.42,614.24,5.64,False),
               cut(916.48,612.73,919.56,615.06,5.68),
               cut(912.23,617.11,914.81,619.96,5.79),
               cut(908.11,621.34,910.87,624.01,5.90),
               cut(904.30,625.25,907.43,627.32,6.03,False),
               cut(903.44,626.15,906.38,628.14,6.06),
               cut(901.35,627.97,903.93,630.36,6.16),
               cut(900.26,629.17,902.52,631.64,6.21,False),
               cut(899.48,629.87,901.40,632.24,6.24,False),
               cut(898.79,630.2,900.56,632.66,6.26,False),
               cut(898.01,630.88,899.82,633.32,6.29,False),
               cut(897.45,631.37,898.95,634.59,6.32)])
    road(north,[cut(885.70,636.40,894.19,637.47,6.55),
                cut(884.82,638.23,893.24,638.80,6.61),
                cut(883.434,640,892.434,640,6.65)])
    # The 2201 line crosses the warehouse at 619..625. Retain the west
    # bank, taper the east one along the visible face and recover its
    # mapped position at the north corner. Preserve the market landing.
    road(south,[cut(893.57,627.74,885.92,627.66,6.28),
                cut(893.77,626.57,885.94,626.40,6.24,False),
                cut(893.53,625.33,885.96,625.18,6.20,False),
                cut(892.88,624.22,885.96,624.05,6.17,False),
                cut(892.61,623.36,885.97,622.65,6.14,False),
                cut(892.56,621.89,885.58,620.58,6.07,False),
                cut(892.45,619.16,885.14,618.23,6.01,False),
                cut(891.92,615.42,884.45,614.54,5.89),
                cut(890.84,610.59,883.79,610.24,5.75,False)]+south['rows'][-2:])
    landing(nodes,joint,[[886.02,634.65],[895.324,635.884],[897.04,637.01],
                         [896.347,632.335],[893.174,629.111],[885.89,630.02],
                         [884.78,630.01],[884.64,631.72],[886.35,632.85]],
            [(north,0),(east,2),(south,4)])
