"""본편의 실행 경로, UID와 점검용 묶음의 필수 입력을 검사한다."""
from pathlib import Path
import argparse
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
GAME = ROOT / 'game'
sys.path.insert(0, str(ROOT / 'tools/build'))
from portable import LOCAL_FALLBACKS, files


def check(full):
    problems = []
    paths = set(files())
    uids = {}
    for path in sorted(paths):
        rel = path.relative_to(ROOT)
        if not full and GAME / 'generated' in path.parents and path.name != '.gdignore':
            continue
        if not path.is_file():
            problems.append(f'누락 {rel}')
            continue
        if path.suffix == '.uid':
            uid = path.read_text().strip()
            if not uid.startswith('uid://') or not path.with_suffix('').exists():
                problems.append(f'잘못된 UID 파일 {rel}')
            if uid in uids:
                problems.append(f'UID 중복 {rel} / {uids[uid]}')
            uids[uid] = rel
        if path.suffix not in {'.gd', '.gdshader', '.gdshaderinc', '.tscn', '.godot'}:
            continue
        if path.suffix in {'.gd', '.gdshader', '.gdshaderinc'} and Path(str(path)+'.uid') not in paths:
            problems.append(f'UID 누락 {rel}')
        for target in re.findall(r'["\x27]res://([^"\x27]+)["\x27]', path.read_text()):
            if '..' in Path(target).parts or target.startswith('/'):
                problems.append(f'게임 폴더 밖 참조 {rel} → {target}')
            elif target in LOCAL_FALLBACKS:
                if GAME / target in paths or GAME / LOCAL_FALLBACKS[target] not in paths:
                    problems.append(f'로컬 전용 재질과 대체 경로 확인 {rel} → {target}')
            elif not target.endswith('/') and '%' not in target and GAME / target not in paths:
                problems.append(f'실행 묶음에 없는 경로 {rel} → {target}')
    if full and not problems:
        sys.path.insert(0, str(ROOT / 'tools/world'))
        import occluder_key
        if not occluder_key.fresh(GAME / 'generated'):
            problems.append('가림 자료가 지금의 집·땅과 다름: python3 tools/world/occluders.py 실행 필요')
    return problems


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--full', action='store_true', help='생성된 전체 지도도 확인')
    errors = check(parser.parse_args().full)
    if errors:
        sys.exit('\n'.join(errors))
    print('본편 경로·UID·실행 자료 검사 통과')
