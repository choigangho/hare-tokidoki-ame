extends "res://Shop12.gd"
## 같은 골목에서도 문턱 높이와 벽 방향은 각 집의 셔터를 따른다.
const WOOD := "77503a"
const DARK := "392e29"
const GOODS := ["a95433","ac9062","456461","b6a989","534861","854440",PAPER]
const SIGNS := {
	"citrus":["島のみかん　日向屋","bc682f"],
	"cloth":["染 と 布　　汐乃","344655"],
	"books":["古 本　　坂の栞","864335"],
	"clay":["うつわ　　凪窯","46695b"],
	"boat":["小舟修理　　汐待造船","516a79"]
}
var width: float
var depth: float
var rng := RandomNumberGenerator.new()

func build(data: Dictionary) -> void:
	name = data.shop
	width = data.width
	position = Vector3(data.at[0],data.at[1],data.at[2])
	var face := Vector3(data.normal[0],0,data.normal[2]).normalized()
	basis = Basis(Vector3.UP.cross(face),Vector3.UP,face)
	rng.seed = name.hash()
	load_type()
	var sign_data: Array = SIGNS[data.shop]
	var tint: String = sign_data[1]
	var citrus: bool = data.shop=="citrus"
	depth = 0.33 if citrus else (0.09 if data.shop=="boat" else 0.25)
	piece(Vector3(0,1.14,0),Vector3(width,2.28,0.05),DARK)
	for side: int in [-1,1]:
		var x := side*width/2
		piece(Vector3(x,1.14,0.05),Vector3(0.09,2.28,0.11),WOOD)
		span(Vector3(x,2.2,0),Vector3(x,2.39,0.77),0.025,0.026,INK)
	var count := 21 if citrus else 1
	var strip := (width+1.10)/count
	for i in range(count):
		var x := 0.45+strip*(i+0.5-count*0.5)
		piece(Vector3(x,2.52,0.39),Vector3(strip,0.045,0.88),PAPER if i%2 else tint,Basis(Vector3.RIGHT,0.28))
	piece(Vector3(0.45,2.30,0.814),Vector3(width+1.1,0.21,0.032),tint)
	piece(Vector3(0.45,2.218,0.832),Vector3(width+1.1,0.011,0.008),PAPER)
	letter(sign_data[0],Vector3(0.45,2.319,0.837),0.132,PAPER)
	if data.shop=="boat":
		for i in range(36):
			piece(Vector3(0,0.031+i*0.063,0.047),Vector3(width-0.09,0.061,0.04),"858f8e",Basis(Vector3.RIGHT,0.09))
		letter("汐 待",Vector3(0,1.23,0.074),0.34,tint)
		letter("小 舟 修 理",Vector3(0,0.88,0.074),0.115,tint)
	else:
		display(data.shop,tint)
		for side: int in [-1,1]:
			var x := side*width*0.245
			piece(Vector3(x,2.355,0.50),Vector3(0.056,0.24,0.056),INK)
			piece(Vector3(x,2.22,0.50),Vector3(0.42,0.058,0.14),PAPER)
			var lamp := SpotLight3D.new()
			lamp.position = Vector3(x,2.18,0.55)
			lamp.rotation.x = -1.18
			lamp.spot_angle = 64.0
			lamp.light_color = Color("ffdda7")
			lamp.light_energy = 2.3
			lamp.spot_range = 2.12
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 14
			lamp.distance_fade_length = 6
			add_child(lamp)
	finish_parts()

