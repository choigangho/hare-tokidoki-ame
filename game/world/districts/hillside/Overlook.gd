class_name HareOverlook extends "res://world/buildings/Structure.gd"
## 두 전망길이 만나는 굽이. 좌표 원점은 마루 가운데, +Z가 바다 방향.
const CENTER := Vector3(94.75,68.22,-174.875)
const HALF := Vector2(2.4,1.92)
const GAP := .76
const RUN := .28
const RISE := .20
const COUNT := 6
const IRON := "415c5a"
const PAINT := "65837b"
const BEAM := "554339"
const WIRE := "879590"
const BOARDS := ["997656","957253","9d7e60","a08366","92735b"]
const SEAT := Vector3(.97,.46,.565)
# 벤치 오른쪽에 앉아 살짝 앞으로 기댄 자세. 두 그루 사이로 수로와 부두가 보인다.
const REST := CENTER+SEAT+Vector3(.61,.897,.245)
const SEA := Vector3(492,6,206)
# LN064 정상에서 LN076 쪽으로 꺾어 들어가는 작은 레몬밭 마루.
const LEMON := Vector3(73.65,63.84,-172.5)
const SMALL := Vector2(1.49,1.12)
const STOOL := Vector3(.18,.46,-.32)
const LEMON_REST := LEMON+STOOL+Vector3(0,.898,.133)
const HARBOR := Vector3(41,13,22)

static func orchard(at: Vector2) -> bool:
	return absf(at.x-LEMON.x)<4. and absf(at.y-LEMON.z)<2.

static func near_lemon(eye: Vector3) -> bool:
	var p := eye-LEMON-STOOL
	return absf(p.y-1.1)<.26 and absf(p.x)<1.05 and p.z>.55 and p.z<1.31

static func floor_at(at: Vector2) -> float:
	var small := orchard(at)
	var center := LEMON if small else CENTER
	var half := SMALL if small else HALF
	var gap := .59 if small else GAP
	var foot := -half.x-COUNT*RUN
	var p := at-Vector2(center.x,center.z)
	if absf(p.x)<=half.x and absf(p.y)<=half.y:
		return center.y
	if p.x>=foot and p.x< -half.x and absf(p.y)<=gap:
		return center.y-(.19 if small else RISE)*clampi(ceili((-half.x-p.x)/RUN),1,COUNT)
	return -INF

static func blocked(at: Vector2) -> bool:
	var small := orchard(at)
	var center := LEMON if small else CENTER
	var half := SMALL if small else HALF
	var gap := .59 if small else GAP
	var foot := -half.x-COUNT*RUN
	var p := at-Vector2(center.x,center.z)
	if p.x<foot-.28 or p.x>half.x+.29 or absf(p.y)>half.y+.29:
		return false
	var seat := STOOL if small else SEAT
	if absf(p.x-seat.x)<(1.04 if small else 1.32) and absf(p.y-seat.z)<.55:
		return true
	if p.x< -half.x+.28 and absf(p.y)<gap-.24:
		return false
	if p.x< -half.x-.28:
		return absf(absf(p.y)-gap)<.24
	return absf(p.x)>half.x-.28 or absf(p.y)>half.y-.28

static func by_seat(eye: Vector3) -> bool:
	if near_lemon(eye):
		return true
	var p := eye-CENTER-SEAT
	var side := p.x> -2.05 and p.x< -1.29 and absf(p.z)<.79
	var front := absf(p.x)<1.3 and p.z>.5 and p.z<1.08
	return (side or front) and absf(p.y-1.1)<.25

var posts := PackedVector3Array()
var timber: ImageTexture

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in BOARDS or tint==BEAM:
		if not timber:
			var file := ProjectSettings.globalize_path("res://assets/textures/cc0/Wood098/Wood098_1K-JPG_Color.jpg")
			var img := Image.load_from_file(file)
			if img:
				img.generate_mipmaps()
				timber = ImageTexture.create_from_image(img)
		if timber:
			mat.albedo_texture = timber
			mat.albedo_color = mat.albedo_color*Color(1.05,1.40,1.88)
			mat.uv1_triplanar = true
			mat.uv1_world_triplanar = true
			mat.uv1_scale = Vector3(.46,.95,.95)
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat

