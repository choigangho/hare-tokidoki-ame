extends "res://world/districts/east/HighStreet.gd"
## 가까이서 봐도 입체로 읽히는 상점가 앞면을 만드는 도구.
## face()로 벽을 고르고 아래 함수로 모양을 쌓은 뒤 done()으로 재질마다 한 덩어리로 묶는다.
## 좌표는 벽 왼쪽 끝이 원점, 오른쪽이 x, 위가 y(바닥 0), 길 쪽이 z. 단위는 미터.
# 골이 파인 판은 멀어지면 한 줄이 한 점보다 가늘어 어른거린다. 이 거리 밖에서는 평평한 판에 골을 그린 것으로 바꾼다.
const KIT := preload("res://world/districts/east/ShopKit.gd")
const RIB_NEAR := 4.6
# 눈에서 먼 위쪽은 처음부터 그린 골로 둔다.
const RIB_TOP := 4.4
const SKINS := {
	"rib": [0,1.], "ribfar": [7,1.], "ribup": [7,1.],
	"satin": [0,.18], "tin": [0,1.], "slat": [20,1.], "bare": [0,0.], "steel": [0,.45], "wood": [1,0.], "plain": [4,0.], "tile": [8,0.], "amber": [5,0.], "cloth": [6,0.], "lap": [9,0.], "batten": [11,1.], "battenfar": [11,1.],
	"spray": [10,0.,"p_mortar_spray",.85], "coat": [12,0.,"p_mortar_spray",1.1], "gloss": [13,0.], "pebble": [14,0.], "cast": [15,0.],
	"border": [2,0.,"p_tw_border_beige",1.2], "mortar": [3,0.,"p_mortar_spray",1.7], "old": [3,0.,"p_mortar_old",2.2]}
# 상점가 어귀에서 재질마다 덧입히는 스캔: [이름, 한 장의 길이(m), 무늬, 요철]. 파일이 없으면 원래 재질만 쓴다(docs/world/SCANS.md).
# 칠한 쇠·셔터·타일·나무도 입혀 봤지만 손으로 만든 결보다 못해 뺐다(2026-12-25).
const MOUTH_SCANS := {"mortar": ["spray_mortar",.5,.6,1.6], "sand": ["spray_mortar",.42,.6,1.6]}
var scans := {}
const RIB_PITCH := .118
const GLASS := Color(.10,.12,.12,.20)
var dice := RandomNumberGenerator.new()
var tools := {}
# 때가 흘러내리는 턱: [왼쪽, 오른쪽, 높이, 흘러내린 길이, 세기]
var ledges := []
# 처마 밑처럼 빛이 덜 드는 자리: 같은 꼴
var shades := []
var panes_glass: Array[Transform3D] = []
# 유리마다 [창의 가운데, 창 안에서의 가로 자리]. 짝이 여럿인 창은 함께 켜진다.
var glass_own: Array[Vector4] = []
static var glass_paint: ShaderMaterial

func begin(seed: int) -> void:
	dice.seed = seed
	ledges.clear()
	shades.clear()

func ledge(x0: float,x1: float,y: float,length: float,strength := .8) -> void:
	ledges.append([x0,x1,y,length,strength])

func shade(x0: float,x1: float,y: float,length: float,strength := .5) -> void:
	shades.append([x0,x1,y,length,strength])

func fall(list: Array,x: float,y: float) -> float:
	var most := 0.
	for item: Array in list:
		if y>item[2]+.002 or x<item[0]-.03 or x>item[1]+.03:
			continue
		most = maxf(most,item[4]*maxf(0.,1.-(item[2]-y)/item[3]))
	return most

# --- 점과 면 ------------------------------------------------------------

# 그리라고 시킨 일을 재질마다 적어 둔다. 묶을 때 똑같은 것을 저장해 두었으면 그리지 않고 그것을 쓴다(Vault.gd).
var drafts := {}
# 일마다 그때의 [벽, 때가 흐르는 턱, 그늘]
var moods := []
# 재질을 처음 쓴 차례
var first := []
var drawing := false

func later(skin: String,work: StringName,given: Array) -> bool:
	if drawing or tools.has(skin):
		return false
	if moods.is_empty() or moods[-1][0]!=wall or moods[-1][1]!=ledges or moods[-1][2]!=shades:
		moods.append([wall,ledges.duplicate(true),shades.duplicate(true)])
	if not drafts.has(skin):
		drafts[skin] = []
		first.append(skin)
	drafts[skin].append([moods.size()-1,work,given])
	return true

func draw(skin: String) -> SurfaceTool:
	var now := [wall,ledges,shades]
	drawing = true
	var tool := tool_for(skin)
	var last := -1
	for job: Array in drafts.get(skin,[]):
		if job[0]!=last:
			last = job[0]
			wall = moods[last][0]
			ledges = moods[last][1]
			shades = moods[last][2]
		callv(job[1],job[2])
	drawing = false
	wall = now[0]
	ledges = now[1]
	shades = now[2]
	return tool

