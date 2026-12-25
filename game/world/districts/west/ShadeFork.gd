extends "res://world/districts/west/BankFork.gd"
## 숲 그늘 갈림길. N302·N278·N275·N237 사진에서 읽었다. 좁은 비탈길이 석축과 흰 난간 사이로 오르고,
## 가운데에서 가랑잎 덮인 돌계단이 오른쪽 숲으로 갈라진다. 그 옆에 작은 돌집이 앉아 있다.
## 자리와 높이는 ShadeFork.json이고 tools/world/shade_fork.py가 같은 값으로 바닥을 굽는다.
## 길을 따라 오르는 거리를 u, 오른쪽을 v로 적는다. 담 뒤와 계단 끝의 숲은 보이지 않아 추정으로 막았다.
const ROUGH_STONE := ["8e8a80","7c7970","9a9488","6f6d66","88806f","a09b90"]
const TIN_ROSE := "64504c"
const IRON_RED := "6a3a2b"
const WHITE_BAR := "d4d7d4"
const JUNIPER := ["37602a","4a7a33","2c5023","5c8c3c","3f6b2d"]
const SHADE_LEAF := ["2b4d22","3a6329","1f3c1b","4a7831","30551f"]
const GLOSS_LEAF := ["2f5f2b","447a37","5b9443","264f24","6ea24e"]
const DRY_VINE := ["6d7a34","8a7f3a","4f6b2c","9a8a44","5d5030"]
const DEAD_LEAF := ["8d6f55","a58566","6f523f","b3906c","5c4a3c","94704f"]
const JIZO_STONE := Color(.40,.39,.36)
const HUT := 20.45
const HUT_END := 24.7
const HUT_FLOOR := 21.28
const HUT_EAVE := 23.72
const YARD := 19.60
var foliage: SurfaceTool

func build_shade(village: Node3D,height: Callable) -> void:
	if DisplayServer.get_name()=="headless":
		return
	fork = JSON.parse_string(FileAccess.get_file_as_string("res://world/districts/west/ShadeFork.json"))
	floor_poly = flat_poly(fork.floor)
	bank_zone = flat_poly(fork.zone)
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 275
	wall = Transform3D.IDENTITY
	bump = FastNoiseLite.new()
	bump.seed = 2750
	bump.frequency = 1.
	vines = Kudzu.new(27501)
	gear = HareStreetProps.new()
	gear.name = "ShadeForkGear"
	add_child(gear)
	shade_floor()
	bank_steps(["wood","steps"],2751)
	shade_soil()
	granite_walls()
	low_retainer()
	garden_side()
	tin_fences()
	stone_shrine()
	stair_sides()
	side_rails()
	vine_hut()
	shade_trees()
	close_canopy()
	junipers()
	shade_green()
	shade_litter()
	vines.finish(self,"ShadeKudzu")
	finish_tubes(tubes,14)
	finish_sprigs("ShadeForkLeaves")
	gear.finish()
	close("ShadeFork_")

# --- 자리 ----------------------------------------------------------------------

## 길 가운데 선에서 (따라간 거리, 오른쪽) 자리
func way_spot(u: float,v: float) -> Vector2:
	var rows: Array = fork.frame
	var f := clampf(u*2.,0.,rows.size()-1.001)
	var i := int(f)
	var a := Vector2(rows[i][0],rows[i][1])
	var c := Vector2(rows[i+1][0],rows[i+1][1])
	var from := Vector2(rows[maxi(i-3,0)][0],rows[maxi(i-3,0)][1])
	var to := Vector2(rows[mini(i+4,rows.size()-1)][0],rows[mini(i+4,rows.size()-1)][1])
	var way := (to-from).normalized()
	return a.lerp(c,f-i)+Vector2(way.y,-way.x)*v

func way_rise(u: float) -> float:
	var rows: Array = fork.frame
	var f := clampf(u*2.,0.,rows.size()-1.001)
	return lerpf(rows[int(f)][2],rows[int(f)+1][2],f-int(f))

func way_at(u: float,v: float,lift := 0.) -> Vector3:
	return at_world(way_spot(u,v),way_rise(u)+lift)

func bank_top(u: float) -> float:
	var f := clampf(u*4.,0.,(fork.east as Array).size()-1.001)
	return lerpf(fork.east[int(f)][1],fork.east[int(f)+1][1],f-int(f))

## 숲 계단에서 (오른 거리, 오른쪽) 자리
func wood_spot(a: float,side: float) -> Vector2:
	var foot := Vector2(fork.wood.foot[0],fork.wood.foot[1])
	var way := foot.direction_to(Vector2(fork.wood.top[0],fork.wood.top[1]))
	return foot+way*a+Vector2(way.y,-way.x)*side

func wood_rise(a: float) -> float:
	var foot := Vector2(fork.wood.foot[0],fork.wood.foot[1])
	var long := foot.distance_to(Vector2(fork.wood.top[0],fork.wood.top[1]))
	return lerpf(fork.wood.foot[2],fork.wood.top[2],clampf(a/long,0.,1.))

# --- 바닥 ----------------------------------------------------------------------

func shade_floor() -> void:
	var worn := grit_skin(1.3,.6,.1,.9,"worn_cement",.5)
	for key: String in ["low","high"]:
		var way: Dictionary = fork[key]
		ground_sheet(ribbon_of(way,.10),func(p: Vector2) -> float:
			var q := along_path(way,p)
			if key=="high":
				q.x += end_tilt(p)
			return q.x+roll(at_world(p,q.x))+.03*smoothstep(.85,1.15,absf(q.z)),
		func(v: Vector3) -> Color:
			var q := along_path(way,Vector2(v.x,-v.z))
			# 아래쪽은 볕에 바랜 아스팔트, 그늘로 들어서면 젖은 듯 검다.
			var dark := smoothstep(7.,11.,q.y+1.5*wide_noise(v,.7)) if key=="low" else 1.
			var tone := lerpf(.215,.165,dark)*(1.+.30*wide_noise(v,.9)+.14*wide_noise(v,5.))
			var hue := Color(tone*1.02,tone,tone*.96)
			var edge := smoothstep(.62,1.02,absf(q.z)+.40*wide_noise(v,1.6))
			return hue.lerp(Color(.155,.115,.075),edge*lerpf(.35,.75,dark)),
		"Shade"+key.capitalize(),worn)
	for key: String in ["apron","top","niche"]:
		var flat: float = fork.niche_level if key=="niche" else (float(fork.wood.top[2]) if key=="top" else float(fork.wood.foot[2])-.02)
		ground_sheet(flat_poly(fork[key]),func(p: Vector2) -> float:
			var y := flat
			if key!="top":
				# 길과 맞닿는 가장자리는 길의 기울기를 따른다.
				var q := along_path(fork.low,p)
				y = lerpf(q.x,flat,smoothstep(1.,2.1,absf(q.z)))
			return y+roll(at_world(p,y))+.004,
		func(v: Vector3) -> Color:
			var tone := .27*(1.+.32*wide_noise(v,.8)+.14*wide_noise(v,5.))
			return Color(tone*1.02,tone,tone*.94).lerp(Color(.16,.12,.08),.75*smoothstep(-.05,.35,wide_noise(v+Vector3.ONE*21.,1.1))),
		"Shade"+key.capitalize(),worn)
	# 길을 비스듬히 가로지르는 옛 돌턱 한 줄
	cast_strip([way_spot(17.1,-.26),way_spot(17.75,.5),way_spot(18.05,1.28)],[way_rise(17.1)+.035,way_rise(17.75)+.03,way_rise(18.05)+.035],[20.3,20.4,20.4],.13,"ShadeSill")

## 위쪽 끝은 오른쪽이 높은 옛 길과 만난다. shade_fork.py의 tilt와 같은 셈이다.
func end_tilt(p: Vector2) -> float:
	var rows: Array = fork.high.axis
	var end := Vector2(rows[-1][0],rows[-1][1])
	var way := Vector2(rows[-2][0],rows[-2][1]).direction_to(end)
	var off := p-end
	return float(fork.tilt)*smoothstep(-2.,0.,off.dot(way))*clampf(off.dot(Vector2(way.y,-way.x))/float(fork.high.half[-1]),0.,1.)

func shade_soil() -> void:
	ground_sheet(bank_zone,func(p: Vector2) -> float:
		return soil_y(p)-(.05 if on_floor(p) else 0.)+.03*wide_noise(at_world(p,0),2.),
	func(v: Vector3) -> Color:
		var tone := .155*(1.+.5*wide_noise(v,1.7))
		var litter := smoothstep(-.1,.4,wide_noise(v+Vector3.ONE*5.,.9))
		return Color(tone*1.05,tone*.98,tone*.62).lerp(Color(.19,.125,.07)*(1.+.4*wide_noise(v,6.)),litter*.6),
	"ShadeSoil",grit_skin(1.2,.8,0.,1.2,"granite",.5),.25)

# --- 돌담과 시멘트 ----------------------------------------------------------------

