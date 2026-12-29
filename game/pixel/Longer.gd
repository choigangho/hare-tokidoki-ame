extends RefCounted
## 촬영할 때만 켜는 거짓 거리(--longer). 어귀에서 안쪽을 볼 때 아직 안 만든 x 57 동쪽이 비어 보이지 않게,
## 지붕과 기둥을 END 까지 늘리고 있는 가게를 이름과 색을 바꿔 한 벌씩 더 세운다. 지붕 끝에는 네거리와 길 건너 가게들이 선다.
## 멀리서 보는 용도다. 카메라는 x 50 보다 안쪽으로 들어가지 않는다. 그림은 tools/pixel/own/longer.py
## 뼈대 마을은 고치지 않고, 이 거리와 겹치거나 거리 끝을 가리는 집만 화면에서 감춘다.
const END := 101.
const FAR_ROW := 110.      # 길 건너 가게들의 앞면 x
const HIGH := .52          # 네거리 바닥의 높이
const REACH := 130.        # 저녁 공기가 다 끼는 거리(m). 평소의 60 이면 거리 끝이 허옇게 묻힌다
const POSTS := [61.6,66.8,72.,77.2,82.4,87.6,92.8,98.,100.6]
# 가게와 거기에 입힐 색
const ROWS := [[["Toy","c9d6c2"],["Pharmacy","e9d3bb"],["Tea","c4b7b0"],["Barber","e6c9b4"],["Studio","b9cdd6"],["Record","d9b8a4"],["Book","c8d0b8"],["Arcade","e2c6c6"]],
	[["Shoe","b8c6cf"],["Sake","d8c6a8"],["Oden","c2cbb6"],["Clock","e8cfae"],["Bag","d6b3a2"],["Skewer","c7c3cf"],["Curio","dcb89a"],["Dagashi","c0ccd2"]]]
const ACROSS := [["Goldfish","c6d2d8"],["Camera","e2cdb0"],["Butcher","cfd6c4"],["Press","d8c0b0"],["Taiyaki","c9c4d2"]]
const SIGNS := [[62.,0],[61.9,1],[67.1,0],[72.3,1],[72.4,0],[77.5,0],[77.6,1],[82.8,1],[82.7,0],[88.,0],[93.1,1],[93.2,0]]
# 가게 앞 물건: 그림, x, z
const GOODS := [["plant0",58.6,-2.95],["plant2",59.3,-2.9],["bags",60.6,3.7],["plant1",63.4,3.7],["bike_b",65.,-2.7],["bike_s",65.7,-2.65],["plant0",68.4,3.65],["plant2",69.1,3.7],["bike_r",70.6,3.5],["plant1",73.6,-2.9],["umbrellas",75.,3.7],["plant2",76.,-2.9],["bike_s",79.4,3.5],["plant0",80.3,-2.9],["plant1",81.,-2.95],["bike_b",84.6,-2.7],["plant2",85.,3.7],["plant0",89.8,3.7],["plant1",91.2,-2.9],["bike_r",95.4,3.5],["plant2",96.,-2.9],["plant0",99.4,3.6]]
const FOLK := [["aunt_walk",58.,1.9,-1.,1.05],["student_walk",52.,-1.4,1.,1.1],["girl_walk",66.,-.4,-1.,1.3],["suit_walk",70.,2.3,1.,1.25],["grandpa_walk",77.,-1.7,-1.,.7],["coat_walk",83.,.9,1.,1.2],["worker_walk",90.,-.9,-1.,1.25],["aunt_walk",96.,1.6,-1.,1.05]]
const STAND := [["coat_browse",60.2,3.05,0.],["girl_browse",67.9,-2.2,PI],["grandpa_read",74.4,2.95,0.],["aunt_browse",79.2,-2.2,PI],["suit_idle",86.4,2.8,-.6],["student_read",94.,-2.2,PI]]

