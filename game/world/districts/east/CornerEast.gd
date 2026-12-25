extends "res://world/districts/east/ShrineCorner.gd"
## 신사 북동쪽 골목에서 동쪽으로 이어지는 길. N033·N032·N031·N030·N028 사진에서 읽었다. 높이와 폭은 추정이다.
## 북쪽은 석축과 골판 울타리, 그 사이로 돌계단 둘. 남쪽은 녹슨 울타리 너머 낮은 기와집, 회벽 이층집, 붉은 골함석 집이다.
## 자리는 tools/world/corner_east.py와 같다.
const EAST_MID := [Vector2(321.8,251.1),Vector2(323.5,251.65),Vector2(325.,252.0),Vector2(326.4,252.45),Vector2(327.8,253.0),Vector2(329.2,253.6),Vector2(330.6,254.05),Vector2(332.,254.4),Vector2(333.5,254.7),Vector2(334.9,255.0),Vector2(336.4,255.4),Vector2(337.8,255.8),Vector2(339.2,256.15),Vector2(340.7,256.5),Vector2(342.2,256.7),Vector2(343.7,256.9),Vector2(345.2,257.1),Vector2(346.7,257.3),Vector2(348.2,257.5),Vector2(350.,257.85),Vector2(352.,258.3),Vector2(354.,258.75),Vector2(356.,259.3),Vector2(358.,259.95),Vector2(360.,260.6),Vector2(362.,261.15),Vector2(364.,261.5),Vector2(366.,261.75),Vector2(368.,261.9)]
const EAST_AT := [321.8,326.,328.,332.,336.,340.,344.,345.2,347.,349.,351.,353.,355.,357.,359.,361.,363.,365.,368.]
const EAST_Y := [23.60,23.66,23.55,23.37,23.42,23.42,23.30,23.40,23.62,23.93,24.28,24.63,24.94,25.24,25.54,25.84,26.09,26.29,26.45]
# 가운데 선에서 석축까지의 거리, 뒤 석축까지의 거리, 돌계단 위 마당의 높이. N030·N028 사진에서 읽었다.
const SIDE := .70
const BACK := 1.62
const DECK := 25.03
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
# 칠한 널. 결도 무늬도 없이 매끈하고, 하늘이 흐릿하게 비친다. 먼지 낀 자리만 덜 비친다.
const PAINTED := """
shader_type spatial;
uniform vec3 tint : source_color;
varying vec3 spot;
float chance(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float drift(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(chance(i),chance(i+vec2(1,0)),f.x),mix(chance(i+vec2(0,1)),chance(i+vec2(1,1)),f.x),f.y); }
void vertex(){ spot=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	vec2 at=vec2(spot.x+spot.z,spot.y);
	float dust=.6*drift(at*vec2(5.,1.3))+.4*drift(at*vec2(23.,7.));
	ALBEDO=tint;
	ROUGHNESS=mix(.40,.62,dust);
	SPECULAR=.45;
}
"""
const SAPLING := ["5d7f3b","76964c","4b6b31"]
# 사진의 은빛 기와는 볕에서도 푸른빛 도는 짙은 회색이다.
const SLATE_TILE := Color(.128,.166,.212)
const BOARD_DARK := "6#2e241c"

# "x#색"은 하늘이 비치는 창유리다.
func part_material(tint: String) -> Material:
	if tint.begins_with("v#"):
		var paint := ShaderMaterial.new()
		paint.shader = Shader.new()
		paint.shader.code = PAINTED
		paint.set_shader_parameter("tint",Color(tint.get_slice("#",1)))
		return paint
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
	tan_house()
	close("EastTanHouse_")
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

# 가운데 선의 x 자리에서 북쪽으로 d만큼 떨어진 점
func beside(x: float,d: float) -> Vector2:
	var line := shifted(d,0,EAST_MID.size()-1)
	for i in EAST_MID.size()-1:
		if x<=EAST_MID[i+1].x or i==EAST_MID.size()-2:
			return line[i].lerp(line[i+1],(x-EAST_MID[i].x)/(EAST_MID[i+1].x-EAST_MID[i].x))
	return line[-1]

# x0에서 x1까지 가운데 선의 꺾인 곳을 모두 지나는 나란한 선
func stretch(d: float,x0: float,x1: float) -> Array:
	var line := [beside(x0,d)]
	for i in EAST_MID.size():
		if EAST_MID[i].x>x0+.15 and EAST_MID[i].x<x1-.15:
			line.append(shifted(d,i,i)[0])
	line.append(beside(x1,d))
	return line