## 손으로 빚은 시멘트 띠. 담 덮개, 난간벽, 계단 옆막이에 함께 쓴다. 줄의 가운데를 따라 앞·위·뒤를 두른다.
func cast_strip(line: Array,tops: Array,lows: Array,thick: float,title: String,light := .36,moss := .55,crisp := false) -> void:
	# crisp는 거푸집으로 곧게 친 얇은 벽이다. 모서리가 서고 면이 울지 않는다.
	var shake := .22 if crisp else 1.
	var bevel := .008 if crisp else .022
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1 if crisp else 0)
	var rows := []
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var parts := maxi(1,ceili(a.distance_to(c)/.10))
		for k in parts+(1 if i==line.size()-2 else 0):
			var t := float(k)/parts
			var way := (c-a).normalized()
			if t<.5 and i>0:
				way = ((a-(line[i-1] as Vector2)).normalized().lerp(way,.5+t)).normalized()
			elif t>.5 and i<line.size()-2:
				way = way.lerp(((line[i+2] as Vector2)-c).normalized(),t-.5).normalized()
			rows.append([a.lerp(c,t),Vector2(way.y,-way.x),lerpf(tops[i],tops[i+1],t),lerpf(lows[i],lows[i+1],t)])
	var half := thick*.5
	var skin := func(row: Array) -> Array:
		var ring := []
		var tall: float = row[2]-row[3]
		for q: Vector2 in [Vector2(half,0.),Vector2(half,.5),Vector2(half,1.-minf(bevel*1.4/tall,.2)),Vector2(half-bevel,1.),Vector2(0,1.),Vector2(-half+bevel,1.),Vector2(-half,1.-minf(bevel*1.4/tall,.2)),Vector2(-half,.5),Vector2(-half,0.)]:
			var v := at_world(row[0]+(row[1] as Vector2)*q.x,lerpf(row[3],row[2],q.y))
			var push := (.012*wide_noise(v,2.2)+.006*wide_noise(v,8.))*shake
			ring.append(v+Vector3((row[1] as Vector2).x,0,-(row[1] as Vector2).y)*push*signf(q.x)+Vector3.UP*(.012*shake*wide_noise(v,1.5) if q.y>.9 else 0.))
		return ring
	var put := func(v: Vector3,top: float) -> void:
		var tone := light*(1.+.30*wide_noise(v,1.1)+.14*wide_noise(v,6.))
		var damp := smoothstep(.05,.45,wide_noise(v+Vector3.ONE*9.,1.4)+.22*top)
		tool.set_color(Color(tone,tone*.985,tone*.93).lerp(Color(.13,.155,.085),damp*moss))
		tool.set_uv(Vector2(v.x+v.z,v.y))
		tool.add_vertex(v)
	for i in rows.size()-1:
		var a: Array = skin.call(rows[i])
		var c: Array = skin.call(rows[i+1])
		for j in a.size()-1:
			for q: Vector3 in [a[j],a[j+1],c[j+1],a[j],c[j+1],c[j]]:
				put.call(q,1. if j>1 and j<6 else 0.)
	for e: Array in [[rows[0],false],[rows[-1],true]]:
		var ring: Array = skin.call(e[0])
		for j in range(1,ring.size()-1):
			for q: Vector3 in ([ring[0],ring[j],ring[j+1]] if e[1] else [ring[0],ring[j+1],ring[j]]):
				put.call(q,0.)
	mould(tool,title,grit_skin(1.1,.7,.25,1.,"worn_cement",.6))

func granite_walls() -> void:
	# 위쪽 끝에서 갈림 모서리까지 내려와 숲 계단 왼쪽으로 돌아 들어간다. 큰 돌을 고르게 쌓은 석축이다.
	var line := []
	var low := []
	var high := []
	for u: float in [31.,29.,27.,25.,23.,21.9,20.95]:
		line.append(way_spot(u,1.42))
		low.append(way_rise(u)-.9)
		high.append(maxf(bank_top(u),way_rise(u)+1.55))
	high[-1] = 24.05
	high[-2] = maxf(24.05,high[-2])
	for a: float in [.75,2.6,4.6,7.3]:
		line.append(wood_spot(a,-.95))
		low.append(wood_rise(a)-.9)
		high.append(24.08+.16*a)
	var face := CarvedWall.new(line,low,high,-1.,.10,2752,.35)
	face.tones = ROUGH_STONE
	face.mud = Color(.44,.42,.36)
	face.roundness = .45
	face.mortar = .75
	face.drip = .6
	face.sunned = .06
	face.sway = Vector2(.07,1.9)
	face.ragged = .011
	face.ashlar(.56,.36,.013,.028)
	face.backing()
	face_up(face,"ShadeGranite")
	stone_skin("ShadeGranite")
	var cap := []
	for i in line.size():
		var p: Vector2 = line[i]
		var before: Vector2 = line[maxi(i-1,0)]
		var after: Vector2 = line[mini(i+1,line.size()-1)]
		var way := (after-before).normalized()
		cap.append(p-Vector2(way.y,-way.x)*.20)
	cast_strip(cap,high.map(func(h: float) -> float: return h+.05),high.map(func(h: float) -> float: return h-.35),.46,"ShadeGraniteCap",.30,.75)
	# 숲 계단 위쪽 끝을 막은 돌담과 삭은 널문
	var end := 18*.35+1.15
	stone_run([wood_spot(end,-1.0),wood_spot(end,1.25)],[23.9,23.9],[24.95,24.95],"ShadeEnd",2753,.32)
	var way := (wood_spot(1.,0.)-wood_spot(0.,0.)).normalized()
	var turn := Basis(Vector3(way.y,0,way.x),Vector3.UP,Vector3(-way.x,0,way.y))
	for k in 9:
		piece(at_world(wood_spot(end-.10,-.80+k*.20),25.0+.06*sin(k*2.3)),Vector3(.185,1.75,.03),"w#4a3a2c" if k%3 else "w#3c3026",turn)
	for y: float in [24.5,25.5]:
		piece(at_world(wood_spot(end-.13,0.),y),Vector3(1.85,.09,.05),"w#3a2f26",turn)

## 아래쪽 노간주 밑의 거친 옹벽. 밑은 막돌, 위는 시멘트로 덧발랐다.
func low_retainer() -> void:
	var line := []
	var low := []
	var high := []
	for u: float in [8.4,7.2,6.,4.8,3.6,2.4,1.2]:
		line.append(way_spot(u,1.42 if u>3. else 1.42+.12*(3.-u)))
		low.append(way_rise(u)-.9)
		high.append(maxf(bank_top(u)+.05,way_rise(u)+.7))
	var face := CarvedWall.new(line,low,high,-1.,.14,2754,.45)
	face.tones = ["a49c8c","938c7f","b0a797","857f74"]
	face.mud = Color(.55,.52,.45)
	face.roundness = .35
	face.mortar = .96
	face.drip = .75
	face.smear = func(q: Vector2) -> float: return smoothstep(-.34,-.02,bump.get_noise_2dv(q*.7)+.12*(q.y-line_mid(low,high,q)))
	face.plaster = Color(.47,.44,.38)
	face.mixed(.52,[],.012,.020)
	face.backing()
	face_up(face,"ShadeRetainer")
	stone_skin("ShadeRetainer")
	# 위쪽을 덮어 바른 시멘트. 아랫단은 들쭉날쭉하게 떨어져 막돌이 드러난다.
	var skin := []
	var skin_top := []
	var skin_low := []
	var u := 8.4
	while u>=1.2:
		skin.append(way_spot(u,1.40 if u>3. else 1.40+.12*(3.-u)))
		skin_top.append(maxf(bank_top(u)+.05,way_rise(u)+.7)+.01)
		skin_low.append(way_rise(u)+lerpf(-.25,.75,smoothstep(3.2,7.6,u))+.55*wide_noise(way_at(u,1.4),1.1))
		u -= .3
	cast_strip(skin,skin_top,skin_low,.13,"ShadeRetainerCoat",.40,.45)
	var cap := line.map(func(p: Vector2) -> Vector2: return p+(way_spot(5.,1.)-way_spot(5.,0.))*.18)
	cast_strip(cap,high.map(func(h: float) -> float: return h+.04),high.map(func(h: float) -> float: return h-.3),.42,"ShadeRetainerCap",.32,.7)

func line_mid(low: Array,high: Array,_q: Vector2) -> float:
	return (float(low[3])+float(high[3]))*.5

