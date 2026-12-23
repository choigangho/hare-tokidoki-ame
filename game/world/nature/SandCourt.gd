class_name SandCourt
## 신사 아랫마당의 모래 자리. tools/world 의 shrine_yard.py(WEST_COURT, EAST_COURT)와 shrine_west.py(COURT)와 같은 모양이다.
## z 는 부호가 반대이고, 셰이더 배열 크기에 맞춰 긴 변의 가운데에 점을 더해 모두 열다섯 점이다.
const WEST := [Vector2(262.2,-203.4),Vector2(267.6,-199.8),Vector2(271.2,-201.9),Vector2(274.2,-203.4),Vector2(276.8,-204.8),Vector2(277,-209.3),Vector2(279.6,-211.3),Vector2(287.8,-213.4),Vector2(291,-219.2),Vector2(287.6,-221.4),Vector2(283.3,-218.8),Vector2(279,-216.2),Vector2(270.2,-212.9),Vector2(263.8,-214.3),Vector2(260.4,-209)]
const EAST := [Vector2(285.6,-213.2),Vector2(290.6,-213.3),Vector2(291.2,-211.6),Vector2(291.9,-206.6),Vector2(296.6,-206.6),Vector2(300.6,-208.6),Vector2(303.6,-211.6),Vector2(304.4,-216.4),Vector2(304,-220.6),Vector2(300.2,-219.9),Vector2(296.6,-218.6),Vector2(292.6,-218.6),Vector2(291.4,-220.6),Vector2(287,-219.4),Vector2(286.3,-216.3)]
const GARDEN := [Vector2(271.4,-203.2),Vector2(270.9,-199),Vector2(270.6,-196.2),Vector2(268,-194.9),Vector2(263,-194.9),Vector2(258,-195.6),Vector2(255,-197.4),Vector2(254.2,-200.6),Vector2(255.4,-204.6),Vector2(256.4,-208),Vector2(258.8,-211.4),Vector2(262.6,-213.2),Vector2(266.4,-211),Vector2(269.2,-208.4),Vector2(271.6,-206.4)]

static func fit(soil: ShaderMaterial) -> void:
	soil.set_shader_parameter("sand_west",PackedVector2Array(WEST))
	soil.set_shader_parameter("sand_east",PackedVector2Array(EAST))
	soil.set_shader_parameter("sand_garden",PackedVector2Array(GARDEN))
	soil.set_shader_parameter("has_sand",true)