func guard(a: Vector3,b: Vector3,count: int,slim := false) -> void:
	for i in range(count+1):
		var base := b if i==count else a.lerp(b,float(i)/count)
		if posts.has(base):
			continue
		posts.append(base)
		piece(base+Vector3.UP*.491,Vector3(.059,.982,.059),IRON)
		piece(base+Vector3.UP*.036,Vector3(.116,.072,.116),PAINT)
		piece(base+Vector3.UP*.913,Vector3(.071,.038,.071),PAINT)
	for level: float in [.21,.43,.65,.84,.985]:
		var offset := Vector3.UP*level
		var width := (.045 if slim else .078) if level>.95 else .012
		span(a+offset,b+offset,width,width*.86,BOARDS[2] if level>.95 else WIRE)

func build(small := false) -> void:
	position = LEMON if small else CENTER
	var half := SMALL if small else HALF
	var gap := .59 if small else GAP
	var foot := -half.x-COUNT*RUN
	var rise := .19 if small else RISE
	var seat := STOOL if small else SEAT
	var width := 1.58 if small else 2.14
	var rng := RandomNumberGenerator.new()
	rng.seed = 174875
	var x := half.x-.075
	var z := half.y-.075
	# 각 기둥은 비탈 아래까지 연장하고 상판과 장선은 하나씩 맞춘다.
	for col: float in [-x,0,x]:
		for row: float in [-z,0,z]:
			piece(Vector3(col,-1.53,row),Vector3(.163,2.9,.163),IRON)
			piece(Vector3(col,-.28,row),Vector3(.205,.11,.205),PAINT)
		piece(Vector3(col,-.176,0),Vector3(.147,.20,half.y*2),BEAM)
	for side: float in [-1.,1.]:
		piece(Vector3(0,-.17,z*side),Vector3(half.x*2,.196,.105),BEAM)
		piece(Vector3(0,-.47,z*side),Vector3(half.x*2,.13,.096),IRON)
	for i in range(roundi(half.y*2/.16)):
		var row := (i+.5)*.16-half.y
		piece(Vector3(0,-.041,row),Vector3(half.x*2,.082,.154),BOARDS[rng.randi_range(0,4)])
		for col: float in [-x,x]:
			piece(Vector3(col,.001,row),Vector3(.015,.003,.015),IRON)
	guard(Vector3(-x,0,z),Vector3(x,0,z),2 if small else 4,true)
	guard(Vector3(x,0,z),Vector3(x,0,-z),3,true)
	guard(Vector3(x,0,-z),Vector3(-x,0,-z),4)
	for side: float in [-1.,1.]:
		var joint := Vector3(-x,0,gap*side)
		guard(Vector3(-x,0,z*side),joint,1)
		var toe := Vector3(foot+.06,-COUNT*rise,side*gap)
		guard(toe,joint,1)
		span(toe-Vector3.UP*.19,joint-Vector3.UP*.19,.094,.22,BEAM)
	for i in range(COUNT):
		var y := -rise*(COUNT-i)
		var col := foot+(i+.5)*RUN
		piece(Vector3(col,y-.046,0),Vector3(RUN,.092,2*gap+.09),BOARDS[i%5])
		piece(Vector3(col,y-.19,0),Vector3(.24,.25,2*gap-.07),BEAM)
		piece(Vector3(col-.105,y+.001,0),Vector3(.021,.003,2*gap-.06),IRON)
	# 벤치 양옆은 바다와 마을을 돌아볼 수 있게 비워 둔다.
	for side: float in [-1.,1.]:
		var leg := seat+Vector3((width*.5-.245)*side,-.46,0)
		for d: float in [-.185,.185]:
			piece(leg+Vector3(0,.205,d),Vector3(.065,.41,.065),IRON)
			piece(leg+Vector3(0,.017,d),Vector3(.122,.034,.107),PAINT)
		piece(leg+Vector3(0,.38,0),Vector3(.073,.065,.548),PAINT)
		piece(leg+Vector3(0,.645,-.258),Vector3(.051,.582,.06),IRON,Basis(Vector3.RIGHT,-.17))
	for i in range(4):
		piece(seat+Vector3(0,-.024,(i-1.5)*.131),Vector3(width,.048,.121),BOARDS[i%5])
	for i in range(3):
		piece(seat+Vector3(0,.164+i*.13,-.21-.022*i),Vector3(width,.118,.041),BOARDS[4-i],Basis(Vector3.RIGHT,-.17))
	finish_parts()
