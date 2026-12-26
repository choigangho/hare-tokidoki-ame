extends "res://world/districts/east/EastFront.gd"
## 본통 동쪽(N252·N234·N242·N233·N222) 바닥과 북쪽 가게.
## 칸 나눔과 높이는 네 지점의 수평 사진을 벽면에 펴서 쟀다(눈높이 2.0 m). 상호는 모두 지어냈다.
const NORTH_LINE := -4.1
# 새 바닥의 바깥 줄(a, s). 서쪽은 N265까지 깔린 HighStreet.gd의 바닥과 만난다.
const FLOOR := [Vector2(25.7,-4.6),Vector2(32.0,-4.6),Vector2(32.0,-5.2),Vector2(45.4,-5.2),Vector2(45.4,-4.3),Vector2(48.5,-4.3),Vector2(48.5,-4.8),Vector2(77.0,-4.8),Vector2(77.0,-4.15),Vector2(84.1,-4.15),Vector2(84.1,-5.1),Vector2(91.0,-5.1),
	Vector2(91.0,4.9),Vector2(57.25,4.45),Vector2(45.3,4.45),Vector2(45.3,4.2),Vector2(29.3,4.2),Vector2(25.7,4.3)]
const RUST := "a84a32"
const STAIN_WOOD := "4a3225"

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	start(village,height)
	wall = Transform3D.IDENTITY
	paving(village,height)
	notice_wall()
	sports_shop()
	english_school()
	noodle_shop()
	side_roof()
	corner_stall()
	lantern_shop()
	snack_bar()
	tavern()
	news_shop()
	cycle_shop()
	parking_screen()
	finish_coats()
	wall = Transform3D.IDENTITY

func outline_points() -> Array:
	var out := []
	for p: Vector2 in FLOOR:
		var q := spot(p.x,p.y)
		out.append(Vector2(q.x,-q.z))
	return out

# --- 골목 입구를 막은 가림벽과 게시판(N265·N252) ----------------------------

func notice_wall() -> void:
	plot(26.75,NORTH_LINE,true)
	const W := 5.28
	front(0,W,-.2,2.78,[gap(.17,1.27,-.2,2.05)],.12,"cream")
	edge(W,-.2,2.78,-.12,0.,1.,"cream")
	leaf([Vector3(W,-.2,-.12),Vector3(1.27,-.2,-.12),Vector3(1.27,2.78,-.12),Vector3(W,2.78,-.12)],[Vector2(0,-.2),Vector2(4.,-.2),Vector2(4.,2.78),Vector2(0,2.78)],"cream")
	leaf([Vector3(1.27,2.05,-.12),Vector3(0,2.05,-.12),Vector3(0,2.78,-.12),Vector3(1.27,2.78,-.12)],[Vector2(0,2.05),Vector2(1.27,2.05),Vector2(1.27,2.78),Vector2(0,2.78)],"cream")
	b(W*.5,2.80,-.05,W+.04,.06,.22,"8c8779")
	# 큰길 쪽 틈으로 이어지는 작은 문. 안쪽으로 열어 두었다.
	for side: float in [.17,1.27]:
		b(side,1.02,.0,.06,2.06,.16,"8c8779")
	b(.72,2.06,.0,1.16,.06,.16,"8c8779")
	b(.20,1.02,-.62,.035,1.98,.98,"b8b2a2")
	b(.24,1.0,-1.0,.05,.12,.04,"5a5750")
	# 지붕 달린 게시판
	const L := 1.62
	const R := 4.72
	var m := (L+R)*.5
	b(m,1.50,.05,R-L,1.42,.08,"d9d5c8")
	for x: float in [L,R]:
		b(x,1.50,.075,.09,1.52,.15,STAIN_WOOD)
	for y: float in [.76,2.24]:
		b(m,y,.075,R-L+.09,.09,.15,STAIN_WOOD)
	for side: float in [-1.,1.]:
		bar(Vector3(m+side*((R-L)*.5+.22),2.30,.14),Vector3(m,2.52,.14),.07,"5b3a2a")
		piece(wall*Vector3(m+side*(R-L)*.27,2.44,.13),Vector3((R-L)*.56,.03,.36),"5b3a2a",wall.basis*Basis(Vector3.BACK,-side*.125))
	var sheets := [[1.95,1.86,.42,.56,"d9b44a"],[2.45,1.90,.40,.54,"e9e7df"],[2.95,1.80,.50,.70,"b9cbd6"],[3.55,1.86,.42,.58,"cf5b43"],[4.05,1.90,.40,.54,"f0ede3"],[4.45,1.62,.34,.48,"5a7a9a"],
		[1.98,1.16,.50,.36,"ece9de"],[2.62,1.12,.42,.52,"e6cf62"],[3.18,1.08,.42,.42,"efece2"],[3.72,1.16,.44,.60,"3f5f7a"],[4.28,1.10,.44,.50,"e8e2d2"]]
	for item: Array in sheets:
		b(item[0],item[1],.098,item[2],item[3],.008,item[4])
		b(item[0],item[1]+item[3]*.28,.104,item[2]*.7,.05,.006,"4a4640")
		for k in 3:
			b(item[0],item[1]-k*.055,.104,item[2]*(.68-k*.1),.012,.006,"7d786e")
	block("汐見本通り 掲示板",m,2.62,.16,.14,"efe9da",3)
	b(m,2.62,.13,1.7,.20,.04,"5b3a2a")
	# 반투명 물결판
	for i in 5:
		b(W*.5,2.95+i*.92,-.02,W,.05,.05,"8b8f8f")
	for x: float in [.05,W*.5,W-.05]:
		b(x,4.8,-.08,.07,4.0,.07,"9a9d9c")
	veil(0,W,2.84,6.72,-.05)
	gear.put("bench",wall*Transform3D(Basis.IDENTITY,Vector3(3.2,0,.12)))
	feet.append_array([wall*Vector3(2.7,0,.3),wall*Vector3(3.2,0,.3),wall*Vector3(3.7,0,.3)])
	close("Notice_")

# 하늘빛이 비치는 골판
func veil(x0: float,x1: float,y0: float,y1: float,z: float,shades: Array[Rect2] = []) -> void:
	var film := veil_film(x1-x0,y1-y0,shades)
	var sheet := StandardMaterial3D.new()
	sheet.albedo_color = Color(.74,.78,.82,.94)
	sheet.albedo_texture = film
	sheet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheet.emission_enabled = true
	sheet.emission = Color.BLACK
	sheet.emission_texture = film
	sheet.emission_energy_multiplier = .20
	sheet.roughness = .5
	var pane := QuadMesh.new()
	pane.size = Vector2(x1-x0,y1-y0)
	pane.material = sheet
	var node := MeshInstance3D.new()
	node.name = "Veil"
	node.mesh = pane
	node.transform = wall*Transform3D(Basis.IDENTITY,Vector3((x0+x1)*.5,(y0+y1)*.5,z))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# 뒤에서 빛이 드는 골판. 위가 환하고 아래로 갈수록 푸르게 가라앉으며, 뒤에 선 것(shades, 왼쪽 아래가 원점)의 그림자가 번져 비친다(N222 H000).
