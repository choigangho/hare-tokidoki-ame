extends RefCounted
# 큰길 건너 비탈의 집들. 겉만 있다. 자리와 높이는 마을 뼈대(village.json)의 이름 그대로여서
# homes/집이름.gd 를 두면 그 집만 그것으로 바뀐다. 모양은 원본 사진 N296_h000, N295_h315 를 따라 나눴다.
const EYE := Vector2(-37.,-1.2)
# 앞줄: 사진에 보이는 집
const FRONT := {"B2397":"brick","B2391":"modern","B2395":"tiled","B2394":"brown","B2393":"tiled","B2383.2":"modern","B2383.1":"white","B2381":"modern","B2384":"white",
	"B2482":"school","X-011-073":"school","B2483":"school","B2484":"white","B2377":"tiled","B2379.1":"white","B2379.2":"tiled"}
var v: RefCounted
var town: Control
var kit: RefCounted
var dice := RandomNumberGenerator.new()
var up_wall := ""

func _init(village: RefCounted) -> void:
	v = village
	town = v.town

func takes(spec: Dictionary) -> bool:
	if "box" not in spec.blocks[0]: return false
	if spec.id in FRONT: return true
	var b: Array = spec.blocks[0].box
	var d := Vector2(b[0],b[1])-EYE
	return b[1]<-30. and d.length()<195. and absf(rad_to_deg(atan2(d.x,-d.y))+10.)<66. and b[3]*b[4]<v.BIG

func build(spec: Dictionary) -> void:
	dice.seed = hash(spec.id)
	var kind: String = FRONT.get(spec.id,"")
	for b: Dictionary in spec.blocks:
		var box: Array = b.box
		var mid := Vector2(box[0],box[1])
		var u := Vector2.from_angle(box[2])
		var w := Vector2(-u.y,u.x)
		var half := Vector2(box[3],box[4])*.5
		if kind=="modern" and "line" in b or kind=="modern" or kind=="brick" or kind=="school":
			mass(spec,mid,u,w,half,b.eave,0.,kind)
			continue
		# 뒤쪽의 긴 덩어리는 작은 집 두세 채로 나눠 지붕 높이와 방향을 엇갈리게 한다
		var n := clampi(roundi(maxf(half.x,half.y)*2./7.6),1,4)
		var along := u if half.x>=half.y else w
		var long := maxf(half.x,half.y)
		for i in n:
			var c := mid+along*long*((2.*i+1.)/n-1.)
			var h := Vector2(half.x/n,half.y) if half.x>=half.y else Vector2(half.x,half.y/n)
			var style: String = kind if kind and i==0 else ["white","white","tiled","tiled","brown","brown","modern","white"][dice.randi()%8]
			var eave: float = b.eave+(dice.randf_range(-1.1,.5) if n>1 else 0.)
			mass(spec,c,u,w,h-Vector2(.06,.06),eave,maxf(minf(h.x,h.y)*.62,.8),style,i==0)

# 벽과 지붕의 색은 본편의 그 집 것을 따른다(coats.json, tools/pixel/coats.py 가 뽑음). 이름이 없거나 덩어리를 나눠 새로 생긴 집은 본편의 다른 집 하나를 골라 닮게 한다
const WALLS := {"sl_white":"c9c9c6","sl_ivory":"cdc6b4","sl_cream":"d5c5a4","sl_sand":"bda58b","sl_grey":"b0b2ac","sl_tin":"8a939a","sl_woodl":"7b5a41","sl_wood":"5a4a3e"}
const TILES := {"sl_tile":"4a525a","sl_tilel":"66666c","sl_tilek":"393941","sl_tileb":"53443a","sl_tilec":"395273","sl_tiler":"7b4a39","sl_tileg":"4a624a"}
var paints: Dictionary = {}
func paint(id: String) -> Array:
	if paints.is_empty(): paints = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/coats.json"))
	var own: Array = paints.get(id,paints.values()[dice.randi()%paints.size()])
	return [near(WALLS,own[0],"sl_ivory"),near(TILES,own[1],"sl_tile")]

func near(list: Dictionary,hex: String,other: String) -> String:
	if hex=="": return other
	var c := Color(hex)
	var best := 9.
	for k: String in list:
		var q := Color(list[k])
		var d := Vector3(c.r-q.r,c.g-q.g,c.b-q.b).length()
		if d<best:
			best = d
			other = k
	return other

