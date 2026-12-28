"""N228 and N231: the drain runs past the high side of the steps."""
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'R44w' not in by:return
    west,north,east=[by[k] for k in ('R38','LN119','R44w')]
    j=east['nodes'][0]
    src='N228 h090 + N231 h000/045/090 + B2360 + DEM1 / drain and noses estimated'
    # The drain crosses the slope, not the upper landing. Join the two
    # near-parallel arms at the orange cover before the tiled roof.
    relocate(g,nodes,j,[147.44,102.46,23.64])
    ring=[[148.61,102.33],[148.38,100.76],[147.84,100.82],
          [147.29,101.00],[146.77,101.30],[146.34,101.68],
          [145.94,102.24],[147.03,103.03],[147.06,103.04],
          [148.29,103.55],[148.37,103.03],[148.44,102.65]]
    arm=junction(g,nodes[j],ring,src,[0,6,8])
    arm(east,0,east['rows'][32:],east['nodes'][1])
    set_rows(east,east['rows'],src+' / pilot GSI east')
    # The approach turns tight against the headwall, then sweeps south
    # beside the steps. The two edges change direction at different rates.
    rows=west['rows'][:40]
    for a,b,h in [
        ((143.58,104.99),(143.84,103.34),24.47),
        ((144.09,105.12),(144.21,103.40),24.38),
        ((144.51,105.15),(144.48,103.43),24.31),
        ((144.91,105.09),(144.71,103.44),24.24),
        ((145.23,104.94),(144.90,103.42),24.19),
        ((145.68,104.71),(145.09,103.34),24.13),
        ((146.04,104.42),(145.27,103.19),24.06),
        ((146.38,104.07),(145.44,102.98),23.96),
        ((146.70,103.67),(145.61,102.73),23.84),
        ((146.88,103.38),(145.78,102.48),23.73),
        ((146.98,103.17),(145.86,102.35),23.68)]:
        rows.append(s(a,b,h))
    cap(nodes,west,ring,6,rows)
    set_rows(west,west['rows'],'N240 + GSI / '+src)
    # The cat is standing on an uninterrupted platform. Keep the higher
    # stairs back in the gap between the houses, away from the lower run.
    rows=north['rows'][:96]
    for a,b,h in [
        ((145.10,109.00),(143.82,108.35),25.98),
        ((145.35,108.70),(144.05,108.06),25.82),
        ((145.60,108.38),(144.29,107.78),25.66),
        ((145.81,108.05),(144.49,107.49),25.49),
        ((146.01,107.72),(144.70,107.18),25.33),
        ((146.21,107.40),(144.90,106.89),25.17)]:
        rows.append(s(a,b,h,1))
    rows.extend([s([146.51,106.98],[145.19,106.43],25.16),
                 s([146.86,106.51],[145.55,105.92],25.14),
                 s([147.21,106.04],[145.86,105.45],25.12)])
    # Clockwise downhill in map space. Each lip follows the house on
    # one side and the exposed stair stringer on the other.
    for a,b,h in [
        ((147.375,105.8),(146.029,105.151),24.96),
        ((147.507,105.49),(146.15,104.94),24.80),
        ((147.625,105.23),(146.269,104.691),24.63),
        ((147.734,104.95),(146.399,104.425),24.47),
        ((147.834,104.701),(146.529,104.17),24.30),
        ((147.921,104.456),(146.658,103.921),24.14),
        ((148.014,104.218),(146.779,103.678),23.97),
        ((148.121,103.978),(146.89,103.44),23.81),
        ((148.221,103.768),(146.99,103.21),23.64)]:
        rows.append(s(a,b,h,1))
    rows.append(s([148.25,103.63],[147.03,103.12],23.64))
    cap(nodes,north,ring,8,rows)
    set_rows(north,north['rows'],'N167/171/178 + GSI / '+src)
