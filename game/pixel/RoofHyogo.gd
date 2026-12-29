extends "res://pixel/RoofTaka.gd"
## 상점가 하나를 한 디자인으로 끝까지 덮은 지붕(2026-12-29 18:14 사용자가 사진을 주며 "하나의 디자인으로 쫙").
## 본은 다카마쓰 兵庫町: 흰 판 처마 천장과 둥근 등, 둥글게 부푼 흰 도리, 사다리 난간, 둥근 유리 천장, 갓등 밑의 방패 간판, 벽돌 무늬 타일.
## 구간마다 달리한 앞의 안은 RoofTaka.gd(--roof=RoofTaka)
const TOP := 7.56      # 둥근 천장이 서는 높이
const HANGS := [["umbrella",-24.6,0],["taiyaki",-18.6,0],["arcade",-7.,0],["toy",-1.3,0],["drug",3.6,0],["barber",9.4,0],["book",14.,0],["record",19.5,0],["tea",24.6,0],["fish",32.8,0],["photo",38.5,0],["blank",43.4,0],["meat",51.,0],["blank",55.1,0],
	["ramen",-26.2,1],["tailor",-22.1,1],["flower",-14.1,1],["bag",-8.,1],["sake",-2.1,1],["clock",2.6,1],["oden",6.7,1],["candy",11.9,1],["skewer",17.6,1],["shoe",22.9,1],["coffee",29.2,1],["blank",34.,1],["blank",42.6,1],["old",48.7,1],["print",54.4,1]]
const TWINS := ["ramen","toy","candy","record","photo","print"]      # 막대 하나에 간판 둘을 단 집
const BIKES := [["bike_b",32.2,1,.12],["bike_s",34.2,1,-.10],["bike_r",42.9,1,.08],["bike_s",42.6,0,-.1],["bike_b",55.2,0,.1]]

func arc_h(t: float,less := 0.) -> Vector2: return Vector2(MID-cos(t)*(VR-less),TOP+sin(t)*(VR-less))

# 처마 천장의 단면. 꼬치구이집 덕트가 뚫고 나가는 자리를 여기에 묻는다
func bend(side: int,t: float,drop := 0.) -> Vector2:
	var u := HALF-1.8*t
	return Vector2(MID+out_of(side)*u,EAVE+(HALF-u)*.057-drop)