## 바다 쪽: 텃밭 위의 시멘트 난간벽, 옛집 터를 받친 높은 석축, 길을 받친 석축
func garden_side() -> void:
	var line := []
	var tops := []
	var lows := []
	for u: float in [1.,2.5,4.,5.5,6.9]:
		line.append(way_spot(u,-.42))
		tops.append(way_rise(u)+lerpf(.62,.78,u/7.))
		lows.append(way_rise(u)-2.6)
	cast_strip(line,tops,lows,.115,"ShadeParapet",.40,.30,true)
	# 벽이 끝나는 곳에서 옛 넓은 길의 끝을 막은 낮은 턱
	cast_strip([way_spot(1.02,-1.9),way_spot(1.02,-1.2),way_spot(1.02,-.36)],[way_rise(1.)+.13,way_rise(1.)+.13,way_rise(1.)+.13],[14.5,14.5,14.5],.14,"ShadeParapetFoot",.38,.45,true)
	# 옛집 터의 석축. 길 옆은 길을 따라 묻히고, 아래쪽은 텃밭을 내려다본다.
	stone_run([way_spot(6.75,-10.6),way_spot(6.75,-4.6),way_spot(6.75,-.40),way_spot(8.4,-.40),way_spot(10.2,-.40),way_spot(12.2,-.40)],
		[16.,16.,17.2,way_rise(8.4)-.4,way_rise(10.2)-.4,way_rise(12.2)-.4],
		[YARD+.55,YARD+.55,YARD+.55,YARD+.55,YARD+.6,way_rise(12.2)+.12],"ShadeYardWall",2755,.40)
	cast_strip([way_spot(6.95,-10.6),way_spot(6.95,-4.6),way_spot(6.95,-.58),way_spot(8.4,-.58),way_spot(10.2,-.58),way_spot(12.2,-.58)],
		[YARD+.60,YARD+.60,YARD+.60,YARD+.60,YARD+.65,way_rise(12.2)+.16],[YARD-.1,YARD-.1,YARD-.1,YARD-.1,YARD-.1,YARD-.1],.34,"ShadeYardCap",.42,.4)
	# 석축 위의 가는 쇠 난간. 바다 쪽으로 계단처럼 내려간다.
	var hand := []
	for k in 8:
		var p := at_world(way_spot(7.0,-1.0-k*1.05),YARD+.62)
		gear.pipe([p,p+Vector3.UP*.62],.011,"6d6257",false,6)
		hand.append(p+Vector3.UP*.62)
	gear.pipe(hand,.012,"6d6257",false,6)
	# 텃밭의 아래 끝과 서쪽 끝을 막은 낮은 돌담
	var edge := [Vector2(-2.3,76.05),Vector2(.95,74.2),way_spot(1.75,-3.9),way_spot(1.65,-.5)]
	stone_run(edge,[13.6,13.6,13.7,13.9],[16.55,15.95,15.85,16.0],"ShadeFieldWall",2761,.36)
	cast_strip(edge.map(func(p: Vector2) -> Vector2: return p+Vector2(.07,.13)),[16.62,16.02,15.92,16.07],[16.3,15.7,15.6,15.7],.26,"ShadeFieldCap",.36,.5)
	stone_run([way_spot(4.0,-10.45),way_spot(6.9,-10.45)],[15.8,16.2],[17.9,20.1],"ShadeFieldEnd",2762,.38)
	# 길이 집터보다 높아진 뒤에는 석축이 길을 받친다.
	var down := []
	var foot := []
	var head := []
	for u: float in [20.4,18.,16.,14.,12.2]:
		down.append(way_spot(u,-.42))
		foot.append(YARD-.2)
		head.append(way_rise(u)-.02)
	stone_run(down,foot,head,"ShadeRoadWall",2756,.36)
	var kerb := []
	var kerb_top := []
	for u: float in [12.2,14.,16.,18.,20.4]:
		kerb.append(way_spot(u,-.38))
		kerb_top.append(way_rise(u)+.07)
	cast_strip(kerb,kerb_top,kerb_top.map(func(h: float) -> float: return h-.4),.20,"ShadeKerb",.28,.8)
	# 창고 위로는 길 양옆에 이끼 낀 낮은 턱이 붙는다.
	for side: Array in [[-.40,24.9,39.],[1.40,31.,38.6]]:
		var run := []
		var top := []
		var u: float = side[1]
		while u<=side[2]:
			run.append(way_spot(u,side[0]+(signf(side[0])*.28*maxf(0.,u-37.2))))
			top.append(way_rise(u)+.14)
			u += 1.4
		cast_strip(run,top,top.map(func(h: float) -> float: return h-.6),.18,"ShadeEdge%d"%int(side[1]),.30,.65)

# --- 울타리와 난간 -----------------------------------------------------------------

## 붉은 골함석 한 칸. from에서 to까지, 위아래 선은 땅의 기울기를 따른다.
func tin_panel(from: Vector2,to: Vector2,low_a: float,low_b: float,tall_a: float,tall_b: float,index: int,out_side: float,hue := "") -> void:
	var way := Vector3(to.x-from.x,0,-(to.y-from.y))
	var long := way.length()
	way /= long
	var out := way.cross(Vector3.UP)*out_side
	# 바깥을 보고 섰을 때의 오른쪽이 x가 된다.
	var x := Vector3.UP.cross(out)
	var flip := x.dot(way)<0.
	var face := Transform3D(Basis(x,Vector3.UP,out),at_world(to if flip else from,0.))
	var a := low_b if flip else low_a
	var c := low_a if flip else low_b
	var ta := tall_b if flip else tall_a
	var tc := tall_a if flip else tall_b
	face.basis = face.basis*Basis(Vector3.RIGHT,.05*sin(index*2.7))
	face.origin.y = minf(a,c)
	var base := minf(a,c)
	ribbed(face,PackedVector2Array([Vector2(0,a-base),Vector2(long,c-base),Vector2(long,c-base+tc),Vector2(0,a-base+ta)]),[0.],
		ribbed_skin(hue if hue else [TIN_ROSE,"6b5651","5e4a47","6a544c"][index%4],.076,.75,0.,1.,.5),func(_x: float,_r: int) -> float: return .16+.12*sin(index*1.7),"ShadeTin%d"%index)
	for q: Array in [[from,low_a,tall_a],[to,low_b,tall_b]]:
		var foot := at_world(q[0],q[1])-out*.05
		piece(foot+Vector3.UP*(float(q[2])*.5-.1),Vector3(.055,float(q[2])+.15,.055),"w#4c3b2f",Basis(x,Vector3.UP,out))
	span(at_world(from,low_a+tall_a*.72)-out*.04,at_world(to,low_b+tall_b*.72)-out*.04,.04,.06,"w#4c3b2f")

func tin_fences() -> void:
	# 돌집 뒤에서 나와 길가에서 꺾이고, 층을 지어 내려간다.
	tin_panel(way_spot(16.75,4.4),way_spot(16.6,2.9),fork.niche_level-.45,fork.niche_level-.45,1.82,1.76,0,1.)
	tin_panel(way_spot(16.6,2.9),way_spot(16.35,1.55),fork.niche_level-.45,way_rise(16.4)-.30,1.76,1.48,1,1.)
	var u := 16.3
	var i := 2
	while u>8.6:
		var next := maxf(u-1.82,8.4)
		var tall := 1.34+.10*sin(i*2.1)
		tin_panel(way_spot(next,1.50+.03*sin(i*1.3)),way_spot(u,1.50+.03*sin(i*1.9)),way_rise(next)+.02,way_rise(u)+.02,tall+.05,tall-.03,i,-1.)
		u = next
		i += 1
	# 위쪽 갈림길 모퉁이의 울타리는 west/ShadeTop.gd가 세운다. 여기서는 그 아래 내리막만 두른다.
	u = 38.4
	while u>31.2:
		var next := maxf(u-1.62,31.0)
		tin_panel(way_spot(next,1.56),way_spot(u,1.56),way_rise(next)+.12,way_rise(u)+.12,1.50,1.42,i,-1.)
		u = next
		i += 1
	# 계단 끝과 지장당 바닥 사이를 메우는 낮은 시멘트 턱
	cast_strip([Vector2(16.72,81.46),Vector2(17.25,81.27),Vector2(17.95,81.03),Vector2(18.75,80.72)],[21.13,21.24,21.30,21.33],[20.4,20.4,20.4,20.4],.34,"ShadeToe",.30,.6)
	# 돌집과 울타리 사이에 놓인 이끼 낀 돌막대
	cast_strip([way_spot(16.72,1.6),way_spot(16.98,4.2)],[fork.niche_level+.17,fork.niche_level+.20],[20.4,20.4],.20,"ShadeBeam",.27,.9)

## 흰 관 셋을 가로지른 난간. 이음매에서 녹이 배어난다.
func triple_rail(points: Array,every := 2) -> void:
	for y: float in [.34,.62,.90]:
		gear.pipe(points.map(func(p: Vector3) -> Vector3: return p+Vector3.UP*y),.026,WHITE_BAR,false)
	for i in points.size():
		if i%every and i<points.size()-1:
			continue
		var p: Vector3 = points[i]
		gear.pipe([p+Vector3.DOWN*.15,p+Vector3.UP*.90],.030,WHITE_BAR,false)
		for y: float in [.05,.34,.62,.90]:
			piece(p+Vector3.UP*(y-.045),Vector3(.066,.022,.066),"8a4e32" if (i+int(y*10.))%3==0 else "b9b4a8")

func side_rails() -> void:
	var line := []
	var u := 12.0
	while u<20.3:
		line.append(way_at(u,-.38,.06))
		u += .92
	line.append(way_at(20.3,-.36,.06))
	triple_rail(line)
	# 끝은 창고 벽 앞에서 아래로 굽는다.
	var last: Vector3 = line[-1]
	gear.pipe([last+Vector3.UP*.90,last+Vector3(.10,.86,-.12),last+Vector3(.12,.30,-.15)],.026,WHITE_BAR,false)
	# 지붕 쪽에 덧세운 녹슨 살 울타리. 위는 들쭉날쭉 굽었다.
	var from := 10.6
	var count := 46
	var tops := []
	for k in count:
		var s := from+k*.155
		var p := way_at(s,-.62,.02)
		var tall := 1.18+.10*sin(k*1.7)+.22*sin(k*.34)
		var bow := Vector3(.05*sin(k*2.3),0,.05*cos(k*1.1))
		gear.pipe([p+Vector3.DOWN*.35,p+Vector3.UP*tall*.6+bow*.4,p+Vector3.UP*tall+bow],.0075,IRON_RED if k%4 else "4b2f26",false,6)
		tops.append(p+Vector3.UP*(tall-.16)+bow*.8)
	gear.pipe(tops,.010,IRON_RED,false,6)
	gear.pipe(range(count).filter(func(k: int) -> bool: return k%5==0).map(func(k: int) -> Vector3: return way_at(from+k*.155,-.62,.18)),.010,IRON_RED,false,6)

