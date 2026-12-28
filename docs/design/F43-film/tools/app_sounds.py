import math, random, struct, wave

RATE = 24000
OUT = 'assets/sounds/intro_video'
noise = random.Random(3)


def click(s):
    return 0 if s < 0 else .34 * noise.uniform(-1, 1) * math.exp(-s * 110) + .12 * math.sin(2 * math.pi * 1700 * s) * math.exp(-s * 130)


def tap(s):
    return .16 * math.sin(2 * math.pi * (900 - 5000 * s) * s) * math.exp(-s * 95) if s < .05 else 0


def shutter(s):
    return click(s - .06) * (s < .12) + .8 * click(s - .15)


def bell(s, pitch):
    return 0 if s < 0 else .13 * (math.sin(2 * math.pi * pitch * s) + .3 * math.sin(4 * math.pi * pitch * s)) * math.exp(-s * 8) * min(1, s * 200)


def notification(s):
    return bell(s - .12, 784) + bell(s - .24, 1175)


for name, length, sound in (('tap', .12, tap), ('shutter', .3, shutter), ('notification', .84, notification)):
    with wave.open(f'{OUT}/{name}.wav', 'wb') as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, sound(i / RATE))) * 32767)) for i in range(int(length * RATE))))
