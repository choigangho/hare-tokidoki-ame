class_name HareRailGarden extends "res://world/buildings/Structure.gd"
## 선로 쪽 두 집의 좁은 뒷문과 실외기 밑 화단.
const FRAME := "55483d"
const STEEL := "515858"
const STONE := "a7a294"

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"cement":["938773","92826d","897259","635e54","645c55"],
	"plaster":["d3c4a6","e3ddcb"],
	"painted_wood":["dbd1b8","635647","c8c3b3"],
	"old_wood":["604941","886656","735949","755448","8c6e62","55483d","503f38","705548"],
	"painted":["b7b6aa","4a443f","deded2","8d8a84"]}

func build() -> void:
	var along := Vector3(-.38,0,-1.47).normalized()
	var front := along.cross(Vector3.UP)
	var axes := Basis(along,Vector3.UP,front)
	var door := Vector3(194.98,5.05,-79.705)
	piece(door+front*.04+Vector3.UP*.985,Vector3(.87,1.97,.075),FRAME,axes)
	piece(door+front*.087+Vector3.UP*1.359,Vector3(.742,1.057,.024),"949c94",axes)
	for i in range(7):
		var center := door+along*((i-3)*.104)
		piece(center+front*.101+Vector3.UP*1.36,Vector3(.022,1.075,.028),FRAME,axes)
		piece(center+front*.082+Vector3.UP*.426,Vector3(.098,.727,.029),"795e48",axes)
	for h: float in [.82,1.36,1.9]:
		piece(door+front*.115+Vector3.UP*h,Vector3(.758,.037,.031),FRAME,axes)
	piece(door+front*.136+along*.312+Vector3.UP*.853,Vector3(.034,.235,.05),"b5b4a9",axes)
	piece(door+front*.182,Vector3(.95,.093,.362),STONE,axes)
	piece(door+front*.285+Vector3.UP*2.102,Vector3(1.21,.067,.646),STEEL,axes*Basis(Vector3.RIGHT,.14))
	for side: float in [-.505,.505]:
		var anchor := door+along*side
		span(anchor+Vector3.UP*1.843,anchor+front*.459+Vector3.UP*2.052,.043,.043,STEEL)
	# 담장은 안쪽 배수관을 피해서 흙둑에 물린다.
	for x: float in [194.85,196.46]:
		piece(Vector3(x,5.91,-80.69),Vector3(.085,1.88,.084),FRAME)
	for i in range(18):
		piece(Vector3(194.924+i*.094,5.971,-80.63),Vector3(.087,1.68,.037),["745742","82634d",FRAME][i%3])
	for h: float in [5.3,6.55]:
		piece(Vector3(195.67,h,-80.677),Vector3(1.78,.074,.052),FRAME)
	piece(Vector3(195.67,6.862,-80.66),Vector3(1.81,.065,.178),STEEL)
	# 흙단이 끊기는 옆면은 뒷문에서 산 쪽으로 높아지는 콘크리트로 받친다.
	for i in range(6):
		var top := 5.16+i*.454+(.138 if i==0 else 0.0)
		var center := Vector3(196.073-i*.102,(top+4.44)*.5,-79.718-i*.427)
		piece(center,Vector3(.219,top-4.44,.428),"635e54")
	piece(Vector3(195.04,6.16,-82.03),Vector3(1.38,3.65,.61),"635e54")
	bank_steps()
	track_pole()
	upper_entry()
	shed()
	ballast_bank()
	side_room()
	mobility_cart()
	finish_parts()

# N274. 선로 쪽 집의 외부 돌계단. LN094와 다른 계단이며 위쪽 끝은 사진 밖이라 집터 높이로 추정.
const AREA := Rect2(191.,-86.,20.,13.)
const FOOT := Vector3(204.23,5.49,-83.05)
const EAST := Vector3(.96,0,-.28)
const OUT := Vector3(.28,0,.96)
const BANK_FRAME := Basis(EAST,Vector3.UP,OUT)
const RUN := .214
const RISE := .214
const COUNT := 15
const POLE := Vector3(207.43,5.7,-79.84)
const ROCK := "847b71"
const BANK := preload("res://world/districts/west/LookoutBank.gd")

static func local_step(flat: Vector2) -> Vector3:
	return BANK_FRAME.transposed()*(Vector3(flat.x,FOOT.y,flat.y)-FOOT)

