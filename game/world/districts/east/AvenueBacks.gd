extends "res://world/districts/east/HighStreet.gd"
## 육교 동쪽 큰길에서 보이는 본통 북쪽 집들의 뒷면과 보도 난간. N247·N230·N241 사진에서 쟀다.
## 카메라는 집터 모서리 방향으로 맞췄다(N247 눈높이 약 2.0 m, N230 약 1.65 m, 추정).
const CREAM := "2#c9c09f"
const MAUVE := "2#94796c"
const BEIGE := "2#c2ab8b"
const WHITE_TILE := "1#cfcdc6"
const ALU := "b9bab3"
const RUST := "6f5244"
const BLACK := "2b2b2b"
const KERB := "a29f94"
# 검은 난간. 사이는 사람이 드나드는 틈과 전봇대 자리다.
const RAILS := [[78.6,83.5],[88.6,93.2],[94.2,106.]]
var feet := PackedVector3Array()

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	var homes := {}
	for house: Dictionary in world.houses:
		if house.id in ["B2495","B2497","B2499"]:
			homes[house.id] = house
	cream_house(homes.B2495)
	brown_house(homes.B2497)
	tea_back(homes.B2499,homes.B2497)
	wall = Transform3D.IDENTITY
	for run: Array in RAILS:
		railing(run[0],run[1],height)
	pole(93.7,height)
	close("AvenueRail_")

