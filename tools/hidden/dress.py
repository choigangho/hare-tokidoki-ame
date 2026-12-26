# build.py 가 이어서 읽는다. 집, 숨은 길 안쪽, 덧댄 것, 나무, 걷는 바닥.
OPEN+= [rect(21.33,30.15,27.62,30.52), Polygon([gp(-.62,-.3),gp(.62,-.3),gp(.62,.3),gp(-.62,.3)])]

def closed_houses():
    H_=lambda *a,**k:house(G,obst,*a,**k)
    H_((23.9,4.8,28.5,9.2),.72,2,{'S':['Dl','ww'],'E':['.w','w.'],'W':['w.','.w'],'N':['..','w.']},axis='x',base=.4)
    H_((4.2,5.6,10.9,10.9),1.15,1,{'S':['wDb'],'E':['.s'],'W':['w.'],'N':['.s.']},axis='x',base=.8,mat='plaster')
    H_((34.7,14.3,40.3,19.2),5.15,2,{'W':['D.','lw'],'S':['bw','bb'],'E':['.w','w.'],'N':['s.','.w']},axis='y',base=4.8,mat='woodlight')
    H_((18.2,20.0,24.2,24.7),6.35,2,{'S':['lDw','www'],'E':['l.','.w'],'W':['.s','w.'],'N':['...','.s.']},axis='x',base=6.,h=2.65)
    H_((36.2,25.6,41.6,30.6),9.85,1,{'W':['.D'],'S':['bb'],'N':['w.'],'E':['..']},axis='x',base=9.5)
    H_((17.4,40.4,23.7,44.9),14.65,2,{'S':['.Dw','bw.'],'E':['w.','.w'],'W':['..','w.'],'N':['..','..']},axis='x',base=14.3,mat='plaster')
    H_((32.0,41.9,38.2,45.6),15.75,1,{'S':['bbw'],'E':['.D'],'W':['w.'],'N':['...']},axis='x',base=15.4,mat='woodlight')
    for b,z,n,ax in (((44.2,6.7,50.4,11.6),2.35,2,'x'),((-5.9,7.7,1.2,12.6),2.15,2,'x'),((-3.4,17.7,3.0,23.0),6.75,1,'y'),((45.4,17.7,51.4,23.3),7.55,2,'x'),((46.2,31.7,52.4,36.9),12.75,1,'x'),((-2.9,30.2,2.0,35.4),11.15,2,'y')):
        H_(b,z,n,{'S':['.bw','ww.'],'E':['w.','.w'],'W':['.w','w.'],'N':['...','...']},axis=ax,base=z-.5,lap=False,mat=['wood','plaster','woodlight'][int(b[0])%3])
    # 아래쪽 집들. 길에서는 지붕만 내려다보인다.
    for i,(x,y,w,d,n) in enumerate([(-9,-7.4,8,5.6,1),(1.5,-6.6,7.2,5.2,1),(11,-8.2,8.6,6,2),(22.5,-7.0,6.4,5.4,1),(31.2,-8.4,8,5.6,2),(42,-7.2,7.6,5.4,1),(-3,-17,8,6,2),(8,-18.5,7,6,1),(19,-18,9,6,2),(33,-19,7.6,6,1),(45,-18,8,6,2),(55,-9,8,6,1)]):
        z=float(nat(np.array(x+w/2),np.array(y+d/2)))-.6;H_((x,y,x+w,y+d),z,n,{'N':['w.w','.w.'],'S':['...'],'E':['w'],'W':['w']},axis='x' if i%3 else 'y',base=z-3,h=2.6,lap=False,mat='plaster' if i%2 else 'wood',tint=.9+.2*hsh(i))
    # 덧붙인 것: 문 위 처마, 실외기, 빗물받이 관
    canopy(G,(24.3,4.8),(26.0,4.8),(0,-1),3.0);canopy(G,(20.3,20.0),(22.1,20.0),(0,-1),8.55,.75);canopy(G,(34.7,17.0),(34.7,18.9),(-1,0),7.4,.7);canopy(G,(6.6,5.6),(8.7,5.6),(0,-1),3.4)
    for x,y,z,w in ((28.78,7.4,.6,'y'),(24.45,21.0,6.2,'y'),(17.95,22.6,6.2,'y'),(36.6,25.35,9.7,'x')):
        a,b=(.3,.8) if w=='y' else (.8,.3);G.box((x-a/2,y-b/2,z+.08),(x+a/2,y+b/2,z+.66),'plaster',.5);G.tube([(x,y,z+.37),(x+(.17 if w=='y' else 0),y-(.17 if w=='x' else 0),z+.37)],[.22,.22],'metal',10)
        obst.append((rect(x-a/2,y-b/2,x+a/2,y+b/2),z-.5,z+1.5))
    for x,y,z0,z1 in ((28.6,4.95,.3,6),(24.3,20.15,6,11.4),(34.6,14.4,4.8,10),(17.3,40.5,14.3,19.8)): G.tube([(x,y,z0),(x,y,z1)],.04,'metal',6)
    # 빈집: 덧문이 닫혔고 툇마루만 바다를 본다
    H_((14.9,29.9,19.8,33.5),11.75,1,{'S':['SbS'],'E':['.S'],'W':['s.'],'N':['.s.']},axis='x',base=11.1,h=2.5,pitch=.5,over=.75)
    G.box((15.2,29.05,11.55),(19.5,29.85,11.62),'woodlight',.5)
    for x in (15.4,17.35,19.3): G.box((x-.05,29.1,11.1),(x+.05,29.2,11.55),'wood',.6)
    obst.append((rect(15.2,29.05,19.5,29.9),10.5,13))

