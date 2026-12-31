"""Two different T mouths behind the shopping street, N416 and N413."""
from arcade_end import junction, reverse
from east_passage import cap


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'road54' not in by:return
    north,cross,south,alley,east=[by[k] for k in
        ('road53:2','road54','road55:0','road61','road62')]
    # N416. GSI 2201 elbows (167.43,-18.77), (168.95,-22.68).
    # Straight through kerb on the west. Small clipped returns at the
    # two drains rather than a sweeping turn through the shop frontage.
    ring=[[167.71,-18.666],[169.26,-22.567],
          [169.06,-22.97],[163.34,-25.24],
          [161.58,-20.66],[167.33,-18.51]]
    arm=junction(g,nodes[cross['nodes'][0]],ring,
                 'N416 / GSI 2201 / corner cuts and levels estimated')
    arm(cross,0,cross['rows'][9:23],cross['nodes'][1])
    cap(nodes,north,ring,4,north['rows'][:20])
    cap(nodes,south,ring,2,south['rows'][:34])

    # N413. The south drain runs past the narrow alley. Reverse the
    # alley to own this floor, retaining its far lip at the awning.
    ring=[[174.45,-15.818],[176.54,-15.075],
          [176.94,-15.256],[178.43,-19.227],
          [175.73,-20.21],[174.24,-16.239]]
    arm=junction(g,nodes[alley['nodes'][1]],ring,
                 'N413 / GSI 2201 + 2221 / drain corners and levels estimated')
    alley.update(end_mouth=alley['mouth'],shared_end=True)
    arm(alley,0,[reverse(r) for r in reversed(alley['rows'][:28])],alley['nodes'][0])
    # N413 h045: the drain follows B2443 up to the clipped corner.
    # The last survey sample turns across it and back within 50 cm.
    cap(nodes,east,ring,2,east['rows'][:136])
    east['source']+=' / N413 B2443 straight drain'
    cap(nodes,cross,ring,4,cross['rows'])
    cross['source']+=' / N413'
