class_name Discoveries
extends Node3D
## Every walk reward in the town, in one table (DESIGN_WALK §5): photo spots, district names for the
## hand-drawn map, hidden shortcuts. Stand points use NAN for y to sit on the rendered ground.
## Density rule: anywhere on a walked path, a discovery or interactable within ~45 m (tools walk_density).

const N := NAN

# [id, title, stand (x, y, z), subject (x, y, z), Sekine's line, hours (or null)]
const PHOTOS := [
	["ekimae_facade", "역사 정면", Vector3(0, 0.67, -14), Vector3(0, 5, -38), "역 시계가 아직 맞는다. 이 동네는 그걸 꽤 자랑스러워한다.", null],
	["rotary_clock", "로터리의 시계 기둥", Vector3(-2.5, 0.67, -2), Vector3(-7, 3.2, -9.5), "약속은 늘 이 시계 밑이었다. 지금은 아무도 기다리지 않는다.", null],
	["koukashita", "고가 아래 시장", Vector3(84.5, 0.67, -31), Vector3(84.5, 2.2, -40), "기차가 지나가면 가게 간판이 같이 떤다.", null],
	["miyabashi_river", "宮橋에서 본 강", Vector3(33.5, 3.6, -103.9), Vector3(70, 2.5, -104), "다리 위 가게들 사이로 강이 보이는 틈이 딱 한 군데 있다.", null],
	["ni_no_torii", "二の鳥居", Vector3(30.8, 0.77, -157), Vector3(30.8, 4.5, -167), "여기서부터는 소리가 조금 작아진다.", null],
	["araiba", "빨래터 돌계단", Vector3(-84, N, -79.7), Vector3(-75.4, 2.4, -79.7), "물이 불면 이 계단은 반쯤 잠긴다고 했다.", null],
	["kawara_pump", "손펌프", Vector3(-129.5, N, -57.5), Vector3(-132, 1.2, -59.5), "손잡이가 반질반질하다. 아직 누가 쓴다.", null],
	["kasumi_chimney", "霞湯 굴뚝", Vector3(107.6, 0.67, 128.5), Vector3(107.6, 21, 78.6), "저 굴뚝이 보이면 길을 잃은 게 아니다.", null],
	["nakamachi_jizo", "막다른 길의 지장", Vector3(69, N, 50), Vector3(66.2, 1.2, 50), "누가 매일 꽃을 바꿔 놓는다.", null],
	["arcade_dusk", "저녁의 아케이드", Vector3(0, 0.67, 116), Vector3(0, 4, 70), "불이 켜질 때쯤이 이 거리가 제일 길어 보인다.", Vector2(16.5, 20.0)],
	["studio_window", "柳瀬写真館 쇼윈도", Vector3(8, 0.67, 136.5), Vector3(7.4, 1.8, 129.4), "유리 너머 사진들은 십 년째 같은 자리다.", null],
	["kissa_hotori", "喫茶 ほとり", Vector3(22.7, 0.67, 136.5), Vector3(22.7, 2.2, 131.8), "창가 자리는 늘 같은 할아버지 차지다.", null],
	["uradori_mirror", "커브미러 속 골목", Vector3(49.5, 0.67, 57.5), Vector3(46.8, 2.6, 62.4), "거울 속에서만 골목 끝이 보인다.", null],
	["noren_night", "노렌의 불빛", Vector3(36.5, 0.67, 57.5), Vector3(33, 2.1, 54.3), "안에서 웃음소리가 새어 나온다.", Vector2(17.0, 23.5)],
	["uradori_hokora", "골목 사당", Vector3(46.5, 0.67, 126.5), Vector3(44.2, 1.3, 129.3), "누가 사탕 하나를 올려 두었다.", null],
	["park_swing", "저녁 그네", Vector3(-42.5, 0.67, 112.5), Vector3(-38, 1.0, 108.6), "그네가 혼자 조금 흔들리고 있다.", Vector2(15.5, 19.0)],
	["jizo_do", "地蔵堂", Vector3(-48, 0.67, 69.5), Vector3(-51.3, 1.3, 68), "빨간 턱받이가 새것이다.", null],
	["gs_price", "주유소 가격판", Vector3(91, 0.67, 136), Vector3(91, 2.2, 131.3), "숫자 하나가 떨어져 나가 손글씨로 메워져 있다.", null],
	["fire_tower", "火の見櫓", Vector3(-160, 0.67, 222.5), Vector3(-176, 10, 210.5), "올라가 보고 싶었지만 사다리가 잠겨 있다.", null],
	["brewery", "양조장의 杉玉", Vector3(-132.7, 0.67, 231.5), Vector3(-132.7, 3.0, 227), "杉玉가 갈색이다. 새 술은 아직이라는 뜻이다.", null],
	["itsutsuji_zaka", "五辻에서 본 学校坂", Vector3(0, 0.67, 233), Vector3(0, 2.2, 268), "저 위가 학교다. 매일 아침 저 길을 올랐다.", null],
	["hotaru_suijin", "물가의 水神", Vector3(-58, 0.42, 261.4), Vector3(-58, 1.0, 266.6), "물 한 잔이 늘 채워져 있다.", null],
	["hotaru_night", "반딧불", Vector3(-30, 0.42, 261.4), Vector3(-30, 0.9, 263.6), "셔터를 누르는 동안 한 마리가 렌즈 앞을 지나갔다.", Vector2(19.2, 23.9)],
	["hotaru_himon", "蛍川 樋門", Vector3(174, N, 283.5), Vector3(186, 2.0, 290.5), "빨간 핸들. 누가 돌리는지 본 적은 없다.", null],
	["minami_inari", "골목 끝 稲荷", Vector3(156, N, 167.5), Vector3(156, 1.5, 162.3), "여우 하나는 코가 닳아 없어졌다.", null],
	["minami_hatake", "텃밭과 함석 창고", Vector3(146, N, 218.5), Vector3(149, 1.5, 206), "파가 줄을 맞춰 서 있다.", null],
	["matsusato_under", "다리 밑 그늘", Vector3(195.5, N, 153), Vector3(200, 2.0, 140), "다리 밑은 한여름에도 서늘하다.", null],
	["hotarubashi", "ほたるばし", Vector3(8, 0.42, 260.6), Vector3(0, 1.0, 262.6), "다리라고 부르기엔 너무 짧다. 그래도 이름이 있다.", null],
	["hotaru_sign", "ほたるを とらないで", Vector3(95, N, 273.5), Vector3(95, 1.2, 271.8), "아이들 글씨다. 해마다 누가 덧칠한다.", null],
	["teishaba_shelf", "삼각 자투리의 화분", Vector3(126.5, N, 88.5), Vector3(129.3, 0.9, 90.3), "버려진 땅인 줄 알았는데 누가 가꾸고 있다.", null],
	["mm_shelf", "골목 화분 선반", Vector3(123.5, N, 176), Vector3(125.4, 0.9, 176), "화분마다 이름표가 꽂혀 있다.", null],
	["kyu_shelf", "旧街道의 화분", Vector3(-45, N, 242.6), Vector3(-45, 0.9, 238.9), "길가 화분이 줄지어 있으면 그 집엔 대개 할머니가 산다.", null],
	["hotaru_bucket", "두고 간 양동이", Vector3(-106.5, N, 257.6), Vector3(-110, 0.6, 257.4), "가재 잡이 그물이 꽂혀 있다. 내일 또 올 모양이다.", null],
	["matsusato_levee", "둑에서 본 松里橋", Vector3(203.5, N, 118), Vector3(210, 4.0, 140), "둑 위에선 동네가 낮아 보인다.", null],
	["gakkozaka_up", "学校坂 아래에서", Vector3(0, N, 270), Vector3(-5.2, 8.2, 309.6), "올려다보면 하늘이 길 끝에 걸려 있다. 매일 아침 이걸 올랐다.", null],
	["gakkozaka_view", "学校坂 위에서", Vector3(-9.8, N, 329), Vector3(0, 2.6, 277), "내려다보면 동네가 지붕만으로 이루어져 있다.", null],
	["school_gate", "正門에서 본 시계", Vector3(-11.5, N, 336), Vector3(-29.9, 19.75, 317), "지각인지 아닌지는 언덕을 다 오른 뒤에야 알 수 있다.", null],
	["chigaku_window", "地学室 창가에서", Vector3(-31.0, 17.9, 340.8), Vector3(-13.5, 11.3, 332.6), "창밖으로 언덕 위 자판기가 보인다. 거기서 산 캔커피가 아직 책상 위에 있다.", null],
	["nakaniwa", "물이 차는 안뜰", Vector3(-59.0, 10.55, 358.0), Vector3(-59.0, 10.1, 340.0), "비가 그친 다음 날엔 하늘이 안뜰에 한 번 더 있다.", null],
	["kyu_pilotis", "길 위에 걸터앉은 구관", Vector3(-122, 0.67, 232.0), Vector3(-102.0, 13.5, 232.5), "학교가 길 위에 걸터앉아 있다. 소나기가 오면 다들 이 밑에서 비를 긋는다.", null],
	["gallery_view", "외랑에서 내려다본 旧街道", Vector3(-92.8, 10.7, 238.5), Vector3(-60, 3.0, 241.1), "위에서 보면 옛길의 지붕들이 五辻까지 줄지어 있다.", null],
	["saka_rouka", "비탈 복도", Vector3(-38.7, 10.7, 351.0), Vector3(-24.96, 13.2, 367.0), "이 복도는 비 오는 날 미끄럼틀이 된다. 다들 알면서 뛴다.", null],
	["shinkan_dome", "옥상 천체 돔", Vector3(-18.25, 23.0, 368.04), Vector3(15.07, 25.4, 375.25), "돔은 늘 잠겨 있다. 열쇠는 지학 선생님 주머니 속에 있다.", null],
	["pool_autumn", "가을의 수영장", Vector3(-80.0, 10.55, 385.0), Vector3(-80.0, 11.2, 381.2), "여름이 끝나면 아무도 물을 빼지 않는다. 낙엽은 늘 남쪽 구석에 모인다.", null],
	["grounds_stand", "한 단 아래 운동장", Vector3(-74.0, 10.55, 386.5), Vector3(-74.0, 8.4, 425.0), "운동장은 한 단 아래에 있다. 축제 날 밤에는 여기 전부가 야시장이 된다.", null],
	["take_hokora", "대숲의 작은 祠", Vector3(-122.2, 10.1, 293.6), Vector3(-126.0, 11.0, 291.2), "누가 갈아 놓는지 모르지만, 잔의 물은 언제나 새것이다.", null],
	["boukugou", "방공호였던 창고", Vector3(-126.4, 1.45, 264.6), Vector3(-128.0, 2.6, 269.7), "전쟁 때 판 굴이라고 한다. 지금은 망원경 삼각대와 사진 패널이 잠들어 있다.", null],
]