func veil_film(wide: float,tall: float,shades: Array[Rect2]) -> ImageTexture:
	var size := Vector2i(clampi(roundi(wide/.016),64,448),clampi(roundi(tall/.05),24,112))
	var film := Image.create_empty(size.x,size.y,false,Image.FORMAT_RGB8)
	var cloud := FastNoiseLite.new()
	cloud.seed = 222
	cloud.frequency = .45
	for i in size.x:
		var x := (i+.5)/size.x*wide
		var rib := 1.-.10*(.5+.5*cos(x*TAU/.065))
		var streak := cloud.get_noise_2d(x*9.,40.)
		for j in size.y:
			var y := (1.-(j+.5)/size.y)*tall
			var glow := lerpf(.60,1.04,smoothstep(-.1,.85,y/tall))+cloud.get_noise_2d(x,y)*.16
			var dark := 1.
			for shade: Rect2 in shades:
				var off := Vector2(maxf(shade.position.x-x,x-shade.end.x),maxf(shade.position.y-y,y-shade.end.y))
				dark *= lerpf(.60,1.,smoothstep(-.10,.09,maxf(off.x,off.y)))
			# 가로대마다 고인 때
			glow *= 1.-.12*smoothstep(-.1,.5,streak)-.10*exp(-fposmod(y,.98)*9.)
			glow = clampf(glow*rib,.05,1.)
			film.set_pixel(i,j,Color(pow(glow,1.08)*dark,pow(glow,1.02)*dark,pow(glow,.93)*dark))
	film.generate_mipmaps()
	return ImageTexture.create_from_image(film)

# --- 붉은 둥근 간판의 운동구점(N252 서쪽) ----------------------------------

func sports_shop() -> void:
	plot(32.04,NORTH_LINE,true)
	const W := 3.86
	const DEEP := .88
	front(0,W,-.3,7.3,[gap(.34,3.56,-.3,2.52),gap(.62,3.30,4.86,6.24)],DEEP,"cream")
	wrap_up(0,W,7.3,DEEP,"cream")
	# 안쪽: 유리문 네 짝과 진열대
	b(W*.5,1.2,-DEEP+.05,3.2,2.7,.04,"2e3230")
	sash(.36,3.54,.02,2.10,-.52,4,"a9aca6","4c5550")
	b(1.95,2.30,-.50,3.2,.36,.06,"c9c6ba")
	sports_goods()
	b(W*.5,2.62,.16,W-.1,.22,.32,"b3ad9d")
	# 2층 긴 창
	sash(.64,3.28,4.88,6.22,-.16,4,"8f938f")
	b(1.96,5.35,-.14,2.6,.05,.06,"8f938f")
	b(W*.5,4.74,.05,W-.3,.10,.14,"a39c8b")
	# 붉은 띠 간판
	b(W*.5,3.72,.14,W-.10,1.72,.24,"b53530")
	for item: Array in [["みさき",4.08],["運動具店",3.40]]:
		cut_letters(item[0],W*.5-.35,item[1],.262,.50,.022,"e6dfd0",.0,.022)
	# 길 쪽으로 내민 둥근 간판
	var saved := wall
	wall = saved*Transform3D(Basis(Vector3.UP,PI*.5),Vector3(W-.22,3.80,.92))
	disc(Vector3.ZERO,.72,.20,"b8322e")
	disc(Vector3.ZERO,.62,.215,"c93f38")
	wall = saved
	flag("み\nさ\nき",W-.22,3.80,.92,.112,.36,"f3ede0",7)
	for y: float in [3.4,4.2]:
		b(W-.22,y,.20,.05,.05,.40,IRON)
	feet.append(wall*Vector3(3.02,0,.35))
	close("Sports_")

# --- 셔터 내린 1층과 초록 간판의 영어 학원 ----------------------------------

# 유리문 앞 진열: 윗줄은 운동복, 가운데는 신발 두 칸, 아래는 공 그물통과 방망이통. 길에는 특가 수레.
func sports_goods() -> void:
	var goods := HareShopDisplay.new(wall)
	goods.box(Vector3(1.95,2.02,-.30),Vector3(3.0,.022,.022),"b9bcb8")
	var shirts := ["3a5d8f","e4e2da","a33a30","2f6b4c","d2b23f","2e3544","e4e2da"]
	for i in shirts.size():
		var x := .62+i*.44
		goods.rod(Vector3(x,2.03,-.30),Vector3(x,1.95,-.30),.006,.006,"8d918d",5)
		goods.cloth(Vector3(x,1.36,-.31),Vector2(.46,.60),HareShopDisplay.SHIRT,shirts[i],.05,.12*(i%3-1))
		goods.box(Vector3(x,1.64,-.252),Vector3(.20,.035,.004),"f1efe6" if i in [0,2,3,5] else "3a5d8f")
	for y: float in [.44,.80]:
		goods.box(Vector3(1.32,y,-.27),Vector3(1.72,.025,.32),"c7bda5")
		for i in 6:
			goods.shoes(Vector3(.60+i*.29,y+.012,-.27),["e8e6de","3a5d8f","2c2f33","b9483a","e8e6de","4f7a5a"][(i+int(y*10.))%6],"efece2" if i%2 else "c98f4a")
	for x: float in [.47,2.17]:
		goods.box(Vector3(x,.42,-.27),Vector3(.03,.84,.32),"a89c82")
	for i in 5:
		goods.box(Vector3(.62+i*.33,.09,-.26),Vector3(.30,.13+.05*(i%2),.24),["d8743a","3a5d8f","e8e6de","2c2f33","b9483a"][i])
	# 공을 담은 철망통과 길에 내놓은 특가 수레
	HareStreetProps.attach(self,[["ball_cage",wall*HareStreetProps.spot(Vector3(2.60,.0,-.28))],["sale_cart",wall*HareStreetProps.spot(Vector3(3.02,.0,.29))]])
	# 방망이통
	goods.rod(Vector3(3.20,0,-.28),Vector3(3.20,.46,-.28),.15,.17,"4a5a4e",10)
	for i in 5:
		var a := TAU*i/5.
		var top := Vector3(3.20+cos(a)*.16,.98+.03*(i%2),-.28+sin(a)*.10)
		goods.rod(Vector3(3.20+cos(a)*.06,.40,-.28+sin(a)*.05),top,.018,.034,["c9a469","2c2f33","c9a469","b8bcbc","a33a30"][i])
	goods.done("SportsGoods")
	add_child(goods)

