"""Print the original Boat Wave instrument markings into a single faceplate atlas."""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ART = Path(__file__).resolve().parents[1] / "game/art"
SIZE = 256
FONT = ART / "fonts/outfit.ttf"
INK = "#fae7b3"
FACES = [
    ("BBM", ["E", "1/4", "1/2", "3/4", "F"]),
    ("LAJU %", ["0", "25", "50", "75", "100"]),
    ("KEMUDI", ["L", "·", "0", "·", "R"]),
    ("MESIN %", ["0", "25", "50", "75", "100"]),
    ("LAMBUNG", ["0", "25", "50", "75", "100"]),
]


def bake():
    atlas = Image.new("RGB", (SIZE*len(FACES), SIZE), "#0b1721")
    draw = ImageDraw.Draw(atlas)
    for i, (label, marks) in enumerate(FACES):
        x = i*SIZE+128

        def point(t, size):
            angle = (t-.5)*4.48
            return x+math.sin(angle)*size, 128-math.cos(angle)*size

        for r, color in [(125, "#1b3540"), (121, "#11202b"), (110, "#182a31")]:
            draw.ellipse((x-r, 128-r, x+r, 128+r), fill=color)
        for j in range(41):
            red = (i in (0, 4) and j < 6) or (i == 3 and j > 34)
            draw.line([point(j/40, 89 if j % 5 == 0 else 101), point(j/40, 116)],
                      fill="#ff6633" if red else INK, width=5 if j % 5 == 0 else 2)
        for k, number in enumerate(marks):
            draw.text(point(k/4, 70), number, anchor='mm', fill=INK, font=ImageFont.truetype(FONT, 22))
        draw.text((x, 188), label, anchor="mm", font=ImageFont.truetype(FONT, 18), fill="#a9e7cd")
        draw.line((x-24, 209, x+24, 209), width=3, fill="#81c9c7")
    atlas.save(ART / "dials.png")


if __name__ == '__main__':
    bake()
