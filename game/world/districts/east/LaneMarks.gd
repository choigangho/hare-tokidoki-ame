class_name HareLaneMarks
## 창고집과 석축 사이 골목(N097)의 벽과 바닥에 붙인 자국. 자리는 tests/Walls.gd 로 재고, 모양은 거리 사진을 보고 골랐다.
const BANK_A := Vector3(.76,.09,.64)
const BANK_B := Vector3(.46,.09,.88)
const SHED := Vector3(-.95,0,.31)

static func build(parent: Node3D,ground: Callable) -> void:
	var marks := HareMarks.new(97)
	marks.name = "LaneMarks"
	marks.ground = ground
	parent.add_child(marks)
	# 석축 윗선에서 내려온 물때와 벽 밑의 이끼
	var top := PackedVector3Array([Vector3(345.86,16.33,-182.76),Vector3(346.25,16.33,-183.21),Vector3(346.78,16.33,-183.80)])
	var bend := PackedVector3Array([Vector3(346.94,16.33,-183.90),Vector3(347.32,16.33,-184.10),Vector3(347.81,16.33,-184.36),Vector3(348.48,16.32,-184.72),Vector3(349.10,16.32,-185.06),Vector3(349.53,16.32,-185.31),Vector3(350.53,16.25,-185.87)])
	marks.strip("cap",top,BANK_A,1.25,1.7)
	marks.strip("cap",bend,BANK_B,1.1,1.6)
	marks.strip("moss",PackedVector3Array([Vector3(346.30,13.0,-182.82),Vector3(346.87,13.0,-183.50)]),BANK_A,.55)
	marks.strip("moss",PackedVector3Array([Vector3(346.98,13.02,-183.59),Vector3(347.51,13.02,-183.87),Vector3(348.10,13.06,-184.18),Vector3(348.97,13.12,-184.65),Vector3(349.89,13.3,-185.19),Vector3(350.48,13.4,-185.54)]),BANK_B,.6)
	# 돌 틈으로 물이 새어 나온 자리. 사진에서는 풀빛이 돈다.
	marks.put("drip",Vector3(346.50,15.62,-183.33),BANK_A,Vector2(.8,1.7),1.9)
	marks.put("drip",Vector3(348.02,15.55,-184.39),BANK_B,Vector2(1.1,1.9),2.)
	marks.put("drip",Vector3(349.60,15.50,-185.25),BANK_B,Vector2(1.2,1.7),1.8)
	for item: Array in [[Vector3(347.30,14.75,-183.92),Vector2(.9,1.2)],[Vector3(348.62,14.35,-184.59),Vector2(1.3,1.3)],[Vector3(350.05,14.6,-185.40),Vector2(1.4,1.2)]]:
		marks.put("stain",item[0],BANK_B,item[1],1.1,0.,Color("333c20"))
	marks.put("lichen",Vector3(346.60,14.35,-183.30),BANK_A,Vector2(.7,.7))
	marks.put("lichen",Vector3(348.20,13.75,-184.29),BANK_B,Vector2(.9,.7))
	# 흰 함석벽: 못과 이음매에서 번진 녹, 벗겨진 칠, 비에 튄 흙
	marks.strip("foot",PackedVector3Array([Vector3(348.83,13.0,-181.68),Vector3(349.06,13.0,-180.92),Vector3(349.36,13.0,-179.96)]),SHED,.75,1.1)
	marks.strip("cap",PackedVector3Array([Vector3(348.83,15.72,-181.68),Vector3(349.06,15.72,-180.92),Vector3(349.36,15.72,-179.96)]),SHED,.6,.8)
	for item: Array in [[-181.52,15.05,.22,.75],[-181.13,14.62,.16,.5],[-180.98,16.35,.2,.6],[-180.62,15.2,.26,.8]]:
		marks.put("rust",Vector3(348.83+(item[0]+181.68)*.306,item[1],item[0]),SHED,Vector2(item[2],item[3]))
	marks.put("peel",Vector3(348.90,13.95,-181.42),SHED,Vector2(.42,.6),1.,0.,Color("6f5b47"))
	# 바닥: 배관을 묻고 때운 아스팔트, 금, 벽 밑에 모인 낙엽
	marks.put("tarmac",Vector3(347.75,13.012,-182.55),Vector3.UP,Vector2(.95,2.5),1.,-.82)
	marks.put("crack",Vector3(347.05,13.012,-182.35),Vector3.UP,Vector2(1.2,1.2),1.,.6)
	for item: Array in [[346.75,-183.05,.5],[347.45,-183.62,.6],[348.55,-184.22,.55],[348.55,-181.75,.4]]:
		marks.put("leaves",Vector3(item[0],13.014,item[1]),Vector3.UP,Vector2(item[2],item[2]),1.,item[0])
	marks.finish()