func english_school() -> void:
	plot(36.82,NORTH_LINE,true)
	const W := 3.94
	const DEEP := .68
	front(0,W,-.3,7.3,[gap(.18,W-.12,-.3,2.62),gap(.20,W-.22,4.14,4.98)],DEEP,"stain")
	wrap_up(0,W,7.3,DEEP,"stain")
	for i in 2:
		shutter(.20+i*1.81,1.80,.0,2.34,"0#a39b86",-.22)
	shut_notes([[1.10,1.55],[2.92,1.52]],-.198,"生徒募集中",[],1.8,"EnglishNotes")
	b(W*.5,2.52,-.05,W-.3,.24,.30,"a29b8a")
	b(W*.5-.12,3.42,.10,W-.55,1.16,.18,"cac5b7")
	b(W*.5-.12,2.82,.10,W-.50,.05,.22,"9c978b")
	sash(.22,W-.24,4.16,4.96,-.10,5,"b9b9b0","8d8a78",.045)
	# 초록 간판
	b(W*.5-.06,5.52,.10,W-.36,1.02,.16,"4a9a4c")
	b(W*.5-.06,5.90,.186,W-.44,.20,.01,"e9e8dc")
	block("英検・数検・小論文",W*.5-.06,5.90,.20,.13,"b8433a",4)
	block("ことのは英語塾",W*.5-.06,5.50,.20,.44,"1d2a1c",9)
	block("２Ｆ 見学できます",W*.5-.06,5.16,.20,.15,"f1efe0",4)
	b(W*.5,6.35,.02,W,.05,.06,"8b8576")
	# 실외기와 둥근 등
	b(3.34,3.66,.36,.62,.48,.28,"5a5f5a")
	for k in 6:
		b(3.34,3.48+k*.07,.505,.54,.018,.01,"3a3f3c")
	gear.pipe([wall*Vector3(.08,6.9,.06),wall*Vector3(.08,.05,.06)],.035,"8c8779")
	close("English_")

# --- 나무널 라멘집(N252 정면) ----------------------------------------------

func noodle_shop() -> void:
	plot(40.76,NORTH_LINE,true)
	const W := 4.70
	const DEEP := .66
	front(0,W,-.3,7.5,[gap(.40,1.32,1.18,2.16),gap(1.72,2.96,-.3,2.36)],DEEP,"orange")
	wrap_up(0,W,7.5,DEEP,"orange")
	# 옹이 진 삼나무 널을 한 장씩 겹쳐 댄다.
	boards([0,W,-.3,7.5],0.,"8a5527",[[.40,1.32,1.18,2.16],[1.72,2.96,-.3,2.36]],.128,.010,.13)
	# 닫아 둔 2층 판
	b(2.20,5.08,.03,1.48,2.30,.06,"4b4742")
	for x: float in [1.46,2.94]:
		b(x,5.08,.05,.04,2.30,.06,"35322e")
	# 작은 창과 메뉴
	sash(.40,1.32,1.18,2.16,-.06,2,"2b2623","c9bd9f",.07)
	b(1.10,1.70,.0,.34,.66,.012,"efe6d2")
	for k in 6:
		b(1.10,1.92-k*.085,.008,.25,.022,.008,"b5402f" if k%2 else "4a4038")
	b(.96,.72,.012,.56,.74,.02,"d9d3c4")
	b(.96,.86,.026,.40,.34,.008,"7a4a33")
	b(.96,.50,.026,.42,.14,.008,"b5402f")
	# 움푹한 입구
	b(2.34,1.1,-DEEP+.04,1.24,2.7,.04,"1f1a17")
	b(1.90,1.12,-.44,.30,2.20,.06,"2b2623")
	b(1.90,1.55,-.40,.18,.90,.02,"5b6664")
	b(2.46,1.10,-.42,.72,2.10,.05,"d8c99c")
	b(2.75,1.05,-.38,.035,.42,.04,"8f8a7c")
	b(2.34,2.24,-.40,1.22,.20,.08,"2b2623")
	b(2.52,1.42,-.388,.14,.20,.01,"e2c64a")
	for k in 4:
		b(3.24,1.52-k*.17,.015,.36,.14,.012,["e9e4d6","d6cdb8","e9e4d6","c8d0d2"][k])
	# 비스듬한 붉은 천막 간판
	var tilt := wall.basis*Basis(Vector3.RIGHT,-.16)
	piece(wall*Vector3(W*.5,3.20,.160),Vector3(W+.12,1.48,.03),"7d2420",tilt)
	awning_cloth(-.07,W+.07,Vector3(0,3.20,.235),1.50,"a8352e")
	for side: float in [-1.,1.]:
		b(W*.5+side*(W*.5+.06),3.18,.10,.05,1.46,.24,"8e2723")
	b(W*.5,2.44,.18,W+.16,.05,.36,"8e2723")
	slanted("中華そば ひさご屋",W*.5,3.50,.215,.60,"2a211d",16,"f3ead2")
	slanted("しょうゆ・小魚だし",W*.5-.15,2.82,.33,.33,"2a211d",10,"f3ead2")
	# 그릇 그림 큰 벽보
	b(3.90,1.12,.02,1.24,2.02,.02,"c98a3a")
	disc(Vector3(3.90,.86,.036),.50,.012,"f1ead8")
	disc(Vector3(3.90,.86,.044),.43,.012,"8a4a22")
	for item: Array in [[-.16,.10,.15,"d9a77a"],[.14,.14,.13,"d9a77a"],[.02,-.16,.12,"efe2b8"],[.22,-.08,.09,"4f7a35"]]:
		disc(Vector3(3.90+item[0],.86+item[1],.052),item[2],.012,item[3])
	block("ひさごの\n中華そば",3.90,1.76,.04,.24,"2a211d",7)
	# 벽등과 옆으로 내민 흰 등
	b(W-.02,2.96,.24,.13,.28,.13,"2c2825")
	b(W-.02,3.14,.16,.05,.05,.26,"2c2825")
	b(W-.05,5.12,.40,.16,1.50,.46,"ece9df")
	for y: float in [4.34,5.90]:
		b(W-.05,y,.40,.18,.05,.48,"7a766c")
	flag("ひ\nさ\nご\n屋",W-.05,5.12,.40,.082,.30,"b8302c",6)
	low()
	b(4.66,1.42,.10,.34,1.5,.06,"b8302c")
	close("Noodle_")

