extends RefCounted
## 줄눈이 깊은 자연석 석축과 얼룩진 콘크리트 담. N172·N180·N129 사진에서 읽었다.
## 네모에 가까운 돌을 비스듬히 맞물려 쌓는다. 틈은 좁고 앞면은 거의 평평하다.
## 같은 자리에는 늘 같은 돌이 나온다.
const WARM := ["7f7c77","8c8982","72706c","959088","827972","686764","88827b","7b7974"]
# 분홍빛 도는 갈색, 잿빛, 드문 흰 화강암이 섞인 낡은 석축
const OLD := ["6f6a66","5f5e5d","776c67","686461","85807b","555453","6f6764","7c7571","5c5b5a"]
# 볕이 덜 들어 갈색으로 묵은 체육관 쪽 석축(N129 h045)
const RUST := ["5f5851","575049","675f57","4f4943","625a52","5a534c","4a4540","6b635b"]
const GREY := ["85857f","95948c","74746f","a09c90","8b867a","6b6c69","9a9284","7f7d75"]
static var skins := {}

# 결은 사진 재질 하나를 쓰고 색은 돌마다 다르게 곱한다.
static func skin(village: Node3D,key: String,gain: float,metres: float,bump: float) -> StandardMaterial3D:
	var name := "%s %.2f %.2f"%[key,gain,metres]
	if skins.has(name) and is_instance_valid(skins[name]):
		return skins[name]
	var mat := StandardMaterial3D.new()
	var picture: Texture2D = village.surface_texture(key)
	if picture:
		mat.albedo_texture = picture
		var relief: Image = picture.get_image()
		relief = relief.duplicate()
		if relief.is_compressed():
			relief.decompress()
		relief.clear_mipmaps()
		relief.resize(512,512)
		relief.convert(Image.FORMAT_RGBA8)
		relief.bump_map_to_normal_map(bump)
		relief.generate_mipmaps(true)
		mat.normal_enabled = true
		mat.normal_texture = ImageTexture.create_from_image(relief)
	# Rock020 은 누런 돌이라 푸른 쪽을 더해 회색에 분홍빛이 조금 도는 화강암으로 맞춘다.
	mat.albedo_color = Color(gain*.82,gain*.83,gain*.92) if key=="Rock020" else Color(gain,gain,gain)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE/metres
	mat.roughness = .95
	mat.metallic_specular = .2
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	skins[name] = mat
	return mat

# form은 aged>0 일 때만 본다. laid: 막돌 대신 줄지어 맞물린 네모돌로 쌓고 값은 줄의 기울기(도)다. plain: 밝은 화강암을 섞지 않는다. fade·from: 앞쪽 돌빛을 from에서 tones로 바꿔 간다.
# feet와 tops는 같은 수의 점이다. 앞면은 진행 방향의 side 쪽(1이면 오른쪽)을 본다.
static func wall(parent: Node3D,village: Node3D,feet: Array,tops: Array,side: float,size:=.42,tones: Array=WARM,label:="StoneFace",seed_value:=172,dome:=0.,aged:=0.,form:={}) -> void:
	var run := [0.]
	for i in range(1,feet.size()):
		run.append(run[-1]+Vector2(feet[i].x-feet[i-1].x,feet[i].z-feet[i-1].z).length())
	var region := PackedVector2Array()
	for i in feet.size():
		region.append(Vector2(run[i],feet[i].y-.18))
	for i in range(feet.size()-1,-1,-1):
		region.append(Vector2(run[i],tops[i].y))
	var spot := func(p: Vector2,push: float) -> Vector3:
		var i := 1
		while i<run.size()-1 and p.x>run[i]:
			i += 1
		var t := clampf((p.x-run[i-1])/(run[i]-run[i-1]),0.,1.)
		var low: Vector3 = feet[i-1].lerp(feet[i],t)
		var high: Vector3 = tops[i-1].lerp(tops[i],t)
		var k := (p.y-low.y)/maxf(high.y-low.y,.05)
		var at := low.lerp(high,k)
		# 꺾이는 자리에서는 두 면의 방향을 섞어 돌이 벌어지지 않게 한다.
		var out := normal_at(feet,i,side)
		if t<.5 and i>1:
			out = out.lerp(normal_at(feet,i-1,side),.5-t).normalized()
		elif t>.5 and i<run.size()-1:
			out = out.lerp(normal_at(feet,i+1,side),t-.5).normalized()
		return Vector3(at.x,p.y,at.z)+out*push
	var lay_stones := func() -> ArrayMesh:
		var stones := SurfaceTool.new()
		stones.begin(Mesh.PRIMITIVE_TRIANGLES)
		# 깬 돌의 각이 살도록 면마다 법선을 따로 둔다.
		# 낡은 막돌은 닳아 둥글다.
		stones.set_smooth_group(0 if aged>0. else -1)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var low_y := INF
		var high_y := -INF
		for p: Vector2 in region:
			low_y = minf(low_y,p.y)
			high_y = maxf(high_y,p.y)
		if aged>0.:
			var parts := []
			if form.has("laid"):
				laid(stones,region,Vector2(low_y,high_y),run[-1],spot,side,size,tones,rng,seed_value,dome,form.laid,parts)
			else:
				parts = cobbles(region,size,rng)
			for part: PackedVector2Array in parts:
				var mine := tones
				if form.has("fade"):
					# 시작 쪽은 form.from의 빛깔, fade(m)를 지나면 tones의 빛깔이다. 사이에서는 섞인다.
					if rng.randf()>smoothstep(form.fade*.4,form.fade,part[0].x):
						mine = form.from
				old_stone(stones,part,spot,side,size,mine,rng,feet,tops,run,not form.has("plain"),form.get("swell",1.),
					# crag: [세기, 끝나는 자리(m)]. 떼어 낸 채로 쌓은 거친 앞면이 거기까지 옅어진다.
					form.crag[0]*(1.-smoothstep(form.crag[1]-3.,form.crag[1],part[0].x)) if form.has("crag") else 0.)
		else:
			laid(stones,region,Vector2(low_y,high_y),run[-1],spot,side,size,tones,rng,seed_value,dome)
		stones.generate_normals()
		stones.generate_tangents()
		return stones.commit()
	var node := MeshInstance3D.new()
	node.name = label
	# 똑같은 벽을 저장해 둔 것이 있으면 쌓지 않고 그것을 쓴다.
	node.mesh = HareVault.mesh([load("res://world/districts/east/StoneFace.gd")],[feet,tops,side,size,tones,seed_value,dome,aged,form],lay_stones)
	node.material_override = old_skin(village,aged if aged>0. else .6)
	node.visibility_range_end = 160.
	# 돌 하나하나 대신 뒤판이 그림자를 드리운다. 돌이 많아 그림자까지 그리면 학교 옆길이 느려진다.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	# 줄눈 속의 어두운 흙
	var back := SurfaceTool.new()
	back.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 배가 나온 돌은 틈을 흙으로 얕게 메워 멀리서 검은 그물처럼 보이지 않게 한다.
	# form.mortar: 틈을 돌 앞면 가까이까지 메운 시멘트의 빛깔
	back.set_color(Color(form.get("mortar","2a261f") if aged>0. else ("564d40" if dome>0. else "2f2b24")))
	var sunk := -.036 if dome>0. else -.055
	if form.has("mortar"):
		sunk = -.007
	for i in range(1,run.size()):
		var q := [spot.call(Vector2(run[i-1],feet[i-1].y-.3),sunk),spot.call(Vector2(run[i-1],tops[i-1].y),sunk),
			spot.call(Vector2(run[i],tops[i].y),sunk),spot.call(Vector2(run[i],feet[i].y-.3),sunk)]
		var out := normal_at(feet,i,side)
		back.set_normal(out)
		for k: int in ([0,1,2,0,2,3] if (q[1]-q[0]).cross(q[2]-q[0]).dot(out)<0. else [0,2,1,0,3,2]):
			back.add_vertex(q[k])
	var fill := MeshInstance3D.new()
	fill.name = label+"Back"
	fill.mesh = back.commit()
	var dark := StandardMaterial3D.new()
	dark.vertex_color_use_as_albedo = true
	dark.vertex_color_is_srgb = true
	dark.roughness = 1.
	fill.material_override = dark
	fill.visibility_range_end = 160.
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	parent.add_child(fill)

