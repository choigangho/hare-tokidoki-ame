extends "res://world/districts/west/LookoutStair.gd"
## 덩굴에 묻힌 비탈길(N084)과 그 위 갈림길(N065). 두 자리의 사진에서 읽었다.
## 왼쪽은 낮은 시멘트 단, 오른쪽은 매끈한 비탈띠이고 그 옆으로 물길이 붙는다. 자리와 높이는 VineLine.gd에 있다.
## 덩굴 밑 둔덕의 속과 큰 바위의 뒤, 집 마당은 사진에 가려 추정으로 이었다.
const VineLine := preload("res://world/districts/west/VineLine.gd")
const Kudzu := preload("res://world/nature/Kudzu.gd")
const PipeRail := preload("res://world/districts/west/StoneGoods.gd")
const VINE_LAMP := Vector2(9.2,-1.86)
const VINE_BOX := Vector2(24.0,-1.27)
const THIN_TREE := Vector2(13.4,-1.36)
const STEP_TREE := Vector2(26.6,-1.16)

const VINE_LITTER := ["7a5a3c","8f6b45","644a35","a07a50","4f4034"]
const CHERRY := ["3f7a31","5a9a3e","2f6428","74ad48","4b8836"]
const HEDGE := ["2f6a2c","3f8036","285a28","549444","38752f"]
const GOLD := ["a8a53a","c2b448","8a9a38","b89a3c","6f8c34"]
const THICKET := ["24441f","315a29","1f3d1c","3c6a30","2a5024"]
var lane: VineLine
var vines: Kudzu
var bump: FastNoiseLite

func build_vine(hill: HareHill,village: Node3D,height: Callable) -> void:
	lane = VineLine.new()
	bounds(hill)
	if DisplayServer.get_name()=="headless":
		return
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 84
	wall = Transform3D.IDENTITY
	bump = FastNoiseLite.new()
	bump.seed = 840
	bump.frequency = 1.
	vines = Kudzu.new(8401)
	gear = HareStreetProps.new()
	gear.name = "VineGear"
	add_child(gear)
	lane_floor_new()
	patches()
	fork_floor_new()
	end_plates()
	left_kerb()
	gutters()
	vine_banks()
	white_rail(hill.vine_rail)
	vine_furniture()
	thin_trees()
	fork_mound()
	great_tree()
	house_front()
	dark_wood()
	fallen_leaves()
	vines.finish(self,"Kudzu")
	finish_tubes(tubes,14)
	finish_sprigs("VineLeaves")
	gear.finish()
	close("VineLane_")

# 덩굴 앞, 물길 앞, 갈림길 양쪽에서 막는다. 왼쪽 위는 흰 난간(Hill.gd)이 막는다.
func bounds(hill: HareHill) -> void:
	var low := lane.side(-1.56,0.,14.,1.)
	hill.wall_boundary(low)
	var last: float = lane.data.fork[0]
	var right := lane.side(1.0,0.,last-.15,1.)
	for k in 6:
		right.append(lane.fork_spot(k/5.,1.)+Vector3.UP*.02)
	hill.wall_boundary(right)
	var left := PackedVector3Array()
	for k in 6:
		left.append(lane.fork_spot(1.-k/5.,0.))
	left.append_array(lane.side(1.0,lane.data.fork[1]+.1,lane.length(),1.))
	hill.wall_boundary(left)
	for q: Vector3 in [Vector3(STEP_TREE.x,STEP_TREE.y,.12),Vector3(THIN_TREE.x,THIN_TREE.y,.08)]:
		var post := PackedVector3Array()
		for k in 7:
			post.append(lane.spot(q.x,q.y)+Vector3(cos(TAU*k/6.),0,sin(TAU*k/6.))*q.z)
		hill.wall_boundary(post)

func wide_noise(p: Vector3,size: float) -> float:
	return bump.get_noise_3dv(p*size)

# --- 바닥 ----------------------------------------------------------------------

## 시멘트 빛. 위로 갈수록 이끼와 물때가 짙고, 갈림길 아래는 볕에 바랬다.
func cement_hue(p: Vector3,s: float,edge: float) -> Color:
	var old := smoothstep(22.5,26.,s)
	var tone := lerpf(.475,.335,old)
	tone *= 1.+.16*wide_noise(p,.7)+.05*wide_noise(p+Vector3.ONE*9.,4.)
	tone *= 1.-.30*edge
	var hue := Color(tone*.985,tone,tone*.99)
	var moss := smoothstep(.10,.45,wide_noise(p+Vector3.ONE*31.,1.4)+.28*edge+.16*old)
	return hue.lerp(Color(.22,.25,.15),moss*lerpf(.28,.55,old))

## 손으로 바른 시멘트의 완만한 굴곡. 한 장으로 편 판처럼 보이지 않게 한다.
func roll(p: Vector3) -> float:
	return .034*wide_noise(p*Vector3(1,0,1),.62)+.012*wide_noise(p*Vector3(1,0,1),2.1)

# 깨진 자리를 덧바른 시멘트. 가장자리가 들쭉날쭉하고 옛 바닥보다 조금 솟는다.
func patches() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [거리, 옆, 반지름 앞뒤, 반지름 옆, 밝기]
	var n := 0
	for q: Array in [[1.8,.42,.55,.34,.40],[5.2,.55,.80,.27,.52],[8.1,.35,.42,.30,.36],[11.6,.52,.95,.30,.50],[14.9,.40,.50,.36,.38],[18.2,.50,.70,.30,.54],[21.3,-.35,.62,.70,.40],[22.6,.50,.55,.36,.53],[23.6,-.60,.48,.44,.33],[26.4,.50,.80,.30,.40],[29.3,.38,.46,.34,.30],[32.6,.52,.90,.28,.41],[36.0,.42,.60,.32,.31]]:
		n += 1
		var rows := []
		for j in 7:
			var f := j/6.
			var row := []
			for k in 41:
				var a := TAU*(k%40)/40.
				var wob := 1.+.20*bump.get_noise_2d(cos(a)*1.6+n*7.,sin(a)*1.6)+.10*bump.get_noise_2d(cos(a)*6.+n*7.,sin(a)*6.)
				var s := clampf(q[0]+cos(a)*q[2]*f*wob,.02,lane.length()-.02)
				var d := clampf(q[1]+sin(a)*q[3]*f*wob,lane.data.left+.1,lane.data.right-.03)
				var p := lane.spot(s,d)
				p.y += roll(p)-.018*absf((d-lane.data.split)/(lane.data.right-lane.data.split)-.5)*float(d>lane.data.split)+(.014 if j<6 else -.012)-.004*f
				var tone: float = q[4]*(1.+.16*wide_noise(p,3.))*(1. if j<5 else .8)
				row.append([p,Color(tone,tone*1.005,tone*.985)])
			rows.append(row)
		for j in 6:
			for k in 40:
				for v: Array in [rows[j][k],rows[j+1][k+1],rows[j+1][k],rows[j][k],rows[j][k+1],rows[j+1][k+1]]:
					tool.set_color(v[1])
					tool.set_uv(Vector2(v[0].x,v[0].z))
					tool.add_vertex(v[0])
	mould(tool,"VinePatches",grit_skin(1.1,.6,0.,.8,"worn_cement",.5))