func all_at(line: Array,y: float) -> Array:
	return line.map(func(_p: Vector2) -> float: return y)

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
	var south := shifted(.04-SIDE,0,EAST_MID.size()-1)
	var north := shifted(SIDE-.04,0,EAST_MID.size()-1)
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
	var nook := []
	for p: Vector2 in [Vector2(329.3,SIDE-.05),Vector2(332.7,SIDE-.05),Vector2(332.7,BACK+.08),Vector2(329.3,BACK+.08)]:
		var q := beside(p.x,p.y)
		nook.append([Vector3(q.x,east_y(q.x)+.03,-q.y),Vector2(p.x-329.3,p.y-SIDE)])
	rows.append(nook)
	HareLaneTiles.lay(self,rows.slice(0,-1),grain,"EastTilesA")
	HareLaneTiles.lay(self,rows.slice(-1),grain,"EastTilesB")
	for item: Array in [[-SIDE-.10,.28,"s#66675a"],[SIDE-.02,.14,"s#5b594e"]]:
		var line := shifted(item[0],0,EAST_MID.size()-1)
		for i in line.size()-1:
			span(Vector3(line[i].x,east_y(line[i].x)-.10,-line[i].y),Vector3(line[i+1].x,east_y(line[i+1].x)-.10,-line[i+1].y),item[1],.26,item[2])
	# 길 밑과 집 앞의 빈 곳을 메운다.
	for i in range(0,27,3):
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
	var a := [Vector2(321.30,along(TURN_NORTH,321.30)-.01)]+stretch(SIDE,323.4,326.6)
	cut_stones(a,over(a,-.12),over(a,1.82),.14,31,"EastStonesA")
	cement_cap(a,over(a,1.79),.12,.24,"EastCapA")
	# 가운데: 두 계단 뒤의 높은 석축. 마름모로 물린 돌 사이를 회반죽이 메웠고, 동쪽 귀퉁이만 네모난 돌이다(N030·N031).
	var m := stretch(BACK,326.45,335.0)
	cut_stones(m,over(m,-.12),over(m,2.36),.16,32,"EastStonesB",[null,beside(336.25,BACK)],false,false,false,true)
	var nose := [beside(335.0,BACK),beside(336.25,BACK),beside(336.25,BACK+1.4)]
	cut_stones(nose,all_at(nose,24.90),all_at(nose,25.78),.03,42,"EastStonesC",[m[-2],null])
	# 동쪽 마당의 뒤 석축. 윗집으로 오르는 돌계단 자리만 트여 있고, N028의 문 앞까지 이어진다.
	var back := [beside(337.60,BACK+1.2)]+stretch(BACK-.02,337.60,344.44)
	cut_stones(back,all_at(back,24.95),all_at(back,25.57),.03,43,"EastStonesG",[],false,true)
	# 계단 옆에서 마당 앞까지. 서쪽 끝은 큰 막돌이 계단을 따라 낮아진다.
	var front := [beside(332.3,SIDE),beside(333.1,SIDE),beside(333.9,SIDE)]+stretch(SIDE,334.75,341.2)
	var tops := []
	for p: Vector2 in front:
		tops.append(minf(DECK-.06,23.64+maxf(0.,p.x-332.3)*.66))
	cut_stones(front,over(front,-.12),tops,.12,33,"EastStonesD",[],false,false,false,false,true)
	var kerb := stretch(SIDE+.075,334.4,343.4)
	for i in kerb.size()-1:
		span(Vector3(kerb[i].x,DECK-.03,-kerb[i].y),Vector3(kerb[i+1].x,DECK-.03,-kerb[i+1].y),.42,.26,"s#75797a")
	# N028 앞은 갓 없이 돌이 드러나고, 문 옆에서 층층이 높아진다.
	var gate_part := stretch(SIDE,341.2,344.45)
	cut_stones(gate_part,over(gate_part,-.12),all_at(gate_part,DECK+.05),.14,37,"EastStonesE",[],false,true)
	var tall := [beside(344.45,SIDE),beside(345.0,SIDE),beside(345.45,SIDE)]+stretch(SIDE,346.7,349.1)+[Vector2(348.95,260.0),Vector2(348.75,261.8)]
	cut_stones(tall,over(tall,-.12),[25.22,25.36,25.60]+all_at(tall.slice(3),25.72),.14,38,"EastStonesF",[],false,true)
	var step := [beside(344.47,BACK+.6),beside(344.47,SIDE+.05)]
	cut_stones(step,all_at(step,24.9),all_at(step,25.30),.02,47,"EastStonesH",[],false,true)
	# 돌계단 위 마당의 시멘트 바닥
	# 참의 동쪽 끝을 막는 돌과, 골함석 밑의 틈을 가린 널
	var close_at := [beside(344.44,BACK+.10),beside(344.44,SIDE+.10)]
	cut_stones(close_at,all_at(close_at,DECK-.1),all_at(close_at,25.44),.04,39,"EastStonesJ",[],false,true)
	var sill := [beside(343.7,BACK+.16),beside(346.3,BACK+.16)]
	piece(Vector3((sill[0].x+sill[1].x)*.5,25.60,-(sill[0].y+sill[1].y)*.5),Vector3(2.65,.70,.04),"6#4b4038",turn_of(sill[0],sill[1]))
	# 석축에서 나와 길바닥으로 꺾인 흰 배수관(N030)
	var spill := beside(337.35,SIDE-.14)
	var root := beside(337.35,SIDE+.12)
	pipe_at([Vector3(root.x,east_y(root.x)+1.32,-root.y),Vector3(spill.x,east_y(spill.x)+1.34,-spill.y),Vector3(spill.x,east_y(spill.x)+.04,-spill.y)],.045,"b4bab0")
	var deck_in := stretch(SIDE+.05,334.7,344.6)
	var deck_out := stretch(BACK+.12,334.7,344.6)
	var cells := []
	for i in deck_in.size()-1:
		var cell := []
		for p: Vector2 in [deck_in[i],deck_in[i+1],deck_out[i+1],deck_out[i]]:
			cell.append([Vector3(p.x,DECK,-p.y),p*.6])
		cells.append(cell)
	floor_sheet(cells,"EastDeck")
	# 서쪽 계단 위의 참
	var rest_in := stretch(SIDE+.10,325.3,327.45)
	var rest_out := stretch(2.6,325.3,327.45)
	var rest := []
	for i in rest_in.size()-1:
		var cell := []
		for p: Vector2 in [rest_in[i],rest_in[i+1],rest_out[i+1],rest_out[i]]:
			cell.append([Vector3(p.x,25.33,-p.y),p*.6])
		rest.append(cell)
	floor_sheet(rest,"EastRest")
	# 석축 뒤의 흙
	var fills := [[stretch(SIDE+.04,321.8,325.3),stretch(3.1,321.8,325.3),25.32],[stretch(SIDE+.04,325.3,326.6),stretch(3.1,325.3,326.6),25.28],[stretch(SIDE+.12,326.6,327.3),stretch(BACK,326.6,327.3),25.28],[stretch(BACK+.17,326.6,336.2),stretch(3.0,326.6,336.2),25.72],[stretch(BACK+.10,337.65,343.7),stretch(3.2,337.65,343.7),25.54],[stretch(2.55,336.2,337.7),stretch(3.4,336.2,337.7),25.46],[stretch(BACK+.5,343.7,348.7),stretch(4.2,343.7,348.7),25.56],[stretch(SIDE+.05,344.5,345.45),stretch(3.6,344.5,345.45),25.16],[stretch(SIDE+.05,345.45,348.95),stretch(3.6,345.45,348.7),25.40],[stretch(SIDE+.05,334.75,344.5),stretch(BACK+.1,334.75,344.5),24.98]]
	for item: Array in fills:
		var far: Array = item[1].duplicate()
		far.reverse()
		prism(item[0]+far,21.6,item[2],"s#8f8b80" if item[2]<25.0 or item[2]==25.56 else "s#5f5b45")