# [id, name, centre (x, z), radius]
# named cats (DESIGN_WALK §5.3): [id, name, coat, pose, at (x, y, z; y = N snaps to the collider below), facing yaw deg, stand (x, z), line, hours]
# each sits on whatever surface is there (wall top, step, ground) and is only around in its hours
const CATS := [
	["cat_mike", "旧街道의 ミケ", "calico", "loaf", Vector3(50, 0.67, 241.0), 180.0, Vector2(50, 244.6), "이름을 부르면 귀만 이쪽으로 돌린다.", Vector2(8.0, 17.5)],
	["cat_kuro", "クロ", "black", "sit", Vector3(97.6, 0.67, 249.6), 200.0, Vector2(97.6, 253.4), "눈이 마주치면 먼저 피하는 쪽은 늘 나다.", Vector2(6.0, 20.0)],
	["cat_tora", "トラ", "tabby", "curl", Vector3(136, N, 253.7), 160.0, Vector2(136, 257.2), "햇볕이 드는 자리를 정확히 안다.", Vector2(10.0, 16.0)],
	["cat_shiro", "シロ", "white", "loaf", Vector3(146.2, N, 50.3), 66.0, Vector2(143.0, 49.0), "흰 고양이가 아니라 회색 고양이일지도 모른다.", Vector2(7.0, 18.0)],
	["cat_chibi", "チビ", "grey", "sit", Vector3(42, N, 10.4), 0.0, Vector2(42, 6.5), "가게 문이 열릴 때마다 안을 들여다본다.", Vector2(9.0, 19.5)],
	["cat_kinako", "きなこ", "cream", "curl", Vector3(129.4, N, 207), 90.0, Vector2(127.5, 207), "골목 한가운데서 자는 건 이 녀석뿐이다.", Vector2(11.0, 17.0)],
	["cat_hachi", "ハチ", "tabby", "sit", Vector3(-83.6, 0.67, 234.6), 180.0, Vector2(-83.6, 238.4), "이마의 무늬가 八자라서 ハチ. 누가 지었는지는 모른다.", Vector2(7.0, 18.5)],
	["cat_mame", "マメ", "grey", "sit", Vector3(-5.99, N, 302.2), -104.0, Vector2(-2.8, 303.0), "계단 한가운데를 차지하고 비켜 주지 않는다. 다들 돌아서 간다.", Vector2(7.0, 18.0)],
	["cat_doro", "ドロ", "tabby", "loaf", Vector3(-48.0, 10.52, 347.1), 0.0, Vector2(-48.0, 352.0), "안뜰 벤치는 이 녀석 자리다. 비 온 날엔 발자국으로 알 수 있다.", Vector2(8.0, 17.0)],
	["cat_sumi", "スミ", "black", "loaf", Vector3(50, N, 270.6), 180.0, Vector2(50, 267.6), "수로를 내려다보며 꼼짝도 하지 않는다.", Vector2(5.0, 22.0)],
]