def shell(b,z0,z1,ops,mat,inner,sub=.5):
    x0,y0,x1,y1=b
    for k,(p,q,o) in {'S':((x0,y0),(x1,y0),(0,-1)),'N':((x0,y1),(x1,y1),(0,1)),'W':((x0,y0),(x0,y1),(-1,0)),'E':((x1,y0),(x1,y1),(1,0))}.items():
        panel(G,p,q,z0,z1,o,ops.get(k,[]),mat,.13,inner,obst,sub)

def stair_fill(s,z0,mat='wood'):
    e=[0,*s.edges,s.t[-1]]
    for a,b in zip(e,e[1:]):
        if b-a<.02: continue
        z=float(s.height((a+b)/2)[0])-.03
        if z>z0+.05:
            p,q=s.pt(a,.5),s.pt(b,.5);G.obox(p,q,float(np.hypot(*(s.pt(a,0)-s.pt(a,1)))),z0,z,mat,.6,.9)

def house_A():
    """뒤집힌 집. 윗골목에서는 다리를 건너 들어가는 단층집, 아랫골목에서는 축대 위 이층집."""
    a=A1Z;b=A0Z
    shell(A,b-.12,a-.13,{'S':[(.8,2.5,b+.55,b+2.05,'gate'),(3.0,4.7,b+.55,b+2.05,'gate')],'N':[(.75,1.6,b-.05,b+1.72,'door')],'W':[(2.6,3.6,b+1.2,b+1.9,'w')],'E':[(1.,2.,b+1.1,b+1.8,'w')]},'wood','plaster')
    shell(A,a-.13,a+2.6,{'S':[(.7,3.0,a+.38,a+2.05,'gate'),(3.4,5.4,a+.38,a+2.05,'gate')],'N':[(2.72,3.72,a-.1,a+1.98,'door'),(4.5,5.9,a+.9,a+1.9,'l'),(.6,1.7,a+.9,a+1.9,'l')],'W':[(1.6,3.2,a+.9,a+1.95,'w')],'E':[(4.9,5.7,a+1.3,a+1.9,'w')]},'woodlight','plaster')
    roof(G,*A,a+2.6,'x',.45,.7)
    x0,y0,x1,y1=A
    G.box((x0-.05,y0-.05,b-.3),(x1+.05,y1+.05,b-.02),'concrete',.6)
    for p,q,o in (((x0,y0),(x1,y0),(0,-1)),((x0,y1),(x1,y1),(0,1))): G.obox(np.array(p)+np.array(o)*.04,np.array(q)+np.array(o)*.04,.09,a-.2,a-.02,'wood',.8)
    # 다리
    for i in range(9):
        y=15.32+i*.2;G.box((17.05,y,5.9),(18.55,y+.185,5.985+.006*hsh(i)),'woodlight',.8,.9+.2*hsh(i,1))
    for x in (17.15,18.45): G.box((x-.06,15.3,5.72),(x+.06,17.1,5.9),'wood',.7);rail(G,[(x,15.45),(x,16.75)],[5.98,5.98],.8,'wood',2,.65,.03);obst.append((rect(x-.05,15.45,x+.05,16.7),5.5,7.5))
    canopy(G,(17.0,15.3),(18.6,15.3),(0,1),8.25,.75,'roof')
    G.box((18.33,15.21,a),(19.25,15.25,a+1.97),'wood',.6)          # 반쯤 밀어 둔 문
    stair_fill(stA,b)
    # 위층: 낮은 상, 방석, 부엌, 난간
    G.box((16.2,11.2,a+.30),(17.6,12.1,a+.35),'wood',.5);[G.box((x-.04,y-.04,a),(x+.04,y+.04,a+.3),'wood',.5) for x in (16.3,17.5) for y in (11.3,12.)];obst.append((rect(16.2,11.2,17.6,12.1),a-.2,a+1))
    for x,y in ((15.8,11.6),(18.05,11.7),(16.9,10.75)): G.box((x-.25,y-.25,a),(x+.25,y+.25,a+.07),'red',.4)
    G.box((14.75,12.9,a),(15.35,15.1,a+.82),'plaster',.5);G.box((14.75,12.9,a+.82),(15.4,15.1,a+.86),'metal',.5);obst.append((rect(14.7,12.9,15.4,15.2),a-.2,a+1))
    rail(G,[(20.15,13.95),(20.15,10.15),(21.25,10.15)],[a]*3,.8,'wood',2,.6,.025)
    obst.append((LineString([(20.16,13.95),(20.16,10.16),(21.3,10.16)]).buffer(.05),a-.3,a+1))
    G.obox((18.9,15.17),(18.9,13.9),.1,a,a+2.5,'plaster',.5);obst.append((rect(18.83,13.9,18.97,15.2),a-.2,a+1))
    # 아래층: 선반이 뒷문을 가린다. 문틈으로 빛이 샌다.
    for z in (.05,.6,1.15,1.7): G.box((16.55,13.2,b+z),(16.95,15.1,b+z+.035),'wood',.5)
    for y in (13.22,14.1,15.06): G.box((16.55,y,b),(16.95,y+.04,b+1.75),'wood',.6)
    obst.append((rect(16.55,13.2,16.95,15.2),b-.3,b+1.5))
    for i in range(11):
        z=[.085,.635,1.185][i%3];y=13.4+.155*i;h=.18+.22*hsh(i);G.tube([(16.75,y,b+z),(16.75,y,b+z+h)],[.07,.05+.03*hsh(i,3)],['plaster','red','metal'][i%3],8,True)
    for x,y,w,h in ((15.0,12.4,.55,.45),(15.05,12.95,.45,.35),(15.0,12.42,.42,.8),(18.2,14.6,.7,.5),(19.2,14.7,.5,.62)): G.box((x,y,b+(h-.4 if h==.8 else 0)),(x+w,y+w*.8,b+h),'woodlight',.4,.8+.4*hsh(x,y));obst.append((rect(x,y,x+w,y+w*.8),b-.3,b+1))
    G.box((17.2,9.5,b+.62),(19.3,10.1,b+.68),'wood',.5);[G.box((x,y,b),(x+.05,y+.05,b+.62),'wood',.6) for x in (17.25,19.2) for y in (9.55,10.0)];obst.append((rect(17.2,9.45,19.3,10.1),b-.3,b+1))
    LAMPS.append((18.0,12.2,b+2.1,3.2));bulb(18.0,12.2,b+2.1,a-.25)
    LAMPS.append((16.9,11.7,a+2.0,1.6));bulb(16.9,11.7,a+2.0,a+2.55)