# --- 작은 돌집 ---------------------------------------------------------------------

## 돌을 깎아 만든 덩어리. rows는 [높이, 가로 반지름, 앞뒤 반지름]이고 power가 크면 모서리가 선다.
func hewn(at: Transform3D,rows: Array,power: float,tone: Color,title: String,rough := .012) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	const ROUND := 40
	var ring := func(j: int,k: int) -> Vector3:
		var a := TAU*(k%ROUND)/ROUND
		var c := cos(a)
		var s := sin(a)
		var p := Vector3(signf(c)*pow(absf(c),2./power)*rows[j][1],rows[j][0],signf(s)*pow(absf(s),2./power)*rows[j][2])
		var v := at*p
		var flat := at.basis*Vector3(p.x,0,p.z)
		return v+flat.normalized()*(rough*wide_noise(v,7.)+rough*.5*wide_noise(v,22.))
	for j in rows.size()-1:
		for k in ROUND:
			for q: Vector2i in [Vector2i(j,k),Vector2i(j+1,k),Vector2i(j+1,k+1),Vector2i(j,k),Vector2i(j+1,k+1),Vector2i(j,k+1)]:
				var v: Vector3 = ring.call(q.x,q.y)
				var hue := tone*(1.+.40*wide_noise(v,4.)+.22*wide_noise(v,13.))
				hue = hue.lerp(Color(.21,.24,.13),.55*smoothstep(.12,.5,wide_noise(v+Vector3.ONE*17.,3.)))
				hue.a = 1.
				tool.set_color(hue)
				tool.set_uv(Vector2(v.x+v.z,v.y))
				tool.add_vertex(v)
	mould(tool,title,grit_skin(.45,.7,.1,.7,"granite",.6))

func stone_shrine() -> void:
	var mid := way_spot(17.95,3.45)
	var out2 := (way_spot(17.95,2.45)-mid).normalized().rotated(.10)
	var out := Vector3(out2.x,0,-out2.y)
	var x := Vector3.UP.cross(out)
	var face := Transform3D(Basis(x,Vector3.UP,out),at_world(mid,fork.niche_level))
	var slab := func(y0: float,y1: float,w: float,d: float,z: float,title: String,tone: float) -> void:
		hewn(face*Transform3D(Basis.IDENTITY,Vector3(0,0,z)),[[y0,.0,.0],[y0,w*.5,d*.5],[y0+.012,w*.5+.008,d*.5+.008],[lerpf(y0,y1,.5),w*.5+.010,d*.5+.010],[y1-.012,w*.5+.006,d*.5+.006],[y1,w*.5-.01,d*.5-.01],[y1+.002,.0,.0]],9.,JIZO_STONE*tone,title)
	# 어긋나게 깔린 받침돌 둘과 앞에 내민 공양돌
	slab.call(-.08,.10,1.12,.74,.02,"ShrineBase",.95)
	slab.call(.10,.20,.96,.60,-.02,"ShrineSill",1.05)
	slab.call(-.06,.07,.84,.26,.50,"ShrineStep",.85)
	for s: float in [-1.,1.]:
		hewn(face*Transform3D(Basis(Vector3.UP,s*.02),Vector3(s*.405,.20,-.02)),[[0.,.0,.0],[0.,.052,.235],[.30,.056,.24],[.655,.050,.23],[.66,.0,.0]],8.,JIZO_STONE*1.02,"ShrineCheek")
	hewn(face*Transform3D(Basis.IDENTITY,Vector3(0,.20,-.235)),[[0.,.0,.0],[0.,.37,.035],[.66,.37,.035],[.66,.0,.0]],10.,JIZO_STONE*.55,"ShrineBack")
	# 지붕돌: 처마가 두툼하고 위로 완만하게 모인다.
	hewn(face*Transform3D(Basis.IDENTITY,Vector3(0,.86,.02)),[[0.,.0,.0],[0.,.52,.36],[.02,.565,.405],[.085,.575,.415],[.105,.55,.39],[.155,.40,.28],[.20,.25,.18],[.225,.16,.12],[.23,.0,.0]],7.,JIZO_STONE*1.08,"ShrineRoof",.016)
	hewn(face*Transform3D(Basis.IDENTITY,Vector3(0,1.085,.02)),[[0.,.10,.10],[.03,.115,.115],[.055,.075,.075],[.075,.085,.085],[.12,.105,.105],[.165,.085,.085],[.20,.035,.035],[.215,.0,.0]],2.,JIZO_STONE*1.1,"ShrineJewel",.008)
	# 가운데 큰 돌부처 셋과 앞줄의 작은 돌부처. 비바람에 닳아 얼굴이 없다.
	for q: Array in [[-.155,-.12,.56,.105,1.],[.115,-.12,.60,.120,.92],[-.27,.085,.33,.070,1.1],[-.02,.12,.29,.066,1.05],[.18,.10,.27,.064,1.18],[.31,.06,.30,.068,.9]]:
		var tall: float = q[2]
		var r: float = q[3]
		var stand := face*Transform3D(Basis(Vector3.UP,dice.randf_range(-.18,.18)),Vector3(q[0],.20,q[1]))
		hewn(stand,[[0.,.0,.0],[0.,r*1.12,r*.95],[tall*.10,r*1.15,r*.98],[tall*.12,r*.92,r*.78],[tall*.40,r*.98,r*.80],[tall*.60,r*1.0,r*.76],[tall*.70,r*.72,r*.60],[tall*.735,r*.44,r*.42],[tall*.77,r*.56,r*.55],[tall*.86,r*.68,r*.67],[tall*.95,r*.52,r*.52],[tall,.0,.0]],2.3,JIZO_STONE*float(q[4]),"ShrineJizo",.006)
		# 모은 두 손
		hewn(stand*Transform3D(Basis.IDENTITY,Vector3(0,tall*.44,r*.74)),[[0.,.0,.0],[.01,r*.26,r*.22],[tall*.10,r*.20,r*.20],[tall*.13,.0,.0]],2.,JIZO_STONE*float(q[4]),"ShrineHand",.003)
	# 빛바랜 붉은 턱받이와 노란 털모자
	for q: Array in [[Vector3(-.27,.42,.147),Vector3(.075,.055,.02),"9c3f36"],[Vector3(-.02,.385,.178),Vector3(.07,.05,.02),"b98a3c"],[Vector3(.115,.60,-.03),Vector3(.10,.06,.02),"8f3d38"]]:
		hewn(face*Transform3D(Basis.IDENTITY,q[0]),[[-(q[1] as Vector3).y*.5,.0,.0],[-(q[1] as Vector3).y*.4,(q[1] as Vector3).x*.35,.012],[(q[1] as Vector3).y*.4,(q[1] as Vector3).x*.55,.016],[(q[1] as Vector3).y*.5,.0,.0]],2.4,Color(q[2]).srgb_to_linear(),"ShrineBib",.002)
	# 물그릇과 찻잔, 꽃병
	for q: Array in [[-.22,.42,.034,"dedbd2"],[-.10,.50,.040,"2c2b2a"],[.05,.47,.034,"dcd9cf"],[.17,.52,.045,"d4cfc2"],[.30,.44,.036,"e2dfd6"]]:
		gear.pipe([face*Vector3(q[0],.075,q[1]),face*Vector3(q[0],.075+float(q[2])*1.3,q[1])],q[2],q[3],false,16)
	for s: float in [-1.,1.]:
		var vase := Vector3(s*.47,.075,.40)
		gear.pipe([face*vase,face*(vase+Vector3.UP*.15)],.026,"8c9390",false,12)
		for k in 9:
			var tip := vase+Vector3(dice.randf_range(-.09,.09),.24+dice.randf_range(0.,.13),dice.randf_range(-.07,.07))
			gear.pipe([face*(vase+Vector3.UP*.14),face*tip],.0028,"4d6b34",false,5)
			if k<4:
				hewn(face*Transform3D(Basis.IDENTITY,tip),[[-.014,.0,.0],[-.006,.020,.020],[.008,.024,.024],[.016,.0,.0]],2.,Color(["c0463f","d9a63a","d8d2c4","a9446a"][k]).srgb_to_linear(),"ShrineFlower",.006)
			else:
				sprig(face*tip,out+Vector3.UP*.4,dice.randf()*TAU,.16,"3f6b34")
	# 왼쪽에 기대 선 옛 비석
	hewn(Transform3D(Basis(x,Vector3.UP,out)*Basis(Vector3.BACK,.10),at_world(way_spot(18.6,3.55),float(fork.niche_level)-.1)),[[0.,.0,.0],[0.,.13,.075],[.45,.14,.08],[.70,.11,.065],[.78,.05,.03],[.79,.0,.0]],3.,JIZO_STONE*.6,"ShrineStele",.02)

# --- 숲 계단 -----------------------------------------------------------------------