const COATS := {
	"calico": [Color(0.95, 0.93, 0.88), Color(0.85, 0.5, 0.2), Color(0.15, 0.13, 0.12)],
	"black": [Color(0.09, 0.085, 0.08), Color(0.12, 0.11, 0.1), Color(0.07, 0.07, 0.07)],
	"tabby": [Color(0.78, 0.5, 0.25), Color(0.55, 0.32, 0.15), Color(0.95, 0.88, 0.75)],
	"white": [Color(0.95, 0.94, 0.92), Color(0.9, 0.88, 0.85), Color(0.95, 0.75, 0.75)],
	"grey": [Color(0.5, 0.5, 0.52), Color(0.38, 0.38, 0.4), Color(0.85, 0.85, 0.85)],
	"cream": [Color(0.92, 0.8, 0.6), Color(0.85, 0.68, 0.45), Color(0.97, 0.94, 0.88)],
}

# small props the photos point at: [kind, at (x, z), facing yaw deg]
const PROPS := [
	["shelf", Vector2(125.4, 176), -90.0],
	["shelf", Vector2(129.3, 90.3), -123.0],
	["shelf", Vector2(-45, 238.9), 0.0],
	["bucket", Vector2(-110, 257.4), 30.0],
	["hotaru_sign", Vector2(95, 271.8), 0.0],
]