def bulb(x,y,z,zc): G.tube([(x,y,zc),(x,y,z+.1)],.008,'dark',4);G.tube([(x,y,z+.12),(x,y,z+.05)],[.04,.15],'metal',10);G.tube([(x,y,z+.05),(x,y,z-.05)],[.03,.045],'lamp',8,True)

def house_B():
    """위길집. 앞은 위길의 평범한 집, 맨 아래층은 묻힌 골목을 보는 옛 앞면."""
    x0,y0,x1,y1=B
    shell(B,B0-.1,B1-.13,{'S':[(1.8,2.8,B0-.1,B0+1.95,'door'),(3.3,5.4,B0+.75,B0+1.95,'open'),(.35,1.45,B0+.85,B0+1.9,'open')]},'wood','plaster')
    shell(B,B1-.13,B2-.13,{'S':[(1.4,2.6,11.65,12.45,'w'),(3.4,4.6,11.65,12.45,'w')]},'wood','plaster')
    shell(B,B2-.13,B2+2.5,{'S':[(.6,2.4,B2+.4,B2+2.0,'gate'),(2.9,4.6,B2+.4,B2+2.0,'gate')],'N':[(2.6,3.6,B2-.15,B2+1.98,'door'),(.5,2.0,B2+.8,B2+1.95,'l'),(4.2,5.5,B2+.8,B2+1.95,'l')],'W':[(2.,3.4,B2+.9,B2+1.9,'w')],'E':[(1.9,3.3,B2+.9,B2+1.9,'w')]},'woodlight','plaster')
    roof(G,*B,B2+2.5,'x',.45,.65)
    G.box((x0-.05,y1,12.2),(x1+.05,36.5,12.78),'concrete',.6);canopy(G,(23.7,y1),(25.5,y1),(0,1),B2+2.15,.7)
    stair_fill(stB1,B0);stair_fill(stB2,B1)
    canopy(G,(21.45,30.42),(27.6,30.42),(0,-1),B0+2.35,.85,'roof')
    for p,q in (((22.68,31.2),(22.68,34.4)),): rail(G,[p,q],[B1,B1],.8,'wood',2,.7,.025);obst.append((LineString([p,q]).buffer(.05),B1-.2,B1+1))
    rail(G,[(21.6,31.22),(22.68,31.22)],[B1]*2,.8,'wood',2,.7,.025);obst.append((LineString([(21.5,31.22),(22.7,31.22)]).buffer(.05),B1-.2,B1+1))
    rail(G,[(26.36,35.0),(26.36,31.15)],[B2]*2,.8,'wood',2,.7,.025);obst.append((LineString([(26.36,31.2),(26.36,34.95),(27.5,34.95)]).buffer(.05),B2-.2,B2+1));rail(G,[(26.36,34.95),(27.4,34.95)],[B2]*2,.8,'wood',2,.7,.025)
    # 가장 아래 방: 뒤집힌 집과 같은 상, 같은 방석 셋. 등이 켜져 있다.
    z=B0;G.box((24.3,32.2,z+.30),(25.7,33.1,z+.35),'wood',.5);[G.box((x-.04,y-.04,z),(x+.04,y+.04,z+.3),'wood',.5) for x in (24.4,25.6) for y in (32.3,33.)];obst.append((rect(24.3,32.2,25.7,33.1),z-.2,z+1))
    for x,y in ((26.1,32.7),(23.85,32.6),(25.0,33.55)): G.box((x-.25,y-.25,z),(x+.25,y+.25,z+.07),'red',.4)
    G.tube([(25.0,32.65,z+.35),(25.0,32.65,z+.45)],[.05,.045],'plaster',10,True)
    for q in (.1,.7,1.3): G.box((26.0,35.1,z+q),(27.3,35.5,z+q+.04),'wood',.5)
    obst.append((rect(26.0,35.1,27.4,35.6),z-.2,z+1))
    LAMPS.append((25.0,32.7,z+2.0,6.5));bulb(25.0,32.7,z+2.0,B1-.25)
    z=B1;G.box((24.0,30.7,z),(25.6,31.2,z+.9),'woodlight',.5);obst.append((rect(24,30.6,25.6,31.2),z-.2,z+1))
    for i,(x,y) in enumerate(((23.4,31.0),(25.55,35.15),(24.9,35.2))): G.box((x-.28,y-.24,z),(x+.28,y+.24,z+.35+.2*hsh(i)),'plaster',.4,.8);obst.append((rect(x-.28,y-.24,x+.28,y+.24),z-.2,z+1))
    LAMPS.append((24.4,32.8,z+2.1,1.6));bulb(24.4,32.8,z+2.1,B2-.25)
    z=B2;G.box((22.0,30.8,z),(22.5,33.2,z+.75),'wood',.5);obst.append((rect(21.9,30.7,22.5,33.2),z-.2,z+1))
    LAMPS.append((24.2,33.0,z+2.0,1.2))