func bound(skin: String,tangents: bool) -> ArrayMesh:
	var tool: SurfaceTool = tools[skin] if tools.has(skin) else draw(skin)
	tool.index()
	if tangents:
		tool.generate_tangents()
	return tool.commit()

func tool_for(skin: String) -> SurfaceTool:
	if not drawing and drafts.has(skin) and not tools.has(skin):
		# 점을 바로 찍으려는 구역이 있으면 그 재질은 적어 둔 것부터 그린다.
		return draw(skin)
	if not tools.has(skin):
		var tool := SurfaceTool.new()
		if not skin in first:
			first.append(skin)
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_custom_format(0,SurfaceTool.CUSTOM_RGBA_HALF)
		tools[skin] = tool
	return tools[skin]

func dot_at(tool: SurfaceTool,p: Vector3,n: Vector3,uv: Vector2,tint: Color,seed: float) -> void:
	var dirt := maxf(fall(ledges,p.x,p.y),.75*clampf(1.-p.y/.42,0.,1.))
	var lit := 1.-fall(shades,p.x,p.y)
	tool.set_normal((wall.basis.orthonormalized()*n).normalized())
	tool.set_uv(uv)
	tool.set_uv2(Vector2(p.x+p.z,p.y))
	# 색은 렌더러가 다시 바꾸지 않는 자리에 선형 값으로 담는다.
	var hue := tint.srgb_to_linear()
	tool.set_custom(0,Color(hue.r*lit,hue.g*lit,hue.b*lit,seed))
	tool.set_color(Color(1,1,1,clampf(dirt,0.,1.)))
	tool.add_vertex(wall*p)

# 네 점과 그 법선. 바깥에서 보아 왼쪽 아래부터 시계 반대로 준다.
func quad(skin: String,p: Array,n: Array,uv: Array,tint: Color,seed := 0.) -> void:
	if later(skin,&"quad",[skin,p.duplicate(),n.duplicate(),uv.duplicate(),tint,seed]):
		return
	var tool := tool_for(skin)
	for k: int in [0,2,1,0,3,2]:
		dot_at(tool,p[k],n[k],uv[k],tint,seed)

# 평평한 네모. o 에서 u, v 로 펼치고 때가 자연스럽게 번지도록 잘게 나눈다.
func patch(skin: String,o: Vector3,u: Vector3,v: Vector3,tint: Color,step := .3,seed := 0.,from := Vector2.INF) -> void:
	var nu := maxi(1,ceili(u.length()/step))
	var nv := maxi(1,ceili(v.length()/step))
	var n := u.cross(v).normalized()
	var base := Vector2(o.x+o.z,o.y) if from==Vector2.INF else from
	var lu := u.length()
	var lv := v.length()
	for i in nu:
		for j in nv:
			var a := float(i)/nu
			var c := float(i+1)/nu
			var d := float(j)/nv
			var e := float(j+1)/nv
			quad(skin,[o+u*a+v*d,o+u*c+v*d,o+u*c+v*e,o+u*a+v*e],[n,n,n,n],
				[base+Vector2(a*lu,d*lv),base+Vector2(c*lu,d*lv),base+Vector2(c*lu,e*lv),base+Vector2(a*lu,e*lv)],tint,seed)

# 모서리를 살짝 깎은 상자. 가운데 좌표로 놓는다. 나무는 긴 쪽으로 결이 간다.
func solid(skin: String,x: float,y: float,z: float,w: float,h: float,d: float,tint: String,bevel := .005,axes := Basis.IDENTITY) -> void:
	# 주사위는 시킨 차례대로 굴린다.
	var seed := dice.randf()
	if not later(skin,&"solid_now",[skin,x,y,z,w,h,d,tint,bevel,axes,seed]):
		solid_now(skin,x,y,z,w,h,d,tint,bevel,axes,seed)

func solid_now(skin: String,x: float,y: float,z: float,w: float,h: float,d: float,tint: String,bevel: float,axes: Basis,seed: float) -> void:
	var half := Vector3(w,h,d)*.5
	var r := minf(bevel,minf(half.x,minf(half.y,half.z))*.45)
	var c := Vector3(x,y,z)
	var color := Color(tint)
	var long := 0 if w>=h and w>=d else (1 if h>=d else 2)
	var corner := func(s: Vector3,k: int) -> Vector3:
		var q := Vector3.ZERO
		for i in 3:
			q[i] = s[i]*(half[i]-(0. if i==k else r))
		return q
	for k in 3:
		var i := (k+1)%3
		var j := (k+2)%3
		for side: float in [-1.,1.]:
			var ring := []
			for m: Array in [[-1.,-1.],[1.,-1.],[1.,1.],[-1.,1.]]:
				var s := Vector3.ZERO
				s[k] = side
				s[i] = m[0]
				s[j] = m[1]
				ring.append(corner.call(s,k))
			facet(skin,ring,c,axes,long,color,seed)
			# 이 면의 i 축 모서리를 깎은 띠
			for other: float in [-1.,1.]:
				var strip := []
				for m: Array in [[k,-1.],[k,1.],[i,1.],[i,-1.]]:
					var s := Vector3.ZERO
					s[k] = side
					s[i] = other
					s[j] = m[1]
					strip.append(corner.call(s,m[0]))
				facet(skin,strip,c,axes,long,color,seed)
	for sx: float in [-1.,1.]:
		for sy: float in [-1.,1.]:
			for sz: float in [-1.,1.]:
				var s := Vector3(sx,sy,sz)
				facet(skin,[corner.call(s,0),corner.call(s,1),corner.call(s,2)],c,axes,long,color,seed)