const CAFE := Vector2(195.17,-78.97)
const ALONG := Vector2(.79175,-.61085)
const FRONT := Vector2(.61085,.79175)
const CART := Vector2(197.26,-79.98)

static func floor_at(flat: Vector2,ground: float) -> float:
	var door := flat-CAFE
	var distance := door.dot(FRONT)
	if absf(door.dot(ALONG)+2.99)<.725 and distance>.25 and distance<.972 and is_finite(ground):
		return maxf(ground,4.621-(distance-.607)*.445)
	var q := local_step(flat)
	if q.x>=-3.85 and q.x<.38 and absf(q.z)<.41:
		return FOOT.y+clampi(ceili(-q.x/RUN),0,COUNT)*RISE
	return ground

static func by_bank(flat: Vector2) -> bool:
	var cart := flat-CART
	if absf(cart.dot(ALONG))<.81 and absf(cart.dot(FRONT))<.49: return true
	var room := flat-CAFE
	if room.dot(ALONG)>-.13 and room.dot(ALONG)<1.39 and absf(room.dot(FRONT)+.53)<.88: return true
	if flat.distance_squared_to(Vector2(POLE.x,POLE.z))<.36*.36:
		return true
	var q := local_step(flat)
	if q.x< -3.76 and q.x> -4.12 and absf(q.z)<.6:
		return true
	if q.x<.05 and q.x>=-3.76:
		return (q.z>=.32 and q.z<.64) or (q.z<=-.33 and q.z> -1.)
	return q.x>=.05 and q.x<5.24 and q.z<-.32 and q.z> -1.45

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==ROCK:
		var im := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/cc0/Concrete048/Concrete048_1K-JPG_Color.jpg"))
		im.generate_mipmaps()
		mat.albedo_texture = BANK.stair_grain(ImageTexture.create_from_image(im))
		mat.albedo_color = Color("c3b395")
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE*.42
	return mat

func bank_steps() -> void:
	var pipes := {}
	var start := FOOT+EAST*.35
	piece(start-EAST*.17-Vector3.UP*.10,Vector3(.36,.2,.92),ROCK,BANK_FRAME)
	for i in COUNT:
		var h := (i+1)*RISE
		var pos := FOOT-EAST*((i+.5)*RUN)
		piece(pos+Vector3.UP*(h*.5-.38),Vector3(RUN+.001,h+.76,.96),ROCK,BANK_FRAME)
		piece(pos+Vector3.UP*(h-.031),Vector3(RUN+.014,.062,.974),ROCK,BANK_FRAME)
		piece(pos+OUT*.47+Vector3.UP*(h-.14),Vector3(RUN,.43,.14),ROCK,BANK_FRAME)
		if i%4==1 or i==COUNT-1:
			tube(pipes,pos+OUT*.455+Vector3.UP*(h+.42),.023,.87,"655040")
	piece(FOOT-EAST*3.56+Vector3.UP*1.27,Vector3(.71,3.88,1.02),ROCK,BANK_FRAME)
	var a := FOOT+OUT*.455+Vector3.UP*.96
	var b := a-EAST*(COUNT*RUN)+Vector3.UP*(COUNT*RISE)
	span(a,b,.048,.052,"8c806b")
	span(a-Vector3.UP*.36,b-Vector3.UP*.36,.02,.024,"645044")
	span(b,b-EAST*.63,.05,.049,"80776b")
	tube(pipes,b-EAST*.59-Vector3.UP*.49,.026,1.02,"615342")
	var drain := FOOT+OUT*.56-EAST*.68
	tube(pipes,drain+Vector3.UP*.48,.036,1.58,"c5c2ac")
	var hand := drain+Vector3.UP*1.27
	var end := drain-EAST*1.55+Vector3.UP*2.61
	var axis := hand.direction_to(end)
	pipes["c5c2ac"].append(Transform3D(Basis(Quaternion(Vector3.UP,axis))*Basis.from_scale(Vector3(.035,hand.distance_to(end),.035)),hand.lerp(end,.5)))
	span(FOOT+OUT*.48+Vector3.UP*.27,FOOT-EAST*3.21+OUT*.48+Vector3.UP*3.48,.18,.12,ROCK)
	bank_face(-3.86,-.04,3.18,.528,true)
	finish_tubes(pipes)
	bank_face(-3.86,.18,3.05,-.53)
	bank_face(-5.22,-3.86,3.17,.51)
	bank_face(-.33,.51,3.17,-5.22,false,true)
	bank_face(.18,5.26,2.36,-.48)

