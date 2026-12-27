class_name HareRough extends HareForm
## 거친 옛 게임 같은 재질. 64칸짜리 그림을 코드로 찍어 흐리지 않게 붙인다. 읽을 그림 파일이 없어 금방 켜진다.
const DOTS := 64
## 재질: 무늬, 한 장이 덮는 길이(m), 색, 거칠기, 밟는 소리, 진한 정도
const LOOKS := {
	"soil":["lump",1.6,Color(.33,.25,.18),1.,"dirt",.55],
	"clay":["lump",2.1,Color(.40,.31,.22),1.,"dirt",.45],
	"leaves":["leaf",1.4,Color(.44,.31,.17),1.,"leaves",.6],
	"grass":["leaf",1.7,Color(.27,.31,.17),1.,"dirt",.5],
	"concrete":["grain",1.8,Color(.50,.50,.47),.95,"concrete",.3],
	"moss":["lump",1.1,Color(.21,.27,.16),.6,"moss",.5],
	"stone":["block",1.3,Color(.44,.43,.40),1.,"stone",.55],
	"wall":["stain",2.4,Color(.56,.50,.39),1.,"plaster",.4],
	"wood":["board",.9,Color(.38,.28,.19),.95,"wood",.5],
	"dark":["board",.7,Color(.22,.16,.12),.95,"wood",.5],
	"mat":["weave",.9,Color(.44,.41,.30),1.,"wood",.3],
	"paper":["pane",.9,Color(.66,.62,.50),1.,"plaster",.4],
	"tile":["roof",.9,Color(.23,.25,.28),.7,"tile",.6],
	"iron":["stain",.8,Color(.30,.26,.24),.7,"metal",.6],
	"cloth":["weave",.5,Color(.42,.20,.17),1.,"plaster",.3],
	"white":["grain",.7,Color(.72,.70,.64),.9,"plaster",.2],
	"yellow":["grain",.7,Color(.80,.62,.12),.8,"plaster",.2],
	"red":["grain",.7,Color(.52,.13,.10),.9,"wood",.3],
	"black":["grain",.7,Color(.07,.07,.07),.6,"wood",.3],
	"bark":["board",.6,Color(.27,.22,.17),1.,"wood",.7],
	"vinyl":["pane",1.2,Color(.60,.42,.26),.7,"vinyl",.2],
}
static var prints := {}

func _init() -> void:
	kinds = LOOKS

func paint(kind: String) -> Material:
	return coat(kinds[kind])

static func coat(row: Array) -> StandardMaterial3D:
	var key := "rough"+str(row)
	if shelf.has(key):
		return shelf[key]
	var made := StandardMaterial3D.new()
	made.albedo_color = row[2]
	made.albedo_texture = print_of(row[0],row[5])
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	made.uv1_triplanar = true
	made.uv1_world_triplanar = true
	made.uv1_triplanar_sharpness = 8.
	made.uv1_scale = Vector3.ONE/float(row[1])
	made.roughness = row[3]
	made.metallic_specular = .25
	shelf[key] = made
	return made

## 무늬 한 장. 밝기를 몇 단으로만 나눠 거칠게 보이게 한다.
static func print_of(name_of: String,deep: float) -> ImageTexture:
	var key := name_of+str(deep)
	if prints.has(key):
		return prints[key]
	var noise := FastNoiseLite.new()
	noise.seed = hash(name_of)%1000
	noise.frequency = .09
	noise.fractal_octaves = 3
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(name_of)
	var sheet := Image.create(DOTS,DOTS,false,Image.FORMAT_RGB8)
	for y in range(DOTS):
		for x in range(DOTS):
			var u := x/float(DOTS)
			var v := y/float(DOTS)
			var a := lerpf(noise.get_noise_2d(x,y),noise.get_noise_2d(x-DOTS,y),u)
			var b := lerpf(noise.get_noise_2d(x,y-DOTS),noise.get_noise_2d(x-DOTS,y-DOTS),u)
			var soft := lerpf(a,b,v)
			var shade := 1.
			match name_of:
				"lump": shade = .8+soft*1.1+dice.randf_range(-.18,.18)
				"leaf": shade = .75+dice.randf_range(-.4,.4)*(1.+soft)
				"grain": shade = .9+soft*.5+dice.randf_range(-.09,.09)
				"stain": shade = .95+soft*.9-(.25 if soft<-.12 else 0.)
				"weave": shade = .92+(.1 if (x+(y/2)*3)%4<2 else -.1)+soft*.3-(.5 if x==0 else 0.)
				"board": shade = .92+noise.get_noise_2d((x/16)*50+x*2.,y*.35)*.8-(.6 if x%16==0 else 0.)
				"pane": shade = 1.+soft*.3-(.65 if x%16==0 or y%16==0 else 0.)
				"roof": shade = .65+.45*absf(sin((x%16)/16.*PI))-(.4 if y%16<2 else 0.)+soft*.3
				"block":
					var row := y/16
					var over := (x+row*9)%DOTS
					shade = .85+noise.get_noise_2d((over/21)*40.,row*70.)*.7+dice.randf_range(-.1,.1)-(.5 if over%21==0 or y%16==0 else 0.)
			shade = snappedf(clampf(1.-deep+deep*shade,.12,1.15),.07)
			sheet.set_pixel(x,y,Color(shade,shade,shade).clamp())
	sheet.generate_mipmaps()
	prints[key] = ImageTexture.create_from_image(sheet)
	return prints[key]