# 연기가 비치는 유리 칸(꼬치구이집). 둥근 천장의 남쪽 아래 칸들을 따라 휜다
func pane(x0: float,x1: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [11,12,13,14]:
		var a := arc_h(PI*i/16.,.015)
		var b := arc_h(PI*(i+1)/16.,.015)
		var all := [at(x0,a),at(x1,a),at(x1,b),at(x0,b)]
		for k: int in [0,1,2,0,2,3]: tool.add_vertex(all[k])
	return tool.commit()

func build(owner_in: Control,west: float,east: float,north: Array,south: Array) -> void:
	town = owner_in
	lanes = town.lanes
	west_ = west
	east_ = east
	eaves("vault",west,east)
	for side in 2:
		for x: float in [north,south][side]: column(x,side)
	hall(west,east)
	for k: Array in HANGS: hang(k[0],k[1],k[2])
	for k: Array in [[-10.6,2],[13.,0],[37.,1]]: drop(k[0],k[1])
	lanes.wet("tk_tile",Vector3(west+.1,.006,MID-3.69),Vector2(east-west-.2,7.375))
	for k: Array in BIKES:
		var at_ := Vector3(k[1],0,MID+out_of(k[2])*3.05)
		var bike: MeshInstance3D = town.loose(k[0],at_,false)
		bike.rotation.y = k[3]
		town.solid.append(Rect2(at_.x-.8,at_.z-.22,1.6,.44))
	var b := Vector3(west+.5,0,2.55)
	town.crate("tk_push","mo_foot",b,.22,-PI*.5,true)
	town.solid.append(Rect2(b.x-.3,b.z-.45,.6,.9))

# 흰 네모 기둥. 밑동은 잿빛 모자이크 타일
func column(x: float,side: int) -> void:
	var o := out_of(side)
	var p := Vector3(x,0,MID+o*(HALF-.3))
	town.crate("tk_white","tk_white",p,.24,0.,true,Vector2(.24,6.6))
	town.crate("tk_mosaic","tk_mosaic",p,.30,0.,true,Vector2(.30,1.22))
	town.crate("tk_white","tk_white",p+Vector3(0,1.22,0),.32,0.,true,Vector2(.32,.04))
	rod(p+Vector3(.17,1.2,o*.05),p+Vector3(.17,6.6,o*.05),.06,"tk_white")
	town.crate("mo_box","mo_foot",p+Vector3(0,2.1,-o*.18),.11,PI if o>0. else 0.)

func hall(west: float,east: float) -> void:
	# 처마 천장 끝에서 아래로 둥글게 부푼 흰 도리
	var edge := [Vector2(2.92,6.90),Vector2(2.80,6.74),Vector2(2.62,6.69),Vector2(2.46,6.76),Vector2(2.38,6.94),Vector2(2.36,7.12)]
	for side in 2:
		var o := out_of(side)
		var of := func(p: Vector2) -> Vector2: return Vector2(MID+o*p.x,p.y)
		strip("tk_soffit",west,east,of.call(Vector2(2.92,6.90)),of.call(Vector2(HALF,EAVE)))
		for i in edge.size()-1:
			var a: Vector2 = of.call(edge[i])
			var b: Vector2 = of.call(edge[i+1])
			strip("tk_white2",west,east,a,b)
		strip("tk_milk",west,east,of.call(Vector2(VR+.02,TOP)),of.call(Vector2(VR+.02,7.10)))
		for y: float in [7.13,7.35,TOP]: rod(Vector3(west,y,MID+o*(VR-.10)),Vector3(east,y,MID+o*(VR-.10)),.06 if y!=7.35 else .035,"tk_white")
		var x := west+.3
		while x<east:      # 도리 위 사다리 난간
			rod(Vector3(x,7.12,MID+o*(VR-.10)),Vector3(x,TOP,MID+o*(VR-.10)),.04,"tk_white")
			x += .62
		x = west+.9
		while x<east-.3:
			town.crate("tk_spot","mo_foot",Vector3(x,6.868,MID+o*3.36),.16,0.,true,Vector2(.16,.02))
			town.face("tk_spot",Vector3(x-.07,6.862,MID+o*3.36-.07),Vector3.RIGHT,Vector3.BACK,Vector2(.14,.14))
			x += 1.85
	var n := 16
	for i in n:
		var a := arc_h(PI*i/n)
		var b := arc_h(PI*(i+1)/n)
		var skin := "tk_clear" if i in [5,6,9,10] else "tk_milk"
		if a.y<b.y: strip(skin,west,east,b,a)
		else: strip(skin,west,east,a,b)
		if i%2==0 and i>0: rod(at(west,arc_h(PI*i/n,.03)),at(east,arc_h(PI*i/n,.03)),.032,"tk_white")
	var x := west+.2
	var k := 0
	while x<east:
		for i in n: rod(at(x,arc_h(PI*i/n,.05)),at(x,arc_h(PI*(i+1)/n,.05)),.15 if k%4==0 else .05,"tk_white")
		x += .925
		k += 1
	x = west+2.4
	while x<east-1.:
		town.lamp(Vector3(x,6.6,MID),"ffe9c6",1.35,9.5)
		x += 5.

# 처마 천장에서 내린 검은 막대, 갓등, 그 밑의 방패 간판. 가게마다 같은 모양이다
func hang(kind: String,x: float,side: int) -> void:
	var o := out_of(side)
	var z := MID+o*2.72
	var s: Vector2 = town.extent("tk_h_blank")
	var tall := [5.40] if kind not in TWINS else [5.66,4.78]
	rod(Vector3(x,6.9,z),Vector3(x,tall[-1]+s.y+.12,z),.06,"tk_iron")
	for i in tall.size():
		var y: float = tall[i]
		town.crate("tk_h_"+(kind if i==0 else "blank"),"tk_iron",Vector3(x,y,z),.10,PI*.5,true)
		town.crate("tk_hood","tk_hood",Vector3(x,y+s.y+.03,z),.34,PI*.5,true,Vector2(s.x+.06,.10))
		town.crate("tk_hood","tk_hood",Vector3(x,y+s.y+.13,z),.20,PI*.5,true,Vector2(s.x-.10,.05))
		for w: float in [-.36,.36]: rod(Vector3(x,y+s.y-.04,z+w),Vector3(x,y+s.y+.05,z+w),.03,"tk_iron")

func mouth() -> void:
	gate(west_-.35,0.)
	gate(east_+.35,PI)