# 상자 가운데에서 바깥을 보도록 돌려 놓는 면
func facet(skin: String,ring: Array,c: Vector3,axes: Basis,long: int,tint: Color,seed: float) -> void:
	if later(skin,&"facet",[skin,ring.duplicate(),c,axes,long,tint,seed]):
		return
	var n: Vector3 = (ring[1]-ring[0]).cross(ring[2]-ring[0]).normalized()
	var middle := Vector3.ZERO
	for q: Vector3 in ring:
		middle += q
	if n.dot(middle)<0.:
		ring.reverse()
		n = -n
	var tool := tool_for(skin)
	var flat := n.abs().max_axis_index()
	var uvs := []
	for q: Vector3 in ring:
		var a := Vector2(q.y,q.z) if flat==0 else (Vector2(q.x,q.z) if flat==1 else Vector2(q.x,q.y))
		if long==flat:
			uvs.append(a)
		elif (long==1 and flat!=1) or (long==2):
			uvs.append(Vector2(a.y,a.x) if not (flat==0 and long==1) else a)
		else:
			uvs.append(a)
	for i in range(1,ring.size()-1):
		for k: int in [0,i+1,i]:
			dot_at(tool,c+axes*(ring[k] as Vector3),axes*n,uvs[k],tint,seed)

# 여러 점을 잇는 둥근 관. 꺾이는 곳은 짧게 휘어 준다.
func pipe(points: Array,r: float,tint: String,skin := "steel",sides := 10,round := .0) -> void:
	var seed := dice.randf()
	if not later(skin,&"pipe_now",[points.duplicate(),r,tint,skin,sides,round,seed]):
		pipe_now(points,r,tint,skin,sides,round,seed)

func pipe_now(points: Array,r: float,tint: String,skin: String,sides: int,round: float,seed: float) -> void:
	var line: Array[Vector3] = [points[0]]
	for i in range(1,points.size()-1):
		var p: Vector3 = points[i]
		var a := (points[i-1] as Vector3)-p
		var c := (points[i+1] as Vector3)-p
		var cut := minf(round if round>0. else r*2.6,minf(a.length(),c.length())*.45)
		for t: float in [0.,.25,.5,.75,1.]:
			var m := p+a.normalized()*cut
			var e := p+c.normalized()*cut
			line.append(m.lerp(p,t).lerp(p.lerp(e,t),t))
	line.append(points[-1])
	var color := Color(tint)
	var side := Vector3.ZERO
	var before := []
	var run := 0.
	var tool := tool_for(skin)
	for i in line.size():
		var along := ((line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]) as Vector3).normalized()
		if i==0:
			side = along.cross(Vector3.UP if absf(along.y)<.9 else Vector3.RIGHT).normalized()
		side = (side-along*side.dot(along)).normalized()
		var up := along.cross(side)
		if i>0:
			run += line[i].distance_to(line[i-1])
		var ring := []
		for k in sides+1:
			var t := TAU*k/sides
			var n := side*cos(t)+up*sin(t)
			ring.append([line[i]+n*r,n,Vector2(run,r*t)])
		if i>0:
			for k in sides:
				for item: Array in [before[k],ring[k+1],before[k+1],before[k],ring[k],ring[k+1]]:
					dot_at(tool,item[0],item[1],item[2],color,seed)
		# 잘린 끝을 막는다.
		if i==0 or i==line.size()-1:
			var out := -along if i==0 else along
			for k in sides:
				var a: Array = ring[k+1] if i==0 else ring[k]
				var c: Array = ring[k] if i==0 else ring[k+1]
				for item: Vector3 in [line[i],c[0],a[0]]:
					dot_at(tool,item,out,Vector2(run,0),color,seed)
		before = ring

# 벽에 관을 붙드는 고리
func clip(x: float,y: float,z: float,r: float,tint: String,upright := true) -> void:
	solid("steel",x,y,z*.5+r*.5,r*2.9 if upright else .022,.022 if upright else r*2.9,z+r,tint,.002)

# 둥글납작한 머리(못, 나사)
func stud(p: Vector3,r: float,tint: Color,skin := "tin") -> void:
	if later(skin,&"stud",[p,r,tint,skin]):
		return
	var tool := tool_for(skin)
	for k in 5:
		var a := Vector3(cos(TAU*k/5.),sin(TAU*k/5.),0)
		var c := Vector3(cos(TAU*(k+1)/5.),sin(TAU*(k+1)/5.),0)
		for item: Array in [[Vector3(0,0,r*.55),Vector3.BACK],[c*r,(c+Vector3.BACK*.6)],[a*r,(a+Vector3.BACK*.6)]]:
			dot_at(tool,p+item[0],item[1],Vector2(p.x,p.y),tint,0.)

