extends RefCounted
## 굽에서 입술을 지나 그릇 안쪽 바닥까지 이어지는 단면. 길이는 mm.
const BOWL := [[0,4],[28,4],[29,0],[34,0],[35,10],[45,14],[61,24],[74,38],[83,54],[89,75],[92,83],[91,86],[87,86],[80,61],[70,42],[55,28],[40,20],[24,16],[0,16]]
const CUP := [[0,4],[22,4],[23,0],[29,0],[29,7],[34,12],[39,24],[41,71],[43,88],[42,91],[38,91],[35,29],[31,19],[22,14],[0,14]]
const FLASK := [[0,4],[34,4],[36,0],[41,0],[43,9],[56,22],[69,55],[73,85],[70,117],[61,142],[36,178],[26,201],[23,245],[28,250],[28,258],[20,258],[18,244],[17,203],[29,174],[54,140],[64,110],[65,74],[55,38],[36,14],[0,14]]
const JAR := [[0,5],[39,5],[41,0],[48,0],[48,9],[68,24],[83,52],[88,86],[82,117],[65,137],[44,148],[40,156],[43,165],[37,167],[34,156],[39,144],[60,132],[76,113],[81,84],[76,53],[59,27],[40,16],[0,16]]
const GLAZE := ["cedad2","477b80","e2bc89","45628d","a55a40","eee4cb"]
const SIDES := 32
var clay := SurfaceTool.new()
var count := 0
var vertices := 0

func _init() -> void:
	clay.begin(Mesh.PRIMITIVE_TRIANGLES)

func row(x: float,y: float,bay: int,level: int) -> String:
	var names := ["一輪挿し","小壺","飯碗","湯呑","小鉢"]
	var title := ""
	for i in range(3):
		var at := Vector3(x+(i-1)*.272,y,.15)
		var style := (bay*2+level+i)%6
		var shape := (bay+level*2+i)%5
		if i==1:
			title = names[shape]
		if shape==0:
			throw_pot(at,FLASK,style,1.16 if level==2 else .94)
		elif shape==1:
			throw_pot(at,JAR,style,1.04)
		elif shape==2:
			for j in range(3):
				throw_pot(at+Vector3.UP*.039*j,BOWL,(style+j*2)%6,.97)
		elif shape==3:
			for side: int in [-1,1]:
				throw_pot(at+Vector3.RIGHT*.056*side,CUP,style,1.1)
		else:
			throw_pot(at,BOWL,style,1.06)
	return title

func throw_pot(at: Vector3,profile: Array,style: int,factor: float) -> void:
	var start := vertices
	vertices += profile.size()*(SIDES+1)
	var height: float = profile.map(func(p: Array) -> float: return p[1]).max()
	var tint := Color(GLAZE[style]).srgb_to_linear()
	for j in range(profile.size()):
		var point := Vector2(profile[j][0],profile[j][1])
		var prev: Array = profile[maxi(j-1,0)]
		var after: Array = profile[mini(j+1,profile.size()-1)]
		var tangent := (Vector2(after[0],after[1])-Vector2(prev[0],prev[1])).normalized()
		for k in range(SIDES+1):
			var angle := TAU*k/SIDES
			var radial := Vector3(sin(angle),0,cos(angle))
			var wobble := sin(angle*3.+count)*.011+cos(angle*5.+point.y*.024)*.006
			clay.set_normal(radial*tangent.y-Vector3.UP*tangent.x)
			clay.set_color(tint)
			clay.set_uv(Vector2(float(k)/SIDES,point.y/height))
			clay.set_uv2(Vector2(style,1. if j<5 else 0.))
			clay.add_vertex(at+(radial*point.x*(1.+wobble)+Vector3.UP*point.y*(1.+wobble*.39))*factor*.001)
			if j>0 and k>0:
				var a := start+(j-1)*(SIDES+1)+k-1
				for idx: int in [a,a+SIDES+1,a+1,a+1,a+SIDES+1,a+SIDES+2]:
					clay.add_index(idx)
	count += 1

func show_on(shop: Node3D,grain: Texture2D) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Glaze.gdshader")
	mat.set_shader_parameter("grain",grain)
	var pots := MeshInstance3D.new()
	pots.name = "Pottery"
	pots.mesh = clay.commit()
	pots.material_override = mat
	pots.visibility_range_end = 32.
	shop.add_child(pots)
