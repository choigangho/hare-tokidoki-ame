"""Resolve conflicts between independent surveys without carving building footprints."""
import networkx as nx
import numpy as np
import shapely as sh
from shapely.ops import nearest_points

class Clearance:
    def __init__(self,buildings,margin=.24):
        self.margin=margin
        self.buildings=buildings
        self.solid=buildings.buffer(margin,join_style='mitre',mitre_limit=1.4)
        sh.prepare(self.solid)
        self.free=self.solid.buffer(.08,join_style='mitre')
        self.vertices=sh.get_coordinates(self.free.simplify(.05))
        self.moved={}

    def outside(self,p):
        k=tuple(np.round(p,3))
        if k not in self.moved:
            pt=sh.Point(p)
            if self.solid.contains(pt):
                pt=nearest_points(pt,self.free.boundary)[1]
            self.moved[k]=pt.coords[0]
        return self.moved[k]

    def divert(self,a,b):
        line=sh.LineString([a,b])
        if not self.solid.intersects(line):return [b]
        # Visibility graph near a blocked span. Penalise leaving its survey corridor.
        for radius in (5,12,25):
            x,y,u,v=line.bounds
            xx,yy=self.vertices.T
            candidates=self.vertices[(xx>x-radius)&(xx<u+radius)&(yy>y-radius)&(yy<v+radius)]
            pts=np.unique(candidates,axis=0)
            pts=np.vstack(([a,b],pts[~sh.contains_xy(self.solid,*pts.T)]))
            i,j=np.triu_indices(len(pts),1)
            dist=np.linalg.norm(pts[i]-pts[j],axis=1)
            close=dist<max(line.length+4,18)
            i,j,dist=i[close],j[close],dist[close]
            visible=~sh.intersects(self.solid,sh.linestrings(np.stack((pts[i],pts[j]),1)))
            dev=sh.distance(line,sh.points(pts))
            path=nx.Graph()
            path.add_nodes_from([0,1])
            path.add_weighted_edges_from(zip(i[visible],j[visible],(dist*(1+.09*(dev[i]+dev[j])))[visible]))
            if nx.has_path(path,0,1):
                return pts[nx.shortest_path(path,0,1,weight='weight')[1:]].tolist()
        raise ValueError((a,b))

    def route(self,path):
        if not self.solid.intersects(sh.LineString(path)):return path,False
        line=[self.outside(path[0])]
        for v in path[1:]:
            p=self.outside(v)
            if np.linalg.norm(np.subtract(p,line[-1]))>.003:line.extend(self.divert(line[-1],p))
        # A relocated survey vertex can create a hairpin within one obstacle.
        i=1
        while i<len(line)-1:
            a,b,c=np.array(line[i-1:i+2])
            if (b-a)@(c-b)<0 and not self.solid.intersects(sh.LineString([a,c])):
                del line[i]
            else:i+=1
        return line,True