func mass(spec: Dictionary,mid: Vector2,u: Vector2,w: Vector2,half: Vector2,eave: float,rise: float,kind: String,whole := true) -> void:
	var look := paint(spec.id if whole else "")
	var coat: String = "sl_white" if kind=="brick" else look[0]
	var tile: String = look[1]
	var flat := rise<=0. or kind=="modern"
	if flat: eave += .35
	var ring := [mid-u*half.x-w*half.y,mid+u*half.x-w*half.y,mid+u*half.x+w*half.y,mid-u*half.x+w*half.y]
	for i in 4:
		var p: Vector2 = ring[i]
		var q: Vector2 = ring[(i+1)%4]
		var n := ((p+q)*.5-mid).normalized()
		var x := Vector3(n.y,0,-n.x)       # 마주 보고 오른쪽
		var l: Vector2 = p if (q-p).dot(Vector2(x.x,x.z))>0. else q
		facade(spec,Vector3(l.x,0,l.y),x,p.distance_to(q),eave,kind,coat,n.y>.35,n)
	var at := func(a: float,c: float,y: float) -> Vector3:
		var k := mid+u*a+w*c
		return Vector3(k.x,y,k.y)
	var ux := Vector3(u.x,0,u.y)
	var wx := Vector3(w.x,0,w.y)
	if flat:
		v.hull.corner("sl_grey",[at.call(-half.x,-half.y,eave-.25),at.call(half.x,-half.y,eave-.25),at.call(half.x,half.y,eave-.25),at.call(-half.x,half.y,eave-.25)],ux,-wx if ux.cross(-wx).y>0. else wx)
		if dice.randf()<.7:      # 옥상의 물탱크
			var o: Vector3 = at.call(half.x*.4,-half.y*.3,eave-.25)
			kit.turn("sl_grey",o,[[1.35,.0],[1.3,.5],[.45,.5],[.45,.0]],9)
			for e: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:      # 다리
				kit.beam("sl_tin",o+Vector3(e.x*.30,-.05,e.y*.30),o+Vector3(e.x*.30,.47,e.y*.30),.06,.06)
		return
	# 박공지붕. 아래에서 기와가 보이게 처마 쪽이 길을 보고, 넷에 하나는 박공이 길을 본다
	if (absf(u.x)<absf(w.x))!=(dice.randf()<.24):
		var t := ux
		ux = wx
		wx = t
		half = Vector2(half.y,half.x)
		rise = half.y*.62
	var m := Vector3(mid.x,eave,mid.y)
	const OUT := .48
	var fall := rise/half.y*OUT
	for s: float in [-1.,1.]:
		var e := m+wx*s*(half.y+OUT)-Vector3.UP*fall
		var r := m+Vector3.UP*rise
		var a := ux*(half.x+.32)
		v.hull.corner(tile,[e-a,e+a,r+a,r-a],ux*(1. if ux.cross((r-e).normalized()).y>0. else -1.),(r-e).normalized())
		v.hull.corner("hu_post",[e-a,e+a,e+a-Vector3.UP*.13,e-a-Vector3.UP*.13],ux*(1. if ux.cross(Vector3.UP).dot(wx*s)>0. else -1.),Vector3.UP)
		var g := m+ux*s*half.x
		v.hull.corner(coat,[g-wx*half.y,g+wx*half.y,g+Vector3.UP*(rise-.05)],wx*(1. if wx.cross(Vector3.UP).dot(ux*s)>0. else -1.),Vector3.UP)
		for k: float in [-1.,1.]: v.hull.beam(m+ux*s*(half.x+.32)+wx*k*(half.y+OUT)-Vector3.UP*(fall+.06),m+ux*s*(half.x+.32)+Vector3.UP*(rise-.06),.13)
	v.hull.beam(m-ux*(half.x+.34)+Vector3.UP*(rise+.05),m+ux*(half.x+.34)+Vector3.UP*(rise+.05),.24)
	if dice.randf()<.35:      # 안테나
		var o := m+ux*half.x*.5+Vector3.UP*rise
		kit.zero = o
		kit.right = ux
		kit.deep = Vector3.UP.cross(ux)
		kit.box("cf_iron",-.02,.02,0.,1.7,-.02,.02)
		for i in 4: kit.box("cf_iron",-.45+i*.05,.45-i*.05,1.15+i*.14,1.17+i*.14,-.012,.012)

