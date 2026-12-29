extends RefCounted
## 촬영할 때만 켜는 거짓 거리(--longer). 어귀에서 안쪽을 볼 때 아직 안 만든 x 57 동쪽이 비어 보이지 않게,
## 지붕과 기둥을 END 까지 늘리고 있는 가게를 한 벌씩 더 세운다. 멀리서 보는 용도라 가까이 가면 같은 가게가 또 있는 것이 드러난다.
## 뼈대 마을의 집은 지우지 않고, 이 거리와 겹치거나 거리 끝을 가리는 것만 화면에서 감춘다.
const END := 101.
const POSTS := [61.6,66.8,72.,77.2,82.4,87.6,92.8,98.,100.6]
const ROWS := [["Toy","Pharmacy","Tea","Barber","Studio","Record","Book","Arcade"],["Shoe","Sake","Oden","Clock","Bag","Skewer","Curio","Dagashi"]]

# 그림을 묶기 전에 부른다
func pave(town: Control) -> void:
	# 마을 뼈대의 찻길은 동쪽으로 조금씩 오른다(104m 에서 36cm). 그 위에 상점가의 돌바닥을 얹는다
	var line := [Vector2(56.6,.006),Vector2(60.,.13),Vector2(64.,.20),Vector2(80.,.23),Vector2(96.,.34),Vector2(100.,.38),Vector2(END+7.,.52)]
	for i in line.size()-1:
		var a := Vector3(line[i].x,line[i].y,-3.29)
		var b := Vector3(line[i+1].x,line[i+1].y,-3.29)
		town.face("ar_pave",a,(b-a).normalized(),Vector3.BACK,Vector2(a.distance_to(b),7.375),Vector2(a.x+28.9,0))

func build(town: Control) -> void:
	if town.village:
		for id: String in town.village.homes:
			var b: Array = town.village.specs[id].blocks[0].box
			if b[0]>56. and (b[0]<END+3. and absf(b[1])<16. or b[0]<END+60. and absf(b[1])<9.) and town.village.homes[id]: town.village.homes[id].hide()
	for side in 2:
		var x := 57.
		for title: String in ROWS[side]:
			var kind: GDScript = load("res://pixel/shops/%s.gd"%title)
			var l: Array = kind.get_script_constant_map().LOT
			var shop := Node3D.new()
			shop.set_script(kind)
			town.shops.append(shop)
			shop.open_up(town,Vector3(x+(l[1]-l[0])*.5,0,town.NORTH if side==0 else town.SOUTH))
			x += l[1]-l[0]
	# 거리 끝의 그림 한 장. 먼 산의 검은 덩어리를 가린다
	var s: Vector2 = town.extent("ar_far")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	town.face("ar_far",Vector3(END+7.,s.y-1.9,.4-s.x*.5),Vector3.BACK,Vector3.DOWN,s,Vector2.ZERO,tool)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = town.skin("ar_far")
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.stage.add_child(node)