# 벽 판에서 창과 문을 뺀 세로 칸들. [왼쪽, 오른쪽, 아래, 위]
func open_columns(area: Array,holes: Array) -> Array:
	var cuts := [area[0],area[1]]
	for hole: Array in holes:
		for k in 2:
			if hole[k]>area[0]+.001 and hole[k]<area[1]-.001:
				cuts.append(hole[k])
	cuts.sort()
	var out := []
	for i in cuts.size()-1:
		if cuts[i+1]-cuts[i]<.002:
			continue
		var x := (float(cuts[i])+float(cuts[i+1]))*.5
		var spans := [[area[2],area[3]]]
		for hole: Array in holes:
			if x<hole[0] or x>hole[1]:
				continue
			var kept := []
			for s: Array in spans:
				if hole[2]>s[0]+.002:
					kept.append([s[0],minf(s[1],hole[2])])
				if hole[3]<s[1]-.002:
					kept.append([maxf(s[0],hole[3]),s[1]])
			spans = kept
		for s: Array in spans:
			if s[1]-s[0]>.002:
				out.append([cuts[i],cuts[i+1],s[0],s[1]])
	return out

# 벽 두께가 보이게 구멍의 네 옆면을 막는다.
func reveal(skin: String,hole: Array,front: float,back: float,tint: String) -> void:
	var d := front-back
	var c := Color(tint).darkened(.12)
	var w: float = hole[1]-hole[0]
	var h: float = hole[3]-hole[2]
	patch(skin,Vector3(hole[0],hole[2],front),Vector3(0,0,-d),Vector3(0,h,0),c)
	patch(skin,Vector3(hole[1],hole[2],back),Vector3(0,0,d),Vector3(0,h,0),c)
	patch(skin,Vector3(hole[0],hole[2],front),Vector3(w,0,0),Vector3(0,0,-d),c)
	patch(skin,Vector3(hole[0],hole[3],back),Vector3(w,0,0),Vector3(0,0,d),c.darkened(.3))

# 미장이나 타일을 바른 평평한 벽
func plaster(skin: String,area: Array,z: float,tint: String,holes := [],depth := .0) -> void:
	for c: Array in open_columns(area,holes):
		patch(skin,Vector3(c[0],c[2],z),Vector3(c[1]-c[0],0,0),Vector3(0,c[3]-c[2],0),Color(tint),.28,.0,Vector2(c[0],c[2]))
	if depth>0.:
		for hole: Array in holes:
			reveal(skin,hole,z,z-depth,tint)

# --- 함석 ---------------------------------------------------------------

func rows(low: float,high: float) -> Array:
	var out := [low]
	var y := low
	while y<high-.001:
		y = minf(high,y+(.28 if y<4.4 else .7))
		out.append(y)
	return out

# 각이 진 좁은 골이 일정하게 파인 함석판. 여덟 골마다 판이 겹치고 못이 줄지어 박혔다.
func ribbed(area: Array,z: float,tint: String,holes := [],pitch := RIB_PITCH,deep := .013) -> void:
	var paint := Color(tint)
	for c: Array in open_columns(area,holes):
		if c[2]<RIB_TOP:
			patch("ribfar",Vector3(c[0],c[2],z-.004),Vector3(c[1]-c[0],0,0),Vector3(0,minf(c[3],RIB_TOP)-c[2],0),paint,.6,pitch)
		if c[3]>RIB_TOP:
			patch("ribup",Vector3(c[0],maxf(c[2],RIB_TOP),z),Vector3(c[1]-c[0],0,0),Vector3(0,c[3]-maxf(c[2],RIB_TOP),0),paint,.6,pitch)
	var profile := [[0.,-deep],[.010,-deep],[.0145,0.],[pitch-.0045,0.],[pitch,-deep]]
	for c: Array in open_columns(area,holes):
		if c[2]>=RIB_TOP:
			continue
		var ys := rows(c[2],minf(c[3],RIB_TOP))
		for k in range(floori(c[0]/pitch),ceili(c[1]/pitch)):
			var tone := 1.+.10*(fposmod(sin(floorf(k/8.)*12.9898)*43758.5453,1.)-.5)+.035*(fposmod(sin(k*7.31)*9173.,1.)-.5)
			var shown := Color(paint.r*tone,paint.g*tone,paint.b*tone)
			var lap := .0035 if k%8==0 else 0.
			for m in profile.size()-1:
				var x0 := maxf(c[0],k*pitch+float(profile[m][0]))
				var x1 := minf(c[1],k*pitch+float(profile[m+1][0]))
				if x1-x0<.0005:
					continue
				var z0: float = z+profile[m][1]+(lap if m==2 else 0.)
				var z1: float = z+profile[m+1][1]
				var n := Vector3(-(z1-z0),0,x1-x0).normalized()
				var hue := shown.darkened(.45) if m==0 else shown
				for j in ys.size()-1:
					quad("rib",[Vector3(x0,ys[j],z0),Vector3(x1,ys[j],z1),Vector3(x1,ys[j+1],z1),Vector3(x0,ys[j+1],z0)],[n,n,n,n],
						[Vector2(x0,ys[j]),Vector2(x1,ys[j]),Vector2(x1,ys[j+1]),Vector2(x0,ys[j+1])],hue)
			var mid := (k+.55)*pitch
			if k%2==0 and mid>c[0]+.02 and mid<c[1]-.02:
				for i in 8:
					var y := .24+i*.91
					if y>c[2]+.03 and y<minf(c[3]-.03,RIB_TOP):
						stud(Vector3(mid,y,z),.0062,paint.darkened(.35),"rib")

