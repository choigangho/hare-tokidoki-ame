# 내려받은 CC0 녹음 효과음을 게임 소리 이름으로 옮김(합성 bake_sfx.py 보다 우선)
#   python3 tools/style/import_sfx.py <압축 푼 폴더들이 든 곳>
#     그 안에 x_kenney_impact/, x_kenney_rpg/ (Kenney, CC0, kenney.nl), x_aleksic_sounds/ (Luka Aleksic, CC0, itch.io) 가 있어야 함
# 옮긴 이름은 assets/audio/sfx/recorded.txt 에 적음 → bake_sfx.py 는 그 이름을 다시 합성하지 않음.
# Sfx.gd 는 <이름>.ogg 를 먼저, 없으면 <이름>.wav 를 씀.
import os, sys, shutil, wave
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/audio/sfx")
MAP = {   # 게임 이름: (묶음, 원래 파일)
    **{f"step_concrete_{i}": ("x_kenney_impact", f"footstep_concrete_00{i}.ogg") for i in range(4)},
    **{f"step_wood_{i}": ("x_kenney_impact", f"footstep_wood_00{i}.ogg") for i in range(4)},
    **{f"step_tatami_{i}": ("x_kenney_impact", f"footstep_carpet_00{i}.ogg") for i in range(4)},   # 다다미 녹음이 없어 카펫으로(낮게 틂)
    "wood_open": ("x_kenney_rpg", "doorOpen_1.ogg"),
    "wood_close": ("x_kenney_rpg", "doorClose_1.ogg"),
    "metal_open": ("x_kenney_rpg", "metalLatch.ogg"),
    "metal_close": ("x_kenney_impact", "impactMetal_medium_000.ogg"),
    "fridge_close": ("x_kenney_impact", "impactSoft_heavy_001.ogg"),
    "lid_open": ("x_kenney_impact", "impactGeneric_light_000.ogg"),
    "lid_close": ("x_kenney_impact", "impactPlate_light_000.ogg"),
    "bag_pick": ("x_kenney_rpg", "cloth1.ogg"),
    "bag_drop": ("x_kenney_impact", "impactSoft_heavy_000.ogg"),
    "slide_open": ("x_aleksic_sounds", "drawer_open.wav"),        # 나무 미닫이 녹음이 없어 나무 서랍으로
    "slide_close": ("x_aleksic_sounds", "drawer_close.wav"),
    "switch": ("x_aleksic_sounds", "switch_on.wav"),
}


def water_loop(src, dst):
    """수도 녹음(4 s)에서 틀고 잠그는 앞뒤를 잘라 가운데만, 끝을 처음에 겹쳐 끊김 없이 돌게."""
    w = wave.open(src); sr = w.getframerate()
    y = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float32) / 32768
    env = np.convolve(np.abs(y), np.ones(int(sr * 0.05)) / (sr * 0.05), "same")
    on = np.where(env > env.max() * 0.35)[0]
    a, b = on[0] + int(0.25 * sr), on[-1] - int(0.25 * sr)
    seg = y[a:b]; x = int(0.4 * sr)
    out = seg[:-x].copy(); r = np.linspace(0, 1, x)
    out[:x] = out[:x] * np.sqrt(r) + seg[-x:] * np.sqrt(1 - r)
    out = out / (np.abs(out).max() + 1e-9) * 0.5
    with wave.open(dst, "wb") as o:
        o.setnchannels(1); o.setsampwidth(2); o.setframerate(sr)
        o.writeframes((out * 32767).astype(np.int16).tobytes())
    return len(out) / sr


def find(root, pack, fn):
    for d, _, fs in os.walk(os.path.join(root, pack)):
        if fn in fs: return os.path.join(d, fn)
    raise FileNotFoundError(f"{pack}/{fn}")


def main(root):
    names = []
    for name, (pack, fn) in MAP.items():
        src = find(root, pack, fn); ext = os.path.splitext(fn)[1]
        for e in (".wav", ".ogg"):                       # 같은 이름의 다른 형식(합성본) 지움
            for p in (os.path.join(OUT, name + e), os.path.join(OUT, name + e + ".import")):
                if os.path.exists(p): os.remove(p)
        shutil.copyfile(src, os.path.join(OUT, name + ext)); names.append(name)
    s = water_loop(find(root, "x_aleksic_sounds", "tap_water.wav"), os.path.join(OUT, "water_loop.wav"))
    names.append("water_loop")
    open(os.path.join(OUT, "recorded.txt"), "w").write("\n".join(names) + "\n")
    print(len(names), "recorded sounds; water loop", round(s, 2), "s")


if __name__ == "__main__":
    main(sys.argv[1])
