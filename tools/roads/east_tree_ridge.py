"""Northern wooded ridge. The two maps describe a common path between forks."""
import numpy as np
from east_switchback import relocate
from field import section as s
from east_hairpin_29 import slope
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'gsi_rdcl_48.0:1' not in by:return
    north,mid,east=[by[f'gsi_rdcl_48.0:{i}'] for i in range(3)]
    south,duplicate,west=[by[f'osm_1463673888.0:{i}'] for i in range(3)]
    assert mid['nodes']==duplicate['nodes'][::-1]
    g.edges.remove(duplicate)
    g.omit.append([duplicate['id'],'두 갈림길 사이 GSI 48:1에 통합 추정. 수관 아래 별도 샛길 미확인'])
    # Walk clockwise around each landing. The NW branch continues to
    # the clip edge, while the SW branch rejoins the higher ridge.
    upper=[[441.15,634.75],[440.22,633.66],[439.41,633.46],
           [438.35,634.66],[438.71,635.21],[439.51,636.10]]
    lower=[[456.85,624.63],[456.85,623.53],[456.29,623.35],
           [455.47,622.43],[454.03,623.76],[454.64,625.02]]
    def mouth(e,i,ring,k):
        a,b=np.array(ring[k]),np.array(ring[(k+1)%len(ring)])
        if i==0:e.update(shared_start=True,mouth=k)
        else:
            e.update(shared_end=True,end_mouth=k)
            a,b=b,a
        x,y,z=nodes[e['nodes'][i]]
        w=.32*(a-b)/np.linalg.norm(a-b)
        rows=[s([x,y]+w,[x,y]-w,z),s(a,b,z)]
        return rows if i==0 else rows[::-1]
    def put(e,rows):
        set_rows(e,rows,'GSI 48 / OSM 1463673888,234829112-3 wooded ridge, DEM1 estimated')
        e['keep_sections']=True
    mid.update(junction=upper,open_sides=[0,2,4])
    east.update(junction=lower,open_sides=[0,2,4])
    put(north,north['rows'][:-1]+[s([439.06,636.48],[438.23,635.61],133.063)]+mouth(north,-1,upper,4))
    put(west,mouth(west,0,upper,2)+west['rows'][4:])
    put(south,south['rows'][:1]+slope([
        ([459.12,620.13],[460.08,621.26],129.336,0),
        ([457.86,621.12],[458.72,622.20],129.95,4),
        ([456.15,621.99],[457.03,623.02],130.727,5),
        ([455.87,622.17],[456.71,623.18],130.727,0)])+mouth(south,-1,lower,2))
    put(east,mouth(east,0,lower,0)+east['rows'][1:])
    # DEM drops fastest above the shallow traverse near x448.
    put(mid,mouth(mid,0,upper,0)+slope([
        ([441.15,634.75],[440.22,633.66],133.063,0),
        ([444.58,631.72],[443.64,630.64],132.10,6),
        ([447.68,628.77],[446.80,627.71],131.63,3),
        ([450.04,627.27],[449.31,626.10],131.38,0),
        ([453.81,625.44],[453.18,624.19],130.727,4),
        ([454.23,625.21],[453.63,623.98],130.727,0),
        ([454.64,625.02],[454.03,623.76],130.727,0)])[1:-1]
        +mouth(mid,-1,lower,4))

    # The stone steps cross the GSI trace, then meet the southern footway.
    # Separate the two landings so the eight rises fit between their lips.
    ridge,ramp,foot=[by[f'osm_234829113.0:{i}'] for i in range(3)]
    climb,short=[by[f'osm_234829112.1:{i}'] for i in range(2)]
    trail=by['gsi_rdcl_48.0:3']
    relocate(g,nodes,foot['nodes'][0],[469.88,628.86,126.587])
    turn=[[460.69,621.16],[461.61,620.15],[460.15,618.74],
          [459.27,619.55],[459.12,620.13],[460.08,621.26]]
    split=[[471.14,629.21],[470.81,627.99],[469.41,627.77],
           [468.55,628.66],[469.87,629.85],[470.88,629.19]]
    cross=[[471.99,633.12],[473.13,631.94],[473.12,631.88],[472.60,630.81],
           [472.04,630.76],[471.04,631.43],[470.63,631.48],[470.54,632.66]]
    ramp.update(junction=turn,open_sides=[0,2,4])
    foot.update(junction=split,open_sides=[0,2,4])
    short.update(junction=cross[4:]+cross[:4],open_sides=[0,2,4,6])
    cross=short['junction']
    put(ridge,ridge['rows'][:-5]+mouth(ridge,-1,turn,2))
    put(south,mouth(south,0,turn,4)+south['rows'][2:])
    put(ramp,mouth(ramp,0,turn,0)+slope([
        (turn[0],turn[1],129.336,0),
        ([464.11,624.56],[465.03,623.57],128.21,7),
        ([467.69,627.93],[468.52,626.90],126.587,10),
        ([468.11,628.29],[468.96,627.34],126.587,0)])[1:]+mouth(ramp,-1,split,2))
    put(climb,climb['rows'][:-1]+[s([473.66,632.47],[472.72,633.55],125.355)]
        +mouth(climb,-1,cross,4))
    put(short,mouth(short,0,cross,0)+slope([
        (cross[0],cross[1],125.355,0),
        ([471.58,630.12],[470.56,630.79],125.98,4),
        ([471.17,629.58],[470.15,630.24],126.587,4),
        ([471.03,629.39],[470.01,630.05],126.587,0)])[1:]+mouth(short,-1,split,4))
    put(east,east['rows'][:-12]+slope([
        (east['rows'][-13][3:5],east['rows'][-13][5:7],east['rows'][-13][2],0),
        ([467.94,631.42],[468.73,630.23],126.16,5),
        ([469.68,632.43],[469.98,631.21],125.355,5),
        ([470.13,632.57],[470.29,631.38],125.355,0)])[1:]+mouth(east,-1,cross,2))

    # The short, inferred return from the end of 48 has one diagonal
    # section shared with the approach instead of two crossing rectangles.
    link,down=by['join94'],by['osm_234829113.0:3']
    elbow=s([478.49,629.65],[476.95,629.07],125.058)
    put(trail,mouth(trail,0,cross,6)+[
        s([473.67,631.83],[473.07,630.61],125.16),
        s([475.58,631.17],[475.02,630.18],124.93),
        s([476.94,630.49],[476.23,629.54],124.99),elbow])
    trail['flush_end']=link['flush_start']=True
    tee=[[477.83,627.34],[477.25,626.12],[475.58,626.81],
         [475.94,628.05],[476.44,628.33],[477.52,627.82]]
    down.update(junction=tee,open_sides=[0,2,4])
    put(link,[elbow,s([478.05,628.59],[476.93,628.79],125.058)]+mouth(link,-1,tee,4))
    put(down,mouth(down,0,tee,0)+down['rows'][3:])
    put(foot,mouth(foot,0,split,0)+slope([
        (split[0],split[1],126.587,0),
        ([473.27,628.68],[472.84,627.48],125.81,5),
        ([475.09,628.19],[474.75,627.00],125.058,5),
        ([475.49,628.12],[475.14,626.91],125.058,0)])[1:]+mouth(foot,-1,tee,2))

    # At the lower fork retain the surveyed flight of 124 from its
    # first nose. Give the OSM branch a separate exit facing east.
    spur,stone=by['osm_234829113.0:4'],by['gsi_rdcl_124.0']
    base=[[494.61,611.94],[494.93,610.81],[494.31,610.69],
          [493.39,609.99],[492.38,610.88],[492.78,612.06]]
    spur.update(junction=base,open_sides=[0,2,4])
    put(down,down['rows'][:-4]+mouth(down,-1,base,4))
    put(spur,mouth(spur,0,base,0)+spur['rows'][1:])
    stone['rows']=mouth(stone,0,base,2)+stone['rows'][1:]
