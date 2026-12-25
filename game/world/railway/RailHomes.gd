extends "res://world/districts/hillside/RidgeLaundry.gd"
## 선로에서 세 번째 층계참까지. RailLanding의 계단 좌표를 쓴다.
var blocks: Material
var rough: Texture2D
const PLASTER := "807970"
const WORN := "645f5b"

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"brick":["743f35","874e40","794337","81483d","65352d","945648","673d33","593c34"],
	"cement":["5b3931","706761","b3a998","9f9991"],
	"plaster":["d2d1ce","e7e6e4","e0deda","dddcd6","dad9cf","deddd7","d5c5ad","cdcac4"],
	"wood":["493129","392d29","483932","3b302c","362b26","613d3b"],
	"painted":["352924","414545","655b4b","342921","76787a"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint=="blocks":
		return blocks
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==PLASTER:
		mat.albedo_texture = concrete
		mat.albedo_color = Color("aba9a6")
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE*.71
	if tint==WORN:
		mat.albedo_texture = rough
		mat.albedo_color = Color("7f8592")
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE*.21
	return mat

func dress(wall: Material,grain: Texture2D) -> Array:
	blocks = wall
	concrete = grain
	rough = preload("res://world/districts/west/LookoutBank.gd").stair_grain(grain)
	# 서쪽 목조 주택의 집터가 계단 쪽으로 9도 돌아선다. 화단 바깥을 따라 두 번 물린다.
	west(1.62,5.09,-1.51)
	west(5.09,6.77,-1.44)
	west(6.77,8.42,-1.224)
	# 창 아래 옹벽의 물빠짐 구멍.
	for t: float in [2.18,3.75,4.67]:
		tube(pipes,Vector3(-1.501,8.06,-t),.045,.046,STONE,PI/2)
		tube(pipes,Vector3(-1.477,8.06,-t),.032,.008,DARK,PI/2)
	# 동쪽 아래 실외기 받침과 집 사이의 경사면을 받친다.
	piece(Vector3(2.5,7.681,-3.217),Vector3(1.89,.075,3.649),STONE)
	piece(Vector3(1.913,7.637,-5.826),Vector3(.874,.64,1.585),"blocks")
	piece(Vector3(1.913,7.964,-5.826),Vector3(.91,.092,1.592),STONE)
	var plants: Array = []
	foot_lane(plants)
	inner_lane(plants)
	# 기존 화단이 끝나는 곳부터 문 앞 석축까지 세 단으로 잇는다.
	for j in 3:
		var t := 7.12+j*.99
		var h := 8.372+j*.275
		piece(Vector3(1.606,h-.72,-t),Vector3(1.548,1.403,.99),"blocks")
		piece(Vector3(1.557,h,-t),Vector3(1.333,.072,.951),"514334")
		piece(Vector3(.878,h,-t),Vector3(.134,.158,.984),STONE)
		piece(Vector3(1.61,h,-t+.454),Vector3(1.54,.145,.088),STONE)
		for i in 6:
			var at := to_global(Vector3(1.129+.36*(i%3),h+.021,-t+.158-.35*floorf(i/3.)))
			plants.append(["ajisai" if i==1+j else "sedge",at.x,at.y,at.z,.66+.047*i,i*1.87+j])
	drainage()
	middle_landing()
	finish_parts()
	finish_tubes(pipes)
	window_rack()
	west_window()
	for part: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		part.visibility_range_end = 78.
		part.visibility_range_end_margin = 6.
	return plants

func drainage() -> void:
	# 기초가 뒤로 빠지는 꺾임부터 실외기 받침 끝까지. 문턱과 배수로는 같은 높이.
	piece(Vector3(1.485,10.432,-15.183),Vector3(1.478,.226,3.994),STONE)
	# 난간 아래의 폭을 남겨 두고 물받이를 세 장으로 나눈다.
	for i in 3:
		var t := 13.991+i*1.227
		piece(Vector3(1.163,10.549,-t),Vector3(.248,.025,1.218),DARK)
		for side: float in [-.12,.12]:
			piece(Vector3(1.163+side,10.559,-t),Vector3(.019,.029,1.218),ZINC)
		for j in 22:
			piece(Vector3(1.163,10.567,-t+(j-10.5)*.055),Vector3(.238,.015,.021),ZINC)
	# 굽어 들어가는 벽 하단과 실외기 바닥 뒤의 옹벽.
	span(Vector3(1.51,10.726,-13.258),Vector3(1.919,10.726,-13.354),.119,.433,STONE)
	span(Vector3(1.919,10.726,-13.326),Vector3(1.819,10.726,-15.686),.119,.433,STONE)
	piece(Vector3(1.31,11.057,-17.683),Vector3(1.129,1.27,1.18),"blocks")
	piece(Vector3(1.31,11.71,-17.683),Vector3(1.147,.094,1.195),STONE)
	# 난간이 끝나는 윗길의 좁은 틈은 현관참 앞까지만 메운다.
	piece(Vector3(1.185,11.694,-18.766),Vector3(.904,2.08,.994),"blocks")
	piece(Vector3(1.185,12.753,-18.766),Vector3(.904,.104,.994),STONE)
	# 집 쪽으로 난간을 꺾어 한 층 아래 실외기 쪽으로 열린 모서리를 막는다.
	var iron := "254a46"
	for h: float in [13.237,13.687]:
		piece(Vector3(1.101,h,-18.518),Vector3(.914,.048,.048),iron)
	piece(Vector3(1.454,13.25,-18.518),Vector3(.052,.911,.052),iron)
	piece(Vector3(1.454,12.837,-18.518),Vector3(.114,.076,.114),DARK)
	# 실외기 응축수 호스가 받침 앞을 돌아 배수로 위에 끝난다.
	tube(pipes,Vector3(1.392,10.805,-16.048),.021,.397,ZINC)
	span(Vector3(1.392,10.996,-16.048),Vector3(1.553,11.043,-16.048),.042,.042,ZINC)
	span(Vector3(1.392,10.614,-16.048),Vector3(1.223,10.599,-16.048),.042,.042,ZINC)

func west(a: float,b: float,x: float) -> void:
	piece(Vector3(x-.56,7.131,-(a+b)*.5),Vector3(1.12,3.057,b-a),"blocks")
	var n := ceili((b-a)/.9)
	var depth := (b-a)/n
	for i in n:
		piece(Vector3(x-.545,8.692,-a-depth*(i+.5)),Vector3(1.144,.102,depth-.006),STONE)

func window_rack() -> void:
	# 창틀 양끝을 잇는 방향을 기준으로 장대와 벽 받침을 함께 돌린다.
	var rack := preload("res://world/districts/hillside/RidgeLaundry.gd").new()
	add_child(rack)
	var along := Vector3(-.12,0,1.646).normalized()
	rack.basis = Basis(along,Vector3.UP,along.cross(Vector3.UP))
	rack.position = Vector3(2.156,8.035,-7.133)
	for x: float in [-.947,.947]:
		rack.piece(Vector3(x,1.903,.019),Vector3(.056,.397,.094),DARK)
		rack.piece(Vector3(x,2.047,.297),Vector3(.039,.046,.617),ZINC)
		rack.span(Vector3(x,1.725,.046),Vector3(x,2.026,.474),.027,.029,ZINC)
		rack.piece(Vector3(x,2.092,.524),Vector3(.053,.052,.064),DARK)
	rack.tube(rack.pipes,Vector3(0,2.094,.525),.017,2.133,ZINC,PI/2)
	rack.cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	rack.towel(-.493,.412,.699,Color("618797"),Color("ded6bf"))
	rack.towel(-.078,.319,.454,Color("ddd7bf"),Color("986753"))
	rack.towel(.524,.421,.616,Color("a7b7ae"),Color("697889"))
	rack.finish_cloth()
	rack.finish_parts()
	rack.finish_tubes(rack.pipes)

func west_window() -> void:
	var vines := preload("res://world/districts/shopping/DyeBend.gd").new()
	add_child(vines)
	vines.position = Vector3(-1.478,8.743,-3.653)
	vines.rotation.y = PI*.5
	vines.leaves.rng.seed = 439
	vines.trough(0.,-.222,1.236,HareBorder.new().build(false,false))
	vines.spill(.085,0.,0.,9,.855)
	vines.spill(-.546,0.,0.,4,.385)
	vines.finish_bank()
	var side_vines := preload("res://world/districts/shopping/DyeBend.gd").new()
	add_child(side_vines)
	side_vines.position = Vector3(-.715,8.48,-1.41)
	side_vines.rotation.y = PI*.5
	side_vines.leaves.rng.seed = 9256
	side_vines.spill(0.,0.,.035,24,1.23)
	side_vines.finish_bank()
	# 서쪽 미닫이문. 위쪽 받침을 계단 안으로 내밀지 않게 짧게 붙인다.
	var eave := HareStructure.new()
	add_child(eave)
	var front := Vector3(.996072,0,-.088542).normalized()
	eave.global_transform = Transform3D(Basis(Vector3.UP.cross(front),Vector3.UP,front),Vector3(206.98097,9.04,-94.75098))
	eave.piece(Vector3(0,2.591,.303),Vector3(2.256,.048,.677),DARK,Basis(Vector3.RIGHT,.134))
	eave.piece(Vector3(0,2.511,.632),Vector3(2.29,.092,.049),DARK)
	eave.piece(Vector3(0,2.496,.481),Vector3(2.154,.087,.069),OAK)
	for i in 9:
		eave.span(Vector3((i-4)*.254,2.584,0),Vector3((i-4)*.254,2.502,.604),.054,.062,OAK)
	for side: float in [-.925,.701]:
		eave.span(Vector3(side,2.109,.027),Vector3(side,2.488,.472),.052,.054,OAK)
	eave.piece(Vector3(0,1.946,.069),Vector3(.355,.153,.138),DARK)
	eave.piece(Vector3(0,1.946,.144),Vector3(.288,.108,.043),"ded1b6")
	eave.finish_parts()

# N256. 철길 쪽에서 긴 참까지 돌담과 벽돌집 사이로 올라간다.
func foot_lane(plants: Array) -> void:
	# 기초를 따라 낮은 턱이 차츰 높아져 위쪽 옹벽과 이어진다.
	for i in 5:
		var h := 6.08+.174*(i+1)
		for side: float in [-1.,1.]:
			piece(Vector3(side*.628,h-.15,-1.015-i*.31),Vector3(.156,.41,.31),WORN)
			piece(Vector3(side*.625,h+.019,-.843-i*.31),Vector3(.145,.089,.044),WORN)
		piece(Vector3(0,h+.006,-1.015-i*.31),Vector3(1.112,.012,.308),WORN)
		piece(Vector3(0,h-.083,-.871-i*.31),Vector3(1.33,.176,.02),WORN)
	piece(Vector3(0,6.954,-3.53),Vector3(1.146,.012,2.24),WORN)
	tube(pipes,Vector3(-.13,6.962,-2.74),.074,.008,"44403b")
	piece(Vector3(.73,6.76,-2.69),Vector3(.205,1.4,3.88),PLASTER)
	piece(Vector3(.736,7.23,-2.66),Vector3(.14,.74,3.62),PLASTER)
	piece(Vector3(.828,7.474,-.98),Vector3(.123,.24,.289),PLASTER)
	piece(Vector3(1.62,6.56,-.619),Vector3(1.67,1.41,.39),PLASTER)
	piece(Vector3(1.49,6.64,-2.94),Vector3(1.38,1.1,4.08),PLASTER)
	# 집 옆 미닫이문과 벽돌 모서리. 앞길 쪽으로는 N260 현관이 이어진다.
	piece(Vector3(2.83,8.156,-2.94),Vector3(1.30,4.49,3.88),"593c34")
	# 두 벽이 서로 다른 각도로 만나므로 길 쪽 짧은 면은 양 끝에서 직접 잇는다.
	var corner := Vector3(2.145,0,-1.015)
	var join := Vector3(3.654,0,-.268)
	span(corner+Vector3.UP*8.337,join+Vector3.UP*8.337,.13,4.12,"5b3931")
	span(corner+Vector3.UP*12.10,join+Vector3.UP*12.10,.143,3.43,"deddd7")
	# 옛 석재의 끝을 벽돌 기둥 안쪽으로 감싸고 길 쪽 개구부를 물린다.
	var outward := Vector3(-.444,0,.896)
	var post := corner.lerp(join,.146)+outward*.114
	span(post+Vector3.UP*7.16,post+Vector3.UP*7.16+(join-corner)*.28,.17,1.52,"673d33")
	for i in 40:
		var offset := Vector3(-.028,7.15+i*.082,.061)
		for k in 7:
			var extra := outward*(.124 if k<3 else .018)
			var tint := "743f35" if (i+k)%3 else "874e40"
			if k>=3 and k<6 and i<29:
				continue
			span(corner.lerp(join,k/7.)+offset+extra,corner.lerp(join,(k+.94)/7.)+offset+extra,.17 if k<3 else .037,.074,tint)
		for j in 15:
			var t := 1.139+j*.249+(i%2)*.024
			piece(Vector3(2.158,7.15+i*.082,-t),Vector3(.044,.074,.24),["794337","81483d","65352d","945648"][(i+j*3+i*j)%4])
	# 돌아선 면의 어두운 개구부와 곡선 인방. 벽등은 좌측 벽돌에 고정한다.
	var face := corner.lerp(join,4.5/7.)+outward*.079
	var along := corner.direction_to(join)
	span(face-along*.366+Vector3.UP*8.19,face+along*.366+Vector3.UP*8.19,.034,2.68,"302a29")
	for k in 11:
		var t := (k-5)/5.
		var at := face+along*.066*t*5.+Vector3.UP*(9.524-.101*t*t)+outward*.025
		span(at-along*.029,at+along*.029,.098,.172,"753b31" if k%3 else "85493a")
	var lamp := corner.lerp(join,.201)+Vector3.UP*9.37
	span(lamp,lamp+outward*.32,.067,.106,"382c29")
	lamp += outward*.316
	tube(pipes,lamp,.076,.133,"d6ccb0")
	for dy: float in [-.088,.088]:
		tube(pipes,lamp+Vector3.UP*dy,.099,.048,"3c3330")
	piece(Vector3(1.51,7.285,-3.115),Vector3(1.33,.70,3.35),PLASTER)
	piece(Vector3(1.83,10.53,-4.68),Vector3(.78,6.52,2.90),"d2d1ce")
	piece(Vector3(2.14,12.05,-2.31),Vector3(.17,3.46,2.71),"dddcd6")
	piece(Vector3(1.978,11.41,-2.434),Vector3(.209,4.26,1.74),"dddcd6")
	for j in 3:
		piece(Vector3(2.01,8.56,-1.26-.71*j),Vector3(.082,2.29,.054),"342921")
	piece(Vector3(2.087,8.38,-2.15),Vector3(.064,2.36,2.08),"352924")
	for j in 3:
		piece(Vector3(2.045,8.38,-1.494-.65*j),Vector3(.036,2.21,.595),"414545" if j!=1 else "655b4b")
	piece(Vector3(2.82,12.105,-2.94),Vector3(1.365,3.43,3.9),"e0deda")
	for j in 5:
		piece(Vector3(2.12,10.67+j*.71,-2.94),Vector3(.017,.015,3.89),"969596")
	tube(pipes,Vector3(1.093,10.78,-2.06),.129,7.22,"76787a")
	for h: float in [8.72,10.93,12.54]:
		tube(pipes,Vector3(1.093,h,-2.06),.143,.061,"4c5053")
	tube(pipes,Vector3(1.05,8.155,-1.362),.045,1.68,"deb34e",0.,-.099)
	# 석축 위 두 줄 블록과 그늘진 목조 골목.
	piece(Vector3(-2.08,6.65,-1.23),Vector3(2.75,2.62,1.96),WORN)
	for j in 4:
		for i in 5:
			var w := .518+.023*sin(i*3.21+j)
			piece(Vector3(-1.019-.533*i,6.239+j*.487,-.227),Vector3(w,.485,.12+.064*sin(i*4.7+j)),WORN,Basis(Vector3.BACK,.06*cos(i*2.59+j)))
	for j in 4:
		for i in 4:
			var y := 6.243+j*.44
			var z := -.475-.473*i-.051*sin(j*3.8+i)
			piece(Vector3(-.674,y,z),Vector3(.105+.018*sin(i+j),.424,.447),WORN,Basis(Vector3.RIGHT,.112*sin(i*4.73+j)))
	piece(Vector3(-.774,7.69,-1.32),Vector3(.179,1.11,2.12),WORN)
	piece(Vector3(-1.11,7.47,-3.55),Vector3(.799,2.6,2.85),"blocks")
	for j in 3:
		for k in 7:
			piece(Vector3(-.92-k*.415,8.04+j*.2,-.35),Vector3(.409,.191,.32),WORN)
	for i in 5:
		var pos := to_global(Vector3(-1.12-.48*i,8.52,-.51-.22*sin(i)))
		plants.append(["shrub",pos.x,pos.y,pos.z,(.74 if i<2 else .21)+.05*sin(i*3.7),1.31*i])
	var vines := preload("res://world/districts/shopping/DyeBend.gd").new()
	add_child(vines)
	vines.position = Vector3(-.81,8.35,-.10)
	vines.leaves.rng.seed = 256
	vines.spill(-.45,0.,.03,10,1.16)
	vines.spill(-1.51,.02,-.02,13,.69)
	vines.finish_bank()
	var side_vines := preload("res://world/districts/shopping/DyeBend.gd").new()
	add_child(side_vines)
	side_vines.position = Vector3(-.715,8.48,-1.41)
	side_vines.rotation.y = PI*.5
	side_vines.leaves.rng.seed = 9256
	side_vines.spill(0.,0.,.035,24,1.23)
	side_vines.finish_bank()

# 보행 격자 경계보다 몇 cm 더 나오는 막돌 면과 비스듬한 벽돌 모서리.
static func at_foot_wall(flat: Vector2) -> bool:
	var delta := flat-Vector2(210.38,-85.50)
	var right := Vector2(18.60,-4.66).normalized()
	var x := delta.dot(right)
	var t := delta.dot(Vector2(right.y,-right.x))
	if x<-.338 and x>-.76 and absf(t-5.908)<.224:
		return true
	if x<-.56 and x> -3.57:
		return t>.06 and t<2.25
	if x>.56 and x<2.52:
		return t>.28 and t<1.4
	return x>=2.52 and x<3.78 and t>.99-(x-2.145)*.495-.18 and t<1.4

# N257. 긴 참의 아래쪽은 선로가 보이고 위쪽은 처마가 겹친다.
func inner_lane(plants: Array) -> void:
	piece(Vector3(0,6.955,-5.775),Vector3(1.185,.01,2.25),PLASTER)
	piece(Vector3(-.182,6.961,-6.475),Vector3(.281,.004,.503),"534e48",Basis(Vector3.UP,.058))
	for i in 6:
		var y := 7.60+.125*maxi(0,i-3)
		var z := -4.73-.437*i
		piece(Vector3(.695,y-.81,z),Vector3(.144,1.62,.437),PLASTER)
		piece(Vector3(.695,y,z),Vector3(.158,.046,.437),"888278")
	# N245·257. 현관까지의 높이는 유지하고 긴 두 디딤판 다음부터 간격을 좁힌다.
	for flight: Array in [[6.9,7.69,6.95,7.15,1],[7.69,8.12,7.15,7.35,1],[8.12,9.50,7.35,8.70,6]]:
		var n: int = flight[4]
		var depth := (float(flight[1])-float(flight[0]))/n
		var rise := (float(flight[3])-float(flight[2]))/n
		for i in n:
			var y := float(flight[2])+rise*(i+1)
			var t := float(flight[0])+i*depth
			piece(Vector3(0,y+.004,-t-depth*.5),Vector3(1.194,.012,depth-.004),PLASTER)
			piece(Vector3(0,y-rise*.5,-t-.009),Vector3(1.20,rise-.004,.016),PLASTER)
			if t<8.6:
				piece(Vector3(.711,y-.17,-t-depth*.5),Vector3(.169,1.43,depth),PLASTER)
	# 왼쪽 낡은 목조 옆문과 창 위 작은 처마.
	piece(Vector3(-.86,8.37,-5.165),Vector3(.34,3.02,4.49),"493129")
	for i in 13:
		piece(Vector3(-.677,7.84,-5.53-.115*i),Vector3(.052,1.74,.11),["694839","694136","58392e"][i%3])
	piece(Vector3(-.667,8.71,-6.218),Vector3(.06,.378,1.05),"292321")
	for j in 6:
		piece(Vector3(-.63,8.71,-5.838-.151*j),Vector3(.025,.29,.124),"443932" if j%2 else "392f2b")
	piece(Vector3(-.624,9.575,-4.52),Vector3(.269,.021,3.41),"4d322a",Basis(Vector3.BACK,-.23))
	piece(Vector3(-.487,9.547,-4.52),Vector3(.024,.043,3.41),"6c392b")
	piece(Vector3(-.553,10.264,-6.918),Vector3(.54,.059,1.426),"52362b",Basis(Vector3.BACK,-.19))
	for i in 11:
		piece(Vector3(-.639,9.303,-3.075-i*.413),Vector3(.057,.431,.038),"4d372e")
	piece(Vector3(-.793,9.918,-4.93),Vector3(.22,1.231,4.19),"b3a998")
	piece(Vector3(-.667,9.945,-4.93),Vector3(.06,.71,3.92),"362b26")
	for j in 24:
		var z := -3.11-j*.158
		piece(Vector3(-.572,9.833,z),Vector3(.017,.53,.017),"302d2b")
		piece(Vector3(-.617,9.571,z),Vector3(.104,.017,.017),"302d2b")
	piece(Vector3(-.573,10.101,-4.946),Vector3(.034,.03,3.827),"302d2b")
	piece(Vector3(-.675,8.143,-2.841),Vector3(.155,2.31,.114),"30211b")
	if DisplayServer.get_name()!="headless":
		tin_panels()
	meter_wall()
	var canopy := to_global(Vector3(1.75,8.475,-7.948))
	plants.append(["kusu",canopy.x,canopy.y,canopy.z,Vector3(.311,.425,.31),1.47])
	for i in 5:
		var at := to_global(Vector3(-1.024,8.604,-2.13-.142*i))
		plants.append(["fern",at.x,at.y,at.z,.54+.088*sin(i),.98*i])
	# 안전콘의 밑판도 세 줄 왕복 범위 밖에 둔다.
	var base := Vector3(-.5,6.969,-5.908)
	piece(base,Vector3(.239,.023,.246),"382e2a",Basis(Vector3.UP,.071))
	for i in 4:
		var cone := CylinderMesh.new()
		cone.radial_segments = 16
		cone.bottom_radius = .108-.021*i
		cone.top_radius = cone.bottom_radius-.021
		cone.height = .098
		cone.material = part_material("ddded2" if i==1 else "bf3626")
		var strip := MeshInstance3D.new()
		strip.mesh = cone
		strip.position = base+Vector3.UP*(.06+.098*i)
		add_child(strip)

func tin_panels() -> void:
	var mat := StandardMaterial3D.new()
	var file := "res://assets/fab/RustyCorrugated/T_teckfepq_1k_B.png"
	if FileAccess.file_exists(file):
		mat.albedo_texture = HarePictures.file(ProjectSettings.globalize_path(file))
	if not mat.albedo_texture:
		mat.albedo_texture = HarePictures.file(ProjectSettings.globalize_path("res://assets/textures/cc0/CorrugatedSteel005/CorrugatedSteel005_1K-JPG_Color.jpg"))
	mat.albedo_color = Color(1.21,.67,.36)
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .84
	for t: float in [3.433,4.136,4.806]:
		piece(Vector3(-.633,7.979,-t),Vector3(.014,2.063,.027),"766353")
		for y: float in [7.15,8.01,8.877]:
			tube(pipes,Vector3(-.62,y,-t),.009,.013,"46372e",PI*.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	for i in 4:
		var top := 9.018+.043*sin(i*3.72)
		for j in 128:
			for k: int in [0,1,2,2,1,3]:
				var u := (j+(k>>1))/128.
				var v := float(k%2)
				var wave := cos(TAU*16.*u)
				var x := -.654+.007*wave+i*.002
				st.set_color(Color(1.,1.,1.)*(.96+.29*wave))
				st.set_uv(Vector2(.12+(i+u)*.178,1.-v))
				st.add_vertex(Vector3(x,lerpf(6.84,top,v),-2.829-(i+u)*.658))
	st.generate_normals()
	var sheets := MeshInstance3D.new()
	sheets.mesh = st.commit()
	add_child(sheets)

func meter_wall() -> void:
	piece(Vector3(.981,7.23,-4.977),Vector3(.225,1.26,3.22),"dad9cf")
	piece(Vector3(.955,7.872,-5.53),Vector3(.264,.038,.852),"b8b9b4")
	var pale := "e7e6e4"
	var pipe := "69717b"
	piece(Vector3(1.322,10.346,-4.881),Vector3(.425,6.806,3.414),pale)
	for y: float in [8.874,10.38,11.89,13.41]:
		piece(Vector3(1.102,y,-4.88),Vector3(.02,.014,3.419),"85888b")
	for i in 5:
		piece(Vector3(1.104,10.33,-3.19-.827*i),Vector3(.015,6.7,.01),"b4b3ae")
	var box_y := 8.486
	for i in 5:
		var t := 3.923+.193*i
		var h := 8.112-.015*i
		var small := i==3
		piece(Vector3(1.034,h,-t),Vector3(.138,.19 if small else .295,.166),"464347" if i<4 else "a89b7c")
		if i<4:
			piece(Vector3(.96,h+.02,-t),Vector3(.019,.117,.11),"242629")
			piece(Vector3(.944,h+.047,-t),Vector3(.016,.041,.074),"878579")
		var bend_y := box_y+.046*(i%3-1)
		var rise := bend_y-.067-h
		tube(pipes,Vector3(1.055,h+rise*.5,-t),.013,rise,pipe)
		var sign_z := 1. if t>4.021 else -1.
		var prev := Vector3(1.055,bend_y-.067,-t)
		for k in range(1,6):
			var angle := k*PI*.1
			var joint := Vector3(1.055,bend_y-.067+.067*sin(angle),-t+sign_z*.067*(1.-cos(angle)))
			span(prev,joint,.023,.023,pipe)
			prev = joint
		span(prev,Vector3(1.055,bend_y,-4.021),.023,.023,pipe)
	piece(Vector3(1.014,box_y,-4.021),Vector3(.139,.175,.181),"575963")
	tube(pipes,Vector3(1.038,7.958,-4.971),.027,.817,"d8d3c8")
	piece(Vector3(1.025,8.37,-4.971),Vector3(.089,.141,.089),"dbd5cb")
	piece(Vector3(1.014,9.026,-3.858),Vector3(.158,.135,.078),"856e4c")
	for h: float in [8.99,9.035]:
		var start := Vector3(.949,h,-3.868)
		var end := Vector3(1.093,h+.042,-2.06)
		for j in 6:
			var a := j/6.
			var b := (j+1)/6.
			span(start.lerp(end,a)-Vector3.UP*.068*sin(PI*a),start.lerp(end,b)-Vector3.UP*.068*sin(PI*b),.008,.008,"343335")
	for t: float in [4.021,4.246]:
		tube(pipes,Vector3(1.064,10.848,-t),.012,4.824,pipe)
		for y: float in [8.96,9.65,11.02]:
			tube(pipes,Vector3(1.064,y,-t),.025,.017,pipe)
	piece(Vector3(1.095,8.322,-5.372),Vector3(.033,.357,.504),"8e8e8e")
	tube(pipes,Vector3(1.052,8.697,-5.372),.072,.116,"595859",PI*.5)
	tube(pipes,Vector3(1.006,8.143,-6.032),.056,1.733,"f2f2ec")
	tube(pipes,Vector3(1.006,9.012,-6.235),.056,.515,"f2f2ec",0.,PI*.5)
	tube(pipes,Vector3(1.006,11.312,-6.475),.056,4.686,"f2f2ec")
	for y: float in [7.837,8.891,10.175]:
		tube(pipes,Vector3(1.006,y,-6.475 if y>9. else -6.032),.068,.044,"a2a4a8")

# N244·246. 현관 양옆의 집터는 높이가 같아도 계단에서는 서로 다른 층으로 보인다.
func middle_landing() -> void:
	var shade := "432e31"
	piece(Vector3(1.287,11.882,-12.03),Vector3(.495,2.717,2.314),shade)
	piece(Vector3(1.481,11.887,-10.922),Vector3(.913,2.706,.126),shade)
	for i in 29:
		piece(Vector3(1.032,10.616+i*.089,-12.034),Vector3(.022,.078,2.286),"60454a" if i%4 else "5a4146")
	# 8도 돌아간 기존 벽을 덮되 문 앞에서 계단 쪽으로 나오지 않는다.
	piece(Vector3(.998,11.606,-12.423),Vector3(.097,2.098,1.087),"2b2526")
	for t: float in [12.178,12.668]:
		piece(Vector3(.939,11.613,-t),Vector3(.028,1.928,.457),"3a2b2a")
		piece(Vector3(.921,11.757,-t),Vector3(.018,1.282,.098),"252228")
	piece(Vector3(.894,11.567,-12.496),Vector3(.054,.282,.033),"a2927f")
	piece(Vector3(.91,11.603,-13.041),Vector3(.156,2.164,.174),"473439")
	piece(Vector3(.941,12.043,-11.593),Vector3(.177,.183,.367),"383235")
	piece(Vector3(.921,12.472,-11.609),Vector3(.168,.193,.239),"d0c5a9")
	piece(Vector3(.892,10.573,-12.391),Vector3(.335,.053,1.336),STONE)
	var pitch := Basis(Vector3.BACK,.201)
	piece(Vector3(1.053,13.004,-12.098),Vector3(1.667,.146,3.432),"805f4b",pitch)
	piece(Vector3(1.053,13.102,-12.098),Vector3(1.746,.076,3.495),"492e31",pitch)
	for j in 26:
		piece(Vector3(1.046,13.157,-10.423-j*.134),Vector3(1.767,.052,.054),"613d3b",pitch)
	piece(Vector3(.192,12.903,-12.097),Vector3(.116,.124,3.579),"382526")
	tube(pipes,Vector3(.89,11.748,-13.392),.042,2.464,"463233")
	span(Vector3(.89,12.976,-13.392),Vector3(.207,12.874,-13.392),.067,.07,"463233")
	# 두 자전거는 현관과 계단 가운데를 비워 서로 반대편에 둔다.
	var cycles := preload("res://world/districts/station/CycleYard.gd").new()
	add_child(cycles)
	cycles.bicycles([Vector3(1.704,10.548,-10.204),Vector3(1.461,10.551,-14.435)],
			[-1.475,3.055],["284778","a82e29"])
	cycles.finish_parts()
	piece(Vector3(1.524,10.513,-14.424),Vector3(.49,.068,2.067),STONE)
	piece(Vector3(-.111,10.562,-13.175),Vector3(.599,.013,.394),"393433",Basis(Vector3.UP,.057))
	# 서쪽 담은 화단 아래 석축에서 윗집의 어두운 널벽으로 이어진다.
	piece(Vector3(-1.238,11.25,-14.986),Vector3(.91,2.574,4.38),"706761")
	piece(Vector3(-1.12,12.868,-15.52),Vector3(.654,.711,5.389),PLASTER)
	piece(Vector3(-1.108,14.149,-15.564),Vector3(.479,1.855,5.48),"392d29")
	for j in 42:
		piece(Vector3(-.861,14.153,-12.907-j*.127),Vector3(.051,1.845,.119),"483932" if j%3 else "3b302c")
	piece(Vector3(-1.142,15.424,-15.551),Vector3(.474,.734,5.409),"cdcac4")
	for j in 5:
		piece(Vector3(-.881,15.423,-12.869-j*1.331),Vector3(.131,.78,.069),"332c2c")
	piece(Vector3(-1.052,15.83,-15.554),Vector3(.902,.113,5.612),"302927")
	for j in 3:
		piece(Vector3(-.779,12.637+j*.23,-15.532),Vector3(.049,.219,5.375),"9f9991")
	var rng := RandomNumberGenerator.new()
	rng.seed = 246
	for row in 6:
		var t := 12.802
		while t<15.88:
			var width := minf(15.89-t,rng.randf_range(.35,.633))
			if 15.89-t-width<.17:
				width = 15.89-t
			var y := 12.352-row*.375
			var p := Vector3(-.754+rng.randf_range(-.016,.018),y,-t-.5*width)
			piece(p,Vector3(.169,.362+rng.randf_range(-.024,.015),width-.012),WORN,Basis(Vector3.RIGHT,rng.randf_range(-.085,.072)))
			t += width
	var ivy := preload("res://world/districts/shopping/DyeBend.gd").new()
	add_child(ivy)
	ivy.position = Vector3(-.727,13.265,-13.314)
	ivy.rotation.y = PI*.5
	ivy.leaves.rng.seed = 244
	ivy.spill(0,0,0,11,1.481)
	ivy.finish_bank()
	# 처마 아래 기둥과 윗층 환기창. 난간 뒤 물받이는 노출한다.
	piece(Vector3(1.119,11.756,-13.237),Vector3(.49,2.449,.327),"544040")
	piece(Vector3(1.571,13.986,-12.432),Vector3(1.109,1.731,2.883),"d5c5ad")
	piece(Vector3(.986,13.987,-12.891),Vector3(.081,.667,.751),"433a36")
	for j in 12:
		piece(Vector3(.942,13.694+.053*j,-12.891),Vector3(.057,.031,.704),"676265",Basis(Vector3.BACK,.241))
	tube(pipes,Vector3(.834,12.28,-15.56),.038,3.422,"83888e")
	for h: float in [11.285,11.905]:
		piece(Vector3(.903,h,-15.559),Vector3(.213,.255,.184),"b6b3a9")
	span(Vector3(.834,13.971,-15.56),Vector3(1.51,14.233,-13.473),.026,.026,"383737")
	# N245. 계량기 옆 낡은 함석 차양, 열린 배수로의 옆턱.
	piece(Vector3(1.108,7.704,-6.397),Vector3(.251,.999,.324),PLASTER)
	piece(Vector3(-.599,9.125,-5.292),Vector3(.399,.043,1.084),"7f4526",Basis(Vector3.BACK,-.334))
	piece(Vector3(-.627,7.961,-5.671),Vector3(.024,1.583,.532),"825036")
	for i in 8:
		piece(Vector3(-.61,7.96,-5.429-i*.066),Vector3(.016,1.57,.014),"673a27")
	piece(Vector3(-.628,7.87,-4.955),Vector3(.034,1.733,.624),"291d1a")
	piece(Vector3(-.603,7.78,-5.222),Vector3(.026,1.535,.094),"412922")
	piece(Vector3(-.604,7.814,-4.758),Vector3(.038,1.622,.209),"684431")
	for j in 12:
		piece(Vector3(-.586,9.131,-4.78-j*.092),Vector3(.421,.024,.03),"9a572c",Basis(Vector3.BACK,-.334))
