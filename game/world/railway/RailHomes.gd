extends "res://world/districts/hillside/RidgeLaundry.gd"
## 선로에서 세 번째 층계참까지. RailLanding의 계단 좌표를 쓴다.
var blocks: Material
var rough: Texture2D
const WORN := "645f5b"

func part_material(tint: String) -> Material:
	if tint=="blocks":
		return blocks
	var mat := super.part_material(tint) as StandardMaterial3D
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
		piece(Vector3(0,h-.083,-.842-i*.31),Vector3(1.33,.176,.02),WORN)
	piece(Vector3(0,6.954,-3.53),Vector3(1.146,.012,2.24),WORN)
	tube(pipes,Vector3(-.13,6.962,-2.74),.074,.008,"44403b")
	piece(Vector3(.73,6.76,-2.69),Vector3(.205,1.4,3.88),WORN)
	piece(Vector3(.736,7.23,-2.66),Vector3(.14,.74,3.62),WORN)
	piece(Vector3(.828,7.474,-.98),Vector3(.123,.24,.289),WORN)
	piece(Vector3(1.62,6.56,-.619),Vector3(1.67,1.41,.39),WORN)
	piece(Vector3(1.49,6.64,-2.94),Vector3(1.38,1.1,4.08),WORN)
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
	piece(Vector3(1.51,7.285,-3.115),Vector3(1.33,.70,3.35),WORN)
	piece(Vector3(1.83,10.53,-4.36),Vector3(.78,6.52,1.42),"d2d1ce")
	piece(Vector3(2.14,12.05,-2.31),Vector3(.17,3.46,2.71),"dddcd6")
	for j in 3:
		piece(Vector3(2.01,8.56,-1.26-.71*j),Vector3(.082,2.29,.054),"342921")
	piece(Vector3(2.087,8.38,-2.15),Vector3(.064,2.36,2.08),"352924")
	for j in 3:
		piece(Vector3(2.045,8.38,-1.494-.65*j),Vector3(.036,2.21,.595),"414545" if j!=1 else "655b4b")
	piece(Vector3(2.82,12.105,-2.94),Vector3(1.365,3.43,3.9),"e0deda")
	for j in 5:
		piece(Vector3(2.12,10.67+j*.71,-2.94),Vector3(.017,.015,3.89),"969596")
	tube(pipes,Vector3(1.093,10.78,-3.62),.129,7.22,"76787a")
	for h: float in [8.72,10.93,12.54]:
		tube(pipes,Vector3(1.093,h,-3.62),.143,.061,"4c5053")
	tube(pipes,Vector3(1.308,8.68,-3.44),.052,2.74,"deb34e",0.,-.069)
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
		plants.append(["shrub",pos.x,pos.y,pos.z,1.11+.24*sin(i*3.7),1.31*i])
	var tree := to_global(Vector3(-1.16,8.41,-2.39))
	plants.append(["kusu",tree.x,tree.y,tree.z,Vector3(.59,.56,.61),.65])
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
	if x<-.56 and x> -3.57:
		return t>.06 and t<2.25
	if x>.56 and x<2.52:
		return t>.28 and t<1.4
	return x>=2.52 and x<3.78 and t>.99-(x-2.145)*.495-.18 and t<1.4