# 물결 골함석
func wavy(area: Array,z: float,tint: String,pitch := .032,deep := .0045,skin := "tin") -> void:
	var paint := Color(tint)
	var count := ceili((area[1]-area[0])/pitch*6.)
	var ys := rows(area[2],area[3])
	for i in count:
		var x := [minf(area[1],area[0]+i*pitch/6.),minf(area[1],area[0]+(i+1)*pitch/6.)]
		var zs := []
		var ns := []
		for q: float in x:
			var t := q/pitch*TAU
			zs.append(z+sin(t)*deep)
			ns.append(Vector3(-cos(t)*deep*TAU/pitch,0,1).normalized())
		var tone := 1.+.12*(fposmod(sin(floorf(x[0]/.62)*12.9898)*43758.5453,1.)-.5)
		var shown := Color(paint.r*tone,paint.g*tone,paint.b*tone).darkened(.28*(.5-.5*sin((float(x[0])+float(x[1]))*.5/pitch*TAU)))
		for j in ys.size()-1:
			quad(skin,[Vector3(x[0],ys[j],zs[0]),Vector3(x[1],ys[j],zs[1]),Vector3(x[1],ys[j+1],zs[1]),Vector3(x[0],ys[j+1],zs[0])],
				[ns[0],ns[1],ns[1],ns[0]],[Vector2(x[0],ys[j]),Vector2(x[1],ys[j]),Vector2(x[1],ys[j+1]),Vector2(x[0],ys[j+1])],shown)

# 내린 셔터. 살 한 줄마다 둥글게 부풀고, 손과 짐에 부딪혀 조금씩 우그러졌다.
func roller(x: float,w: float,low: float,high: float,z: float,tint: String,rail := "77756b",dent := .006,pitch := .074,groove := .35,sag := 0.) -> void:
	var paint := Color(tint)
	var count := ceili((high-low)/pitch)
	var cols := maxi(4,ceili(w/(.24 if sag==0. else .07)))
	var shape := [[0.,-.007],[.14,.0005],[.42,.0045],[.74,.0025],[1.,-.004]]
	var push := func(px: float,py: float) -> float:
		var edge := clampf(minf(px-x,x+w-px)/.25,0.,1.)
		return edge*dent*(sin(px*5.1+py*2.3+x)*sin(py*3.7+px*1.9)-.35)
	# 오래 밀리고 눌린 셔터는 살이 물결처럼 처진다. 홈에 물린 양끝과 말려 올라가는 위쪽은 곧다.
	var droop := func(px: float,py: float) -> float:
		var edge := smoothstep(0.,.22,minf(px-x,x+w-px))*smoothstep(0.,.9,high-py)*smoothstep(0.,.12,py-low)
		return sag*edge*(1.3*sin(px*3.1+py*1.7+x)*sin(py*2.1+.6)+.5*sin(px*7.3-py*2.9)*sin(py*5.3+x)-.4)
	for i in count:
		var y0 := low+i*pitch
		var tone := 1.+.17*(dice.randf()-.5)
		# 살마다 조금씩 기울고 들고 난다. 열에 하나는 홈에서 비어져 눈에 띄게 어긋났다.
		var loose := 3.2 if dice.randf()<.1 else 1.
		# dent 가 0에 가까우면 살도 곧다.
		var firm := minf(1.,dent/.006)
		var tilt := (dice.randf()-.5)*.0042*loose*firm
		var proud := (dice.randf()-.5)*.0028*loose*firm
		var lean := func(px: float) -> Vector3:
			return Vector3(0,tilt*((px-x)/w*2.-1.)+droop.call(px,y0),proud)
		var shown := Color(paint.r*tone,paint.g*tone,paint.b*tone)
		for m in shape.size()-1:
			var ya := minf(high,y0+float(shape[m][0])*pitch)
			var yb := minf(high,y0+float(shape[m+1][0])*pitch)
			if yb-ya<.0004:
				continue
			var slope := Vector3(0,-(float(shape[m+1][1])-float(shape[m][1])),(float(shape[m+1][0])-float(shape[m][0]))*pitch).normalized()
			for j in cols:
				var xa := x+w*j/cols
				var xb := x+w*(j+1)/cols
				quad("slat",[Vector3(xa,ya,z+shape[m][1]+push.call(xa,ya))+lean.call(xa),Vector3(xb,ya,z+shape[m][1]+push.call(xb,ya))+lean.call(xb),
					Vector3(xb,yb,z+shape[m+1][1]+push.call(xb,yb))+lean.call(xb),Vector3(xa,yb,z+shape[m+1][1]+push.call(xa,yb))+lean.call(xa)],[slope,slope,slope,slope],
					[Vector2(xa,ya),Vector2(xb,ya),Vector2(xb,yb),Vector2(xa,yb)],shown.darkened(groove) if m==0 else (shown.darkened(groove-.35) if m==3 else shown))
	for side: float in [0.,1.]:
		var out := -1. if side==0. else 1.
		# ㄷ자 홈틀
		solid("steel",x+w*side+out*.024,(low+high)*.5,z+.008,.018,high-low,.060,rail,.003)
		solid("steel",x+w*side+out*.006,(low+high)*.5,z+.030,.040,high-low,.012,rail,.003)
	solid("steel",x+w*.5,low+.028,z+.006,w-.02,.056,.030,rail,.006)
	solid("bare",x+w*.5,low+.012,z+.024,.17,.018,.016,"b9bab4",.003)
	# 열쇠와 우편 구멍
	solid("bare",x+w*.5,low+.80,z+.012,.17,.030,.010,"5b5a52",.003)
	solid("bare",x+w*.5,low+.80,z+.017,.135,.012,.006,"2c2b28",.001)
	solid("bare",x+w*.5,low+.60,z+.012,.040,.040,.010,"8e8d84",.008)