# 틀에 당겨 끈으로 묶은 천막 천. 살대가 지나는 곳은 팽팽하고 그 사이는 처지며, 위아래 끝에는 당겨진 주름이 잡힌다.
func awning_cloth(xa: float,xb: float,at: Vector3,tall: float,tint: String) -> void:
	const RIBS := 4
	const NU := 96
	const NV := 14
	var lean := Basis(Vector3.RIGHT,-.16)
	var spot := func(u: float,v: float) -> Vector3:
		var between := absf(sin(u*PI*RIBS))
		var middle := 4.*v*(1.-v)
		var sag := -.040*between*middle+.003*sin(u*23.+v*4.)*middle
		var pull := .006*sin(u*150.+sin(u*17.)*2.)*pow(absf(v*2.-1.),4.)
		return Vector3(lerpf(xa,xb,u),0,0)+at+lean*Vector3(0,(v-.5)*tall,sag+pull)
	var hue := Color(tint)
	for i in NU:
		for j in NV:
			var p := []
			var n := []
			var uv := []
			for c: Array in [[0,0],[1,0],[1,1],[0,1]]:
				var u := float(i+c[0])/NU
				var v := float(j+c[1])/NV
				var q: Vector3 = spot.call(u,v)
				p.append(q)
				n.append(((spot.call(u+.003,v) as Vector3)-q).cross((spot.call(u,v+.02) as Vector3)-q).normalized())
				uv.append(Vector2(q.x,q.y))
			# 볕에 바랜 위쪽이 옅고 접힌 아래 끝에 때가 앉는다.
			var fade := hue.lerp(Color("c9695c"),.34*smoothstep(.3,1.,(j+.5)/NV)).darkened(.26*(1.-smoothstep(.0,.30,(j+.5)/NV)))
			quad("cloth",p,n,uv,fade,.3)
	# 천을 틀에 물린 위아래 테와 쇠고리
	for side: float in [-1.,1.]:
		var edge := at+lean*Vector3(0,side*tall*.5,-.004)
		solid("steel",(xa+xb)*.5,edge.y,edge.z,xb-xa,.030,.030,"7d2420",.008)
		for k in 13:
			var ring := at+lean*Vector3(0,side*(tall*.5-.045),.004)
			stud(Vector3(lerpf(xa+.06,xb-.06,k/12.),ring.y,ring.z),.011,Color("b9b4a6"))

# 천막 기울기에 맞춘 글자. 흰 테두리를 두른다.
func slanted(words: String,x: float,y: float,z: float,metres: float,tint: String,weight: int,rim: String) -> void:
	var label := block(words,x,y,z,metres,tint,weight)
	label.outline_modulate = Color(rim)
	label.rotation.x = -.16

# --- 골목 위 투명 지붕(N252·N234 북쪽) --------------------------------------

func side_roof() -> void:
	plot(45.52,NORTH_LINE,true)
	const W := 3.0
	const BACK := -8.6
	var brown := "4a4039"
	for z: float in [-.05,-2.9,-5.7,BACK]:
		var y := 5.62+z*.035
		b(W*.5,y,z,W,.13,.10,brown)
		b(W*.5,y-.55,z,W,.05,.05,brown)
		for side: float in [.04,W-.04]:
			b(side,y*.5,z,.08,y,.08,"6d6f6a")
	for i in 5:
		var x := lerpf(.06,W-.06,i/4.)
		bar(Vector3(x,5.70,0),Vector3(x,5.42,BACK),.05,brown)
	film([Vector3(0,5.76,.05),Vector3(W,5.76,.05),Vector3(W,5.46,BACK),Vector3(0,5.46,BACK)],"cfd6d2b0")
	# 앞쪽 박공은 골판으로 막혀 있다.
	veil(0,W,5.75,6.95,-.03)
	for y: float in [5.72,6.35,6.95]:
		b(W*.5,y,.0,W,.06,.06,brown)
	# 서쪽 벽을 타는 배관 다발
	for i in 3:
		gear.pipe([wall*Vector3(.12+i*.10,5.5,-.35-i*.04),wall*Vector3(.12+i*.10,.05,-.35-i*.04)],.035,["b9bab3","8f918b","cfcfc8"][i])
	b(.24,1.95,-.22,.30,.40,.16,"a9aaa2")
	close("SideRoof_")

# --- 골목 모퉁이의 낮은 가게 -------------------------------------------------

func corner_stall() -> void:
	plot(48.46,NORTH_LINE,true)
	const W := 1.38
	const DEEP := .38
	front(0,W,-.3,3.0,[gap(.08,W-.06,.66,2.24)],DEEP,"brick")
	front(0,W,2.24,4.22,[],DEEP,"shingle")
	wrap_up(0,W,4.22,DEEP,"shingle")
	b(W*.5,4.24,-.10,W+.10,.06,.36,"4a3f35")
	b(W*.5,2.96,.05,W+.08,.05,.14,"4a3f35")
	b(W*.5,1.45,-DEEP+.05,1.3,1.7,.04,"6d5a44")
	sash(.09,W-.07,.68,2.22,-.05,1,"e6e5de","5d5244",.08)
	b(W*.5,.95,-.18,1.1,.05,.24,"b08a58")
	for i in 7:
		var at := Vector3(.30+(i%4)*.22,1.03+(i/4)*.10,-.16)
		b(at.x,at.y,at.z,.17,.09,.12,"c98d4c")
	block("たい焼き ことり",W*.5,2.60,.02,.155,"efe3c8",4)
	b(W*.5,2.60,.008,1.24,.28,.012,"5a4231")
	# 골목 쪽 창과 벽(서쪽을 본다). 집이 길과 조금 비스듬해 벽도 따라 돌린다.
	aim(48.20,-9.1,Vector3(-ALONG.y,0,ALONG.x).rotated(Vector3.UP,.042))
	const L := 5.0
	front(0,L,-.3,2.36,[gap(.45,1.65,.05,2.14),gap(1.95,4.75,.70,2.14)],.0,"brick")
	front(0,L,2.36,4.22,[],.0,"shingle")
	b(L*.5,4.24,.06,L,.06,.30,"4a3f35")
	b(L*.5,2.40,.05,L,.06,.12,"e6e5de")
	sash(.47,1.63,.06,2.12,.05,2,"e6e5de","5d6663",.08)
	sash(1.97,4.73,.72,2.12,.05,3,"e6e5de","5d6663",.07)
	cooler(3.9,4.62,.30)
	close("Stall_")

# --- 등롱 가게(N242 북서쪽) --------------------------------------------------