func display(kind: String,tint: String) -> void:
	var bays := int(width/0.79)
	var step := (width-0.10)/bays
	var base := 0.36 if kind=="books" else 0.68
	piece(Vector3(0,base/2,0.12),Vector3(width-0.10,base,0.18),WOOD)
	for j in range(bays+1):
		var x := (j-bays*0.5)*step
		piece(Vector3(x,1.12,0.14),Vector3(0.044,2.24,0.18),DARK)
		if j==bays:
			break
		x += step/2
		piece(Vector3(x,1.45,0.04),Vector3(step-0.045,1.59,0.02),"524638")
		if kind=="citrus":
			for i in range(12):
				piece(Vector3(x,2.21-i*0.046,0.113),Vector3(step-0.046,0.041,0.036),"a58252")
			if j==1 or j==3:
				piece(Vector3(x,1.69,0.15),Vector3(0.40,0.54,0.016),PAPER)
				letter("島育ち" if j==1 else "朝採り",Vector3(x,1.79,0.163),0.096,"953821")
				letter("レモン" if j==1 else "温州みかん",Vector3(x,1.59,0.163),0.066,INK)
			crates(x,step,base,j)
		elif kind=="cloth":
			for i in range(5):
				piece(Vector3(x+(i-2)*step*0.17,1.02,0.12),Vector3(step*0.16,0.68,0.12),GOODS[(j*2+i)%7])
			piece(Vector3(x,1.80,0.23),Vector3(step-0.026,0.82,0.018),tint,Basis(Vector3.RIGHT,-0.032))
			letter(["染","と","布","汐"][j%4],Vector3(x,1.72,0.25),0.22,PAPER)
		else:
			for level in range(5 if kind=="books" else 3):
				var y := base+level*(0.336 if kind=="books" else 0.44)
				piece(Vector3(x,y,0.144),Vector3(step-0.045,0.034,0.21),WOOD)
				if kind=="books":
					var left := x-step/2+0.03
					while left<x+step/2-0.095:
						var w := rng.randf_range(0.024,0.062)
						var h := rng.randf_range(0.165,0.28)
						piece(Vector3(left+w/2,y+0.017+h/2,0.13),Vector3(w-0.002,h,0.16),GOODS[rng.randi_range(0,6)])
						piece(Vector3(left+w/2,y+0.06,0.211),Vector3(w-0.005,0.012,0.003),PAPER)
						left += w
				else:
					for i in range(3):
						var h := rng.randf_range(0.08,0.19)
						var pot := CylinderMesh.new()
						pot.radial_segments = 12
						pot.top_radius = 0.082
						pot.bottom_radius = 0.048
						pot.height = h
						pot.material = part_material(GOODS[(i+j+level)%7])
						var vessel := MeshInstance3D.new()
						vessel.mesh = pot
						vessel.position = Vector3(x+(i-1)*step*0.28,y+0.017+h/2,0.137)
						add_child(vessel)
	if kind=="citrus" or kind=="cloth":
		piece(Vector3(0,base,0.14),Vector3(width-0.10,0.04,0.21),DARK)

func crates(x: float,step: float,base: float,j: int) -> void:
	for side: int in [-1,1]:
		piece(Vector3(x+side*(step/2-0.047),base+0.21,0.18),Vector3(0.025,0.42,0.285),WOOD)
	var fruit := SphereMesh.new()
	fruit.radial_segments = 9
	fruit.rings = 4
	var peel := part_material("e9bd40" if j%3==0 else "ed8322") as StandardMaterial3D
	peel.vertex_color_use_as_albedo = true
	fruit.material = peel
	var batch := MultiMesh.new()
	batch.use_colors = true
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = fruit
	batch.instance_count = 42
	for row in range(2):
		var y := base+0.08+row*0.27
		piece(Vector3(x,y,0.185),Vector3(step-0.067,0.12,0.28),"b28351")
		for i in range(21):
			var at := Vector3(x+(i%7-3)*0.096,y+0.069+rng.randf_range(-0.007,0.007),0.277-floorf(i/7.0)*0.09)
			batch.set_instance_color(row*21+i,Color.WHITE*rng.randf_range(0.74,1.0))
			batch.set_instance_transform(row*21+i,Transform3D(Basis.from_scale(Vector3(0.095,0.083,0.092)),at))
	piece(Vector3(x,base+0.08,0.328),Vector3(0.28,0.106,0.01),PAPER)
	letter("レモン" if j%3==0 else "みかん",Vector3(x,base+0.08,0.336),0.062,INK)
	var pile := MultiMeshInstance3D.new()
	pile.multimesh = batch
	add_child(pile)
