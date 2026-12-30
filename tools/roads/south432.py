"""South platform, along the island stair's transverse axis, metres.

The OSM stair and track cannot both contain the N432 platform section.
Keep the rails free and translate the complete flight, including the
low landing. The camera has the same shift. Preserve every visible lip.
"""
import numpy as np

SHIFT = np.array([.739, -1.414])
LEVEL = 3.41

# Along-track, lip and inland limit. The westernmost cuts are clipped
# obliquely at the survey limit. No link to the overbridge is visible.
WEST = [
    (-62.1,-11.70,-13.04),(-60.4,-11.92,-13.92),(-59.4,-12.05,-14.45),
    (-58.2,-12.24,-15.08),(-57.1,-12.40,-15.65),(-56.25,-12.53,-16.09),
    (-55.9,-12.57,-16.16),(-55.4,-12.62,-16.19),(-54.7,-12.68,-16.38),
    (-53.6,-12.79,-16.96),(-52.3,-12.91,-17.65),(-51,-12.97,-18.33),
    (-49.9,-13.05,-18.81),(-49.6,-13.08,-17.37),(-49,-13.16,-14.65),
    (-47,-13.52,-14.99),(-45,-13.73,-15.26),(-43,-13.84,-15.57),
    (-42,-13.91,-17.51),(-41,-13.97,-19.72),(-38,-14.14,-20.01),
    (-34,-14.43,-20.24),(-30,-14.68,-20.52),(-26,-14.94,-20.83),
    (-21,-15.22,-21.04),(-17,-15.46,-21.18),(-13,-15.64,-21.29),
    (-10,-15.71,-21.38),(-8,-15.73,-21.43)]
EAST = [
    (5.28,-15.67,-21.48),(6.14,-15.68,-21.42),(7.55,-15.69,-21.23),
    (7.74,-15.69,-21.04),(7.87,-15.69,-19.84),(8.02,-15.68,-18.37),
    (8.15,-15.68,-18.32),(9,-15.65,-18.37),(12,-15.59,-18.55),
    (14,-15.56,-18.67),(14.52,-15.54,-21.23),(16,-15.51,-21.57),(20,-15.38,-21.37),
    (24,-15.19,-20.87),(28,-15.03,-20.43),(31.2,-14.87,-19.58),
    (34.5,-14.74,-19.24),(36.3,-14.69,-19.38),(38,-14.65,-19.37),
    (39.4,-14.61,-19.28),(40.4,-14.58,-19.11),(41.6,-14.54,-19.06),
    (42.8,-14.49,-18.97),(44.5,-14.42,-18.63),(45.3,-14.38,-18.49),
    (46.3,-14.33,-18.53),(48.3,-14.25,-18.73),(50.4,-14.13,-18.76),
    (53,-14.03,-18.93),(56,-13.95,-18.67),(60,-13.89,-18.12),
    (64,-13.75,-17.69),(68,-13.43,-17.31),(72,-13.05,-16.95),
    (76,-12.61,-16.57),(80,-12.13,-16.16)]

def register(by,nodes):
    stair=by['w751921465']
    rows=stair['rows']
    for r in rows:
        for i in (0,3,5):
            r[i:i+2]=np.round(r[i:i+2]+SHIFT,3).tolist()
    for i,row in zip(stair['nodes'],(rows[0],rows[-1])):
        nodes[i]=row[:3]
    stair['source']+=' / translated with camera to clear southern track'
    tunnel=by['subway-s']
    tunnel['rows'][-1]=rows[0]
    tunnel['source']+=' / N432 bottom landing offset estimated'
    by['station-s']['rows'][0]=rows[-1]


def fit(edges,nodes,by):
    stair,hall=by['w751921465'],by['station-s']
    rows=stair['rows']
    arc=hall['rows'][:15]
    hall['source']+=' / N432 exit and platform turn estimated'
    origin=np.array(by['w751921469']['rows'][-1][:2])
    axis=np.array([10.,5.23])
    axis/=np.linalg.norm(axis)
    normal=axis[::-1]*[-1,1]
    def xy(x,y):
        return origin+axis*x+normal*y
    def section(x,y,b):
        a=xy(x,y)
        return np.round(np.r_[(a+b)/2,LEVEL,a,b,0,1],7).tolist()
    def ordinary(entries):
        return [section(x,n,xy(x,s)) for x,n,s in entries]
    def along(r):
        return (r[5:7]-origin)@axis
    def rim(r):
        x=along(r)
        return section(x,np.interp(x,[-8,-4.5,0,2,4.9,7],
                                     [-15.73,-15.68,-15.62,-15.58,-15.66,-15.70]),r[5:7])
    # Continue the *actual* outer bank around the turn. One row per
    # edge of the throat avoids a triangle at the concourse entrance.
    approach=[rim(r) for r in reversed(arc[1:])]
    pivot=section(-2.15,-15.64,np.array(arc[1][5:7])+
        (-2.15-along(arc[1]))/(along(arc[0])-along(arc[1]))*np.subtract(arc[0][5:7],arc[1][5:7]))
    first=ordinary(WEST)+approach+[pivot]
    # The lower flight is under the deck only after the available
    # clearance exceeds 2.1 m. Do not span the upper landing.
    tip=ordinary(EAST)
    opening=[rim(r) for r in reversed(rows[10:])]
    second=[pivot]+opening+ordinary([(4.91,-15.66,-18.75),
        (5.01,-15.66,-18.91),(5.07,-15.66,-21.28),(5.15,-15.66,-21.44)])+[tip[0]]
    third=tip
    def node(r):
        nodes.append(r[:3])
        return len(nodes)-1
    a,b,c,d=map(node,[first[0],pivot,second[-1],third[-1]])
    def append(name,ij,path,**kw):
        item=dict(id='south:'+name,nodes=ij,rows=path,layer=1,kind='골목',
                  estimated=True,steps=0,keep_sections=True,
                  source='field: N432 N441 N449 south platform / tile pitch, OSM rail clearance, grades, hidden limits estimated')
        if name!='link':
            cuts=[]
            for r in path:
                x=along(r)
                w=np.linalg.norm(np.subtract(r[3:5],r[5:7]))
                # Distance from the platform face to the paving joint,
                # then to both sides of the warning strip.
                knots=[-61,-58.2,-56.25,-55.4,-54,-52.3,-49,-10,4.9,10,31,41.6,51,70]
                offsets=[np.interp(x,knots,series) for series in [
                    [.53,.52,.46,.46,.34,.29,.32,.43,.45,.42,.41,.388,.39,.39],
                    [.89,.88,.814,.751,.69,.68,.68,.82,.827,.81,.765,.724,.72,.72],
                    [1.27,1.24,1.141,1.104,1.04,1.067,1.06,1.19,1.237,1.19,1.10,1.045,1.04,1.04]]]
                assert offsets[-1]<w
                cuts.append(np.round(np.array(offsets)/w,8).tolist())
            item.update(bank_cuts=cuts,bank_shades=[.45,.59,.74,.62])
        edges.append(dict(item,**kw))
    append('west',[a,b],first,flush_end=True)
    append('stairs',[b,c],second,flush_start=True,flush_end=True)
    append('east',[c,d],third,flush_start=True)
    # The connection is over existing slabs. A guide must not create
    # a second surface on top of the landing or platform.
    guide=[]
    for p in (arc[0],pivot):
        q=np.array(p[:2])
        guide.append(np.round(np.r_[q,LEVEL,q-axis*.35,q+axis*.35,0,1],7).tolist())
    append('link',[stair['nodes'][1],b],guide,shared_start=True)
