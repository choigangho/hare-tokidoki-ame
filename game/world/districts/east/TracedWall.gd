extends RefCounted
## 원본 거리 사진에서 돌 하나하나의 테두리와 빛깔을 재어 그대로 쌓은 석축.
## 텃밭 골목 계단 뒤(N031)와 학교 밑 통로 서쪽(N136·N129). 사진에 안 보이는 곳은 같은 크기와 기울기의 돌로 이었다.
## 치수는 traced_walls.json 에 있다. stones: [테두리(벽을 따라 간 길이, 높이 …), 평균 돌빛에 곱할 값]
## mortar: 회반죽이 덮은 정도(0~9)를 step 간격으로 적은 그림. 아래 줄부터 적는다.
const FILE := "res://world/districts/east/traced_walls.json"
static var skins := {}

# feet·tops는 앞면의 발과 머리, run은 그 점들의 벽을 따라 잰 자리다. 앞면은 진행 방향의 오른쪽을 본다.
# form: base 평균 돌빛, rough 면을 깬 거칠기(m), gap 틈의 절반(m), worn 모서리가 떨어져 나간 폭(m), joint 틈 속 빛깔, sunk 틈 깊이(m), crest 윗선이 tops보다 낮을 때 자리마다의 높이
static func build(parent: Node3D,key: String,feet: Array,tops: Array,run: Array,label: String,form: Dictionary) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))[key]
	var code := [load("res://world/districts/east/TracedWall.gd")]
	var face := Face.new(feet,tops,run,form,data.get("mortar",{}))
	var given := [feet,tops,run,form,hash(data)]
	var stones := MeshInstance3D.new()
	stones.name = label
	stones.mesh = HareVault.mesh(code,[given,"stones"],face.stones.bind(data.stones))
	stones.material_override = skin(key,form,face.mortar)
	stones.visibility_range_end = 160.
	stones.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(stones)
	var back := MeshInstance3D.new()
	back.name = label+"Back"
	back.mesh = HareVault.mesh(code,[given,"back"],face.back)
	back.material_override = stones.material_override
	back.visibility_range_end = 160.
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	parent.add_child(back)