func bank_face(left: float,right: float,top: float,z: float,side:=false,cap:=false) -> void:
	var along := OUT if cap else EAST
	var normal := -EAST if cap else OUT
	var center := FOOT+(EAST if cap else OUT)*z
	if not side and not cap:
		piece(center+EAST*((left+right)*.5)+Vector3.UP*(top*.5-.4)-OUT*.42,Vector3(right-left,top+.8,.84),"938773",BANK_FRAME)
	var rng := RandomNumberGenerator.new()
	rng.seed = 274+int(left*100.)
	var st := BANK.stone_mesh()
	# 마름모를 담 모서리와 윗선에서 잘라 붙이고 돌마다 모서리와 두께를 달리한다.
	for j in range(18):
		var h := top-.223*j
		var x := left+(j%2)*.223
		while x<right+.25:
			var corners := PackedVector3Array()
			var mid := Vector3.ZERO
			if side and h> -x+.24:
				x += .446
				continue
			var depth := rng.randf_range(.013,.042)
			var tone := Color("453f3a").lerp(Color("958777"),rng.randf())
			if x>3.62: tone *= 3.64
			for k in 8:
				var turn := k*PI/4.
				var r := (.223 if k%2==0 else .157)*rng.randf_range(.82,1.046)
				var dx := clampf(x+r*cos(turn),left,right)
				var dy := minf(h+r*sin(turn),minf(top,-dx+.26) if side else top)
				var p := center+along*dx+Vector3.UP*dy
				p += along*.054*sin(8.*dx+5.*dy)+Vector3.UP*.052*sin(5.*dx-6.*dy)
				corners.append(p)
				mid += p/8.
			for k in 8:
				var a := corners[k]
				var b := corners[(k+1)%8]
				if a.distance_squared_to(b)<.00001: continue
				var c := a.lerp(mid,.08)+normal*depth
				var d := b.lerp(mid,.08)+normal*depth
				for v: Vector3 in [a,c,b,c,d,b,c,mid+normal*(depth+.012),d]:
					st.set_color(tone)
					st.set_uv(Vector2(v.dot(along),v.y)*.25)
					st.add_vertex(v)
			x += .446
	st.generate_normals()
	var stones := MeshInstance3D.new()
	stones.mesh = st.commit()
	add_child(stones)

func track_pole() -> void:
	var pipes := {}
	for i in 2:
		var box := Vector3(198.54,4.59,-74.23)-Vector3(2.04,.15,-1.46)*i
		var frame := Basis(Vector3.UP,.59)
		piece(box-Vector3.UP*.6,Vector3(.91,1.11,.58),"4a443f",frame)
		piece(box+Vector3.UP*.43,Vector3(.83,1.04,.48),"b7b6aa",frame)
		piece(box+Vector3.UP*.96,Vector3(.88,.047,.53),"deded2",frame)
		for k in 4:
			piece(box+Vector3.UP*(.68+k*.048)-frame.z*.248,Vector3(.38,.018,.022),STEEL,frame)
	tube(pipes,POLE+Vector3.UP*4.5,.148,9.66,"8d8a84")
	tube(pipes,POLE+Vector3.UP*1.12,.153,.86,"2c2926")
	for i in 12:
		var spin := Basis(Vector3.UP,i*TAU/12.)
		piece(POLE+Vector3.UP*1.12+spin.z*.152,Vector3(.034,.76,.009),"dea731",spin)
	for y: float in [1.56,2.12,2.63,4.77,5.11,7.26,8.83]:
		tube(pipes,POLE+Vector3.UP*y,.158,.034,"555450")
	for i in 12:
		piece(POLE+Vector3.UP*(2.83+.39*i)+EAST*(.18 if i%2 else -.18),Vector3(.238,.024,.026),STEEL,BANK_FRAME)
	piece(POLE+Vector3.UP*8.78,Vector3(.076,.096,1.82),STEEL,BANK_FRAME)
	for i: int in [-1,0,1]:
		var p := POLE+Vector3.UP*8.96+OUT*i*.74
		tube(pipes,p-Vector3.UP*.09,.057,.22,"c3bca9")
		var end := Vector3(194.51634,13.77,-71.63739)+OUT*i*.48
		var mid := p.lerp(end,.5)-Vector3.UP*.23
		span(p,mid,.017,.017,"373534")
		span(mid,end,.017,.017,"373534")
	finish_tubes(pipes)