const PLACES := [
	["pl_ekimae", "駅前", Vector2(0, -20), 24.0],
	["pl_koukashita", "高架下", Vector2(84, -38), 18.0],
	["pl_sando", "参道", Vector2(29, -125), 22.0],
	["pl_kawaramachi", "河原町", Vector2(-95, -72), 26.0],
	["pl_asagiri", "あさぎり通り", Vector2(0, 72), 18.0],
	["pl_uradori", "裏通り", Vector2(48, 80), 16.0],
	["pl_nishikoji", "西小路", Vector2(-48, 82), 18.0],
	["pl_nakamachi", "中町", Vector2(94, 58), 22.0],
	["pl_kendo", "県道", Vector2(-60, 133), 14.0],
	["pl_minami", "南通り", Vector2(0, 185), 16.0],
	["pl_minamimachi", "南町", Vector2(112, 186), 24.0],
	["pl_teishaba", "停車場線", Vector2(131, 68), 16.0],
	["pl_kyukaido", "旧街道", Vector2(-100, 236), 18.0],
	["pl_hotarugawa", "蛍川", Vector2(60, 270), 14.0],
	["pl_itsutsuji", "五辻", Vector2(0, 242), 10.0],
	["pl_gakkozaka", "学校坂", Vector2(-3, 300), 7.0],
	["pl_school", "朝霧高校", Vector2(-40, 336), 14.0],
	["pl_grounds", "校庭", Vector2(-40, 432), 30.0],
	["pl_takebayashi", "竹林", Vector2(-126, 280), 14.0],
]

