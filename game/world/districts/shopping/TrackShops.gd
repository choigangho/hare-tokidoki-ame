extends "res://world/districts/station/StationRow.gd"
## B2430. 선로 계단 맞은편 세 칸. 서쪽 끝이 +X, 보도 쪽이 +Z.
const TEAL := "315c59"
const BLUE := "254458"
const GLOW := "f6c581"
const STEP_END := 1.0
const STONE := "928d82"
# 샛길 옆 위층의 누런 골함석(N313 H090·H135)
const OCHRE := "a49a80"
var grain: Texture2D
var flowers := preload("res://world/districts/shopping/FlowerBuckets.gd").new()

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const TRACK_SHOPS_GRAINS := {"plaster":["bfb4a5"],
	"old_wood":["3d2f29","51433e","2f2925"],
	"cement":["77755c"],
	"painted":["315c59","be5726"],
	"painted_wood":["59645a","556158"],
	"pane":["263b3a","293a39","333733"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(TRACK_SHOPS_GRAINS,tint)
	if grained:
		return grained
	if tint==GLOW:
		var lit := StandardMaterial3D.new()
		lit.albedo_color = Color(GLOW)
		lit.emission_enabled = true
		lit.emission = Color(GLOW)
		lit.emission_energy_multiplier = .38
		return lit
	if tint==OCHRE:
		var tin := ShaderMaterial.new()
		tin.shader = preload("res://shaders/RibFascia.gdshader")
		tin.set_shader_parameter("tint",Color(OCHRE))
		tin.set_shader_parameter("pitch",.16)
		return tin
	if tint==STONE:
		var slab := StandardMaterial3D.new()
		slab.albedo_texture = grain
		slab.uv1_triplanar = true
		slab.uv1_world_triplanar = true
		slab.albedo_color = Color(.77,.78,.79)
		return slab
	return super.part_material(tint)

func dress(house: Dictionary,wood: Texture2D,cement: Texture2D,edges: PackedVector2Array) -> void:
	var a: Array = house.poly[6]
	var b: Array = house.poly[5]
	position = Vector3(a[0],house.z,-float(a[1]))
	var along := position.direction_to(Vector3(b[0],position.y,-float(b[1])))
	basis = Basis(along,Vector3.UP,along.cross(Vector3.UP))
	timber = wood
	grain = cement
	load_type()
	# 이미 있는 두 단의 아랫단에서 비탈진 보도까지 한 단을 더 잇는다.
	for i in 15:
		piece(Vector3(.503+i*.906,-.049,(.588+STEP_END)*.5),Vector3(.901,.337,STEP_END-.588),STONE)
	# 동쪽 문 앞의 흙띠에서 도로 쪽으로 9cm 올라가는 돌판.
	for j in 4:
		var d := STEP_END+.25+j*.5
		for x: float in [3.291,3.997]:
			piece(Vector3(x,path_height(d)-.092,d),Vector3(.698,.184,.494),STONE,Basis(Vector3.RIGHT,-.045))
	diner()
	fruit_window()
	var upper := preload("res://world/districts/shopping/TrackUpper.gd").new()
	upper.name = "Upper"
	add_child(upper)
	upper.stand(cement,wood)
	# 샛길 모서리의 인입선은 맞은편 은행으로 넘기지 않는다.
	var cables := HareStreetProps.new()
	add_child(cables)
	var start := to_local(Vector3(213.7,3.18,-49.35))
	var mast := Vector3(.785,6.44,.132)
	piece(mast,Vector3(.061,3.23,.061),"595959")
	for y: float in [5.14,6.05]:
		piece(Vector3(.97,y,.05),Vector3(.44,.059,.225),"51463e")
	for i in 3:
		var end := mast+Vector3(0,.65+i*.396,.064)
		piece(end,Vector3(.099,.078,.18),"444347")
		cables.wire(start+Vector3.UP*[5.78,6.15,8.74][i],end,.28+i*.055,.022)
	cables.finish()
	florist(house,edges)
	for run: Vector3 in [Vector3(.024,2.962,.455),Vector3(3.,4.19,.16),
			Vector3(4.25,4.56,.516),Vector3(4.59,9.11,.16),Vector3(9.15,13.59,.712)]:
		for x: float in [run.x,run.y]:
			var at := to_global(Vector3(x,0,run.z))
			edges.append(Vector2(at.x,at.z))
	finish_parts()
	finish_tubes(rounds,16)
	for child in get_children():
		if child is GeometryInstance3D and not child is Label3D:
			child.visibility_range_end = 78.
			child.visibility_range_end_margin = 5.

func path_height(d: float) -> float:
	return .041+.045*(d-STEP_END)

func floor_at(flat: Vector2) -> float:
	var p := to_local(Vector3(flat.x,position.y,flat.y))
	if p.x>2.94 and p.x<4.35 and p.z>STEP_END and p.z<STEP_END+2.:
		return position.y+path_height(p.z)
	if p.x<.05 or p.x>13.645 or p.z<.39 or p.z>STEP_END:
		return NAN
	return position.y+(.26 if p.z<.6 else .1195)

func diner() -> void:
	# 어두운 격자창 안쪽에 비치는 주방 빛.
	piece(Vector3(1.512,1.659,.343),Vector3(2.667,1.467,.027),GLOW)
	for i in 23:
		piece(Vector3(.205+i*.118,1.659,.369),Vector3(.023,1.5,.026),WALNUT)
	for y: float in [.92,1.359,2.104,2.417]:
		piece(Vector3(1.511,y,.382),Vector3(2.786,.056,.089),CEDAR)
	for x: float in [.138,1.516,2.885]:
		piece(Vector3(x,1.659,.398),Vector3(.074,1.564,.076),WALNUT)
	piece(Vector3(1.518,.897,.254),Vector3(2.934,.094,.421),WALNUT)
	piece(Vector3(1.423,.642,.405),Vector3(2.797,.512,.054),WALNUT)
	for i in 23:
		piece(Vector3(.083+i*.122,.652,.441),Vector3(.115,.434,.032),CEDAR)
	# 격자 옆 두 짝 미닫이와 손잡이. 불빛은 유리 안쪽까지만 보인다.
	for x: float in [3.342,3.998]:
		piece(Vector3(x,1.474,.073),Vector3(.641,1.994,.038),CEDAR)
		piece(Vector3(x,1.713,.106),Vector3(.544,1.332,.021),"bda278")
		for j in 6:
			piece(Vector3(x+(j-2.5)*.094,1.71,.131),Vector3(.022,1.378,.046),WALNUT)
		for y: float in [.523,1.04,1.71,2.365]:
			piece(Vector3(x,y,.132),Vector3(.641,.057,.055),WALNUT)
	piece(Vector3(3.587,1.318,.175),Vector3(.032,.279,.058),INK)
	piece(Vector3(2.512,1.534,.462),Vector3(.336,.812,.073),WALNUT)
	piece(Vector3(2.512,1.534,.505),Vector3(.28,.76,.021),PAPER)
	letter("本\n日\nの\n定\n食",Vector3(2.512,1.55,.529),.097,INK)
	# N303. 차양 아래로 보이는 주황색 법랑 띠와 유리 양옆의 가는 테두리.
	const ENAMEL := "be5726"
	piece(Vector3(2.27,2.795,.98),Vector3(4.45,.438,.15),ENAMEL)
	for x: float in [.096,2.918,4.427]:
		piece(Vector3(x,1.511,.406),Vector3(.105,2.238,.072),ENAMEL)
	piece(Vector3(1.502,.59,.474),Vector3(2.82,.348,.027),ENAMEL)
	letter("ゆうなぎ食堂",Vector3(2.26,2.795,1.071),.257,CREAM)
	# 출입구 천과 등은 바깥 기둥 쪽에 붙인다.
	piece(Vector3(3.638,2.526,.198),Vector3(1.37,.048,.098),CEDAR)
	for i in 3:
		var x := 3.219+i*.414
		piece(Vector3(x,2.155,.251),Vector3(.403,.721,.024),BLUE)
		letter(["お","食","事"][i],Vector3(x,2.143,.271),.204,CREAM)
	var light := preload("res://world/districts/station/StationRow.gd").new()
	add_child(light)
	light.position.y = .755
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	light.lantern(s,Vector3(4.385,1.226,.497),.206,.708,0)
	light.finish_tubes(light.rounds)
	var lamp := MeshInstance3D.new()
	lamp.mesh = s.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/PaperLight.gdshader")
	lamp.material_override = mat
	light.add_child(lamp)

# 기존 문턱 안쪽에 놓은 청과점. 오른쪽 한 칸은 미닫이문이다.
func fruit_window() -> void:
	piece(Vector3(6.85,2.797,.998),Vector3(4.4,.468,.12),TEAL)
	letter("坂の実 青果店",Vector3(6.85,2.795,1.073),.249,PAPER)
	piece(Vector3(6.85,1.57,.172),Vector3(4.37,2.184,.032),"293a39")
	for i in 6:
		piece(Vector3(4.716+i*.853,1.56,.217),Vector3(.048,2.25,.064),"9c9c90")
	for y: float in [.51,2.26,2.62]:
		piece(Vector3(6.85,y,.215),Vector3(4.34,.058,.059),"969680")
	for j in 2:
		var y := .79+.45*j
		piece(Vector3(6.38,y,.251),Vector3(3.28,.109,.102),CEDAR)
		for i in 16:
			var color: String = ["c5762b","d4b24b","7b9344","aa4839"][((i>>2)+j)%4]
			var fruit := Vector3(4.89+i*.199,y+.109+.012*sin(i*3.4+j),.242)
			tube(rounds,fruit,.076,.086,color)
			tube(rounds,fruit+Vector3.UP*.051,.054,.034,color)
			if i%2:
				piece(fruit+Vector3.UP*.073,Vector3(.041,.012,.029),"556737")
	piece(Vector3(8.39,1.36,.263),Vector3(.027,.336,.062),PAPER)

func side_window(house: Dictionary,edges: PackedVector2Array) -> void:
	# 골목에서 돌아서면 보이는 꽃집 옆창. 두 창 사이에 벽등과 작은 상호판을 단다.
	var corner: Array = house.poly[4]
	var start: Array = house.poly[5]
	var origin := to_local(Vector3(start[0],house.z,-float(start[1])))
	var right := origin.direction_to(to_local(Vector3(corner[0],house.z,-float(corner[1]))))
	var wall := Basis(right,Vector3.UP,right.cross(Vector3.UP))
	# N313에서 보이는 샛길 옆면. 기존 창과 화분 뒤에 판벽을 맞춘다.
	var length := origin.distance_to(to_local(Vector3(corner[0],house.z,-float(corner[1]))))
	var face := origin+wall.x*length*.5
	piece(face+wall*Vector3(0,1.61,.006),Vector3(length,3.21,.018),"3d2f29",wall)
	for x: float in [.12,2.88,4.08,length-.15]:
		piece(origin+wall*Vector3(x,1.61,.026),Vector3(.075,3.22,.05),"382e2a",wall)
	# 골목 폭은 건드리지 않고 기존 지붕 위로 보이는 부분만 추정한다.
	var upper := face-wall.z*1.74
	# 보도 지붕 위로 드러나는 골함석 벽과 얇은 지붕 끝. 앞면은 옛 창 위 차양을 덮을 만큼 내민다.
	piece(upper+Vector3.UP*3.8,Vector3(length,.82,3.54),"3d2f29",wall)
	upper += wall.z*.40
	piece(upper+Vector3.UP*5.27,Vector3(length,2.60,4.34),OCHRE,wall)
	piece(upper+Vector3.UP*6.60,Vector3(length+.12,.07,4.50),"51433e",wall)
	for x: float in [.05,length-.05]:
		piece(origin+wall*Vector3(x,5.27,.84),Vector3(.10,2.60,.05),"51433e",wall)
	# 샛길 어귀에 홀로 남은 높은 콘크리트 담. 지붕 위로 2m 넘게 솟는다.
	piece(origin+wall*Vector3(length-.21,6.24,-1.35),Vector3(.38,4.58,3.2),"77755c",wall)
	var sign_at := origin+wall*Vector3(3.52,1.64,.036)
	piece(sign_at,Vector3(.54,.726,.064),TEAL,wall)
	piece(sign_at+wall.z*.034,Vector3(.493,.679,.013),PAPER,wall)
	letter("花",sign_at+wall*Vector3(0,.071,.045),.311,TEAL,wall.get_euler().y,32.)
	letter("雨あがり",sign_at+wall*Vector3(0,-.198,.045),.082,TEAL,wall.get_euler().y,21.)
	piece(sign_at+wall*Vector3(0,.574,.083),Vector3(.054,.049,.236),TEAL,wall)
	tube(rounds,sign_at+wall*Vector3(0,.525,.179),.105,.049,TEAL)
	tube(rounds,sign_at+wall*Vector3(0,.483,.179),.068,.058,GLOW)
	# 큰 창에 드리운 흰 천과 그 아래 종이, 샛길 쪽의 짙은 살문(N313 H135)
	piece(origin+wall*Vector3(1.66,1.98,.095),Vector3(1.80,.72,.015),"e4dac0",wall)
	piece(origin+wall*Vector3(1.66,1.36,.090),Vector3(1.62,.44,.012),PAPER,wall)
	var door := origin+wall*Vector3(4.956,1.27,.12)
	piece(door,Vector3(1.12,2.30,.05),"333733",wall)
	for x: float in [-.56,0.,.56]:
		piece(door+wall*Vector3(x,0,.035),Vector3(.06,2.36,.06),"2f2925",wall)
	for y: float in [-1.12,-.35,1.15]:
		piece(door+wall*Vector3(0,y,.035),Vector3(1.18,.07,.06),"2f2925",wall)
	for i in 12:
		piece(door+wall*Vector3(-.49+i*.089,0,.032),Vector3(.018,2.24,.03),"2f2925",wall)
	piece(door+wall*Vector3(-.28,.42,.056),Vector3(.24,.32,.01),PAPER,wall)
	for s: Vector2 in [Vector2(1.66,1.94)]:
		var pane := origin+wall*Vector3(s.x,1.69,.026)
		piece(pane,Vector3(s.y-.11,1.32,.014),"333733",wall)
		for j in 9:
			piece(pane+wall*Vector3((j-4)*(s.y-.16)/9.,0,.013),Vector3(.018,1.31,.019),"685f51",wall)
		var ledge := origin+wall*Vector3(s.x,.96,.16)
		piece(ledge,Vector3(s.y,.067,.325),CEDAR,wall)
		piece(ledge+wall*Vector3(0,.091,.154),Vector3(s.y,.152,.034),TEAL,wall)
		for d: float in [-1.,1.]:
			var anchor := ledge+wall.x*d*(s.y*.5-.092)
			var front := to_global(anchor+wall.z*.158)
			edges.append(Vector2(front.x,front.z))
			span(anchor-wall.z*.13-Vector3.UP*.297,anchor+wall.z*.118,.032,.037,TEAL)
		var count := 7 if s.x<3. else 4
		for i in count:
			var pot := ledge+wall.x*(i-(count-1)*.5)*.249
			tube(rounds,pot+Vector3.UP*.126,.104,.193,"ae7350")
			tube(rounds,pot+Vector3.UP*.216,.114,.026,"ae7350")
			tube(rounds,pot+Vector3.UP*.232,.098,.009,INK)
			flowers.bunch(pot+Vector3.UP*.239,.211+.058*sin(i*2.4),Color("efabb4" if i%3 else "f8ecd3"),8)
	var pipe := origin+wall*Vector3(6.37,0,.077)
	tube(rounds,pipe+Vector3.UP*1.652,.048,3.351,"94958c")
	for h: float in [.27,1.334,2.87]:
		tube(rounds,pipe+Vector3.UP*h,.059,.036,TEAL)
		piece(pipe+Vector3.UP*h-wall.z*.046,Vector3(.12,.044,.083),TEAL,wall)

func florist(house: Dictionary,edges: PackedVector2Array) -> void:
	piece(Vector3(11.415,3.175,.245),Vector3(4.295,.74,.094),TEAL)
	piece(Vector3(11.415,3.175,.303),Vector3(4.17,.63,.038),PAPER)
	letter("雨 あ が り 花 店",Vector3(11.415,3.185,.341),.36,TEAL)
	piece(Vector3(11.41,2.692,.875),Vector3(4.164,.223,.042),TEAL)
	letter("花束　　切り花　　鉢植え",Vector3(11.41,2.695,.905),.115,CREAM)
	# 보도 양쪽에서 읽히는 작은 돌출 간판.
	piece(Vector3(13.548,3.10,.691),Vector3(.119,.80,.92),TEAL)
	for side: float in [-1.,1.]:
		piece(Vector3(13.548+side*.062,3.10,.70),Vector3(.015,.70,.80),PAPER)
		letter("花",Vector3(13.548+side*.076,3.11,.70),.50,TEAL,side*PI/2)
	piece(Vector3(11.417,1.51,.175),Vector3(3.992,2.127,.128),"263b3a")
	for i in 21:
		piece(Vector3(9.536+i*.187,1.596,.244),Vector3(.183,1.99,.027),"59645a" if i%4 else "556158")
	for i in 5:
		piece(Vector3(9.468+i*.975,1.51,.316),Vector3(.056,2.124,.341),TEAL)
	for y: float in [.532,1.413,2.438]:
		piece(Vector3(11.416,y,.458),Vector3(3.994,.074,.524),CEDAR)
		piece(Vector3(11.416,y-.023,.703),Vector3(4.035,.081,.047),TEAL)
	for i in 4:
		piece(Vector3(9.951+.975*i,2.379,.493),Vector3(.613,.024,.065),GLOW)
	flowers.rng.seed = 2430
	var hydrangea := HareBorder.new().build(true)
	for j in 2:
		for i in 8:
			var x := 9.711+i*.487+flowers.rng.randf_range(-.034,.034)
			var y := .57+.881*j
			var z := .48+flowers.rng.randf_range(-.043,.036)
			var h := .178+.036*((i+2*j)%4)
			var bucket := "809892" if j else "ae7350"
			if (j==0 and i in [0,4,7]) or (j==1 and i==3):
				var pot := MeshInstance3D.new()
				pot.mesh = hydrangea
				pot.position = Vector3(x,y+.019,z)
				pot.rotation.y = i*1.35
				pot.scale = Vector3.ONE*(.79+.09*sin(i))
				add_child(pot)
				continue
			tube(rounds,Vector3(x,y+h*.5,z),.133,h,bucket)
			tube(rounds,Vector3(x,y+h,z),.142,.019,PAPER)
			tube(rounds,Vector3(x,y+h+.011,z),.129,.009,INK)
			for dy: float in [.026,h-.034]:
				tube(rounds,Vector3(x,y+dy,z),.137,.015,bucket)
			var tint: String = ["efba39","db5344","ffb09c","f9ede1","af84bf","fc9544"][((i>>1)+3*j)%6]
			flowers.bunch(Vector3(x,y+h+.012,z),.483+.023*((i+j)%4),Color(tint),13)
			if i%3==1:
				piece(Vector3(x,y+.094,z+.136),Vector3(.121,.082,.016),CREAM)
				letter("雨あがり",Vector3(x,y+.095,z+.148),.024,TEAL,0.,6.)
	# 진열대 앞 종이 가격표.
	for i in 4:
		var x := 9.956+i*.976
		piece(Vector3(x,1.4,.738),Vector3(.276,.114,.02),CREAM)
		letter(["一輪  180円","一輪  220円","一輪  250円","一輪  150円"][i],Vector3(x,1.411,.755),.037,INK,0.,11.)
	side_window(house,edges)
	var display := MeshInstance3D.new()
	display.mesh = flowers.mesh_from_faces()
	add_child(display)
