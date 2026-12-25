extends "res://world/districts/east/ShrineCorner.gd"
## 신사 북동쪽 골목에서 동쪽으로 이어지는 길. N033·N032·N031·N030·N028 사진에서 읽었다. 높이와 폭은 추정이다.
## 북쪽은 석축과 골판 울타리, 그 사이로 돌계단 둘. 남쪽은 녹슨 울타리 너머 낮은 기와집, 회벽 이층집, 붉은 골함석 집이다.
## 자리는 tools/world/corner_east.py와 같다.
const EAST_MID := [Vector2(321.8,251.1),Vector2(323.5,251.65),Vector2(325.,252.0),Vector2(326.4,252.45),Vector2(327.8,253.0),Vector2(329.2,253.6),Vector2(330.6,254.05),Vector2(332.,254.4),Vector2(333.5,254.7),Vector2(334.9,255.0),Vector2(336.4,255.4),Vector2(337.8,255.8),Vector2(339.2,256.15),Vector2(340.7,256.5),Vector2(342.2,256.7),Vector2(343.7,256.9),Vector2(345.2,257.1),Vector2(346.7,257.3),Vector2(348.2,257.5)]
const EAST_AT := [321.8,326.,328.,332.,336.,340.,344.,348.4]
const EAST_Y := [23.60,23.66,23.55,23.37,23.42,23.42,23.27,23.54]
const LOW_AT := Vector2(317.69,230.34)
const LOW_U := Vector2(.975,.2235)
const LOW_V := Vector2(-.2235,.975)
# 삭은 골함석. UV는 미터이고 세로는 윗변에서 내려온 거리다. 못 자리에서 녹물이 흐르고 윗변에는 아연이 희끗하게 남는다.
const RUST_SKIN := """
shader_type spatial;
render_mode cull_disabled;
float chance(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float drift(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(chance(i),chance(i+vec2(1,0)),f.x),mix(chance(i+vec2(0,1)),chance(i+vec2(1,1)),f.x),f.y); }
void fragment(){
	vec2 at=UV+vec2(COLOR.g*37.,0.);
	float near=1.-smoothstep(.006,.030,fwidth(UV.x));
	float broad=drift(at*vec2(2.3,.9));
	float run=drift(vec2(at.x*30.,at.y*1.1));
	float grain=mix(.5,drift(at*vec2(160.,120.)),1.-smoothstep(.002,.008,fwidth(UV.x)));
	vec3 rust=mix(vec3(.078,.036,.028),vec3(.178,.072,.042),clamp(broad*.75+run*.35-.05,0.,1.));
	// 골마다 녹의 색이 달라 주황 줄과 검은 줄이 번갈아 선다. 줄은 위아래로 끊긴다.
	float rib=floor(at.x/.063);
	float streak=drift(vec2(at.x*19.,at.y*.9+chance(vec2(rib,3.))*2.));
	rust=mix(rust,vec3(.270,.108,.046),smoothstep(.48,.78,streak)*(.50+.50*broad));
	rust=mix(rust,vec3(.046,.026,.024),smoothstep(.40,.16,streak)*.62*near);
	// 넓게는 붉은 기가 빠진 잿빛 자리가 있다
	rust=mix(rust,vec3(dot(rust,vec3(.3,.5,.2)))*vec3(1.22,.98,.90),.12+.30*drift(at*vec2(.9,.5)+4.));
	rust*=.80+.40*grain;
	float groove=.5-.5*cos(UV.x/.063*TAU);
	rust*=1.-.30*groove*near;
	float below=smoothstep(.25,1.,UV.y/2.2);
	rust=mix(rust,vec3(.080,.043,.034),below*.35);
	for(int r=0;r<3;r++){
		float row=.10+float(r)*.86;
		float cell=floor(UV.x/.189);
		vec2 nail=vec2((cell+.5)*.189-UV.x,UV.y-row);
		float trail=smoothstep(.016,.0,abs(nail.x))*step(0.,nail.y)*exp(-nail.y*(4.+9.*chance(vec2(cell,row))));
		rust=mix(rust,vec3(.050,.016,.011),trail*.75*near);
		rust=mix(rust,vec3(.16,.13,.12),smoothstep(.0085,.0060,length(nail))*near);
	}
	float zinc=smoothstep(.76,.84,drift(at*vec2(31.,8.))*.8+grain*.2)*smoothstep(.42,.05,UV.y);
	rust=mix(rust,vec3(.30,.27,.24),zinc*.55);
	rust*=COLOR.r;
	// 녹이 얇고 칠이 남은 자리는 골 등성이를 따라 하늘빛이 번들거리고, 녹이 두껍게 인 자리는 비치지 않는다.
	float film=smoothstep(.30,.62,drift(at*vec2(5.3,1.3)+9.)*.65+drift(vec2(at.x*44.,at.y*2.3))*.35)*(1.-below*.55);
	float ridge=1.-groove*near;
	film*=.45+.55*ridge;
	rust=mix(rust,rust*1.10+vec3(.012,.008,.008),film);
	rust+=vec3(.060,.040,.036)*film*pow(ridge,6.)*near;
	ALBEDO=OUTPUT_IS_SRGB?pow(rust,vec3(1./2.2)):rust;
	ROUGHNESS=mix(.84,.24,film)+.10*(grain-.5);
	SPECULAR=mix(.25,1.,film);
	METALLIC=.34*film;
}
"""
const CURTAIN := """
shader_type spatial;
render_mode cull_disabled;
// 짙은 남색 천의 옅은 세로 주름. 폭이 다른 물결을 겹치고 아래로 갈수록 조금 벌어진다.
void fragment(){
	float x=UV.x+.012*sin(UV.y*2.1+UV.x*5.);
	float fold=.5+.22*sin(x*41.+1.3*sin(x*7.))+.16*sin(x*67.+2.)+.12*sin(x*17.+.6);
	vec3 cloth=mix(vec3(.008,.020,.036),vec3(.019,.043,.066),clamp(fold,0.,1.));
	// 위쪽은 이마벽 그늘에 들고 유리 먼지가 고르게 덮는다.
	cloth=mix(cloth,vec3(.045,.066,.078),.14+.10*UV.y);
	ALBEDO=OUTPUT_IS_SRGB?pow(cloth,vec3(1./2.2)):cloth;
	// 유리 두 겹의 비침. 건너편 석축과 하늘이 옅게 비친다.
	ROUGHNESS=.05;
	SPECULAR=.42;
}
"""
const SAPLING := ["5d7f3b","76964c","4b6b31"]
# 사진의 은빛 기와는 볕에서도 푸른빛 도는 짙은 회색이다.
const SLATE_TILE := Color(.128,.166,.212)
const BOARD_DARK := "6#2e241c"

# "x#색"은 하늘이 비치는 창유리다.
func part_material(tint: String) -> Material:
	if tint.begins_with("x#"):
		var pane := StandardMaterial3D.new()
		pane.albedo_color = Color(tint.get_slice("#",1))
		pane.roughness = .03
		pane.metallic_specular = 1.
		return pane
	return super.part_material(tint)