# 벽 한 면. 길을 보는 면은 창과 베란다를 갖추고, 나머지는 드문드문
func facade(spec: Dictionary,zero: Vector3,x: Vector3,long: float,eave: float,kind: String,coat: String,seen: bool,n: Vector2) -> void:
	kit.zero = zero
	kit.right = x
	kit.deep = Vector3.UP.cross(x)
	var floor_: float = spec.floor
	var foot: float = spec.foot-.4
	if floor_-foot>.05: kit.slab("al_stone" if floor_-foot>1.2 else "hu_conc",[Vector2(-.04,floor_+.12),Vector2(long+.04,floor_+.12),Vector2(long+.04,foot),Vector2(-.04,foot)],-.05,0.)
	if kind=="brick" and seen:
		brick(long,floor_,eave)
		return
	kit.slab(coat,[Vector2(0,eave),Vector2(long,eave),Vector2(long,floor_),Vector2(0,floor_)],0.,eave)
	if long<1.6: return
	if spec.id=="B2391" and seen and long>5.: porch(long*.45,long*.42,floor_+2.9)
	var floors := maxi(1,roundi((eave-floor_)/2.95))
	var tall := (eave-floor_-.2)/floors
	if kind=="school":
		for k in floors:
			var many := int(long/2.0)
			for i in many: pane("sl_wide" if dice.randf()<.55 else "sl_widn",(i+.5)*long/many,floor_+k*tall+.95,1.05)
			kit.box("sl_ivory",0.,long,floor_+(k+1)*tall-.12,floor_+(k+1)*tall+.05,-.10,.01)
		return
	for k in floors:
		var y := floor_+k*tall
		if not seen:
			if long>2.6 and dice.randf()<.6: pane("sl_pair" if dice.randf()<.45 else "sl_pain",long*dice.randf_range(.3,.7),y+1.,.9)
			continue
		var many := maxi(1,int(long/2.7))
		for i in many:
			if dice.randf()<.10: continue
			var lit := dice.randf()<.55
			var wide := long/many>2.3 and dice.randf()<.55
			pane(("sl_wide" if lit else "sl_widn") if wide else ("sl_pair" if lit else "sl_pain"),(i+.5)*long/many+dice.randf_range(-.15,.15),y+.95,1.)
		if k>0 and dice.randf()<.45: porch(long*dice.randf_range(0.,.35),minf(long*.55,3.6),y)
		elif k>0 and kind!="modern": kit.box("hu_seam",-.1,long+.1,y-.06,y+.03,-.55,.0)
	if dice.randf()<.7: kit.box("vg_pipe",long-.12,long-.05,floor_,eave,-.09,-.02)

