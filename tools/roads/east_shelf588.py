"""Stone stair saddle at the south end of the 2701 forest path."""
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from east_fork572 import landing
from east_ridge530 import flight
from east_switchback import relocate
from field import section
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_599997424.0' not in by:return
    west,east=[by[f'osm_123167321.0:{i}'] for i in (1,2)]
    north=by['osm_599997424.0']
    end,a=north['nodes']
    relocate(g,nodes,a,[590.12,524.01,60.10])
    relocate(g,nodes,end,[584.45,640.,54.63])

    def put(e,rows,note):
        set_rows(e,rows,'GSI 2201 2221 2701 / DEM1 estimated '+note+' / '+e['source'])
        e['keep_sections']=True

    def cut(x,y,u,v,z):
        return section([x,y],[u,v],z)

    # The old centre missed the mouth and both stair decks crossed it.
    # Take the two bends from the outer banks rather than the OSM chord.
    put(west,west['rows'][:2]+[cut(567.95,536.06,566.82,533.20,68.40)]+flight([
        (567.95,536.06,566.82,533.20,68.40),
        (570.69,534.97,569.07,531.99,66.96),
        (574.89,533.05,573.22,529.78,65.48),
        (578.41,531.45,576.69,527.93,64.37),
        (582.03,529.80,580.31,526.18,63.15),
        (585.51,528.21,583.80,524.48,61.70),
        (588.49,526.85,586.58,523.13,60.10)],[0,9,18,25,33,42,51])+
        [cut(588.51,526.84,586.63,523.11,60.10)],'upper stone flight')
    put(east,[cut(592.85,524.85,590.84,521.07,60.10)]+flight([
        (592.85,524.85,590.84,521.07,60.10),
        (594.75,523.83,592.81,520.12,59.14),
        (597.22,522.50,594.78,519.16,58.45),
        (599.67,520.63,597.54,517.45,57.33),
        (601.06,519.57,598.91,516.14,56.424)],[0,6,11,18,24])+
        [cut(601.12,519.52,598.96,516.08,56.424)]+east['rows'][-2:],'lower stone flight')

    # At the north limit the OSM endpoint lies east of both GSI banks.
    # Keep the cut on the boundary; turn the first tread inside it.
    r=[cut(586.13,640.,582.77,640.,54.63),
       cut(585.60,639.56,582.61,639.86,54.63)]
    r+=flight([
        (585.60,639.56,582.61,639.86,54.63),
        (581.63,635.87,581.00,638.27,55.64),
        (581.23,635.16,580.32,637.32,56.12)],[0,6,9])
    # Hold the shelf before the marked break in slope at y=634.
    r+=[cut(580.86,634.47,579.74,636.52,56.12)]
    r+=flight([
        (580.86,634.47,579.74,636.52,56.12),
        (578.47,630.00,577.27,632.38,59.92),
        (576.92,627.11,575.51,628.62,62.34)],[0,20,33])
    r+=[cut(576.67,626.84,575.21,628.30,62.34)]
    r+=flight([
        (576.67,626.84,575.21,628.30,62.34),
        (574.74,624.62,573.42,626.35,63.89),
        (572.11,621.60,571.00,623.67,66.83),
        (569.36,618.44,567.01,619.28,70.57)],[0,9,25,45])
    r+=[cut(569.30,617.68,567.00,617.75,70.72),
        cut(569.24,616.10,567.00,616.02,70.96),
        cut(569.14,613.91,567.00,613.91,70.81)]
    r+=flight([
        (569.14,613.91,567.00,613.91,70.81),
        (568.99,610.18,566.99,609.99,69.85),
        (568.86,607.15,566.81,606.92,68.74),
        (568.15,603.46,566.13,604.02,67.96)],[0,6,13,18])
    r+=[cut(567.59,601.51,565.26,601.92,67.96),
        cut(567.21,600.23,564.69,600.54,67.81)]
    r+=flight([
        (567.21,600.23,564.69,600.54,67.81),
        (566.18,596.66,563.29,597.15,66.86),
        (565.30,593.61,562.58,593.58,65.90)],[0,6,12])
    r+=[cut(565.64,592.76,562.72,591.86,65.90)]
    r+=flight([
        (565.64,592.76,562.72,591.86,65.90),
        (567.29,588.72,564.24,587.83,65.26),
        (568.91,584.75,566.51,582.95,62.98)],[0,4,18])

    # For 55 m along the contour the DEM is almost level. The stone
    # stair tag covers the whole way, including this walk between flights.
    banks=np.array([
        (569.16,584.13,566.76,582.42,62.89),
        # The two 2201 corners are staggered along the road. Pair each
        # with its opposite bank, not with the other corner. Otherwise
        # the inner bank almost stops while the outer bank runs 4 m.
        (569.52,583.27,567.14,581.60,62.724),
        (570.73,580.28,568.04,578.87,62.346),
        (572.36,575.20,569.54,574.28,62.056),
        (573.94,570.28,570.88,570.22,61.85),
        (579.52,552.88,576.41,553.37,61.19),
        (581.92,547.13,578.47,547.10,60.96),
        (586.64,537.45,582.89,536.71,60.82),
        (590.77,528.97,587.13,529.30,60.78),
        (591.54,527.40,587.64,528.40,60.59)])
    t=np.r_[0,np.cumsum(np.linalg.norm(np.diff((banks[:,:2]+banks[:,2:4])/2,axis=0),axis=1))]
    edges=CubicSpline(t,banks[:,:4],bc_type='natural')
    height=PchipInterpolator(t,banks[:,4])
    for i,x in enumerate(t):
        row=cut(*banks[i])
        if i:row[8]=0
        r.append(row)
        if i+1<len(t):
            for q in np.linspace(x,t[i+1],int(np.ceil((t[i+1]-x)/.45))+1)[1:-1]:
                r.append(cut(*edges(q),float(height(q))))
    r+=flight([
        (591.54,527.40,587.64,528.40,60.59),
        (592.66,525.10,588.46,526.97,60.10)],[0,3])
    put(north,r+[cut(592.70,525.02,588.50,526.90,60.10)],'forest steps and contour')
    landing(nodes,a,[[588.541,526.826],[592.753,524.905],
                     [590.69,521.14],[586.70,523.07]],
            [(east,1),(west,3),(north,0)])
