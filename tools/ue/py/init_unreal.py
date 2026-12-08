"""에디터가 켜질 때 언리얼이 자동으로 실행(DefaultEngine.ini 의 AdditionalPaths 로 이 폴더를 등록).
Saved/ue_queue/*.py 를 지켜보다가 들어오면 바로 실행하고 결과를 같은 이름 .out 에 쓴다.
→ 에디터를 다시 켜지 않고 tools/ue/uemcp.py py <파일> 로 고친다.
"""
import os, io, sys, time, traceback, contextlib, unreal

Q = os.path.join(unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_saved_dir()), "ue_queue")
os.makedirs(Q, exist_ok=True)
_st = {"t": 0.0}

def _run(path):
    out = io.StringIO(); ok = True
    t0 = time.time()
    try:
        src = open(path, encoding="utf8").read()
        g = {"__name__": "__main__", "__file__": path, "unreal": unreal}
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
            exec(compile(src, path, "exec"), g)
    except BaseException:
        ok = False; out.write(traceback.format_exc())
    res = path[:-3] + ".out"
    with open(res + ".tmp", "w", encoding="utf8") as f:
        f.write(("OK" if ok else "FAIL") + f" {time.time() - t0:.1f}s\n" + out.getvalue())
    os.replace(res + ".tmp", res)
    os.remove(path)

def _tick(dt):
    _st["t"] += dt
    if _st["t"] < 0.3: return
    _st["t"] = 0.0
    try:
        jobs = sorted(f for f in os.listdir(Q) if f.endswith(".py"))
    except FileNotFoundError:
        return
    if jobs: _run(os.path.join(Q, jobs[0]))

unreal.register_slate_post_tick_callback(_tick)
unreal.log("[runner] watching " + Q)
