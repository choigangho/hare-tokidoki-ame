"""F129 level crossing, north side paths and F156 road stair."""
import numpy as np
from scipy.interpolate import PchipInterpolator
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
    back=add('yard',north,node(492.31,227.08,6.82))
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
    # RDCL 79 includes the rail embankment on its south side. The DEM
    # follows a low shelf between the houses and the tracks, with the
    # entire east rise at the throat. No close photo of this flight.
    margins=house['rows']
    apron=margins[1]
    assert apron[3:7]==[576.84,277.48,576.21,278.87]
    path=margins[:2]
    lip=np.array(apron[3:7])
    gap=np.array([570.286,273.047,569.412,274.143])
    def mapped(t,z,step=0):
        x,_,u,_=(1-t)*lip+t*gap
        y=np.interp(x,[570.286,577.512],[273.047,277.908])
        v=np.interp(u,[569.412,577.737],[274.143,279.997])
        row=c(x,y,u,v,z,step)
        row[8]=0  # Paired GSI edges. The height and risers remain estimates.
        return row
    for i,t in enumerate([.045,.079,.113,.146,.179,.213,.248,.284,.322,.362],1):
        path.append(mapped(t,7.95-.163*i,1))
    for t,z in [(.411,6.32),(.57,6.30),(.78,6.23),(1.,6.21)]:
        path.append(mapped(t,z))
    # The mapped edges stop here. Retain clearance to the house outlines,
    # putting the walking line between the margins instead of at the eaves.
    grade=PchipInterpolator([501.345,508.45,515.78,522.87,528.93,533.76,540.89,
                             548.11,555.34,562.52,567.4,569.849],
                            [6.67,6.82,6.74,6.67,6.62,6.68,6.43,
                             6.29,6.28,6.14,6.13,6.21])
    for row in margins[2:-3]:
        x=(row[3]+row[5])/2
        if x>569.38:continue
        if x>565.16:
            # Blend back to the estimated corridor over the whole house
            # frontage instead of stepping sideways at the last mapped pair.
            t=(569.849-x)/(569.849-565.158)
            ends=(1-t)*gap+t*np.array([565.564,270.191,564.752,271.453])
        else:
            ends=row[3:7]
        path.append(c(*ends,float(grade(x))))
    put(house,path+[c(501.65,230.18,501.04,231.48,6.67),
              c(500.06,229.56,499.51,230.66,6.66),
              c(499.04,229.16,498.57,230.15,6.65)],
        'shutter side / estimated middle width and east 10 risers')
    # F129 west: the narrow strip curls around the washing line and
    # under the awning. Stop where the surface disappears behind the corner.
    put(back,[c(495.65,228.78,495.10,229.83,6.66),
              c(494.54,228.03,493.91,229.05,6.71),
              c(493.75,227.53,493.23,228.44,6.75),
              c(493.22,227.17,492.89,227.99,6.78),
              c(492.74,226.93,492.65,227.62,6.80),
              c(492.44,226.70,492.18,227.46,6.82)],'F129 awning bend, stop under cover estimated')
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

    # Blend the rail-side opening into the straight bank beyond F129.
    # The OSM guide runs 35 cm off centre past the tile cut.
    from scipy.interpolate import CubicSpline
    from east_elbows import follow_bend
    rows=east['rows']
    banks=np.array(rows)[:12,3:7]
    mid=(banks[:,:2]+banks[:,2:])/2
    station=np.r_[0,np.cumsum(np.linalg.norm(np.diff(mid,axis=0),axis=1))]
    pins=[2,3,4,7,10]
    curve=CubicSpline(station[pins],banks[pins],bc_type=(
        (1,(banks[2]-banks[1])/(station[2]-station[1])),
        (1,(banks[11]-banks[10])/(station[11]-station[10]))))
    for j in range(3,10):
        a,b=curve(station[j]).reshape(2,2)
        rows[j]=section(a,b,rows[j][2])
    follow_bend(rows[4:19])