# 네모난 돌을 벽돌처럼 반 칸씩 어긋나게 놓은 뒤 통째로 기울이고, 만나는 점을 함께 흔들어 틈 없이 맞물린다.
static func laid(stones: SurfaceTool,region: PackedVector2Array,span_y: Vector2,wide: float,spot: Callable,side: float,size: float,tones: Array,rng: RandomNumberGenerator,seed_value: int,dome: float,slope:=-39.,into=null) -> void:
	var low_y := span_y.x
	var high_y := span_y.y
	var turn := deg_to_rad(slope)
	var middle := Vector2(wide*.5,(low_y+high_y)*.5)
	var reach := Vector2(wide,high_y-low_y).length()*.5+size*2.
	var drift := FastNoiseLite.new()
	drift.seed = seed_value
	drift.frequency = .9/size
	var place := func(p: Vector2) -> Vector2:
		var q := p+Vector2(drift.get_noise_2d(p.x,p.y),drift.get_noise_2d(p.x+91.7,p.y-37.3))*size*.42
		return middle+q.rotated(turn)
	var lines := [-reach]
	var joints := []
	while (lines[-1] as float)<reach:
		var row := []
		var x := -reach-size*rng.randf_range(.0,1.2)
		while x<reach+size:
			row.append(x)
			x += size*rng.randf_range(.82,1.52)
		joints.append(row)
		lines.append((lines[-1] as float)+size*rng.randf_range(.72,1.08))
	for j in range(1,joints.size()-1):
		for i in range(1,(joints[j] as Array).size()):
			var x0: float = joints[j][i-1]
			var x1: float = joints[j][i]
			var cell := PackedVector2Array([place.call(Vector2(x0,lines[j]))])
			for x: float in joints[j-1]:
				if x>x0 and x<x1:
					cell.append(place.call(Vector2(x,lines[j])))
			cell.append(place.call(Vector2(x1,lines[j])))
			cell.append(place.call(Vector2(x1,lines[j+1])))
			var above: Array = joints[j+1]
			for k in range(above.size()-1,-1,-1):
				if above[k]>x0 and above[k]<x1:
					cell.append(place.call(Vector2(above[k],lines[j+1])))
			cell.append(place.call(Vector2(x0,lines[j+1])))
			for part: PackedVector2Array in Geometry2D.intersect_polygons(cell,region):
				if into!=null:
					into.append(part)
				else:
					stone(stones,part,spot,side,size,tones,rng,dome)

