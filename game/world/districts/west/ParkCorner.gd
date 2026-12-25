extends "res://world/districts/west/ParkRow.gd"
## N363·N356·N375·N385. 공원 앞 삼거리 모퉁이. 바둑무늬 타일 가게와 분홍 식당, 두 길 사이의 흰 가게, 낡은 나무집, 돌기둥 문이 있는 저택.
## 옛 집 B2289·B1656은 tools/world/park_corner.py가 걷는다. 벽 몸통은 월드 좌표, 앞면은 집마다 앞면에 맞춘 좌표로 짓는다.
## 앞면 좌표는 길에서 볼 때 오른쪽이 +x, 바깥이 +z 다.
const SIDE_WAY := Vector3(.2819,0,-.9594)
const TILE_FRONT := Vector3(-16.66,2.73,-28.34)
const TILE_WAY := Vector3(.9086,0,.4177)
const TIP := Vector3(-16.8,2.80,-23.2)
const ROAD_WAY := Vector3(.5336,0,-.8457)
const LANE_WAY := Vector3(-.9086,0,-.4177)
const COATS := {
	"old_white":["dirty_plaster",2.6,"b3aa99","ddd6c7",Vector2(.14,.42),.5,"cfc8b8"],
	"sand_wall":["spray_mortar",1.7,"94866f","b9ab91",Vector2(.19,.31),.55,"a99b82"],
	"moss_wall":["spray_mortar",1.3,"6f7058","96957a",Vector2(.19,.31),.5,"84846a"],
	"pink_wall":["dirty_plaster",3.1,"c8aa95","d2b5a1",Vector2(.10,.46),.12,"cbab96",.3],
	"orange_wall":["spray_mortar",1.9,"b27c50","cf9a69",Vector2(.19,.31),.34,"c08a5a"],
	"clean_white":["spray_mortar",2.7,"cbc7ba","e6e3d8",Vector2(.19,.31),.2,"dcd8cc"],
	"cream_coat":["spray_mortar",2.7,"bdaf8e","d8cbab",Vector2(.19,.31),.34,"cec09e"],
	"stair_stone":["spray_mortar",2.4,"b0a68c","c9bfa4",Vector2(.19,.31),.6,"bcb299"],
	"villa_wall":["spray_mortar",1.5,"8a8177","a99f93",Vector2(.19,.31),.28,"9a9085"],
	"fence_block":["spray_mortar",1.1,"a59d8d","c0b8a8",Vector2(.19,.31),.42,"b3ab9b"]}