func stair_sides() -> void:
	# 오른쪽 옆막이는 계단보다 한 뼘 높은 넓적한 돌턱이고, 위에 녹슨 손잡이가 얹혔다.
	var line := []
	var tops := []
	for a: float in [-.18,.8,2.2,3.8,5.4,7.2]:
		line.append(wood_spot(a,1.02))
		tops.append(wood_rise(a)+(.30 if a<0. else .40))
	cast_strip(line,tops,tops.map(func(h: float) -> float: return h-1.3),.28,"ShadeCheek",.33,.7)
	var hand := []
	for a: float in [-.05,1.4,2.9,4.4,5.9]:
		var p := at_world(wood_spot(a,1.0),wood_rise(a)+.38)
		hand.append(p+Vector3.UP*.52)
		gear.pipe([p+Vector3.DOWN*.1,p+Vector3.UP*.52],.020,IRON_RED,false)
	gear.pipe(hand,.022,IRON_RED,false)
	gear.pipe(hand.map(func(p: Vector3) -> Vector3: return p+Vector3.DOWN*.26),.014,"54332a",false)
	# 왼쪽 첫 단 옆에 비스듬히 박힌 디딤돌과 기대 둔 대비
	slab_rock(at_world(way_spot(20.35,1.28),way_rise(19.7)-.09),Vector3(.50,.16,.34),Basis(Vector3.UP,.4),340)
	var lean := at_world(wood_spot(.55,-.72),wood_rise(.55)+.10)
	gear.pipe([lean,lean+Vector3(-.10,.62,-.16)],.011,"c9c6bb",false)
	piece(lean+Vector3(.01,.02,.02),Vector3(.20,.07,.05),"3f7fb0",Basis(Vector3.UP,.6))

# --- 덩굴 창고 ---------------------------------------------------------------------

## 길 왼쪽의 흰 널벽 창고. 창마다 마른 덩굴이 얽혔고 길 쪽 옆면은 검게 삭은 널이다.
func vine_hut() -> void:
	var corner := way_spot(HUT,-.40)
	var way2 := (way_spot(HUT_END,-.40)-corner).normalized()
	var way := Vector3(way2.x,0,-way2.y)
	var deep := corner.distance_to(way_spot(HUT_END,-.40))
	const LONG := 7.0
	var side := way.cross(Vector3.UP)
	# 아래쪽을 보는 긴 벽. x는 길에서 멀어지는 왼쪽 끝에서 길 쪽으로 간다.
	var face := Transform3D(Basis(side,Vector3.UP,-way),at_world(corner,HUT_FLOOR)-side*LONG)
	var tall := HUT_EAVE-HUT_FLOOR
	# 밑을 받친 석축과 굄돌
	stone_run([corner-Vector2(way2.y,-way2.x)*LONG,corner],[YARD-.3,YARD-.3],[HUT_FLOOR-.02,HUT_FLOOR-.02],"HutBase",2757,.42)
	piece(face*Vector3(LONG*.5,.05,-.05),Vector3(LONG+.05,.14,.22),"w#7a7468",face.basis)
	# 속을 막은 벽
	piece(face*Vector3(LONG*.5,tall*.5,-deep*.5),Vector3(LONG-.10,tall-.02,deep-.10),"2#2d2a26",face.basis)
	var holes := [[.55,1.45],[2.45,1.45],[4.75,1.50]]
	var x := 0.
	var i := 0
	while x<LONG-.02:
		var w := minf(.135+.02*sin(i*2.7),LONG-x)
		var open := false
		for h: Array in holes:
			open = open or (x+w*.5>h[0] and x+w*.5<h[0]+h[1])
		# 흰 칠이 벗겨져 군데군데 잿빛 나무가 드러난다.
		var tint: String = ["w#c9c7bf","w#c5c3ba"][int(sin(i*4.7)>.3)]
		for part: Array in ([[.10,.72],[1.92,tall]] if open else [[.10,tall]]):
			piece(face*Vector3(x+w*.5,(part[0]+part[1])*.5,.004*sin(i*1.9)),Vector3(w-.007,part[1]-part[0],.026),tint,face.basis)
		x += w
		i += 1
	for y: float in [.70,1.95]:
		piece(face*Vector3(LONG*.5,y,.028),Vector3(LONG,.045,.05),"w#8b8274",face.basis)
	for h: Array in holes:
		var from: float = h[0]
		var wide: float = h[1]
		piece(face*Vector3(from+wide*.5,1.32,-.005),Vector3(wide,1.18,.012),"5c696b",face.basis)
		for k in 5:
			piece(face*Vector3(from+wide*k/4.,1.32,.022),Vector3(.055 if k%2==0 else .026,1.22,.045),"w#77695a",face.basis)
		for y: float in [.74,1.12,1.52,1.90]:
			piece(face*Vector3(from+wide*.5,y,.020),Vector3(wide,.055 if y<.8 or y>1.8 else .022,.04),"w#77695a",face.basis)
		# 간유리 한 장은 깨져 어둡다.
		piece(face*Vector3(from+wide*(.125 if from<1. else .625),1.70,.002),Vector3(wide*.23,.34,.012),"23282a",face.basis)
	# 길 쪽 옆면: 바닥이 길을 따라 오르고 널은 검게 삭았다.
	var gable := Transform3D(Basis(way,Vector3.UP,side),at_world(corner,0.))
	var ridge := HUT_EAVE+.62
	x = 0.
	i = 0
	while x<deep-.02:
		var w := minf(.17+.03*sin(i*3.1),deep-x)
		var u := HUT+x+w*.5
		var top := lerpf(HUT_EAVE,ridge,1.-absf((x+w*.5)/deep*2.-1.))
		var low := way_rise(u)-.12
		piece(gable*Vector3(x+w*.5,(low+top)*.5,.006*sin(i*2.2)),Vector3(w-.006,top-low,.03),["w#4b4037","w#3b332c","w#574a3e","w#443a33"][(i*5+i/2)%4],gable.basis)
		x += w
		i += 1
	piece(gable*Vector3(.05,(HUT_FLOOR+HUT_EAVE)*.5,.03),Vector3(.12,tall+.1,.12),"w#6f6353",gable.basis)
	# 낡은 기와 두 면. 처마 끝은 함석 물받이다.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crest := face*Vector3(-.25,ridge-HUT_FLOOR+.08,-deep*.5)
	var pitch := Vector3.UP*(ridge-HUT_EAVE)
	for s: float in [-1.,1.]:
		var run := (way*s*deep*.5-pitch)
		pantiles(tool,crest,side,run.normalized(),LONG+.52,run.length()+.38,8,PackedVector2Array(),Color(.20,.185,.165),.35,.34)
	tiled(tool,"HutTiles",.8)
	piece(crest+side*(LONG+.52)*.5+Vector3.UP*.06,Vector3(LONG+.56,.13,.20),"w#4d4840",face.basis)
	for s: float in [-1.,1.]:
		var eave := crest+(way*s*(deep*.5+.30)-pitch*1.12)
		span(eave+Vector3.DOWN*.05,eave+side*(LONG+.52)+Vector3.DOWN*.05,.05,.09,"w#5a4c3f")
	# 박공 끝을 마감한 널
	for s: float in [-1.,1.]:
		var end := crest+side*(LONG+.52)
		span(end+Vector3.DOWN*.04,end+way*s*(deep*.5+.32)-pitch*1.13+Vector3.DOWN*.04,.035,.17,"w#5b4b3d")
	# 벽을 타고 오른 마른 덩굴과 처마에 얹힌 잎
	for m in 34:
		var p := Vector2(dice.randf()*LONG,-.2)
		var high := dice.randf_range(1.2,2.9)
		var knots := 13
		var last := face*Vector3(p.x,p.y,.05)
		for k in range(1,knots+1):
			p += Vector2(dice.randf_range(-.16,.16)+.05*sin(m*1.7),high/knots)
			var here := face*Vector3(clampf(p.x,0.,LONG),p.y,.05+.02*sin(k*1.9+m))
			gear.pipe([last,here],.0048*(1.25-.8*k/knots),"5d4a39" if m%3 else "7a6a55",false,5)
			last = here
			for leaf in dice.randi_range(0,3):
				sprig(here+face.basis*Vector3(dice.randf_range(-.10,.10),dice.randf_range(-.08,.08),.03),face.basis.z+Vector3.UP*dice.randf_range(-.3,.6),dice.randf()*TAU,dice.randf_range(.28,.58),(DRY_VINE if m%3==0 else GLOSS_LEAF)[dice.randi()%5])
	for k in 260:
		var at_eave := face*Vector3(dice.randf_range(-.2,LONG+.25),tall+dice.randf_range(-.16,.02),dice.randf_range(.02,.34))
		sprig(at_eave,Vector3.UP+face.basis.z*dice.randf_range(0.,.9),dice.randf()*TAU,dice.randf_range(.32,.62),(DRY_VINE if k%3==0 else GLOSS_LEAF)[k%5])
	# 길 쪽 모서리의 물받이 관과 계량기
	var pipe := gable*Vector3(-.03,0,.10)
	gear.pipe([Vector3(pipe.x,HUT_EAVE-.02,pipe.z),Vector3(pipe.x,HUT_FLOOR+.05,pipe.z)],.028,"b3b0a6",false)

# --- 나무와 풀 ---------------------------------------------------------------------