func floor_sheet(cells: Array,title: String) -> void:
	var rows := []
	for cell: Array in cells:
		rows.append([cell.map(func(v: Array) -> Vector3: return v[0]),cell.map(func(v: Array) -> Vector2: return v[1]),cell.map(func(_v: Array) -> Color: return Color(.40,.39,.37))])
	var skin := cement_skin(1.6)
	skin.vertex_color_use_as_albedo = true
	sheet(rows,skin,title)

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
	var foot := beside(329.65,1.20)
	var up := Vector2(-.940,-.341)
	stone_flight(foot,up,10,23.45,25.34,.95,.25,.80)
	# 골목 쪽 옆면도 같은 석축이다. 윗선이 단을 따라 내려온다.
	var skirt := [beside(326.6,SIDE),beside(327.4,SIDE),beside(328.5,SIDE),beside(329.68,SIDE)]
	cut_stones(skirt,over(skirt,-.12),[25.40,25.42,24.68,23.74],.05,39,"EastSkirtA",[],false,false,false,false,true)
	for i in 3:
		var lid := [[25.40,25.42],[25.42,24.68],[24.68,23.74]]
		var p0: Vector2 = skirt[i]+Vector2(-.02,.07)
		var p1: Vector2 = skirt[i+1]+Vector2(-.02,.07)
		span(Vector3(p0.x,lid[i][0]-.03,-p0.y),Vector3(p1.x,lid[i][1]-.03,-p1.y),.19,.09,"s#7d796f")
	# 단을 거슬러 비스듬히 내려오는 가는 쇠 난간
	var a := foot+up*.15+Vector2(.341,-.940)*.30
	var c := a+up*2.5
	gear.pipe([Vector3(a.x,23.5,-a.y),Vector3(a.x,24.35,-a.y),Vector3(c.x,26.12,-c.y),Vector3(c.x,25.3,-c.y)],.021,"5b4438",false)
	step_weeds(foot,up,8,23.42,25.34)
	# 전봇대 옆 계단: 좁고 가파른 열 단. 석축과의 사이는 비스듬한 시멘트가 메운다(N031).
	foot = beside(332.2,1.13)
	var end := beside(334.75,1.13)
	up = (end-foot).normalized()
	stone_flight(foot,up,10,23.37,DECK,.45,.27,.80)
	var slope := []
	for i in 6:
		var from := foot+up*(i*.49)
		var to := foot+up*((i+1)*.49)
		var left := Vector2(-up.y,up.x)
		var y0 := 23.45+i*.49*.612
		var y1 := 23.45+(i+1)*.49*.612
		slope.append([[Vector3(from.x+left.x*.38,minf(y0,DECK),-from.y-left.y*.38),from*.6],[Vector3(to.x+left.x*.38,minf(y1,DECK),-to.y-left.y*.38),to*.6],[Vector3(to.x+left.x*.60,minf(y1+.16,DECK+.02),-to.y-left.y*.60),to*.6+left*.2],[Vector3(from.x+left.x*.60,minf(y0+.16,DECK+.02),-from.y-left.y*.60),from*.6+left*.2]])
	floor_sheet(slope,"EastRamp")
	# 가는 쇠 난간. 계단 중턱에서 시작해 마당 끝까지 갓 위에 낮게 이어진다.
	a = foot+up*1.05-Vector2(-up.y,up.x)*.40
	var tops := [Vector3(a.x,24.02,-a.y),Vector3(a.x,24.78,-a.y),Vector3(beside(334.7,SIDE+.12).x,DECK+.66,-beside(334.7,SIDE+.12).y)]
	gear.pipe([tops[0],tops[1]],.019,"37302c",false)
	tops.pop_front()
	for x: float in [334.95,336.75,338.75,340.75,342.75]:
		var p := beside(x,SIDE+.12)
		tops.append(Vector3(p.x,DECK+.67,-p.y))
		gear.pipe([Vector3(p.x,DECK+.05,-p.y),tops[-1]],.018,"37302c" if x<340. else "57463d",false)
	gear.pipe(tops,.019,"3b302b",false)
	# 마당에서 윗집으로 오르는 넓은 돌 세 단
	var at := Vector2(337.2,257.95)
	var turn := turn_of(Vector2.ZERO,Vector2(.966,.26))
	var edge := [beside(336.27,BACK),beside(337.60,BACK)]
	var deep: Vector2 = beside(336.27,BACK+1.)-edge[0]
	stone_flight((edge[0]+edge[1])*.5+deep*.02,deep.normalized(),3,DECK,25.47,.45,.32,1.28)
	# 윗집 어귀의 나무 기둥과 처마
	for s: float in [-1.05,1.05]:
		piece(Vector3(at.x-.2+s*.966,26.4,-at.y-.75-s*.26),Vector3(.12,2.6,.12),"4a3d32",turn)
	piece(Vector3(at.x-.2,27.7,-at.y-.80),Vector3(2.9,.09,1.2),"4#4f4236",turn*Basis(Vector3.RIGHT,.14))
	piece(Vector3(at.x-.2,27.77,-at.y-.80),Vector3(2.95,.05,1.25),"43474b",turn*Basis(Vector3.RIGHT,.14))
	# 전봇대는 큰 돌 담 앞, 길가에 선다
	var post := Vector3(beside(333.6,SIDE-.16).x,east_y(333.6)-.02,-beside(333.6,SIDE-.16).y)
	var pole := Transform3D(Basis(Vector3.UP,1.871),post)
	steel_pole(pole)
	# 모퉁이 전봇대에서 골목을 따라 건너온 전선과 집으로 내린 인입선
	gear.link(CORNER_POLE,pole)
	for item: Array in [[pole,6.15,Vector3(337.75,28.05,-253.75),.10],[pole,5.78,Vector3(337.95,27.95,-253.80),.16],[CORNER_POLE,5.78,Vector3(332.45,28.15,-252.25),.85],[CORNER_POLE,5.30,Vector3(332.47,27.95,-252.05),1.0]]:
		gear.wire(item[0]*Vector3(.22,item[1],0),item[2],item[3],.018)
	pole_band(post+Vector3.UP*.94,.128)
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
	var brown := stretch(SIDE-.01,321.8,326.4)
	# 서쪽 울타리(ShrineCorner.gd)의 끝에서 바로 이어 받는다.
	brown[0] = Vector2(321.3,along(TURN_NORTH,321.3)-.08)
	wave_fence(brown,over(brown,1.86),all_at(brown,.95),"EastWave")
	# 시멘트 블록 한 단 위에 갈색 골함석이 계단 뒤를 한 줄로 두른다. 비치지 않는 판이다.
	var tan := stretch(BACK+.07,328.25,336.25)
	for i in tan.size()-1:
		block_course([tan[i],tan[i+1]],(east_y(tan[i].x)+east_y(tan[i+1].x))*.5+2.35,.25)
	# 그 서쪽은 울타리가 한 뼘 낮고 발치에 짧은 널을 대었다(N032).
	var short := stretch(BACK+.05,326.5,328.2)
	wave_fence(short,over(short,2.40),all_at(short,.86),"EastTanA","85786c",true,true)
	var paling := turn_of(short[0],short[-1])
	for i in 9:
		var p: Vector2 = short[0].lerp(short[-1],(i+.5)/9.)
		piece(Vector3(p.x,east_y(p.x)+2.47,-p.y)+paling.z*.03*signf(paling.z.z),Vector3(.075,.17+.03*sin(i*2.),.018),["8d7b62","7c6a53"][i%2],paling)
	var tall := []
	for p: Vector2 in tan:
		tall.append(lerpf(1.02,1.30,clampf((p.x-329.)/7.,0.,1.)))
	wave_fence(tan,over(tan,2.59),tall,"EastTan","85786c",true,true)
	var turn := [beside(336.22,BACK+.07),beside(336.22,BACK+1.5)]
	block_course(turn,25.77,.25)
	wave_fence(turn,[26.01,26.01],[1.30,1.30],"EastTanB","85786c",true,true)
	old_yard()
	# 남쪽의 녹슨 골판. 아래는 길보다 낮은 마당이다.
	# 울타리는 곁채 앞에서 끝난다. 사진처럼 눈높이쯤이라 그 너머로 기와지붕이 넓게 보인다(N032·N033).
	var rusty := shifted(-SIDE-.24,0,6)
	rusty[-1] = rusty[5].lerp(rusty[6],.22)
	rust_fence(rusty,-.35,2.22)

