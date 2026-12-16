extends "res://world/buildings/Shop.gd"
## 해안도로의 작은 대합실. 바다 쪽을 바라보는 벤치에 비닐우산 한 자루가 남았다.
const BUS := "265671"
const IVORY := "f3eedc"
const PAINT := "66786f"

var discs := {}
var hut: Vector3
var seat_eye: Vector3
var sea_view: Vector3

func by_seat(eye: Vector3) -> bool:
	if eye.distance_squared_to(seat_eye)>4.:
		return false
	var d := to_local(eye)-hut
	return absf(d.x)<.92 and absf(d.y-1.56)<.22 and d.z>.18 and d.z<1.23

func foot(pair: Array) -> Vector3:
	return Vector3(pair[0],0,pair[1])

func build(data: Dictionary,cement: Texture2D) -> void:
	load_type()
	hut = foot(data.shelter)
	# 접힌 우산 오른쪽에 앉아 나무 너머 등대 쪽을 본다.
	seat_eye = to_global(hut+Vector3(.43,1.245,-.26))
	sea_view = to_global(hut+Vector3(-4.8,.81,24.))
	var boards := part_material("b89670") as StandardMaterial3D
	if timber:
		boards.albedo_texture = timber
		boards.uv1_triplanar = true
		boards.uv1_scale = Vector3(.64,1.,2.4)
		boards.albedo_color = Color("d4cabe")
	var finish := {"P_bench_wood":boards,"P_steel_post":part_material(PAINT),
			"P_roof_tin":part_material("62746d")}
	if cement:
		var tin := ShaderMaterial.new()
		tin.shader = preload("res://shaders/StopTin.gdshader")
		tin.set_shader_parameter("grit",cement)
		finish["P_corrugated"] = tin
	prop("busstop_shelter",hut,1.,Basis.IDENTITY,finish)
	park_bicycle(foot(data.bike))
	prop("postbox_round",foot(data.post),1.)
	prop("umbrella_vinyl_closed",hut+Vector3(-.94,.5,-.33),1.,Basis(Vector3.BACK,-PI/2),
			{"P_handle_white":part_material("dad7c7"),"P_tape_yellowed":part_material("c78e37"),
			"P_vinyl_folded":part_material("a4b6b6"),"P_strap":part_material("788b8a")})
	shelter()
	notices()
	signpost(foot(data.pole))
	for pair: Vector2 in [Vector2(-12.9,-3.2),Vector2(5.5,13.65)]:
		var a := Vector3(pair.x,0,-8.436)
		var b := Vector3(pair.y,0,-8.436)
		for j in range(6):
			piece(a.lerp(b,j*.2)+Vector3.UP*.47,Vector3(.052,.87,.052),PAINT)
		for y: float in [.42,.89]:
			span(a+Vector3.UP*y,b+Vector3.UP*y,.055,.053,PAINT)
	finish_parts()
	finish_tubes(discs,32)

func disc(at: Vector3,r: float,thick: float,tint: String,vertical: bool) -> void:
	tube(discs,at,r,thick,tint,0.,PI/2 if vertical else 0.)

func signpost(at: Vector3) -> void:
	disc(at+Vector3.UP*.078,.241,.156,"878682",false)
	disc(at+Vector3.UP*1.14,.033,2.13,IVORY,false)
	disc(at+Vector3.UP*2.027,.31,.066,BUS,true)
	piece(at+Vector3.UP*1.28,Vector3(.474,.744,.081),BUS)
	for side: int in [-1,1]:
		var face := Vector3.BACK*side
		var angle := PI if side<0 else 0.
		var center := at+Vector3.UP*2.027+face*.042
		disc(center,.285,.022,IVORY,true)
		piece(center+Vector3.UP*.128+face*.013,Vector3(.51,.094,.009),BUS)
		letter("朝霧町営バス",center+Vector3.UP*.128+face*.02,.057,IVORY,angle)
		letter("朝霧港",center-Vector3.UP*.023+face*.016,.127,INK,angle)
		letter("あさぎりこう",center-Vector3.UP*.149+face*.016,.042,BUS,angle)
		var board := at+Vector3.UP*1.253+face*.046
		piece(board,Vector3(.431,.638,.014),IVORY)
		letter("駅前ゆき　時刻表",board+Vector3.UP*.266+face*.011,.04,BUS,angle)
		var morning := ["06　15","07　10 40","08　10 40","09　05","10　05","11　05","12　05"]
		var evening := ["13　05","14　05","15　05","16　05","17　10 40","18　10 40","19　15"]
		for j in range(7):
			var line := board+Vector3.UP*(.225-j*.075)
			piece(line+face*.009,Vector3(.42,.002,.004),"96a59f")
			var row := line-Vector3.UP*.037+face*.016
			letter(morning[j],row-Vector3.RIGHT*side*.104,.037,INK,angle,12.)
			letter(evening[j],row+Vector3.RIGHT*side*.104,.037,INK,angle,12.)