func build_east(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 33
	gear = HareStreetProps.new()
	gear.name = "EastGear"
	add_child(gear)
	east_paving()
	east_walls()
	close("EastWall_")
	east_steps()
	close("EastSteps_")
	east_fences()
	close("EastFence_")
	frame(Vector3(LOW_AT.x,0,-LOW_AT.y),Vector3(LOW_U.x,0,-LOW_U.y))
	low_house()
	close("EastLow_")
	frame(Vector3(340.63,0,-254.26),Vector3(-.9756,0,.2195))
	mortar_house()
	close("EastMortar_")
	frame(Vector3(348.75,0,-256.19),Vector3(-.973,0,.231))
	red_shop()
	frame(Vector3(342.57,0,-245.45),Vector3(-.215,0,-.977))
	tall_gable()
	# 이층집의 서쪽 면. 낮은 지붕 위로 올라선 짙은 판자벽이다.
	frame(Vector3(332.63,0,-252.46),Vector3(.209,0,.978))
	b(4.63,25.25,.05,9.27,6.1,.10,BOARD_DARK)
	for i in 20:
		b(4.63,28.3+(i+.5)*.105,.05,9.27*(1.-(i+.8)/20.),.11,.10,BOARD_DARK)
	b(4.63,28.0,.12,9.27,.07,.06,"4d3a2d")
	close("EastRed_")
	wall = Transform3D.IDENTITY
	sapling()
	var shapes := {}
	for tint: String in SAPLING:
		shapes[tint] = "leaf"
	finish_cards("EastLeaves",60.,shapes)
	finish_tubes(tubes,12)
	gear.finish()
	close("EastSmall_")

func east_y(x: float) -> float:
	for i in EAST_AT.size()-1:
		if x<=EAST_AT[i+1]:
			return lerpf(EAST_Y[i],EAST_Y[i+1],clampf((x-EAST_AT[i])/(EAST_AT[i+1]-EAST_AT[i]),0.,1.))
	return EAST_Y[-1]

# 가운데 선에서 북쪽으로 d만큼 옮긴 점들. from~to는 EAST_MID의 번호다.
func shifted(d: float,from: int,to: int) -> Array:
	var line := []
	for i in range(from,to+1):
		var u: Vector2 = (EAST_MID[mini(i+1,EAST_MID.size()-1)]-EAST_MID[maxi(i-1,0)]).normalized()
		line.append(EAST_MID[i]+Vector2(-u.y,u.x)*d)
	return line

func over(line: Array,rise: float) -> Array:
	return line.map(func(p: Vector2) -> float: return east_y(p.x)+rise)

func coping(line: Array,rise: float,wide: float,tall: float,tint := "s#a29e92") -> void:
	for i in line.size()-1:
		span(Vector3(line[i].x,east_y(line[i].x)+rise,-line[i].y),Vector3(line[i+1].x,east_y(line[i+1].x)+rise,-line[i+1].y),wide,tall,tint)

func quad3(a: Vector2,c: Vector2,d: Vector2,e: Vector2,rise: float) -> Array:
	var cell := []
	for p: Vector2 in [a,c,d,e]:
		cell.append([Vector3(p.x,east_y(p.x)+rise,-p.y),p*.46])
	return cell

func east_paving() -> void:
	var rows := []
	var south := shifted(-.80,0,18)
	var north := shifted(.80,0,18)
	# 서쪽 바닥(ShrineCorner.gd)의 끝선에 맞춘다.
	south[0] = Vector2(321.8,along(TURN_SOUTH,321.8)+.16)
	north[0] = Vector2(321.8,along(TURN_NORTH,321.8)-.16)
	var run := 0.
	for i in south.size()-1:
		var cell := quad3(south[i],south[i+1],north[i+1],north[i],.03)
		var next: float = run+EAST_MID[i].distance_to(EAST_MID[i+1])
		for k in 4:
			cell[k][1] = Vector2(run if k in [0,3] else next,0. if k<2 else south[i+(1 if k==2 else 0)].distance_to(north[i+(1 if k==2 else 0)]))
		rows.append(cell)
		run = next
	# 두 계단 사이의 오목한 자리
	rows.append([[Vector3(330.35,23.46,-254.75),Vector2(0,0)],[Vector3(333.35,23.42,-255.3),Vector2(3.05,0)],[Vector3(332.9,23.42,-256.5),Vector2(3.05,1.25)],[Vector3(329.9,23.46,-255.75),Vector2(0,1.05)]])
	HareLaneTiles.lay(self,rows.slice(0,-1),grain,"EastTilesA")
	HareLaneTiles.lay(self,rows.slice(-1),grain,"EastTilesB")
	for item: Array in [[-.86,.16,"s#66675a"],[.90,.22,"s#5b594e"]]:
		var line := shifted(item[0],0,18)
		for i in line.size()-1:
			span(Vector3(line[i].x,east_y(line[i].x)-.10,-line[i].y),Vector3(line[i+1].x,east_y(line[i+1].x)-.10,-line[i+1].y),item[1],.26,item[2])
	# 길 밑과 집 앞의 빈 곳을 메운다.
	for i in range(0,18,3):
		var s := shifted(-1.9,i,i+3)
		var n := shifted(.9,i,i+3)
		n.reverse()
		prism(s+n,21.0,minf(east_y(s[0].x),east_y(s[-1].x))-.13,"s#6b6860")
	shop_apron()
	grate(Vector3(340.0,east_y(340.)+.05,-256.2),Vector2(-.25,.97),Vector2(.8,.38))

# 붉은 가게와 회벽 집 앞의 시멘트 바닥. 걷는 땅을 그대로 덮어 발 높이가 달라지지 않는다.
func shop_apron() -> void:
	var cells := []
	for i in range(13,18):
		for k in 4:
			for j in 6:
				var cell := []
				for corner: Vector2 in [Vector2(k,j),Vector2(k+1,j),Vector2(k+1,j+1),Vector2(k,j+1)]:
					var lane: Vector2 = shifted(-.93,i,i)[0].lerp(shifted(-.93,i+1,i+1)[0],corner.x/4.)
					var house: Vector2 = shifted(-2.25,i,i)[0].lerp(shifted(-2.25,i+1,i+1)[0],corner.x/4.)
					var p := lane.lerp(house,corner.y/6.)
					var y: float = level_of.call(Vector2(p.x,-p.y))
					if not is_finite(y) or absf(y-east_y(p.x))>.8:
						y = east_y(p.x)-.05
					cell.append([Vector3(p.x,y+.035,-p.y),p*.6])
				cells.append(cell)
	floor_sheet(cells,"EastApron")

func east_walls() -> void:
	# 서쪽: 큰 화강암
	var a := [Vector2(321.30,251.88)]+shifted(.92,1,4)+[Vector2(327.2,254.25),Vector2(326.95,254.9)]
	cut_stones(a,over(a,-.12),over(a,1.82),.14,31,"EastStonesA")
	cement_cap(a,over(a,1.79),.12,.24,"EastCapA")
	# 가운데: 계단 뒤의 노란 막돌. 위에는 시멘트를 얹었다.
	var m := shifted(1.83,4,9)
	cut_stones(m,over(m,-.12),over(m,2.45),.16,32,"EastStonesB",[],true)
	coping(shifted(1.98,4,9),2.55,.30,.22,"s#918e84")
	# 동쪽 마당 뒤와 앞
	# 뒤 석축은 윗집으로 오르는 돌계단 자리(10~11번)만 트여 있다.
	for part: Array in [[9,10],[11,12]]:
		var back := shifted(2.32,part[0],part[1])
		cut_stones(back,back.map(func(_p: Vector2) -> float: return 24.45),back.map(func(_p: Vector2) -> float: return 25.33),.05,41+part[0],"EastStonesC%d" % part[0])
	var ending := [shifted(2.34,12,12)[0],shifted(1.02,12,12)[0]]
	cut_stones(ending,[24.45,24.45],[25.12,25.12],.02,47,"EastStonesF")
	var front := shifted(.92,8,12)
	# 갓 없이 큰 막돌이 마당보다 한 뼘 솟아 윗선이 들쭉날쭉하다(N030).
	var rough_edge := []
	for i in front.size()-1:
		for k in 3:
			rough_edge.append((front[i] as Vector2).lerp(front[i+1],k/3.))
	rough_edge.append(front[-1])
	var crest := []
	for i in rough_edge.size():
		crest.append(east_y(rough_edge[i].x)+1.34+.11*sin(i*2.1)+.05*sin(i*5.3))
	cut_stones(rough_edge,over(rough_edge,-.12),crest,.12,33,"EastStonesD",[],false,false,true)
	# 돌과 마당 바닥 사이를 메운 흙
	var fill := shifted(1.04,9,12)
	for i in fill.size()-1:
		var from: Vector2 = fill[i]
		var to: Vector2 = fill[i+1]
		piece(Vector3((from.x+to.x)*.5,24.52,-(from.y+to.y)*.5),Vector3(from.distance_to(to)+.04,.24,.26),"s#5f5b4c",turn_of(from,to))
	# 돌계단 위 마당의 시멘트 바닥
	var deck_in := shifted(.98,9,12)
	var deck_out := shifted(2.36,9,12)
	var cells := []
	for i in deck_in.size()-1:
		var cell := []
		for p: Vector2 in [deck_in[i],deck_in[i+1],deck_out[i+1],deck_out[i]]:
			cell.append([Vector3(p.x,24.574,-p.y),p*.6])
		cells.append(cell)
	floor_sheet(cells,"EastDeck")
	var c := shifted(.92,12,14)
	cut_stones(c,over(c,-.12),over(c,1.93),.14,37,"EastStonesE")
	cement_cap(c,over(c,1.90),.12,.24,"EastCapE")
	# 쪽문 앞은 갓이 없고, 그 동쪽은 돌만으로 어른 키를 훌쩍 넘는다. 이음매 없이 한 줄로 쌓고 윗선만 오른다.
	var gate_part := shifted(.92,14,17)
	var bend: Vector2 = gate_part[1].lerp(gate_part[2],.70)
	gate_part.insert(2,bend)
	var rises := [2.34,2.34,2.36,2.56,2.62]
	var tops := []
	for i in gate_part.size():
		tops.append(east_y(gate_part[i].x)+rises[i])
	cut_stones(gate_part,over(gate_part,-.12),tops,.14,38,"EastStonesF",[],false,true)
	# 윗선이 오르는 자리에 얹은 잔돌과 손으로 바른 시멘트
	cement_cap(gate_part.slice(1,4),[tops[1]-.03,tops[2]-.03,tops[3]-.03],.09,.30,"EastCapG")
	# 석축 끝 너머 돌담 위로 맨 비탈이 보이던 자리의 떨기. 높이는 구운 땅에서 읽었다.
	var bushes: Array[Transform3D] = []
	for p: Vector3 in [Vector3(355.73,27.96,-263.45),Vector3(352.86,25.62,-260.37),Vector3(352.08,28.17,-262.97),Vector3(355.17,27.96,-266.18),Vector3(351.13,27.86,-263.93),Vector3(354.8,27.81,-261.34),Vector3(351.26,25.55,-261.49),Vector3(352.79,27.91,-264.84),Vector3(354.68,27.89,-265.19),Vector3(356.16,27.92,-262.08),Vector3(356.35,27.66,-261.21),Vector3(353.6,27.97,-262.12),Vector3(354.05,26.66,-260.64),Vector3(350.2,25.54,-264.65),Vector3(354.0,27.91,-266.29),Vector3(355.6,27.9,-264.97),Vector3(350.5,26.87,-265.47),Vector3(350.5,25.88,-263.18),Vector3(353.85,27.87,-264.09),Vector3(354.56,27.97,-263.02),Vector3(352.06,27.94,-261.98),Vector3(352.2,28.13,-264.06),Vector3(351.56,25.58,-260.64),Vector3(353.38,27.86,-265.63),Vector3(353.47,27.93,-263.31),Vector3(352.47,27.92,-265.93),Vector3(357.4,26.1,-260.93),Vector3(350.27,26.49,-266.45),Vector3(351.93,27.94,-265.06),Vector3(351.56,28.06,-266.44),Vector3(355.07,27.98,-262.32),Vector3(355.24,27.91,-264.19),Vector3(355.0,25.3,-260.16),Vector3(357.18,27.77,-262.12),Vector3(351.24,27.07,-262.38)]:
		# 한 뿌리에서 여덟 가지가 부채처럼 벌어져 둥근 떨기가 된다.
		for k in 8:
			var way := k*TAU/8.+dice.randf()*.6
			var lean := Vector3(cos(way),0,sin(way))
			var turned := Basis(lean.cross(Vector3.UP).normalized(),-dice.randf_range(.25,1.05))*Basis(Vector3.UP,dice.randf()*TAU)
			bushes.append(Transform3D(turned.scaled(Vector3.ONE*dice.randf_range(1.6,2.6)),p+lean*dice.randf_range(.05,.45)+Vector3.DOWN*.05))
	HareBrush.scatter(self,"evergreen",bushes,60.,12.)
	prism([Vector2(326.6,254.0),Vector2(327.35,253.95),Vector2(328.6,254.35),Vector2(328.2,255.5),Vector2(326.4,254.9)],21.6,24.9,"s#6b6860")
	# 석축 뒤의 흙
	var fills := [[shifted(.96,0,4),shifted(3.1,0,4),25.32],[shifted(2.0,4,9),shifted(3.0,4,9),25.75],[shifted(2.36,9,10),shifted(3.2,9,10),25.3],[shifted(2.36,11,12),shifted(3.2,11,12),25.3],[shifted(3.02,10,11),shifted(3.4,10,11),25.24],[shifted(.96,12,17),shifted(3.2,12,17),25.12],[[Vector2(345.02,258.08),shifted(.98,16,16)[0],shifted(.98,17,17)[0]],[Vector2(344.75,259.6),shifted(3.2,16,16)[0],shifted(3.2,17,17)[0]],25.8],[shifted(.96,9,12),shifted(2.34,9,12),24.53]]
	for item: Array in fills:
		var far: Array = item[1].duplicate()
		far.reverse()
		prism(item[0]+far,21.6,item[2],"s#8f8b80" if item[2]<24.6 or (item[2]>25.2 and item[2]<25.31) else "s#5f5b45")

func floor_sheet(cells: Array,title: String) -> void:
	var rows := []
	for cell: Array in cells:
		rows.append([cell.map(func(v: Array) -> Vector3: return v[0]),cell.map(func(v: Array) -> Vector2: return v[1]),cell.map(func(_v: Array) -> Color: return Color(.40,.39,.37))])
	var skin := cement_skin(1.6)
	skin.vertex_color_use_as_albedo = true
	sheet(rows,skin,title)

# 한 계단: 발치, 오르는 쪽, 단 수, 아래와 위 높이, 참 길이
func stone_flight(foot: Vector2,up: Vector2,count: int,low: float,top: float,rest: float) -> void:
	var across := Vector2(up.y,-up.x)
	var turn := turn_of(Vector2.ZERO,across)
	var rise := (top-low)/count
	for k in range(1,count+1):
		var y := low+rise*k
		var long := .30 if k<count else rest
		var p := foot+up*((k-1)*.30+long*.5)
		piece(Vector3(p.x,y-.62,-p.y),Vector3(1.0,1.0,long+.02),"s#6f6858",turn)
		# 한 단은 크기와 놓인 각도가 조금씩 다른 화강암 두 장이다. 발 높이는 그대로 둔다.
		var cut := [.36,.62,.50,.44][k%4] as float
		for part: Array in [[-.51,-.51+1.02*cut],[-.51+1.02*cut,.51]]:
			var q: Vector2 = p+across*((part[0]+part[1])*.5)+up*(.024+.008*sin(k*2.3+part[0]*5.))
			var skew := turn*Basis(Vector3.UP,.022*sin(k*3.1+part[1]*7.))
			piece(Vector3(q.x,y-.016-rise*.52,-q.y),Vector3(part[1]-part[0]-.010,rise*1.04,long+.03),["s#7d7364","s#6f675a","s#857b69","s#756e61"][(k*3+int(part[0]>-.5))%4],skew)

	# 오래 밟혀 모가 닳은 화강암 디딤면을 덧씌운다.
	var worn := WornSteps.new(int(foot.x*7.))
	worn.wander = .035
	worn.grime = .55
	var left := -across*.495
	var right := across*.495
	var bend := foot+up*(count-1)*.30
	var last := bend+up*rest
	worn.run([foot+right,foot+left],low-.018,[[bend+right,bend+left,count-1,top-rise-.018],[last+right,last+left,1,top-.018]])
	var node := MeshInstance3D.new()
	node.name = "EastWornSteps"
	node.mesh = worn.mesh()
	var skin := scan_skin("step_granite",1.5,1.0,"a0968a")
	if not skin:
		skin = gen("p_stone_grain",1.4,true,"a79c8a")
		skin.vertex_color_use_as_albedo = true
	node.material_override = skin
	add_child(node)

# 디딤돌 안쪽 틈에 난 작은 풀
func step_weeds(foot: Vector2,up: Vector2,count: int,low: float,top: float) -> void:
	var across := Vector2(up.y,-up.x)
	for k: int in [1,2,3,5,6]:
		var p := foot+up*(k*.30-.05)-across*(.36+.05*sin(k*4.))*signf(across.y)*-1.
		var at := Vector3(p.x,low+(top-low)/count*k,-p.y)
		for i in 16:
			var turn := Basis.from_euler(Vector3(dice.randf_range(-1.2,-.2),dice.randf()*TAU,0))
			card(at+Vector3(dice.randf_range(-.09,.09),dice.randf_range(.01,.07),dice.randf_range(-.07,.07)),Vector3(.022,.045,.006),SAPLING[i%3],turn)

func east_steps() -> void:
	var foot := Vector2(330.50,255.42)
	var up := Vector2(-.940,-.341)
	stone_flight(foot,up,8,23.42,25.34,.95)
	var skirt := [foot+up*3.3+Vector2(.341,-.940)*.52,foot+up*1.6+Vector2(.341,-.940)*.52,foot+up*.0+Vector2(.341,-.940)*.52]
	granite(skirt,[23.4,23.4,23.3],[25.36,24.72,23.72],-1.,.05,3,"EastSkirtA")
	var a := foot+Vector2(.341,-.940)*.40
	var c := a+up*2.5
	gear.pipe([Vector3(a.x,23.5,-a.y),Vector3(a.x,24.55,-a.y),Vector3(c.x,26.28,-c.y),Vector3(c.x,25.3,-c.y)],.020,"34363a",false)
	step_weeds(foot,up,8,23.42,25.34)
	foot = Vector2(332.62,255.86)
	up = Vector2(.968,.252)
	stone_flight(foot,up,5,23.37,24.57,1.0)
	a = foot+up*.1+Vector2(.252,-.968)*.44
	c = foot+up*1.6+Vector2(.252,-.968)*.44
	var line := [Vector3(a.x,24.35,-a.y),Vector3(c.x,25.42,-c.y)]
	gear.pipe([Vector3(a.x,23.45,-a.y),line[0],line[1]],.022,"3c3a38",false)
	var rail := shifted(.92,9,12)
	var tops := [line[1]]
	for p: Vector2 in rail:
		tops.append(Vector3(p.x,east_y(p.x)+1.98,-p.y))
		gear.pipe([Vector3(p.x,east_y(p.x)+1.2,-p.y),Vector3(p.x,east_y(p.x)+1.98,-p.y)],.02,"3c3a38",false)
	gear.pipe(tops,.022,"3c3a38",false)
	# 마당에서 윗집으로 오르는 넓은 돌 세 단
	var at := Vector2(337.2,257.95)
	var turn := turn_of(Vector2.ZERO,Vector2(.966,.26))
	var edge := shifted(2.24,10,11)
	var spin := turn_of(edge[0],edge[1])
	var deep: Vector2 = (shifted(3.24,10,11)[0]-edge[0])
	for k in 3:
		var mid: Vector2 = (edge[0]+edge[1])*.5+deep*(.15+k*.29)
		var top := 24.79+k*.22
		# 단마다 크기가 다른 돌 둘
		var part := [.58,.42,.64][k] as float
		var long: float = edge[0].distance_to(edge[1])
		for half in 2:
			var w := long*(part if half==0 else 1.-part)
			var x := (-long*.5+w*.5) if half==0 else (long*.5-w*.5)
			piece(Vector3(mid.x,top-.13,-mid.y)+spin.x*x*signf(spin.x.x),Vector3(w-.012,.26,.32),["s#8d887c","s#7f7b70","s#969084"][(k+half)%3],spin)
	# 윗집 어귀의 나무 기둥과 처마
	for s: float in [-1.05,1.05]:
		piece(Vector3(at.x-.2+s*.966,26.4,-at.y-.75-s*.26),Vector3(.12,2.6,.12),"4a3d32",turn)
	piece(Vector3(at.x-.2,27.7,-at.y-.80),Vector3(2.9,.09,1.2),"4#4f4236",turn*Basis(Vector3.RIGHT,.14))
	piece(Vector3(at.x-.2,27.77,-at.y-.80),Vector3(2.95,.05,1.25),"43474b",turn*Basis(Vector3.RIGHT,.14))
	# 전봇대는 큰 돌 담 앞, 길가에 선다
	var post := Vector3(334.0,east_y(334.0)-.02,-255.48)
	var pole := Transform3D(Basis(Vector3.UP,1.871),post)
	gear.put("pole",pole)
	# 모퉁이 전봇대에서 골목을 따라 건너온 전선과 집으로 내린 인입선
	gear.link(CORNER_POLE,pole)
	for item: Array in [[pole,6.15,Vector3(337.75,28.05,-253.75),.10],[pole,5.78,Vector3(337.95,27.95,-253.80),.16],[CORNER_POLE,5.78,Vector3(332.45,28.15,-252.25),.85],[CORNER_POLE,5.30,Vector3(332.47,27.95,-252.05),1.0]]:
		gear.wire(item[0]*Vector3(.22,item[1],0),item[2],item[3],.018)
	pole_band(post+Vector3.UP*.94,.186)
	feet.append(post)

func fence_run(line: Array,rise: float,tall: float,tints: Array,back := 0.) -> void:
	for i in line.size()-1:
		var p: Vector2 = line[i]
		var q: Vector2 = line[i+1]
		var turn := turn_of(p,q)
		var y := (east_y(p.x)+east_y(q.x))*.5+rise
		var h := tall+.04*sin(i*2.7)
		var mid := Vector3((p.x+q.x)*.5,y+h*.5,-(p.y+q.y)*.5)+turn.z*back
		piece(mid,Vector3(p.distance_to(q)+.02,h,.03),tints[i%tints.size()],turn)
		piece(mid+Vector3.UP*h*.5,Vector3(p.distance_to(q)+.03,.05,.06),"5d4334",turn)
		var foot := Vector3(p.x,y,-p.y)+turn.z*(back+.04)
		piece(foot+Vector3.UP*h*.5,Vector3(.045,h+.1,.045),"5a3324",turn)

func east_fences() -> void:
	var brown := shifted(.91,0,4)
	# 서쪽 울타리(ShrineCorner.gd)의 끝에서 바로 이어 받는다.
	brown[0] = Vector2(321.3,along(TURN_NORTH,321.3)-.08)
	wave_fence(brown,over(brown,1.86),[1.25,1.30,1.35,1.35,1.35],"EastWave")
	var tan := shifted(2.02,4,8)
	wave_fence(tan,over(tan,2.64),[1.72,1.76,1.74,1.72,1.70],"EastTan","85776a")
	old_yard()
	# 남쪽의 녹슨 골판. 아래는 길보다 낮은 마당이다.
	# 울타리는 곁채 앞에서 끝난다. 사진처럼 눈높이쯤이라 그 너머로 기와지붕이 넓게 보인다(N032·N033).
	var rusty := shifted(-.96,0,6)
	rusty[-1] = rusty[5].lerp(rusty[6],.22)
	rust_fence(rusty,-.35,2.22)

# 돌계단 위 윗집 어귀. N030 사진에서 읽었다. 시멘트 블록 단 위에 바랜 함석을 이어 둘렀고,
# 돌계단 끝에는 붉은 널문과 오래된 나무 기둥이 비스듬한 버팀목에 기대 서 있다.
func old_yard() -> void:
	var west := shifted(2.42,9,10)
	block_course(west,24.95,.42)
	wave_fence(west,west.map(func(_p: Vector2) -> float: return 25.36),[1.55,1.60],"EastTanB","7a6b5c")
	var back := shifted(2.36,11,12)
	back[0] += (back[1]-back[0]).normalized()*.30
	block_course(back,25.30,.26)
	wave_fence(back,[25.55,25.55],[1.45,1.42],"EastTanC","85796a")
	var turn := [shifted(2.36,12,12)[0],shifted(1.05,12,12)[0]]
	block_course(turn,25.10,.46)
	wave_fence(turn,[25.55,25.45],[1.42,1.40],"EastTanD","7c7062")
	# 골목을 따라 동쪽으로: 바랜 갈색, 붉은 갈색, 그을린 널, 흰 함석
	var a := shifted(1.05,12,14)
	wave_fence(a,over(a,1.96),[1.40,1.36,1.38],"EastTanE","84776a")
	var c := shifted(1.05,14,15)
	wave_fence(c,over(c,1.96),[1.32,1.30],"EastTanF","6f5142")
	side_gate()
	# 높은 돌 위에 바로 선 흰 함석. 모퉁이는 검게 탄 널이다.
	var d := shifted(1.05,15,17)
	d[0] = d[0].lerp(d[1],.87)
	wave_fence(d,over(d,2.60),[1.30,1.28,1.24],"EastTanG","b9bfc1")
	var burnt := [d[0]+Vector2(-.12,1.35),d[0]]
	board_run(burnt,2.58,1.30,["3a332d","2f2a26","453c34"])
	# 널문
	var u := Vector2(.966,.26)
	var spin := turn_of(Vector2.ZERO,u)
	var gate: Vector2 = shifted(3.10,10,11)[0]+u*.62
	for i in 7:
		var p := gate+u*(i*.135)
		var h := 1.95+dice.randf_range(-.10,.08)
		piece(Vector3(p.x,25.24+h*.5,-p.y-dice.randf()*.012),Vector3(.128,h,.022),["4d3a2e","564234","44342a"][i%3],spin*Basis(Vector3.BACK,dice.randf_range(-.012,.012)))
	for y: float in [25.65,26.85]:
		var mid := gate+u*.405-Vector2(-.26,.966)*.03
		piece(Vector3(mid.x,y,-mid.y),Vector3(1.0,.07,.04),"3f2f24",spin)
	# 기둥과 버팀목
	var stand: Vector2 = shifted(2.50,11,11)[0]
	var post := Vector3(stand.x+.08,25.0,-stand.y)
	bar(post,post+Vector3(.05,3.9,0),.16,"4d3f33")
	bar(post+Vector3(.02,3.35,.02),post+Vector3(-1.15,1.95,-.12),.09,"5f5040")
	bar(post+Vector3(.02,2.2,.03),post+Vector3(.75,.75,.03),.07,"574838")
	piece(post+Vector3(.03,2.75,.09),Vector3(.11,.30,.012),"8f897c")

# N028 석축 위의 쪽문. 좁은 마당 안쪽에 흰 문, 합판과 녹슨 함석, 짙은 골판이 섞여 있다.
func side_gate() -> void:
	var front := shifted(1.05,15,16)
	var u: Vector2 = (front[1]-front[0]).normalized()
	var n := Vector2(-u.y,u.x)
	var spin := turn_of(front[0],front[1])
	var from: Vector2 = front[0]+n*1.05-u*.55
	var y := east_y(front[0].x)+2.24
	var put := func(x: float,h: float,z: float,wide: float,tall: float,deep: float,tint: String) -> void:
		var at := from+u*x-n*z
		piece(Vector3(at.x,y+h,-at.y),Vector3(wide,tall,deep),tint,spin)
	put.call(.75,-.02,.45,1.9,.06,1.1,"s#76736a")
	put.call(.16,1.62,0.,.52,.62,.03,"7a5a3a")
	put.call(.16,.62,0.,.52,1.36,.03,"6#8d7f70")
	put.call(-.12,1.0,.03,.08,2.1,.08,"8b8980")
	put.call(.74,.95,.01,.56,1.78,.035,"2#aeb7b9")
	put.call(.74,1.90,.0,.64,.10,.06,"3b2e27")
	for x: float in [.43,1.05]:
		put.call(x,.95,.02,.06,1.92,.07,"3b2e27")
	put.call(.95,1.0,.04,.03,.10,.03,"8c8d88")
	put.call(.74,2.12,.0,1.75,.34,.04,"4a3b30")
	# 초록 물호스와 종이 상자
	put.call(.98,.16,.55,.26,.20,.20,"9a8458")
	var hose := []
	for i in 9:
		var at := from+u*(-.1+i*.13)-n*(.62+.05*sin(i*1.7))
		hose.append(Vector3(at.x,y+.05,-at.y))
	for i in 8:
		bar(hose[i],hose[i+1],.028,"1f7a4a")
	var wall_line := [from+u*1.08,from+u*2.05]
	wave_fence(wall_line,[y,y],[1.75,1.75],"EastTanH","5d5a58")
	# 녹슨 쇠기둥과 비스듬한 버팀대, 처마의 흰 관
	var post := from+u*.42-n*.98
	bar(Vector3(post.x,y-.05,-post.y),Vector3(post.x-.04,y+2.25,-post.y),.055,"6a3a28")
	var lean := from+u*(-.5)-n*.98
	bar(Vector3(lean.x,y+1.5,-lean.y),Vector3(post.x,y+2.1,-post.y),.05,"6f4230")
	var a := from+u*.4-n*.2
	var e := from+u*1.75-n*.2
	bar(Vector3(a.x,y+2.28,-a.y),Vector3(e.x,y+2.18,-e.y),.07,"c4c6c4")

# 함석 울타리 밑의 시멘트 블록 단
func block_course(line: Array,y: float,tall: float) -> void:
	for i in line.size()-1:
		var p: Vector2 = line[i]
		var q: Vector2 = line[i+1]
		var long := p.distance_to(q)
		var count := maxi(1,roundi(long/.40))
		for k in count:
			var at := p.lerp(q,(k+.5)/count)
			piece(Vector3(at.x,y+tall*.5,-at.y),Vector3(long/count-.008,tall,.13),["s#8c897f","s#7f7c73","s#949086"][(k+i)%3],turn_of(p,q))

# 폭과 키가 조금씩 다른 세로 널을 이어 세운 울타리
func board_run(line: Array,rise: float,tall: float,tints: Array) -> void:
	for i in line.size()-1:
		var p: Vector2 = line[i]
		var q: Vector2 = line[i+1]
		var turn := turn_of(p,q)
		var long := p.distance_to(q)
		var count := roundi(long/.13)
		for k in count:
			var at := p.lerp(q,(k+.5)/count)
			var h := tall+dice.randf_range(-.07,.05)
			piece(Vector3(at.x,east_y(at.x)+rise+h*.5,-at.y)+turn.z*dice.randf()*.01,Vector3(long/count-.006,h,.02),""+tints[dice.randi()%tints.size()],turn)
		for y: float in [.3,1.1]:
			var mid := (p+q)*.5
			piece(Vector3(mid.x,east_y(mid.x)+rise+y,-mid.y)-turn.z*.03,Vector3(long,.06,.04),"43382f",turn)

# 녹슨 골함석을 한 장씩 조금씩 어긋나게 세운다.
func rust_fence(line: Array,rise: float,tall: float) -> void:
	const PITCH := .063
	const FOLDS := 8
	var cells := []
	var run := 0.
	for i in line.size()-1:
		var p: Vector2 = line[i]
		var q: Vector2 = line[i+1]
		var n := int(ceil(p.distance_to(q)/.76))
		var out := Vector3(q.y-p.y,0,q.x-p.x).normalized()
		for k in n:
			var a := p.lerp(q,float(k)/n)
			var c := p.lerp(q,float(k+1)/n+.03)
			var top := tall+.016*sin((i*3+k)*2.3)
			var wide := a.distance_to(c)
			# 골은 폭이 고르고 장이 바뀌어도 이어진다.
			var folds := maxi(1,roundi(wide/PITCH*FOLDS))
			var tone: float = [1.06,.84,1.16,.94][(i*5+k*3)%4]
			var worn := Color(tone,float((i*3+k*7)%11)/11.,top/3.)
			for m in folds:
				var at := []
				for e: int in [m,m+1]:
					var t := float(e)/folds
					var g := a.lerp(c,t)
					var low := Vector3(g.x,east_y(g.x)+rise,-g.y)+out*(.009*cos(TAU*(run+wide*t)/PITCH)+.010*(k%2))
					at.append([low,low+Vector3.UP*top,Vector2(run+wide*t,top),Vector2(run+wide*t,0.)])
				cells.append([[at[0][0],at[0][1],at[1][1],at[1][0]],[at[0][2],at[0][3],at[1][3],at[1][2]],[worn,worn,worn,worn]])
			run += wide*(1.-.03)
	var shader := Shader.new()
	shader.code = RUST_SKIN
	var skin := ShaderMaterial.new()
	skin.shader = shader
	sheet(cells,skin,"EastRust")

func low_at(u: float,v: float) -> Vector2:
	return LOW_AT+LOW_U*u+LOW_V*v

# 용마루가 u 방향인 맞배지붕과 양쪽 박공. v0과 v1은 벽 자리, out은 처마가 나온 길이다.
func long_roof(u0: float,u1: float,v0: float,v1: float,eave: float,peak: float,out: Vector2,parts: int,board: String,title: String) -> void:
	var mid := (v0+v1)*.5
	var fall := (peak-eave)/(mid-v0)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.,1.]:
		var reach := (mid-v0)+(out.x if side<0. else out.y)
		var z_low := -(mid+side*reach)
		var y_low := peak-fall*reach
		var slope := Vector2(reach,fall*reach).length()
		var long := u1-u0+.7
		pantiles(tool,wall*Vector3(u0-.35,peak+.10,-mid),wall.basis*Vector3.RIGHT,wall.basis*Vector3(0,-fall,-side).normalized(),long,slope,parts,PackedVector2Array(),SLATE_TILE,.45,.62)
		var turn := wall.basis*Basis(Vector3.RIGHT,-side*atan(fall))
		var middle := Vector3((u0+u1)*.5,(y_low+peak)*.5,(z_low-mid)*.5)
		piece(wall*(middle+Vector3.UP*.03),Vector3(long,.10,slope),"5a4a3c",turn)
		b((u0+u1)*.5,y_low+.02,z_low,long,.13,.05,"4a3b30")
	tiled(tool,title)
	# 용마루와 끝 기와
	b((u0+u1)*.5,peak+.20,-mid,u1-u0+.74,.20,.24,"34383b")
	b((u0+u1)*.5,peak+.33,-mid,u1-u0+.78,.07,.15,"3d4145")
	for u: float in [u0-.36,u1+.36]:
		b(u,peak+.27,-mid,.10,.36,.34,"2f3336")
	for u: float in [u0,u1]:
		for i in 9:
			var h := (peak-eave)/9.
			b(u,eave+(i+.5)*h,-mid,.10,h+.01,(v1-v0)*(1.-(i+.45)/9.),board)