# 돌계단 위 윗집 어귀. N030 사진에서 읽었다. 시멘트 블록 단 위에 바랜 함석을 이어 둘렀고,
# 돌계단 끝에는 붉은 널문과 오래된 나무 기둥이 비스듬한 버팀목에 기대 서 있다.
func old_yard() -> void:
	# 돌계단 동쪽으로: 바랜 갈색, 붉은 칠, 비바람에 센 널, 흰 함석(N030·N028)
	var a := stretch(BACK+.05,337.65,339.4)
	for i in a.size()-1:
		block_course([a[i],a[i+1]],25.56,.24)
	wave_fence(a,all_at(a,25.79),[1.06,1.04,1.04],"EastTanC","857b70",true,true)
	var c := stretch(BACK+.05,339.4,342.2)
	block_course([c[0],c[1]],25.56,.20)
	wave_fence(c,all_at(c,25.70),all_at(c,.98),"EastTanF","96705a",true,true)
	side_gate()
	var grey := stretch(BACK+.05,342.2,343.72)
	board_run(grey,25.58-east_y(343.),1.16,["8f8a80","857f75","99948a"])
	# 높은 돌 위에 바로 선 검게 탄 널과 흰 함석
	var burnt := [beside(345.35,SIDE+.16),beside(346.1,SIDE+.16)]
	board_run(burnt,25.60-east_y(345.7),1.45,["3a332d","2f2a26","453c34"])
	var d := [beside(346.1,SIDE+.14)]+stretch(SIDE+.14,346.9,349.0)+[Vector2(348.80,260.0),Vector2(348.60,261.7)]
	wave_fence(d,all_at(d,25.70),all_at(d,1.36),"EastTanG","b9bfc1",true,true)
	# 널문
	var u := Vector2(.966,.26)
	var spin := turn_of(Vector2.ZERO,u)
	var gate: Vector2 = shifted(3.10,10,11)[0]+u*.62
	for i in 7:
		var p := gate+u*(i*.135)
		var h := 1.95+dice.randf_range(-.10,.08)
		piece(Vector3(p.x,25.46+h*.5,-p.y-dice.randf()*.012),Vector3(.128,h,.022),["4d3a2e","564234","44342a"][i%3],spin*Basis(Vector3.BACK,dice.randf_range(-.012,.012)))
	for y: float in [25.87,27.07]:
		var mid := gate+u*.405-Vector2(-.26,.966)*.03
		piece(Vector3(mid.x,y,-mid.y),Vector3(1.0,.07,.04),"3f2f24",spin)
	# 기둥과 버팀목
	var stand: Vector2 = beside(337.75,BACK+.45)
	var post := Vector3(stand.x+.08,25.4,-stand.y)
	bar(post,post+Vector3(.05,3.9,0),.16,"4d3f33")
	bar(post+Vector3(.02,3.35,.02),post+Vector3(-1.15,1.95,-.12),.09,"5f5040")
	bar(post+Vector3(.02,2.2,.03),post+Vector3(.75,.75,.03),.07,"574838")
	piece(post+Vector3(.03,2.75,.09),Vector3(.11,.30,.012),"8f897c")

# N028 석축 위의 쪽문. 좁은 마당 안쪽에 흰 문, 합판과 녹슨 함석, 짙은 골판이 섞여 있다.
func side_gate() -> void:
	var front := shifted(BACK-.52,15,16)
	var u: Vector2 = (front[1]-front[0]).normalized()
	var n := Vector2(-u.y,u.x)
	var spin := turn_of(front[0],front[1])
	var from: Vector2 = front[0]+n*1.05-u*.55
	var y := 25.58
	var put := func(x: float,h: float,z: float,wide: float,tall: float,deep: float,tint: String) -> void:
		var at := from+u*x-n*z
		piece(Vector3(at.x,y+h,-at.y),Vector3(wide,tall,deep),tint,spin)
	put.call(.75,-.02,.22,1.9,.06,.60,"s#76736a")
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
	var wall_line := [from+u*1.08,beside(345.36,SIDE+.20)]
	wave_fence(wall_line,[y,y],[1.75,1.75],"EastTanH","5d5a58")
	# 녹슨 쇠기둥과 비스듬한 버팀대, 처마의 흰 관
	var post := from+u*.42-n*.98
	bar(Vector3(post.x,y-.05,-post.y),Vector3(post.x-.04,y+2.25,-post.y),.050,"5c463c")
	var lean := from+u*(-.5)-n*.98
	bar(Vector3(lean.x,y+1.5,-lean.y),Vector3(post.x,y+2.1,-post.y),.045,"5c463c")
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
func long_roof(u0: float,u1: float,v0: float,v1: float,eave: float,peak: float,out: Vector2,parts: int,board: String,title: String,tile := SLATE_TILE,south := tile) -> void:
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
		pantiles(tool,wall*Vector3(u0-.35,peak+.10,-mid),wall.basis*Vector3.RIGHT,wall.basis*Vector3(0,-fall,-side).normalized(),long,slope,parts,PackedVector2Array(),south if side<0. else tile,.45,.62 if tile==SLATE_TILE else .14)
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