class Face:
	var feet: Array
	var tops: Array
	var run: Array
	var form: Dictionary
	var mortar: Dictionary
	var crest: Array
	var lump := FastNoiseLite.new()
	var chip := FastNoiseLite.new()

	func _init(a: Array,b: Array,c: Array,d: Dictionary,e: Dictionary) -> void:
		feet = a
		tops = b
		run = c
		form = d
		mortar = e
		crest = form.get("crest",[])
		lump.seed = 31
		lump.frequency = 5.5
		lump.fractal_octaves = 3
		chip.seed = 77
		chip.frequency = 19.
		chip.fractal_octaves = 2

	# 벽면의 자리에서 앞으로 push 만큼 나온 점
	func spot(p: Vector2,push: float) -> Vector3:
		var i := 1
		while i<run.size()-1 and p.x>run[i]:
			i += 1
		var t: float = (p.x-run[i-1])/(run[i]-run[i-1])
		var low: Vector3 = feet[i-1].lerp(feet[i],t)
		var high: Vector3 = tops[i-1].lerp(tops[i],t)
		var at := low.lerp(high,(p.y-low.y)/(high.y-low.y))
		return at+outward(i,t,(high-low).normalized())*push

	func outward(i: int,t: float,up: Vector3) -> Vector3:
		var along := way(i)
		if t<.5 and i>1:
			along = along.lerp(way(i-1),.5-t)
		elif t>.5 and i<run.size()-1:
			along = along.lerp(way(i+1),t-.5)
		return along.normalized().cross(up).normalized()

	func way(i: int) -> Vector3:
		return (feet[i]-feet[i-1]).slide(Vector3.UP).normalized()

	func smeared(p: Vector2) -> float:
		if mortar.is_empty():
			return 0.
		var x := clampf(p.x/mortar.step,0.,(mortar.rows[0] as String).length()-1.01)
		var y := clampf((p.y-mortar.low)/mortar.step,0.,mortar.rows.size()-1.01)
		var i := int(x)
		var j := int(y)
		var a: String = mortar.rows[j]
		var b: String = mortar.rows[j+1]
		return lerpf(lerpf(float(a[i]),float(a[i+1]),x-i),lerpf(float(b[i]),float(b[i+1]),x-i),y-j)/9.

	func stones(list: Array) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rng := RandomNumberGenerator.new()
		rng.seed = 136
		var base := 0
		for entry: Array in list:
			base += stone(st,entry,rng,base)
		st.generate_normals()
		return st.commit()

	# 돌 하나. 테두리를 촘촘히 나누고 안쪽으로 줄인 고리를 이어 면을 만든다.
	func stone(st: SurfaceTool,entry: Array,rng: RandomNumberGenerator,base: int) -> int:
		var edge := PackedVector2Array()
		for i in range(0,entry[0].size(),2):
			edge.append(Vector2(entry[0][i],entry[0][i+1]))
		var tint := Color(form.base).srgb_to_linear()
		# vivid 는 돌끼리의 밝기 차이, hue 는 빛깔 차이를 키우거나 줄인다.
		var mean: float = entry[1][0]*.3+entry[1][1]*.55+entry[1][2]*.15
		var bright := pow(mean,form.get("vivid",1.))
		var part := func(k: int) -> float: return bright*pow(entry[1][k]/mean,form.get("hue",.8))
		tint = Color(tint.r*part.call(0),tint.g*part.call(1),tint.b*part.call(2)).linear_to_srgb()
		var id := rng.randf()
		var tilt: Vector2 = Vector2(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.))*form.get("tilt",.035)
		var push: float = rng.randf_range(-.5,.5)*form.get("uneven",.016)
		# 정으로 깬 면 셋. 가장 낮은 면이 겉이 된다.
		var cuts := []
		for i in 3:
			var turn := rng.randf()*TAU
			cuts.append([Vector2.from_angle(turn),rng.randf_range(.06,.26),rng.randf_range(-.02,.14)])
		var middle := Vector2.ZERO
		var area := 0.
		for i in edge.size():
			var a := edge[i]-edge[0]
			var c := edge[(i+1)%edge.size()]-edge[0]
			var w := a.cross(c)
			area += w
			middle += (a+c)*w
		middle = middle/(area*3.)+edge[0]
		var size := sqrt(absf(area)*.5)
		var around := 0.
		for i in edge.size():
			around += edge[i].distance_to(edge[(i+1)%edge.size()])
		var count := clampi(roundi(around/form.get("fine",.03)),12,64)
		var ring := PackedVector2Array()
		var i := 0
		var gone := 0.
		for k in count:
			var want := around*k/count
			while gone+edge[i].distance_to(edge[(i+1)%edge.size()])<want:
				gone += edge[i].distance_to(edge[(i+1)%edge.size()])
				i += 1
			var a := edge[i]
			var c := edge[(i+1)%edge.size()]
			ring.append(a.lerp(c,(want-gone)/maxf(a.distance_to(c),.0001)))
		# 테두리를 틈만큼 들이되 자리마다 다르게 떨어져 나가게 한다.
		var gap: float = form.gap
		var worn: float = form.worn
		for k in count:
			var p := ring[k]
			var r := p.distance_to(middle)
			var bite := maxf(0.,chip.get_noise_2d(p.x*.7+id*40.,p.y*.7))*worn*.8
			ring[k] = p+(middle-p)/r*minf((gap*(.5+1.6*absf(lump.get_noise_2d(p.x,p.y+9.)))+bite)*(1.-.8*smeared(p)),r*.3)
		var steps := [1.,1.,.965,.90,.79,.66,.51,.35,.18]
		for j in steps.size():
			var s: float = steps[j]
			for k in count:
				var p := middle.lerp(ring[k],s)
				var inner := (1.-s)*ring[k].distance_to(middle)
				var high := push+relief(p,middle,tilt,cuts,id,size)
				# 모서리는 둥글지 않고 조각조각 깨져 있다.
				var broken := worn*(.35+1.5*maxf(0.,chip.get_noise_2d(ring[k].x+id*9.,ring[k].y+3.)+.25))
				high -= broken*exp(-inner/(.45*worn+.003))
				# 회반죽을 바른 자리는 흙손으로 눌러 고르다.
				high = lerpf(high,.003,smoothstep(.2,.7,smeared(p))*.85)
				if j==0:
					high = -.10
				put(st,p,high,tint,id,clampf(inner/.03,0.,1.) if j>0 else -.45)
		put(st,middle,push+relief(middle,middle,tilt,cuts,id,size),tint,id,1.)
		for j in steps.size()-1:
			for k in count:
				var n := (k+1)%count
				for v: int in [j*count+k,(j+1)*count+n,j*count+n,j*count+k,(j+1)*count+k,(j+1)*count+n]:
					st.add_index(base+v)
		var last := (steps.size()-1)*count
		for k in count:
			for v: int in [last+k,steps.size()*count,last+(k+1)%count]:
				st.add_index(base+v)
		return steps.size()*count+1

	func relief(p: Vector2,middle: Vector2,tilt: Vector2,cuts: Array,id: float,size: float) -> float:
		var q := p-middle
		var rough: float = form.rough
		var high: float = q.dot(tilt)+rough*(1.3*lump.get_noise_2d(p.x+id*30.,p.y)+.45*chip.get_noise_2d(p.x,p.y+id*30.))
		for cut: Array in cuts:
			high = minf(high,rough*.8+cut[2]*size*.35-(q.dot(cut[0]))*cut[1])
		# 구석이 틈 속으로 꺼지지 않게 한다.
		return maxf(high,-rough*.9)

	func put(st: SurfaceTool,p: Vector2,high: float,tint: Color,id: float,inside: float) -> void:
		st.set_color(Color(tint.r,tint.g,tint.b,clampf(high*2.+.5,0.,1.)))
		st.set_uv(p)
		st.set_uv2(Vector2(inside,id))
		st.add_vertex(spot(p,high))

	# 돌 틈의 흙과 회반죽. 회반죽이 덮은 자리는 돌 앞면까지 차오른다.
	func back() -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var low := INF
		var high := -INF
		for i in feet.size():
			low = minf(low,feet[i].y)
			high = maxf(high,tops[i].y)
		var step := .05 if not mortar.is_empty() else .30
		var wide := ceili((run[-1]-run[0])/step)
		var tall := ceili((high-low)/step)
		var dark := Color(form.joint)
		for j in tall+1:
			for i in wide+1:
				var x := lerpf(run[0],run[-1],float(i)/wide)
				var a := foot_at(x,feet)-.25
				var c := foot_at(x,tops) if crest.is_empty() else crest_at(x)
				var p := Vector2(x,lerpf(a,c-.01,float(j)/tall))
				var full := smeared(p)
				var push: float = lerpf(-form.sunk,-.003,smoothstep(.12,.62,full))+(.005*chip.get_noise_2dv(p) if full>0. else 0.)
				st.set_color(dark)
				st.set_uv(p)
				st.set_uv2(Vector2(-1.,.5))
				st.add_vertex(spot(p,push))
		for j in tall:
			for i in wide:
				var k := j*(wide+1)+i
				for v: int in [k,k+wide+1,k+1,k+1,k+wide+1,k+wide+2]:
					st.add_index(v)
		st.generate_normals()
		return st.commit()

	func crest_at(x: float) -> float:
		var i := 1
		while i<run.size()-1 and x>run[i]:
			i += 1
		return lerpf(crest[i-1],crest[i],clampf((x-run[i-1])/(run[i]-run[i-1]),0.,1.))

	func foot_at(x: float,line: Array) -> float:
		var i := 1
		while i<run.size()-1 and x>run[i]:
			i += 1
		return lerpf(line[i-1].y,line[i].y,clampf((x-run[i-1])/(run[i]-run[i-1]),0.,1.))