# 바닥 모양대로 세운 덩어리. 점은 위에서 보아 시계 방향(지도 동·북)이다.
func prism(points: Array,low: float,high: float,tint: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := points.size()
	for i in n:
		var a := Vector3(points[i].x,0,-points[i].y)
		var c := Vector3(points[(i+1)%n].x,0,-points[(i+1)%n].y)
		st.set_normal((c-a).cross(Vector3.UP).normalized()*-1.)
		var q := [a+Vector3.UP*low,a+Vector3.UP*high,c+Vector3.UP*high,c+Vector3.UP*low]
		for k: int in [0,2,1,0,3,2]:
			st.add_vertex(q[k])
	st.set_normal(Vector3.UP)
	for i in range(1,n-1):
		for k: int in [0,i,i+1]:
			st.add_vertex(Vector3(points[k].x,high,-points[k].y))
	var mat := part_material(tint).duplicate()
	if mat is BaseMaterial3D:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := MeshInstance3D.new()
	body.mesh = st.commit()
	body.material_override = mat
	body.name = "Block"
	add_child(body)

func pane(x0: float,x1: float,low: float,high: float,z: float,sheets: int,tint:=ALU) -> void:
	var m := (x0+x1)*.5
	var y := (low+high)*.5
	b(m,y,z,x1-x0,high-low,.03,"5d6462")
	for i in sheets+1:
		b(lerpf(x0,x1,float(i)/sheets),y,z+.03,.05,high-low+.05,.05,tint)
	for at: float in [low,high]:
		b(m,at,z+.03,x1-x0+.05,.05,.06,tint)
	b(m,low-.05,z+.06,x1-x0+.12,.04,.14,"8d8977")

# 크림색 2층집: 위층 긴 창 셋, 아래층 문과 작은 창, 바닥 환기창
func cream_house(house: Dictionary) -> void:
	var w := face(house,3,3.70)
	b(w*.5,2.80,.07,w+.10,5.72,.16,CREAM)
	b(w*.5,5.68,.16,w+.24,.10,.42,"a9a893")
	b(w*.5,2.46,.17,w+.08,.05,.05,"a09878")
	pane(.10,1.67,3.58,4.50,.16,2)
	pane(1.84,3.57,3.58,4.50,.16,2)
	pane(3.76,4.52,3.62,4.50,.16,1)
	pane(.10,1.66,1.52,2.06,.16,2)
	pane(2.52,3.26,1.30,2.08,.16,2)
	pane(4.74,5.38,1.54,2.06,.16,2)
	pane(1.80,2.25,.32,.82,.16,2,BLACK)
	for x: float in [.42,2.66]:
		b(x,2.28,.19,.24,.14,.09,"3a3936")
	b(3.95,1.06,.165,.80,1.92,.05,"98968c")
	b(3.95,1.44,.195,.62,.92,.03,PANE)
	b(3.95,.10,.32,.90,.16,.34,"9b9788")
	b(-.03,2.75,.20,.09,5.5,.09,"7a6a5c")
	close("CreamBack_")

# 갈색 3층집: 흰 아래층 셔터 둘, 층마다 둥근 띠와 넓은 창
func brown_house(house: Dictionary) -> void:
	var p: Array = house.poly
	var east := Vector2(p[3][0],p[3][1])
	var west := Vector2(p[2][0],p[2][1])
	var inner_west := west+(Vector2(p[1][0],p[1][1])-west).normalized()*6.4
	var inner_east := east+(Vector2(p[4][0],p[4][1])-east).normalized()*6.4
	var w := face(house,2,3.75)
	prism([west,east,inner_east,inner_west],3.4,14.45,MAUVE)
	b(w*.5,5.45,.06,w+.04,11.0,.12,MAUVE)
	b(w*.5,1.42,.10,w+.02,2.86,.18,WHITE_TILE)
	shutter(.74,2.40,.0,2.40,"0#bdbcb4",.20)
	shutter(4.16,1.22,.0,2.40,"0#b5b2a6",.20)
	for y: float in [3.22,6.72]:
		for k in 5:
			var t := (k-2)/2.
			b(w*.5,y+t*.26,.13+.13*sqrt(maxf(0.,1.-t*t)),w+.04,.135,.16,"7d5c4e")
		b(w*.5,y-.34,.17,w+.04,.03,.02,"54382f")
	b(w*.5,10.90,.08,w+.10,.16,.26,"7a6257")
	for y: float in [4.12,7.20]:
		var high := y+(2.30 if y<5 else 2.70)
		b(w*.5,(y+high)*.5,.13,4.90,high-y,.03,"4d585c")
		for i in 6:
			b(.60+i*.97,(y+high)*.5,.16,.06,high-y,.06,"54504b")
		for at: float in [y,y+.72,high]:
			b(w*.5,at,.16,4.92,.05,.06,"54504b")
	for x: float in [.20,w-.18]:
		b(x,7.0,.16,.36,7.6,.16,"8a6f63")
	b(w-.04,5.4,.26,.09,10.6,.09,"54433b")
	b(5.66,1.30,.26,.24,.34,.16,"5a5c57")
	close("BrownBack_")

# 베이지 집: 긴 뒷벽과 지붕이 한 단 높은 차고. 초록 글자는 비운다.
func tea_back(house: Dictionary,neighbor: Dictionary) -> void:
	var w := face(house,2,3.93)
	b(w*.5,3.62,.07,w+.04,7.36,.16,BEIGE)
	b(w*.5,7.30,.08,w+.10,.08,.26,"8d7b62")
	pane(.55,2.25,2.86,4.10,.16,2)
	pane(3.92,6.60,2.86,4.14,.16,4)
	for item: Array in [[1.40,2.10,4.36],[5.26,3.10,4.40]]:
		b(item[0],item[2],.28,item[1],.07,.36,"5d4a38")
	b(w*.5+.2,2.12,.24,w-.5,.07,.26,"5d4a38")
	for item: Array in [[.82,2.70],[2.96,4.30],[5.56,6.40],[6.68,7.50]]:
		pane(item[0],item[1],1.18,1.84,.16,2)
		var count := roundi((item[1]-item[0])/.11)
		for i in count+1:
			b(lerpf(item[0],item[1],float(i)/count),1.51,.25,.02,.74,.02,"77776f")
	b(4.77,.93,.17,.74,1.84,.05,"d9d6cb")
	b(4.77,1.36,.20,.18,.50,.02,PANE)
	b(4.05,3.05-.62,.18,.22,.16,.08,"4a3a30")
	cooler(6.98,2.72,.32)
	b(.03,3.5,.20,.09,7.0,.09,"5b3f34")
	close("TeaBack_")
	# 옆집과의 틈을 채우는 차고
	var a := Vector2(house.poly[2][0],house.poly[2][1])
	var c := Vector2(neighbor.poly[3][0],neighbor.poly[3][1])+Vector2(.02,.02)
	face({"poly":[[c.x,c.y],[a.x,a.y]]},0,3.88)
	w = a.distance_to(c)
	prism([c,a,Vector2(280.55,91.95),Vector2(277.05,90.55)],3.5,11.75,BEIGE)
	b(w*.5,3.90,.05,w+.02,7.94,.10,BEIGE)
	b(w*.5,7.86,.06,w+.08,.08,.24,"8d7b62")
	pane(1.26,2.60,3.46,4.44,.11,2)
	b(1.94,4.74,.24,1.80,.07,.36,"5d4a38")
	b(w*.5,2.60,.14,w,.07,.14,"5d4a38")
	shutter(1.0,2.10,.0,2.20,"0#777b7c",.13)
	close("Garage_")
	for i in 11:
		var p := a.lerp(c,i/10.)
		feet.append(Vector3(p.x,3.88,-p.y)+wall.basis.z*-.25)

func railing(from: float,to: float,height: Callable) -> void:
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	var count := maxi(1,roundi((to-from)*.86/1.9))
	var prev := Vector3.ZERO
	for i in count+1:
		var t := lerpf(from,to,float(i)/count)
		var k := floori(t)
		var q := avenue.lane(k,-2).lerp(avenue.lane(k+1,-2),t-k)
		var y: float = height.call(Vector2(q.x,q.z))
		var p := Vector3(q.x,y if is_finite(y) else q.y,q.z)
		piece(p+Vector3.UP*.52,Vector3(.07,.84,.07),BLACK)
		piece(p+Vector3.UP*.96,Vector3(.085,.05,.085),BLACK)
		if i>0:
			span(prev+Vector3.UP*.07,p+Vector3.UP*.07,.24,.16,KERB)
			for h: float in [.40,.64,.88]:
				span(prev+Vector3.UP*h,p+Vector3.UP*h,.045,.055,BLACK)
			var steps := ceili(prev.distance_to(p)/.4)
			for s in steps+1:
				feet.append(prev.lerp(p,float(s)/steps))
		prev = p

# N230의 전봇대. 노랑·검정 띠는 있고 번호판과 광고는 뺐다. 전선은 아직 없다.
func pole(t: float,height: Callable) -> void:
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	var k := floori(t)
	var q := avenue.lane(k,-2).lerp(avenue.lane(k+1,-2),t-k)
	var y: float = height.call(Vector2(q.x,q.z))
	var p := Vector3(q.x,y if is_finite(y) else q.y,q.z)
	var masts := {}
	tube(masts,p+Vector3.UP*4.6,.17,9.2,"8f928f")
	tube(masts,p+Vector3.UP*1.05,.178,.66,"25262a")
	for i in 8:
		var turn := Basis(Vector3.UP,TAU*i/8.)
		piece(p+Vector3.UP*1.05+turn*Vector3(0,0,.178),Vector3(.045,.56,.012),"d59a2c",turn)
	for h: float in [2.6,5.4,7.6]:
		tube(masts,p+Vector3.UP*h,.182,.06,"6f726f")
	finish_tubes(masts,16)
	for s in 3:
		feet.append(p)