func shade_trees() -> void:
	# 울타리 안에서 길 위로 가지를 뻗은 큰 나무. 밑동에서 둘로 갈라진다.
	var root := way_spot(15.35,2.35)
	var foot := at_world(root,soil_y(root)-.2)
	var up := way_spot(16.,0.)-way_spot(15.,0.)
	var side := way_spot(15.,0.)-way_spot(15.,1.)
	var lean := func(u: float,y: float,v: float) -> Vector3: return Vector3(up.x*u+side.x*v,y,-(up.y*u+side.y*v))
	var limbs := [
		[.150,[lean.call(.0,1.0,.05),lean.call(.05,2.3,.1),lean.call(-.2,3.4,.5),lean.call(-.7,4.5,1.3),lean.call(-1.5,5.4,2.4),lean.call(-2.4,6.0,3.6)]],
		[.115,[lean.call(.10,1.1,-.1),lean.call(.25,2.6,-.2),lean.call(.6,4.0,.0),lean.call(1.3,5.2,.5),lean.call(2.3,5.9,1.1)]],
		[.085,[lean.call(-.05,1.4,.0),lean.call(-.5,2.9,-.3),lean.call(-1.3,4.2,-.5),lean.call(-2.3,5.2,-.4)]],
		[.070,[lean.call(.0,2.0,.1),lean.call(.4,3.1,.9),lean.call(.9,4.1,1.9),lean.call(1.4,4.6,3.0)]]]
	for limb: Array in limbs:
		var line := [foot]
		for q: Vector3 in limb[1]:
			line.append(foot+q)
		bark_limb(line,limb[0],float(limb[0])*.24,.12,.30)
		canopy(line,limb[0],11,1.6,.44,2)
	# 숲 계단을 덮은 어두운 상록수. 석축 위와 계단 오른쪽에 선다.
	for q: Array in [[wood_spot(3.2,-2.0),4.4,.16],[wood_spot(6.0,-2.1),5.6,.15],[wood_spot(2.8,2.6),5.4,.15],[wood_spot(5.6,2.9),5.8,.17],[wood_spot(8.9,.3),5.0,.15],[way_spot(24.3,2.8),4.6,.13],[way_spot(27.6,2.7),4.4,.13]]:
		var at_foot := at_world(q[0],soil_y(q[0])-.2)
		var tall: float = q[1]
		var line := [at_foot]
		for k in 5:
			line.append(at_foot+Vector3(.22*sin(k*1.9+tall*7.),tall*(k+1)/5.,.22*cos(k*2.3+tall*5.)))
		bark_limb(line,q[2],float(q[2])*.35,.2,.24)
		canopy(line,q[2],22,2.0,.30)

## 가지 하나에서 갈라져 나온 잔가지와 잎. 굵은 가지는 드러내고, 잎은 잔가지 끝 쪽에만 얹어 사이로 하늘이 비치게 한다.
func canopy(line: Array,thick: float,count: int,reach: float,start: float,sprays := 3) -> void:
	for k in count:
		var t := start+(1.-start)*(k+.5)/count
		var from := along_line(line,t)
		var a := k*2.39996+thick*70.
		var long := lerpf(reach,reach*.5,t)*dice.randf_range(.75,1.2)
		var out := Vector3(cos(a),0,sin(a))
		var tip := from+out*long+Vector3.UP*long*dice.randf_range(.10,.55)
		var under := Vector2(tip.x,-tip.z)
		var near := along_path(fork.low,under)
		# 길을 걷는 눈높이에는 가지를 내지 않는다.
		if absf(near.z)<2.4 and tip.y<near.x+2.7:
			continue
		var side := out.cross(Vector3.UP)*dice.randf_range(-.22,.22)*long
		var bough := [from,from.lerp(tip,.35)+side*.5+Vector3.UP*long*.06,from.lerp(tip,.7)+side,tip]
		var r := lerpf(thick*.20,.010,t)
		gear.pipe(bough.slice(0,3),r,"54493b",false,7)
		gear.pipe(bough.slice(2),r*.6,"4d4437",false,6)
		var twigs := 6
		for m in twigs:
			var at_twig := along_line(bough,lerpf(.38,1.,float(m)/(twigs-1)))
			var turn := (1. if m%2 else -1.)*dice.randf_range(.5,1.05)*(0. if m==twigs-1 else 1.)
			var way := (out.rotated(Vector3.UP,turn)+Vector3.UP*dice.randf_range(-.10,.35)).normalized()
			var size := dice.randf_range(.42,.68)
			gear.pipe([at_twig,at_twig+way*size*.6],.0045,"4d4437",false,5)
			for leaf in sprays:
				spray(at_twig+way*size*(.10+.38*leaf),way.rotated(Vector3.UP,[-.55,.55,0.][leaf]),size*[.85,.85,1.][leaf],lerpf(.55,1.,float(m)/twigs))

## 잔가지 한 장. 가운데 줄기에서 양쪽으로 살짝 꺾이고 끝이 처진다.
func spray(root: Vector3,way: Vector3,long: float,open: float) -> void:
	if not foliage:
		foliage = SurfaceTool.new()
		foliage.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := way.cross(Vector3.UP)
	side = (side.normalized() if side.length()>.05 else Vector3.RIGHT).rotated(way,dice.randf_range(-.6,.6))
	var top := side.cross(way)
	var cell := Vector2(dice.randi()%2,dice.randi()%2)*.5
	var hue := dice.randf()
	var put := func(q: Vector2) -> void:
		foliage.set_color(Color(lerpf(.6,1.,open),q.y*.8,hue))
		foliage.set_normal((top+way*.25+side*q.x*.3+Vector3.UP*.3).normalized())
		foliage.set_uv(cell+Vector2(.25+q.x*.245,.495-q.y*.49))
		foliage.add_vertex(root+way*long*q.y+side*long*.5*q.x-top*long*(.10*absf(q.x)+.16*q.y*q.y))
	for sx: float in [-1.,1.]:
		for y: float in [0.,.5]:
			for q: Vector2 in [Vector2(0,y),Vector2(sx,y),Vector2(sx,y+.5),Vector2(0,y),Vector2(sx,y+.5),Vector2(0,y+.5)]:
				put.call(q)

func close_canopy() -> void:
	var node := MeshInstance3D.new()
	node.name = "ShadeCanopy"
	node.mesh = foliage.commit()
	var skin := grove_leaf("shii0")
	# 볕에 누렇게 뜨지 않고 풀빛으로 비치게 한다.
	skin.set_shader_parameter("tint",Color(.98,1.22,1.02))
	node.material_override = skin
	node.visibility_range_end = 160.
	add_child(node)
	foliage = null

## 신사 숲의 잎 재질을 함께 쓴다. 잎마다 기울기와 햇빛 비침이 들어 있다.
func grove_leaf(kind: String) -> ShaderMaterial:
	var grove := HareGrove.new()
	var skin := grove.skins(kind)[1]
	grove.free()
	return skin

## 아래쪽 옹벽 위의 향나무. 불꽃처럼 비틀려 치솟은 가지 뭉치가 담 위까지 빽빽하고, 길 위로도 뻗는다.
func junipers() -> void:
	var plumes := {}
	for i in 13:
		var back := i%2
		var u := .9+i*.74
		var p := way_spot(u,2.05+1.35*back+.25*sin(i*2.1))
		var foot := at_world(p,maxf(soil_y(p),bank_top(u)-.1)-.15)
		var tall := 5.2+1.5*back+.8*sin(i*1.7)
		var lane := (way_spot(u,0.)-way_spot(u,1.)).normalized()
		var toward := Vector3(lane.x,0,-lane.y)
		bark_limb([foot,foot+Vector3(.08,tall*.4,.05),foot+toward*.25+Vector3(-.05,tall*.85,.0)],.10,.02,.15,.22)
		for k in 170:
			var t := (k+.5)/170.
			var y := lerpf(.10,1.,t)*tall
			var a := k*2.39996+i
			var out := Vector3(cos(a),0,sin(a))
			# 가운데가 부풀고 뭉치마다 들고 나는 윤곽
			var r := (1.35*pow(1.-t,.55)*smoothstep(-.25,.22,t)+.10)*(.78+.30*sin(y*3.1+a*2.+i))
			# 길 위로 늘어진 큰 가지
			var hang := maxf(0.,out.dot(toward))*1.35*smoothstep(.30,.5,t)*(1.-smoothstep(.62,.9,t))*(1. if i>4 else .45)
			var at_leaf := foot+out*(r+hang)+toward*.25*t+Vector3.UP*(y-.35*hang)
			var spot := Vector2(at_leaf.x,-at_leaf.z)
			var near := along_path(fork.low,spot)
			if absf(near.z)<2.1 and at_leaf.y<near.x+2.45:
				continue
			var grow := (out*lerpf(.95,.35,t)+Vector3.UP*lerpf(.75,1.1,t)-Vector3.UP*hang*.45).normalized()
			var size := dice.randf_range(.75,1.25)*lerpf(1.,.72,t)
			var tint: int = dice.randi()%4
			if not plumes.has(tint):
				plumes[tint] = [] as Array[Transform3D]
			var x := grow.cross(Vector3(.3,.1,1.)).normalized()
			plumes[tint].append(Transform3D(Basis(x,grow,x.cross(grow)).rotated(grow,dice.randf()*TAU).scaled(Vector3.ONE*size),at_leaf-grow*size*.45))
		if i%3==0:
			hanging(way_spot(u,1.40),maxf(bank_top(u),way_rise(u)+.7),1.25,lane,95)
	for tint: int in plumes:
		sprig_batch(plume_mesh(tint),plumes[tint],"ShadeJuniper",GeometryInstance3D.SHADOW_CASTING_SETTING_ON)

