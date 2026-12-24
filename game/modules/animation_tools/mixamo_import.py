"""modules/story/anim/mixamo/*.fbx.import 에 휴머노이드 리타깃 설정을 넣음(UAL 과 같은 설정, remove_tracks 는 꼭 false: 4.7 에서 트랙이 깨짐)."""
import glob, re, sys
SUB = '''_subresources={
"nodes": {
"PATH:Skeleton3D": {
"retarget/bone_map": Resource("res://modules/story/anim/mixamo_bonemap.tres"),
"retarget/bone_renamer/rename_bones": true,
"retarget/bone_renamer/unique_node/make_unique": true,
"retarget/bone_renamer/unique_node/skeleton_name": "GeneralSkeleton",
"retarget/remove_tracks/except_bone_transform": false,
"retarget/remove_tracks/unimportant_positions": false,
"retarget/remove_tracks/unmapped_bones": false,
"retarget/rest_fixer/apply_node_transforms": true,
"retarget/rest_fixer/normalize_position_tracks": true,
"retarget/rest_fixer/overwrite_axis": true,
"retarget/rest_fixer/fix_silhouette/enable": true
}
}
}'''
for p in glob.glob(sys.argv[1] + "/*.fbx.import"):
    s = open(p).read()
    s = re.sub(r"_subresources=\{.*?\n(?=fbx/importer)", SUB + "\n", s, flags=re.S)
    s = s.replace("animation/remove_immutable_tracks=true", "animation/remove_immutable_tracks=false")
    open(p, "w").write(s); print("설정", p)