func lantern_shop() -> void:
	plot(49.86,NORTH_LINE,true)
	const W := 6.18
	const DEEP := .36
	const L := 1.42
	const R := 3.56
	front(0,W,-.3,7.6,[gap(.06,5.56,-.3,2.60)],DEEP,"plaster")
	wrap_up(0,W,7.6,DEEP,"plaster")
	shutter(.08,L-.14,.0,2.16,"0#a59d88",-.16)
	shutter(R+.06,1.92,.0,2.16,"0#a59d88",-.16)
	b(2.80,2.40,-.10,5.5,.30,.10,"2c211b")
	slats(.10,5.52,2.27,2.55,-.03,.075,.028,"4a3225")
	# 진열창
	for x: float in [L,L+.22,R-.05]:
		b(x,1.12,-.08,.10,2.28,.16,"3a271d")
	b((L+R)*.5,.54,-.06,R-L,.09,.18,"4a3225")
	lattice(L+.20,R-.10,.08,.48,-.08)
	b((L+R)*.5,1.40,-DEEP+.03,R-L,1.75,.03,"40291d")
	lit(L+.95,R-.12,1.02,2.20,-DEEP+.055,glow("c9914a",.30))
	lit(L+.28,R-.10,.60,.64,-.20,glow("9a6a38",.2))
	var paper := glow("f3cf94",.55)
	for item: Array in [[.46,1.92,.13],[.78,1.80,.10],[.44,1.52,.08],[.74,1.34,.13],[.40,1.20,.10],[1.10,1.98,.10],[1.38,1.62,.17],[1.70,1.92,.12],[1.74,1.36,.13],[1.12,1.26,.09],[1.42,1.10,.10]]:
		paper_lamp(Vector3(L+item[0],item[1],-.20),item[2],paper)
	for i in 3:
		b(L+.62+i*.52,.80,-.17,.24,.30,.14,["efe6cf","d9cdb0","efe6cf"][i])
		block(["宵","宮","灯"][i],L+.62+i*.52,.80,-.095,.17,"3a271d",4)
	glaze(L+.27,R-.10,.60,2.24,-.07,"b9b08a22")
	lamp((L+R)*.5,1.5,.55,3.6,.9)
	# 기와 처마와 마름모 띠
	b(5.84,1.3,.03,.52,2.9,.06,"d8d2c2")
	eave(-.02,5.72,2.84,3.36,.52,.02,"655e51")
	b(2.85,2.76,.10,5.7,.18,.18,"57504a")
	lattice(.0,5.62,3.44,4.10,.05)
	# 비스듬히 건 나무 간판
	var tilt := wall.basis*Basis(Vector3.RIGHT,-.14)
	piece(wall*Vector3(2.24,3.86,.24),Vector3(1.62,.86,.05),"33231a",tilt)
	piece(wall*Vector3(2.24,3.86,.268),Vector3(1.42,.68,.03),"8a5a35",tilt)
	for item: Array in [["ちょうちん・絵付け",4.06,.14,.285],["宵宮堂",3.78,.34,.325]]:
		var label := block(item[0],2.24,item[1],item[3],item[2],"f0e6cd",5)
		label.rotation.x = -.14
	# 2층 세로살 상자
	b(2.36,5.05,.12,4.66,1.90,.20,"33251d")
	slats(.06,4.66,4.14,5.98,.26,.088,.036,"5d4030")
	for y: float in [4.12,4.72,5.36,6.0]:
		b(2.36,y,.24,4.68,.05,.05,"3f2c22")
	eave(-.02,4.86,6.02,6.42,.62,.0,"55504a")
	# 오른쪽 이음 판과 전기 계량기
	for y: float in [4.9,5.8,6.7]:
		b(5.42,y,.006,1.4,.02,.012,"b5ad9d")
	gear.pipe([wall*Vector3(5.62,7.3,.06),wall*Vector3(5.62,4.3,.06),wall*Vector3(5.90,4.24,.06),wall*Vector3(5.90,.05,.06)],.03,"d5cfc0")
	close("Lantern_")

func paper_lamp(at: Vector3,r: float,mat: Material) -> void:
	var ball := SphereMesh.new()
	ball.radius = r
	ball.height = r*1.8
	ball.radial_segments = 16
	ball.rings = 8
	ball.material = mat
	var node := MeshInstance3D.new()
	node.name = "Paper"
	node.mesh = ball
	node.position = wall*at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	b(at.x,at.y+r*.9,at.z,r*.7,.02,r*.7,"2c211b")
	b(at.x,at.y-r*.9,at.z,r*.7,.02,r*.7,"2c211b")

# --- 갈색 띠를 두른 콘크리트 3층 -------------------------------------------

func snack_bar() -> void:
	plot(56.18,NORTH_LINE,true)
	const W := 4.36
	const DEEP := .22
	front(0,W,-.3,8.3,[gap(1.48,3.22,3.70,5.30),gap(1.46,3.10,6.40,7.20),gap(.80,3.86,-.3,2.74)],DEEP,"plaster")
	wrap_up(0,W,8.3,DEEP,"plaster")
	# 두 창 사이 돌판
	for item: Array in [[.12,1.46],[3.24,4.28]]:
		for k in 2:
			block_of(item[0],item[1],3.78+k*.80,4.56+k*.80,0,.035,"slate")
	sash(1.50,3.20,3.72,5.28,-.10,2,"a9aca8","9aa3a2",.06)
	sash(1.48,3.08,6.42,7.18,-.10,2,"a9aca8","7d8584",.06)
	b(2.35,5.36,.05,1.9,.05,.14,"d5cfc0")
	# 갈색 널 띠
	# 폭이 조금씩 다른 세로 널. 아래로 갈수록 볕에 바랬다.
	block_of(-.02,W+.02,2.75,3.75,0,.285,"wood")
	var plank := -.02
	while plank<W:
		var wide := minf(W+.02-plank,dice.randf_range(.105,.14))
		var shown := Color("4a2d1f").lerp(Color("5c3826"),dice.randf())
		solid("wood",plank+wide*.5,3.25,.297+dice.randf_range(-.002,.002),wide-.004,1.02,.022,shown.to_html(false),.003)
		plank += wide
	solid("steel",W*.5,3.775,.155,W+.07,.022,.36,"3a2f28",.003)
	b(W*.5,2.73,.16,W+.02,.04,.30,"3a261b")
	b(1.75,2.66,.16,1.4,.05,.07,"dedcd2")
	# 왼쪽 쪽문
	b(.34,.98,.012,.60,1.94,.025,"dcd7c9")
	for x: float in [.05,.63]:
		b(x,.98,.02,.025,1.96,.03,"a9a392")
	# 무늬 타일 벽과 돌 받침
	patch("plain",Vector3(.82,.87,-.070),Vector3(1.92,0,0),Vector3(0,1.86,0),Color("5f4a3d"),.3)
	for i in 17:
		for j in 16:
			curl(Vector3(.88+i*.113,.94+j*.113,-.068),.050,-1. if (i+j)%2 else 1.,"b9ab98")
	for k in 3:
		block_of(.82+k*.70,1.50+k*.70,-.3,.88,-DEEP,.03,"slate")
	b(1.86,.91,-.02,2.12,.05,.16,"d5cfc0")
	# 문과 푸른 커튼
	b(3.36,1.10,-DEEP+.03,1.0,2.6,.03,"2a2a28")
	frame_of(2.96,3.62,.04,2.34,-.10,.09,"e4e1d6")
	curtain(3.04,3.54,.48,2.22,-.125,"3f8199",.07,.012)
	b(3.29,.30,-.11,.50,.44,.03,"e4e1d6")
	b(3.60,1.25,-.05,.03,.75,.04,"2f2f2d")
	b(3.30,2.52,-.08,1.0,.28,.06,"8f8a7c")
	block("スナック 夕凪",3.30,2.52,-.04,.135,"efe8d6",3)
	b(3.76,.72,-.06,.30,1.14,.03,"c8c9c2")
	b(3.76,.92,-.04,.24,.40,.01,"7d8ea0")
	b(3.76,.46,-.04,.24,.34,.01,"e9e6db")
	block_of(3.86,W,-.3,1.02,-.1,.03,"slate")
	gear.pipe([wall*Vector3(.72,.52,.05),wall*Vector3(.74,.06,.09)],.018,"5f8f62",false)
	close("Snack_")