# 그림을 묶기 전에 부른다: 바닥, 간판, 물건, 네거리
func pave(town: Control) -> void:
	# 마을 뼈대의 찻길은 동쪽으로 조금씩 오른다(104m 에서 36cm). 그 위에 상점가의 돌바닥을 얹는다
	var line := [Vector2(56.6,.006),Vector2(60.,.13),Vector2(64.,.20),Vector2(80.,.23),Vector2(96.,.34),Vector2(100.,.38),Vector2(END+1.5,.50)]
	for i in line.size()-1:
		var a := Vector3(line[i].x,line[i].y,-3.29)
		var b := Vector3(line[i+1].x,line[i+1].y,-3.29)
		town.face("ar_pave",a,(b-a).normalized(),Vector3.BACK,Vector2(a.distance_to(b),7.375),Vector2(a.x+28.9,0))
	var level := func(x: float) -> float:
		for i in line.size()-1:
			if x<line[i+1].x: return lerpf(line[i].y,line[i+1].y,(x-line[i].x)/(line[i+1].x-line[i].x))
		return HIGH
	for i in SIGNS.size(): town.canopy.post_sign("ln_%d"%i,SIGNS[i][0],SIGNS[i][1])
	town.canopy.banner("lamp",66.2)
	town.canopy.banner("last",86.8)
	for k: Array in GOODS:
		var bike := String(k[0]).begins_with("bike")
		town.loose(k[0],Vector3(k[1],level.call(k[1]),k[2]),not bike)
	# 네거리: 찻길, 횡단보도, 길 건너 보도
	town.face("al_road",Vector3(END+1.4,HIGH,-40.),Vector3.RIGHT,Vector3.BACK,Vector2(FAR_ROW-END-3.4,80.))
	town.face("al_side",Vector3(FAR_ROW-2.,HIGH+.10,-40.),Vector3.RIGHT,Vector3.BACK,Vector2(3.,80.))
	town.face("al_step",Vector3(FAR_ROW-2.,HIGH+.10,-40.),Vector3.BACK,Vector3.DOWN,Vector2(80.,.12))
	for i in 9: town.face("tk_white2",Vector3(END+1.9,HIGH+.012,-2.9+i*.78),Vector3.RIGHT,Vector3.BACK,Vector2(FAR_ROW-END-4.4,.42))
	for z: float in [-4.6,5.4]:
		town.crate("ln_walk","mo_foot",Vector3(FAR_ROW-1.5,HIGH+2.5,z*.86),.22,-PI*.5)
		town.crate("mo_steel","mo_steel",Vector3(FAR_ROW-1.36,HIGH,z*.86),.10,0.,true,Vector2(.10,3.5))
		town.lamp(Vector3(FAR_ROW-2.4,HIGH+3.0,z*.7),"9dffc0",.5,3.)
	# 전봇대와 네거리를 건너는 전선
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var poles := [Vector3(FAR_ROW-1.2,HIGH,-7.4),Vector3(FAR_ROW-1.2,HIGH,8.6)]
	for p: Vector3 in poles:
		town.crate("pole_wood","pole_wood",p,.34,PI*.5,true,Vector2(.34,9.4))
		for y: float in [8.2,8.8]: town.crate("metal","metal",p+Vector3(0,y,0),.1,0.,true,Vector2(.12,.12))
		town.crate("lamp","metal",p+Vector3(-.7,5.0,0),.3,-PI*.5)
		town.lamp(p+Vector3(-1.,4.6,0),"ffc67a",2.2,9.)
	for q: Array in [[8.9,0.],[8.6,.25],[8.2,-.2]]:
		town.wire(tool,poles[0]+Vector3(q[1],q[0],0),poles[1]+Vector3(q[1],q[0],0),.7)
		town.wire(tool,poles[0]+Vector3(q[1],q[0],0),poles[0]+Vector3(q[1],q[0]+.4,-26.),1.)
		town.wire(tool,poles[1]+Vector3(q[1],q[0],0),poles[1]+Vector3(q[1],q[0]+.2,26.),1.)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = town.thin(0,Color("0b0a14"))
	node.custom_aabb = AABB(Vector3(END,0,-40),Vector3(20,14,80))
	town.stage.add_child(node)

func build(town: Control) -> void:
	if town.village:
		for id: String in town.village.homes:
			var b: Array = town.village.specs[id].blocks[0].box
			if b[0]>56. and (b[0]<FAR_ROW+9. and absf(b[1])<20.) and town.village.homes[id]: town.village.homes[id].hide()
	for side in 2:
		var x := 57.
		for k: Array in ROWS[side]:
			var wide: float = again(town,k,Vector3(x,0,town.NORTH if side==0 else town.SOUTH),Vector3.RIGHT)
			x += wide
	var z := -12.2
	for k: Array in ACROSS: z += again(town,k,Vector3(FAR_ROW,HIGH+.10,z),Vector3.BACK)
	for mat: Material in town.skins.values()+town.extra:
		if mat is ShaderMaterial and mat.shader.resource_path.get_file() in ["dot.gdshader","wet.gdshader"] and mat.get_shader_parameter("reach")==null: mat.set_shader_parameter("reach",REACH)
	for k: Array in STAND: town.actor(k[0],Vector3(k[1],.24,k[2]),k[3],absf(k[1])*.17)

# 가게 한 채를 다시 세우고 이름판과 색을 바꾼다. from 은 땅의 한쪽 끝, along 은 앞면이 뻗은 쪽. 땅의 너비를 돌려준다
func again(town: Control,k: Array,from: Vector3,along: Vector3) -> float:
	var kind: GDScript = load("res://pixel/shops/%s.gd"%k[0])
	var l: Array = kind.get_script_constant_map().LOT
	var wide: float = l[1]-l[0]
	var shop := Node3D.new()
	shop.set_script(kind)
	town.shops.append(shop)
	shop.open_up(town,from+along*wide*.5)
	if along==Vector3.BACK:
		shop.rotation.y = -PI*.5
		shop.set_meta("keep",true)      # 거리 끝에서 마주 보이는 집은 멀어도 속을 켜 둔다
	var mine := {}      # 원래 재질 → 이 집의 재질
	var tint := Color(k[1])
	for node: Node in shop.find_children("*","MeshInstance3D",true,false):
		var mat: Material = node.material_override
		if not (mat is ShaderMaterial) or mat.shader.resource_path.get_file()!="dot.gdshader": continue
		if mat not in mine:
			var title: Variant = town.skins.find_key(mat)
			if title==null: continue
			var other := "ln_"+String(title)
			if ResourceLoader.exists("res://pixel/art/%s.png"%other) or FileAccess.file_exists("res://pixel/art/%s.png"%other): mine[mat] = town.skin(other)
			else:
				var copy: ShaderMaterial = mat.duplicate()
				copy.set_shader_parameter("tint",Vector3(tint.r,tint.g,tint.b))
				copy.set_shader_parameter("reach",REACH)
				mine[mat] = copy
		node.material_override = mine[mat]
	return wide