# --- 나무 ---------------------------------------------------------------

# 한 장씩 겹쳐 올린 가로 널. 아래쪽이 앞으로 나오고 이음매가 줄마다 어긋난다.
func boards(area: Array,z: float,tint: String,holes := [],pitch := .15,thick := .016,vary := .12,skin := "wood") -> void:
	var base := Color(tint)
	var count := ceili((area[3]-area[2])/pitch)
	for i in count:
		var y0: float = area[2]+i*pitch
		var y1 := minf(area[3],y0+pitch)
		var runs := [[area[0],area[1]]]
		for hole: Array in holes:
			if y1<=hole[2]+.02 or y0>=hole[3]-.02:
				continue
			var kept := []
			for s: Array in runs:
				if hole[0]>s[0]:
					kept.append([s[0],minf(s[1],hole[0])])
				if hole[1]<s[1]:
					kept.append([maxf(s[0],hole[1]),s[1]])
			runs = kept
		for s: Array in runs:
			var x: float = s[0]
			while x<s[1]-.01:
				var stop := minf(s[1],x+dice.randf_range(1.1,3.4))
				if s[1]-stop<.35:
					stop = s[1]
				var tone := 1.+vary*(dice.randf()*2.-1.)
				var shown := Color(base.r*tone,base.g*tone*(1.+.03*(dice.randf()-.5)),base.b*tone)
				var seed := dice.randf()
				var lift := z+dice.randf_range(-.0015,.0015)
				var u := Vector3(stop-x-.003,0,0)
				# 겉면, 아래 두께, 마구리
				patch(skin,Vector3(x,y0,lift+thick),u,Vector3(0,y1-y0+.006,-thick*.85),shown,.4,seed)
				patch(skin,Vector3(x,y0,lift),u,Vector3(0,0,thick),shown.darkened(.55),.6,seed)
				patch(skin,Vector3(stop-.003,y0,lift+thick),Vector3(0,0,-thick),Vector3(0,y1-y0,0),shown.darkened(.5),1.,seed)
				patch(skin,Vector3(x,y0,lift),Vector3(0,0,thick),Vector3(0,y1-y0,0),shown.darkened(.5),1.,seed)
				for px: float in [x+.035,stop-.04]:
					stud(Vector3(px,y0+.032,lift+thick*.82),.0045,shown.darkened(.6),"bare")
				x = stop

# --- 창 ----------------------------------------------------------------

func pane(x: float,y: float,z: float,w: float,h: float,middle := INF) -> void:
	# 밤에 불이 켜지는 것은 위층 창뿐이다. 길가 유리는 안의 물건과 방이 보여야 한다.
	var own := 0.
	if y>2.2 and h>.4:
		var at := (wall*Vector3(x if middle==INF else middle,y,z)*4.).floor()
		own = .01+.98*fposmod(sin(at.dot(Vector3(12.9898,78.233,37.719)))*43758.5453,1.)
	glass_own.append(Vector4(own,w,h,0. if middle==INF else x-middle))
	panes_glass.append(wall*Transform3D(Basis.from_scale(Vector3(w,h,1.)),Vector3(x,y,z)))