func low_house() -> void:
	var plaster := "2#a89e8a"
	# 남쪽 채
	prism([low_at(.12,.12),low_at(15.4,.12),low_at(15.4,10.3),low_at(.12,10.3)],20.2,24.85,plaster)
	long_roof(.12,15.4,.12,10.3,24.85,27.75,Vector2(.55,.6),4,plaster,"EastRoofSouth")
	# 길 쪽 채
	prism([low_at(9.6,9.6),low_at(18.5,9.6),low_at(18.5,17.2),low_at(9.6,17.2)],20.6,24.25,BOARD_DARK)
	long_roof(9.6,18.5,9.6,17.2,24.25,26.95,Vector2(.45,.35),6,BOARD_DARK,"EastRoofNorth")
	# 처마 쪽 기와가 상한 자리에 덧댄 짙은 남색 골함석(N032·N033)과 연통
	tin_patch(15.6,1.25,1.75)
	tin_patch(11.3,2.3,2.0)
	for u: float in [10.1,14.75]:
		pipe_at([Vector3(u,24.0,-17.3),Vector3(u,26.0,-17.3)],.055,"b5b8b6")
		tube(tubes,wall*Vector3(u,26.08,-17.3),.09,.12,"9ea19f")
	# 텃밭을 보는 박공벽. 짙은 판자와 창 하나
	b(9.52,22.3,-13.4,.06,.7,7.7,"s#8a8679")
	b(9.50,23.35,-12.6,.07,.9,1.3,"8c8e88")
	b(9.47,23.35,-12.6,.05,.78,1.16,"46504e")
	b(9.45,23.35,-12.6,.05,.8,.04,"8c8e88")
	# 텃밭을 보는 남쪽 채의 툇마루와 미닫이. 함석 차양을 달았다.
	b(4.2,22.35,-10.38,7.9,.5,.14,"s#8a8679")
	for i in 4:
		var u := 1.0+i*1.72
		b(u+.86,23.55,-10.36,1.66,1.86,.06,"6b5138")
		for k in 2:
			b(u+.45+k*.82,23.75,-10.40,.72,1.25,.05,"7f8a84" if (i+k)%3 else "c9c2ae")
		b(u+.86,23.0,-10.40,1.6,.45,.05,"7a5d40")
	b(4.2,22.62,-10.75,7.2,.07,.75,"8b7355")
	piece(wall*Vector3(4.2,24.66,-11.0),Vector3(7.8,.04,1.5),"6#b7bab4",wall.basis*Basis(Vector3.RIGHT,-.16))
	for u: float in [.6,4.2,7.7]:
		b(u,23.45,-11.55,.07,2.3,.07,"6b5a45")
	b(7.0,23.9,-10.44,.5,.4,.12,"c9cbc6")
	hang("bucket",2.0,22.68,-10.8,"4a86b4")
	# 남쪽 길을 보는 면: 옛 계단 위의 문과 창
	b(8.6,23.55,.10,1.5,2.15,.08,"5b4630")
	for k in 2:
		b(8.25+k*.70,23.55,.15,.62,1.95,.04,"3f3a30")
		for j in 4:
			b(8.02+k*.70+j*.155,23.55,.18,.03,1.9,.03,"7b6143")
	piece(wall*Vector3(8.6,24.80,.45),Vector3(2.1,.05,.8),"6#5f6a6c",wall.basis*Basis(Vector3.RIGHT,.2))
	for u: float in [2.4,5.2,12.4]:
		tin_window(u,23.6,.06,1.5,1.05)
	b(7.7,21.0,.06,15.2,1.3,.12,"s#8a8679")
	# 동북쪽 귀퉁이의 낮은 곁채. 길에서 손이 닿을 듯한 처마다.
	var lean := .30
	for i in 4:
		b(18.1,25.0+i*.17,-17.55+i*.28,2.3,.18,2.3-i*.56,"6#646a6e")
	b(18.1,23.9,-17.60,2.3,2.1,2.4,"6#646a6e")
	piece(wall*Vector3(18.1,25.42,-17.70),Vector3(2.55,.08,2.1),"4a3b30",wall.basis*Basis(Vector3.RIGHT,-lean))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var down := Vector3(0,-sin(lean),-cos(lean))
	pantiles(tool,wall*(Vector3(16.82,25.47,-17.70)-down*1.03),wall.basis*Vector3.RIGHT,wall.basis*down,2.56,2.10,6,PackedVector2Array(),SLATE_TILE,.45,.62)
	tiled(tool,"EastLeanRoof")
	torn_eave()
	# 앞뜰과 텃밭 쪽 바닥
	prism([low_at(7.6,10.2),low_at(9.8,10.2),low_at(9.8,17.4),low_at(7.6,17.4)],20.6,22.08,"s#5a5040")
	# 울타리와 집 사이의 좁은 마당. 밑의 옛 땅 조각이 드러나지 않게 덮는다.
	prism([low_at(8.8,17.0),low_at(17.0,17.0),low_at(17.0,18.95),low_at(15.1,18.75),low_at(12.0,18.40),low_at(8.8,18.25)],21.6,23.12,"s#5a5040")
	prism([low_at(8.3,16.9),low_at(18.6,16.9),low_at(18.6,18.9),low_at(8.3,18.9)],20.8,22.3,"s#6b6860")

