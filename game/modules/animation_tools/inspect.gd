extends SceneTree
func _init() -> void:
	for p: String in ["res://modules/story/chars/shiori/shiori.vrm", "res://modules/story/anim/ual/UAL1_Standard.glb"]:
		var s: Node = (load(p) as PackedScene).instantiate()
		print("== ", p, " root=", s.get_class(), " script=", s.get_script())
		for sk: Node in s.find_children("*", "Skeleton3D", true, false):
			var k := sk as Skeleton3D
			var names: PackedStringArray = []
			for i in k.get_bone_count(): names.append(k.get_bone_name(i))
			print("skel ", s.get_path_to(k), " n=", k.get_bone_count(), " ", ", ".join(names.slice(0, 60)))
		for ap: Node in s.find_children("*", "AnimationPlayer", true, false):
			var a := ap as AnimationPlayer
			print("anims ", a.get_animation_list().size(), ": ", ", ".join(a.get_animation_list()))
		for mi: Node in s.find_children("*", "MeshInstance3D", true, false):
			print("mesh ", mi.name, " aabb=", (mi as MeshInstance3D).get_aabb())
	quit()