# [id, name, point (x, z) on the shortcut, radius]
const PATHS := [
	["sc_minami_nukemichi", "南町 抜け道", Vector2(110, 178.5), 2.5],
	["sc_itsutsuji_naname", "五辻 사선 골목", Vector2(-11, 253), 3.0],
	["sc_hotaru_alley", "ほたる横丁", Vector2(-30, 95), 3.0],
	["sc_urakado", "裏門 통과 길", Vector2(-107, 461), 3.0],
	["sc_takezaka", "대숲 계단 지름길", Vector2(-122, 275), 3.0],
]

func _ready() -> void:
	for e: Array in PHOTOS:
		var d := _make(e[0], e[1], "photo", e[2], 5.0)
		d.subject = e[3]
		d.line = e[4]
		if e[5] != null: d.hours = e[5]
	for e: Array in PLACES:
		_make(e[0], e[1], "place", Vector3(e[2].x, N, e[2].y), e[3])
	for e: Array in PATHS:
		_make(e[0], e[1], "path", Vector3(e[2].x, N, e[2].y), e[3])
	for e: Array in CATS:
		var d := _make(e[0], e[1], "photo", Vector3(e[6].x, N, e[6].y), 4.5)
		d.subject = Vector3(e[4].x, 1.0, e[4].z)
		d.line = e[7]
		d.hours = e[8]
	_snap_later.call_deferred()
	Game.scene_changed.connect(_on_scene)
	print("discoveries: %d photo, %d cats, %d place, %d path" % [PHOTOS.size(), CATS.size(), PLACES.size(), PATHS.size()])

var _cats := {}     # id -> Node3D

## props and cats need the colliders of every district, which exist only after the physics step
func _snap_later() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	for e: Array in PROPS:
		var y := _surface(e[1])
		match e[0]:
			"shelf": _shelf(Vector3(e[1].x, y, e[1].y), deg_to_rad(e[2]))
			"hotaru_sign": _hotaru_sign(Vector3(e[1].x, y, e[1].y), deg_to_rad(e[2]))
			"bucket": _bucket(Vector3(e[1].x, y, e[1].y), deg_to_rad(e[2]))
	for e: Array in CATS:
		var at: Vector3 = e[4]
		if is_nan(at.y): at.y = _surface(Vector2(at.x, at.z))
		var c := _cat(e[2], e[3])
		c.position = at
		c.scale = Vector3.ONE * 1.25
		c.rotation.y = deg_to_rad(e[5])
		c.name = "Cat_" + e[0]
		add_child(c)
		_cats[e[0]] = c
		var d: Discovery = get_node("D_" + e[0])
		d.subject = c.position + Vector3(0, 0.22, 0)
	_on_scene(Game.state)