# 석축 위 집은 기존 B2391의 돌출창 앞에 놓인 좁은 현관과 위층만 드러난다.
func upper_entry() -> void:
	var base := Vector3(202.95,8.53,-84.39)
	piece(base+Vector3(0,-.56,-.89),Vector3(3.46,1.12,2.22),ROCK)
	piece(base+Vector3(0,2.65,-.87),Vector3(3.29,5.31,1.74),"d3c4a6")
	piece(base+Vector3(.94,1.01,.036),Vector3(.594,1.94,.087),"925c46")
	piece(base+Vector3(.81,1.55,.085),Vector3(.16,.62,.021),"4c4541")
	piece(base+Vector3(1.146,1.08,.111),Vector3(.036,.27,.05),"c5b690")
	for i in 4:
		var p := base+Vector3(-1.318+i*.53,1.21,.062)
		piece(p,Vector3(.526,1.84,.102),"635647")
		piece(p+Vector3.BACK*.055,Vector3(.465,1.734,.025),"c8c3b3")
		piece(p+Vector3(0,-.39,.084),Vector3(.53,.037,.051),"736556")
	piece(base+Vector3(0,2.32,.174),Vector3(3.57,.089,.783),"675744",Basis(Vector3.RIGHT,.15))
	for j in 14:
		piece(base+Vector3(0,2.57+j*.192,.122),Vector3(3.36,.178,.27),"dbd1b8")
	for i in 3:
		var p := base+Vector3(-1.+i*.736,3.91,.268)
		piece(p,Vector3(.732,1.384,.097),"6c604f")
		piece(p+Vector3.BACK*.058,Vector3(.669,1.29,.02),"969b92")
	piece(base+Vector3(0,5.39,-.665),Vector3(3.67,.153,2.68),"645c55",Basis(Vector3.RIGHT,.098))
	var pipes := {}
	tube(pipes,base+Vector3(1.537,2.66,.352),.043,5.36,"938875")
	finish_tubes(pipes)
	# 집터와 계단 위에서 내려다보이는 좁은 틈을 흙으로 메운다.
	piece(FOOT-EAST*1.83-OUT*1.34+Vector3.UP*2.68,Vector3(3.98,.684,1.56),"897259",BANK_FRAME)
	piece(FOOT+EAST*2.73-OUT*1.2+Vector3.UP*1.99,Vector3(5.03,.707,1.37),"92826d",BANK_FRAME)

# 흰 집과 돌계단 사이의 함석 창고. 배수로 밖 기존 화단의 경계에 맞춘다.
func shed() -> void:
	var frame := Basis(Vector3.UP,.49)
	var center := Vector3(197.73,6.53,-82.22)
	piece(center,Vector3(2.56,3.44,1.62),"604941",frame)
	for i in 32:
		var at := center+frame*Vector3(-1.237+i*.08,0,.817)
		piece(at,Vector3(.054,3.31,.033),"886656" if i%4 else "735949",frame)
	for i in 20:
		var at := center+frame*Vector3(1.28,0,-.756+.08*i)
		piece(at,Vector3(.045,3.33,.052),"755448" if i%3 else "8c6e62",frame)
	var roof := frame*Basis(Vector3.RIGHT,.32)
	for i in 36:
		var mid := center+frame.x*(-1.39+.079*i)+Vector3.UP*1.85
		piece(mid,Vector3(.08,.049,2.24),"503f38",roof)
		piece(mid+roof.y*.035,Vector3(.022,.054,2.24),"705548",roof)
	for j in 2:
		var ac := Vector3(195.68,8.15+j*.81,-79.46)
		piece(ac,Vector3(.39,.66,.93),"c5bfad")
		for i in 11:
			piece(ac+Vector3(.2,-.264+i*.051,0),Vector3(.028,.029,.72),"56564e")
		piece(ac-Vector3.UP*.362,Vector3(.47,.054,.94),"777767")