func lane_floor_new() -> void:
	var cuts := [0.]
	var risers := lane.risers()
	for r: float in risers:
		cuts.append(r)
	for q: Dictionary in [lane.data.low,lane.data.high]:
		cuts.append(q.start+q.count*q.going)
	cuts.append(lane.length())
	cuts.sort()
	var split: float = lane.data.split
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(p: Vector3,hue: Color) -> void:
		tool.set_color(hue)
		tool.set_uv(Vector2(p.x,p.z))
		tool.add_vertex(p)
	var strip := func(line: Array,next: Array) -> void:
		for k in line.size()-1:
			for q: Array in [line[k],next[k],line[k+1],line[k+1],next[k],next[k+1]]:
				put.call(q[0],q[1])
	# 비탈띠는 처음부터 끝까지 한 장이다. 단 쪽 옆면을 함께 내린다.
	var before := []
	var count := ceili(lane.length()/.20)
	for i in count+1:
		var s := lane.length()*i/count
		var row := []
		for k in 11:
			var d := lerpf(split,lane.data.right+.03,k/10.)
			var p := lane.spot(s,d)
			p.y += roll(p)-.018*absf(k/10.-.5)
			# 비탈띠에는 미끄럼을 막는 빗자국이 가로로 나 있다.
			var hue := cement_hue(p,s,pow(maxf(0.,absf(k/10.-.5)*2.-.55)/.45,2.))
			row.append([p,hue])
		row.push_front([row[0][0]+Vector3.DOWN*.30,(row[0][1] as Color)*.7])
		if before:
			strip.call(before,row)
		before = row
	tool.set_smooth_group(0)
	# 낮은 단. 앞턱이 둥글게 닳고 군데군데 이가 빠졌다.
	for i in cuts.size()-1:
		var s0: float = cuts[i]
		var s1: float = cuts[i+1]
		if s1-s0<.02:
			continue
		var nose := s0 in risers
		var upper := s0>22.
		var stops := [0.,.010,.05,.12,.3,.5,.7,.88,1.] if nose else [0.,.2,.4,.6,.8,1.]
		var rows := []
		for t: float in stops:
			var s := lerpf(s0,s1,t)
			var row := []
			for k in 13:
				var u := k/12.
				var d := lerpf(lane.data.left-.06,split,u)
				var wander := .022*wide_noise(Vector3(s0*3.,u*2.4,0),1.)*(1.-t) if nose else 0.
				var p := lane.spot(clampf(s+wander,0.,lane.length()),d)
				var y := lane.rise(minf(s0+(s1-s0)*t+.0005,s1-.0005))
				var chip := maxf(0.,wide_noise(Vector3(s0*9.,d*7.,3.),1.)-.18)*.09 if t<.06 and nose else 0.
				var round := .009 if t==0. and nose else 0.
				p.y += y-round-chip+roll(p)*.8
				var hue := cement_hue(p,s,.8*pow(1.-u,3.)+.45*smoothstep(.80,1.,t))
				if nose and t<.13:
					# 앞턱은 닳아 희끗한 돌가루가 드러난다. 갈림길 바로 아래 다섯 단은 흰 칠이 남아 있다.
					var paint := smoothstep(.05,.30,wide_noise(p+Vector3.ONE*17.,5.)+(.24 if s0>15.6 and s0<20.6 else -.03))
					hue = hue.lerp(Color(.66,.67,.655) if not upper else Color(.44,.45,.43),paint*(.75 if not upper else .5))
				row.append([p,hue])
			rows.append(row)
		if nose:
			var foot := []
			for q: Array in rows[0]:
				var p: Vector3 = q[0]
				foot.append([p+Vector3.DOWN*.20+lane.ahead(s0)*.012,(q[1] as Color)*.55])
			rows.push_front(foot)
		for r in rows.size()-1:
			# 앞면과 디딤면을 따로 다듬어 모서리가 부풀어 보이지 않게 한다.
			tool.set_smooth_group(1 if nose and r==0 else 0)
			strip.call(rows[r],rows[r+1])
		tool.set_smooth_group(2)
		# 비탈띠보다 솟은 옆면
		for r in range(1 if nose else 0,rows.size()-1):
			var a: Array = rows[r][-1]
			var c: Array = rows[r+1][-1]
			strip.call([a,[(a[0] as Vector3)+Vector3.DOWN*.25,(a[1] as Color)*.62]],[c,[(c[0] as Vector3)+Vector3.DOWN*.25,(c[1] as Color)*.62]])
	mould(tool,"VineFloor",grit_skin(1.4,.45,.25,.9,"worn_cement",.45))
	# 길을 가로지르는 이음매와 갈라진 금
	var crack := SurfaceTool.new()
	crack.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [2.6,6.1,9.7,13.2,16.8,20.6,23.3,27.8,31.4,35.2]:
		var line := []
		for k in 9:
			line.append(lane.spot(s+.02*sin(k*1.9+s),lerpf(split+.02,lane.data.right,k/8.),.001))
		wire(crack,line,.006)
	for q: Array in [[21.6,-.9,23.0,.5],[22.3,.8,23.9,-.4],[24.6,.1,27.2,.7],[11.0,.3,12.6,.6]]:
		var line := []
		for k in 13:
			var t := k/12.
			line.append(lane.spot(lerpf(q[0],q[2],t)+.05*sin(k*2.3),lerpf(q[1],q[3],t)+.06*sin(k*1.7+q[0]),.002))
		wire(crack,line,.005)
	mould(crack,"VineCracks",flat_skin("2a2925"))

