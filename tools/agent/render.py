"""맥에서 Godot 4.8의 내장 화면으로 마을을 촬영한다. 창 모드로 대체하지 않는다."""
import argparse
import os
from pathlib import Path
import socket
import subprocess
import sys
import threading

GAME = Path(__file__).resolve().parents[2] / "game"
GODOT = Path.home() / "Downloads/Godot.app/Contents/MacOS/Godot"


def drain(listener):
    # 내장 화면에 필요한 로컬 디버거 연결. 입력과 제어 명령을 보내지 않는다.
    try:
        with listener.accept()[0] as connection:
            while connection.recv(65536):
                pass
    except OSError:
        pass  # 자식 프로세스 종료


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, default=GODOT)
    parser.add_argument("--timeout", type=float, default=180)
    parser.add_argument("--resolution")
    parser.add_argument("--renderer", choices=("mobile", "forward_plus"), help="비우면 프로젝트 기본값")
    parser.add_argument("--script", help="촬영 또는 성능 검사 스크립트")
    parser.add_argument("args", nargs=argparse.REMAINDER, help="-- 뒤에 시점 옵션을 지정")
    options = parser.parse_args()
    if sys.platform != "darwin" or not options.godot.is_file():
        parser.error("맥용 Godot 4.8 실행 파일이 필요합니다.")
    if options.args and options.args[0] != "--":
        parser.error("게임 인자는 -- 뒤에 적으세요.")
    with socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        listener.listen(1)
        threading.Thread(target=drain, args=(listener,), daemon=True).start()
        command = [str(options.godot), "--path", str(GAME), "--embedded",
                   "--display-driver", "embedded", "--wid", "1", "--editor-pid", str(os.getpid()),
                   "--audio-driver", "Dummy", "--ignore-error-breaks",
                   "--remote-debug", f"tcp://127.0.0.1:{listener.getsockname()[1]}"]
        if options.resolution:
            command.extend(["--resolution", options.resolution])
        if options.renderer:
            command.extend(["--rendering-method", options.renderer])
        if options.script:
            command.extend(["--script", options.script])
        command.extend(["--", "--agent-render"])
        if not options.script:
            command.append("--shot")
        command.extend(options.args[1:])
        try:
            return subprocess.run(command, timeout=options.timeout).returncode
        except subprocess.TimeoutExpired:
            print("[town] 백그라운드 렌더링 시간 초과", file=sys.stderr)
            return 124


if __name__ == "__main__":
    sys.exit(main())