func park_bicycle(at: Vector3) -> void:
	var cycle := preload("res://world/districts/station/CycleYard.gd").new()
	add_child(cycle)
	cycle.bicycles([at+Vector3.UP*.018],[-PI/2])
	cycle.finish_parts()
	# 짐받이 아래 양발 받침과 잠금쇠.
	for side: float in [-1.,1.]:
		span(at+Vector3(-.55,.347,side*.043),at+Vector3(-.61,.014,side*.15),.015,.015,INK)
	piece(at+Vector3(-.61,.014,0),Vector3(.02,.02,.315),INK)
	piece(at+Vector3(-.326,.585,0),Vector3(.08,.067,.123),PAINT)

func shelter() -> void:
	var slope := Basis(Vector3.RIGHT,deg_to_rad(-9.))
	var pipes := {}
	for side: float in [-1.,1.]:
		var x := side*1.2
		for z: float in [-.65,.65]:
			piece(hut+Vector3(x,.052,z),Vector3(.118,.104,.118),"868578")
			piece(hut+Vector3(x,.134,z),Vector3(.072,.072,.072),PAINT)
		piece(hut+Vector3(x,1.81,-.113),Vector3(.043,.045,1.11),PAINT)
		piece(hut+Vector3(x,.106,-.113),Vector3(.041,.034,1.11),PAINT)
		piece(hut+Vector3(x,1.965,.067),Vector3(.064,.081,1.682),PAINT,slope)
		span(hut+Vector3(x,1.69,.65),hut+Vector3(x,1.958,.23),.039,.046,PAINT)
		piece(hut+Vector3(x,1.07,.4),Vector3(.044,1.94,.041),PAINT)
		piece(hut+Vector3(x,.136,.4),Vector3(.044,.095,.041),PAINT)
	# 가로대에 고정한 방수등. 맑은 낮에는 불이 꺼져 있다.
	piece(hut+Vector3(0,1.831,.058),Vector3(.993,.051,.139),PAINT)
	piece(hut+Vector3(0,1.792,.058),Vector3(.91,.034,.108),"d5d4bb")
	for x: float in [-.42,.42]:
		piece(hut+Vector3(x,1.799,.058),Vector3(.018,.061,.123),INK)
	for z: float in [-.62,.058,.652]:
		piece(hut+Vector3(0,1.886+z*.158,z),Vector3(2.36,.068,.053),PAINT)
	# 비가 모이는 뒤쪽 처마와 정류장 오른편의 선홈통.
	piece(hut+Vector3(0,1.857,-.799),Vector3(2.77,.068,.097),PAINT)
	tube(pipes,hut+Vector3(1.258,.956,-.79),.033,1.84,PAINT)
	for y: float in [.26,1.53]:
		piece(hut+Vector3(1.238,y,-.734),Vector3(.094,.035,.203),INK)
	for x: float in [-.9,0.,.9]:
		piece(hut+Vector3(x,.406,-.32),Vector3(.076,.024,.333),INK)
		piece(hut+Vector3(x,.022,-.35),Vector3(.104,.042,.327),PAINT)
		for z: float in [-.2,-.32,-.44]:
			tube(pipes,hut+Vector3(x,.451,z),.006,.002,PAINT)
	finish_tubes(pipes)
	piece(hut+Vector3(0,2.137,.928),Vector3(2.73,.091,.051),PAINT)
	piece(hut+Vector3(0,2.141,.956),Vector3(1.29,.191,.021),BUS)
	letter("朝 霧 港　待 合 所",hut+Vector3(0,2.144,.97),.102,IVORY)

