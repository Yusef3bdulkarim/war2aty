import os, sys
from concurrent.futures import ThreadPoolExecutor
from PIL import Image, ImageChops, ImageDraw

SCRATCH, SOURCE = sys.argv[1:]
OUT = 'assets/images/intro_video'
SURFACE, CARD, CAPSULE = (245, 244, 239), (255, 255, 255), (228, 241, 242)
os.makedirs(OUT, exist_ok=True)


def page(name, mode='RGB'):
    return Image.open(f'{SCRATCH}/cap/{name}.png').convert(mode)


def drawn(name):
    return Image.open(f'{SCRATCH}/wa/{name}.png').convert('RGBA')


def cut(image, left, top, width, height):
    return image.crop(tuple(round(v * 3) for v in (left, top, left + width, top + height)))


def fill(image, left, top, width, height, color):
    ImageDraw.Draw(image).rectangle([round(left * 3), round(top * 3), round((left + width) * 3) - 1, round((top + height) * 3) - 1], fill=color)


def seen_through(black, white):
    behind = ImageChops.difference(white, black).split()
    alpha = ImageChops.invert(ImageChops.lighter(ImageChops.lighter(behind[0], behind[1]), behind[2]))
    out = Image.new('RGBA', black.size)
    out.putdata([(0, 0, 0, 0) if not a else (min(255, r * 255 // a), min(255, g * 255 // a), min(255, b * 255 // a), a)
                 for (r, g, b), a in zip(black.getdata(), alpha.getdata())])
    return out


def middle(a, b, c):
    return ImageChops.lighter(ImageChops.darker(a, b), ImageChops.darker(ImageChops.lighter(a, b), c))


def waiting():
    still = middle(page('wait_1'), page('wait_3'), page('wait_5'))
    fill(still, 143, 514, 38, 25, CAPSULE)
    fill(still, 150, 600, 60, 16, SURFACE)
    return cut(still, 40, 200, 280, 400)


def cards(prefix, ids, tops, height):
    lit = page(f'{prefix}_plain')
    for card, (top, tall) in zip(ids, tops):
        shot = page(f'{prefix}_{card}')
        fill(shot, 34, top + 30, 18, 18, shot.getpixel((34 * 3, (top + 26) * 3)))
        box = tuple(round(v * 3) for v in (16, top, 344, top + tall))
        lit.paste(shot.crop(box), box[:2])
    return cut(page(f'{prefix}_plain'), 16, 148, 328, height), cut(lit, 16, 148, 328, height)


def player(name, top):
    bar = cut(page(name), 0, top, 360, 80)
    fill(bar, 240, 47, 38, 20, CARD)
    return bar


LETTER = (['explain', 'todo', 'date', 'caution', 'contact', 'place'],
          [(148, 150), (310, 150), (472, 199), (683, 150), (845, 148), (1005, 181)])
feed = Image.open(f'{SOURCE}/work/letter_feed.png').convert('RGB')
letter, letter_lit = cards('letter', *LETTER, 1038)
bill, bill_lit = cards('bill', ['explain'], [(148, 150)], 505)
dock = seen_through(cut(page('camera_black'), 40, 640, 280, 156), cut(page('camera_white'), 40, 640, 280, 156))
photo = lambda name: Image.open(f'{SOURCE}/work/{name}.jpg').convert('RGB').resize((1080, 1440), Image.LANCZOS)
pictures = {
    'home_before': page('home_before'),
    'home_after': page('home_after'),
    'camera_feed': feed.crop((0, 138, 1080, 2262)),
    'camera_bar': cut(page('camera_black'), 0, 0, 360, 92),
    'camera_dock': dock,
    'letter_photo': photo('letter_photo'),
    'crop_letter': page('crop_letter'),
    'waiting': waiting(),
    'letter_header': cut(page('letter_plain'), 0, 0, 360, 132),
    'letter_cards': letter,
    'letter_cards_lit': letter_lit,
    'player_reading': player('letter_plain', 1320),
    'player_done': player('letter_done', 1320),
    'whatsapp_notification': cut(drawn('notif4'), 0, 0, 344, 84),
    'whatsapp_chat': cut(drawn('chat4'), 0, 0, 360, 800).convert('RGB'),
    'whatsapp_photo': cut(drawn('viewer4'), 0, 0, 360, 800).convert('RGB'),
    'whatsapp_menu': cut(drawn('menu4'), 8, 64, 206, 334).convert('RGB'),
    'share_sheet': cut(drawn('sheet4'), 0, 360, 360, 440).convert('RGB'),
    'bill_photo': photo('bill_photo'),
    'crop_bill': page('crop_bill'),
    'bill_header': cut(page('bill_plain'), 0, 0, 360, 132),
    'bill_cards': bill,
    'bill_cards_lit': cut(bill_lit, 0, 0, 328, 150),
}


def save(item):
    name, image = item
    path = f'{OUT}/{name}.webp'
    image.save(path, quality=84, method=6)
    return name, image.size, os.path.getsize(path)


with ThreadPoolExecutor(8) as pool:
    saved = list(pool.map(save, pictures.items()))
for name, size, weight in saved:
    print(f'{name:24}{str(size):16}{weight // 1024} KB')
print(sum(weight for _, _, weight in saved) // 1024, 'KB in all')