const WARM := ["8a5c33","9c6b3c","7a4f2b","a5743f"]
var kind := "bulk"
var base_y := 2.73

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const PARK_CORNER_GRAINS := {"cement":["6b6961","8f897c","6e695e","8d8676","77736a","8a8474","8a8270","5d574a","8f8878"],
	"glazed":["4b5153","3f4547","454b4d","565c5d","3d4143","34383a","474b4c","393d3f","d9d5c8","cfcabb","e0dcd0","1d1f21","26282a","191b1d"],
	"painted":["1f2121","2c3546","1f3a57","3a3b3f","6f6a5c"],
	"wood":["4a372b","5a4535","4a3024","4f4438","9a7a55"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(PARK_CORNER_GRAINS,tint)
	if grained:
		return grained
	if COATS.has(tint):
		return wall_coat(COATS[tint])
	if tint=="glaze":
		var glaze := StandardMaterial3D.new()
		glaze.albedo_color = Color("294e78")
		glaze.roughness = .24
		glaze.metallic_specular = .62
		return glaze
	if tint=="dark_tin":
		var tin := ShaderMaterial.new()
		tin.shader = preload("res://shaders/RustSheet.gdshader")
		tin.set_shader_parameter("paint",Color("3a302a"))
		tin.set_shader_parameter("rust",Color("2b1f1a"))
		tin.set_shader_parameter("decay",-.35)
		return tin
	if tint.begins_with("old_slat_"):
		var slats := HareRowSkin.of(tint.trim_prefix("old_")) as ShaderMaterial
		slats.set_shader_parameter("rusty",1.)
		slats.set_shader_parameter("ground",base_y)
		slats.set_shader_parameter("eaten",1.)
		slats.set_shader_parameter("joint",(TILE_FRONT+TILE_WAY*2.595).dot(TILE_WAY))
		return slats
	return super.part_material(tint)

## 삼거리에 다섯 집을 세우고 걷는 경계를 edges 에 보탠다.
static func raise(town: Node3D,edges: PackedVector2Array,wood: Texture2D) -> void:
	for row: Array in [["bulk",Vector3.ZERO,Vector3.RIGHT],["checker",TILE_FRONT,TILE_WAY],["flank",Vector3(-11.7,2.86,-26.06),SIDE_WAY],
			["salon",TIP,ROAD_WAY],["steps",TIP,LANE_WAY],["villa",TIP+Vector3.DOWN*.22,ROAD_WAY]]:
		var house := new()
		var way: Vector3 = row[2]
		house.kind = row[0]
		house.base_y = row[1].y
		house.transform = Transform3D(Basis(way,Vector3.UP,Vector3(-way.z,0,way.x)),row[1])
		town.add_child(house)
		house.build(edges,wood)

func build(edges: PackedVector2Array,wood: Texture2D) -> void:
	name = "ParkCorner_"+kind
	timber = wood
	load_type()
	add_child(gear)
	call(kind)
	finish_parts()
	finish_tubes(pipes,14)
	gear.finish()
	for line: Array in {"checker":[[-9.7,-.4,.30],[-.4,5.52,.10]],"flank":[[.0,13.1,.06]],"salon":[[-19.15,.1,.36],[-31.8,-19.2,.30]],
			"steps":[[-.05,2.2,.1],[2.2,11.6,.9]]}.get(kind,[]):
		for x: float in [line[0],line[1]]:
			var p := to_global(Vector3(x,0,line[2]))
			edges.append(Vector2(p.x,p.z))

func at(x: float,y: float,z: float) -> Vector3:
	return Vector3(x,y,z)

## 곧게 선 살은 looking_at 으로 돌릴 수 없어 상자로 바로 놓는다.
func span(a: Vector3,b: Vector3,w: float,h: float,tint: String) -> void:
	if Vector2(b.x-a.x,b.z-a.z).length()<.002:
		piece((a+b)*.5,Vector3(w,absf(b.y-a.y),h),tint)
	else:
		super.span(a,b,w,h,tint)

## 자리마다 다른 색을 고르되 늘 같은 결과가 나온다.
static func pick(i: int,k: int,count: int) -> int:
	return absi(hash(Vector2i(i*7+3,k*13+5)))%count

## 앞면 좌표를 월드로
static func spot(origin: Vector3,way: Vector3,x: float,z: float) -> Vector2:
	return Vector2(origin.x+way.x*x-way.z*z,origin.z+way.z*x+way.x*z)

## 세운 다각 기둥. 벽과 윗면만 만든다.
func prism(points: Array,y0: float,y1: float,tint: String) -> void:
	var outline := PackedVector2Array(points)
	if Geometry2D.is_polygon_clockwise(outline):
		outline.reverse()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		var out := Vector3(b.y-a.y,0,a.x-b.x).normalized()
		var quad := [Vector3(a.x,y0,a.y),Vector3(b.x,y0,b.y),Vector3(b.x,y1,b.y),Vector3(a.x,y1,a.y)]
		facet(st,quad,out)
	var ids := Geometry2D.triangulate_polygon(outline)
	for i in range(0,ids.size(),3):
		var tri: Array = []
		for k in 3:
			tri.append(Vector3(outline[ids[i+k]].x,y1,outline[ids[i+k]].y))
		facet(st,tri,Vector3.UP)
	solid(st,tint)

## 볼록한 면 하나. 바깥 방향에 맞춰 감는 순서를 고른다.
func facet(st: SurfaceTool,quad: Array,out: Vector3) -> void:
	var turned := (quad[1]-quad[0] as Vector3).cross(quad[2]-quad[0]).dot(out)>0.
	for i in range(1,quad.size()-1):
		for k: int in ([0,i+1,i] if turned else [0,i,i+1]):
			st.set_normal(out)
			st.set_uv(Vector2(quad[k].x+quad[k].z,-quad[k].y))
			st.add_vertex(quad[k])

func solid(st: SurfaceTool,tint: String) -> void:
	var body := MeshInstance3D.new()
	body.mesh = st.commit()
	body.material_override = part_material(tint)
	add_child(body)

## 기와지붕 한 면. a-b 가 처마, d-c 가 용마루다.
func tiles(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tones: Array) -> void:
	var cols := roundi(a.distance_to(b)/.25)
	var rows := roundi((a.distance_to(d)+b.distance_to(c))*.5/.25)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := (b-a).cross(d-a).normalized()
	up *= signf(up.y)
	facet(st,[a-up*.05,b-up*.05,c-up*.05,d-up*.05],up)
	facet(st,[a-up*.09,b-up*.09,c-up*.09,d-up*.09],-up)
	solid(st,TIMBER)
	for i in cols:
		var s := (i+.5)/cols
		var low := a.lerp(b,s)
		var high := d.lerp(c,s)
		var climb := low.direction_to(high)
		var wide := (a.distance_to(b)*.5+d.distance_to(c)*.5)/cols
		var side := climb.cross(up).normalized()
		var step := low.distance_to(high)/rows
		var pan := Basis(side,up,side.cross(up)).rotated(side,.05 if side.cross(up).dot(climb)>0. else -.05)
		for k in rows:
			var tone: String = tones[pick(i,k,tones.size())]
			var p := low+climb*step*(k+.5)
			piece(p,Vector3(wide*.97,.022,step*1.07),tone,pan)
			piece(p+side*wide*.44+up*.03,Vector3(wide*.34,.045,step*1.05),tone,pan)
		tube(pipes,low+side*wide*.44+up*.022,.046,.035,tones[0],0.,PI*.5)
	span(d+up*.10,c+up*.10,.24,.20,tones[0])
	span(d+up*.22,c+up*.22,.15,.08,tones[1])
	span(a-up*.09,b-up*.09,.05,.12,TIMBER)

func gable(a: Vector3,b: Vector3,top: Vector3,out: Vector3,tint: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	facet(st,[a,b,top],out)
	solid(st,tint)

## 흑백 네모 타일
func checks(x0: float,x1: float,y0: float,y1: float,z: float) -> void:
	block(x0,x1,y0,y1,z-.03,z,"6b6961")
	var cols := roundi((x1-x0)/.158)
	var rows := roundi((y1-y0)/.158)
	var w := (x1-x0)/cols
	var h := (y1-y0)/rows
	for i in cols:
		for k in rows:
			var tone: String = (["d9d5c8","cfcabb","e0dcd0"] if (i+k)%2 else ["1d1f21","26282a","191b1d"])[pick(i,k,3)]
			if (i+k)%2 and k<3 and (i*5+k)%4==0:
				tone = "a9a08c"
			block(x0+w*i+.003,x0+w*(i+1)-.003,y0+h*k+.003,y0+h*(k+1)-.003,z,z+.007+.002*((i+2*k)%3),tone)

## 얇고 긴 돌을 가로로 쌓은 외장. 구멍은 [x0,x1,y0,y1] 로 비운다.
func ledger(x0: float,x1: float,y0: float,y1: float,hole: Array) -> void:
	var k := 0
	var y := y0
	while y<y1-.02:
		var h: float = minf([.062,.085,.052,.074][k%4],y1-y)
		var x := x0-.11*(k%3)
		var i := 0
		while x<x1:
			var w: float = [.24,.38,.17,.31,.46,.21][pick(i+3,k,6)]
			var a := maxf(x,x0)
			var b := minf(x+w,x1)
			for cut: Array in ([[a,b]] if hole.is_empty() or y+h<hole[2] or y>hole[3] else [[a,minf(b,hole[0])],[maxf(a,hole[1]),b]]):
				if cut[1]-cut[0]>.03:
					block(cut[0]+.002,cut[1]-.002,y+.002,y+h-.002,.0,.035+.012*pick(k,i,4),["cfc5b3","bfb4a0","d8cfbf","aca08c","c7b9a2","b7afa2"][pick(i,k,6)])
			x += w
			i += 1
		y += h
		k += 1

## 둥근 표지. 지름은 r*2, 기둥 앞에 단다.
func disc(p: Vector3,r: float,tint: String) -> void:
	tube(pipes,p,r,.012,"dadbd6",0.,PI*.5)
	tube(pipes,p+Vector3.BACK*.007,r*.92,.008,tint,0.,PI*.5)

func bulk() -> void:
	var tile := func(x: float,z: float) -> Vector2: return spot(TILE_FRONT,TILE_WAY,x,z)
	var road := func(x: float,z: float) -> Vector2: return spot(TIP,ROAD_WAY,x,z)
	var lane := func(x: float,z: float) -> Vector2: return spot(TIP,LANE_WAY,x,z)
	const GREY := ["4b5153","3f4547","565c5d","454b4d"]
	# 바둑무늬 가게. 앞쪽 3 m 는 평지붕, 뒤는 기와지붕
	var side_a := Vector2(-11.7,-26.06)
	var side_b := side_a+Vector2(.2819,-.9594)*3.
	var back := Vector2(-15.77,-31.23)
	prism([tile.call(-.4,0),side_a,side_b,back],2.2,9.73,"old_white")
	var far_e := Vector2(-8.0,-38.62)
	var far_m := Vector2(-10.0,-41.2)
	var far_w := Vector2(-13.73,-43.55)
	prism([side_b,far_e,far_m,back],2.2,8.1,"sand_wall")
	prism([tile.call(-4.6,0),tile.call(-.4,0),back,far_m,far_w],2.2,8.1,"moss_wall")
	prism([tile.call(-4.6,0),tile.call(-.38,0),tile.call(-.38,-.22),tile.call(-4.6,-.22)],8.0,9.0,"moss_wall")
	var r0 := Vector3(back.x,9.35,back.y)
	var r1 := Vector3(far_m.x,9.35,far_m.y)
	var out_e := Vector3(.9594,0,.2819)*.45
	tiles(Vector3(side_b.x,8.0,side_b.y)+out_e,Vector3(far_e.x,8.0,far_e.y)+out_e,r1,r0,GREY)
	var w0: Vector2 = tile.call(-4.6,-.25)
	var front_top: Vector2 = tile.call(-.5,-.25)
	var out_w := Vector3(-.91,0,-.414)*.4
	tiles(Vector3(w0.x,8.0,w0.y)+out_w,Vector3(far_w.x,8.0,far_w.y)+out_w,r1,Vector3(front_top.x,9.0,front_top.y),GREY)
	gable(Vector3(far_e.x,8.0,far_e.y),Vector3(far_w.x,8.0,far_w.y),r1,Vector3(.4,0,-.9),"sand_wall")
	# 1층을 비운 흰 집
	prism([tile.call(-9.65,0),tile.call(-4.62,0),tile.call(-4.62,-6.5),tile.call(-9.65,-6.5)],5.35,8.75,"old_white")
	prism([tile.call(-9.65,0),tile.call(-9.45,0),tile.call(-9.45,-6.3),tile.call(-9.65,-6.3)],2.2,5.4,"old_white")
	prism([tile.call(-9.6,-4.6),tile.call(-4.7,-4.6),tile.call(-4.7,-4.8),tile.call(-9.6,-4.8)],2.2,5.4,"clean_white")
	prism([tile.call(-9.45,.02),tile.call(-4.62,.02),tile.call(-4.62,-4.6),tile.call(-9.45,-4.6)],2.2,2.86,"apron")
	# 두 길 사이의 흰 가게. 문간은 안으로 들어가 있다.
	prism([road.call(0,0),lane.call(6.2,0),road.call(-7.8,-7.),road.call(-7.8,0),road.call(-2.95,0),road.call(-2.95,-.85),road.call(-.45,-.85),road.call(-.45,0)],2.2,5.24,"cream_coat")
	prism([road.call(0,0),lane.call(6.2,0),road.call(-7.8,-7.),road.call(-7.8,0)],5.22,8.24,"clean_white")
	prism([road.call(-7.8,0),road.call(-7.8,-7.),road.call(-11.45,-7.),road.call(-11.45,0)],2.2,7.75,"clean_white")
	roof(road,-11.6,-7.82,7.7,9.0,GREY)
	# 낡은 나무집
	prism([road.call(-11.5,0),road.call(-11.5,-7.4),road.call(-19.15,-7.4),road.call(-19.15,0)],2.2,7.8,"dark_tin")
	roof(road,-19.4,-11.5,7.72,9.2,["3d4143","34383a","474b4c","393d3f"])
	for x: float in [-19.15,-11.5]:
		var a: Vector2 = road.call(x,0)
		var b: Vector2 = road.call(x,-7.4)
		var m: Vector2 = road.call(x,-3.7)
		gable(Vector3(a.x,7.8,a.y),Vector3(b.x,7.8,b.y),Vector3(m.x,9.2,m.y),(1. if x> -15. else -1.)*ROAD_WAY,"dark_tin")
	# 골목 쪽 붉은 벽돌집
	prism([lane.call(6.22,0),lane.call(11.6,0),lane.call(11.6,-5.2),lane.call(6.22,-5.2)],2.2,8.2,"tile_744537")
	# 저택 몸채 둘
	prism([road.call(-24.2,-4.5),road.call(-19.9,-4.5),road.call(-19.9,-12.),road.call(-30.2,-12.),road.call(-30.2,-5.6),road.call(-24.2,-5.6)],2.2,7.6,"villa_wall")
	prism([road.call(-30.2,-3.9),road.call(-24.2,-3.9),road.call(-24.2,-5.7),road.call(-30.2,-5.7)],2.2,7.4,"villa_wall")
	villa_roof(road,-30.6,-19.5,-3.9,-12.4,7.55,9.6,GREY)
	villa_roof(road,-30.6,-23.8,-3.2,-7.4,7.35,8.75,GREY)
	var a: Vector2 = road.call(-30.2,-3.9)
	var b: Vector2 = road.call(-24.2,-3.9)
	var m: Vector2 = road.call(-27.2,-3.9)
	var out := Vector3(-ROAD_WAY.z,0,ROAD_WAY.x)
	gable(Vector3(a.x,7.3,a.y),Vector3(b.x,7.3,b.y),Vector3(m.x,8.6,m.y),out,"villa_wall")
	a = road.call(-30.2,-4.5)
	b = road.call(-19.9,-4.5)
	m = road.call(-25.05,-4.5)
	gable(Vector3(a.x,7.5,a.y),Vector3(b.x,7.5,b.y),Vector3(m.x,9.5,m.y),out,"villa_wall")
	# 길과 집 사이의 시멘트 바닥
	for row: Array in [[road,-19.2,.25,1.02,.0,2.75,2.86],[lane,-.2,11.7,1.02,.0,2.78,2.875]]:
		var place: Callable = row[0]
		var count := ceili((row[2]-row[1])/1.6)
		for i in count:
			var x0 := lerpf(row[1],row[2],float(i)/count)
			var x1 := lerpf(row[1],row[2],float(i+1)/count)-.012
			var top := lerpf(row[5],row[6],clampf(x1/8.,0.,1.)) if place==lane else lerpf(2.86,2.74,clampf(-x1/19.,0.,1.))
			prism([place.call(x0,.0),place.call(x1,.0),place.call(x1,row[3]),place.call(x0,row[3])],2.2,top,"apron")

## 용마루가 길과 나란한 맞배지붕
func roof(place: Callable,x0: float,x1: float,low: float,high: float,tones: Array) -> void:
	var p := func(x: float,z: float,y: float) -> Vector3:
		var q: Vector2 = place.call(x,z)
		return Vector3(q.x,y,q.y)
	tiles(p.call(x0,.5,low-.1),p.call(x1,.5,low-.1),p.call(x1,-3.6,high),p.call(x0,-3.6,high),tones)
	tiles(p.call(x1,-7.8,low-.1),p.call(x0,-7.8,low-.1),p.call(x0,-3.6,high),p.call(x1,-3.6,high),tones)

## 박공이 길을 보는 지붕
func villa_roof(place: Callable,x0: float,x1: float,z0: float,z1: float,low: float,high: float,tones: Array) -> void:
	var p := func(x: float,z: float,y: float) -> Vector3:
		var q: Vector2 = place.call(x,z)
		return Vector3(q.x,y,q.y)
	var mid := (x0+x1)*.5
	tiles(p.call(x1,z0,low),p.call(x1,z1,low),p.call(mid,z1,high),p.call(mid,z0,high),tones)
	tiles(p.call(x0,z1,low),p.call(x0,z0,low),p.call(mid,z0,high),p.call(mid,z1,high),tones)
	for x: float in [x0,x1]:
		span(p.call(x,z0+.03,low-.12),p.call(mid,z0+.03,high-.12),.05,.18,"8f897d")
		for k in 5:
			var t := .1+.2*k
			var q: Vector3 = p.call(lerpf(x,mid,t),z0-.35,lerpf(low,high,t)-.28)
			piece(q,Vector3(.12,.14,.75),"a69f91",Basis(ROAD_WAY,Vector3.UP,Vector3(-ROAD_WAY.z,0,ROAD_WAY.x)))

## 모퉁이 앞 시멘트 바닥과 네모난 쇠 뚜껑. 점은 월드 (x, z)다.
func corner_apron() -> void:
	var flat := func(row: Array,top: float,tint: String) -> void:
		var points := []
		for q: Array in row:
			var p := to_local(Vector3(q[0],base_y,q[1]))
			points.append(Vector2(p.x,p.z))
		prism(points,top-.05,top,tint)
	flat.call([[-14.60,-26.02],[-13.60,-25.42],[-13.20,-26.30],[-14.05,-27.06]],.036,"apron")
	flat.call([[-14.05,-27.06],[-13.20,-26.30],[-12.45,-25.48],[-11.74,-26.04]],.034,"apron")
	flat.call([[-12.45,-25.48],[-11.02,-25.26],[-11.10,-25.75],[-11.74,-26.04]],.034,"apron")
	flat.call([[-14.40,-26.06],[-13.64,-25.60],[-13.40,-26.34],[-14.02,-26.82]],.042,"55392d")
	for i in 11:
		var t := (i+.7)/11.4
		var a := Vector2(-14.40,-26.06).lerp(Vector2(-14.02,-26.82),t)
		var b := Vector2(-13.64,-25.60).lerp(Vector2(-13.40,-26.34),t)
		span(to_local(Vector3(lerpf(a.x,b.x,.05),base_y+.044,lerpf(a.y,b.y,.05))),to_local(Vector3(lerpf(a.x,b.x,.95),base_y+.044,lerpf(a.y,b.y,.95))),.014,.006,"3a2821")

## 유약을 바른 짙은 파란 기와 차양. 네 줄을 겹쳐 가파르게 내리고 아래 끝은 물결로 처진다.
func glazed_awning(x0: float,x1: float,high: float,low: float,reach: float) -> void:
	const ROWS := 4
	const PITCH := .218
	const STEPS := 8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fall := Vector3(0,low-high,reach)
	var out := Vector3(0,reach,high-low).normalized()
	var count := roundi((x1-x0)/PITCH)
	var wave := func(i: int) -> float:
		var u := fposmod(float(i)/STEPS,1.)
		return .030*pow(absf(2.*u-1.),1.7)
	for k in ROWS:
		var top := at(0,high,.05)+fall*(float(k)/ROWS)+out*.004
		var foot := at(0,high,.05)+fall*((k+1.)/ROWS)+out*.044
		for i in count*STEPS:
			var a := x0+(x1-x0)*i/(count*STEPS)
			var b := x0+(x1-x0)*(i+1)/(count*STEPS)
			var u: float = wave.call(i)
			var v: float = wave.call(i+1)
			# 가운데가 처진 골이라 아래 끝도 물결로 내려온다.
			var sag := fall.normalized()*(.034-u)
			var sag_b := fall.normalized()*(.034-v)
			var pick_up := out*u
			var pick_b := out*v
			var bend := (out-Vector3.RIGHT*(v-u)/(b-a)).normalized()
			facet(st,[top+Vector3.RIGHT*a+pick_up,top+Vector3.RIGHT*b+pick_b,foot+Vector3.RIGHT*b+pick_b+sag_b,foot+Vector3.RIGHT*a+pick_up+sag],bend)
			facet(st,[foot+Vector3.RIGHT*a+pick_up+sag,foot+Vector3.RIGHT*b+pick_b+sag_b,foot+Vector3.RIGHT*b+sag_b-out*.03,foot+Vector3.RIGHT*a+sag-out*.03],Vector3(0,-.6,.8))
	solid(st,"glaze")
	# 양 끝의 넓은 테두리와 세모난 옆판, 밑을 막은 널
	var tilt := Basis(Vector3.RIGHT,atan2(high-low,reach))
	piece(at((x0+x1)*.5,(high+low)*.5-.02,.05+reach*.5-.03),Vector3(x1-x0,.03,fall.length()),"1f3a57",tilt)
	for x: float in [x0,x1]:
		piece(at(x,(high+low)*.5,.05+reach*.5)+out*.05,Vector3(.10,.03,fall.length()+.04),"glaze",tilt)
		var side := SurfaceTool.new()
		side.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s: float in [-1.,1.]:
			var e := x+.02*s
			facet(side,[at(e,high,.0),at(e,high,.06),at(e,low-.02,reach+.06),at(e,low-.02,.0)],Vector3.RIGHT*s)
		solid(side,"24425f")
	block(x0,x1,low-.05,low-.02,.0,reach+.05,"3a4a55")

func checker() -> void:
	# 바둑무늬 타일 가게
	block(-.42,-.27,.0,3.5,.0,.24,"33454a")
	checks(-.25,1.0,.06,2.96,.03)
	checks(4.18,5.44,.06,2.96,.03)
	block(-.25,5.46,-.2,.06,.0,.06,"8a8172")
	tube(pipes,at(.37,1.86,.05),.20,.012,"1d1f21",0.,PI*.5)
	tube(pipes,at(.37,1.86,.057),.17,.010,"d9d5c8",0.,PI*.5)
	letter("凪",at(.37,1.86,.068),.22,"26282a")
	block(1.0,4.18,.03,2.72,.0,.035,"old_slat_9c8f69")
	block(2.56,2.63,.03,2.72,.035,.075,"8b6a45")
	for x: float in [1.02,4.16]:
		block(x-.035,x+.035,.0,2.75,.0,.07,"7f7763")
	block(1.0,4.18,2.62,2.80,.0,.12,"6f6a5b")
	# 바랜 푸른 기와를 얹은 차양
	glazed_awning(-.50,5.60,3.60,2.70,.50)
	block(-.52,5.62,3.60,3.66,.0,.12,"glaze")
	corner_apron()
	# 2층의 낡은 나무 창과 처진 커튼
	block(.40,4.20,3.62,5.66,.0,.05,"4a372b")
	for i in 5:
		var x := .46+.74*i
		for row: Array in [[3.70,4.82],[4.90,5.58]]:
			block(x+.02,x+.70,row[0],row[1],.05,.06,"lace" if row[0]<4. or i%2 else "59625f")
		block(x-.03,x+.03,3.62,5.66,.05,.10,"5a4535")
	for y: float in [3.66,4.26,4.86,5.62]:
		block(.40,4.20,y-.03,y+.03,.05,.11,"5a4535")
	block(.30,4.30,3.54,3.63,.0,.17,"4a372b")
	piece(at(2.25,3.74,.16),Vector3(.95,.24,.05),"6b4936",Basis(Vector3.BACK,-.06))
	piece(at(3.35,3.70,.15),Vector3(.7,.15,.05),"7a5a42",Basis(Vector3.BACK,.05))
	# 처마 띠
	block(-.44,5.50,6.12,7.02,-.3,.20,"old_white")
	block(-.48,5.54,7.02,7.10,-3.,.24,"6e695e")
	block(-.44,5.50,6.04,6.12,.0,.24,"9c9484")
	for x: float in [-.1,5.28]:
		block(x-.16,x+.16,3.5,6.1,.0,.05,"old_white")
	gear.pipe([at(-.33,6.0,.10),at(-.33,3.7,.10),at(-.33,.1,.16)],.035,"4d4a43")
	gear.put("mouth_meters_three",Transform3D(Basis(),at(5.30,3.9,.06)))
	# 전봇대에 단 표지. 앞은 우회전, 옆은 진입 금지와 어린이
	var post := Vector3(-12.46,0,-25.63)
	var p := to_local(Vector3(post.x,2.74,post.z))
	disc(p+Vector3(-.12,4.08,.24),.31,"1f62ab")
	span(p+Vector3(-.20,3.95,.262),p+Vector3(-.13,4.13,.262),.012,.07,"e8eae6")
	span(p+Vector3(-.13,4.13,.262),p+Vector3(.02,4.16,.262),.012,.07,"e8eae6")
	for s: float in [-1.,1.]:
		span(p+Vector3(.05,4.17,.264),p+Vector3(-.05,4.17+.09*s,.264),.012,.05,"e8eae6")
	var turn := Basis(Vector3.UP,.62)
	for row: Array in [[4.10,"no"],[3.15,"child"]]:
		var c := p+turn*Vector3(.52,row[0],.30)
		if row[1]=="no":
			# 큰길 쪽 차가 보도록 비스듬히 돌아가 있다.
			var away := Basis(Vector3.UP,-.72)
			for ring: Array in [[.31,.012,0.,"dadbd6"],[.285,.008,.007,"b32a26"]]:
				tube(pipes,c,ring[0],ring[1],ring[3],0.,PI*.5)
				var last: int = pipes[ring[3]].size()-1
				pipes[ring[3]][last] = Transform3D(away*pipes[ring[3]][last].basis,c+away*Vector3(0,0,ring[2]))
			piece(c+away*Vector3(0,0,.014),Vector3(.40,.09,.006),"e8eae6",away)
			piece(c+Vector3.DOWN*.40,Vector3(.30,.13,.008),"d5d6d0",away)
		else:
			piece(c,Vector3(.46,.46,.012),"25262a",Basis(Vector3.BACK,PI*.25))
			piece(c+Vector3.BACK*.007,Vector3(.42,.42,.008),"dda529",Basis(Vector3.BACK,PI*.25))
			for s: float in [-1.,1.]:
				var q := c+Vector3(.075*s,-.02,.014)
				tube(pipes,q+Vector3.UP*.13,.034,.008,"25262a",0.,PI*.5)
				piece(q+Vector3.UP*.03,Vector3(.07,.13,.008),"25262a")
				for leg: float in [-1.,1.]:
					span(q+Vector3.DOWN*.03,q+Vector3(.045*leg,-.15,0),.008,.028,"25262a")
	for y: float in [3.15,4.10]:
		tube(pipes,p+Vector3(.30,y,.02),.018,.62,"8a8c88",PI*.5)
	# 전봇대 밑의 노랑 검정 띠
	for k in 7:
		tube(pipes,p+Vector3.UP*(.32+.12*k),.196-.001*k,.12,"c39a2b" if k%2 else "2b2a27")
	# 식당. 앞벽이 조금 나와 있고 위는 풀빛 모르타르
	const P := "pink_wall"
	const Z := .22
	block(-4.58,-4.10,-.2,3.05,.0,Z,P)
	block(-3.32,-2.18,-.2,2.45,.0,Z,P)
	block(-1.52,-.44,-.2,2.45,.0,Z,P)
	block(-.62,-.44,2.45,3.05,.0,Z,P)
	block(-4.10,-3.32,2.18,3.05,.0,Z,P)
	block(-3.32,-3.2,2.45,3.05,.0,Z,P)
	block(-3.2,-.62,2.45,3.05,.0,.02,P)
	block(-3.2,-.62,3.02,3.05,.0,Z,P)
	block(-3.34,-.42,2.43,2.50,.0,Z+.04,"4a3a30")
	block(-4.62,-.40,3.05,3.18,.0,Z+.05,P)
	block(-4.64,-.38,3.18,3.30,.0,Z+.14,"a08a72")
	block(-4.66,-.36,3.30,3.34,.0,Z+.17,"6d6354")
	# 노란 나무 문
	block(-4.08,-3.34,-.05,2.16,.0,.10,"5a3a1f")
	for i in 5:
		block(-4.02+.128*i,-3.90+.128*i,.0,2.10,.10,.125,["b9782f","c4853a","b0702a","bd7d34","a96a28"][i])
	for i in 3:
		for k in 4:
			block(-3.92+.17*i,-3.83+.17*i,1.0+.24*k,1.09+.24*k,.125,.131,"33251a")
	pole(-3.98,.85,1.45,.17,.014,"6b4a2a")
	piece(at(-3.71,2.24,Z+.04),Vector3(.72,.20,.05),"8a5a2c")
	letter("なぎ灯",at(-3.71,2.24,Z+.07),.16,"2a1d14")
	# 갈색 쇠문
	block(-2.18,-1.52,-.05,2.40,.0,.06,"4f4438")
	block(-2.12,-1.58,.02,2.12,.06,.09,"6d6250")
	block(-2.04,-1.66,1.12,2.0,.09,.096,"3a4240")
	for k in 6:
		block(-2.02,-1.68,.24+.04*k,.262+.04*k,.09,.10,"55493b")
	block(-2.04,-1.80,1.24,1.44,.097,.101,"d8b73a")
	block(-1.98,-1.72,.96,1.02,.09,.12,"9a9486")
	block(-2.18,-1.52,2.18,2.26,.0,.16,"c08a42")
	# 문 옆의 세로 살과 타원 간판
	for i in 7:
		block(-1.34+.10*i,-1.29+.10*i,.10,1.78,Z+.03,Z+.07,["a5702f","b57d38","99652a"][i%3])
	for y: float in [.35,.9,1.5]:
		block(-1.36,-.66,y-.03,y+.03,Z,Z+.03,"8a5a26")
	piece(at(-1.0,2.10,Z+.03),Vector3(.86,.30,.04),"b9b0a0")
	for s: float in [-1.,1.]:
		tube(pipes,at(-1.0+.43*s,2.10,Z+.03),.15,.04,"b9b0a0",0.,PI*.5)
	letter("小料理 なぎ灯",at(-1.0,2.10,Z+.055),.145,"2a2723")
	for i in 3:
		tube(pipes,at(-2.05+.28*i,2.99,.10),.075,.07,"3f3a33")
		tube(pipes,at(-2.05+.28*i,2.952,.10),.058,.006,"cfc6ae")
	gear.pipe([at(-1.45,.30,Z+.03),at(-1.45,.08,Z+.09),at(-1.75,.02,Z+.2)],.012,"2f62a8",false)
	# 식당 위층: 창과 검은 쇠난간
	sash(-3.55,-1.15,4.05,5.35,.02,["천","천","59625f","천"],"6f6a5c")
	block(-3.7,-1.0,5.42,5.50,.0,.22,"6b6553")
	for k in 17:
		var x := -3.6+.155*k
		span(at(x,3.86,.10),at(x,4.02,.40),.016,.016,IRON)
		span(at(x,4.02,.40),at(x,4.72,.44),.016,.016,IRON)
	for row: Array in [[3.86,.10],[4.02,.40],[4.72,.44]]:
		bar(-3.65,-1.05,row[0],row[1],.017,IRON)
	block(-4.60,-.40,3.42,3.50,.0,.05,"77745f")
	for y: float in [6.24,6.30]:
		block(-4.64,-.38,y-.04,y,-.25,.12,"6d6a58")
	gear.pipe([at(-.52,6.1,.06),at(-.52,3.4,.06)],.03,"5f5a4c")
	gear.pipe([at(-4.63,6.0,.10),at(-4.63,3.3,.10),at(-4.63,3.0,.28),at(-4.63,.05,.28)],.045,"8d8a7c")
	# 1층을 비운 흰 집
	block(-9.68,-4.66,2.56,3.02,-.02,.04,"clean_white")
	block(-9.72,-4.62,6.02,6.12,-6.5,.16,"8a8474")
	sash(-8.55,-6.35,3.62,4.86,.02,["천","59625f","천"],"8e8a7d")
	block(-8.75,-6.15,4.98,5.04,.0,.42,"7d6a55")
	balustrade(-8.95,-5.95,3.34,3.86,.48,.11,"2f2c29")
	for x: float in [-8.95,-7.45,-5.95]:
		block(x-.02,x+.02,3.32,3.36,.0,.48,"6d4330")
		span(at(x,3.02,.03),at(x,3.32,.42),.03,.03,"6d4330")
	block(-8.95,-5.95,3.30,3.33,.05,.46,"5b3b2b")
	span(at(-6.3,4.86,.45),at(-5.5,5.5,.12),.05,.10,"b9b8b0")
	for i in 7:
		block(-9.40+.68*i,-8.74+.68*i,.02,.135,.03,.55,"worn_plate")
	gear.put("boxes",Transform3D(Basis(Vector3.UP,.3).scaled(Vector3.ONE*.8),at(-8.6,.13,-3.9)))
	gear.put("mouth_bike_old",Transform3D(Basis(Vector3.UP,.12),at(-6.2,.13,-3.4)))
	# 가게 앞 녹슨 덮개
	for i in 6:
		block(-.30+.90*i,.56+.90*i,.0,.030,.16,.56,"worn_plate")

func flank() -> void:
	# 교실 골목 쪽 옆벽. 앞은 흰 회칠, 뒤는 때 탄 모르타르
	checks(.05,1.25,-.02,2.6,.03)
	block(.0,13.0,-.35,.32,.0,.045,"857b68")
	block(2.96,3.10,.3,6.8,.0,.06,"8b806c")
	for row: Array in [[.55,2.35,3.75,5.45],[4.6,6.1,3.45,4.7],[8.6,10.2,3.45,4.7]]:
		var x0: float = row[0]
		var x1: float = row[1]
		block(x0-.07,x1+.07,row[2]-.07,row[3]+.07,.0,.05,"5a4535")
		block(x0,x1,row[2],row[3],.05,.056,"lace")
		var n := roundi((x1-x0)/.30)
		for i in n+1:
			var x := lerpf(x0,x1,float(i)/n)
			block(x-.018,x+.018,row[2],row[3],.056,.085,"5a4535")
		for k in 5:
			var y := lerpf(row[2],row[3],k/4.)
			block(x0,x1,y-.018,y+.018,.056,.085,"5a4535")
		block(x0-.14,x1+.14,row[3]+.10,row[3]+.15,.0,.30,"6d6252")
	# 교실 문
	block(2.72,4.47,-.05,2.12,.0,.06,"4a372b")
	for i in 2:
		var x0 := 2.80+.80*i
		block(x0,x0+.79,.03,2.04,.06,.075+.02*i,"6b4c37")
		block(x0+.07,x0+.72,.62,1.96,.075+.02*i,.081+.02*i,"b9b8ae")
		for k in 6:
			block(x0+.08+.115*k,x0+.10+.115*k,.62,1.96,.081+.02*i,.10+.02*i,"5a4030")
		for k in 4:
			block(x0+.07,x0+.72,.70+.36*k,.72+.36*k,.081+.02*i,.098+.02*i,"5a4030")
	# 아래층 살창 둘
	for row: Array in [[5.15,6.65],[7.55,8.95],[10.2,11.7]]:
		sash(row[0],row[1],.95,2.0,.02,["천","59625f"],"6f6455")
		for k in ceili((row[1]-row[0])/.085):
			block(row[0]+.085*k,row[0]+.022+.085*k,.88,2.06,.13,.15,"6a5847")
		for y: float in [.92,1.5,2.04]:
			block(row[0]-.04,row[1]+.04,y-.02,y+.02,.11,.135,"5b4a3b")
		block(row[0]-.12,row[1]+.12,2.18,2.22,.0,.34,"77694f")
	gear.put("mouth_ac_rust",Transform3D(Basis(),at(6.95,2.62,.05)))
	gear.put("ac_bracket",Transform3D(Basis(),at(10.75,2.75,.05)),"d3cbb8")
	gear.put("mouth_ac_big",Transform3D(Basis(),at(1.95,.0,.10)),"d9d6cb")
	block(1.42,2.50,-.1,.0,.05,.55,"9b9383")
	gear.put("meter_box",Transform3D(Basis(),at(1.55,1.75,.02)))
	gear.put("mouth_meters_dark",Transform3D(Basis(),at(2.55,1.65,.03)))
	gear.pipe([at(6.9,2.7,.08),at(6.75,2.4,.08),at(6.75,.2,.08)],.022,"b9b09b")
	gear.pipe([at(4.52,5.2,.08),at(4.52,.05,.08)],.042,"7b6f5c")
	gear.pipe([at(1.4,6.7,.10),at(1.4,2.72,.10)],.03,"8d3f2f")
	bar(3.1,12.6,2.86,.05,.016,"3c3a35")
	bar(.1,12.6,3.02,.05,.012,"3c3a35")

func salon() -> void:
	# 흰 가게. 띠 아래는 쌓은 돌결, 문간 옆은 주황 기둥
	const O := "orange_wall"
	const BLACK := "1f2121"
	ledger(-7.30,-2.95,-.02,2.42,[-5.98,-3.42,.10,2.38])
	block(-7.34,.10,2.42,3.02,.0,.10,O)
	block(-.45,.10,-.1,2.42,-.55,.10,O)
	block(-7.36,.12,3.02,3.10,.0,.14,"6d4a34")
	block(-7.8,.02,-.12,.03,.0,.12,"8f8878")
	# 검은 틀 접이창
	block(-5.96,-3.44,.10,2.36,.01,.03,"pane")
	block(-5.90,-3.50,.16,.62,.03,.036,"6b6359")
	for i in 6:
		block(-5.80+.38*i,-5.52+.38*i,.62,1.02,.03,.034,["8b6a4a","4f463f","a08862"][i%3])
	for i in 5:
		var x := -5.96+.63*i
		block(x-.045,x+.045,.08,2.40,.02,.11,BLACK)
	for y: float in [.12,2.0,2.36]:
		block(-5.98,-3.42,y-.045,y+.045,.02,.10,BLACK)
	for x: float in [-5.02,-3.76]:
		block(x-.20,x+.20,.95,1.72,.04,.12,BLACK)
		block(x-.15,x+.15,1.0,1.67,.12,.125,"6f8794")
	tube(pipes,at(-3.19,2.12,.10),.10,.10,"d9d9d4")
	block(-7.05,-6.65,2.06,2.12,.04,.14,"3a3633")
	# 안으로 들어간 문간
	block(-2.95,-.45,-.05,.06,-.85,.12,"8d877b")
	block(-2.82,-1.46,.06,2.30,-.85,-.80,BLACK)
	for row: Array in [[-2.76,-2.30],[-2.22,-1.52]]:
		block(row[0],row[1],.14,1.98,-.80,-.79,"pane")
		block(row[0],row[1],2.04,2.26,-.80,-.79,"pane")
	block(-2.18,-1.56,1.34,1.40,-.79,-.785,"d6d8d4")
	block(-1.62,-1.57,.85,1.55,-.79,-.72,"b9bbb8")
	for y: float in [.62,1.35]:
		block(-1.06,-.90,y,y+.52,-.85,-.83,"3a4448")
	tube(pipes,at(-.98,2.12,-.80),.12,.05,"3a3633",PI*.5)
	block(-2.45,-1.42,.06,.085,-.72,.05,"3f4a4c")
	for i in 5:
		block(-2.80+.46*i,-2.36+.46*i,-.04,.05,.12,.62,["7c7a75","86847e","73716c"][i%3])
	gear.put("mouth_menu_chalk_a",Transform3D(Basis(Vector3.UP,-.35),at(-1.12,.06,-.25)))
	gear.put("mouth_twin_posts",Transform3D(Basis(Vector3.UP,.2).scaled(Vector3(.45,.42,.45)),at(-.75,.06,-.42)),"2a2b2c")
	letter("hair",at(-2.42,2.74,.115),.24,"e9e4d8")
	letter("Minamo",at(-1.62,2.74,.115),.33,"b23a48")
	for x: float in [-2.55,-.85]:
		tube(pipes,at(x,3.02,.26),.012,.34,"dcdcd6",0.,PI*.5)
		tube(pipes,at(x+.06,2.99,.42),.055,.16,"dcdcd6",PI*.35)
	# 2층 검은 틀 창 둘과 처마 띠
	for row: Array in [[-4.62,-3.10],[-2.90,-1.32]]:
		block(row[0],row[1],3.16,4.60,.0,.05,"4a3024")
		block(row[0]+.06,row[1]-.06,3.22,4.54,.05,.056,"pane")
		block(row[0]+.06,row[1]-.06,4.02,4.54,.056,.062,"9aa3a4")
		for k in 7:
			block(row[0]+.06,row[1]-.06,4.05+.07*k,4.056+.07*k,.062,.066,"7d8688")
	block(-7.32,.14,4.68,5.52,-.2,.16,"clean_white")
	block(-7.34,.16,5.52,5.58,-.6,.20,"8f897c")
	block(-.92,.12,3.10,4.68,.0,.12,"clean_white")
	block(-7.32,.14,4.66,4.70,.0,.18,"b9b2a3")
	block(-6.6,-6.0,5.58,5.62,-1.2,-.6,"8f897c")
	gear.put("lane_antenna",Transform3D(Basis(),at(-4.4,5.44,-2.6)))
	# 붉은 벽돌 기둥
	block(-7.82,-7.32,-.1,5.85,.0,.36,"tile_744537")
	block(-7.86,-7.28,5.85,5.95,-.1,.42,"6b3a30")
	# 이어진 채: 크림 벽, 주황 띠, 검은 창
	block(-11.45,-7.82,-.05,2.42,.0,.05,"cream_coat")
	block(-11.47,-7.82,2.42,2.86,.0,.10,O)
	block(-11.47,-7.82,2.86,2.92,.0,.13,"6d4a34")
	block(-11.45,-11.25,-.05,2.42,.0,.10,O)
	block(-10.95,-8.15,.12,2.32,.05,.08,"pane")
	for i in 6:
		var x := -10.95+.56*i
		block(x-.04,x+.04,.10,2.34,.06,.14,BLACK)
		if i<5:
			block(x+.06,x+.44,1.0,2.24,.08,.09,["8f8b7f","6a6a64","a39e90"][i%3])
	for y: float in [.12,2.32]:
		block(-10.98,-8.12,y-.04,y+.04,.06,.14,BLACK)
	block(-10.35,-8.95,3.30,4.36,.0,.05,"4a3024")
	block(-10.29,-9.01,3.36,4.30,.05,.056,"4a4550")
	gear.put("mouth_ac_eave",Transform3D(Basis(),at(-8.45,4.05,.02)))
	old_house()
	# 문간 앞 턱과 도랑 덮개
	for i in 8:
		block(-7.7+.62*i,-7.1+.62*i,-.09,-.03,.62,.90,["5d5b56","6a6862"][i%2])

func old_house() -> void:
	const X0 := -19.15
	const X1 := -11.55
	const T := "3b2c23"
	# 1층은 시멘트 벽과 유리문, 위층은 검은 널
	block(X0,X1,-.25,2.42,.0,.04,"sand_wall")
	block(X0,X1,2.62,4.95,.0,.05,"char_board")
	for k in 18:
		block(X0+.2+.42*k,X0+.225+.42*k,2.62,4.95,.05,.068,"2a2522")
	# 층 사이 눈썹지붕
	piece(at((X0+X1)*.5,2.60,.34),Vector3(X1-X0+.1,.04,.78),"3f3a36",Basis(Vector3.RIGHT,.36))
	for k in 26:
		piece(at(X0+.1+.30*k,2.63,.34),Vector3(.035,.045,.78),"4d4742",Basis(Vector3.RIGHT,.36))
	block(X0-.05,X1+.05,2.42,2.50,.66,.72,T)
	sash(-17.62,-14.55,3.08,4.28,.06,["8b9698","천","7a8486","8b9698"],ALU)
	block(-17.75,-14.42,2.96,3.02,.05,.20,ALU)
	sash(-13.7,-12.1,3.15,4.2,.06,["59625f","천"],"55463a")
	# 왼쪽 모서리: 대발, 접시 안테나, 배수관, 바랜 차양
	reed(-19.05,-18.25,3.30,4.45,.10,0.,WARM)
	for x: float in [-18.75,-17.95]:
		gear.put("dish",Transform3D(Basis(Vector3.UP,-.25).scaled(Vector3.ONE*1.05),at(x,2.78,.16)),"d5d3cb")
	gear.pipe([at(-19.05,4.9,.45),at(-19.05,4.6,.12),at(-19.05,.1,.12)],.05,"cbc5b6")
	bar(X0-.2,X1,4.86,.56,.05,"cbc5b6")
	piece(at(-18.45,2.18,.42),Vector3(1.42,.02,.78),"6f6262",Basis(Vector3.RIGHT,.46))
	for k in 12:
		block(-19.14+.115*k,-19.04+.115*k,1.88+.02*(k%2),2.02,.76,.775,"62565a")
	block(-19.0,-18.1,1.16,1.86,.04,.07,"clean_white")
	block(-18.94,-18.5,1.22,1.8,.07,.075,"4a5552")
	block(-19.10,-18.05,.35,1.10,.05,.075,T)
	for k in 6:
		block(-19.10,-18.05,.40+.12*k,.47+.12*k,.075,.10,"4a382c")
	checks(-19.12,-18.05,-.12,.34,.05)
	for k in 5:
		for i in 2:
			block(-18.18+.40*i-.05*(k%2),-17.80+.40*i-.05*(k%2),-.08+.195*k,.108+.195*k,.62,.76,["a39d8e","969081","aca697"][(i+k)%3])
	# 문과 유리문
	for row: Array in [[-17.85,-17.05,"3a2c24"],[-15.95,-15.15,"2b2826"]]:
		block(row[0],row[1],-.04,2.08,.04,.07,row[2])
		for k in 5:
			block(row[0]+.08,row[1]-.08,.16+.38*k,.42+.38*k,.07,.076,"8f988f" if k>1 else "4b3a2f")
	block(-16.95,-16.05,.02,2.1,.04,.06,"7a7b74")
	block(-16.86,-16.14,.9,2.0,.06,.066,"98a19b")
	block(-14.95,-12.0,.0,2.12,.04,.07,"5c5a53")
	for i in 4:
		block(-14.88+.72*i,-14.24+.72*i,.10,.72,.07,.08,"77746a")
		block(-14.88+.72*i,-14.24+.72*i,.80,2.02,.07,.08,"lace" if i%2 else "4f5a58")
	block(-17.0,-16.35,2.14,2.36,.05,.30,"2563a8")
	# 바깥으로 내민 간판은 글자 없이 비운다.
	block(-13.25,-13.18,3.0,4.55,.12,.62,"d8d5ca")
	block(-13.27,-13.16,2.96,3.02,.05,.66,T)
	for y: float in [3.2,4.4]:
		bar(-13.24,-13.19,y,.08,.02,IRON)
	# 길가의 붉은 쇠판, 화분, 자전거
	for i in 8:
		block(X0+.12+.93*i,X0+1.02+.93*i,-.09,-.028,.40,.95,"worn_plate")
	gear.put("bike_city",Transform3D(Basis(Vector3.UP,.10),at(-15.6,-.03,.62)),"b4332d")
	gear.put("scooter",Transform3D(Basis(Vector3.UP,PI-.15),at(-12.55,-.03,.66)),"4b4d50")
	for i in 7:
		var key: String = ["pot_shrub","pot_geranium","pot_jade","pot_aloe","pot_sansevieria","planter_empty","pot_shrub"][i]
		gear.put(key,Transform3D(Basis(Vector3.UP,i*1.7).scaled(Vector3.ONE*[.7,.6,.65,.6,.7,.8,.55][i]),at([-14.55,-14.25,-13.95,-13.65,-14.4,-13.9,-11.8][i],-.02,[.30,.34,.28,.34,.56,.58,.30][i])))
	gear.put("umbrella_stand",Transform3D(Basis(),at(-16.5,-.02,.25)))

## 모양이 제각각인 넓적돌을 줄눈을 두고 붙인다. 점을 흩고 가장 가까운 점끼리 나눈 칸이 돌 하나다.
func flags(area: Rect2,size: float,place: Callable,tones: Array) -> void:
	var stones := {}
	for tone: String in tones:
		stones[tone] = SurfaceTool.new()
		stones[tone].begin(Mesh.PRIMITIVE_TRIANGLES)
	var seeds := PackedVector2Array()
	var cols := ceili(area.size.x/size)+1
	var rows := ceili(area.size.y/size)+1
	for i in range(-1,cols):
		for k in range(-1,rows):
			seeds.append(area.position+Vector2(i+.12+.076*pick(i,k,11),k+.12+.076*pick(k+5,i,11))*size)
	var frame := PackedVector2Array([area.position,Vector2(area.end.x,area.position.y),area.end,Vector2(area.position.x,area.end.y)])
	var out: Vector3 = (place.call(0.,0.,1.)-place.call(0.,0.,0.)).normalized()
	for s in seeds.size():
		var cell := frame
		for o in seeds.size():
			var away := seeds[o]-seeds[s]
			if o==s or away.length()>size*3.:
				continue
			var n := away.normalized()
			var side := Vector2(-n.y,n.x)
			var mid := (seeds[s]+seeds[o])*.5-n*.007
			var keep := PackedVector2Array([mid-side*4.,mid+side*4.,mid+side*4.-n*8.,mid-side*4.-n*8.])
			var left := Geometry2D.intersect_polygons(cell,keep)
			cell = left[0] if left else PackedVector2Array()
			if cell.is_empty():
				break
		if cell.size()<3:
			continue
		var core := Vector2.ZERO
		for p in cell:
			core += p/cell.size()
		var deep := .022+.004*pick(s,3,5)
		var st: SurfaceTool = stones[tones[pick(s,7,tones.size())]]
		var face: Array = []
		for i in cell.size():
			var a := cell[i]
			var b := cell[(i+1)%cell.size()]
			var a1 := a.lerp(core,.07)
			var b1 := b.lerp(core,.07)
			face.append(place.call(a1.x,a1.y,deep))
			var rim: Vector3 = place.call((a.x+b.x)*.5,(a.y+b.y)*.5,0.)-place.call(core.x,core.y,0.)
			facet(st,[place.call(a.x,a.y,-.01),place.call(b.x,b.y,-.01),place.call(b1.x,b1.y,deep),place.call(a1.x,a1.y,deep)],(rim.normalized()+out*.5).normalized())
		facet(st,face,out)
	for tone: String in tones:
		solid(stones[tone],tone)

## 턱 a-b 에서 아래로 흘러내린 물때
func stain(a: Vector3,b: Vector3,down: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide := a.distance_to(b)
	var drop := Vector3.DOWN*down
	for row: Array in [[a,Vector2.ZERO],[b,Vector2(wide,0)],[b+drop,Vector2(wide,1)],[a,Vector2.ZERO],[b+drop,Vector2(wide,1)],[a+drop,Vector2(0,1)]]:
		st.set_normal(Vector3.BACK)
		st.set_uv(row[1])
		st.add_vertex(row[0])
	var film := MeshInstance3D.new()
	film.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/WaterStain.gdshader")
	film.material_override = mat
	film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(film)

func steps() -> void:
	# 흰 가게의 골목 쪽. 때 탄 시멘트 계단이 위층 문으로 오른다.
	const S := "stair_stone"
	const RAIL := "2c3546"
	block(-.10,.45,-.1,3.05,.0,.10,"orange_wall")
	block(.45,1.35,-.1,.40,.0,.05,"8f8878")
	block(-.12,6.22,4.68,5.52,-.2,.16,"clean_white")
	block(-.14,6.24,5.52,5.58,-.6,.20,"8f897c")
	block(1.25,3.05,3.02,4.55,.0,.05,"3a3b3f")
	block(1.31,2.99,3.08,4.49,.05,.056,"9fa6a6")
	for k in 16:
		block(1.31,2.99,3.12+.085*k,3.128+.085*k,.056,.06,"848b8b")
	# 계단 밑동에 붙인 넓적돌
	const FOOT := ["a39d8d","8f897b","b3ab99","99907f","aca695","877f72"]
	block(1.36,2.48,-.1,.95,.0,.90,"8d8676")
	flags(Rect2(1.36,-.06,1.12,1.0),.23,func(u: float,v: float,d: float) -> Vector3: return at(u,v,.90+d),FOOT)
	flags(Rect2(.0,-.06,.90,1.0),.23,func(u: float,v: float,d: float) -> Vector3: return at(1.36-d,v,u),FOOT)
	block(1.36,2.48,.94,1.0,.0,.93,S)
	block(1.02,1.38,-.05,.22,.02,.88,S)
	block(1.20,1.40,.22,.52,.02,.88,S)
	# 디딤판 열과 비스듬한 옆판
	const X0 := 2.10
	const X1 := 4.10
	const Y0 := 1.0
	const Y1 := 2.72
	for k in 9:
		var x := lerpf(X0,X1,float(k)/9.)
		var y := lerpf(Y0,Y1,(k+1)/9.)
		block(x,x+.26,y-.21,y,.0,.84,S)
	var slant := atan2(Y1-Y0,X1-X0)
	var long := Vector2(X1-X0,Y1-Y0).length()
	piece(at((X0+X1)*.5+.10,(Y0+Y1)*.5-.10,.87),Vector3(long+.10,.42,.10),S,Basis(Vector3.BACK,slant))
	piece(at((X0+X1)*.5+.10,(Y0+Y1)*.5-.20,.42),Vector3(long,.14,.84),S,Basis(Vector3.BACK,slant))
	block(X1-.05,5.78,2.40,2.72,.0,.92,S)
	block(X1-.05,5.80,2.66,2.80,.82,.94,S)
	# 물이 흘러 검어진 자리
	stain(at(X1-.05,2.68,.924),at(5.78,2.68,.924),.30)
	stain(at(X1-.05,2.795,.943),at(5.80,2.795,.943),.14)
	var edge := (Y1-Y0)/(X1-X0)
	var top := (Y0+Y1)*.5-.10+.21/cos(slant)-(X0+X1)*.5*edge-.10*edge
	stain(at(X0-.12,top+(X0-.12)*edge,.923),at(X1+.10,top+(X1+.10)*edge,.923),.42)
	# 남빛 쇠난간
	var foot := at(X0-.12,Y0+.08,.88)
	var bend := at(X1,Y1+.08,.88)
	var stop := at(5.76,Y1+.08,.88)
	for lift: float in [.12,.95]:
		span(foot+Vector3.UP*lift,bend+Vector3.UP*lift,.045,.045,RAIL)
		span(bend+Vector3.UP*lift,stop+Vector3.UP*lift,.045,.045,RAIL)
	for k in 15:
		var p := foot.lerp(bend,k/15.)
		span(p+Vector3.UP*.12,p+Vector3.UP*.95,.02,.02,RAIL)
	for k in 13:
		var p := bend.lerp(stop,k/12.)
		span(p+Vector3.UP*.12,p+Vector3.UP*.95,.02,.02,RAIL)
	for p: Vector3 in [foot,bend,stop]:
		span(p-Vector3.UP*.1,p+Vector3.UP*1.0,.05,.05,RAIL)
	for lift: float in [.12,.95]:
		span(stop+Vector3.UP*lift,at(5.76,Y1+.08+lift,.02),.04,.04,RAIL)
	for k in 6:
		span(at(5.76,Y1+.20,.15+.14*k),at(5.76,Y1+1.03,.15+.14*k),.02,.02,RAIL)
	# 위층 문
	block(4.55,5.55,2.74,4.66,.0,.06,"33394a")
	block(4.64,5.46,2.84,4.56,.06,.066,"pane")
	letter("Minamo",at(5.05,4.0,.072),.16,"d8d8d2")
	block(5.38,5.42,3.5,3.9,.066,.11,ALU)
	# 계단 밑: 발, 세탁기, 가스통, 녹슨 관
	block(3.02,5.78,-.1,.02,.0,.80,"apron")
	block(2.98,3.08,.0,1.55,.0,.80,S)
	block(3.05,5.75,1.62,2.42,.72,.78,"cream_coat")
	reed(3.10,3.95,.12,1.62,.66,0.,WARM)
	gear.put("washer",Transform3D(Basis(),at(4.32,.02,.42)),"dfe3e4")
	gear.put("gas_pair",Transform3D(Basis(),at(5.12,.02,.08)),"8f959a")
	gear.pipe([at(4.12,2.40,.86),at(4.12,.0,.86)],.036,"b08a5f")
	for i in 3:
		tube(pipes,at(2.72,.06,.74-.17*i),.07,.12,["d5d8d6","9aa39f","b8b6ab"][i])
	# 벽돌집과의 틈: 실외기 두 대와 계량기
	gear.put("mouth_ac_big",Transform3D(Basis(),at(6.02,.0,.32)),"cfccc0")
	gear.put("ac_round",Transform3D(Basis(),at(6.0,2.52,.34)),"cdc8b9")
	block(5.80,6.40,2.44,2.50,.02,.66,"55504a")
	gear.put("mouth_meters_dark",Transform3D(Basis(),at(5.92,1.45,.03)))
	gear.put("mouth_meters_dark",Transform3D(Basis(),at(6.16,1.45,.03)))
	for i in 4:
		pole(5.80+.09*i,2.9,4.7,.04,.018,["b9b09b","8d8778","a49b86","6f6a5e"][i])
	# 붉은 벽돌집
	block(6.24,6.95,-.1,5.6,.0,.55,"tile_744537")
	block(6.22,6.97,5.6,5.68,.0,.58,"5c332a")
	block(6.62,6.86,1.15,1.85,.55,.56,"27509a")
	for y in 4:
		block(6.71,6.77,1.25+.13*y,1.33+.13*y,.56,.563,"e2e6ea")
	block(7.0,11.55,-.1,.10,.0,.12,"8f8878")
	block(7.20,10.4,.10,2.36,.0,.05,"slat_3f8a4b")
	for x: float in [7.16,10.44]:
		block(x-.05,x+.05,.0,2.4,.0,.10,"c9c4b6")
	block(7.05,11.5,2.42,3.10,.0,.12,"8c2f2a")
	block(7.05,11.5,3.10,3.18,.0,.18,"54382f")
	for i in 6:
		tube(pipes,at(7.65+.52*i,2.76,.13),.17,.02,"d9cdb0",0.,PI*.5)
	block(10.65,11.35,.08,2.2,.0,.06,"6a3a30")
	block(10.74,11.26,.9,2.1,.06,.066,"pane")
	sash(7.5,9.6,3.75,4.95,.02,["59625f","천","천"],"4a372b")
	sash(10.1,11.2,3.75,4.95,.02,["천","59625f"],"4a372b")
	for k in 26:
		var x := 7.2+.165*k
		block(x-.008,x+.008,3.42,4.2,.44,.456,IRON)
		if k%2==0:
			tube(pipes,at(x+.08,3.86,.448),.07,.012,IRON,0.,PI*.5)
	for y: float in [3.42,4.2]:
		bar(7.1,11.4,y,.448,.018,IRON)
	for x: float in [7.1,9.25,11.4]:
		block(x-.02,x+.02,3.40,3.44,.0,.45,IRON)
	block(6.95,11.65,5.30,5.44,-.3,.30,"4a3a33")
	for i in 14:
		for k in 2:
			block(7.0+.33*i,7.32+.33*i,.075,.094,.14+.33*k,.46+.33*k,["b8b39a","a8a48c","c2bda6"][(i*2+k)%3])

func villa() -> void:
	# 앞면은 큰길 흰 가게와 같은 줄. 문간만 1.4 m 들어간다.
	const CAP := "8f887a"
	block(-27.6,-22.68,-.4,.34,-.22,.0,"stair_stone")
	block(-27.6,-22.68,.34,1.92,-.20,-.01,"8a8270")
	# 긴 벽돌을 반 장씩 어긋나게 쌓은 담
	for k in 20:
		for i in 25:
			var x := -27.6+.206*i-.103*(k%2)
			var a := maxf(x+.004,-27.6)
			var b := minf(x+.202,-22.68)
			if b-a>.02:
				block(a,b,.343+.0785*k,.416+.0785*k,-.01,.004+.003*((i*3+k*7)%3),["b3a995","ada38f","b9af9b","b1a793","a89e8a"][pick(i,k,5)])
	block(-27.63,-22.65,1.92,1.99,-.26,.05,CAP)
	# 문간으로 꺾여 들어간 담
	block(-22.86,-22.68,-.4,1.92,-1.5,.0,"fence_block")
	block(-22.90,-22.64,1.92,1.99,-1.5,.05,CAP)
	block(-19.34,-19.18,-.4,1.60,-1.5,.0,"fence_block")
	block(-19.38,-19.14,1.60,1.67,-1.5,.05,CAP)
	for row: Array in [[-22.68,1.,.34,1.92],[-19.34,-1.,.10,1.60]]:
		for k in floori((row[3]-row[2])/.0785):
			for i in 9:
				var z0 := maxf(-1.5,-1.6+.206*i-.103*(k%2))
				var z1 := minf(-.0,-1.402+.206*i-.103*(k%2))
				if z1-z0>.02:
					piece(at(row[0]+row[1]*.004,row[2]+.0365+.0785*k,(z0+z1)*.5),Vector3(.014,.073,z1-z0),["b3a995","ada38f","b9af9b","b1a793","a89e8a"][pick(i,k+3,5)])
	for k in 19:
		block(-19.336,-19.184,.10+.0785*k,.173+.0785*k,.0,.008,["b3a995","ada38f","b9af9b"][pick(2,k,3)])
	# 이끼 낀 네모돌을 쌓은 문기둥 둘
	for row: Array in [[-22.70,-21.95],[-20.05,-19.30]]:
		for k in 5:
			var cut: float = [.42,.0,.56,.3,.62][k]
			for part: Array in ([[0.,1.]] if cut==0. else [[0.,cut],[cut,1.]]):
				block(lerpf(row[0],row[1],part[0])+.006,lerpf(row[0],row[1],part[1])-.006,-.1+.46*k,.348+.46*k,-1.95,-1.30+.012*((k*3)%4),["6f695c","7d7564","5f5b50","857c6a","69655a"][(k*2+int(part[0]*3.))%5])
		block(row[0]-.02,row[1]+.02,2.20,2.26,-1.98,-1.26,"5a564b")
		tube(pipes,at((row[0]+row[1])*.5,2.28,-1.62),.27,.05,"4f5b3a")
	block(-22.35,-21.98,1.42,1.54,-1.28,-1.25,"dfe0da")
	# 물결을 새긴 쇠문 두 짝. 반쯤 열려 있다.
	leaf(at(-21.93,.12,-1.55),-.10,.86)
	leaf(at(-20.07,.12,-1.55),PI+1.15,.86)
	# 판석을 깐 문간과 쇠살 도랑
	block(-22.68,-19.34,-.4,.022,-3.9,.14,"77736a")
	flags(Rect2(-22.66,-3.88,3.30,4.0),.44,func(u: float,v: float,d: float) -> Vector3: return at(u,.018+d*.6,v),["5d6158","6b6d62","55595a","4f5450","706a5b"])
	block(-22.6,-19.3,-.10,.004,.14,.42,"1f2120")
	for k in 66:
		block(-22.58+.05*k,-22.566+.05*k,-.03,.030,.15,.41,"5f6464")
	for z: float in [.15,.28,.41]:
		block(-22.6,-19.3,-.04,.032,z-.010,z+.010,"6d7270")
	# 담 밑과 도랑 앞의 시멘트 띠
	block(-31.9,-22.6,-.3,.034,-.05,.62,"apron")
	block(-22.6,-19.3,-.3,.030,.42,.60,"apron")
	block(-19.34,-18.9,-.3,.034,-.05,.40,"apron")
	# 저택 앞면의 창과 처마
	for row: Array in [[-23.05,-20.55,2.98,4.42,-4.5],[-29.6,-24.75,2.98,4.36,-3.9],[-22.9,-20.7,.55,2.0,-4.5]]:
		var x0: float = row[0]
		var x1: float = row[1]
		var z: float = row[4]
		block(x0-.12,x1+.12,row[2]-.12,row[3]+.12,z,z+.10,"9a7a55")
		var n := roundi((x1-x0)/.62)
		for i in n:
			var a := lerpf(x0,x1,float(i)/n)
			var b := lerpf(x0,x1,float(i+1)/n)
			block(a+.03,b-.03,row[2],row[3],z+.10,z+.106,"d5d3c8")
			block(a-.02,a+.02,row[2],row[3],z+.10,z+.15,"a98a63")
			block(a+.03,b-.03,lerpf(row[2],row[3],.36)-.012,lerpf(row[2],row[3],.36)+.012,z+.106,z+.13,"a98a63")
		block(x0-.18,x1+.18,row[3]+.12,row[3]+.18,z,z+.30,"6f5a42")
	for row: Array in [[-24.1,-19.7,-4.5],[-30.4,-24.1,-3.9]]:
		piece(at((row[0]+row[1])*.5,2.42,row[2]+.42),Vector3(row[1]-row[0],.05,.96),"4a4238",Basis(Vector3.RIGHT,.30))
		for k in ceili((row[1]-row[0])/.26):
			piece(at(row[0]+.12+.26*k,2.47,row[2]+.42),Vector3(.07,.05,.96),["4b5153","3f4547"][k%2],Basis(Vector3.RIGHT,.30))
	# 마당의 소나무와 낮은 나무
	gear.put("school_garden_pine",Transform3D(Basis(Vector3.UP,.6).scaled(Vector3.ONE*.92),at(-24.3,.1,-2.55)))
	gear.put("school_garden_pine_low",Transform3D(Basis(Vector3.UP,2.2),at(-26.8,.1,-2.35)))
	gear.put("school_garden_pine_low",Transform3D(Basis(Vector3.UP,4.).scaled(Vector3.ONE*.7),at(-20.2,.0,-3.35)))
	block(-30.2,-22.7,-.4,.06,-3.9,-.2,"5d574a")
	block(-19.9,-19.3,-.4,.06,-4.5,-1.5,"5d574a")
	# 차고
	block(-31.75,-27.6,-.4,2.55,-4.2,-.05,"tile_8b867c")
	block(-31.85,-27.5,2.55,2.72,-4.3,.05,"77736a")
	block(-31.3,-28.1,.0,2.2,-.05,-.005,"slat_c4c6c2")
	block(-31.38,-28.02,2.2,2.32,-.05,.04,"8c8d88")

## 물결무늬 쇠문 한 짝
func leaf(hinge: Vector3,turn: float,wide: float) -> void:
	const STEEL := "7e858a"
	var frame := Basis(Vector3.UP,turn)
	for row: Array in [[.03,.0,.03,1.55],[wide,.0,wide,1.55],[.03,.0,wide,.0],[.03,1.55,wide,1.55]]:
		span(hinge+frame*Vector3(row[0],row[1],0),hinge+frame*Vector3(row[2],row[3],0),.04,.04,STEEL)
	for k in 22:
		var r := .10+.078*k
		var last := Vector3.INF
		for i in 13:
			var a := PI*.5*i/12.
			var q := Vector3(wide-cos(a)*r,sin(a)*r*1.05,0)
			if q.x<.03 or q.y>1.55:
				last = Vector3.INF
				continue
			if last!=Vector3.INF:
				span(hinge+frame*last,hinge+frame*q,.016,.026,STEEL)
			last = q
	for k in 4:
		span(hinge+frame*Vector3(.03+wide*.24*k,.0,-.01),hinge+frame*Vector3(.03+wide*.24*k,1.55,-.01),.012,.016,STEEL)