func notices() -> void:
	var poster := hut+Vector3(-.568,1.198,-.607)
	piece(poster,Vector3(.538,.779,.016),PAPER)
	letter("港 の 朝 市",poster+Vector3(0,.301,.015),.083,INK,0.,16.)
	letter("毎週日曜　朝七時から",poster+Vector3(0,-.287,.015),.042,INK,0.,16.)
	letter("朝霧港　東の船着場",poster+Vector3(0,-.344,.015),.029,BUS,0.,12.)
	# 가게 뒤편에서 보이는 섬과 고깃배를 세 가지 잉크로 찍은 전단.
	var art := Image.new()
	var err := art.load_svg_from_string("""<svg xmlns="http://www.w3.org/2000/svg" width="512" height="488" viewBox="0 0 512 488">
<rect width="512" height="488" fill="#ecd9aa"/>
<circle cx="326" cy="162" r="113" fill="#dd673c"/>
<path fill="#579498" d="M0 233 Q30 218 50 218 Q144 94 229 194 Q291 209 305 230 L376 208 Q441 139 512 154 V488 H0Z"/>
<path fill="#204e63" d="M0 148 Q92 124 157 224 L253 260 H0Z M351 252 Q442 199 512 207 V263Z"/>
<path stroke="#ecd9aa" stroke-width="7" fill="none" d="M0 267 H512 M249 289 H394 M296 308 H455 M37 423 H177 M250 401 H438 M174 450 H359 M380 337 H498 M0 316 H97 M225 389 H323"/>
<path fill="#204e63" d="M63 341 L321 341 L380 313 L335 380 H98Z M136 339 V286 H242 L264 341Z M122 277 H248 V294 H122Z M177 277 V207 H186 V277Z"/>
<path fill="#ecd9aa" d="M148 300 H190 V325 H148Z M201 300 H234 L246 325 H201Z M78 352 H342 L332 362 H86Z"/>
<path fill="#dd673c" d="M177 207 L129 222 L177 234Z"/>
<path fill="none" stroke="#204e63" stroke-width="6" d="M54 76 Q82 71 92 92 Q104 65 137 67 M139 121 Q151 114 169 133 Q178 116 201 114"/>
</svg>""")
	if err==OK:
		art.generate_mipmaps()
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = ImageTexture.create_from_image(art)
		mat.roughness = 1.
		var panel := QuadMesh.new()
		panel.size = Vector2(.48,.458)
		panel.material = mat
		var print_panel := MeshInstance3D.new()
		print_panel.mesh = panel
		print_panel.position = poster+Vector3.BACK*.009
		print_panel.visibility_range_end = 25.
		add_child(print_panel)
	# 원래 작은 노선도 위에 덧댄 개정 노선표. 정류장 순서대로 읽는다.
	var board := hut+Vector3(.44,1.34,-.607)
	piece(board,Vector3(.947,.48,.027),PAINT)
	piece(board+Vector3.BACK*.018,Vector3(.912,.448,.012),IVORY)
	piece(board+Vector3(0,.158,.026),Vector3(.912,.105,.006),BUS)
	letter("朝霧町営バス　駅前ゆき",board+Vector3(0,.156,.033),.049,IVORY,0.,16.)
	piece(board+Vector3(0,.014,.03),Vector3(.74,.014,.006),BUS)
	var names := ["朝霧港","東町","朝霧川","本陣前","駅前"]
	for i in names.size():
		var node := board+Vector3((i-2)*.184,.014,.036)
		disc(node,.025,.007,"b94e34" if i==0 else BUS,true)
		letter(names[i],node+Vector3(0,-.084,.004),.039,INK,0.,14.)
	letter("現在地",board+Vector3(-.368,-.155,.034),.031,"a34734",0.,12.)
	for side: float in [-1.,1.]:
		disc(poster+Vector3(.239*side,.361,.014),.009,.006,PAINT,true)
		disc(board+Vector3(.431*side,.155,.032),.007,.006,IVORY,true)
