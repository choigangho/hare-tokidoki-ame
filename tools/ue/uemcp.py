"""켜져 있는 언리얼 에디터(MCP 서버 127.0.0.1:8000)에 명령을 보내는 작은 도구. 에디터를 다시 켜지 않고 바로 고칠 때 씀.

    python3 tools/ue/uemcp.py toolsets                 # 도구 묶음 목록
    python3 tools/ue/uemcp.py describe <묶음>           # 묶음 안 도구들
    python3 tools/ue/uemcp.py call <묶음> <도구> '<json 인자>'
    python3 tools/ue/uemcp.py py <파이썬 파일> [더 많은 파일]   # 에디터 안에서 파이썬 실행(묶음 이름은 자동으로 찾음)
"""
import sys, json, urllib.request, os

URL = "http://127.0.0.1:8000/mcp"
SID_FILE = os.path.join(os.environ.get("TMPDIR", "/tmp"), "uemcp_sid")
_id = [0]

def _post(body, sid=None):
    h = {"Content-Type": "application/json", "Accept": "application/json, text/event-stream"}
    if sid: h["Mcp-Session-Id"] = sid
    r = urllib.request.urlopen(urllib.request.Request(URL, json.dumps(body).encode(), h), timeout=600)
    txt = r.read().decode("utf8", "replace")
    if txt.lstrip().startswith("data:") or "\ndata:" in txt:   # SSE
        txt = "\n".join(l[5:] for l in txt.splitlines() if l.startswith("data:"))
    return r.headers.get("Mcp-Session-Id"), (json.loads(txt) if txt.strip() else None)

def session():
    if os.path.exists(SID_FILE):
        sid = open(SID_FILE).read().strip()
        try:
            _, r = _post({"jsonrpc": "2.0", "id": 0, "method": "tools/list"}, sid)
            if r and "result" in r: return sid
        except Exception: pass
    sid, _ = _post({"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {
        "protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "uemcp", "version": "1"}}})
    _post({"jsonrpc": "2.0", "method": "notifications/initialized"}, sid)
    open(SID_FILE, "w").write(sid)
    return sid

def tool(name, args, sid):
    _id[0] += 1
    _, r = _post({"jsonrpc": "2.0", "id": _id[0], "method": "tools/call", "params": {"name": name, "arguments": args}}, sid)
    if "error" in r: raise SystemExit(json.dumps(r["error"], ensure_ascii=False))
    out = []
    for c in r["result"].get("content", []):
        out.append(c.get("text", json.dumps(c, ensure_ascii=False)))
    return "\n".join(out)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
QUEUE = os.path.join(ROOT, "ue/Asagiri/Saved/ue_queue")

def run_py(files, timeout=900):
    """에디터 안 runner(tools/ue/py/init_unreal.py)에게 파이썬 파일을 넘기고 결과를 기다림."""
    import time, shutil
    os.makedirs(QUEUE, exist_ok=True)
    for f in files:
        name = time.strftime("%H%M%S_") + os.path.basename(f)
        tmp = os.path.join(QUEUE, name + ".tmp"); shutil.copy(f, tmp)
        src = open(f).read()
        # 이 셸의 환경변수 중 스크립트 설정용(REIMPORT·DRESS_*·FAB_*·SLIM_*·SHOT*·SCATTER_*)은 에디터 쪽으로 넘김
        # 에디터 프로세스는 계속 살아 있어서 지난번에 넘긴 값이 남음 → 같은 이름표의 옛 값은 먼저 지우고 넘김
        PRE = ("DRESS_", "FAB_", "SLIM_", "SHOT", "SCATTER_", "TREE_", "PLAY_", "PROPS_")
        env = {k: v for k, v in os.environ.items() if k == "REIMPORT" or k.startswith(PRE)}
        clr = f"[_os.environ.pop(_k) for _k in list(_os.environ) if _k == 'REIMPORT' or _k.startswith({PRE!r})]; "
        open(tmp, "w").write(f"__file__ = {os.path.abspath(f)!r}\nimport os as _os; {clr}_os.environ.update({env!r})\n" + src)
        job = os.path.join(QUEUE, name); os.replace(tmp, job)
        out = job[:-3] + ".out"; t0 = time.time()
        while not os.path.exists(out):
            if time.time() - t0 > timeout: raise SystemExit(f"시간 초과: {f} (에디터가 켜져 있나? runner 가 돌고 있나?)")
            time.sleep(0.3)
        txt = open(out).read(); os.remove(out)
        print(f"== {os.path.basename(f)}: " + txt)
        if txt.startswith("FAIL"): raise SystemExit(1)

def cam(name):
    """tools/ue/shots.json 의 샷 이름으로 에디터 뷰포트 카메라를 옮김(설계 좌표 m → 언리얼 cm)."""
    import math
    S = {s["name"]: s for s in json.load(open(os.path.join(ROOT, "tools/ue/shots.json")))}
    s = S[name]; e, a = s["eye"], s["at"]
    E = (e[0] * 100, -e[1] * 100, e[2] * 100); A = (a[0] * 100, -a[1] * 100, a[2] * 100)
    d = [A[i] - E[i] for i in range(3)]
    rot = {"pitch": math.degrees(math.atan2(d[2], math.hypot(d[0], d[1]))), "yaw": math.degrees(math.atan2(d[1], d[0])), "roll": 0}
    print(tool("call_tool", {"toolset_name": "EditorToolset.EditorAppToolset", "tool_name": "SetCameraTransform",
               "arguments": {"translation": dict(zip("xyz", E)), "rotation": rot}}, session()))

def shot(path=""):
    """에디터 화면 전체를 사용자가 보는 그대로 캡처(1초 안팎). 그림은 MCP 응답의 image 항목(base64)."""
    import base64
    _id[0] += 1
    _, r = _post({"jsonrpc": "2.0", "id": _id[0], "method": "tools/call", "params": {"name": "call_tool", "arguments": {
        "toolset_name": "EditorToolset.EditorAppToolset", "tool_name": "CaptureEditorImage", "arguments": {}}}}, session())
    img = [c for c in r.get("result", {}).get("content", []) if c.get("type") == "image"]
    if not img: print(json.dumps(r, ensure_ascii=False)[:300]); raise SystemExit(1)
    path = path or os.path.join(ROOT, "ue/Asagiri/Saved/Shots/editor.png")
    open(path, "wb").write(base64.b64decode(img[0]["data"])); print(path)

if __name__ == "__main__":
    a = sys.argv[1:]; sid = session()
    if not a or a[0] == "toolsets": print(tool("list_toolsets", {}, sid))
    elif a[0] == "describe": print(tool("describe_toolsets", {"toolset_names": a[1:]}, sid))
    elif a[0] == "schema": print(tool("describe_tools", {"tool_names": a[1:]}, sid))
    elif a[0] == "call": print(tool("call_tool", {"toolset_name": a[1], "tool_name": a[2], "arguments": json.loads(a[3]) if len(a) > 3 else {}}, sid))
    elif a[0] == "py": run_py(a[1:])
    elif a[0] == "shot": shot(a[1] if len(a) > 1 else "")
    elif a[0] == "cam": cam(a[1])
    elif a[0] == "top": print(tool(a[1], json.loads(a[2]) if len(a) > 2 else {}, sid))