# 크기가 제각각인 막돌의 자리. 아래에는 큰 돌, 위에는 잔돌이 온다(N154·N136).
# 씨앗 점을 서로 겹치지 않게 뿌리고 이웃과의 가운데 선으로 자른다. 비스듬한 방향으로 조금 길쭉하다.
static func cobbles(region: PackedVector2Array,size: float,rng: RandomNumberGenerator) -> Array:
	const LONG := 1.28
	var turn := deg_to_rad(-33.)
	var box := Rect2(region[0],Vector2.ZERO)
	for p: Vector2 in region:
		box = box.expand(p)
	var warp := func(p: Vector2) -> Vector2:
		var q := p.rotated(-turn)
		return Vector2(q.x/LONG,q.y)
	var back := func(p: Vector2) -> Vector2:
		return Vector2(p.x*LONG,p.y).rotated(turn)
	var buckets := {}
	var seeds := []
	box = box.grow(size)
	for i in int(box.get_area()/(size*size)*14.):
		var p := box.position+Vector2(rng.randf(),rng.randf())*box.size
		var up := (p.y-box.position.y)/box.size.y
		var room := size*lerpf(1.08,.62,smoothstep(.15,.85,up))*rng.randf_range(.72,1.12)
		var q: Vector2 = warp.call(p)
		var home := Vector2i((q/size).floor())
		var free := true
		for y in range(-2,3):
			for x in range(-2,3):
				for other: Array in buckets.get(home+Vector2i(x,y),[]):
					if q.distance_to(other[0])<(room+other[1])*.5:
						free = false
		if free:
			if not buckets.has(home):
				buckets[home] = []
			buckets[home].append([q,room])
			seeds.append([q,home])
	var cells := []
	for item: Array in seeds:
		var q: Vector2 = item[0]
		var cell := PackedVector2Array()
		for k in 8:
			cell.append(q+Vector2.from_angle(k*TAU/8.)*size*1.1)
		for y in range(-3,4):
			for x in range(-3,4):
				for other: Array in buckets.get(item[1]+Vector2i(x,y),[]):
					if other[0]!=q and not cell.is_empty():
						cell = trim(cell,(q+other[0])*.5,other[0]-q)
		if cell.size()<3:
			continue
		var shape := PackedVector2Array()
		for p: Vector2 in cell:
			shape.append(back.call(p))
		cells.append_array(Geometry2D.intersect_polygons(shape,region))
	return cells

# at을 지나고 away에 수직인 선의 바깥쪽을 잘라 낸다.
static func trim(cell: PackedVector2Array,at: Vector2,away: Vector2) -> PackedVector2Array:
	var kept := PackedVector2Array()
	for i in cell.size():
		var a := cell[i]
		var c := cell[(i+1)%cell.size()]
		var da := (a-at).dot(away)
		var dc := (c-at).dot(away)
		if da<=0.:
			kept.append(a)
		if (da<0. and dc>0.) or (da>0. and dc<0.):
			kept.append(a.lerp(c,da/(da-dc)))
	return kept