def door(name,p,q,z,h,mat='wood',hint=''):
    """안에서만 열리는 문. 밀면 p 를 축으로 돈다."""
    p=np.array(p,float);q=np.array(q,float);g=Geo();L=np.hypot(*(q-p));d=(q-p)/L
    n=max(3,int(L/.16))
    for i in range(n): a=p+d*L*(i+.04)/n;b=p+d*L*(i+.96)/n;g.obox(a,b,.035,z+.04,z+h-.03*hsh(i,L),mat,2.,.85+.3*hsh(i,2))
    for k in (.18,.75): g.obox(p,q,.07,z+h*k,z+h*k+.09,'woodlight',2.)
    GATES.append(dict(name=name,p=[*p,z],q=[*q,z],h=h,geo=g))
    obst.append((LineString([p,q]).buffer(.08),z-.4,z+h,len(GATES)))

def fences():
    # 길이 높은 쪽인 자리에는 쇠난간
    skip=unary_union([Point(17.8,16.8).buffer(.95),rect(8.5,31.8,11.5,34.4),Point(33.9,29.6).buffer(.75),Point(24.6,36.4).buffer(.9),rect(40.6,3.2,42.8,5.),rect(33,3.8,42,5.4)])
    fx=[i for i in range(2)]
    for w in WALLS:
        s=w['r']['strip'];n=w['r']['name']
        if w['run'][0][5]!=-1 or w['h']<.75 or w['r']['under'] or 'pts' not in w: continue
        if not(s is not None or n in('F1','F2','전망터')) or n in('E 어귀',): continue
        p=w['pts']-w['nr']*.10;z=w['zt'];ok=np.array([not skip.contains(Point(a)) for a in p]) & (w['zt']-w['zb']>.6)
        if n=='산허리길': t,u=s.at(p[:,0],p[:,1]);i=np.interp(t,s.t,s.idx);ok&=~((i>8.5)&(u>.5))
        i=0
        while i<len(p):
            j=i
            while j<len(p) and ok[j]: j+=1
            if j-i>=4:
                rail(G,p[i:j],z[i:j]+.06,.82)
                for q in range(i,j-1): obst.append((LineString(p[q:q+2]).buffer(.04),z[q:q+2].min()-.5,z[q:q+2].max()+1))
            i=j+1
    # 위길 담: 이 뒤에 빈집 마당이 있다
    t0,t1=np.interp([8.42,10.35],west.idx,west.t);p,z=west.edge('R',t0,t1,.16);z=np.maximum.accumulate(z)
    for i in range(len(p)-1): G.obox(p[i],p[i+1],.16,(z[i]-.6,z[i+1]-.6),(z[i]+1.5,z[i+1]+1.5),'plaster',.5);G.obox(p[i],p[i+1],.42,(z[i]+1.5,)*2 if 0 else (z[i]+1.5,z[i+1]+1.5),(z[i]+1.58,z[i+1]+1.58),'roof',.5)
    ribbon(G,p,z+1.58,.2,.1,'roof');obst.append((LineString(p).buffer(.1),8,16))
    door('판자문',tuple(GP),tuple(GQ),GZ,1.75)
    for q in (GP+GT*.08,GQ-GT*.08): G.obox(q-GT*.07,q+GT*.07,.14,GZ-.6,GZ+1.95,'wood',.6)
    G.obox(GQ-GT*.3,GP+GT*.3,.5,GZ+1.92,GZ+2.0,'roof',.5)
    t0,t1=np.interp([7.86,8.17],west.idx,west.t);p,z=west.edge('R',t0,t1,.08);G_=[(p[k],p[k+1],float(z[k])) for k in range(len(p)-1)]
    for a,b,h in G_: G.obox(a,b,.12,h-.5,h+1.35,'plaster',.5);G.obox(a,b,.36,h+1.35,h+1.43,'roof',.5)
    obst.append((LineString(p).buffer(.08),8,16))
    # 빨래터 살문. 길에서는 들여다보이기만 한다.
    z=.36;x=35.3
    while x<41.3: G.box((x-.02,4.98,z),(x+.02,5.02,z+1.55),'wood',2.,skip='b');x+=.14
    for h in (.12,1.4): G.box((35.2,4.97,z+h),(41.35,5.03,z+h+.07),'woodlight',.8)
    door('살문',(41.35,4.72),(42.4,4.62),.2,1.75)
    for q in ((41.3,4.75),(42.46,4.6)): G.box((q[0]-.07,q[1]-.07,-.3),(q[0]+.07,q[1]+.07,2.15),'wood',.6)
    G.obox((41.1,4.78),(42.66,4.58),.5,2.15,2.23,'roof',.5)
    door('위길집 문',(24.12,35.66),(25.08,35.66),B2,1.93,'woodlight')
    # 우물 앞뜰 낮은 블록담, 텃밭 울타리
    for a,b,z,h in (((25.1,19.2),(27.6,19.35),5.6,.55),((34.0,13.7),(40.9,13.7),5.0,.7),((3.8,5.1),(6.4,5.1),1.0,.9),((8.9,5.1),(11.4,5.1),1.0,.9),((12.7,4.25),(16.0,4.15),.55,.9),((17.6,4.1),(22.4,4.0),.55,.9)):
        G.obox(a,b,.12,z-.2,z+h,'concrete',.5);G.obox(a,b,.17,z+h,z+h+.06,'cap',.6);obst.append((LineString([a,b]).buffer(.08),z-1,z+2))
    rail(G,[(14.9,26.15),(17,26.1),(21.3,26.4),(27.6,26.95)],[11.2]*4,.75,'wood',2,1.2,.035)
    p=top['poly'].buffer(-.15).exterior;q=np.array([p.interpolate(v).coords[0] for v in np.linspace(0,p.length,40)]);q=q[~((q[:,0]>37.4)&(q[:,1]<49.9))];q=q[np.argsort(-np.arctan2(q[:,0]-35.0,-(q[:,1]-50.5)))];q=q[q[:,1]<50.0] if False else q

