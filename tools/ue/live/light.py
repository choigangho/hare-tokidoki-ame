"""열린 맵의 조명을 그 자리에서 맞춤(ue_build.py 의 조명과 같은 값). uemcp.py py 로 실행."""
import unreal
acts = {a.get_actor_label(): a for a in unreal.get_editor_subsystem(unreal.EditorActorSubsystem).get_all_level_actors()}
sun = acts["Sun"].get_component_by_class(unreal.DirectionalLightComponent)
sun.set_editor_property("mobility", unreal.ComponentMobility.MOVABLE)
sky = acts["SkyLight"].get_component_by_class(unreal.SkyLightComponent)
sky.set_editor_property("mobility", unreal.ComponentMobility.MOVABLE)   # 스테이셔너리는 정적 조명 꺼서 안 먹음 → 그늘 새까맸던 원인
sky.set_editor_property("intensity", 1.5)
sky.set_editor_property("lower_hemisphere_is_black", False)
sky.set_editor_property("lower_hemisphere_color", unreal.LinearColor(0.32, 0.31, 0.28, 1.0))
sky.recapture_sky()
for k in ("FillSky", "SkyAtmosphere"):
    if k in acts: unreal.get_editor_subsystem(unreal.EditorActorSubsystem).destroy_actor(acts[k]); print("removed", k)
print("sun", sun.get_editor_property("mobility"), "sky", sky.get_editor_property("mobility"), sky.get_editor_property("intensity"))