# 길 쪽 지붕의 처마에 덧댄 골함석. u는 가운데, wide는 폭, long은 비탈을 따라 잰 길이다.
func tin_patch(u: float,wide: float,long: float) -> void:
	const PITCH := .064
	const FOLDS := 6
	var lean := atan((26.95-24.25)/3.8)
	var down := Vector3(0,-sin(lean),-cos(lean))
	var up := Vector3(0,cos(lean),-sin(lean))
	var end := Vector3(u-wide*.5,26.95,-13.4)+down*(4.15/cos(lean)-.02)+up*.185
	var count := int(wide/PITCH*FOLDS)
	var cells := []
	for i in count:
		var at := []
		for k: int in [i,i+1]:
			var foot := end+Vector3.RIGHT*(wide*k/count)+up*.010*cos(TAU*k/FOLDS)
			at.append([foot-down*long,foot+down*.012*sin(k*.21)])
		var shade := .86+.14*cos(TAU*i/FOLDS)
		var tone := Color(.15*shade,.17*shade,.29*shade)
		cells.append([[at[0][0],at[1][0],at[1][1],at[0][1]],[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN],[tone,tone,tone*.92,tone*.92]])
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.roughness = .42
	sheet(cells,skin,"EastTinPatch")
	for i in int(wide/.38):
		for t: float in [.25,.65]:
			piece(wall*(end+Vector3.RIGHT*(.2+i*.38)-down*long*t+up*.014),Vector3.ONE*.014,"a7a9ad",wall.basis)