func pane(title: String,u: float,y: float,size_in: float) -> void:
	var s: Vector2 = town.extent(title)*size_in
	town.face(title,kit.p(u-s.x*.5,y+s.y,-.05),kit.right,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
	kit.box("hu_post",u-s.x*.5-.07,u+s.x*.5+.07,y+s.y+.02,y+s.y+.07,-.26,.0)
	kit.box("sl_grey",u-s.x*.5-.05,u+s.x*.5+.05,y-.06,y,-.12,.0)

# 베란다: 난간과 널어 둔 빨래
func porch(u: float,wide: float,y: float) -> void:
	kit.box("sl_grey",u,u+wide,y-.10,y,-.85,.0)
	kit.box("vg_pipe",u,u+wide,y+.92,y+.98,-.85,-.80)
	for i in int(wide/.22)+1: kit.box("vg_pipe",u+i*.22,u+i*.22+.03,y,y+.92,-.84,-.81)
	for s: float in [0.,wide]: kit.box("vg_pipe",u+s-.02,u+s+.02,y+.92,y+.98,-.85,.0)

# 큰길에서 가장 잘 보이는 흰 이층집: 왼쪽 아래는 붉은 벽돌과 아치문, 오른쪽 아래는 안으로 들어간 현관, 위층은 넓은 창 둘
func brick(long: float,y0: float,eave: float) -> void:
	var mid := y0+2.75
	var cut := long*.42
	kit.slab("sl_white",[Vector2(0,eave),Vector2(long,eave),Vector2(long,mid),Vector2(0,mid)],0.,eave)
	kit.slab("sl_brick",[Vector2(0,mid),Vector2(cut,mid),Vector2(cut,y0),Vector2(0,y0)],-.02,eave)
	# 안으로 들어간 현관
	kit.slab("sl_ivory",[Vector2(cut,mid),Vector2(long,mid),Vector2(long,y0),Vector2(cut,y0)],1.4,eave)
	kit.flank("sl_brick",cut,y0,mid,-.02,1.4,1.)
	kit.flank("sl_white",long-.3,y0,mid,0.,1.4,-1.)
	kit.box("sl_white",long-.3,long,y0,mid,.0,.3)
	kit.box("sl_brick",long-.36,long-.29,y0,mid,-.02,.3)
	kit.flat("sl_white",cut,long,0.,1.4,mid,true)
	kit.box("sl_white",cut+(long-cut)*.42-.17,cut+(long-cut)*.42+.17,y0,mid,.05,.39)
	for k: Array in [[.20,"sl_wide"],[.70,"sl_pair"]]:
		var s: Vector2 = town.extent(k[1])
		town.face(k[1],kit.p(cut+(long-cut)*k[0]-s.x*.5,y0+.85+s.y,1.36),kit.right,Vector3.DOWN,s)
	town.lamp(kit.p(cut+(long-cut)*.45,mid-.5,.5),"ffc27a",1.3,4.5)
	kit.fence("fr_tube",[kit.p(cut+.1,y0,.1),kit.p(long-.4,y0,.1)],.8,.9)
	# 아치문과 좁은 아치창 셋
	arch(cut*.20,y0,1.1,2.1,"k")
	for i in 3: arch(cut*(.46+i*.19),y0+.75,.42,1.35,"o")
	for k: Array in [[.25,"sl_wide",1.35],[.62,"sl_widn",1.3],[.83,"sl_slim",1.]]: pane(k[1],long*k[0],mid+.95,k[2])
	kit.box("sl_ivory",-.05,long+.05,eave-.06,eave+.05,-.08,.25)

func arch(u: float,y: float,wide: float,high: float,tone: String) -> void:
	var ring := [Vector2(u-wide*.5,y),]
	for i in 9: ring.append(Vector2(u-cos(PI*i/8.)*wide*.5,y+high-wide*.5+sin(PI*i/8.)*wide*.5))
	ring.append(Vector2(u+wide*.5,y))
	kit.slab("cf_iron" if tone=="k" else "sl_white",ring.map(func(q: Vector2) -> Vector2: return Vector2(u+(q.x-u)*1.14,q.y+(.05 if q.y>y+.1 else 0.))),-.035,0.)
	kit.slab("cf_beam" if tone=="k" else "cf_bulb",ring,-.05,0.)

# 비탈의 풀과 덤불: 축대를 덮은 풀, 집 뒤의 나무
func green(lines: Array) -> void:
	dice.seed = 77
	var white: GDScript = load("res://pixel/QuietWhite.gd")
	var piles := {"sl_dry":[],"sl_lush":[],"sl_scrub":[],"vg_bush":[],"vg_tree0":[],"vg_tree1":[]}
	for ps: Array in lines:      # 난간이 선 축대 끝에서 철길까지 흘러내린다
		for i in ps.size()-1:
			var a: Vector3 = ps[i]
			var b: Vector3 = ps[i+1]
			var n := (b-a).normalized().cross(Vector3.UP)
			if n.z<0.: n = -n
			for j in int(a.distance_to(b)*9.):
				var t := pow(dice.randf(),.8)
				var o := a.lerp(b,dice.randf())+n*(.3+t*3.9)
				o.y = lerpf(a.y-.1,.75,clampf(t*1.02,0.,1.))-.15
				var k := dice.randf()
				piles["sl_lush" if k<.68 else "sl_scrub" if k<.92 else "sl_dry" if k<.96 else "vg_bush"].append([o,dice.randf_range(.35,.85)])
	for id: String in v.specs:      # 집 사이의 나무
		var spec: Dictionary = v.specs[id]
		if not takes(spec) or dice.randf()<.25: continue
		var box: Array = spec.blocks[0].box
		var w := Vector2(-sin(box[2]),cos(box[2]))
		if w.y>0.: w = -w
		for i in dice.randi_range(1,3):
			var c: Vector2 = Vector2(box[0],box[1])+w*(box[4]*.5+dice.randf_range(1.,2.6))+Vector2(w.y,-w.x)*dice.randf_range(-.6,.6)*box[3]
			piles["vg_tree0" if i%2 else "vg_tree1"].append([Vector3(c.x,spec.floor-.3,c.y),dice.randf_range(3.6,6.8)])
	for k: Array in [[-58.3,-35.6,6.4],[-60.0,-36.4,7.4],[-58.2,-33.6,2.4],[-60.4,-34.4,2.6],[-41.2,-35.2,3.2]]:      # 사진 속 흰 이층집 양옆의 나무
		piles["vg_tree0" if k[2]>3. else "vg_bush"].append([Vector3(k[0],v.specs["B2397"].floor-.9,k[1]),k[2]])
	for i in 14: piles["vg_tree1" if i%2 else "vg_tree0"].append([Vector3(-94.+i*2.1,88.+dice.randf()*2.,-225.+dice.randf_range(-1.5,1.5)),dice.randf_range(7.,10.5)])      # 꼭대기 흰 건물의 발치
	for title: String in piles:
		piles[title] = piles[title].filter(func(k: Array) -> bool: return not v.Midway.inside(k[0]) and not v.Midway.blocks(k[0].x,k[0].z,2.3))      # 새로 지은 중간길 구간은 스스로 심는다
		if piles[title].is_empty(): continue
		var s: Vector2 = town.extent(title)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in 2:
			var x := Vector3.RIGHT.rotated(Vector3.UP,q*PI*.5)
			town.face(title,Vector3.UP-x*.5*s.x/s.y,x,Vector3.DOWN,Vector2(s.x/s.y,1.),Vector2.ZERO,tool,Vector2i.ONE,true)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = tool.commit()
		many.instance_count = piles[title].size()
		for i in many.instance_count:
			var k: Array = piles[title][i]
			var big: float = .001 if town.quiet and (white.covers(k[0].x,k[0].z) or load("res://pixel/QuietCamphor.gd").covers(k[0].x,k[0].z) or load("res://pixel/QuietBank.gd").covers(k[0].x,k[0].z) or load("res://pixel/QuietSeat.gd").covers(k[0].x,k[0].z) or load("res://pixel/QuietSpring.gd").covers(k[0].x,k[0].z)) else k[1]      # 한적한 자리에서 새로 지은 길과 마당
			many.set_instance_transform(i,Transform3D(Basis(Vector3.UP,dice.randf()*TAU).scaled(Vector3.ONE*big),k[0]))
		var node := MultiMeshInstance3D.new()
		node.name = "slope_"+title
		node.multimesh = many
		node.material_override = v.airy(town.skin(title,"tree")) if title.begins_with("sl") else town.skin(title)
		town.street.add_child(node)

# 언덕 꼭대기: 성처럼 층층이 좁아지는 누각과 흰 건물. 멀어서 윤곽만 읽히면 된다
func crest() -> void:
	dice.seed = 5
	var o := Vector3(-107,97.,-226)
	var turn := .35
	var x := Vector3(cos(turn),0,sin(turn))
	var z := Vector3(-sin(turn),0,cos(turn))
	var tiers := [[5.4,5.2],[4.5,4.],[3.6,3.6],[2.7,3.2]]      # 반 너비, 높이
	for i in tiers.size():
		var h: float = tiers[i][0]
		var up: float = tiers[i][1]
		var inner: float = tiers[i+1][0] if i<3 else .5
		var rise := .9 if i<3 else 2.3
		for s: Array in [[x,z],[z,-x],[-x,-z],[-z,x]]:
			var a: Vector3 = s[0]
			var n: Vector3 = s[1]
			var c := o+n*h
			v.hull.corner("sl_white",[c-a*h,c+a*h,c+a*h+Vector3.UP*up,c-a*h+Vector3.UP*up],a,Vector3.UP)
			var e := o+n*(h+1.25)+Vector3.UP*(up-.35)
			var r := o+n*inner+Vector3.UP*(up+rise)
			v.hull.corner("sl_tile",[e-a*(h+1.25),e+a*(h+1.25),r+a*inner,r-a*inner],a,(r-e).normalized())
			var b := h+1.25      # 밑에서 올려다보이는 처마의 그늘
			v.hull.corner("cf_iron",[e-a*b-Vector3.UP*.5,e+a*b-Vector3.UP*.5,e+a*b,e-a*b],a,Vector3.UP)
			v.hull.corner("cf_iron",[c-a*h+Vector3.UP*(up-.9),c+a*h+Vector3.UP*(up-.9),e+a*b-Vector3.UP*.5,e-a*b-Vector3.UP*.5],a,(e-c).normalized())
			kit.zero = c-a*h
			kit.right = a
			kit.deep = -n
			for k in 2: kit.box("cf_iron",h*(.6+k*.8)-.35,h*(.6+k*.8)+.35,up*.35,up*.65,-.06,.0)
		o.y += up+rise-.35
	mass({"id":"crest","floor":101.,"foot":96.},Vector2(-78,-236),Vector2(1,0),Vector2(0,1),Vector2(12,5),107.5,0.,"modern")
