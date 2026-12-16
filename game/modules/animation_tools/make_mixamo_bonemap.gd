extends SceneTree
## Mixamo(mixamorig_ 뼈 이름, Godot FBX 가져오기 뒤) → Godot 휴머노이드 BoneMap. modules/story/anim/mixamo_bonemap.tres
func _init() -> void:
	var p := "mixamorig_"
	var m := {"Hips": "Hips", "Spine": "Spine", "Chest": "Spine1", "UpperChest": "Spine2", "Neck": "Neck", "Head": "Head"}
	for s: String in ["Left", "Right"]:
		m[s + "Shoulder"] = s + "Shoulder"
		m[s + "UpperArm"] = s + "Arm"
		m[s + "LowerArm"] = s + "ForeArm"
		m[s + "Hand"] = s + "Hand"
		m[s + "UpperLeg"] = s + "UpLeg"
		m[s + "LowerLeg"] = s + "Leg"
		m[s + "Foot"] = s + "Foot"
		m[s + "Toes"] = s + "ToeBase"
		m[s + "ThumbMetacarpal"] = s + "HandThumb1"
		m[s + "ThumbProximal"] = s + "HandThumb2"
		m[s + "ThumbDistal"] = s + "HandThumb3"
		for f: Array in [["Index", "Index"], ["Middle", "Middle"], ["Ring", "Ring"], ["Little", "Pinky"]]:
			m[s + String(f[0]) + "Proximal"] = s + "Hand" + String(f[1]) + "1"
			m[s + String(f[0]) + "Intermediate"] = s + "Hand" + String(f[1]) + "2"
			m[s + String(f[0]) + "Distal"] = s + "Hand" + String(f[1]) + "3"
	var bm := BoneMap.new()
	bm.profile = SkeletonProfileHumanoid.new()
	for k: String in m:
		bm.set_skeleton_bone_name(StringName(k), StringName(p + String(m[k])))
	print("[anim] Mixamo BoneMap 저장 ", ResourceSaver.save(bm, "res://modules/story/anim/mixamo_bonemap.tres"))
	quit()