# 긴 집 서쪽 끝의 낮은 흰 회벽집(N037). 붉은 함석을 인 맞배지붕이고, 서쪽 박공에 검은 뼈대와 작은 차양이 있다.
# 사진에서 처마와 용마루의 방향과 올려본 각을 재어 자리와 키를 잡았다. x는 동쪽, z는 골목 쪽이다.
func rust_house() -> void:
	const LONG := 5.9
	const DEEP := 6.6
	const PEAK := 30.90
	const FALL := .633
	const MID := DEEP*.5
	const OUT := .66
	const DARK := "3a2f28"
	frame(Vector3(305.44,0,-252.53),Vector3(.943,0,-.332))
	var base := wall
	var eave := PEAK-FALL*MID-.13
	var lime := stucco("e6e4dc",0.,.45,3.6,0.)
	plaster_face(0.,24.6,LONG,eave,0.,lime,"RustHouseFront")
	b(LONG*.5,eave-.09,.03,LONG,.16,.07,DARK)
	for x: float in [.05,1.45,2.9,4.35,LONG-.05]:
		b(x,(24.6+eave)*.5,.012,.10,eave-24.6,.03,DARK)
	b(2.2,27.35,.02,1.2,.75,.05,"4#4b3b30")
	# 지붕 두 면. 잔골을 접은 함석을 두 줄로 겹쳤다.
	var skin := ribbed_skin("8c6056",.076,.30,.05,1.,.30)
	var slope := Vector2(MID+OUT,FALL*(MID+OUT)).length()
	var tilt := atan(FALL)
	for side: float in [1.,-1.]:
		var right := base.basis*Vector3(side,0,0)
		var up := base.basis*Vector3(0,sin(tilt),-side*cos(tilt))
		var foot := base*Vector3(-.55 if side>0. else LONG+.12,PEAK-FALL*(MID+OUT),-MID+side*(MID+OUT))
		var face := Transform3D(Basis(right,up,right.cross(up)),foot)
		ribbed(face,box_poly(0.,0.,LONG+.67,slope),[0.,slope*.52],skin,func(x: float,row: int) -> float: return .24+.14*sin(x*2.7+row*1.9),"RustHouseRoof%d" % int(side),[],.076,.010)
		# 지붕널과 처마 밑 서까래, 홈통
		var turn := base.basis*Basis(Vector3.RIGHT,side*tilt)
		var middle := base*Vector3(LONG*.5-.22,PEAK-FALL*(MID+OUT)*.5-.05,-MID+side*(MID+OUT)*.5)
		piece(middle,Vector3(LONG+.60,.05,slope-.03),"4#5b4a3c",turn)
		b(LONG*.5-.22,PEAK-FALL*(MID+OUT)-.03,-MID+side*(MID+OUT-.03),LONG+.62,.09,.035,DARK)
		for i in 12:
			var x := -.40+i*(LONG+.3)/11.
			piece(base*Vector3(x,PEAK-FALL*(MID+OUT*.5)-.12,-MID+side*(MID+OUT*.5)),Vector3(.05,.07,OUT*1.15),"4#4a3a2e",turn)
		# 서쪽 박공 널
		piece(base*Vector3(-.54,PEAK-FALL*(MID+OUT)*.5-.09,-MID+side*(MID+OUT)*.5),Vector3(.035,.17,slope),DARK,turn)
	b(LONG*.5-.22,PEAK+.05,-MID,LONG+.72,.07,.30,"8f8a84")
	b(LONG*.5-.22,PEAK+.11,-MID,LONG+.72,.07,.14,"a09b94")
	tube(tubes,base*Vector3(LONG*.5-.2,PEAK-FALL*(MID+OUT)-.09,OUT+.07),.05,.01,"4b423b")
	gear.pipe([base*Vector3(-.5,PEAK-FALL*(MID+OUT)-.07,OUT+.06),base*Vector3(LONG,PEAK-FALL*(MID+OUT)-.11,OUT+.06)],.05,"5b5048")
	gear.pipe([base*Vector3(.35,PEAK-FALL*(MID+OUT)-.12,OUT+.05),base*Vector3(.35,eave-.20,.08),base*Vector3(.35,24.7,.08)],.036,"d9d6cc")
	# 서쪽 박공. x가 북에서 남으로 가는 면이다.
	wall = Transform3D(base.basis*Basis(Vector3.UP,-PI*.5),base*Vector3(0,0,-DEEP))
	plaster_face(0.,24.6,DEEP,eave,0.,lime,"RustHouseSide")
	sheet(turned([[[Vector3(0,eave,0),Vector3(DEEP,eave,0),Vector3(MID,PEAK-.13,0),Vector3(MID-.01,PEAK-.13,0)],
		[Vector2(0,eave-24.6),Vector2(DEEP,eave-24.6),Vector2(MID,PEAK-24.7),Vector2(MID,PEAK-24.7)]]]),lime,"RustHousePeak")
	b(DEEP*.5,eave-.02,.02,DEEP,.11,.05,DARK)
	b(DEEP*.5,27.05,.018,DEEP,.07,.04,DARK)
	for x: float in [.06,1.6,3.3,4.5,5.5,DEEP-.06]:
		var top := PEAK-.16-FALL*absf(x-MID)
		b(x,(24.6+top)*.5,.014,.07,top-24.6,.035,DARK)
	# 남쪽 칸의 어두운 창과 낮은 함석 차양
	b(4.55,26.95,.02,1.5,.95,.05,"23211f")
	b(4.55,26.95,.05,.05,.95,.03,DARK)
	b(4.55,26.45,.05,1.6,.06,.06,DARK)
	var hood := Transform3D(wall.basis*Basis(Vector3.RIGHT,.32),wall*Vector3(4.55,27.60,.33))
	piece(hood.origin,Vector3(2.5,.03,.74),"m#7d6a58",hood.basis)
	b(4.55,27.48,.68,2.5,.07,.03,"4#5b4638")
	for x: float in [3.4,5.7]:
		piece(wall*Vector3(x,27.38,.33),Vector3(.045,.045,.72),"4#54402f",wall.basis*Basis(Vector3.RIGHT,.32))
	# 끝채를 걷어 드러난 긴 집의 서쪽 벽과, 사이를 막는 뒷벽
	wall = base
	for i in 12:
		var deep := 1.25+(i+.5)*.93
		var top := 27.75+.29*minf(deep-1.25,12.4-deep)
		b(LONG+.12,(24.6+top)*.5,3.95-deep,.12,top-24.6,.94,"6#4a3b2f")
	b(LONG*.5,26.9,-DEEP,LONG,4.0,.10,"s#b9b5aa")
	wall = Transform3D.IDENTITY