# 유리 뒤에 방 하나를 둔다. 방은 z 자리의 판 한 장에 그려지고, 문살과 유리는 그 앞에 따로 세운다.
func room(x0: float,x1: float,y0: float,y1: float,z: float,depth := 3.4) -> void:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(x1-x0,y1-y0)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/ShopRoom.gdshader")
	paint.set_shader_parameter("grain",grain)
	paint.set_shader_parameter("size",sheet.size)
	paint.set_shader_parameter("depth",depth)
	HareLook.rooms.append(paint)
	# 젖은 바닥에 이 유리의 불빛이 비친다(StreetSlab.gdshader).
	HareFinish.windows.append([wall*Vector3((x0+x1)*.5,(y0+y1)*.5+.25,z),wall.basis.x*(x1-x0)*.5,(y1-y0)*.5-.35])
	var node := MeshInstance3D.new()
	node.name = "ShopRoom"
	node.mesh = sheet
	node.material_override = paint
	node.transform = wall*Transform3D(Basis.IDENTITY,Vector3((x0+x1)*.5,(y0+y1)*.5,z))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# 미닫이 창틀. 짝마다 앞뒤 홈에 번갈아 들어간다. splits 는 짝 사이의 자리(0~1).
func frame(x: float,y: float,z: float,w: float,h: float,splits: Array,tint: String,skin := "bare",bar := .036,bars_y := [],sill := true) -> void:
	solid(skin,x,y+h*.5+.016,z+.012,w+.07,.034,.062,tint,.004)
	solid(skin,x,y-h*.5-.016,z+.018,w+.07,.034,.074,tint,.004)
	for side: float in [-.5,.5]:
		solid(skin,x+side*(w+.034),y,z+.012,.034,h,.062,tint,.004)
	var edges := [0.]
	edges.append_array(splits)
	edges.append(1.)
	for i in edges.size()-1:
		var a := x-w*.5+w*float(edges[i])
		var c := x-w*.5+w*float(edges[i+1])
		var depth := z+(.014 if i%2 else -.004)
		if i>0:
			a -= bar*.5
		if i<edges.size()-2:
			c += bar*.5
		for px: float in [a+bar*.5,c-bar*.5]:
			solid(skin,px,y,depth,bar,h,.022,tint,.003)
		for py: float in [y-h*.5+bar*.6,y+h*.5-bar*.5]:
			solid(skin,(a+c)*.5,py,depth,c-a-bar*2.,bar*(1.2 if py<y else 1.),.020,tint,.003)
		for part: float in bars_y:
			solid(skin,(a+c)*.5,y-h*.5+h*part,depth,c-a-bar*2.,bar*.55,.018,tint,.002)
		pane((a+c)*.5,y,depth+.002,c-a-bar*2.,h-bar*2.,x)
	if sill:
		solid(skin,x,y-h*.5-.048,z+.050,w+.13,.022,.12,tint,.004)

# 유리 안쪽에 주름 잡아 친 천
func curtain(x0: float,x1: float,y0: float,y1: float,z: float,tint: String,fold := .085,deep := .010,phase := 0.) -> void:
	var paint := Color(tint)
	var steps := ceili((x1-x0)/.014)
	for i in steps:
		var xs := [x0+(x1-x0)*i/steps,x0+(x1-x0)*(i+1)/steps]
		for j in 5:
			var ys := [lerpf(y0,y1,j/5.),lerpf(y0,y1,(j+1)/5.)]
			var p := []
			var n := []
			var uv := []
			for c: Array in [[0,0],[1,0],[1,1],[0,1]]:
				var px: float = xs[c[0]]
				var py: float = ys[c[1]]
				# 위로 갈수록 주름이 촘촘히 모인다.
				var t := (px+.03*sin(px*7.+phase)*(y1-py))/fold*TAU+phase
				var amp := deep*(.55+.45*sin(px*3.1+phase))
				p.append(Vector3(px,py,z+sin(t)*amp))
				n.append(Vector3(-cos(t)*amp*TAU/fold,0,1).normalized())
				uv.append(Vector2(px,py))
			var dip := .5+.5*sin((float(xs[0])+float(xs[1]))*.5/fold*TAU+phase)
			quad("cloth",p,n,uv,paint.darkened(.30*(1.-dip)))

# 가로 살 블라인드
func blinds(x0: float,x1: float,y0: float,y1: float,z: float,tint: String) -> void:
	var paint := Color(tint)
	patch("plain",Vector3(x0,y0,z-.012),Vector3(x1-x0,0,0),Vector3(0,y1-y0,0),paint.darkened(.26),.5)
	var pitch := .030
	for i in int((y1-y0)/pitch):
		var y := y0+i*pitch
		var tone := paint.darkened(.10*dice.randf())
		patch("plain",Vector3(x0,y,z+.010),Vector3(x1-x0,0,0),Vector3(0,pitch*.93,-.014),tone,1.2)
	for t: float in [.12,.88]:
		solid("plain",lerpf(x0,x1,t),(y0+y1)*.5,z+.011,.004,y1-y0,.002,"c9b98a",.0005)

# --- 간판 --------------------------------------------------------------