func _surface(xz: Vector2) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(xz.x, 9.0, xz.y), Vector3(xz.x, -3.0, xz.y))
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if not hit.is_empty() else Terrain.hg(xz.x, xz.y)

func _on_scene(_st: Dictionary) -> void:
	for id: String in _cats:
		var d: Discovery = get_node("D_" + id)
		(_cats[id] as Node3D).visible = d.open_now()

# ------------------------------------------------------------------ cats
func _part(parent: Node3D, mesh: Mesh, col: Color, p: Vector3, s: Vector3, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Mats.solid_color(col, 0.9)
	mi.position = p
	mi.rotation = rot
	mi.scale = s
	parent.add_child(mi)

## a low-poly cat about 45 cm long; local -z is where it faces
func _cat(coat: String, pose: String) -> Node3D:
	var c := Node3D.new()
	var cols: Array = COATS[coat]
	var sph := SphereMesh.new()
	sph.radius = 0.5; sph.height = 1.0; sph.radial_segments = 10; sph.rings = 6
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0; cone.bottom_radius = 0.5; cone.height = 1.0; cone.radial_segments = 4
	var cap := CapsuleMesh.new()
	cap.radius = 0.5; cap.height = 2.0; cap.radial_segments = 6; cap.rings = 2
	var body: Color = cols[0]; var patch: Color = cols[1]; var acc: Color = cols[2]
	var head := Vector3.ZERO
	match pose:
		"sit":
			_part(c, sph, body, Vector3(0, 0.15, 0.04), Vector3(0.2, 0.3, 0.24))
			head = Vector3(0, 0.33, -0.04)
			_part(c, cap, body, Vector3(0.1, 0.03, 0.02), Vector3(0.045, 0.1, 0.045), Vector3(PI * 0.5, 0.4, 0))
		"curl":
			_part(c, sph, body, Vector3(0, 0.08, 0), Vector3(0.36, 0.16, 0.3))
			head = Vector3(-0.1, 0.13, -0.1)
			_part(c, cap, patch, Vector3(0.05, 0.05, -0.12), Vector3(0.04, 0.12, 0.04), Vector3(0, 0, PI * 0.5))
		_:
			_part(c, sph, body, Vector3(0, 0.1, 0.03), Vector3(0.24, 0.2, 0.4))
			head = Vector3(0, 0.2, -0.17)
			_part(c, cap, body, Vector3(0.11, 0.04, 0.14), Vector3(0.04, 0.09, 0.04), Vector3(PI * 0.5, 0, 0))
	_part(c, sph, body, head, Vector3(0.17, 0.15, 0.16))
	_part(c, sph, acc, head + Vector3(0, -0.035, -0.07), Vector3(0.07, 0.05, 0.05))
	for sx: float in [-1.0, 1.0]:
		_part(c, cone, patch if coat != "black" else body, head + Vector3(sx * 0.05, 0.085, -0.005), Vector3(0.06, 0.07, 0.04))
	if coat == "calico" or coat == "tabby":
		_part(c, sph, patch, Vector3(0.05, 0.17, 0.08), Vector3(0.14, 0.08, 0.16))
		_part(c, sph, acc, head + Vector3(-0.03, 0.05, 0.02), Vector3(0.08, 0.05, 0.08))
	return c

# ------------------------------------------------------------------ props
func _shelf(p: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = yaw
	add_child(n)
	var box := BoxMesh.new()
	var wood := Color(0.45, 0.33, 0.22)
	for k in 2:
		_part(n, box, wood, Vector3(0, 0.35 + k * 0.4, 0), Vector3(1.2, 0.04, 0.32))
	for sx: float in [-0.56, 0.56]:
		_part(n, box, wood, Vector3(sx, 0.4, 0), Vector3(0.05, 0.8, 0.3))
	var pot := CylinderMesh.new()
	pot.top_radius = 0.5; pot.bottom_radius = 0.38; pot.height = 1.0; pot.radial_segments = 8
	var leaf := SphereMesh.new()
	leaf.radial_segments = 6; leaf.rings = 4
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.x * 13.0 + p.z * 7.0)
	var greens := [Color(0.25, 0.42, 0.2), Color(0.32, 0.5, 0.22), Color(0.2, 0.36, 0.22)]
	var flowers := [Color(0.85, 0.3, 0.35), Color(0.95, 0.85, 0.4), Color(0.75, 0.55, 0.85)]
	for row in 3:
		var y := 0.0 if row == 0 else 0.37 + (row - 1) * 0.4
		var z := 0.3 if row == 0 else 0.0
		for i in 4:
			var x := -0.42 + i * 0.28 + rng.randf_range(-0.03, 0.03)
			var r := rng.randf_range(0.08, 0.11)
			_part(n, pot, Color(0.6, 0.33, 0.22) if rng.randf() < 0.7 else Color(0.85, 0.85, 0.82), Vector3(x, y + r, z), Vector3(r * 2.0, r * 2.0, r * 2.0))
			_part(n, leaf, greens[rng.randi() % 3], Vector3(x, y + r * 2.2 + 0.05, z), Vector3(r * 2.2, r * 1.8, r * 2.2))
			if rng.randf() < 0.4:
				_part(n, leaf, flowers[rng.randi() % 3], Vector3(x, y + r * 2.2 + 0.12, z), Vector3(0.06, 0.05, 0.06))

func _hotaru_sign(p: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = yaw
	add_child(n)
	var box := BoxMesh.new()
	_part(n, box, Color(0.42, 0.32, 0.22), Vector3(0, 0.6, 0), Vector3(0.08, 1.2, 0.08))
	_part(n, box, Color(0.92, 0.9, 0.8), Vector3(0, 1.15, 0.0), Vector3(0.9, 0.55, 0.03))
	var l := Label3D.new()
	l.text = "ほたるを\nとらないで"
	l.font = Kit._sign_font()
	l.font_size = 64
	l.pixel_size = 0.0018
	l.modulate = Color(0.15, 0.35, 0.2)
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.position = Vector3(0, 1.15, -0.02)
	l.rotation.y = PI
	n.add_child(l)

func _make(id: String, title: String, kind: String, p: Vector3, r: float) -> Discovery:
	var d := Discovery.new()
	d.id = id
	d.title = title
	d.kind = kind
	d.radius = r
	if is_nan(p.y): p.y = Terrain.hg(p.x, p.z)
	d.position = p
	d.name = "D_" + id
	add_child(d)
	return d

func _bucket(p: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = yaw
	add_child(n)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.5; cyl.bottom_radius = 0.4; cyl.height = 1.0; cyl.radial_segments = 10
	_part(n, cyl, Color(0.2, 0.45, 0.75), Vector3(0, 0.13, 0), Vector3(0.28, 0.26, 0.28))
	_part(n, cyl, Color(0.15, 0.2, 0.15), Vector3(0, 0.2, 0), Vector3(0.25, 0.02, 0.25))
	var thin := CylinderMesh.new()
	thin.top_radius = 0.5; thin.bottom_radius = 0.5; thin.height = 1.0; thin.radial_segments = 6
	# the net: a bamboo pole leaning on the bucket with a hoop and a mesh disc at the top
	_part(n, thin, Color(0.75, 0.68, 0.45), Vector3(0.12, 0.62, 0.0), Vector3(0.025, 1.2, 0.025), Vector3(0, 0, -0.3))
	_part(n, cyl, Color(0.9, 0.9, 0.85), Vector3(0.32, 1.2, 0.0), Vector3(0.3, 0.015, 0.3), Vector3(0, 0, -0.3))
	var box := BoxMesh.new()
	_part(n, box, Color(0.85, 0.3, 0.2), Vector3(-0.32, 0.05, 0.12), Vector3(0.16, 0.1, 0.1), Vector3(0, 0.5, 0))