# 긴 집 뒤, 윗길에서 보이는 흰 널벽 이층집(N022). 서쪽 끝채는 합각지붕, 뒤채는 모임지붕이고 진한 기와를 인다.
# N022 사진의 방위표는 150도쯤 돌아가 있다. 붉은 지붕 집과 오르막길이 놓인 방향으로 바로잡아 자리를 쟀다.
# x는 동쪽, z는 남쪽(긴 집 쪽)이고 아래에서 v는 북쪽으로 잰 깊이다.
func board_house() -> void:
	const FOOT := 25.7
	const EAVE := 33.0
	const FALL := .45
	const OUT := .60
	const TILE := Color(.130,.148,.176)
	const WHITE := "v#e3e2da"
	const DARK := "3a322c"
	frame(Vector3(306.2,0,-262.65),Vector3(.961,0,-.276))
	var base := wall
	# 벽. [시작 x, 시작 v, 길이, 바라보는 쪽(0 남, 1 동, 2 북, 3 서)]
	for side: Array in [[0.,0.,9.95,0],[9.95,0.,8.6,1],[4.3,8.6,5.65,2],[4.3,4.6,4.0,3],[0.,4.6,4.3,2],[0.,0.,4.6,3]]:
		var way: int = side[3]
		var from: Vector3 = [Vector3(side[0],0,-side[1]),Vector3(side[0],0,-side[1]),Vector3(side[0]+side[2],0,-side[1]),Vector3(side[0],0,-side[1]-side[2])][way]
		wall = base*Transform3D(Basis(Vector3.UP,way*PI*.5),from)
		white_boards(side[2],FOOT,EAVE,WHITE)
		match way:
			0:
				for x: float in [4.6,7.8]:
					tin_window(x,31.6,.05,1.6,1.1)
			1:
				tin_window(2.2,31.6,.05,1.6,1.1)
				tin_window(6.2,31.6,.05,.8,.6)
				tin_window(2.2,28.4,.05,1.6,1.1)
			2:
				if side[2]>5.:
					tin_window(1.5,31.6,.05,1.6,1.1)
					tin_window(4.1,31.6,.05,1.6,1.1)
					tin_window(4.1,28.4,.05,1.6,1.1)
	wall = base
	# 처마 밑의 흰 널과 홈통
	b(1.85,EAVE+.06,-2.3,4.9,.15,5.8,WHITE)
	b(7.125,EAVE+.06,-4.3,6.85,.15,9.8,WHITE)
	var y := EAVE+.02
	for run: Array in [[Vector3(-.6,y,.66),Vector3(10.55,y,.66)],[Vector3(-.66,y,.6),Vector3(-.66,y,-5.2)],[Vector3(-.6,y,-5.26),Vector3(3.7,y,-5.26)],
			[Vector3(3.64,y,-5.2),Vector3(3.64,y,-9.2)],[Vector3(3.7,y,-9.26),Vector3(10.55,y,-9.26)],[Vector3(10.61,y,.6),Vector3(10.61,y,-9.2)]]:
		gear.pipe([base*run[0],base*run[1]],.05,DARK)
	for spot: Vector2 in [Vector2(-.05,.06),Vector2(-.05,-4.66),Vector2(10.0,.06)]:
		gear.pipe([base*Vector3(spot.x-.4,EAVE,spot.y+.3),base*Vector3(spot.x,EAVE-.45,spot.y),base*Vector3(spot.x,FOOT+.9,spot.y)],.034,DARK)
	# 기와 지붕
	var k := sqrt(1.+FALL*FALL)
	var peak := EAVE+FALL*2.9
	var top := EAVE+FALL*3.425
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var right := base.basis*Vector3.RIGHT
	var north := base.basis*Vector3.FORWARD
	for side: float in [1.,-1.]:
		# 끝채의 두 면. 서쪽 아래 귀는 합각 밑의 지붕과 만난다.
		pantiles(tool,base*Vector3(-.6,peak+.10,-2.3),right,base.basis*Vector3(0,-FALL,side).normalized(),7.2,2.9*k,6,
			PackedVector2Array([Vector2(.65,0),Vector2(7.2,0),Vector2(4.3,2.9*k),Vector2(0,2.9*k),Vector2(1.05,1.85*k),Vector2(.65,1.85*k)]),TILE,.30,.62)
		# 뒤채의 남북 면
		pantiles(tool,base*Vector3(3.7,top+.10,-4.3+side*1.475),right,base.basis*Vector3(0,-FALL,side).normalized(),6.85,3.425*k,6,
			PackedVector2Array([Vector2(3.425,0),Vector2(6.85,3.425*k),Vector2(0,3.425*k)]),TILE,.30,.62)
		# 뒤채의 동서 면
		pantiles(tool,base*Vector3(7.125,top+.10,.6),north,base.basis*Vector3(side,-FALL,0).normalized(),9.8,3.425*k,6,
			PackedVector2Array([Vector2(3.425,0),Vector2(6.375,0),Vector2(9.8,3.425*k),Vector2(0,3.425*k)]),TILE,.30,.62)
	pantiles(tool,base*Vector3(.45,EAVE+FALL*1.05+.10,.6),north,base.basis*Vector3(-1.,-FALL,0).normalized(),5.8,1.05*k,6,
		PackedVector2Array([Vector2(1.05,0),Vector2(4.75,0),Vector2(5.8,1.05*k),Vector2(0,1.05*k)]),TILE,.30,.62)
	# 현관 위의 낮은 지붕
	pantiles(tool,base*Vector3(-.02,31.28,-.25),north,base.basis*Vector3(-1.,-FALL,0).normalized(),3.9,1.15*k,8,PackedVector2Array(),TILE,.30,.62)
	tiled(tool,"BoardHouseRoof")
	# 용마루와 귀마루
	var lines := [[Vector3(.05,peak+.24,-2.3),Vector3(6.6,peak+.24,-2.3)],[Vector3(7.125,top+.24,-2.8),Vector3(7.125,top+.24,-5.8)],
		[Vector3(.45,EAVE+FALL*1.05+.20,-.45),Vector3(-.6,EAVE+.22,.6)],[Vector3(.45,EAVE+FALL*1.05+.20,-4.15),Vector3(-.6,EAVE+.22,-5.2)]]
	for turn: Vector2 in [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
		lines.append([Vector3(7.125,top+.20,-4.3+turn.y*1.475),Vector3(7.125+turn.x*3.425,EAVE+.22,-4.3+turn.y*4.9)])
	for line: Array in lines:
		var a: Vector3 = base*(line[0] as Vector3)
		var c: Vector3 = base*(line[1] as Vector3)
		var look := Basis.looking_at(c-a,Vector3.UP)
		piece((a+c)*.5,Vector3(.24,.20,a.distance_to(c)),"2f3236",look)
		piece((a+c)*.5+Vector3.UP*.12,Vector3(.14,.07,a.distance_to(c)+.06),"3a3d41",look)
		piece(c+Vector3.UP*.05,Vector3(.30,.34,.10),"2a2d30",look)
	# 합각의 흰 벽과 박공널, 둥근 숨구멍
	wall = Transform3D(base.basis*Basis(Vector3.UP,-PI*.5),base*Vector3(.45,0,-4.6))
	for i in 16:
		b(2.3,EAVE+.45+(i+.5)*.054,.0,3.8*(1.-(i+.9)/16.),.056,.08,WHITE)
	for side: float in [-1.,1.]:
		# 박공 처마 밑의 널
		piece(wall*Vector3(2.3+side*.95,peak-.43,-1.6),Vector3(2.08,.05,4.0),WHITE,wall.basis*Basis(Vector3.BACK,-side*atan(FALL)))
		piece(wall*Vector3(2.3+side*.92,peak-.40,.42),Vector3(2.08,.19,.05),WHITE,wall.basis*Basis(Vector3.BACK,-side*atan(FALL)))
	tube(tubes,wall*Vector3(2.3,EAVE+.82,.05),.09,.03,"4a5648")
	# 현관: 기둥과 도리, 안쪽의 어두운 미닫이
	wall = Transform3D(base.basis*Basis(Vector3.UP,-PI*.5),base*Vector3(0,0,-4.6))
	b(2.15,28.75,.06,2.2,3.0,.06,"4#3d3029")
	for i in 5:
		b(1.15+i*.50,28.75,.10,.05,3.0,.04,"2b2320")
	b(2.40,30.66,1.0,3.7,.14,.10,"4#4a3a30")
	for x: float in [.65,4.15]:
		b(x,28.70,1.0,.11,3.8,.11,"4#4a3a30")
	gear.pipe([wall*Vector3(.45,30.78,1.22),wall*Vector3(4.35,30.75,1.22)],.045,DARK)
	yard_front()
	# 오르막길 가장자리의 시멘트 담. 길을 따라 비스듬히 오른다.
	wall = Transform3D.IDENTITY
	var rail := [Vector3(301.95,27.80,-262.4),Vector3(302.30,27.95,-264.2),Vector3(302.75,28.20,-266.0),Vector3(303.75,28.72,-268.2),Vector3(304.95,29.45,-270.1),Vector3(306.15,30.22,-272.0),Vector3(307.45,30.75,-273.9)]
	for i in 6:
		var a: Vector3 = rail[i]
		var c: Vector3 = rail[i+1]
		var way := Basis.looking_at(c-a,Vector3.UP)
		var long := a.distance_to(c)
		piece((a+c)*.5+Vector3.DOWN*.30,Vector3(.14,2.5,long+.05),"s#a39b86",way)
		piece((a+c)*.5+Vector3.UP*.96,Vector3(.20,.06,long+.05),"s#8d8674",way)

# 앞마당 남쪽. 등불 기둥 앞에서 꺾인 시멘트 담, 어두운 널문, 다시 이어지는 낮은 담(N022).
func yard_front() -> void:
	wall = Transform3D.IDENTITY
	for run: Array in [[Vector3(301.95,28.75,-262.45),Vector3(303.10,28.75,-262.15)],[Vector3(304.35,28.35,-261.80),Vector3(305.35,28.35,-261.55)]]:
		var a: Vector3 = run[0]
		var c: Vector3 = run[1]
		var way := Basis.looking_at(Vector3(c.x-a.x,0,c.z-a.z),Vector3.UP)
		var long := Vector2(c.x-a.x,c.z-a.z).length()
		piece(Vector3((a.x+c.x)*.5,a.y-1.35,(a.z+c.z)*.5),Vector3(.15,2.7,long),"s#a39b86",way)
		piece(Vector3((a.x+c.x)*.5,a.y+.03,(a.z+c.z)*.5),Vector3(.21,.06,long+.06),"s#8d8674",way)
	# 앞마당의 흙바닥
	prism([Vector2(302.3,262.4),Vector2(306.2,261.4),Vector2(309.6,272.4),Vector2(306.6,272.4),Vector2(303.6,267.9)],25.5,26.86,"s#77736a")
	var gate := Vector3(1.25,0,.35).normalized()
	for i in 9:
		piece(Vector3(303.16,27.45,-262.13)+gate*(.07+i*.135),Vector3(.125,1.5,.03),"4#4a382c",Basis.looking_at(gate.cross(Vector3.UP),Vector3.UP))

# 가로로 붙인 넓은 흰 널. 널 사이의 가는 골만 어둡다.
func white_boards(long: float,low: float,high: float,tint: String) -> void:
	b(long*.5,(low+high)*.5,-.03,long,high-low,.06,"77756e")
	var rows := roundi((high-low)/.30)
	var tall := (high-low)/rows
	for i in rows:
		b(long*.5,low+(i+.5)*tall,.012,long+.03,tall-.012,.03,tint)
	for x: float in [0.,long]:
		b(x,(low+high)*.5,.02,.06,high-low,.05,tint)

# 물러난 집과 집 사이의 바닥. 언덕 위에서 내려다보면 땅이 빈 자리로 하늘이 비쳤다.
func lot_floors() -> void:
	var front := []
	for t: float in [.2,6.,11.,15.6]:
		front.append(Vector2(306.28,248.64)+Vector2(.943,.332)*t)
	for x: float in [323.5,326.4,329.2,332.,335.,338.,341.,344.]:
		front.append(beside(x,BACK+.30))
	for i in front.size()-1:
		prism([front[i],front[i]+Vector2(-.332,.943)*14.,front[i+1]+Vector2(-.332,.943)*14.,front[i+1]],24.0,24.66,"s#77736a")
	prism([Vector2(305.4,238.1),Vector2(315.6,240.4),Vector2(316.4,237.1),Vector2(306.1,234.8)],21.6,22.5,"s#77736a")
	prism([Vector2(316.5,237.),Vector2(317.5,247.),Vector2(322.,249.2),Vector2(332.4,251.6),Vector2(334.,246.),Vector2(331.,238.)],21.2,21.86,"s#77736a")

# 계단 뒤 울타리 너머의 낮은 황갈색 지붕 집. 그 서쪽에는 긴 집(B2099)의 잘린 끝을 널벽으로 막는다(corner_east.py의 FELL).
func tan_house() -> void:
	lot_floors()
	rust_house()
	board_house()
	var along_v := Vector2(-.307,.952)
	var end := Vector2(328.75,254.4)
	frame(Vector3(end.x,0,-end.y),Vector3(along_v.x,0,-along_v.y))
	for i in 26:
		var was := 1.62+(i+.5)*.435
		var x := long_in(was)
		var top := long_y(28.62+minf(was-1.0,13.55-was)*.44)
		b(x,(25.0+top)*.5,-.05,.44,top-25.0,.08,["6#4a3b2f","6#433428"][i%2])
	var u := (beside(334.0,0.)-beside(329.6,0.)).normalized()
	var from := beside(329.5,2.75)
	frame(Vector3(from.x,0,-from.y),Vector3(u.x,0,-u.y))
	b(2.3,26.3,-.05,4.6,2.0,.10,"6#5a4636")
	b(2.3,26.3,-8.9,4.6,2.0,.10,"6#5a4636")
	for x: float in [0.,4.6]:
		b(x,26.3,-4.45,.10,2.0,8.9,"6#5a4636")
	long_roof(0.,4.6,0.,8.9,27.25,29.7,Vector2(.35,.35),4,"6#5a4636","EastRoofTan",Color(.30,.235,.17))

func low_house() -> void:
	var plaster := "2#a89e8a"
	# 남쪽 채
	prism([low_at(.12,.12),low_at(15.4,.12),low_at(15.4,10.3),low_at(.12,10.3)],20.2,24.85,plaster)
	long_roof(.12,15.4,.12,10.3,24.85,27.75,Vector2(.55,.6),4,plaster,"EastRoofSouth",Color(.205,.188,.170))
	# 길 쪽 채
	prism([low_at(9.6,9.6),low_at(18.5,9.6),low_at(18.5,17.2),low_at(9.6,17.2)],20.6,24.25,BOARD_DARK)
	long_roof(9.6,18.5,9.6,17.2,24.25,26.95,Vector2(.45,.35),6,BOARD_DARK,"EastRoofNorth",Color(.140,.160,.186),Color(.36,.315,.255))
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
	siding(0.,4.88,22.95,25.56,.12,SIDING)
	siding(6.14,6.52,22.95,25.45,.12,SIDING)
	siding(7.42,L,22.95,25.45,.12,SIDING)
	b(L*.5,22.9,.13,L,.9,.16,"s#77736a")
	# 창과 문 위로 나온 이마벽. 동쪽 셋째 칸까지는 더 나오고 더 내려온다.
	siding(2.95,L,25.45,25.58,.20,SIDING)
	b((2.95+L)*.5,25.44,.18,L-2.95,.035,.20,TRIM)
	siding(0.,2.95,24.95,25.58,.30,SIDING)
	b(2.90,25.26,.21,.10,.62,.28,SIDING)
	b(1.475,24.94,.22,2.97,.035,.30,TRIM)
	# 처마 밑의 어두운 적갈색 널. 뼈대 집의 밝은 처마 밑면을 가린다.
	b(L*.5,25.595,.24,L+.10,.05,.40,"3d2a25")
	b(L*.5,25.65,.455,L+.10,.13,.02,"3d2a25")
	pipe_at([Vector3(-.05,25.63,.51),Vector3(L*.5,25.61,.51),Vector3(L+.05,25.59,.51)],.042,"4a3631")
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
	b(.66,24.23,.42,.64,2.50,.60,"6#5f6469")
	b(.99,24.23,.42,.02,2.50,.60,SIDING)
	for i in 4:
		b(1.002,24.23,.20+i*.145,.004,2.50,.010,"352b28")
	piece(wall*Vector3(.67,25.50,.44),Vector3(.74,.03,.70),"6#565b5f",wall.basis*Basis(Vector3.RIGHT,.10))
	for x: float in [.45,.85,4.8,5.5,6.9]:
		feet.append(wall*Vector3(x,23.4,.42))

# 단층집이 낮아지면서 드러나는 옆 이층집의 동쪽 박공. 바랜 잿빛 골판에 비스듬한 이음매가 하나 지난다.
func tall_gable() -> void:
	const L := 9.02
	const TIN := "2#6d6c68"
	b(L*.5,26.95,.05,L,2.9,.10,TIN)
	for i in 20:
		b(L*.5,28.4+(i+.5)*.105,.05,L*(1.-(i+.8)/20.),.11,.10,TIN)
	for i in range(1,int(L/.17)):
		var x := i*.17
		var top := 28.4+2.1*(1.-absf(x-L*.5)/(L*.5))
		b(x,(25.5+top)*.5,.102,.012,top-25.5,.006,"3a3936")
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