## 향나무 가지 뭉치 하나. 위로 갈수록 가늘어지는 비틀린 불꽃 모양이다.
func plume_mesh(kind: int) -> Mesh:
	var luck := RandomNumberGenerator.new()
	luck.seed = 330+kind
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 46:
		var t := pow(k/45.,.85)
		var a := k*2.39996+t*2.2
		var out := Vector3(cos(a),0,sin(a))
		var root := out*.13*pow(1.-t,.6)+Vector3.UP*t*.80
		var way := (out*lerpf(.85,.12,t)+Vector3.UP*lerpf(.65,1.2,t)).normalized()
		var side := way.cross(out if absf(way.dot(out))<.98 else Vector3.RIGHT).normalized().rotated(way,luck.randf_range(-.9,.9))
		var long := luck.randf_range(.24,.36)
		var wide := long*.40
		var cell := Vector2(k%2,(k/2)%2)*.5
		var soft := (out*.8+Vector3.UP*.5).normalized()
		for q: Vector2 in [Vector2(-1,0),Vector2(1,0),Vector2(1,1),Vector2(-1,0),Vector2(1,1),Vector2(-1,1)]:
			tool.set_color(Color(lerpf(.45,1.,t),q.y*.5,luck.randf()))
			tool.set_normal((soft+side*q.x*.35).normalized())
			tool.set_uv(cell+Vector2(.25+q.x*.18,.485-q.y*.47))
			tool.add_vertex(root+side*wide*q.x+way*long*q.y)
	var mat := grove_leaf("sugi0")
	mat.set_shader_parameter("tint",[Color(.98,1.16,.86),Color(1.25,1.38,.88),Color(.76,.95,.76),Color(1.65,1.68,.92)][kind])
	mat.set_shader_parameter("glow",.75)
	tool.set_material(mat)
	return tool.commit()

## 담 윗면에서 앞으로 넘어 늘어진 덩굴 한 무더기
func hanging(p: Vector2,top: float,drop: float,out: Vector2,count: int) -> void:
	var along := Vector2(out.y,-out.x)
	for k in count:
		var t := dice.randf()
		var s := dice.randf_range(-.6,.6)*(1.-.5*t)
		vines.put(at_world(p+along*s+out*(.05+.07*sin(t*3.)),top+.08-drop*t*t),Vector3(out.x,.5,-out.y),dice.randf_range(.32,.58),KUDZU_TINTS[dice.randi()%6])

func shade_green() -> void:
	# 석축 위에서 늘어진 덩굴과 갈림 모서리의 풀
	for q: Array in [[28.6,1.1],[26.4,.9],[24.2,1.3],[22.6,.8],[21.3,1.0]]:
		hanging(way_spot(q[0],1.42),maxf(bank_top(q[0]),way_rise(q[0])+1.55),q[1],(way_spot(q[0],0.)-way_spot(q[0],1.)).normalized(),75)
	var to_right := (wood_spot(0.,1.)-wood_spot(0.,0.)).normalized()
	for q: Array in [[1.6,.9],[3.4,1.0],[5.2,.8]]:
		hanging(wood_spot(q[0],-.96),24.08+.16*float(q[0]),q[1],to_right,65)
	# [가운데, 반지름, 포기 수, 솟은 높이]
	for q: Array in [[wood_spot(1.2,1.75),.75,150,.55],[wood_spot(2.8,1.95),.95,200,.7],[wood_spot(4.6,2.1),1.0,190,.75],[wood_spot(6.4,2.1),1.0,160,.8],
		[way_spot(19.35,3.0),.7,130,.6],[way_spot(18.9,4.6),.9,150,1.0],[way_spot(17.4,4.9),1.0,160,1.1],[wood_spot(7.6,0.),.9,120,.9],
		[way_spot(14.2,2.6),.9,130,.7],[way_spot(12.4,2.6),1.0,130,.7],[way_spot(10.5,2.5),1.0,120,.7],
		[way_spot(33.,2.5),1.0,190,1.25],[way_spot(34.8,2.5),1.1,210,1.35],[way_spot(36.6,2.5),1.1,210,1.35],[way_spot(38.1,2.7),.9,150,1.2]]:
		var mid: Vector2 = q[0]
		for k in q[2]:
			var p := mid+Vector2.from_angle(dice.randf()*TAU)*float(q[1])*sqrt(dice.randf())
			if on_floor(p):
				continue
			var far := p.distance_to(mid)/float(q[1])
			var out := Vector3(p.x-mid.x,.55,-(p.y-mid.y))
			vines.put(at_world(p,soil_y(p)+float(q[3])*(1.-far*far)*dice.randf_range(.35,1.)),out,dice.randf_range(.40,.78),KUDZU_TINTS[dice.randi()%6])
	# 길 왼쪽 위 비탈과 창고 뒤를 뒤덮은 칡
	var placed := 0
	var tries := 0
	while placed<1500 and tries<16000:
		tries += 1
		var u := dice.randf_range(24.6,38.4)
		var v := -dice.randf_range(.75,7.6)
		if u<26. and v>-1.4:
			continue
		var p := way_spot(u,v)
		if not Geometry2D.is_point_in_polygon(p,bank_zone):
			continue
		var mound := .10+.55*maxf(0.,.35+wide_noise(at_world(p,0),.5))*smoothstep(.7,1.8,-v)
		vines.put(at_world(p,soil_y(p)+mound*dice.randf()),Vector3(dice.randf_range(-.5,.5),1.,dice.randf_range(-.5,.5)),dice.randf_range(.42,.80),KUDZU_TINTS[dice.randi()%6])
		placed += 1
	for k in 26:
		var u := dice.randf_range(25.,37.5)
		var p := way_spot(u,-dice.randf_range(1.7,6.5))
		var size := dice.randf_range(.45,.95)
		leaf_mass(at_world(p,soil_y(p)+size*.6),Vector3(size,size*.85,size),95,SHADE_LEAF if k%2 else HEDGE,.14,.32)
	# 집터와 창고 사이의 덤불, 난간 밖으로 고개를 내민 가지
	for q: Array in [[19.5,-1.6,.9],[18.6,-2.8,1.0],[19.7,-4.0,1.1],[18.3,-5.2,.9],[19.0,-6.6,1.0]]:
		var p := way_spot(q[0],q[1])
		leaf_mass(at_world(p,YARD+float(q[2])*.7),Vector3.ONE*float(q[2]),230,GLOSS_LEAF,.16,.34)
	for k in 5:
		var p := way_at(17.6+k*.55,-.75,-.6)
		leafy_limb([p,p+Vector3(.05*k,.7,-.03),p+Vector3(.12*sin(k*2.),1.5+.2*(k%3),.10*cos(k*1.7))],.007,"5a4636",42,.30,DRY_VINE if k%2 else GLOSS_LEAF,.14,.27)
	# 돌집 뒤 종려 셋
	for q: Array in [[way_spot(16.1,3.9),1.15,.3],[way_spot(17.3,5.3),1.35,1.9],[way_spot(14.4,3.8),1.0,4.1]]:
		gear.put("school_palm",Transform3D(Basis(Vector3.UP,q[2]).scaled(Vector3.ONE*float(q[1])),at_world(q[0],soil_y(q[0])-.05)))
	# 돌집 뒤 함석 밑을 가린 잡목과 넓은 잎
	for k in 9:
		var p := way_spot(16.95+.05*sin(k*2.),1.75+k*.27)
		var size := .20+.07*sin(k*1.7)
		leaf_mass(at_world(p,fork.niche_level+size*.55),Vector3(size,size*1.1,size),46,GLOSS_LEAF if k%2 else SHADE_LEAF,.13,.27)
	field()