# 사진의 당초무늬 타일: 소용돌이 한 가닥을 납작한 띠로 그린다.
func curl(at: Vector3,r: float,side: float,tint: String) -> void:
	var line := []
	for k in 13:
		var t := k/12.
		var turn := lerpf(-.9,TAU*1.02,t)*side
		var far := r*lerpf(1.12,.20,t)
		line.append(at+Vector3(sin(turn)*far,cos(turn)*far*side,0))
	var hue := Color(tint)
	for k in 12:
		var a: Vector3 = line[k]
		var c: Vector3 = line[k+1]
		var way := (c-a).normalized()
		var off := Vector3(-way.y,way.x,0)*.0062
		quad("plain",[a-off,c-off,c+off,a+off],[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],[Vector2(a.x,a.y),Vector2(c.x,c.y),Vector2(c.x,c.y),Vector2(a.x,a.y)],hue)

func frame_of(x0: float,x1: float,y0: float,y1: float,z: float,thick: float,tint: String) -> void:
	for x: float in [x0+thick*.5,x1-thick*.5]:
		b(x,(y0+y1)*.5,z,thick,y1-y0,.06,tint)
	for y: float in [y0+thick*.5,y1-thick*.5]:
		b((x0+x1)*.5,y,z,x1-x0,thick,.06,tint)

# --- 붉은 줄무늬 간판의 낮은 술집 --------------------------------------------

func tavern() -> void:
	plot(60.66,NORTH_LINE,true)
	const W := 3.06
	const DEEP := .42
	front(0,W,-.3,5.6,[gap(.04,W-.04,-.3,2.72)],DEEP,"stain")
	wrap_up(0,W,5.6,DEEP,"stain")
	# 줄무늬 천막 간판
	for item: Array in [[.0,.96,"e6dfcf"],[.96,1.94,"c8383a"],[1.94,2.42,"7a4038"],[2.42,W,"c8383a"]]:
		b((item[0]+item[1])*.5,3.58,.16,item[1]-item[0],1.78,.32,item[2])
	b(1.98,2.86,.34,2.0,.34,.05,"e9e5d9")
	block("酒菜 さざなみ",1.98,2.86,.37,.20,"4a3a30",5)
	raised("さ\nざ",.48,3.72,.335,.42,"b5322f")
	# 어두운 쪽문과 붉은 격자창
	b(.50,1.1,-DEEP+.05,.92,2.7,.05,"241c18")
	b(.90,1.2,-.14,.09,2.7,.14,"8a2c26")
	b(1.98,2.36,-.12,2.08,.72,.05,"6b3a24")
	b(1.98,.42,-.10,2.08,1.10,.06,"5a3222")
	for i in 7:
		b(1.12+i*.29,.42,-.06,.016,1.06,.02,"3c2118")
	lit(1.12,2.86,1.02,1.98,-.16,glow("d9a24e",.42))
	for i in 7:
		b(1.12+i*.29,1.50,-.10,.045 if i%3 else .075,1.02,.05,"b5432e")
	for y: float in [1.0,1.34,1.66,2.0]:
		b(1.99,y,-.095,1.80,.05,.05,"b5432e")
	b(2.62,.72,.10,.62,.50,.26,"3b271d")
	b(2.62,.99,.12,.68,.04,.32,"523525")
	cooler(.38,2.24,-.02)
	# 간판 위 실외기 세 대와 기와지붕
	for i in 3:
		cooler(.72+i*.86,4.94,.18)
	b(W*.5,4.98,.01,W-.2,.86,.02,"3a332d")
	eave(-.08,W+.10,5.46,6.16,.72,-.10,"4c4b48")
	b(W*.5,5.95,-.25,W+.1,.8,.2,"3f3a35")
	gear.pipe([wall*Vector3(W-.03,5.3,.36),wall*Vector3(W-.03,.05,.08)],.032,"9a9b94")
	close("Tavern_")

# --- 신문 가게: 큰 살창과 흰 타일 기둥, 배달 오토바이 -------------------------

