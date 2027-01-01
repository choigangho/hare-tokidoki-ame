"""라멘집에 드나드는 손님(Guests.gd). 처마 밑에서 기다리고, 걸상에서 일어나 나가고, 점원이 말 없이 손짓해 들인다.
    python3 tools/pixel/draw.py people ln_suit_rise …      (이름은 아래 CLIPS)"""
import functools

import figure, people
from people import S_, furled, keys, phone


def step(a, b, u): u = min(1, max(0, (u - a) / (b - a))); return u * u * (3 - 2 * u)


def rise(held, t):
    """값을 턱에 올려 두고 → 상을 짚고 → 허리를 숙이며 일어선다. 거꾸로 돌리면 앉는 동작이다"""
    pay = step(.0, .16, t) * (1 - step(.24, .38, t)); lean = step(.24, .46, t) * (1 - step(.58, .92, t)); up = step(.40, .86, t); mix = lambda a, b: a + (b - a) * up
    push = step(.28, .42, t) * (1 - step(.56, .74, t))
    return dict(sit=1 if up < .5 else 0, hip=(0, mix(.52, .945), mix(-.02, 0)), lean=.12 + .42 * lean + .10 * pay - .08 * up, nod=.24 - .18 * up + .16 * lean,
                feet=((mix(-.10, -.09), mix(.24, .075), mix(.30, .03)), (mix(.12, .11), mix(.22, .075), mix(.26, -.02))),
                hands=((mix(-.15, -.225), mix(.84, .80) - .01 * push, mix(.28, .05) + .14 * push), (mix(.14, .235) - .04 * pay, mix(.86, .82) + .20 * pay - .03 * push, mix(.28, .06) + .22 * pay + .14 * push)),
                hold=list(held) if up > .9 else [], blink=.5 < t < .58, mouth=0, pole=(.5, -.85, -.2))


def go(held, t): return people.walk(t, tuple(held))


def wait_coat(t):
    """접은 우산을 짚고 창 안을 들여다보다가 한 발로 무게를 옮긴다"""
    s = S_(t); g = keys(t, (0, 0), (.30, 0), (.42, 1), (.70, 1), (.82, 0)); b = .004 * S_(t, 2)
    return dict(hip=(.018 * s, .948 + b, 0), side=.03 * s, lean=.03 + .05 * g, nod=.10 + .05 * g, look=-.15 + .55 * g, blink=.24 < t < .29 or .84 < t < .88, feet=((-.085, .075, .01), (.125, .075, -.02)),
                hands=((-.20, .82 + b, .07), (.215, .86 + b, .13)), hold=[furled])


def wait_student(t):
    """휴대폰을 보다가 줄이 줄었나 고개를 든다"""
    g = keys(t, (0, 0), (.52, 0), (.60, 1), (.80, 1), (.90, 0)); s = S_(t); b = .004 * S_(t, 2)
    return dict(hip=(-.014 * s, .948 + b, 0), side=-.02 * s, lean=.04, nod=.46 - .40 * g, look=.55 * g, blink=.50 < t < .55, feet=((-.11, .075, .03), (.09, .075, -.01)), hands=((-.215, .80 + b, .05), (.09, 1.15 - .05 * g, .29)), hold=[phone])


def call(t):
    """밖을 보고 손바닥을 아래로 해 두 번 부른 뒤 빈자리를 편 손으로 가리킨다"""
    up = step(.04, .16, t) * (1 - step(.86, .98, t)); flap = S_(t, 7) * (step(.14, .18, t) * (1 - step(.44, .50, t))); aim = step(.50, .62, t) * (1 - step(.86, .96, t))
    return dict(hip=(.01, .94, .02 * up), lean=.06 + .06 * up, nod=.06 + .14 * aim, look=.1 - .5 * aim, blink=.47 < t < .52, feet=((-.10, .075, .02), (.11, .075, -.02)),
                hands=((-.20 - .22 * aim, .86 + .26 * aim, .10 + .24 * aim), (.22 + .05 * up * (1 - aim), .84 + up * (1 - aim) * (.56 + .05 * flap), .08 + up * (1 - aim) * (.24 - .05 * flap))), mouth=0, pole=(.8, -.6, -.1))


P = functools.partial
CLIPS = {"ln_suit_rise": ("suit", P(rise, (furled,)), 14, 11, 16), "ln_coat_rise": ("coat", P(rise, (furled,)), 14, 11, 16), "ln_student_rise": ("student", P(rise, ()), 14, 11, 16),
         "ln_suit_go": ("suit", P(go, (furled,)), 14, 14, 16), "ln_coat_go": ("coat", P(go, (furled,)), 14, 14, 16), "ln_student_go": ("student", P(go, ()), 14, 14, 16),
         "ln_coat_wait": ("coat", wait_coat, 16, 4, 16), "ln_student_wait": ("student", wait_student, 16, 4, 16), "ln_coat_eat": ("coat", people.eat, 20, 8, 16), "ln_student_eat": ("student", people.eat, 20, 9, 16),
         "ln_mate_call": ("mate", call, 20, 10, 16)}
figure.FINE |= set(CLIPS)


def draw(): pass