# 곁채 처마 끝에 덧댄 흰 골함석. 끝이 삭아 들쭉날쭉하고 못 자리마다 녹이 번졌다.
func torn_eave() -> void:
	const PITCH := .076
	var noise := FastNoiseLite.new()
	noise.seed = 31
	noise.frequency = 1.
	var cells := []
	var n := int(2.66/PITCH*6.)
	var at := func(i: int,j: int) -> Array:
		var x := 16.76+2.66*i/n
		# 겹친 판의 이음매마다 끝선이 달라지고, 삭은 자리는 깊게 파인다.
		var plate := floorf((x-15.)/.66)
		var reach := .40+.05*sin(plate*2.6)+.035*noise.get_noise_1d(x*9.)-.22*smoothstep(.28,.5,noise.get_noise_1d(x*2.3+40.))
		var s := reach*j/4.
		var spot := Vector3(x,25.115-s*.42+.009*cos((x-15.)/PITCH*TAU)+.004*fposmod(plate,2.),-18.58-s*.90)
		var rust := clampf(smoothstep(.05,.5,noise.get_noise_2d(x*3.,s*6.))*.7+smoothstep(.55,1.,j/4.)*.35*(.6+noise.get_noise_1d(x*7.)),0.,.85)
		var tone := .92+.12*noise.get_noise_2d(x*1.5,s*2.+9.)-.10*fposmod(plate,2.)
		return [spot,Vector2(x,s),Color(tone,tone,tone*.98).lerp(Color(.47,.30,.20),rust)]
	for i in n:
		for j in 4:
			var ring := [at.call(i,j),at.call(i+1,j),at.call(i+1,j+1),at.call(i,j+1)]
			cells.append([ring.map(func(q: Array) -> Vector3: return q[0]),ring.map(func(q: Array) -> Vector2: return q[1]),ring.map(func(q: Array) -> Color: return q[2])])
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("c9c8c2")
	skin.roughness = .55
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	sheet(cells,skin,"EastTornEave")