## 난간벽 너머 텃밭. 우거진 풀 사이로 검은 덮개 한 줄과 키 작은 나무 몇 그루가 보인다.
func field() -> void:
	var plot := flat_poly(fork.garden)
	var box := Rect2(plot[0],Vector2.ZERO)
	for p in plot:
		box = box.expand(p)
	var sheet := [way_spot(2.3,-2.6),way_spot(5.7,-2.0)]
	var spots: Array[Array] = [[],[],[],[]]
	for i in 15000:
		var p := box.position+box.size*Vector2(dice.randf(),dice.randf())
		if not Geometry2D.is_point_in_polygon(p,plot):
			continue
		if Geometry2D.get_closest_point_to_segment(p,sheet[0],sheet[1]).distance_to(p)<.17+.05*sin(i):
			continue
		var lush := .62+.55*maxf(-.35,wide_noise(at_world(p,0.),.8))
		var turn := Basis(Vector3.UP,dice.randf()*TAU)*Basis(Vector3.RIGHT,dice.randf_range(-.12,.12))
		spots[i%4].append(Transform3D(turn.scaled(Vector3(1.,lush,1.)*dice.randf_range(.75,1.3)),at_world(p,soil_y(p)-.01)))
	for kind in 4:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 3:
			tuft(tool,Vector3(dice.randf_range(-.06,.06),0,dice.randf_range(-.06,.06)),[.42,.30,.54,.36][kind],.0)
		tool.set_material(grass_skin(kind))
		var items: Array[Transform3D] = []
		items.assign(spots[kind])
		sprig_batch(tool.commit(),items,"ShadeField",GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for k in 9:
		var a: Vector2 = (sheet[0] as Vector2).lerp(sheet[1],k/9.)
		var c: Vector2 = (sheet[0] as Vector2).lerp(sheet[1],(k+1)/9.)
		span(at_world(a,soil_y(a)+.03+.012*sin(k*2.)),at_world(c,soil_y(c)+.03+.012*sin(k*2.+2.)),.32,.02,"202326")
	for q: Array in [[4.9,-3.5,.62],[5.7,-2.9,.48],[5.2,-4.4,.40],[6.1,-1.3,.34],[2.9,-1.6,.30]]:
		var p := way_spot(q[0],q[1])
		var size: float = q[2]
		for k in 3:
			leaf_mass(at_world(p+Vector2.from_angle(k*2.1)*size*.45,soil_y(p)+size*(.75+.25*k)),Vector3(size,size*.8,size)*.75,210,["4f8a35","6da647","3f7a2e","82b557"],.14,.28)

func grass_skin(kind: int) -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.albedo_color = [Color(.62,.80,.48),Color(.72,.86,.50),Color(.55,.74,.44),Color(.80,.86,.52)][kind]
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.roughness = .85
	skin.backlight_enabled = true
	skin.backlight = Color(.20,.28,.08)
	return skin

func shade_litter() -> void:
	dead_leaves()
	needle_carpet()

## 비탈길에 낙엽이 쌓인 정도(0~1). 석축 밑에 띠로 몰리고 그 폭이 들쭉날쭉하며, 발길이 닿는 가운데는 비어 있다(N275 H045, N278 H000).
func lane_heap(u: float,v: float) -> float:
	var at := Vector3(u,0,v)
	var slow := wide_noise(at+Vector3.ONE*9.,.55)
	var rough := wide_noise(at+Vector3.ONE*4.,2.6)
	# 갈림길 어귀에서는 계단에서 흘러내린 잎이 길 안쪽까지 퍼진다.
	var mouth := smoothstep(15.6,17.6,u)*(1.-smoothstep(20.4,21.9,u))
	var wide := maxf(.05,.17+.30*slow+.62*mouth)+.20*rough
	var right := (1.-smoothstep(wide*.35,wide+.10,1.27-v))*lerpf(clampf(.62+1.3*slow,.12,1.),1.,mouth)
	var left := (1.-smoothstep(.02,maxf(.05,.10+.28*slow)+.08,v+.27))*clampf(.35+1.6*wide_noise(at+Vector3.ONE*21.,.8),.0,.8)
	return clampf(maxf(right,left)*(1.+.9*wide_noise(at+Vector3.ONE*2.,5.)),0.,1.)*smoothstep(9.,11.,u)

## 돌계단에 쌓인 정도. 디딤 안쪽 구석과 석축 쪽에 두껍고 앞 모서리는 돌이 드러난다. 단마다 남은 양이 다르다.
func stair_heap(a: float,b: float) -> float:
	var step := floorf(a/.35)
	var deep := a/.35-step
	var at := Vector3(a,0,b)
	var own := fposmod(sin(step*12.9898)*43758.5,1.)
	var shift := wide_noise(at+Vector3(step*3.1,0,0),1.9)
	# 석축 쪽(왼쪽)은 단이 묻힐 만큼, 오른쪽 난간 쪽은 구석에만 남는다.
	var corner := smoothstep(-.25,-.85,b)*.55+smoothstep(.62,.85,b)*.25
	var worn := (1.-smoothstep(.10,.42,absf(b-.18-.15*own)))*.26
	var edge := .16-.60*shift-.35*corner+.34*(own-.5)
	return clampf(smoothstep(edge-.12,edge+.42,deep)*(.74+.45*own)+corner*.65-worn+.55*wide_noise(at+Vector3.ONE*7.,4.),0.,1.) if step>=0. and step<18. else 0.

## 계단 발치와 돌집 앞마당
func yard_heap(u: float,v: float) -> float:
	var at := Vector3(u,0,v)
	return clampf(.80+1.1*wide_noise(at+Vector3.ONE*13.,.9)+.5*wide_noise(at,3.7),0.,1.)*smoothstep(.75,1.25,v)

## 눈에 보이는 길바닥 높이. 걷는 높이에 shade_floor 와 같은 굴곡을 더해야 얇은 잎이 바닥에 묻히지 않는다.
func seen_y(p: Vector2) -> float:
	for row: Dictionary in [fork.low,fork.high]:
		var q := along_path(row,p)
		if absf(q.z)<1.12 and q.y>.001 and q.y<Vector2(row.axis[0][0],row.axis[0][1]).distance_to(Vector2(row.axis[-1][0],row.axis[-1][1]))-.02:
			return q.x+(end_tilt(p) if row==fork.high else 0.)+roll(at_world(p,q.x))+.03*smoothstep(.85,1.15,absf(q.z))
	var y := float(level_of.call(Vector2(p.x,-p.y)))
	return y+maxf(0.,roll(at_world(p,y)))

## 잎이 놓일 수 있는 자리의 높이. 길 밖이면 NAN 이다.
func leaf_floor(p: Vector2) -> float:
	return seen_y(p) if on_floor(p) else NAN

## 향나무 밑의 주황색 마른 잎. 길 오른쪽과 금을 따라 융단처럼 뭉쳐 있고 가운데는 비어 있다(N302 H000·H045).
func needle_heap(u: float,v: float) -> float:
	var at := Vector3(u,0,v)
	var slow := wide_noise(at+Vector3.ONE*31.,.5)
	var wide := maxf(.10,.42+.95*slow)+.30*wide_noise(at+Vector3.ONE*3.,2.2)
	var drift := 1.-smoothstep(wide*.45,wide+.12,1.27-v)
	# 길 가운데에 따로 떨어진 작은 무더기
	var lump := smoothstep(.20,.36,wide_noise(at+Vector3.ONE*17.,1.1))*.8
	return clampf(maxf(drift,lump)*(1.+.8*wide_noise(at,6.)),0.,1.)*smoothstep(12.4,10.2,u)

func needle_carpet() -> void:
	var carpet := HareFallenLeaves.new(302)
	add_child(carpet)
	carpet.bed("Needles",way_spot,needle_heap,leaf_floor,Vector2(1.,-.28),Vector2(12.4,1.28),.1,HareFallenLeaves.mould("a8744a","5e3d28",4.5))
	for i in 26000:
		var u := dice.randf_range(1.,12.3)
		var v := dice.randf_range(-.26,1.27)
		var heap := needle_heap(u,v)
		if dice.randf()>.012+heap*heap*.9:
			continue
		var p := way_spot(u,v)
		if not on_floor(p):
			continue
		var y := seen_y(p)+.004
		sprig(at_world(p,y+.010+.022*heap*dice.randf()),Vector3(dice.randf_range(-.3,.3),1.,dice.randf_range(-.3,.3)),dice.randf()*TAU,dice.randf_range(.035,.10),["b8713d","9a5a33","c68950","7a472d","8b6a4c"][dice.randi()%5])

## 석축 밑과 돌계단에 수북이 쌓인 마른 잎(N278 H045·H090). 잎마다 말린 모양이 다르고, 벽 쪽으로 갈수록 겹겹이 높아진다.
func dead_leaves() -> void:
	var pile := HareFallenLeaves.new(278)
	add_child(pile)
	var skin := HareFallenLeaves.mould("8f7a62","33281f",1.9)
	for part: Array in [["Lane",way_spot,lane_heap,Vector2(9.,-.28),Vector2(26.2,1.28),.1],["High",way_spot,lane_heap,Vector2(26.2,-.28),Vector2(38.,1.28),.07],
			["Stair",wood_spot,stair_heap,Vector2(0.,-.84),Vector2(6.3,.84),.05],["Yard",way_spot,yard_heap,Vector2(16.7,.75),Vector2(20.9,4.),.1]]:
		pile.bed("Mould"+str(part[0]),part[1],part[2],leaf_floor,part[3],part[4],part[5],skin)
	pile.scatter(9000,way_spot,lane_heap,leaf_floor,Vector2(9.2,-.27),Vector2(37.8,1.27),.008)
	pile.scatter(6000,way_spot,lane_heap,leaf_floor,Vector2(15.8,-.27),Vector2(22.,1.27),.008)
	pile.scatter(24000,wood_spot,stair_heap,leaf_floor,Vector2(0.,-.84),Vector2(6.3,.84),.01)
	pile.scatter(6500,way_spot,yard_heap,leaf_floor,Vector2(16.8,.8),Vector2(20.9,4.),0.)
	pile.finish()
	# 돌 틈에서 올라온 풀. 단마다가 아니라 구석 몇 군데에만 난다.
	for q: Array in [[.58,.42,.20],[1.00,.30,.17],[1.33,-.08,.15],[2.04,.52,.26],[2.40,-.70,.34],[2.74,.60,.17],[3.10,.10,.24],[3.80,.60,.20],[4.50,-.68,.30],[5.55,.25,.22]]:
		var p := wood_spot(q[0],q[1])
		var y := float(level_of.call(Vector2(p.x,-p.y)))
		if is_finite(y):
			leaf_mass(at_world(p,y+.10),Vector3(q[2],float(q[2])*.7,float(q[2])*.6),70,["5c8f36","7aa844","4b7a30","93b557"],.09,.17)
