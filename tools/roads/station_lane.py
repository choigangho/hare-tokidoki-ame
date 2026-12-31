"""Reconcile the N338 shopfronts and two different lane entrances east of road37."""
import numpy as np
from scipy.interpolate import CubicHermiteSpline, PchipInterpolator
from field import section

ORIGIN=np.array([127.03,37.78])
AXIS=np.array([1.,.438])
AXIS/=np.linalg.norm(AXIS)
BASIS=np.array([AXIS,[-AXIS[1],AXIS[0]]])


def plan(s,t):
    return np.round(ORIGIN+np.array([s,t])@BASIS,3).tolist()


def along(p):
    return (np.asarray(p)-ORIGIN)@BASIS.T


def follow(rows,col,curve):
    for row in rows:
        s=along(row[col:col+2])[0]
        row[col:col+2]=plan(s,float(curve(s)))
        row[8]=1


def north_shopfront(by):
    shop=by['road49:1']
    west=shop['rows']
    east=by['road49:0']['rows']
    cross=by['road49:0']['junction']
    # The N338 curves straddle a graph split. Use a single smooth
    # tangent through it and keep the surveyed cuts at the west tie.
    for col,trace in [
            (5,[(.4,4.285),(3.6,4.11),(6.8,3.98),(9.66,3.94),
                (11.64,4.01),(12.87,3.87),(14.53,3.68),(15.8,3.52),
                (17.32,3.32),(18.65,3.25),(19.37,3.21),(20.2,3.12),
                (21.75,3.21),(23.34,3.25),(24.76,3.41),(26.78,3.25)]),
            (3,[(0.,-4.19),(3.,-4.365),(6.,-4.505),(8.,-4.575),
                (10.,-4.74),(12.,-5.03),(16.,-5.01),(18.,-5.03),
                (20.,-4.78),(22.,-4.67),(24.,-4.64),(25.6,-4.65),(27.,-4.45)])]:
        tail=by['road37']['rows']
        a,b=[along(row[col:col+2]) for row in tail[16:14:-1]]
        knots=np.array([a,b,*trace])
        slope=PchipInterpolator(*knots.T).derivative()(knots[:,0])
        slope[1]=(b[1]-a[1])/(b[0]-a[0])
        slope[2:5]=(-.083,-.046,-.025) if col==5 else (-.064,-.052,-.036)
        curve=CubicHermiteSpline(*knots.T,slope)
        follow(tail[1:15]+west[1:],col,curve)
        tail[0][col:col+2]=west[-1][col:col+2]
    # The rail appears to jump at the shadow of a bicycle. The other
    # approach shows the drain continuing through the T junction.
    cross[3],cross[4]=west[1][3:5],west[1][5:7]
    cross[2]=plan(28.88,-4.15)
    cross[5],cross[6]=plan(27.98,3.32),plan(30.04,3.28)
    cross[0],cross[1]=plan(30.66,3.39),plan(31.14,-3.82)
    # Align the curb with the building corners, not the recessed door.
    west[1]=section(cross[3],cross[4],west[1][2])
    east[1]=section(cross[0],cross[1],east[1][2])
    follow(east[2:],3,CubicHermiteSpline([30.66,33.69,38.97,43.08],
                                         [3.39,3.75,4.29,4.75],[.16,.111,.104,.165]))
    # Return gradually to the original railway side behind the bikes.
    follow(east[2:-13],5,CubicHermiteSpline([31.14,34.4,36.73],
                                            [-3.82,-3.70,-3.45],[.025,.068,.088]))
    src='field: N338/335/326 shop corners and rail verge, N318 mouth / hidden approach estimated'
    shop['source']=src
    by['road49:0']['source']=src
    by['road37']['source']+=' / N338 sweep shared with road49'
    # N318: fit the front and return of the low left sill separately.
    # Its sunlit corner is worn away. Leave the right channel open and
    # take out the upstand gradually where B2411 cuts off the sightline.
    path=by['w958107797-1']
    z=path['rows'][1][2]
    rows=[section(cross[5],cross[6],z)]
    for a,b,c,d,h in [
            (28.01,3.397,30.00,3.365,z-.016),(28.02,3.80,29.85,3.79,3.679),
            (28.04,4.16,29.70,4.17,3.688),(28.08,4.72,29.68,4.69,3.69),
            (28.13,5.14,29.69,5.12,3.69),(28.18,5.64,29.7,5.54,3.69)]:
        rows.append(section(plan(a,b),plan(c,d),h))
    path.update(rows=path['rows'][:1]+rows+path['rows'][4:],
                source='field: N318 270/315 lip and toe, one panorama / gutter slope, back passage and return estimated',
                paved_strip=dict(first=3,last=7,side='left',fractions=[.504,.56,.57,.55,.477,.4],
                                 raised_m=[.097,.107,.109,.103,.052,0.]))
    parking_mouth(by)


def parking_mouth(by):
    # N311. The low fence divides the lane from the car spaces.
    west=by['road56']['rows']
    east=by['road56:rail']['rows']
    path=by['w958107647']
    z=west[0][2]
    # Both halves of the main road must touch precisely the same lip.
    left=plan(43.08,4.75)
    mid=plan(43.89,4.885)
    right=(2*np.array(mid)-left).round(3).tolist()
    curve=CubicHermiteSpline([38.97,43.08],[4.29,4.75],[.104,.165])
    follow(west[2:],5,curve)
    west[1][5:7]=left
    west[0][5:7]=mid
    east[-1]=west[0].copy()
    east[-2][5:7]=right
    start,end=along(right),along(east[1][5:7])
    arc=CubicHermiteSpline([start[0],45.8,end[0]],[start[1],5.208,end[1]],[.166,.18,.15])
    for row,s in zip(east[2:-2],np.linspace(end[0],start[0],14)[1:-1],strict=True):
        row[5:7]=plan(s,float(arc(s)))
    rows=[section(left,right,z,center=mid)]
    for a,b,c,d,h in [
            (43.11,5.27,44.69,5.42,3.75),(43.15,5.71,44.61,5.80,3.74),
            (43.19,6.09,44.5,6.1,3.73),(43.22,6.58,44.62,6.58,3.72),
            (43.31,7.32,44.86,7.32,3.70),(43.43,8.15,45.05,8.15,3.69),
            (43.51,8.84,45.09,8.84,3.69),(43.60,9.4,44.87,9.32,3.69),
            (43.77,10.04,44.68,9.81,3.70),(44.08,10.85,44.87,10.61,3.72),
            (44.40,11.73,45.14,11.48,3.67),(44.68,12.60,45.39,12.35,3.6)]:
        rows.append(section(plan(a,b),plan(c,d),h))
    path.update(rows=path['rows'][:1]+rows+path['rows'][10:],
                source='field: N311 alley and low parking curb / beyond van estimated')
    for key in ('road56','road56:rail'):
        by[key]['source']='field: N311 shop base and lane, rail side and grade estimated'
