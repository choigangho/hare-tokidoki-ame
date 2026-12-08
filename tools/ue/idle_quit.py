"""메모리 재기용: L_Blockout 을 연 채로 N초 가만히 있다가 에디터를 닫는다(measure_mem.sh 가 부름)."""
import os, unreal
N = float(os.environ.get("UE_IDLE_SEC", "75"))
st = {"t": 0.0}
def tick(dt):
    st["t"] += min(dt, 0.5)
    if st["t"] > N:
        unreal.unregister_slate_post_tick_callback(h); unreal.log("[idle] quit"); unreal.SystemLibrary.quit_editor()
h = unreal.register_slate_post_tick_callback(tick)