# 비바람에 닳은 막돌 하나. 귀퉁이가 무디고 앞면이 울퉁불퉁하다.
# UV는 벽을 펼친 자리(m), UV2는 벽 아래에서 위까지(0~1)와 돌마다 다른 값이다.
static func old_stone(st: SurfaceTool,cell: PackedVector2Array,spot: Callable,side: float,size: float,tones: Array,rng: RandomNumberGenerator,feet: Array,tops: Array,run: Array,mixed:=true,swell:=1.,crag:=0.) -> void:
	var center := Vector2.ZERO
	var area := 0.
	for i in cell.size():
		center += cell[i]
		area += cell[i].cross(cell[(i+1)%cell.size()])*.5
	center /= cell.size()
	if absf(area)<size*size*.01:
		return
	var ring := PackedVector2Array()
	for i in cell.size():
		var a := cell[i]
		var c := cell[(i+1)%cell.size()]
		if a.distance_to(c)<size*.12 and cell.size()>4:
			continue
		# 귀퉁이는 무디게 깎인다. 가끔 크게 깨져 세모난 틈이 남는다.
		var before := cell[(i+cell.size()-1)%cell.size()]
		var cut := size*rng.randf_range(.02,.07)
		var sunk := size*rng.randf_range(.04,.11) if rng.randf()<(.20 if crag<=.02 else .07) else size*rng.randf_range(0.,.010)
		ring.append(a.move_toward(before,minf(cut,a.distance_to(before)*.3)).move_toward(center,sunk))
		ring.append(a.move_toward(c,minf(cut,a.distance_to(c)*.3)).move_toward(center,sunk))
		if a.distance_to(c)>size*.45:
			ring.append(a.lerp(c,rng.randf_range(.38,.62)).move_toward(center,rng.randf_range(-.008,.016)*size))
	if ring.size()<3:
		return
	if crag>.02:
		# 거친 돌은 둘레도 잘게 떨어져 나가 들쭉날쭉하다.
		var fine := PackedVector2Array()
		for i in ring.size():
			var a := ring[i]
			var c := ring[(i+1)%ring.size()]
			var n := maxi(1,roundi(a.distance_to(c)/.07))
			for j in n:
				fine.append(a.lerp(c,float(j)/n).move_toward(center,rng.randf_range(0.,.016)*crag if j>0 else 0.))
		ring = fine
	var tone := Color(tones[rng.randi()%tones.size()]).lightened(rng.randf_range(0.,.10)).darkened(rng.randf_range(0.,.18))
	# 밝은 화강암은 아래쪽에 몇 개씩 모여 있다(N136 h270).
	var pale := sin(center.x*.83+run[-1]*1.7)*sin(center.x*.31+center.y*1.9+.8)
	var share := clampf((center.y-feet[0].y)/maxf(tops[0].y-feet[0].y,.5),0.,1.)
	if mixed and pale>.30 and share<.62 and rng.randf()<.75:
		tone = tone.lerp(Color("98989a"),rng.randf_range(.35,.72))
	# swell: 돌이 배가 나온 정도. 앞면을 다듬은 석축은 작게 준다.
	var tilt := Vector2(rng.randf_range(-.10,.10),rng.randf_range(-.10,.10))*swell
	var bulge := rng.randf_range(.016,.042)*swell
	var own := rng.randf()
	var tall := func(p: Vector2) -> float:
		var i := 1
		while i<run.size()-1 and p.x>run[i]:
			i += 1
		var t := clampf((p.x-run[i-1])/(run[i]-run[i-1]),0.,1.)
		var low := lerpf(feet[i-1].y,feet[i].y,t)
		return clampf((p.y-low)/maxf(lerpf(tops[i-1].y,tops[i].y,t)-low,.05),0.,1.)
	# 깨진 면 두셋이 비스듬히 만난다. 가운데로 모이는 뾰족한 주름이 생기지 않게 가장 낮은 면을 따른다.
	var chips := []
	for k in 2+rng.randi()%2:
		var way := Vector2.from_angle(rng.randf()*TAU)
		chips.append([way,size*rng.randf_range(.02,.26),rng.randf_range(.16,.42)])
	var broken := func(p: Vector2) -> float:
		var cut := 0.
		for chip: Array in chips:
			cut = maxf(cut,((p-center).dot(chip[0])-chip[1])*chip[2])
		return minf(cut,.045)*swell
	# 정으로 쪼아 떼어 낸 앞면. 비스듬히 선 결을 따라 턱이 진다.
	var chisel := FastNoiseLite.new()
	chisel.seed = int(own*9999.)
	chisel.frequency = 5.5
	chisel.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	chisel.fractal_octaves = 3
	var lean := rng.randf_range(-.75,.15)
	var rugged := func(p: Vector2) -> float:
		if crag<=.02:
			return 0.
		var q := p.rotated(lean)
		return chisel.get_noise_2d(q.x*1.5,q.y*.6)*.030*crag
	var steps := [[.0,-.055,.40],[.010,-.004,.66],[.055,.60,.92],[.17,1.,1.],[.42,1.06,1.]]
	if swell<.6:
		# 납작하게 다듬은 돌은 틈이 가늘다.
		steps = [[.0,-.055,.40],[.007,-.004,.74],[.034,.60,.95],[.17,1.,1.],[.42,1.06,1.]]
	if crag>.02:
		# 셋째 값 뒤의 수는 가운데까지 가는 몫이다.
		steps = [[.0,-.055,.40],[.006,-.004,.76],[.036,.60,.96],[.0,1.,1.,.22],[.0,1.03,1.,.45],[.0,1.05,1.,.70]]
	var rings := []
	for step: Array in steps:
		var row := []
		for p: Vector2 in ring:
			var q := p.move_toward(center,minf(step[0]*size*rng.randf_range(.7,1.4),p.distance_to(center)*(.75 if crag<=.02 else .18)))
			if step.size()>3:
				q = p.lerp(center,step[3]+rng.randf_range(-.05,.05))
			var push: float = step[1] if step[1]<0. else (bulge+.012-broken.call(q))*step[1]+tilt.dot(q-center)*step[1]+rng.randf_range(-.006,.006)+maxf(step[1],0.)*rugged.call(q)
			row.append([spot.call(q,push),Color(tone.darkened(1.-step[2]),step[2]),q,Vector2(tall.call(q),own)])
		rings.append(row)
	var tip := [spot.call(center,bulge+.012-broken.call(center)+rng.randf_range(-.006,.008)+rugged.call(center)),tone,center,Vector2(tall.call(center),own)]
	var turn := (side>0.)==(area>0.)
	var tri := func(a: Array,c: Array,d: Array) -> void:
		for v: Array in ([a,c,d] if turn else [a,d,c]):
			st.set_color(v[1])
			st.set_uv(v[2])
			st.set_uv2(v[3])
			st.add_vertex(v[0])
	for i in ring.size():
		var j := (i+1)%ring.size()
		for r in rings.size()-1:
			tri.call(rings[r][i],rings[r+1][i],rings[r+1][j])
			tri.call(rings[r][i],rings[r+1][j],rings[r][j])
		tri.call(rings[-1][i],tip,rings[-1][j])