# 거친 뿜칠 벽에 앉은 때. 아래층은 밑동과 턱 밑이 검고, 가로 이음매가 한 자 반마다 지난다.
func dirty_stucco(long: float,low: float,high: float,z: float,title := "EastStucco") -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 30
	noise.frequency = .5
	var tone := func(x: float,y: float) -> Color:
		var drip := maxf(0.,noise.get_noise_2d(x*5.,y*.5))
		var dark := .30*smoothstep(.9,0.,y-low)+.42*drip*smoothstep(1.6,0.,high-y)+.22*maxf(0.,noise.get_noise_2d(x*1.6+50.,y*1.6))
		return Color(1.-dark,1.-dark*.97,1.-dark*.92)
	var cells := []
	const STEP := .2
	var across := int(ceil(long/STEP))
	var up := int(ceil((high-low)/STEP))
	for i in across:
		for j in up:
			var x0 := long*i/across
			var x1 := long*(i+1)/across
			var y0 := lerpf(low,high,float(j)/up)
			var y1 := lerpf(low,high,float(j+1)/up)
			cells.append([[Vector3(x0,y0,z),Vector3(x1,y0,z),Vector3(x1,y1,z),Vector3(x0,y1,z)],[Vector2(x0,-y0),Vector2(x1,-y0),Vector2(x1,-y1),Vector2(x0,-y1)],[tone.call(x0,y0),tone.call(x1,y0),tone.call(x1,y1),tone.call(x0,y1)]])
	var skin := scan_skin("pebbledash",1.6,1.3,"9c968c")
	if not skin:
		skin = gen("p_conc_pebbled",1.2,true,"9c968c")
		skin.vertex_color_use_as_albedo = true
	sheet(cells,skin,title)
	for k in range(1,int((high-low)/.46)):
		b(long*.5,low+k*.46,z+.001,long,.010,.006,"6d6558")