# N285. 난간 바깥 경사면만 덮고 선로의 침목과 건널목을 비운다.
func ballast_bank() -> void:
	var tex := Image.new()
	var local := "res://assets/fab/Gravel/T_omfrI0_1K_B.jpg"
	if not FileAccess.file_exists(local) or tex.load(ProjectSettings.globalize_path(local))!=OK:
		tex.load(ProjectSettings.globalize_path("res://assets/textures/cc0/Gravel023/Gravel023_1K-JPG_Color.jpg"))
	tex.generate_mipmaps()
	var gravel := StandardMaterial3D.new()
	gravel.albedo_texture = ImageTexture.create_from_image(tex)
	gravel.albedo_color = Color("665e5b")
	gravel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(gravel)
	var bank := [Vector3(192.08,4.09,-70.065),Vector3(195.1,4.38,-72.51),Vector3(198.42,4.71,-74.93),
		Vector3(202.5,5.03,-77.82),Vector3(204.7,5.4,-79.16),Vector3(206.52,5.6,-79.58)]
	for i in range(1,bank.size()):
		var a: Vector3 = bank[i-1]
		var b: Vector3 = bank[i]
		var c := Vector3(a.x+1.66,3.65,a.z+2.32)
		var d := Vector3(b.x+1.66,3.65,b.z+2.32)
		for v: Vector3 in [a,c,b,b,c,d]:
			surface.set_uv(Vector2(v.x,v.z)*.81)
			surface.add_vertex(v)
	surface.generate_normals()
	var strip := MeshInstance3D.new()
	strip.mesh = surface.commit()
	add_child(strip)

# 찻집 북동쪽의 낮은 별채와 실외기 받침. 처마는 보행면 위 2m보다 높게 둔다.
func side_room() -> void:
	var annex_pipes := {}
	var frame := Basis(Vector3.UP,.63)
	var corner := Vector3(195.17,4.65,-78.97)
	var base := corner+frame*Vector3(.59,0,-.61)
	piece(base+Vector3.UP*1.38,Vector3(1.22,3.02,1.39),"e3ddcb",frame)
	piece(base+Vector3.UP*2.91,Vector3(1.42,.11,1.56),"60544b",frame*Basis(Vector3.BACK,-.17))
	piece(base+Vector3.UP*2.834+frame.z*.755,Vector3(1.44,.096,.091),"c4c3b5",frame*Basis(Vector3.BACK,-.17))
	for j in 3:
		for k in 6:
			var offset := Vector3(-.44+.38*j,.41+.393*k,.699)
			tube(annex_pipes,base+frame*offset,.029,.012,"99978c",0,PI/2)
	finish_tubes(annex_pipes)

# 화단 앞에 세운 네 바퀴 전동차. 실물 표식은 생략한다.
func mobility_cart() -> void:
	var body := HareStructure.new()
	add_child(body)
	body.position = Vector3(CART.x,4.92,CART.y)
	body.basis = Basis(Vector3(ALONG.x,0,ALONG.y),Vector3.UP,Vector3(FRONT.x,0,FRONT.y))
	var wheels := {}
	for x: float in [-.462,.442]:
		for z: float in [-.248,.248]:
			body.tube(wheels,Vector3(x,.148,z),.149,.099,"282728",0.,PI*.5)
			body.tube(wheels,Vector3(x,.148,z),.073,.108,"9c9b94",0.,PI*.5)
	body.piece(Vector3(0,.197,0),Vector3(1.156,.114,.451),"363439")
	body.piece(Vector3(.336,.345,0),Vector3(.532,.223,.511),"c6c9cc")
	body.piece(Vector3(.297,.541,0),Vector3(.404,.116,.455),"736456")
	body.piece(Vector3(.485,.723,0),Vector3(.085,.39,.461),"403936",Basis(Vector3.BACK,-.14))
	for z: float in [-.237,.237]:
		body.piece(Vector3(.313,.702,z),Vector3(.384,.055,.041),"413933")
		body.piece(Vector3(.21,.611,z),Vector3(.029,.179,.03),STEEL)
	body.piece(Vector3(-.449,.359,0),Vector3(.315,.125,.548),"b8c7d2")
	body.piece(Vector3(-.382,.54,0),Vector3(.15,.426,.19),"b2bcc4",Basis(Vector3.BACK,-.24))
	body.tube(wheels,Vector3(-.329,.768,0),.029,.526,"2d2b29",0.,PI*.5)
	body.piece(Vector3(-.551,.646,0),Vector3(.257,.221,.387),"204637",Basis(Vector3.BACK,.13))
	body.piece(Vector3(-.611,.328,0),Vector3(.036,.045,.376),"cc732e")
	body.finish_tubes(wheels)
	body.finish_parts()
