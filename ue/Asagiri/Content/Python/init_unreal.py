# 프로젝트 Content/Python 은 에디터가 켜질 때 자동 실행됨 → 저장소의 tools/ue/py/init_unreal.py(runner)를 불러옴
import os
_p = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../../../tools/ue/py/init_unreal.py"))
exec(compile(open(_p, encoding="utf8").read(), _p, "exec"), {"__file__": _p, "__name__": "runner"})
