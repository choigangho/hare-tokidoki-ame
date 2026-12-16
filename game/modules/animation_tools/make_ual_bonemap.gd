extends SceneTree
## Quaternius UAL(언리얼 마네킹 뼈 이름) → Godot 휴머노이드 BoneMap. 한 번 돌려 modules/story/anim/ual_bonemap.tres 를 만듦.
func _init() -> void:
	var m := {
		"Root": "root", "Hips": "pelvis", "Spine": "spine_01", "Chest": "spine_02", "UpperChest": "spine_03",
		"Neck": "neck_01", "Head": "Head",
	}
	for s: String in ["Left", "Right"]:
		var x := "_l" if s == "Left" else "_r"
		m[s + "Shoulder"] = "clavicle" + x
		m[s + "UpperArm"] = "upperarm" + x
		m[s + "LowerArm"] = "lowerarm" + x
		m[s + "Hand"] = "hand" + x
		m[s + "UpperLeg"] = "thigh" + x
		m[s + "LowerLeg"] = "calf" + x
		m[s + "Foot"] = "foot" + x
		m[s + "Toes"] = "ball" + x
		m[s + "ThumbMetacarpal"] = "thumb_01" + x
		m[s + "ThumbProximal"] = "thumb_02" + x
		m[s + "ThumbDistal"] = "thumb_03" + x
		for f: Array in [["Index", "index"], ["Middle", "middle"], ["Ring", "ring"], ["Little", "pinky"]]:
			m[s + String(f[0]) + "Proximal"] = String(f[1]) + "_01" + x
			m[s + String(f[0]) + "Intermediate"] = String(f[1]) + "_02" + x
			m[s + String(f[0]) + "Distal"] = String(f[1]) + "_03" + x
	var bm := BoneMap.new()
	bm.profile = SkeletonProfileHumanoid.new()
	for k: String in m:
		bm.set_skeleton_bone_name(StringName(k), StringName(m[k]))
	print("[anim] BoneMap 저장 ", ResourceSaver.save(bm, "res://modules/story/anim/ual_bonemap.tres"))
	quit()