# 회벽 이층집의 길 쪽 면. x는 동쪽 끝에서 서쪽으로
func mortar_house() -> void:
	const L := 8.2
	b(L*.5,24.6,.05,L,4.7,.10,STAINED)
	dirty_stucco(L,22.3,26.94,.104)
	# 위층은 누런 흙벽 사이로 짙은 기둥과 인방이 드러난다.
	b(L*.5,27.50,.05,L,1.40,.10,"2#a48b60")
	for i in 9:
		b(.06+i*(L-.12)/8.,27.50,.09,.11,1.40,.06,"3a2c22")
	for y: float in [26.86,28.14]:
		b(L*.5,y,.09,L,.12,.07,"3a2c22")
	# 동쪽 셋째 칸까지는 회벽이 처마 밑까지 올라간다.
	b(2.8,27.55,.10,5.6,1.34,.10,STAINED)
	dirty_stucco(5.6,26.94,28.22,.154,"EastStuccoUp")
	for x: float in [6.9]:
		b(x,27.45,.12,1.7,1.0,.07,"6a4b30")
		b(x,27.45,.16,1.56,.86,.03,"3d4744")
		b(x,27.45,.18,.05,.86,.03,"6a4b30")
	b(L*.5,22.95,.12,L,1.1,.14,"s#87837a")
	# 위아래층 사이의 녹슨 물받이와 턱
	b(L*.5,26.12,.24,L+.05,.07,.40,"8f8b80")
	b(L*.5,26.04,.44,L+.05,.055,.05,"4a2620")
	# 유리문: 구릿빛 틀에 어두운 유리, 아래는 색 바랜 판. 위에는 살을 댄 고창이 있다.
	b(1.95,24.55,.12,1.70,2.16,.08,"6f5d42")
	b(1.95,25.80,.12,1.74,.42,.08,"3f2a1d")
	b(1.95,25.80,.17,1.60,.28,.02,"x#2f3533")
	for i in 15:
		b(1.20+i*.107,25.80,.185,.014,.28,.014,"4d3423")
	for x: float in [1.53,2.37]:
		b(x,24.95,.17,.70,1.18,.02,"x#3a4341")
		b(x,23.98,.17,.70,.60,.02,"7f7258")
	for x: float in [1.13,1.95,2.77]:
		b(x,24.55,.185,.055,2.08,.035,"6b5a40")
	for y: float in [23.60,24.32,25.56]:
		b(1.95,y,.185,1.66,.05,.035,"6b5a40")
	for item: Array in [[.55,25.05,.62,.52],[3.62,25.35,.95,.55],[5.15,25.35,1.45,.55],[6.75,25.05,.9,.62]]:
		b(item[0],item[1],.12,item[2]+.12,item[3]+.12,.07,"4f3524")
		for side: float in [-.25,.25]:
			b(item[0]+item[2]*side,item[1],.16,item[2]*.5-.02,item[3],.02,"x#6b7471")
		b(item[0],item[1],.18,.045,item[3],.03,"5a3f2a")
	# 급탕기와 배관, 마름모 살
	b(5.35,24.35,.27,.42,.62,.28,"d9d9d2")
	b(5.35,24.42,.42,.20,.10,.02,"a9aaa5")
	for i in 3:
		pipe_at([Vector3(5.22+i*.12,24.05,.26),Vector3(5.22+i*.12,23.65,.24),Vector3(5.5+i*.10,23.5,.16)],.016,["e2ddcf","4e5a66","c9c4b4"][i])
	for i in 7:
		piece(wall*Vector3(6.05+i*.02,24.3,.20),Vector3(.022,1.35,.02),"8a5b38",wall.basis*Basis(Vector3.BACK,.5-i*.03))
		piece(wall*Vector3(6.05+i*.02,23.8+i*.17,.21),Vector3(.75,.022,.02),"8a5b38",wall.basis*Basis(Vector3.BACK,.35))
	pipe_at([Vector3(4.55,28.0,.16),Vector3(4.55,23.4,.16)],.045,"cfcabd")
	pipe_at([Vector3(7.7,28.0,.16),Vector3(7.7,23.4,.16)],.04,"b7b2a4")
	hang("meter_dial",4.1,24.5,.14)
	# 문 앞 받침돌과 파란 화분 상자
	b(1.95,23.42,.42,1.5,.16,.55,"s#908c81")
	b(3.35,23.62,.40,.30,.62,.34,"s#6c6f70")
	b(7.0,23.45,.45,2.0,.30,.42,"s#55524c")
	for i in 3:
		b(6.35+i*.62,23.70,.45,.54,.18,.32,"2f6fa8")
		for k in 26:
			card(wall*Vector3(6.12+i*.62+dice.randf()*.46,23.80+dice.randf()*.16,.33+dice.randf()*.24),Vector3(.03,.10,.006),["4f7a38","6a9148"][k%2],Basis.from_euler(Vector3(dice.randf_range(-.6,.6),dice.randf()*TAU,0)))
	for x: float in [1.4,2.5,3.35,6.3,7.0,7.7]:
		feet.append(wall*Vector3(x,23.4,.5))

# 좁은 골이 진 세로 판. 골은 가는 검은 줄로 낸다.
func siding(x0: float,x1: float,y0: float,y1: float,z: float,tint: String) -> void:
	# 널 뒤의 어두운 바탕. 널 사이 틈으로만 보인다.
	b((x0+x1)*.5,(y0+y1)*.5,z-.012,x1-x0,y1-y0,.10,"241b18")
	var cells := []
	var n := maxi(1,roundi((x1-x0)/.116))
	var wide := (x1-x0)/n
	for i in n:
		var seed_of := dice.randf()
		var tone := dice.randf_range(.88,1.10)
		var hue := Color(tone,seed_of,(y1-y0)/4.)
		var from := x0+i*wide+.004
		var to := x0+(i+1)*wide-.004
		# 널마다 살짝 들뜨거나 오목하게 휘었다.
		var out := z+.050+dice.randf_range(-.002,.003)
		var cup := dice.randf_range(-.0025,.0035)
		var line := [[from,z+.030],[from+.0005,out-.004],[from+.004,out],[(from+to)*.5,out+cup],[to-.004,out],[to-.0005,out-.004],[to,z+.030]]
		for k in line.size()-1:
			var a: Array = line[k]
			var c: Array = line[k+1]
			var u0: float = a[0]-from
			var u1: float = c[0]-from
			cells.append([[Vector3(a[0],y0,a[1]),Vector3(c[0],y0,c[1]),Vector3(c[0],y1,c[1]),Vector3(a[0],y1,a[1])],[Vector2(u0,0),Vector2(u1,0),Vector2(u1,y1-y0),Vector2(u0,y1-y0)],[hue,hue,hue,hue]])
	if not wood_code:
		wood_code = Shader.new()
		wood_code.code = PAINTED_WOOD
	var skin := ShaderMaterial.new()
	skin.shader = wood_code
	skin.set_shader_parameter("paint",Color(tint.get_slice("#",1)))
	sheet(cells,skin,"EastBoards")

static var wood_code: Shader