# 두께가 있는 글자. 벽에서 띄워 붙인다.
func cut_letters(words: String,x: float,y: float,z: float,metres: float,deep: float,tint: String,gap := 0.,heavy := .02) -> void:
	var face_font := FontVariation.new()
	face_font.base_font = gothic
	face_font.spacing_glyph = int(gap*100.)
	var mesh := TextMesh.new()
	mesh.font = face_font
	mesh.font_size = 48
	mesh.pixel_size = metres/48.
	mesh.depth = deep
	mesh.curve_step = 1.5
	mesh.text = words
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = .6
	mesh.material = mat
	# 획을 굵게 부풀리면 한자의 겹친 획이 깨져 조금씩 비켜 겹친다.
	for shift: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.transform = wall*Transform3D(Basis.IDENTITY,Vector3(x+shift.x*heavy*metres,y+shift.y*heavy*metres,z+deep*.5))
		node.visibility_range_end = 60.
		add_child(node)

# 테두리를 접은 판 간판
func board_sign(x: float,y: float,z: float,w: float,h: float,d: float,tint: String,edge: String,skin := "plain") -> void:
	solid(skin,x,y,z,w,h,d,tint,.006)
	for side: float in [-.5,.5]:
		solid("steel",x,y+side*(h-.018),z+d*.5+.004,w,.018,.012,edge,.003)
		solid("steel",x+side*(w-.018),y,z+d*.5+.004,.018,h-.036,.012,edge,.003)

# --- 묶기 --------------------------------------------------------------

# 재질 이름의 뜻. 구역마다 제 벽 재질을 더하려면 이 함수를 덮어쓴다.
func recipe(skin: String) -> Array:
	return SKINS[skin]

func skin_material(skin: String) -> ShaderMaterial:
	var item: Array = recipe(skin)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ShopSkin.gdshader")
	mat.set_shader_parameter("kind",item[0])
	mat.set_shader_parameter("rust",item[1])
	mat.set_shader_parameter("neat",float(skin=="satin"))
	mat.set_shader_parameter("grain",grain)
	mat.set_shader_parameter("timber",timber)
	if item.size()>2:
		mat.set_shader_parameter("skin",HarePictures.gen(item[2],"Color"))
		mat.set_shader_parameter("relief",HarePictures.gen(item[2],"NormalGL"))
		mat.set_shader_parameter("size",item[3])
	if scanned(skin):
		var worn: Array = scans[skin]
		mat.set_shader_parameter("scan",HareScans.picture(worn[0],"Color"))
		mat.set_shader_parameter("scan_dent",HareScans.picture(worn[0],"NormalGL"))
		for i in 3:
			mat.set_shader_parameter(["scan_size","scan_tone","scan_deep"][i],worn[i+1])
	if item[0]==13:
		mat.set_shader_parameter("origin",ORIGIN)
		mat.set_shader_parameter("along",ALONG)
		HareFinish.polished.append(mat)
	return mat

func scanned(skin: String) -> bool:
	return scans.has(skin) and HareScans.ready([scans[skin][0]])

var skins := {}
func done(label: String,far := 140.) -> void:
	for skin: String in first:
		var tangents: bool = recipe(skin)[0] in [2,3,5,9,10,11,14,15] or scanned(skin)
		if not skins.has(skin):
			skins[skin] = skin_material(skin)
		var node := MeshInstance3D.new()
		node.name = label+skin
		if tools.has(skin):
			node.mesh = bound(skin,tangents)
		else:
			# 벽마다 다른 번호가 붙지 않게 이 재질이 쓴 것만 견준다.
			var jobs := []
			var last := -1
			for job: Array in drafts[skin]:
				jobs.append([moods[job[0]] if job[0]!=last else null,job[1],job[2]])
				last = job[0]
			node.mesh = HareVault.mesh([KIT],[jobs,tangents],bound.bind(skin,tangents))
			tools.erase(skin)
		node.material_override = skins[skin]
		node.visibility_range_end = RIB_NEAR if skin=="rib" else far
		if skin=="ribfar":
			node.visibility_range_begin = RIB_NEAR
		add_child(node)
	tools.clear()
	drafts.clear()
	moods.clear()
	first.clear()
	if not panes_glass.is_empty():
		var sheet := QuadMesh.new()
		if not glass_paint:
			glass_paint = ShaderMaterial.new()
			glass_paint.shader = preload("res://shaders/NightPane.gdshader")
			glass_paint.set_shader_parameter("tint",GLASS)
		sheet.material = glass_paint
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = sheet
		batch.instance_count = panes_glass.size()
		for i in panes_glass.size():
			batch.set_instance_transform(i,panes_glass[i])
			var o := glass_own[i]
			batch.set_instance_custom_data(i,Color(o.x,o.y,o.z,o.w))
		var node := MultiMeshInstance3D.new()
		node.name = label+"Glass"
		node.multimesh = batch
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# 불 켜진 창은 멀리서도 보인다.
		node.visibility_range_end = 110.
		add_child(node)
		panes_glass.clear()
		glass_own.clear()
	close(label)