static func skin(key: String,form: Dictionary,mortar: Dictionary) -> ShaderMaterial:
	var name := key
	if skins.has(name) and is_instance_valid(skins[name]):
		return skins[name]
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/TracedStone.gdshader")
	mat.set_shader_parameter("old",form.get("old",.5))
	mat.set_shader_parameter("pits",form.get("pits",.5))
	if HareScans.ready(["bare_rock"]):
		mat.set_shader_parameter("rock",HareScans.picture("bare_rock","Color"))
		mat.set_shader_parameter("dent",HareScans.picture("bare_rock","NormalGL"))
		mat.set_shader_parameter("even",.094)
		mat.set_shader_parameter("metres",.8)
	else:
		mat.set_shader_parameter("rock",HarePictures.gen("gravel","Color"))
		mat.set_shader_parameter("dent",HarePictures.gen("gravel","NormalGL"))
	if not mortar.is_empty():
		var wide: int = (mortar.rows[0] as String).length()
		var tall: int = mortar.rows.size()
		var paint := Image.create(wide,tall,false,Image.FORMAT_R8)
		for j in tall:
			for i in wide:
				paint.set_pixel(i,j,Color(float((mortar.rows[j] as String)[i])/9.,0,0))
		mat.set_shader_parameter("lime_map",ImageTexture.create_from_image(paint))
		mat.set_shader_parameter("lime_box",Vector4(-mortar.step*.5,mortar.low-mortar.step*.5,wide*mortar.step,tall*mortar.step))
	mat.set_meta("plain",true)
	skins[name] = mat
	return mat