func flat_skin(tint: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = 1.
	return mat

func mould(tool: SurfaceTool,title: String,skin: Material) -> void:
	tool.generate_normals()
	tool.index()
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = skin
	add_child(node)

# 오른쪽으로 갈라져 바위 밑을 도는 포장길
func fork_floor_new() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	const ACROSS := 14
	var from: float = lane.data.fork[1]
	var to: float = lane.data.fork[0]
	for i in 31:
		var row := []
		for k in ACROSS+1:
			var u := float(k)/ACROSS
			var p: Vector3
			if i<4:
				p = lane.spot(lerpf(from,to,u),lane.data.right-.04).lerp(lane.fork_spot(0.,u),i/4.)
			else:
				p = lane.fork_spot((i-4)/26.,u)
			p.y += roll(p)*1.2
			var rim := pow(absf(u-.5)*2.,4.)
			var tone := .43*(1.+.18*wide_noise(p,.8)+.10*wide_noise(p,4.))*(1.-.25*rim)
			row.append([p,Color(tone,tone*1.01,tone*.99).lerp(Color(.24,.27,.17),.4*smoothstep(.1,.5,wide_noise(p+Vector3.ONE*12.,1.3)+.3*rim))])
		rows.append(row)
	for i in rows.size()-1:
		for k in ACROSS:
			for q: Array in [rows[i][k],rows[i+1][k],rows[i][k+1],rows[i][k+1],rows[i+1][k],rows[i+1][k+1]]:
				tool.set_color(q[1])
				tool.set_uv(Vector2(q[0].x,q[0].z))
				tool.add_vertex(q[0])
		for k: int in [0,ACROSS]:
			var a: Vector3 = rows[i][k][0]
			var c: Vector3 = rows[i+1][k][0]
			for p: Vector3 in [a,a+Vector3.DOWN*2.6,c,c,a+Vector3.DOWN*2.6,c+Vector3.DOWN*2.6]:
				tool.set_color(Color(.33,.33,.31))
				tool.set_uv(Vector2(p.x+p.z,p.y))
				tool.add_vertex(p)
	mould(tool,"VineFork",grit_skin(1.4,.45,.25,.9,"worn_cement",.45))
	# 두 길이 만나는 이음매와 맨홀
	var line := []
	for k in 12:
		line.append(lane.spot(lerpf(from,to,k/11.),lane.data.right+.02*sin(k*2.),.004))
	var seam := SurfaceTool.new()
	seam.begin(Mesh.PRIMITIVE_TRIANGLES)
	wire(seam,line,.008)
	var ring := []
	for k in 25:
		var a := TAU*k/24.
		ring.append(lane.spot(22.9+.17*cos(a),.42+.17*sin(a),.004))
	wire(seam,ring,.009)
	mould(seam,"VineSeams",flat_skin("35332e"))
	gear.put("lane_lid_twohole",Transform3D(Basis.looking_at(-lane.ahead(22.9)+Vector3.UP*.30),lane.spot(22.0,.55,.004)))

# 새 길의 양 끝과 옛 길 사이에 남는 틈을 시멘트로 때운다. 자리는 VineLane.json의 plates.
# infill은 덩굴 밑에 가려 걷지 않는 바닥이다.
func end_plates() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for rim: Array in lane.data.plates+lane.data.infill:
		var spots := PackedVector3Array()
		var plan := PackedVector2Array()
		for q: Array in rim:
			spots.append(Vector3(q[0],q[2],-q[1]))
			plan.append(Vector2(q[0],-q[1]))
		if Geometry2D.is_polygon_clockwise(plan):
			plan.reverse()
			spots.reverse()
		var ids := Geometry2D.triangulate_polygon(plan)
		for i in range(0,ids.size(),3):
			var a := spots[ids[i]]
			var b := spots[ids[i+1]]
			var c := spots[ids[i+2]]
			if (b-a).cross(c-a).y>0.:
				var swap := b
				b = c
				c = swap
			for p: Vector3 in [a,b,c]:
				var tone := .42*(1.+.16*wide_noise(p,3.))
				tool.set_color(Color(tone,tone*1.005,tone*.985))
				tool.set_uv(Vector2(p.x,p.z))
				tool.add_vertex(p)
	mould(tool,"VinePlates",grit_skin(1.2,.5,.1,.8,"worn_cement",.45))

# --- 턱과 물길 -------------------------------------------------------------------

# 단 왼쪽의 낮은 시멘트 턱. 토막마다 높이가 다르고 이음새가 벌어졌다.
func left_kerb() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge: float = lane.data.left
	var s := 0.
	var n := 0
	while s<lane.length()-.3:
		var long := minf(dice.randf_range(1.5,2.5),lane.length()-s)
		var tall := dice.randf_range(.17,.32) if s<13. else dice.randf_range(.06,.13)
		var lean := dice.randf_range(-.02,.02)
		var parts := maxi(4,ceili(long/.22))
		var rows := []
		for i in parts+1:
			var t := float(i)/parts
			var at := lerpf(s+.008,s+long-.008,t)
			var end := .035*(pow(1.-t,10.)+pow(t,10.))
			var row := []
			for q: Array in [[.02,-.5],[.015,tall-.03],[-.015,tall],[-.115,tall-.004],[-.14,tall-.035],[-.15,-1.1]]:
				var p := lane.spot(at,edge+q[0]+lean,float(q[1]))
				p.y += (lane.rise(at)*.35 if q[1]>0. else 0.)
				p += Vector3.UP*(.016*wide_noise(p,2.6)-end)*(1. if q[1]>0. else 0.)
				var tone := .42*(1.+.25*wide_noise(p,1.8))*(1. if q[1]>0. else .55)
				row.append([p,Color(tone,tone,tone*.96).lerp(Color(.22,.27,.15),.55*smoothstep(.0,.4,wide_noise(p+Vector3.ONE*5.,1.6)))])
			rows.append(row)
		for i in parts:
			for k in 5:
				for v: Array in [rows[i][k],rows[i][k+1],rows[i+1][k],rows[i+1][k],rows[i][k+1],rows[i+1][k+1]]:
					tool.set_color(v[1])
					tool.set_uv(Vector2(v[0].x+v[0].z,v[0].y))
					tool.add_vertex(v[0])
		for i: int in [0,parts]:
			for k in range(1,5):
				for v: Array in ([rows[i][0],rows[i][k+1],rows[i][k]] if i==0 else [rows[i][0],rows[i][k],rows[i][k+1]]):
					tool.set_color((v[1] as Color)*.7)
					tool.set_uv(Vector2(v[0].x+v[0].z,v[0].y))
					tool.add_vertex(v[0])
		s += long
		n += 1
	mould(tool,"VineKerb",grit_skin(1.6,.9,.7,1.,"worn_cement",.95))

func gutters() -> void:
	drain(lane.side(1.125,.2,lane.data.fork[0]-.25,.35,-.15))
	drain(lane.side(1.125,lane.data.fork[1]+.35,lane.length(),.35,-.13))
	# 갈림길 왼쪽 가장자리를 따라 도는 검은 물길
	var path := PackedVector3Array()
	for k in 15:
		var t := k/14.
		var p := lane.fork_spot(t,0.)
		path.append(p+(p-lane.fork_spot(t,1.)).normalized()*Vector3(1,0,1)*.10+Vector3.DOWN*.17)
	drain(path)

# --- 덩굴 비탈 -------------------------------------------------------------------

const VINE_RIGHT := [[1.28,-.10],[1.36,.45],[1.62,1.05],[2.1,1.42],[2.8,1.58],[4.,1.42],[5.8,.90],[8.,.15],[11.4,-1.2]]
const VINE_LEFT := [[1.62,-.05],[1.80,.22],[2.3,.46],[3.2,.62],[4.6,.66],[6.2,.40],[8.4,-.40],[12.,-2.4],[14.,-3.6]]
const VINE_DROP := [[1.70,-.25],[2.0,-.12],[2.7,-.15],[3.8,-.55],[5.2,-1.4],[7.,-2.8],[9.,-4.2],[11.,-5.4]]

static func curve(points: Array,x: float) -> float:
	for i in points.size()-1:
		if x<=points[i+1][0] or i==points.size()-2:
			return lerpf(points[i][1],points[i+1][1],clampf((x-points[i][0])/(points[i+1][0]-points[i][0]),0.,1.))
	return 0.

func vine_level(s: float,d: float) -> float:
	var y: float
	if d>0.:
		y = curve(VINE_RIGHT,d)*(1.-.75*smoothstep(12.8,15.6,s))
	else:
		y = lerpf(curve(VINE_LEFT,-d),curve(VINE_DROP,-d),smoothstep(17.,23.,s))
	if d>0.:
		y += 1.15*smoothstep(2.6,4.6,d)*(1.-smoothstep(8.,11.,d))*smoothstep(9.5,12.,s)*(1.-smoothstep(13.6,15.2,s))
	var clear := smoothstep(1.5,2.6,absf(d))
	var p := lane.spot(s,d)
	y += (.24*wide_noise(p,.42)+.10*wide_noise(p,1.3))*clear
	return maxf(y,lane.ground(s,d)+.12*clear-.2*(1.-clear))

func vine_banks() -> void:
	# [어느 쪽, 시작, 끝, 가까운 가장자리, 먼 가장자리]
	for q: Array in [[1.,0.,15.4,1.28,11.4],[-1.,0.,24.5,1.62,13.],[-1.,24.,39.,1.70,10.]]:
		var hand: float = q[0]
		var from: float = q[1]
		var to: float = q[2]
		var at := func(u: float,v: float) -> Vector3:
			var s := lerpf(from,to,u)
			# 왼쪽으로 굽는 안쪽은 깊이를 줄여 면이 겹치지 않게 한다.
			var deep: float = q[4] if hand>0. or s<9. else lerpf(q[4],7.2,smoothstep(9.,15.,s))
			var d := hand*lerpf(q[3],deep,v*v*.7+v*.3)
			return lane.spot(s,d,vine_level(s,d))
		var across := ceili((to-from)/.35)
		const UP := 30
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in UP+1:
			for i in across+1:
				var p: Vector3 = at.call(float(i)/across,float(j)/UP)
				var tone := .125*(1.+.5*wide_noise(p,1.7))
				tool.set_color(Color(tone*.86,tone*1.25,tone*.55))
				tool.set_uv(Vector2(p.x,p.z))
				tool.add_vertex(p)
		for j in UP:
			for i in across:
				var k := j*(across+1)+i
				for n: int in ([k,k+1,k+across+1,k+1,k+across+2,k+across+1] if hand<0. else [k,k+across+1,k+1,k+1,k+across+1,k+across+2]):
					tool.add_index(n)
		tool.generate_normals()
		var node := MeshInstance3D.new()
		node.name = "VineBank"
		node.mesh = tool.commit()
		node.material_override = grit_skin(1.2,.8,0.,1.2,"granite",.5)
		add_child(node)
		# 가까운 데는 촘촘하게, 먼 데는 큰 포기를 성기게 놓는다.
		var total := int((to-from)*(170. if to<30. else 60.))
		for i in total:
			var u := dice.randf()
			var v := pow(dice.randf(),1.15)
			var p: Vector3 = at.call(u,v)
			var step := .03
			var a: Vector3 = at.call(u,minf(v+step,1.))-p
			var c: Vector3 = at.call(minf(u+step*.5,1.),v)-p
			var out := a.cross(c)
			out = (out if out.y>0. else -out).normalized() if out.length()>1e-5 else Vector3.UP
			var far := smoothstep(.25,.8,v)
			vines.put(p+out*dice.randf_range(.0,.10),out+Vector3(dice.randf_range(-.35,.35),.35,dice.randf_range(-.35,.35)),dice.randf_range(.75,1.15)*lerpf(1.,1.9,far))
		# 물길과 턱 위로 넘어온 덩굴손
		for i in int((to-from)*3.):
			var u := dice.randf()
			var s := lerpf(from,to,u)
			var d := hand*(float(q[3])-dice.randf_range(.0,.16))
			vines.put(lane.spot(s,d,vine_level(s,hand*(float(q[3])+.12))+dice.randf_range(-.05,.10)),lane.right_of(s)*-hand+Vector3.UP*.6,dice.randf_range(.55,.85))
	# 칡꽃. 사진에 보이는 대로 잎 사이에 자주색이 드문드문 섞인다.
	for i in 26:
		var s := dice.randf_range(5.,14.)
		var d := dice.randf_range(1.45,2.3)
		var p := lane.spot(s,d,vine_level(s,d)+.06)
		for k in 9:
			piece(p+Vector3(dice.randf_range(-.012,.012),k*.012,dice.randf_range(-.012,.012)),Vector3.ONE*lerpf(.022,.010,k/8.),"7d3a78" if k%2 else "9a5a95")

# --- 난간과 물건 ------------------------------------------------------------------

func white_rail(path: PackedVector3Array) -> void:
	var points: Array[Vector3] = [path[0]]
	var run := 0.
	for i in range(1,path.size()):
		run += path[i].distance_to(path[i-1])
		if run>1.85 or i==path.size()-1:
			points.append(path[i])
			run = 0.
	PipeRail.rail(gear,points,[3,9,10,16])
	# 붉은 마개
	for i in points.size():
		if i%2==0:
			piece(points[i]+Vector3.UP*.875,Vector3(.062,.03,.062),"8f4a34")

func vine_furniture() -> void:
	cast_lamp(lane.spot(VINE_LAMP.x,VINE_LAMP.y,.10))
	piece(lane.spot(VINE_LAMP.x,VINE_LAMP.y,-.35),Vector3(.52,.86,.52),"s#55554f",Basis.looking_at(lane.ahead(VINE_LAMP.x)))
	# 계단 어귀의 배전함. 아래는 분홍빛이 바랜 흰 칠, 비스듬한 윗면은 잿빛 덮개다. 상표 자리는 비운다.
	var turn := Basis.looking_at(-lane.ahead(VINE_BOX.x))
	var at := lane.spot(VINE_BOX.x,VINE_BOX.y)
	piece(at+Vector3.UP*.05,Vector3(.42,.22,.50),"s#5f5a50",turn)
	piece(at+Vector3.UP*.43,Vector3(.34,.56,.42),"cbbcb8",turn)
	piece(at+Vector3.UP*.735,Vector3(.36,.06,.44),"8d9892",turn)
	piece(at+Vector3.UP*.80,Vector3(.36,.05,.46),"9aa59d",turn*Basis(Vector3.RIGHT,.38))
	piece(at+turn*Vector3(0,.36,.212),Vector3(.12,.11,.006),"4c4a50",turn)
	piece(at+turn*Vector3(.11,.52,.212),Vector3(.02,.05,.008),"5a5852",turn)
	# 아래 굽이의 전봇대와 위쪽 난간 밖 전봇대를 전선이 잇는다.
	var low := lane.spot(.6,-2.6,-.8)
	var high := lane.spot(33.,-3.2,-1.4)
	var poles := []
	for q: Array in [[low,.35],[high,.9]]:
		var pose := Transform3D(Basis(Vector3.UP,q[1]),q[0])
		gear.put("pole",pose)
		poles.append(pose)
	gear.link(poles[0],poles[1])

# --- 나무 -----------------------------------------------------------------------

## 가지 끝마다 넓은 잎을 성기게 단다.
func leafy_limb(points: Array,r: float,bark: String,count: int,spread: float,tints: Array,small: float,big: float) -> void:
	gear.pipe(points,r,bark,false)
	for i in count:
		var t := sqrt(dice.randf_range(.10,1.04))
		var p := along_line(points,minf(t,1.))
		p += Vector3(dice.randf_range(-1.,1.),dice.randf_range(-.75,.45),dice.randf_range(-1.,1.))*spread*lerpf(.45,1.,t)
		sprig(p,Vector3(dice.randf_range(-.6,.6),.8,dice.randf_range(-.6,.6)),dice.randf()*TAU,dice.randf_range(small,big),tints[dice.randi()%tints.size()])

func thin_trees() -> void:
	# 단 가장자리에 선 가는 나무. 잎이 듬성듬성하다.
	for q: Array in [[THIN_TREE,.034,3.5,42,.34],[STEP_TREE,.060,4.6,120,.55]]:
		var at: Vector2 = q[0]
		var foot := lane.spot(at.x,at.y,lane.rise(at.x))
		var tall: float = q[2]
		var trunk := [foot+Vector3.DOWN*.1]
		for k in range(1,6):
			trunk.append(foot+Vector3(.05*sin(k*1.7),tall*k/5.,.05*cos(k*2.3)))
		bark_limb(trunk,float(q[1])*1.15,float(q[1])*.45)
		for k in 9:
			var from := along_line(trunk,.45+.06*k)
			var a := k*2.4
			var long := tall*(.36-.02*k)
			var tip := from+Vector3(cos(a)*long,long*.55,sin(a)*long)
			leafy_limb([from,from.lerp(tip,.5)+Vector3.UP*.12,tip],float(q[1])*.32,"62574a",q[3],q[4],CHERRY,.32,.62)
		# 밑동을 두른 흙과 잔풀
		bulk_rock(foot+Vector3.DOWN*.05,Vector3(.24,.07,.24),8440+int(at.x),Color(.21,.17,.12),22)
		for k in 26:
			var a := k*2.4
			sprig(foot+Vector3(cos(a),.12,sin(a))*.21*sqrt(k/26.),Vector3(cos(a),1.5,sin(a)),dice.randf()*TAU,dice.randf_range(.12,.26),FERN[k%5])

# 갈림길 모서리의 큰 벚나무. 굵은 가지가 길 위로 낮게 뻗어 나온다.
func great_tree() -> void:
	const BARK := "4f463c"
	var s := 25.7
	var foot := between(.20,.42)+Vector3.DOWN*.12
	var right := lane.right_of(s)
	var way := lane.ahead(s)
	var up := Vector3.UP
	var trunk := [foot,foot+up*.7+right*.05,foot+up*1.4+right*.16-way*.05,foot+up*2.1+right*.20-way*.12]
	bark_limb(trunk,.185,.125)
	bark_limb([foot+Vector3.DOWN*.05,foot+up*.18,foot+up*.5+right*.03],.27,.17)
	# 밑동에서 갈라진 가는 줄기 둘
	bark_limb([foot+up*.12-right*.05,foot+up*.75-right*.34,foot+up*1.6-right*.45-way*.1,foot+up*2.7-right*1.0-way*.3,foot+up*3.9-right*1.7-way*.5],.062,.030)
	bark_limb([foot+up*.18,foot+up*1.1-right*.16+way*.1,foot+up*2.2-right*.12+way*.2,foot+up*3.4+way*.5],.052,.026)
	var crotch: Vector3 = trunk[3]
	# [굵기, 마디들(오른쪽, 위, 앞)]
	var limbs := [
		[.085,[Vector3(.7,.25,-.5),Vector3(1.9,.42,-1.3),Vector3(3.2,.85,-2.0),Vector3(4.6,1.1,-2.5)]],
		[.092,[Vector3(-.3,.5,-.5),Vector3(-1.1,.95,-1.5),Vector3(-2.2,1.25,-2.6),Vector3(-3.5,1.5,-3.3)]],
		[.080,[Vector3(.0,.8,.3),Vector3(-.4,1.9,.9),Vector3(-1.0,2.9,1.6),Vector3(-1.8,3.6,2.3)]],
		[.070,[Vector3(.4,.8,.2),Vector3(1.1,1.8,.7),Vector3(2.0,2.7,1.0),Vector3(3.0,3.3,1.2)]],
		[.066,[Vector3(.1,.9,-.4),Vector3(.3,2.0,-1.2),Vector3(.4,2.9,-2.2),Vector3(.3,3.5,-3.3)]],
		[.058,[Vector3(-.4,.7,.1),Vector3(-1.5,1.5,.2),Vector3(-2.7,2.0,.1),Vector3(-3.9,2.2,-.3)]]]
	for limb: Array in limbs:
		var line := [crotch+Vector3.DOWN*.05]
		for q: Vector3 in limb[1]:
			line.append(crotch+right*q.x+up*q.y+way*q.z)
		bark_limb(line,limb[0],float(limb[0])*.35)
		for k in 12:
			var t := .28+.72*k/11.
			var from := along_line(line,t)
			var a := k*2.4+float(limb[0])*90.
			var long := lerpf(1.5,.9,t)
			var tip := from+Vector3(cos(a)*long,dice.randf_range(-.25,.55),sin(a)*long)
			leafy_limb([from,from.lerp(tip,.5)+up*.14,tip+Vector3.DOWN*.12],.012,BARK,190,.55,CHERRY,.55,1.05)
	# 줄기에 두른 노란 표찰. 글은 없다.
	piece(trunk[2]+Vector3.UP*.16-way*.19,Vector3(.20,.10,.006),"d8c22e",Basis.looking_at(way))
	for y: float in [.13,.19]:
		gear.pipe([trunk[2]+Vector3.UP*y-way*.16-right*.12,trunk[2]+Vector3.UP*y-way*.16+right*.12],.003,"3a372f",false)

# --- 갈림길의 둔덕과 바위 -------------------------------------------------------------

## 두 길 사이 둔덕의 한 점. w는 갈림길에서 위로 간 비율, v는 능선길 0에서 갈림길 1까지
func between(w: float,v: float) -> Vector3:
	var from: float = lane.data.fork[1]+.05
	var a := lane.spot(lerpf(from,from+5.6,w),1.27)
	var c := lane.fork_spot(w,0.)
	c += ((c-lane.fork_spot(w,1.))*Vector3(1,0,1)).normalized()*.21
	var wide := Vector2(a.x-c.x,a.z-c.z).length()
	var e := minf(v,1.-v)*wide
	return a.lerp(c,v)+Vector3.UP*(hump(e,a.lerp(c,v))+1.35*smoothstep(.40,.95,w)*smoothstep(.35,1.3,e))

func hump(e: float,p: Vector3) -> float:
	return -.05+.36*smoothstep(0.,.75,e)+.75*maxf(0.,e-.5)+.06*wide_noise(p,1.3)*smoothstep(.1,.5,e)

func mound_level(s: float,d: float) -> float:
	var e := d-1.27
	return maxf(hump(e,lane.spot(s,d)),lane.ground(s,d)+.10 if d>2.1 else -INF)

func fork_mound() -> void:
	var from: float = lane.data.fork[1]+.05
	var long := lane.length()-from
	for part: Array in [["VineMound",44,20,between],["VineMoundUp",56,20,func(w: float,v: float) -> Vector3:
			var s := lerpf(from+5.5,lane.length(),w)
			var d := 1.27+5.6*v*v
			return lane.spot(s,d,mound_level(s,d))]]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var across: int = part[1]
		var deep: int = part[2]
		for i in across+1:
			for j in deep+1:
				var p: Vector3 = (part[3] as Callable).call(float(i)/across,float(j)/deep)
				tool.set_color(Color(.23,.20,.12).lerp(Color(.23,.29,.13),clampf(.5+.9*wide_noise(p+Vector3.ONE*4.,.9),0.,1.))*(1.+.4*wide_noise(p,1.8)))
				tool.set_uv(Vector2(p.x,p.z))
				tool.add_vertex(p)
		for i in across:
			for j in deep:
				var k := i*(deep+1)+j
				for n: int in [k,k+deep+1,k+1,k+1,k+deep+1,k+deep+2]:
					tool.add_index(n)
		mould_plain(tool,part[0],grit_skin(1.2,1.1,0.,1.1,"mud_rocks",.7))
	# 잔풀은 길에 가까운 쪽일수록 촘촘하고, 나무 밑에는 낙엽이 섞인다.
	for i in 2600:
		var w := pow(dice.randf(),1.2)
		var v := dice.randf()
		if absf(v-.5)<.22 and i%3:
			continue
		sprig(between(w,v)+Vector3.UP*.05,Vector3(dice.randf_range(-.4,.4),1.1,dice.randf_range(-.4,.4)),dice.randf()*TAU,dice.randf_range(.30,.60),LAWN[i%LAWN.size()] if i%5 else VINE_LITTER[i%5])
	for i in 1100:
		var s := from+5.4+(long-5.4)*dice.randf()
		var d := 1.30+2.4*pow(dice.randf(),1.3)
		sprig(lane.spot(s,d,mound_level(s,d)+.05),Vector3(dice.randf_range(-.4,.4),1.1,dice.randf_range(-.4,.4)),dice.randf()*TAU,dice.randf_range(.30,.60),LAWN[i%LAWN.size()] if i%4 else VINE_LITTER[i%5])
	# 길가에 드러난 큰 바위와 그 밑의 잔돌
	var base := lane.fork_spot(.50,0.)
	var out := ((base-lane.fork_spot(.50,1.))*Vector3(1,0,1)).normalized()
	var way := out.cross(Vector3.UP)
	if way.dot(lane.fork_spot(.6,0.)-base)<0.:
		way = -way
	var turn := Basis(way,Vector3.UP,way.cross(Vector3.UP))
	slab_rock(base+out*.98+Vector3.UP*.92,Vector3(.72,1.28,.42),turn*Basis(Vector3.RIGHT,-.10*signf(turn.z.dot(out))),8465)
	slab_rock(base+out*1.08+way*1.32+Vector3.UP*.66,Vector3(.54,.86,.40),turn*Basis(Vector3.BACK,.16),8466)
	for i in 13:
		var p := lane.fork_spot(.44+.045*i,0.)
		bulk_rock(p+out*(.42+.12*sin(i*2.1))+Vector3.UP*.10,Vector3(.17+.05*sin(i*3.),.13,.15),8470+i,Color(.50,.49,.44),18)
	# 바위 앞의 짧은 말뚝
	var stake := lane.fork_spot(.40,0.)+out*.36
	piece(stake+Vector3.UP*.20,Vector3(.075,.52,.075),"s#8f8a7c",Basis(Vector3.BACK,.06))
	# 바위 위로 늘어진 풀과 떨기
	for i in 40:
		var p := base+way*dice.randf_range(-1.2,2.6)+out*dice.randf_range(1.5,2.9)+Vector3.UP*dice.randf_range(1.7,2.6)
		leaf_mass(p,Vector3(.46,.34,.46),30,THICKET if i%3 else HEDGE,.45,.95)
	for i in 70:
		var s := lerpf(from+4.2,lane.length(),fposmod(i*.618,1.))
		var d := dice.randf_range(3.4,6.8)
		leaf_mass(lane.spot(s,d,mound_level(s,d)+.35),Vector3(.62,.5,.62),36,THICKET if i%3 else WOODS,.55,1.15)
	for i in 34:
		var p := between(dice.randf_range(.55,1.),dice.randf_range(.3,.62))
		leaf_mass(p+Vector3.UP*.30,Vector3(.5,.42,.5),30,THICKET if i%3 else WOODS,.5,1.0)

# 결 없이 매끈하게 선 큰 화강암. 모서리만 닳았고 세로로 금이 갔다.
func slab_rock(center: Vector3,size: Vector3,turn: Basis,seed_index: int) -> void:
	var wave := FastNoiseLite.new()
	wave.seed = seed_index
	wave.frequency = 1.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const FINE := 72
	const ROWS := 44
	for i in FINE+1:
		for j in ROWS+1:
			var a := TAU*(i%FINE)/FINE
			var b := PI*j/ROWS
			var way := Vector3(sin(b)*cos(a),cos(b),sin(b)*sin(a))
			var q := way/pow(pow(absf(way.x),4.5)+pow(absf(way.y),4.5)+pow(absf(way.z),4.5),1./4.5)
			# 위로 갈수록 좁고 어깨가 한쪽으로 기운다.
			q.x *= 1.-.20*maxf(0.,q.y)+.10*wave.get_noise_2d(q.y*1.3,4.)
			q.y += .16*q.x*maxf(0.,q.y)
			var p := q*size
			var split := absf(p.x-.22*size.x-.05*sin(p.y*3.1)-.05*wave.get_noise_2d(p.y*3.,9.))
			var groove := 1.-smoothstep(0.,.045,split)
			p += way*(.10*wave.get_noise_3dv(q*1.5)+.030*wave.get_noise_3dv(p*3.2)+.009*wave.get_noise_3dv(p*11.)-.055*groove)
			var run := clampf(.35+.9*wave.get_noise_2d(p.x*5.+p.z*5.,p.y*.5),0.,1.)
			var tone := lerpf(.50,.33,run)*(1.-.55*groove)
			var hue := Color(tone*1.02,tone,tone*.92)
			hue = hue.lerp(Color(.24,.28,.16),.6*smoothstep(.05,.45,wave.get_noise_3dv(p*1.7+Vector3.ONE*8.)+.25*maxf(0.,-q.y)))
			tool.set_color(hue)
			tool.set_uv(Vector2(a,p.y))
			tool.add_vertex(center+turn*p)
	for i in FINE:
		for j in ROWS:
			var k := i*(ROWS+1)+j
			for n: int in [k,k+ROWS+1,k+ROWS+2,k,k+ROWS+2,k+1]:
				tool.add_index(n)
	mould_plain(tool,"VineRock",grit_skin(.9,.6,.5,1.1,"granite",.7))

# 껍질이 튼 나무줄기. 끝으로 갈수록 가늘고, 벚나무처럼 가로로 짧은 주름이 돈다.
## rings는 껍질을 가로지르는 마디의 세기, light는 껍질 밝기. 매끈한 나무는 마디를 줄인다.
func bark_limb(points: Array,from: float,to: float,rings := 1.,light := .235) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var long := 0.
	for i in range(1,points.size()):
		long += (points[i-1] as Vector3).distance_to(points[i])
	var rows := maxi(8,int(long/.045))
	const ROUND := 18
	var x := Vector3.ZERO
	for i in rows+1:
		var t := float(i)/rows
		var p := along_line(points,t)
		var way := (along_line(points,minf(1.,t+.02))-along_line(points,maxf(0.,t-.02))).normalized()
		if i==0:
			x = way.cross(Vector3(.3,.2,.93)).normalized()
		x = (x-way*x.dot(way)).normalized()
		var y := way.cross(x)
		var ring := .5+.5*sin(t*long*58.+2.5*bump.get_noise_1d(t*long*3.))
		for k in ROUND+1:
			var a := TAU*(k%ROUND)/ROUND
			var out := x*cos(a)+y*sin(a)
			var r := lerpf(from,to,t)
			r *= 1.+.10*wide_noise(p+out*r,5.)+.05*wide_noise(p+out*r,16.)+.025*ring*rings
			var q := p+out*r
			var tone := light*(1.+.45*wide_noise(q,7.))*lerpf(.945,.82+.25*ring,rings)
			tool.set_color(Color(tone*1.06,tone*.98,tone*.86).lerp(Color(.24,.28,.17),.55*smoothstep(.12,.5,wide_noise(q+Vector3.ONE*3.,2.6))))
			tool.set_uv(Vector2(a,t*long))
			tool.add_vertex(q)
	for i in rows:
		for k in ROUND:
			var n := i*(ROUND+1)+k
			for v: int in [n,n+1,n+ROUND+1,n+1,n+ROUND+2,n+ROUND+1]:
				tool.add_index(v)
	mould_plain(tool,"VineBark",grit_skin(.5,.7,0.,.6,"granite",.5))

func mould_plain(tool: SurfaceTool,title: String,skin: Material) -> void:
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = skin
	add_child(node)

# --- 흰 단층집 앞 -----------------------------------------------------------------

func house_front() -> void:
	var gate: Array = lane.data.gate
	var last: float = lane.data.fork[0]
	# 길가의 낮은 시멘트 담과 그 뒤의 산울타리
	var line := []
	for k in 9:
		line.append(lane.spot(lerpf(gate[1]+.05,last-.1,k/8.),1.42,.12+.05*sin(k*1.3)))
	for k in 6:
		line.append(lane.fork_spot(k/5.*.62,1.)+((lane.fork_spot(k/5.*.62,1.)-lane.fork_spot(k/5.*.62,0.))*Vector3(1,0,1)).normalized()*.10+Vector3.UP*.10)
	sweep_wall(line,.13)
	var run := 0.
	for i in line.size()-1:
		run += (line[i] as Vector3).distance_to(line[i+1])
	var count := int(run/.24)
	for i in count:
		var p := along_line(line,(i+.5)/count)
		var q := along_line(line,minf(1.,(i+.5)/count+.02))-along_line(line,maxf(0.,(i+.5)/count-.02))
		var out := Vector3(-q.z,0,q.x).normalized()
		if out.dot(lane.right_of(20.))<0.:
			out = -out
		piece(p+out*.40+Vector3.UP*.55,Vector3(.20,1.05,.12),"11180d",Basis.looking_at(out))
		for k in 5:
			leaf_mass(p+out*(.34+.10*sin(i*1.9))+Vector3.UP*(.12+.31*k),Vector3(.27,.24,.30),30,HEDGE if (i+k)%4 else THICKET,.42,.80)
	# 처마 끝이 길에 닿는 집 모서리는 더 높이 자란 가지가 덮는다.
	for i in 16:
		leaf_mass(Vector3(85.98+.30*sin(i*2.4),75.05+.07*i,-199.15+.34*cos(i*1.7)),Vector3(.34,.26,.34),30,HEDGE,.42,.80)
	# 산울타리 발치의 풀
	for i in 150:
		var p := along_line(line,dice.randf())
		sprig(p+Vector3(dice.randf_range(-.12,.12),.04,dice.randf_range(-.12,.12)),Vector3(dice.randf_range(-.4,.4),1.2,dice.randf_range(-.4,.4)),dice.randf()*TAU,dice.randf_range(.16,.34),LAWN[i%LAWN.size()])
	# 붉은 널문과 두 기둥
	var a := lane.spot(gate[0],1.46,.02)
	var c := lane.spot(gate[1],1.46,.02)
	var level_y := maxf(a.y,c.y)
	a.y = level_y
	c.y = level_y
	var way := a.direction_to(c)
	var out := -lane.right_of((gate[0]+gate[1])*.5)
	var pose := Basis(way,Vector3.UP,way.cross(Vector3.UP))
	piece(a.lerp(c,.5)+Vector3.DOWN*.22,Vector3(a.distance_to(c)+.5,.46,.52),"s#8f8c82",pose)
	for q: Vector3 in [a,c]:
		piece(q+Vector3.UP*.52,Vector3(.24,1.10,.22),"s#a39f93",pose)
		piece(q+Vector3.UP*1.09,Vector3(.29,.06,.27),"s#8c897f",pose)
	var wide := a.distance_to(c)-.26
	for k in 11:
		var p := a.lerp(c,.5)+way*wide*((k+.5)/11.-.5)
		piece(p+Vector3.UP*.50,Vector3(wide/11.-.006,.82,.030),["6e2f26","7a372c","672a22"][k%3],pose)
	for y: float in [.16,.84]:
		piece(a.lerp(c,.5)+Vector3.UP*y-out*.03,Vector3(wide,.07,.035),"5c261f",pose)
	piece(a.lerp(c,.5)+Vector3.UP*.925,Vector3(wide+.02,.035,.06),"5c261f",pose)
	piece(c+Vector3.UP*.82+out*.13,Vector3(.14,.20,.05),"2b2c2d",pose)
	# 문에서 아래로 이어지는 낮은 담과 누렇게 물든 떨기
	var low := []
	for k in 6:
		low.append(lane.spot(lerpf(gate[0]-.12,13.6,k/5.),1.44,.42-.05*k))
	sweep_wall(low,.14)
	for i in 52:
		var s := dice.randf_range(12.4,gate[0]-.5)
		var d := dice.randf_range(1.75,3.0)
		leaf_mass(lane.spot(s,d,.30+dice.randf_range(.1,.85)),Vector3(.38,.32,.38),24,GOLD if i%4 else HEDGE,.35,.75)

# 윗면이 둥글게 닳은 시멘트 담. line의 높이가 윗면이고 밑은 땅속까지 내려간다.
func sweep_wall(line: Array,wide: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var long := 0.
	for i in line.size()-1:
		long += (line[i] as Vector3).distance_to(line[i+1])
	var rows := int(long/.12)
	const SHAPE := [[-1.,-1.3],[-1.,-.03],[-.82,0.],[.82,.004],[1.,-.03],[1.,-2.6]]
	for i in rows+1:
		var t := float(i)/rows
		var p := along_line(line,t)
		var way := along_line(line,minf(1.,t+.02))-along_line(line,maxf(0.,t-.02))
		var out := Vector3(-way.z,0,way.x).normalized()
		for q: Array in SHAPE:
			var at := p+out*wide*.5*float(q[0])+Vector3.UP*float(q[1])
			at += (out*signf(q[0])+Vector3.UP)*.012*wide_noise(at,2.8)
			var tone := .37*(1.+.30*wide_noise(at,1.5))*(1. if q[1]>-.5 else .5)
			tool.set_color(Color(tone,tone,tone*.96).lerp(Color(.21,.26,.14),.6*smoothstep(-.05,.35,wide_noise(at+Vector3.ONE*6.,1.5))))
			tool.set_uv(Vector2(t*long,q[1]))
			tool.add_vertex(at)
	for i in rows:
		for k in 5:
			var n := i*6+k
			for v: int in [n,n+1,n+6,n+1,n+7,n+6]:
				tool.add_index(v)
	mould_plain(tool,"VineWall",grit_skin(1.6,.9,.7,1.,"worn_cement",.7))

# --- 뒤쪽 숲 ---------------------------------------------------------------------

func dark_wood() -> void:
	# 왼쪽 비탈 아래의 짙은 숲. 높은 데만 보이므로 줄기는 가늘게, 잎은 위에 몰아 단다.
	for i in 58:
		var s := 1.+38.*fposmod(i*.618,1.)
		var near := 7.2 if s<22. else 3.6
		var d := -(near+5.*fposmod(i*.381,1.))
		if s>9. and s<24.:
			d = maxf(d,-8.6)
		var y := maxf(lane.ground(s,d),vine_level(s,d)) if s<24. else lane.ground(s,d)
		var foot := lane.spot(s,d,y-.2)
		var tall := dice.randf_range(3.2,5.6)+(1.2-lane.ground(s,d)*.8 if s>22. else 0.)
		var crown := foot+Vector3.UP*tall+lane.right_of(s)*dice.randf_range(-.4,.6)
		span(foot,crown,.13,.13,"39322a")
		for k in 6:
			var a := k*2.4+i
			var tip := crown+Vector3(1.25*cos(a),.75-.45*k,1.25*sin(a))
			span(crown+Vector3.DOWN*tall*.4,tip,.045,.045,"453b30")
			leaf_mass(tip,Vector3(1.15,.80,1.15),44,THICKET if (k+i)%3 else WOODS,.95,1.8)
	# 위쪽 계단은 양쪽 나무가 머리 위로 맞닿아 그늘진다.
	for i in 13:
		var s := lerpf(30.5,38.8,fposmod(i*.618,1.))
		var d := dice.randf_range(3.6,6.8)
		var foot := lane.spot(s,d,mound_level(s,d)-.15)
		var crown := foot+Vector3.UP*dice.randf_range(2.8,4.2)-lane.right_of(s)*dice.randf_range(.6,1.8)
		bark_limb([foot,foot.lerp(crown,.5)+lane.right_of(s)*.12,crown],.085,.04)
		for k in 7:
			var a := k*2.4+i
			var tip := crown+Vector3(1.5*cos(a),.6-.25*k,1.5*sin(a))
			gear.pipe([crown+Vector3.DOWN*.6,crown.lerp(tip,.5)+Vector3.UP*.15,tip],.018,"4f463c",false)
			leaf_mass(tip,Vector3(1.05,.55,1.05),46,CHERRY if (k+i)%3 else WOODS,.7,1.3)
	# 난간 밖을 채운 낮은 떨기
	for i in 60:
		var s := lerpf(20.,38.6,fposmod(i*.618,1.))
		var d := -dice.randf_range(2.3,4.4)
		leaf_mass(lane.spot(s,d,vine_level(s,d)+.25),Vector3(.6,.42,.6),30,THICKET if i%2 else HEDGE,.6,1.2)

func fallen_leaves() -> void:
	for i in 620:
		var s := lane.length()*dice.randf()
		var near := dice.randf()
		var d: float = lane.data.left+.05+.75*near*near if i%4 else lane.data.right-.04-.4*near*near
		var y := lane.rise(s) if d<lane.data.split else 0.
		sprig(lane.spot(s,d,y+.020),Vector3(dice.randf_range(-.2,.2),1.,dice.randf_range(-.2,.2)),dice.randf()*TAU,dice.randf_range(.10,.22),VINE_LITTER[i%5])
