"""Inside margins at the ridge, tunnel, quay and EPB_0272."""
import numpy as np
from field import section


def fit(edges):
    by={e['id']:e for e in edges}
    def inside(key,anchor,pts,col=5):
        if key not in by:return
        road=by[key]
        rows=road['rows']
        i=next(j for j,r in enumerate(rows) if r[:2]==list(anchor))
        for row,p in zip(rows[i:i+len(pts)],pts,strict=True):
            row[col:col+2]=list(p)
        if 'inner return estimated' not in road['source']:
            road['source']+=' / inner return estimated'
        road['estimated']=True

    # Short reversals missed by a 4 cm minimum chord. Only the inside
    # end changes, keeping the opposite bank and individual step heights.
    inside('osm_599997417.0:0',(802.313, 581.493),[
        (801.105, 582.78),(801.124, 582.728),(801.136, 582.685),
        (801.144, 582.647),(801.145, 582.62),(801.14, 582.6),
        (801.133, 582.587),
    ],5)
    inside('osm_234829113.0:0',(398.94, 591.909),[
        (400.143,592.397),(400.06,592.332),(400.024,592.299),
        (400.016,592.286),(400.018,592.28),(400.023,592.278),
        (400.029,592.279),(400.039,592.287),(400.059,592.304),
    ],3)
    inside('w683812577-0',(306.96, 326.28),[
        (307.027, 325.544),(307.069, 325.552),(307.096, 325.547),
    ],5)
    inside('osm_307664399.0',(588.568, 128.25),[
        (588.408, 129.225),(588.373, 129.223),(588.352, 129.23),
        (588.336, 129.237),(588.329, 129.242),(588.325, 129.25),
        (588.319, 129.26),(588.314, 129.27),
    ],5)
    inside('osm_403822730.0',(628.145, 327.193),[
        (626.758, 328.017),(626.79, 328.067),(626.813, 328.131),
        (626.822, 328.195),(626.822, 328.27),(626.791, 328.4),
    ],3)
    inside('osm_683812142.0',(603.662, 336.333),[
        (602.222, 336.937),(602.24, 336.94),(602.25, 336.944),
        (602.255, 336.948),(602.254, 336.952),(602.249, 336.955),
    ],3)
    # Preserve the flat mountain landing and the first two stone noses.
    inside('osm_234829112.0:1',(533.947,541.193),[
        (533.658,542.108),(533.617,542.096),(533.584,542.093),
        (533.553,542.096),(533.51,542.114),(533.465,542.16),(533.424,542.244)])
    # Preserve the opening between EPB_0422 and EPB_0434 above the tunnel.
    inside('osm_308828080.0:3',(770.308,546.75),[
        (769.945,545.814),(769.965,545.808),(769.986,545.8),
        (770.005,545.785),(770.018,545.766),(770.027,545.74),
        (770.031,545.714),(770.031,545.689),(770.026,545.643)])
    # No GSI pair on the quay. Follow the curve of the paved finger.
    inside('osm_307664399.0',(679.393,176.583),[
        (678.417,176.603),(678.399,176.413),(678.319,176.309)])
    # The quay has two separate doglegs. Keep their outer lips fixed.
    quay='osm_307664399.0'
    inside(quay,(586.349, 130.942),[(585.694, 130.132), (585.656, 130.148), (585.618, 130.144)],3)
    inside(quay,(581.438, 129.731),[(581.501, 130.765), (581.465, 130.777), (581.429, 130.808)],5)
    inside(quay,(579.734, 131.742),[(579.03, 131.09), (579.018, 131.109), (579.001, 131.119), (578.98, 131.12)],3)
    inside(quay,(559.865, 123.127),[(560.647, 122.428), (560.629, 122.398), (560.624, 122.355)],3)
    inside(quay,(560.952, 117.529),[(559.971, 117.409), (559.949, 117.388), (559.921, 117.37), (559.895, 117.348), (559.82, 117.31)],5)
    key='osm_403822729.0:0'
    if key not in by:return
    road=by[key]
    # Both GSI 2221 margins run south of the old building detour.
    # Return to the existing stair landing west of EPB_0272.
    rows=road['rows']
    start=next(i for i,r in enumerate(rows) if r[:2]==[669.261,451.372])
    anchors=np.array([
        (0,670.31,450.42,668.99,451.58),
        (2,669.722,449.833,668.973,450.685),
        (6,668.29,448.97,667.67,449.89),
        (10,667.026,448.21,666.522,449.187),
        (14,665.50,447.65,664.99,448.63),
        (20,663.38,446.88,662.89,447.86),
        (24,661.99,446.50,661.52,447.56),
        (27,661.26,446.60,660.96,448.03),
        (29,660.58,446.79,660.43,448.19)])
    for j,row in enumerate(rows[start:start+30]):
        assert not row[7]
        x,y,u,v=[np.interp(j,anchors[:,0],p) for p in anchors[:,1:].T]
        row[:]=section((x,y),(u,v),row[2])
    road['source']+=' / EPB_0272 GSI 2221, west transition estimated'