func news_shop() -> void:
	const FRONT_S := -3.88
	plot(63.94,FRONT_S,true)
	const W := 6.42
	const DEEP := .24
	front(0,W,2.92,7.9,[gap(1.14,5.52,3.88,6.86)],.14,"grey")
	wrap_up(0,W,7.9,DEEP,"grey")
	shelf(0,W,2.92,-DEEP,0.,-1.,"grey")
	b(W*.5,2.93,.03,W+.02,.05,.10,"6f6b61")
	b(W*.5,3.80,.05,W-.2,.05,.12,"857f72")
	# 4×3칸 철창
	patch("plain",Vector3(1.14,3.88,-.135),Vector3(4.38,0,0),Vector3(0,2.98,0),Color("3c4340"),.6)
	for i in 4:
		curtain(1.20+i*1.09,2.22+i*1.09,3.92,[6.10,6.72,6.45,6.66][i],-.112,["a39d88","948f7d","aaa38d","9a9482"][i],.10,.012,i*1.7)
	for i in 5:
		b(1.17+i*1.08,5.37,-.02,.075,2.98,.10,"4d5450")
	for y: float in [3.90,4.86,5.84,6.84]:
		b(3.33,y,-.02,4.40,.075,.10,"4d5450")
	glaze(1.16,5.50,3.90,6.84,-.05,"9fb4b82e")
	# 창 전체를 덮은 마름모 철망
	for side: float in [-1.,1.]:
		for i in 62:
			var c := 1.17+(i-22)*.105
			var lo := maxf(3.90,3.90+(1.17-c if side>0. else c-5.49))
			var hi := minf(6.84,3.90+(5.49-c if side>0. else c-1.17))
			if hi-lo>.05:
				bar(Vector3(c+side*(lo-3.90),lo,.036),Vector3(c+side*(hi-3.90),hi,.036),.0045,"55574f")
	# 콘크리트 판의 세로 이음매와 창 밑 턱
	for x: float in [.60,1.92,3.22,4.52,5.80]:
		b(x,3.42,.002,.012,.86,.008,"5f5b50")
		b(x,7.40,.002,.012,.94,.008,"5f5b50")
	b(3.33,3.83,.05,4.5,.05,.12,"9b9585")
	# 문 앞의 흰 타일 턱
	block_of(1.92,5.86,-.3,.09,-DEEP,.30,"white_brick")
	# 흰 타일 기둥
	for item: Array in [[.0,.70],[1.34,1.90],[5.86,W]]:
		block_of(item[0],item[1],-.3,2.92,-DEEP,0.,"white_brick")
	# 계단실
	b(1.02,1.3,-DEEP+.02,.64,3.2,.02,"26231f")
	for i in 6:
		b(1.02,.12+i*.20,-.02-i*.032,.62,.20,.10,"5b564c")
	# 유리 앞면과 들어간 문
	b(3.55,1.35,-DEEP+.02,3.30,3.1,.02,"2b322f")
	sash(1.94,5.02,.52,2.80,-.10,3,"6d716b","36403c",.06)
	b(3.48,.26,-.10,3.10,.54,.10,"8f8b80")
	b(3.48,2.52,-.07,2.10,.10,.03,"d8d8d0")
	b(5.44,1.36,-.16,.78,2.84,.04,"1f2321")
	# 어두운 유리 안에 반쯤 친 회색 커튼(N233 북쪽)
	var veil_in := HareShopDisplay.new(wall)
	veil_in.box(Vector3(3.48,1.62,-.082),Vector3(2.98,2.12,.004),"232a29")
	for i in 26:
		var x := 2.02+i*.076
		veil_in.box(Vector3(x,1.60,-.078),Vector3(.070,2.0,.004),["4c5653","3e4745","576260"][(i*7)%3])
	for x: float in [2.92,3.95]:
		veil_in.box(Vector3(x,1.66,-.070),Vector3(.05,2.2,.02),"5d625e")
	veil_in.done("NewsCurtain")
	add_child(veil_in)
	frame_of(5.08,5.82,.04,2.72,-.12,.07,"4d5450")
	b(5.20,1.2,-.08,.03,.5,.04,"b9bab3")
	b(5.02,.72,.10,.11,1.44,.02,"eeece4")
	block("あ\nさ\nな\nぎ",5.02,.86,.115,.10,"a8322b",3)
	block("あさなぎ新聞店",3.48,3.36,.012,.36,"3b4a5a",6)
	# 벽을 타는 전선
	for item: Array in [[[.10,6.9],[.35,6.0],[.95,5.75],[1.10,6.3]],[[5.6,4.6],[6.0,4.55],[6.35,4.2]],[[6.1,6.6],[6.3,5.9],[6.35,3.2]]]:
		var line := []
		for p: Array in item:
			line.append(wall*Vector3(p[0],p[1],.03))
		gear.pipe(line,.014,"bdb7a6",false,6)
	for p: Vector2 in [Vector2(.45,6.55),Vector2(.42,4.05),Vector2(6.12,3.5)]:
		b(p.x,p.y,.05,.24,.30,.10,"c9c4b5")
	close("News_")
	news_mat()

# 보급소 앞에 깐 검은 깔개(N233). 비탈진 바닥을 따라 놓는다.
func news_mat() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cells := []
	for i in 14:
		var row := []
		for j in 6:
			var p := wall*Vector3(.30+i*.41,0,.10+j*.42)
			row.append(Vector3(p.x,level(Vector2(p.x,p.z),ground,{})+.034,p.z))
		cells.append(row)
	for i in 13:
		for j in 5:
			for k: Array in [[i,j],[i+1,j],[i+1,j+1],[i,j],[i+1,j+1],[i,j+1]]:
				tool.set_uv(Vector2((cells[k[0]][k[1]]-wall.origin).dot(wall.basis.x)/.036,0))
				tool.add_vertex(cells[k[0]][k[1]])
	tool.generate_normals()
	var mat := StandardMaterial3D.new()
	# 고무 깔개의 골
	var ribs := Image.create(8,1,true,Image.FORMAT_RGB8)
	for i in 8:
		ribs.set_pixel(i,0,Color.WHITE*[.34,.30,.36,.62,1.,1.,.92,.60][i])
	ribs.generate_mipmaps()
	mat.albedo_texture = ImageTexture.create_from_image(ribs)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.albedo_color = Color("57524b")
	mat.roughness = .97
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.name = "NewsMat"
	node.mesh = tool.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# --- 자전거 가게 -------------------------------------------------------------