def under_things():
    # 빨래터: 물받이 돌통, 앉는 돌, 반쯤 덮은 지붕
    z=-.62;G.box((36.4,8.6,z),(39.3,10.1,z+.42),'stone',.5,skip='t');G.box((36.55,8.75,z+.05),(39.15,9.95,z+.33),'water',.4)
    for a,b in (((36.4,8.6),(39.3,8.75)),((36.4,9.95),(39.3,10.1)),((36.4,8.6),(36.55,10.1)),((39.15,8.6),(39.3,10.1))): G.box((*a,z+.3),(*b,z+.44),'cap',.5)
    obst.append((rect(36.35,8.55,39.35,10.15),z-1,z+1.5))
    for i,(x,y) in enumerate(((37.0,8.2),(37.9,8.15),(38.8,8.2))): G.box((x-.28,y-.17,z),(x+.28,y+.17,z+.12),'step',.4,.95+.1*i)
    for x in (36.1,39.8):
        for y in (8.3,11.0): G.box((x-.06,y-.06,z),(x+.06,y+.06,z+2.5),'wood',.6,skip='tb');obst.append((rect(x-.07,y-.07,x+.07,y+.07),z-1,z+2))
    roof(G,36.1,8.3,39.8,11.0,z+2.5,'x',.4,.45)
    G.tube([(35.9,10.6,-.1),(36.5,9.8,-.03)],[.07,.07],'woodlight',8);  # 대나무 홈통
    G.tube([(36.5,9.8,-.03),(36.62,9.62,-.28)],[.025,.04],'water',6)
    for x,y,h in ((35.0,8.3,.5),(35.1,7.6,.36),(40.7,8.6,.42)): G.tube([(x,y,z),(x,y,z+h)],[.17,.2],'woodlight',12,True);obst.append((Point(x,y).buffer(.18),z-1,z+1))
    # 우물: 둥근 돌테, 살 뚜껑, 작은 지붕
    a=np.linspace(0,2*np.pi,17);zt=6.32
    for i in range(16):
        c=lambda r,t,z:(WX+r*np.cos(t),WY+r*np.sin(t),z);o=((np.cos(a[i]+.2),np.sin(a[i]+.2),0))
        G.quad(c(.72,a[i],5.5),c(.72,a[i+1],5.5),c(.70,a[i+1],zt),c(.70,a[i],zt),'stone',o,.4,.9+.2*hsh(i));G.quad(c(.70,a[i],zt),c(.70,a[i+1],zt),c(.50,a[i+1],zt),c(.50,a[i],zt),'cap',(0,0,1),.4)
        for u,v in ((5.0,5.45),(5.45,5.9),(5.9,zt)): G.quad(c(.50,a[i],u),c(.50,a[i+1],u),c(.50,a[i+1],v),c(.50,a[i],v),'stone',(-o[0],-o[1],0),.4,.8+.3*hsh(i,u))
    for i in range(7): y=WY-.45+i*.15;l=np.sqrt(max(.02,.66**2-(y-WY)**2));G.box((WX-l,y-.028,zt+.01),(WX+l,y+.028,zt+.05),'woodlight',.8)
    obst.append((Point(WX,WY).buffer(.74),5,7.5))
    for s in (-1,1): G.box((WX+s*.95-.05,WY-.05,5.6),(WX+s*.95+.05,WY+.05,7.9),'wood',.6);obst.append((Point(WX+s*.95,WY).buffer(.08),5,7.5))
    roof(G,WX-.95,WY-.55,WX+.95,WY+.55,7.9,'x',.55,.25)
    G.poly(Point(WX,WY).buffer(.8),2.975,'water',cell=.3)
    # 쇠살 덮개
    for x,y,r,zc in GRATES:
        z=float(H(np.array(x),np.array(y)))+.03
        s=main1 if (x,y)==GRATES[0][:2] else None
        if s is not None: z=float(s.z(np.array([x]),np.array([y]))[0])+.02
        R_=r+.02
        for k in (-1,1): G.box((x-R_-.08,y+k*R_-.09,z-.35),(x+R_+.08,y+k*R_+.09,z+.02),'concrete',.6);G.box((x+k*R_-.09,y-R_-.08,z-.35),(x+k*R_+.09,y+R_+.08,z+.02),'concrete',.6)
        zc_=float(3.6 if y<16 else 4.0 if y<20 else 10.1)
        for k in (-1,1): G.box((x-R_-.45,y+k*(R_+.2)-.24,zc_-.16),(x+R_+.45,y+k*(R_+.2)+.24,zc_),'stone',.5);G.box((x+k*(R_+.2)-.24,y-R_,zc_-.16),(x+k*(R_+.2)+.24,y+R_,zc_),'stone',.5)
        for i in range(9): u=x-R_+(i+.5)*2*R_/9;G.box((u-.012,y-R_,z-.03),(u+.012,y+R_,z+.012),'metal',2.)
        for k,(u,v) in enumerate(((1,0),(-1,0),(0,1),(0,-1))): 
            zz=float(3.6 if y<16 else 4.0 if y<20 else 10.1);p=np.array([x+u*r,y+v*r]);q=np.array([-v,u])*r
            G.quad((*(p-q),zz-.1),(*(p+q),zz-.1),(*(p+q),z-.02),(*(p-q),z-.02),'stone',(-u,-v,0),.4,.9)
    G.box((21.35,30.2,5.7),(27.65,30.56,B0-.005),'step',.5);G.box((13.6,15.25,2.6),(22.2,15.52,3.245),'concrete',.6)
    # 묻힌 골목: 천장을 받친 통나무, 등, 뒤집힌 갈림길
    for i,x in enumerate((15.3,17.0,18.6,20.9,22.6,24.4,27.0)):
        y0=27.75 if x<16 else 27.6;y1=30.3 if x<21.4 else 30.25;zc=float(old['ceil'](np.array([x]),np.array([28.8]))[0])-.12
        G.tube([(x,y0-.5,zc-.35),(x+.1*hsh(i),(y0+y1)/2,zc-.02),(x,y1+.1,zc)],[.13,.14,.12],'wood',8)
        zf=float(oldz(np.array([x]),0)[0]);G.tube([(x,y0+.12,zf-.1),(x+.05,y0+.05,zc-.2)],[.12,.10],'wood',8);obst.append((Point(x,y0+.12).buffer(.12),zf-1,zf+2))
    lampshade(G,21.62,30.36,B0+2.9,(-.1,-.75));LAMPS.append((21.52,29.6,B0+2.75,7.))
    for z,m in ((0,1),(1,1)): pass
    G.obox((21.6,27.75),(24.9,27.5),.34,5.9,6.32,'step',.5);obst.append((LineString([(21.6,27.75),(24.9,27.5)]).buffer(.17),5,7))
    for x,h in ((26.7,.75),(23.0,.55)): G.tube([(x,30.05,6.1),(x,30.05,6.1+h)],[.2,.24],'woodlight',12,True);obst.append((Point(x,30.05).buffer(.22),5.5,7.5))
    signpost(19.25,30.75,6.42);signpost(31.05,19.85,5.5)
    pole(G,obst,28.75,20.05,5.5,7.4,((.8,.6),(.8,.6)),(.55,-.5,3.2));LAMPS.append((29.3,19.55,8.6,2.2))
    ribbon(G,[(18.6,31.1),(18.7,31.1)],6.4,.1,.1,'cap')
    # 꺼진 자리: 고인 물과 뿌리길 밑을 받친 막돌
    G.poly(Polygon([(10.0,28.6),(10.9,27.9),(11.9,28.0),(12.3,28.6),(11.4,29.0),(10.7,29.6)]),6.93,'water',cell=.4)
    t=np.linspace(.15,ramp.t[-1]*.97,40);p,z=ramp.edge('L',t[0],t[-1],0,.35);d=np.gradient(p,axis=0);d/=np.hypot(*d.T)[:,None]
    wall(G,p,np.full(len(p),6.7),z-.02,np.column_stack([-d[:,1],d[:,0]]),'rough',0.,77)
    q,_=ramp.edge('R',t[0],t[-1],.75,.35);e,_=ramp.edge('R',t[0],t[-1],0,.35)
    for i in range(len(q)-1): G.quad((*e[i],z[i]-.03),(*e[i+1],z[i+1]-.03),(*q[i+1],z[i+1]+.1),(*q[i],z[i]+.1),'earth',(0,0,1),.4)
    for k,e in enumerate(ramp.edges):   # 단마다 뿌리 하나
        a,b=ramp.pt(e,-.15),ramp.pt(e,1.2);z0=float(ramp.height(e+.05)[0]);m=(a+b)/2+ (ramp.pt(min(e+.1,ramp.t[-1]),.5)-ramp.pt(e,.5))*(hsh(k)-.3)
        G.tube([(*a,z0-.12),(*m,z0-.015),(*b,z0+.10),(*(b+(b-a)*.28),z0+.16+.2*hsh(k,2))],[.045,.06+.03*hsh(k,1),.055,.03],'bark',7)
    for k,e in enumerate(trod.edges):
        if k%2: continue
        a,b=trod.pt(e,-.5),trod.pt(e,1.4);z0=float(trod.height(e+.05)[0]);G.tube([(*a,z0-.1),(*(a*.5+b*.5),z0-.01),(*b,z0-.08)],[.03,.05+.03*hsh(k),.03],'bark',6)