# 오래된 석축의 결. 위쪽은 물때로 검고 밑동과 그늘진 돌에는 이끼가 끼며, 흰 지의류가 점점이 붙는다.
static func old_skin(village: Node3D,aged: float) -> ShaderMaterial:
	var name := "old %.2f"%aged
	if skins.has(name) and is_instance_valid(skins[name]):
		return skins[name]
	var shader := Shader.new()
	shader.code = """shader_type spatial;
#include "res://shaders/StoneSkin.gdshaderinc"
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float aged = 1.;
uniform float metres = .62;
uniform float even = .29;
uniform float dent = .9;
varying float inside;
varying vec3 tone;
varying vec3 at_wall;
varying vec3 facing;
void vertex() {
	inside = smoothstep(.45,.95,COLOR.a);
	at_wall = VERTEX;
	facing = NORMAL;
	tone = mix(pow((COLOR.rgb+.055)/1.055,vec3(2.4)),COLOR.rgb/12.92,lessThan(COLOR.rgb,vec3(.04045)));
}
void fragment() {
	// 돌마다 결을 돌리고 자리를 옮겨 이웃한 돌과 이어지지 않게 한다.
	vec2 shift = vec2(fract(UV2.y*7.13),fract(UV2.y*3.71));
	float spin = UV2.y*6.283;
	mat2 roll = mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)));
	// 앞면 자리로만 입히면 돌 옆면의 결이 털처럼 늘어난다. 세 방향에서 입혀 섞는다.
	vec3 out_way = normalize(facing);
	vec3 share = pow(abs(out_way),vec3(6.));
	share /= share.x+share.y+share.z;
	vec2 at_x = roll*at_wall.zy/metres+shift;
	vec2 at_y = roll*at_wall.xz/metres+shift;
	vec2 at_z = roll*at_wall.xy/metres+shift;
	vec3 stuff = texture(rock,at_x).rgb*share.x+texture(rock,at_y).rgb*share.y+texture(rock,at_z).rgb*share.z;
	// 굵은 화강암 알갱이. 평균으로 나눠 돌 색을 지킨다.
	float light = dot(stuff,vec3(.3,.5,.2))/even;
	// 콘크리트 그림은 밝기 폭이 좁아 평균에서 벗어난 만큼을 키워 얼룩으로 쓴다. 잔금이 비치지 않게 흐린 단계를 읽는다.
	float mean = max(textureLod(grain,vec2(.5),12.).r,.02);
	float broad = clamp(.5+(textureLod(grain,UV*.11+.3,4.).r/mean-1.)*3.3,0.,1.);
	float patchy = clamp(.5+(textureLod(grain,UV*.47+.7,4.5).r/mean-1.)*3.3,0.,1.);
	float streak = clamp(.5+(textureLod(grain,vec2(UV.x*.55,UV.y*.05),5.).r/mean-1.)*3.3,0.,1.);
	vec3 col = tone*mix(1.,light,.62)*vec3(.98,1.,1.04)*.98;
	col *= .72+.55*patchy;
	// 흰 지의류. 알갱이가 밝은 자리에 드문드문 앉는다.
	float fleck = smoothstep(1.7,2.6,light)*smoothstep(.55,.80,broad*.6+patchy*.4);
	col = mix(col,vec3(.30,.30,.28),fleck*.30*smoothstep(.25,.75,UV2.y));
	// 윗변에서 흘러내린 물때와 밑동의 이끼
	float soot = smoothstep(.52-.42*streak,1.05,UV2.x)*(.55+.6*patchy);
	float moss = smoothstep(.42,.0,UV2.x)*smoothstep(.40,.72,broad*.6+patchy*.45);
	col = mix(col,col*vec3(.46,.44,.41),clamp(soot,0.,1.)*aged*.8);
	col = mix(col,vec3(.040,.044,.026)+col*.50,clamp(moss,0.,1.)*.45*aged);
	// 통로 석축과 같은 알갱이, 정 자국, 벗겨진 자리
	vec2 cut_slope;
	float cut_soot;
	float cut_blot;
	float cut_speck;
	stone_skin(col,UV+shift*3.,UV,UV2.y,inside,.6,.9,cut_slope,cut_soot,cut_blot,cut_speck);
	col *= 1.18*mix(.62,1.,smoothstep(0.,.8,inside+.2*(cut_blot-.5)));
	ALBEDO = col;
	AO = mix(.5,1.,inside);
	AO_LIGHT_AFFECT = .25;
	vec2 dent_x = texture(relief,at_x).xy*2.-1.;
	vec2 dent_y = texture(relief,at_y).xy*2.-1.;
	vec2 dent_z = texture(relief,at_z).xy*2.-1.;
	dent_x = vec2(dent_x.x,-dent_x.y)*roll*share.x;
	dent_y = vec2(dent_y.x,-dent_y.y)*roll*share.y;
	dent_z = vec2(dent_z.x,-dent_z.y)*roll*share.z;
	vec3 lift = vec3(dent_y.x+dent_z.x,dent_x.y+dent_z.y,dent_x.x+dent_y.y)*dent;
	vec3 up_wall = normalize(vec3(0.,1.,0.)-out_way*out_way.y+vec3(0.,1e-4,1e-5));
	lift -= (cross(up_wall,out_way)*cut_slope.x+up_wall*cut_slope.y)*mix(.3,1.,inside);
	NORMAL = normalize(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*(out_way+lift));
	ROUGHNESS = .95;
	SPECULAR = .2;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("aged",aged)
	if HareScans.ready(["bare_rock"]):
		# 비바람에 거칠어진 화강암 바위의 스캔. 밝고 어두운 자국과 요철만 가져온다.
		mat.set_shader_parameter("rock",HareScans.picture("bare_rock","Color"))
		mat.set_shader_parameter("relief",HareScans.picture("bare_rock","NormalGL"))
		mat.set_shader_parameter("metres",.95)
		mat.set_shader_parameter("even",.094)
		mat.set_shader_parameter("dent",1.3)
	else:
		mat.set_shader_parameter("rock",HarePictures.gen("gravel","Color"))
		mat.set_shader_parameter("relief",HarePictures.gen("gravel","NormalGL"))
	mat.set_shader_parameter("grain",village.surface_texture("Concrete048"))
	skins[name] = mat
	return mat

# 모서리를 깎은 다듬돌 하나. 여덟 귀를 조금씩 흔들고 끌 자국만큼 면을 기울인다. turn의 원점이 가운데다.
static func block(st: SurfaceTool,turn: Transform3D,extent: Vector3,tone: Color,rng: RandomNumberGenerator,bevel:=.020) -> void:
	var half := extent*.5
	var corner := {}
	for x: int in [-1,1]:
		for y: int in [-1,1]:
			for z: int in [-1,1]:
				var s := Vector3(x,y,z)
				var p := s*half-s*Vector3(rng.randf(),rng.randf(),rng.randf())*bevel*.7
				var cut := bevel*rng.randf_range(.6,1.5)
				corner[s] = [turn*(p-s*Vector3(0,cut,cut)),turn*(p-s*Vector3(cut,0,cut)),turn*(p-s*Vector3(cut,cut,0))]
	var shade := tone.lightened(rng.randf()*.10).darkened(rng.randf()*.12)
	var edge := shade.lightened(.07)
	var dark := shade.darkened(.32)
	var put := func(ring: Array,out: Vector3,tones: Array) -> void:
		st.set_normal((turn.basis*out).normalized())
		for k in range(1,ring.size()-1):
			var way: int = 1 if ((ring[k] as Vector3)-(ring[0] as Vector3)).cross((ring[k+1] as Vector3)-(ring[0] as Vector3)).dot(turn.basis*out)<0. else -1
			for j: int in ([0,k,k+1] if way>0 else [0,k+1,k]):
				st.set_color(tones[j])
				st.add_vertex(ring[j])
	for axis in 3:
		var u := (axis+1)%3
		var v := (axis+2)%3
		for d: int in [-1,1]:
			var ring := []
			var tones := []
			for pair: Array in [[-1,-1],[1,-1],[1,1],[-1,1]]:
				var s := Vector3.ZERO
				s[axis] = d
				s[u] = pair[0]
				s[v] = pair[1]
				ring.append(corner[s][axis])
				tones.append(dark if s.y<0. else shade)
			var out := Vector3.ZERO
			out[axis] = d
			put.call(ring,out,tones)
		# 이 축과 나란한 모서리 넷
		for pair: Array in [[-1,-1],[1,-1],[1,1],[-1,1]]:
			var s := Vector3.ZERO
			s[u] = pair[0]
			s[v] = pair[1]
			var a := s
			var c := s
			a[axis] = -1
			c[axis] = 1
			var tones := [edge,edge,edge,edge] if s.y>=0. else [dark,dark,dark,dark]
			put.call([corner[a][u],corner[c][u],corner[c][v],corner[a][v]],s,tones)
	for s: Vector3 in corner:
		put.call(corner[s],s,[edge,edge,edge] if s.y>0. else [dark,dark,dark])

static func blocks_done(st: SurfaceTool,parent: Node3D,village: Node3D,label: String,granite:=false) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = st.commit()
	node.material_override = speckle(village) if granite else skin(village,"Rock020",3.1,.55,2.4)
	node.visibility_range_end = 160.
	parent.add_child(node)

static func normal_at(feet: Array,i: int,side: float) -> Vector3:
	var along: Vector3 = feet[i]-feet[i-1]
	along.y = 0.
	return along.normalized().cross(Vector3.UP)*side

static func stone(st: SurfaceTool,cell: PackedVector2Array,spot: Callable,side: float,size: float,tones: Array,rng: RandomNumberGenerator,dome:=0.) -> void:
	var center := Vector2.ZERO
	var area := 0.
	for i in cell.size():
		center += cell[i]
		area += cell[i].cross(cell[(i+1)%cell.size()])*.5
	center /= cell.size()
	if absf(area)<size*size*.008:
		return
	# 짧은 변은 합치고 긴 변은 나눠 울퉁불퉁하게 한다.
	var ring := PackedVector2Array()
	for i in cell.size():
		var a := cell[i]
		var c := cell[(i+1)%cell.size()]
		if a.distance_to(c)<size*.10 and cell.size()>4:
			continue
		# 모서리가 깨져 나간 자리에 작은 틈이 남는다.
		ring.append(a.move_toward(center,rng.randf()*rng.randf()*.10*size))
		var n := int(a.distance_to(c)/(size*.42))
		for k in n:
			var p := a.lerp(c,(k+1.)/(n+1.))
			ring.append(p.move_toward(center,rng.randf_range(-.004,.020)*size))
	if ring.size()<3:
		return
	var tone := Color(tones[rng.randi()%tones.size()]).lightened(rng.randf_range(0.,.20)).darkened(rng.randf_range(0.,.16))
	var tilt := Vector2(rng.randf_range(-.07,.07),rng.randf_range(-.07,.07))
	var bulge := rng.randf_range(.006,.020)
	var rings := []
	var profile := [[.008,-.055,.36],[.017,-.008,.70],[.052,.75,1.]]
	if dome>0.:
		# 모서리가 둥글게 닳고 배가 나온 돌. 줄눈은 좁게 둔다.
		bulge = rng.randf_range(.035,.075)*dome
		profile = [[.006,-.055,.42],[.018,-.018,.62],[.058,.38,.84],[.17,.72,.96],[.33,.94,1.]]
	for step: Array in profile:
		var row := []
		for p: Vector2 in ring:
			var q := p.move_toward(center,minf(step[0]*size*rng.randf_range(.8,1.25),p.distance_to(center)*.8))
			var push: float = step[1] if step[1]<0. else bulge*step[1]+tilt.dot(q-center)+rng.randf_range(-.009,.009)
			row.append([spot.call(q,push),Color(tone.darkened(1.-step[2]),step[2])])
		rings.append(row)
	var tip := [spot.call(center,bulge+rng.randf_range(0.,.012)),tone]
	var turn := (side>0.)==(area>0.)
	# 높이는 따로 적지 않아 물때와 이끼가 없는 가운데 값이고, 돌 번호는 겉면이 돌마다 결을 돌릴 때 쓴다.
	var own := Vector2(.5,fposmod(center.x*7.31+center.y*3.17,1.))
	var tri := func(a: Array,c: Array,d: Array) -> void:
		for v: Array in ([a,c,d] if turn else [a,d,c]):
			st.set_color(v[1])
			st.set_uv(Vector2(v[0].x+v[0].z,v[0].y))
			st.set_uv2(own)
			st.add_vertex(v[0])
	for i in ring.size():
		var j := (i+1)%ring.size()
		for r in rings.size()-1:
			tri.call(rings[r][i],rings[r+1][i],rings[r+1][j])
			tri.call(rings[r][i],rings[r+1][j],rings[r][j])
		tri.call(rings[-1][i],tip,rings[-1][j])

# 물때가 흘러내린 콘크리트 담 한 칸. 아래 두 점 위로 high만큼 세우고 윗변은 기울기를 따른다.
static func cement(st: SurfaceTool,a: Vector3,c: Vector3,high: float,thick: float,rng: RandomNumberGenerator,tone:="aca28e",grime:="4c483c",moss:=0.) -> void:
	var out := (c-a).slide(Vector3.UP).normalized().cross(Vector3.UP)
	var n := maxi(1,ceili(a.distance_to(c)/(.075 if moss>0. else .17)))
	var rows := maxi(3,ceili(high/(.055 if moss>0. else .11)))
	var clean := Color(tone)
	var dirt := Color(grime)
	var soot := []
	var blots := FastNoiseLite.new()
	blots.seed = 72
	blots.frequency = 2.4
	blots.fractal_octaves = 4
	for i in n+1:
		soot.append(rng.randf_range(.18,.50)+(.25 if rng.randf()<.3 else 0.))
	for face: float in [-1.,1.]:
		var grid := []
		for i in n+1:
			var foot := a.lerp(c,float(i)/n)+out*face*thick*.5
			var line := []
			for j in rows+1:
				var t := float(j)/rows
				var wet := smoothstep(1.-soot[i] as float,1.02,t)*.85+.28*smoothstep(.16,0.,t)
				var at := foot+Vector3.UP*high*t
				var shade := clean.lerp(dirt,clampf(wet+rng.randf_range(-.09,.09),0.,1.))
				if moss>0.:
					# 이끼는 윗변에서 얼룩덜룩하게 번지고 아래로 갈수록 드문드문해진다.
					var blot := .5+.95*blots.get_noise_3d(at.x,at.y*.55,at.z)
					shade = shade.lerp(Color("2b281e"),moss*smoothstep(.92-.60*t,1.16-.50*t,blot+rng.randf_range(-.10,.10)))
				line.append([at,shade])
			grid.append(line)
		st.set_normal(out*face)
		for i in n:
			for j in rows:
				var q := [grid[i][j],grid[i][j+1],grid[i+1][j+1],grid[i+1][j]]
				for k: int in ([0,2,1,0,3,2] if face<0. else [0,1,2,0,2,3]):
					st.set_color(q[k][1])
					st.set_uv(Vector2.ZERO)
					st.add_vertex(q[k][0])
	# 윗면과 양 끝
	var top := out*thick*.5
	var lids := [[a+Vector3.UP*high-top,a+Vector3.UP*high+top,c+Vector3.UP*high+top,c+Vector3.UP*high-top,Vector3.UP],
		[a-top,a+top,a+top+Vector3.UP*high,a-top+Vector3.UP*high,(a-c).normalized()],[c+top,c-top,c-top+Vector3.UP*high,c+top+Vector3.UP*high,(c-a).normalized()]]
	for q: Array in lids:
		st.set_normal(q[4])
		st.set_color(clean.lerp(dirt,.55))
		var flip: bool = (q[1]-q[0]).cross(q[2]-q[0]).dot(q[4])<0.
		for k: int in ([0,1,2,0,2,3] if flip else [0,2,1,0,3,2]):
			st.add_vertex(q[k])

static func cement_done(st: SurfaceTool,parent: Node3D,village: Node3D,label: String,granite:=false) -> void:
	st.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = st.commit()
	node.material_override = skin(village,"Rock020",3.0,.7,1.6) if granite else skin(village,"Concrete034",1.55,1.6,3.0)
	node.visibility_range_end = 160.
	parent.add_child(node)

# 돌 틈에서 자란 풀. feet와 tops, side는 wall과 같고 위로 갈수록 자주 난다. 그림자는 지지 않는다.
static func weeds(parent: Node3D,feet: Array,tops: Array,side: float,count: int,seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 13:
		# 잎은 밖(+Z)으로 나왔다가 끝이 조금 처진다.
		var turn := Basis(Vector3.BACK,(i-6)*.30+.25*sin(i*2.1))
		var reach := .75+.25*sin(i*1.7)
		var row := [[0.,.03,0.],[.36,.055,.34],[.70,.04,.52],[.94,0.,.40]]
		for k in 3:
			var a: Array = row[k]
			var c: Array = row[k+1]
			var q := [Vector3(-a[1],a[0]*reach,a[2]),Vector3(a[1],a[0]*reach,a[2]),Vector3(c[1],c[0]*reach,c[2]),Vector3(-c[1],c[0]*reach,c[2])]
			for j: int in [0,2,1,0,3,2]:
				st.set_normal((turn*Vector3(0,.6,.8)).normalized())
				st.add_vertex(turn*(q[j] as Vector3))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = st.commit()
	# 한 자리에 네 포기씩 모여 난다.
	many.instance_count = count*4
	for n in count:
		var i := rng.randi()%(feet.size()-1)
		var t := rng.randf()
		var low: Vector3 = (feet[i] as Vector3).lerp(feet[i+1],t)
		var high: Vector3 = (tops[i] as Vector3).lerp(tops[i+1],t)
		var along := ((feet[i+1] as Vector3)-(feet[i] as Vector3)).slide(Vector3.UP).normalized()
		var out := along.cross(Vector3.UP)*side
		var at := low.lerp(high,pow(rng.randf(),.55)*.97)+out*.022
		var size := rng.randf_range(.06,.14)
		for k in 4:
			var root := at+along*rng.randf_range(-.8,.8)*size+Vector3.UP*rng.randf_range(-.55,.55)*size
			many.set_instance_transform(n*4+k,Transform3D(Basis(Vector3.UP.cross(out),Vector3.UP,out)*Basis(Vector3.BACK,rng.randf_range(-.9,.9)).scaled(Vector3.ONE*size*rng.randf_range(.55,1.15)),root))
			many.set_instance_color(n*4+k,Color(["3a4f28","46602f","54703a","344623","5f6b3a"][rng.randi()%5]))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MultiMeshInstance3D.new()
	node.name = "WallWeeds"
	node.multimesh = many
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 32.
	parent.add_child(node)

# 굵은 알갱이가 보이는 화강암. 흰 장석, 검은 운모, 누르스름한 알갱이를 땅의 자리로 뿌리고 멀어지면 평균색으로 녹인다.
static func speckle(village: Node3D) -> ShaderMaterial:
	if skins.has("speckle") and is_instance_valid(skins["speckle"]):
		return skins["speckle"]
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 at;
varying vec3 face;
varying vec3 tone;
varying float stone;
void vertex() {
	stone = COLOR.a;
	at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face = abs(normalize(mat3(MODEL_MATRIX)*NORMAL));
	tone = mix(pow((COLOR.rgb+.055)/1.055,vec3(2.4)),COLOR.rgb/12.92,lessThan(COLOR.rgb,vec3(.04045)));
}
float toss(vec2 c) { return fract(sin(dot(mod(c,vec2(4096.)),vec2(12.9898,78.233)))*43758.5453); }
vec3 chips(vec2 p,out float bump) {
	vec2 cell = floor(p);
	float near = 9.;
	vec2 mine = vec2(0.);
	for (int j=-1;j<=1;j++) for (int i=-1;i<=1;i++) {
		vec2 c = cell+vec2(float(i),float(j));
		float d = length(c+vec2(toss(c),toss(c+37.))-p);
		if (d<near) { near = d; mine = c; }
	}
	float k = toss(mine+91.);
	bump = k<.24 ? 0. : .5+.5*k;
	return k<.20 ? vec3(.69,.69,.70) : (k<.45 ? vec3(1.02,.98,.95) : (k<.75 ? vec3(.98,.98,.97) : vec3(1.22,1.22,1.21)));
}
void fragment() {
	vec2 p = face.y>.6 ? at.xz : (face.x>face.z ? at.zy : at.xy);
	float bump;
	vec3 fleck = chips(p*130.,bump);
	float px = max(length(dFdx(at)),length(dFdy(at)))*130.;
	float fade = (1.-smoothstep(.45,1.9,px))*stone;
	float broad = texture(grain,p*.31).r+texture(grain,p.yx*.83+.37).r;
	vec3 col = tone*mix(vec3(.965,.965,.96),fleck*vec3(.98,.99,1.01),fade*.9)*.56;
	float worn = texture(grain,p*.09+.21).r;
	col *= clamp(.66+.9*broad,.62,1.25)*(.82+.9*worn);
	ALBEDO = col;
	ROUGHNESS = .92;
	SPECULAR = .25;
	vec3 sx = dFdx(VERTEX);
	vec3 sy = dFdy(VERTEX);
	vec3 r1 = cross(sy,NORMAL);
	vec3 r2 = cross(NORMAL,sx);
	float det = dot(sx,r1);
	vec3 slope = sign(det)*(dFdx(bump)*r1+dFdy(bump)*r2)*.0007;
	NORMAL = normalize(mix(NORMAL,normalize(abs(det)*NORMAL-slope),fade));
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",village.surface_texture("Concrete048"))
	skins["speckle"] = mat
	return mat