# 붉은 칠이 바랜 삼나무 널. UV는 널 안쪽 자리(미터), 점 색은 r 밝기, g 널마다 다른 씨앗, b 널 길이/4다.
# 나이테가 도드라져 칠이 먼저 닳고, 아래쪽과 모서리는 칠이 벗겨져 잿빛 나무가 드러난다.
const PAINTED_WOOD := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 paint : source_color;
float chance(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float drift(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(chance(i),chance(i+vec2(1,0)),f.x),mix(chance(i+vec2(0,1)),chance(i+vec2(1,1)),f.x),f.y); }
float rings(vec2 q,float luck){
	// 널 한가운데의 산 모양 무늬와 가장자리의 곧은 결, 옹이를 돌아 휘는 결
	float bent=(q.x-.055-(luck-.5)*.05);
	float hill=bent*bent*62.+q.y*(.10+.12*luck)+drift(vec2(q.x*7.+luck*50.,q.y*.9))*.16;
	vec2 knot=vec2(q.x-.03-.08*fract(luck*7.),mod(q.y+luck*3.,1.7)-.85);
	hill+=.10*exp(-dot(knot*vec2(1.,.55),knot*vec2(1.,.55))*900.);
	float t=fract(hill*21.);
	return smoothstep(.0,.75,t)*(1.-smoothstep(.86,1.,t));
}
void fragment(){
	vec2 q=UV;
	float luck=COLOR.g;
	float px=max(fwidth(UV.x),.00005);
	float near=1.-smoothstep(.0025,.0095,px);
	float ring=mix(.42,rings(q,luck),near);
	float fibre=mix(.5,drift(vec2(q.x*620.+luck*90.,q.y*9.)),1.-smoothstep(.0006,.0022,px));
	float stain=drift(vec2(q.x*9.+luck*70.,q.y*1.3));
	vec2 knot=vec2(q.x-.03-.08*fract(luck*7.),mod(q.y+luck*3.,1.7)-.85);
	float eye=1.-smoothstep(.006,.012,length(knot*vec2(1.,.6)));
	float foot=1.-smoothstep(.0,.55,q.y);
	float side=1.-smoothstep(.002,.012,min(q.x,.108-q.x));
	// 칠이 닳은 정도
	float bare=smoothstep(.62,.90,stain*.55+ring*.22+fibre*.20+foot*.22+side*.16);
	vec3 wood=mix(vec3(.150,.120,.098),vec3(.245,.215,.185),fibre*.6+.4*stain)*(1.-.25*ring);
	vec3 col=paint*(1.06-.07*ring)*(.88+.24*fibre)*(.86+.28*stain);
	col=mix(col,wood,bare*.72);
	col=mix(col,vec3(.060,.034,.026),eye*.35*near);
	col*=1.-.30*foot*(.5+.5*stain);
	col*=COLOR.r;
	ALBEDO=OUTPUT_IS_SRGB?pow(col,vec3(1./2.2)):col;
	ROUGHNESS=clamp(.66+.16*ring+.14*bare,.5,.95);
	SPECULAR=.32;
	// 나이테의 단단한 결이 도드라진 요철
	float e=.0011;
	float slope=(rings(q+vec2(e,0.),luck)-rings(q-vec2(e,0.),luck))*.05+(drift(vec2((q.x+.0008)*620.+luck*90.,q.y*9.))-fibre)*.22;
	vec3 across=normalize(dFdx(VERTEX)*dFdy(UV.y)-dFdy(VERTEX)*dFdx(UV.y));
	across*=sign(dot(across,dFdx(VERTEX)*dFdx(UV.x)+dFdy(VERTEX)*dFdy(UV.x)));
	NORMAL=normalize(NORMAL-across*slope*near*(1.-smoothstep(.0008,.003,px)));
}
"""

# 붉은 골함석 단층집 앞면. x는 동쪽 끝에서 서쪽으로. 뼈대도 한 층이고 처마는 tools/terrain/data/house_look.json 의 lift 로 맞춘다.
func red_shop() -> void:
	const L := 8.35
	const SIDING := "2#80655e"
	const TRIM := "4b4c4a"
	const FRAME := "382d20"
	const WOOD := "46312a"
	siding(0.,4.88,22.95,26.0,.12,SIDING)
	siding(6.14,6.52,22.95,25.45,.12,SIDING)
	siding(7.42,L,22.95,25.45,.12,SIDING)
	b(L*.5,22.9,.13,L,.9,.16,"s#77736a")
	# 창과 문 위로 나온 이마벽. 동쪽 셋째 칸까지는 더 나오고 더 내려온다.
	siding(2.95,L,25.45,26.02,.20,SIDING)
	b((2.95+L)*.5,25.44,.18,L-2.95,.035,.20,TRIM)
	siding(0.,2.95,24.95,26.02,.30,SIDING)
	b(2.90,25.48,.21,.10,1.06,.28,SIDING)
	b(1.475,24.94,.22,2.97,.035,.30,TRIM)
	# 처마 밑의 어두운 적갈색 널. 뼈대 집의 밝은 처마 밑면을 가린다.
	b(L*.5,26.045,.24,L+.10,.05,.40,"3d2a25")
	b(L*.5,26.10,.455,L+.10,.13,.02,"3d2a25")
	pipe_at([Vector3(-.05,26.08,.51),Vector3(L*.5,26.06,.51),Vector3(L+.05,26.04,.51)],.042,"4a3631")
	# 푸른 커튼이 비치는 미닫이창. 유리는 한 장씩 틀에 끼운다.
	b(3.90,24.66,.17,1.72,1.16,.04,"15191b")
	for k in 2:
		var x := 3.50+k*.80
		var z := .20+k*.012
		sheet([[[Vector3(x-.39,24.13,z),Vector3(x+.39,24.13,z),Vector3(x+.39,25.19,z),Vector3(x-.39,25.19,z)],[Vector2(k,1),Vector2(k+1,1),Vector2(k+1,0),Vector2(k,0)]]],curtain_glass(),"EastCurtain%d"%k)
	for item: Array in [[3.08,.036],[3.90,.040],[4.72,.036]]:
		b(item[0],24.66,.215,item[1],1.14,.045,FRAME)
	for y: float in [24.11,25.21]:
		b(3.90,y,.215,1.69,.045,.05,FRAME)
	b(3.90,24.04,.23,1.86,.06,.16,TRIM)
	b(3.93,24.70,.235,.02,.09,.015,"9a9a94")
	# 이마벽 모서리를 받치는 남색 기둥과 짧은 흰 관
	b(2.99,24.12,.28,.065,1.68,.065,"353542")
	b(2.99,23.32,.29,.17,.14,.17,"s#7d7a72")
	pipe_at([Vector3(2.66,24.05,.26),Vector3(2.66,23.36,.26)],.038,"b9bba9")
	b(3.95,23.36,.22,1.7,.10,.07,"4a2f28")
	# 한 뼘 들어간 문간: 때 탄 회벽, 살을 세운 유리 미닫이 두 짝
	b(5.51,25.24,.06,1.26,.44,.04,"2#66655a")
	b(5.51,24.24,.05,1.26,1.62,.03,"1d2020")
	b(5.51,25.03,.10,1.26,.05,.08,WOOD)
	for k in 2:
		var x := 5.20+k*.62
		var z := .075+k*.02
		b(x,24.62,z,.58,.76,.012,"x#161c1b")
		b(x,23.82,z,.58,.66,.012,"x#1a201e")
		for side: float in [-.285,.285]:
			b(x+side,24.22,z+.012,.05,1.58,.03,WOOD)
		for y: float in [23.45,24.20,24.99]:
			b(x,y,z+.012,.60,.07,.03,WOOD)
		for i in 4:
			b(x-.17+i*.113,24.22,z+.015,.016,1.52,.016,"5a4034")
	for x: float in [4.90,6.12]:
		b(x,24.2,.12,.045,2.5,.16,SIDING)
	b(5.51,23.38,.30,1.35,.12,.55,"s#7f7b71")
	# 문 옆의 번지 판, 붉은 소화기함과 막대
	b(4.98,25.12,.15,.15,.045,.012,"3d7f83")
	b(4.80,24.62,.22,.09,.30,.09,"8f2f25")
	b(4.80,24.79,.22,.11,.03,.11,"6d251e")
	b(4.77,24.18,.21,.05,.62,.045,"a8662a")
	hang("meter_box",6.02,25.22,.10,"3f5f5b")
	# 서쪽 끝의 어두운 돌벽 칸: 선반에 흰 꽃 한 단지, 밑에는 둥근 돌
	b(6.97,24.2,.06,.92,2.5,.05,"s#4d4b45")
	for y: float in [23.95,24.62]:
		b(6.97,y,.087,.92,.012,.006,"2c2b28")
	b(7.45,24.2,.20,.10,2.5,.12,"2e2522")
	b(6.97,23.93,.21,.90,.045,.26,"3d322c")
	b(6.62,23.66,.16,.06,.50,.16,"3d322c")
	tube(tubes,wall*Vector3(6.80,24.03,.22),.05,.15,"c9c7be")
	for i in 40:
		var up := Vector3(dice.randf_range(-.11,.11),dice.randf_range(.0,.20),dice.randf_range(-.08,.08))
		card(wall*(Vector3(6.80,24.12,.22)+up),Vector3(.026,.026,.006) if i%2 else Vector3(.015,.055,.006),"e9e7de" if i%2 else "5d7f3b",Basis.from_euler(Vector3(dice.randf_range(-.8,.4),dice.randf()*TAU,0)))
	# 동쪽의 옆문: 위는 살 댄 유리, 아래는 흰 판
	b(1.84,24.18,.175,.60,1.50,.02,WOOD)
	b(1.84,24.55,.19,.52,.68,.012,"x#39413f")
	b(1.84,23.80,.19,.52,.62,.012,"2#b5b2a2")
	for i in 5:
		b(1.60+i*.12,24.55,.20,.022,.70,.016,"9a9b90")
	for i in 4:
		b(1.60+i*.16,23.80,.20,.028,.64,.016,WOOD)
	b(1.84,24.17,.20,.58,.05,.02,WOOD)
	# 튀어나온 함석 창고. 서쪽 옆면만 붉은 판이다.
	b(.66,24.10,.42,.64,2.24,.60,"6#5f6469")
	b(.99,24.10,.42,.02,2.24,.60,SIDING)
	for i in 4:
		b(1.002,24.10,.20+i*.145,.004,2.24,.010,"352b28")
	piece(wall*Vector3(.67,25.26,.44),Vector3(.74,.03,.70),"6#565b5f",wall.basis*Basis(Vector3.RIGHT,.10))
	for x: float in [.45,.85,4.8,5.5,6.9]:
		feet.append(wall*Vector3(x,23.4,.42))

# 단층집이 낮아지면서 드러나는 옆 이층집의 동쪽 박공. 바랜 잿빛 골판에 비스듬한 이음매가 하나 지난다.
func tall_gable() -> void:
	const L := 9.02
	const TIN := "2#6d6c68"
	b(L*.5,27.2,.05,L,2.4,.10,TIN)
	for i in 20:
		b(L*.5,28.4+(i+.5)*.105,.05,L*(1.-(i+.8)/20.),.11,.10,TIN)
	for i in range(1,int(L/.17)):
		var x := i*.17
		var top := 28.4+2.1*(1.-absf(x-L*.5)/(L*.5))
		b(x,(26.0+top)*.5,.102,.012,top-26.0,.006,"3a3936")
	piece(wall*Vector3(L*.68,28.45,.11),Vector3(L*.70,.05,.03),"3b3a37",wall.basis*Basis(Vector3.BACK,-.30))
	pipe_at([Vector3(L-.10,28.3,.16),Vector3(L-.10,26.0,.16)],.045,"b4b1a6")

# 유리 너머로 주름진 푸른 커튼이 보인다. 무늬는 바래서 군데군데 밝다.
func curtain_glass() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = CURTAIN
	var skin := ShaderMaterial.new()
	skin.shader = shader
	return skin

# 울타리 너머로 자란 어린 나무
func sapling() -> void:
	var root := Vector3(325.75,22.2,-250.65)
	for i in 6:
		var way := Vector3(dice.randf_range(-.8,.8),1.,dice.randf_range(-.45,.45))
		var tip := root+Vector3(way.x*1.3,4.1+dice.randf()*1.3,way.z*1.3)
		span(root,tip,.017,.017,"6a5a42")
		# 줄기 위쪽에서 잔가지가 갈라지고 잎은 가지를 따라 붙는다.
		for j in 9:
			var from := root.lerp(tip,.52+j*.055)
			var out := Vector3(dice.randf_range(-1.,1.),dice.randf_range(.2,1.),dice.randf_range(-1.,1.)).normalized()*dice.randf_range(.25,.52)
			span(from,from+out,.007,.007,"6a5a42")
			for k in 22:
				var p := from+out*dice.randf_range(.15,1.08)+Vector3(dice.randf_range(-.06,.06),dice.randf_range(-.06,.05),dice.randf_range(-.06,.06))
				card(p,Vector3(.034,.070,.006),SAPLING[k%3],Basis.from_euler(Vector3(dice.randf_range(-1.5,.3),dice.randf()*TAU,dice.randf_range(-.5,.5))))