def tunnel_lamps():
    # 굴에 남은 알전구. 밝히려는 것이 아니라 다음 굽이를 알려 준다.
    for s,t,i in ((arch,.93,.55),(up,.42,.5),(up2,.62,.45),(down,.45,.5)):
        t*=s.t[-1];x,y=s.pt(t,.28 if s.channel>=0 else .72);z=float(s.topt(t,.3))-.22;LAMPS.append((x,y,z,i));G.tube([(x,y,z+.3),(x,y,z+.05)],.012,'dark',5);G.tube([(x,y,z+.05),(x,y,z-.04)],[.02,.035],'lamp',8,True)

def signpost(x,y,z): G.box((x-.13,y-.13,z-.1),(x+.13,y+.13,z+1.25),'stone',.5,1.1);G.box((x-.1,y-.1,z+1.25),(x+.1,y+.1,z+1.33),'stone',.5,1.1);obst.append((rect(x-.14,y-.14,x+.14,y+.14),z-1,z+2))

def plants():
    n=lambda x,y:float(H(np.array(float(x)),np.array(float(y))))
    # 꺼진 자리의 녹나무: 줄기 밑이 마당보다 4m 넘게 낮다. 길에서는 잎만 보인다.
    tree(G,obst,11.75,29.35,6.75,11.8,4.3,5,(-.5,-1.0),.46)
    for k in range(9):
        a=k*.7;r=1.1+.5*hsh(k);G.tube([(11.75+.4*np.cos(a),29.35+.4*np.sin(a),7.5),(11.75+r*np.cos(a),29.35+r*np.sin(a),6.95),(11.75+1.9*r*np.cos(a+.2),29.35+1.9*r*np.sin(a+.2),6.72)],[.16,.10,.04],'bark',7)
    T=[ # 집을 못 앉힌 급한 자리, 물가, 축대 뒤에만 선다
      (36.2,52.9,8.5,2.6,.2,'pine'),(26.6,33.3 if 0 else 52,7,2.6,.17,'b'),(20,50.5,8,2.8,.18,'b'),(9.5,43.5,7.5,2.7,.17,'b'),(7.4,38.2,7,2.5,.16,'b'),(15.2,48.5,7.5,2.6,.16,'b'),(26.6,45,6.4,2.2,.14,'b'),(29.6,46.6,7,2.4,.15,'b'),
      (36.2,34.2,6.2,2.2,.15,'b'),(38.6,34.0,5,1.7,.12,'b'),(43.8,27.5,7,2.4,.16,'b'),(33.7,21.6,5.6,1.9,.13,'b'),(42.6,14.2,6.4,2.2,.15,'b'),(12.4,13.2,5.6,2.0,.14,'b'),(12.0,22.6,5.8,2.1,.14,'b'),(14.8,21.4,4.6,1.6,.11,'b'),
      (2.6,26.6,6.5,2.3,.15,'b'),(44.2,40.2,7.6,2.7,.18,'b'),(47,45,8,2.9,.19,'b'),(42.8,52.5,7,2.5,.16,'b'),(31.2,54.5,8,2.7,.17,'pine'),(3.2,41,8,2.9,.18,'b'),(-3,44,8,3,.18,'b'),(5,50,8.5,3.1,.2,'b'),(12,55,8.5,3.1,.2,'b'),(24,57,9,3.2,.2,'b'),(40,59,9,3.2,.2,'b'),(50,53,8.5,3.1,.2,'b'),(56,44,8.5,3.1,.2,'b'),(57,28,7.5,2.8,.18,'b'),(56,15,7,2.6,.17,'b'),(-9,26,7.5,2.8,.18,'b'),(-9,38,8,3,.19,'b'),(-10,15,6.5,2.4,.16,'b'),(33,62,9,3.3,.2,'b'),(16,63,9,3.3,.2,'b'),(1,60,9,3.3,.2,'b'),(49,62,9,3.3,.2,'b')]
    for i,(x,y,h,c,r,k) in enumerate(T):
        z=n(x,y);g=np.array([n(x+.5,y)-n(x-.5,y),n(x,y+.5)-n(x,y-.5)]);tree(G,obst if 0<x<46 and y<54 else None,x,y,z,h,c,i+11,tuple(np.clip(-g*.9,-1.1,1.1)),r,'pine' if k=='pine' else 'broad',.1,'leaf' if i%3 else 'leaf2')
    for i,(x,y,r) in enumerate([(13.2,14.2,.55),(23.6,13.4,.7),(25.4,12.6,.6),(27.4,11.6,.65),(28.6,12.6,.5),(33.2,16.4,.6),(33.4,8.9,.5),(43.2,9.4,.6),(12.2,20.6,.6),(9.4,23.6,.7),(8.2,26.2,.6),(16.4,26.9,.4),(21.0,28.9,.4),(20.4,34.8,.5),(16.2,34.5,.45),(27.4,28.6,.55),(26.2,27.3,.35),(29.0,25.2,.7),(29.4,28.4,.7),(28.8,32.6,.7),(35,23.2,.6),(37.8,23.0,.7),(34.7,33.2,.6),(40.4,33.4,.6),(15,40.6,.7),(14.9,44.2,.6),(20.6,46.8,.7),(26.2,41.6,.8),(28.6,42.2,.7),(30.2,43.7,.6),(43.6,36,.7),(44.6,48,.7),(1.8,15,.7),(7.4,13.6,.8),(9.6,14.6,.7),(3.6,14.8,.6),(6.2,17.0,.7),(12.7,8.0,.4),(22.3,7.6,.45),(30.2,24.4,.4)]):
        if any(r_['walk'] and r_['ground'] and r_['name'] not in('빈집 마당','우물 앞뜰') and r_['poly'].distance(Point(x,y))<r*.7 for r_ in R): continue
        bush(G,x,y,n(x,y),r,i+200,'leaf2' if i%2 else 'leaf')
        if r_name(x,y) in('빈집 마당','우물 앞뜰'): obst.append((Point(x,y).buffer(r*.6),n(x,y)-1,n(x,y)+2))
    # 석축틈 위로 늘어진 덩굴, 꺼진 자리 가장자리 풀
    for k in range(9): leaves(G,(14.2+k*.95+(.5 if k>3 else 0),16.55,5.35-.25*hsh(k)),.34,130,'leaf2',400+k,.05,.9)
    for k in range(10): a=.5+k*.55;leaves(G,(11.7+2.75*np.cos(a),29.4+2.8*np.sin(a),11.1),.4,130,'leaf',420+k,.06,.7)
    # 전봇대와 전선. 길이 꺾이는 자리에 선다.
    P=[(28.75,20.05,12.9)]
    for x,y,h in ((29.0,4.4,7.6),(4.0,23.6,7.2),(9.9,35.0 if 0 else 35.7,7.4),(28.3,38.9,7.2),(34.3,25.9,7.)):
        z=n(x,y);pole(G,obst,x,y,z,h,((.8,.3),(.8,.3)),(.5,.4,3.4) if x<12 else None);P.append((x,y,z+h))
    o=[1,0,5,4,3,2]
    for a,b in zip(o,o[1:]):
        for s in (-.55,0,.55):
            for dz in (-.45,-1.0): wire(G,(P[a][0]+s*.9,P[a][1]+s*.35,P[a][2]+dz),(P[b][0]+s*.9,P[b][1]+s*.35,P[b][2]+dz),.5)
    # 전망터 걸상
    G.box((35.6,50.9,19.9+.4),(37.4,51.3,20.36),'woodlight',.5);[G.box((x,50.95,19.9),(x+.12,51.25,20.3),'concrete',.5) for x in (35.8,37.1)];obst.append((rect(35.6,50.9,37.4,51.3),19,21))
