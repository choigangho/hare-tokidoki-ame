"""오노미치 8월 장면용 후보표. 수치는 임의 연출 가중치이며 관측 통계가 아니다."""
import argparse
import json
import random

PLACES = ('역전', '골목', '항구', '언덕', '정원')
# Larger weights favour a subject within one scene. The five columns follow PLACES.
WEIGHTS = {
    '집비둘기': (36, 9, 15, 4, 3),
    '참새': (27, 28, 14, 20, 21),
    '큰부리까마귀': (9, 10, 11, 10, 4),
    '제비': (10, 13, 15, 12, 6),
    '솔개': (3, 3, 21, 18, 2),
    '괭이갈매기': (0, 0, 3, 0, 0),
    '동박새': (0, 4, 0, 8, 12),
    '백할미새': (5, 2, 7, 1, 2),
    '고등어 고양이': (2, 11, 3, 5, 5),
    '삼색 고양이': (2, 9, 2, 5, 5),
    '밀잠자리': (1, 3, 4, 5, 8),
    '호랑나비': (1, 4, 0, 8, 13),
    '배추흰나비': (1, 5, 0, 8, 12),
}
DOG = '산책 동행 시바견'
FISH = '인공 수반 금붕어'


def candidates(place, *, walking_companion=False, artificial_basin=False):
    """Select candidates for a scene with the specified human and prop context."""
    i = PLACES.index(place)
    table = {name: weights[i] for name, weights in WEIGHTS.items() if weights[i]}
    if walking_companion:
        table[DOG] = (3, 7, 3, 6, 2)[i]
    if artificial_basin:
        table[FISH] = 5
    return table


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--place', choices=PLACES, help='생략하면 다섯 장소를 모두 표시')
    parser.add_argument('--walking-companion', action='store_true', help='함께 산책할 사람이 있는 장면')
    parser.add_argument('--artificial-basin', action='store_true', help='인공 수반이 있는 장면')
    parser.add_argument('--count', type=int, default=0, help='장소별 복원 추출 횟수')
    parser.add_argument('--seed', type=int, default=8)
    args = parser.parse_args()
    if args.count < 0:
        parser.error('--count는 0 이상이어야 합니다.')
    scenes = {}
    for place in (args.place,) if args.place else PLACES:
        table = candidates(place, walking_companion=args.walking_companion,
                           artificial_basin=args.artificial_basin)
        rng = random.Random(f'{args.seed}/{place}')
        scenes[place] = {
            '연출 가중치': table,
            '샘플': rng.choices(list(table), weights=list(table.values()), k=args.count)
        }
    print(json.dumps({'안내': __doc__, '장소': scenes}, ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()
