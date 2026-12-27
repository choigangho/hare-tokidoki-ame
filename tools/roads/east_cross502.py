"""F129 level crossing, north side paths and F156 road stair."""
from east_switchback import relocate
from east_fork572 import landing
from field import section
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_425895874.0' not in by:return
    approach=by['osm_425895874.0']
    west=by['osm_679798395.0']
    east=by['osm_680062761.0:0']
    house=by['gsi_rdcl_79.0:3']
    plaza=by['osm_123166858.0:1']
    south=approach['nodes'][1]
    road=plaza['nodes'][0]
    relocate(g,nodes,south,[499.61,222.49,6.55])

    def node(x,y,z):
        i=g.node([x,y],z)[0]
        assert i==len(nodes)
        nodes.append([x,y,z])
        return i

    def add(key,a,b,kind='골목'):
        e=dict(id='cross502:'+key,nodes=[a,b],kind=kind,layer=0)
        g.edges.append(e)
        return e

    def put(e,rows,note):
        set_rows(e,rows,'F117 F124 F129 F156 / GSI 2201 2221 2711 + DEM1 / '+note+' / '+e.get('source','estimated'))
        e['keep_sections']=True

    def c(x,y,u,v,z,s=0):
        return section([x,y],[u,v],z,s)

    north=house["nodes"][1]
    relocate(g,nodes,north,[496.95,230.12,6.65])
    door=node(493.43,240.43,6.87)
    gate=add('gate',door,node(495.90,241.58,7.35),'계단')
    lane=add('lane',door,north)
    track=add('track',north,south)
    back=add('yard',north,node(493.07,228.36,6.71))
    steps=add('exit',south,road,'계단')
    approach['nodes'][1]=door
    # F117 shows the gate at the third riser, not a public through lane.
    put(approach,approach['rows'][:39]+[
        c(494.20,243.60,491.58,243.46,7.03),
        c(494.22,242.56,491.89,241.94,6.94)],'wall')
    put(gate,[c(494.56,241.60,495.06,239.99,6.87),
              c(494.79,241.72,495.32,240.14,7.03,1),
              c(495.11,241.88,495.65,240.31,7.20,1),
              c(495.42,242.04,495.98,240.47,7.35,1),
              c(495.62,242.17,496.18,240.99,7.35)],'three visible risers, stop at gate')
    put(lane,[c(495.02,238.78,493.27,238.10,6.78),
              c(495.82,235.59,494.25,235.01,6.64),
              c(496.48,233.94,494.84,233.39,6.60),
              c(497.25,232.02,495.52,231.51,6.63)],'north approach')
    # Pass between the two house footprints, not through EPB_0190.
    put(house,house["rows"][:-3]+[c(501.65,230.18,501.04,231.48,6.67),
              c(500.06,229.56,499.51,230.66,6.66),
              c(499.04,229.16,498.57,230.15,6.65)],'shutter side')
    put(back,[c(495.65,228.78,495.09,229.94,6.66),
              c(494.42,228.18,493.94,229.39,6.69),
              c(493.34,227.80,492.80,228.92,6.71)],'covered yard extent estimated')
    put(track,[c(497.98,228.76,496.56,228.25,6.66),
               c(498.51,227.05,497.19,226.54,6.68),
               c(499.19,224.93,497.95,224.46,6.67),
               c(499.57,223.79,498.30,223.36,6.60)],'level crossing')
    landing(nodes,door,[[494.28,241.46],[494.79,239.75],[494.87,239.42],
                        [493.01,238.81],[492.08,241.40]],
            [(gate,0),(lane,2),(approach,4)])
    landing(nodes,north,[[497.86,228.99],[496.37,228.55],[495.93,228.91],[495.41,230.07],
                         [495.78,230.80],[497.64,231.05],[498.12,230.07],[498.62,229.04]],
            [(track,0),(back,2),(lane,4),(house,6)])

    # The GSI road edge breaks at the bottom of the stair, between
    # the long footbridge approach and the northeast carriageway.
    ring=plaza['junction']
    ring[2:2]=[[500.30,219.55],[501.65,220.18]]
    for e in g.edges:
        if e['nodes'][0]==road and e.get('mouth',0)>=2:e['mouth']+=2
    plaza['open_sides']=[0,2,4,6,8]
    put(steps,[c(500.68,221.94,499.37,221.27,6.55),
               c(500.74,221.82,499.43,221.16,6.39,1),
               c(500.86,221.61,499.54,220.96,6.22,1),
               c(500.97,221.40,499.65,220.75,6.06,1),
               c(501.09,221.19,499.77,220.54,5.89,1),
               c(501.20,220.98,499.88,220.34,5.72,1),
               c(501.31,220.77,499.99,220.13,5.56,1),
               c(501.42,220.56,500.10,219.92,5.39,1),
               c(501.54,220.35,500.21,219.71,5.229,1),
               c(501.60,220.26,500.26,219.62,5.229),
               section(ring[3],ring[2],5.229),
               c(502.77,213.39,502.19,213.11,5.229)],'south stair count estimated')
    steps.update(shared_end=True,end_mouth=2)
    end=by['osm_307662549.0']['rows'][-1]
    put(west,[c(498.89,220.64,498.18,221.99,6.56),
              c(496.09,219.01,495.32,220.43,6.68),
              c(491.84,215.82,490.98,217.30,6.88),
              c(488.76,213.79,487.84,215.42,6.82),
              section(end[5:7],end[3:5],end[2])],'footbridge toe')
    put(east,[c(500.39,224.20,501.45,222.47,6.54),
              c(501.54,224.56,502.64,222.73,6.51),
              c(502.91,224.76,503.86,222.90,6.48),
              c(504.18,225.07,505.12,223.19,6.46)]+east['rows'][10:],'rail edge')
    landing(nodes,south,[[500.58,222.12],[499.29,221.45],[499.14,220.78],[498.44,222.14],
                         [498.47,222.94],[499.80,223.40],[500.06,224.03],[501.06,222.30]],
            [(steps,0),(west,2),(track,4),(east,6)])