def r_name(x,y): 
    for r in R:
        if r['ground'] and r['poly'].contains(Point(x,y)): return r['name']

def sea():
    G.quad((-400,-900,-12.6),(500,-900,-12.6),(500,-44,-12.6),(-400,-44,-12.6),'sea',(0,0,1),60)
    for cx,cy,w,h in ((-120,-420,130,34),(60,-520,170,46),(230,-430,120,30),(-10,-330,50,14)):
        n=24;X=np.linspace(-1,1,n+1);p=lambda u:h*(1-u*u)**.8*(.7+.3*np.sin(u*7+cx))
        for i in range(n): a,b=X[i],X[i+1];G.quad((cx+a*w,cy,-13),(cx+b*w,cy,-13),(cx+b*w*.94,cy-25,-13+p(b)),(cx+a*w*.94,cy-25,-13+p(a)),'far',(0,1,.3),99)

# ================================================================ 걷는 바닥
def walkmap(S=.1):
    x0,y0,x1,y1=-1,0.6,46,54;nx,ny=int((x1-x0)/S),int((y1-y0)/S);X,Y=np.meshgrid(x0+(np.arange(nx)+.5)*S,y0+(np.arange(ny)+.5)*S);x,y=X.ravel(),Y.ravel()
    Ls=[]  # (칸, 높이, 천장)
    done=[]
    for k,r in enumerate(R):
        if not r['walk']: continue
        m=np.where(shapely.contains_xy(r['poly'].buffer(.03),x,y))[0]
        if not len(m): continue
        z=r['z'](x[m],y[m]);c=r['ceil'](x[m],y[m]) if r['ceil'] else r['strip'].top(x[m],y[m]) if r['strip'] is not None and r['strip'].ceil else np.full(len(m),99.)
        Ls.append(np.column_stack([m,z,c,np.full(len(m),-1 if r['name']=='뿌리길' else k)]))
    A_=np.concatenate(Ls);A_=A_[np.lexsort((A_[:,3],A_[:,0]))]
    cell=[[] for _ in range(nx*ny)]
    for i,z,c,k in A_:
        L=cell[int(i)]
        for q in L:
            if abs(q[0]-z)<.55:   # 겹친 바닥은 먼저 적은 것, 천장은 높은 쪽
                q[1]=max(q[1],c);break
        else: L.append([z,c,0])
    for L in cell:
        L.sort()
        for a,b in zip(L,L[1:]): a[1]=min(a[1],b[0]-.2)
    for o in obst:
        P,z0,z1=o[:3];g=o[3] if len(o)>3 else -1
        q=P.buffer(.02);a=q.bounds
        i0,i1=int((a[0]-x0)/S)-1,int((a[2]-x0)/S)+2;j0,j1=int((a[1]-y0)/S)-1,int((a[3]-y0)/S)+2
        for j in range(max(0,j0),min(ny,j1)):
            for i in range(max(0,i0),min(nx,i1)):
                L=cell[j*nx+i]
                if L and q.distance(Point(x0+(i+.5)*S,y0+(j+.5)*S))<.05:
                    for t in L:
                        if t[0]+.45<z1 and t[0]+1.3>z0: t[2]=g if t[2]!=-1 else -1
    for L in cell: L[:]=[t for t in L if t[1]-t[0]>1.15 and t[2]!=-1]
    # 몸 반지름만큼 가장자리를 깎는다
    rad=[(i,j) for i in range(-2,3) for j in range(-2,3) if 0<i*i+j*j<=5]
    keep=[]
    for c in range(nx*ny):
        L=cell[c]
        if not L: keep.append([]);continue
        cx,cy=c%nx,c//nx;kk=[]
        for t in L:
            ok=True
            for i,j in rad:
                a,b=cx+i,cy+j
                if not(0<=a<nx and 0<=b<ny): ok=False;break
                if not any(abs(u[0]-t[0])<.46 for u in cell[b*nx+a]): ok=False;break
            if ok: kk.append(t)
        keep.append(kk)
    return dict(x0=x0,y0=y0,S=S,nx=nx,ny=ny,cells=keep)

def flood(W,start,shut=()):
    nx,ny,S=W['nx'],W['ny'],W['S'];C=W['cells'];c=int((start[1]-W['y0'])/S)*nx+int((start[0]-W['x0'])/S);L=C[c]
    if not L: return {}
    k=min(range(len(L)),key=lambda k:abs(L[k][0]-start[2]));seen={(c,k):0};Q=[(c,k)];h=0
    while h<len(Q):
        c,k=Q[h];h+=1;z=C[c][k][0]
        for d in (1,-1,nx,-nx):
            e=c+d
            if not(0<=e<nx*ny) or (abs(d)==1 and e//nx!=c//nx): continue
            for m,t in enumerate(C[e]):
                if abs(t[0]-z)<.42 and (e,m) not in seen and not(t[2]>0 and t[2] in shut): seen[(e,m)]=seen[(c,k)]+1;Q.append((e,m))
    return seen