func cycle_shop() -> void:
	plot(70.78,NORTH_LINE,true)
	const W := 5.78
	const DEEP := .24
	front(0,W,-.3,7.9,[gap(.20,5.50,-.3,2.78)],DEEP,"black")
	wrap_up(0,W,7.9,DEEP,"black")
	# 길 쪽으로 나온 세로살 상자
	const L := 1.02
	const R := 5.56
	frame_box(L,R,4.04,6.66,.0,.52,.17,"b3a798")
	b((L+R)*.5,5.40,.06,R-L-.3,2.0,.04,"6f6152")
	slats(L+.24,R-.24,4.66,6.34,.36,.098,.04,"b9ac9c")
	b((L+R)*.5,4.40,.40,R-L-.32,.42,.10,"a88b66")
	b((L+R)*.5,4.36,.455,R-L-.4,.05,.01,"3a2f26")
	# 베이지색 간판 띠
	b(W*.5,3.32,.12,W+.10,1.06,.24,"cdbfa6")
	b(2.80,3.34,.255,2.16,.90,.03,"e6ddcb")
	block("しおかぜ輪業",2.80,3.46,.285,.34,"49626b",7)
	block("SHIOKAZE CYCLE",2.80,3.10,.285,.155,"5d6f74",4)
	for x: float in [2.1,3.5]:
		b(x,3.90,.36,.07,.09,.10,"2c2c2a")
		lit(x-.03,x+.03,3.83,3.85,.36,glow("fff0cf",2.4))
	# 안쪽: 따뜻한 벽과 매단 자전거
	b(2.85,1.2,-DEEP+.02,5.3,3.0,.02,"9a7448")
	lit(.24,5.46,.05,2.70,-DEEP+.04,glow("c08a4e",.42))
	b(2.85,2.62,-.04,5.3,.22,.14,"b98f58")
	for x: float in [.26,1.72,1.94,3.62,5.44]:
		b(x,1.25,-.04,.08,2.6,.12,"b98f58")
	# 흰 등을 단 선반 둘에 세워 둔 자전거(N222 서쪽)
	for y: float in [.72,1.52]:
		b(4.54,y,-.15,1.66,.05,.14,"dcd8cc")
		lit(3.74,5.34,y+.62,y+.67,-.17,glow("fff2d8",1.3))
	for i in 6:
		gear.put("bike_sport",wall*Transform3D(Basis.from_scale(Vector3(.52,.52,.22)),Vector3(4.06+(i%3)*.47,.75+(i/3)*.80,-.13)),["2b3034","7a3a2e","31505a","24282b","8a8d8c","5a4a34"][i])
	for i in 3:
		b(.98,.60+i*.46,-.16,1.2,.03,.12,"6b4a2e")
		b(.70+i*.22,.74+i*.46,-.15,.26,.22,.08,["d9d4c4","7a9a5a","c9762e"][i])
	glaze(.30,1.70,.05,2.50,-.02,"c9b88a1c")
	glaze(1.98,3.58,.05,2.50,-.02,"c9b88a1c")
	glaze(3.66,5.42,.05,2.50,-.02,"c9b88a1c")
	lamp(2.8,2.2,.7,4.6,1.1,"ffd49a")
	gear.put("bike_sport",wall*Transform3D(Basis.from_scale(Vector3(.82,.82,.5)),Vector3(2.78,1.30,-.10)),"c9d2d6")
	close("Cycle_")

# 속이 빈 상자 틀
func frame_box(x0: float,x1: float,y0: float,y1: float,z0: float,z1: float,thick: float,tint: String) -> void:
	for x: float in [x0+thick*.5,x1-thick*.5]:
		b(x,(y0+y1)*.5,(z0+z1)*.5,thick,y1-y0,z1-z0,tint)
	for y: float in [y0+thick*.35,y1-thick*.35]:
		b((x0+x1)*.5,y,(z0+z1)*.5,x1-x0,thick*.7,z1-z0,tint)

# --- 집을 헐고 낸 주차장(N222 북쪽) -------------------------------------------

func parking_screen() -> void:
	plot(76.98,NORTH_LINE,true)
	const W := 7.2
	const BACK := -3.62
	# 길 위쪽을 막은 반투명 골판
	var behind: Array[Rect2] = [Rect2(2.33,-1.,.10,8.),Rect2(4.71,-1.,.10,8.),Rect2(1.90,.24,1.9,1.0)]
	veil(.10,W-.06,2.86,7.9,-.02,behind)
	for i in 6:
		b(W*.5,2.84+i*.98,.02,W-.1,.06,.06,"4c4b47")
	for x: float in [.10,2.48,4.86,W-.08]:
		b(x,4.0,-.10,.10,8.0,.10,"7d807d")
	b(2.95,3.60,-.14,1.9,1.0,.04,"8a8d8c")
	# 아스팔트 바닥과 주차 칸
	shelf(-.02,W+.04,.012,BACK,.06,1.,"asphalt")
	for x: float in [2.45,2.72,4.95,5.22]:
		b(x,.016,-1.95,.09,.006,3.2,"dfe0da")
	for x: float in [2.585,5.085]:
		b(x,.016,-.38,.35,.006,.09,"dfe0da")
	# 길과 만나는 자리의 쇠살 배수구
	b(W*.5,.014,-.17,W-.1,.008,.20,"8d9499")
	for i in 140:
		b(.10+i*.05,.018,-.17,.020,.004,.14,"555b60")
	for i in 3:
		gear.put("cone",wall*Transform3D(Basis.from_scale(Vector3(1.,1.-.03*i,1.)),Vector3(.62,i*.09,-.50)))
	feet.append(wall*Vector3(.62,0,-.5))
	# 서쪽 이웃의 흰 타일 옆벽
	leaf([Vector3(.06,-.3,-.02),Vector3(.06,-.3,BACK),Vector3(.06,6.4,BACK),Vector3(.06,6.4,-.02)],[Vector2(3.7,-.3),Vector2(0,-.3),Vector2(0,6.4),Vector2(3.7,6.4)],"white_brick")
	leaf([Vector3(.06,-.3,BACK),Vector3(.06,-.3,-.02),Vector3(.06,6.4,-.02),Vector3(.06,6.4,BACK)],[Vector2(0,-.3),Vector2(3.7,-.3),Vector2(3.7,6.4),Vector2(0,6.4)],"white_brick")
	b(.18,.16,BACK*.5,.24,.34,-BACK,"b5b1a6")
	# 동쪽 이웃 벽
	leaf([Vector3(W-.04,-.3,BACK),Vector3(W-.04,-.3,-.02),Vector3(W-.04,6.0,-.02),Vector3(W-.04,6.0,BACK)],[Vector2(0,-.3),Vector2(3.7,-.3),Vector2(3.7,6.0),Vector2(0,6.0)],"rib")
	leaf([Vector3(W-.04,-.3,-.02),Vector3(W-.04,-.3,BACK),Vector3(W-.04,6.0,BACK),Vector3(W-.04,6.0,-.02)],[Vector2(3.7,-.3),Vector2(0,-.3),Vector2(0,6.0),Vector2(3.7,6.0)],"rib")
	# 뒤 담
	var saved := wall
	wall = saved*Transform3D(Basis.IDENTITY,Vector3(0,0,BACK))
	flat(0,W,-.3,1.7,0,"concrete")
	b(W*.5,1.72,.0,W,.06,.16,"a9a598")
	# 큰길 가게의 붉은 뒷벽이 비쳐 보이지 않게 골함석으로 가린다
	flat(0,W,1.75,4.4,-.02,"rib")
	wall = saved
	close("Parking_")
