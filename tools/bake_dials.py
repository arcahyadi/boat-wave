"""Print the original Boat Wave instrument markings into a single faceplate atlas."""
from collections.abc import Callable
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ART = Path(__file__).resolve().parents[1] / "game/art"
SIZE = 256
FONT = ART / "fonts/outfit.ttf"
BG = "#0b1721"
FACE = "#182a31"
FACE_TRANSPARENT = (24, 42, 49, 0)
INK = "#fae7b3"
ICON_INK = "#a9e7cd"
ACCENT = "#81c9c7"
WARN = "#ff6633"
SS = 4
ICON_SIZE = (56, 40)
ARROW_SIZE = (28, 28)
FACES: list[tuple[str, tuple[str, ...], bool]] = [
    ("fuel", ("0", "1/4", "1/2", "3/4", "1"), False),
    ("speed", ("0", "25", "50", "75", "100"), True),
    ("helm", ("<", "·", "0", "·", ">"), False),
    ("engine", ("0", "25", "50", "75", "100"), True),
    ("hull", ("0", "25", "50", "75", "100"), True),
]


def _paste_vector(
    atlas: Image.Image,
    center: tuple[float, float],
    size: tuple[int, int],
    painter: Callable[[ImageDraw.ImageDraw], None],
) -> None:
    w, h = size
    hi = Image.new("RGBA", (w * SS, h * SS), FACE_TRANSPARENT)
    painter(ImageDraw.Draw(hi))
    patch = hi.resize((w, h), Image.Resampling.LANCZOS)
    atlas.paste(patch, (round(center[0]) - w // 2, round(center[1]) - h // 2), patch)


def _draw_arrow(direction: int) -> Callable[[ImageDraw.ImageDraw], None]:
    def paint(d: ImageDraw.ImageDraw) -> None:
        cx, cy = ARROW_SIZE[0] * SS // 2, ARROW_SIZE[1] * SS // 2
        pts = [
            (cx + direction * 26, cy),
            (cx - direction * 20, cy - 24),
            (cx - direction * 10, cy),
            (cx - direction * 20, cy + 24),
        ]
        d.polygon(pts, fill=INK)
    return paint


def _draw_fuel(d: ImageDraw.ImageDraw) -> None:
    d.rounded_rectangle((66, 24, 130, 132), radius=12, fill=ICON_INK)
    d.rounded_rectangle((56, 124, 140, 138), radius=4, fill=ICON_INK)
    d.rounded_rectangle((78, 38, 118, 68), radius=5, fill=FACE)
    d.rectangle((126, 71, 142, 81), fill=ICON_INK)
    d.arc((130, 71, 154, 95), start=270, end=360, fill=ICON_INK, width=10)
    d.rectangle((144, 83, 154, 114), fill=ICON_INK)
    d.arc((144, 102, 168, 126), start=0, end=180, fill=ICON_INK, width=10)
    d.rectangle((158, 56, 168, 114), fill=ICON_INK)
    d.rounded_rectangle((155, 42, 170, 60), radius=4, fill=ICON_INK)
    d.polygon([(156, 46), (166, 42), (144, 24), (138, 32)], fill=ICON_INK)


def _draw_speed(d: ImageDraw.ImageDraw) -> None:
    cx, cy, r = 112.0, 90.0, 56.0
    d.arc((cx - r, cy - r, cx + r, cy + r), start=150, end=390, fill=ICON_INK, width=12)
    for deg in (150.0, 30.0):
        rad = math.radians(deg)
        ex, ey = cx + 50.0 * math.cos(rad), cy + 50.0 * math.sin(rad)
        d.ellipse((ex - 6.0, ey - 6.0, ex + 6.0, ey + 6.0), fill=ICON_INK)
    for deg in (180.0, 225.0, 270.0, 0.0):
        rad = math.radians(deg)
        ux, uy = math.cos(rad), math.sin(rad)
        d.line([(cx + 34.0 * ux, cy + 34.0 * uy), (cx + 46.0 * ux, cy + 46.0 * uy)], fill=ICON_INK, width=7)
    rad = math.radians(-42.0)
    ux, uy = math.cos(rad), math.sin(rad)
    nx, ny = -uy, ux
    needle = [
        (cx + 42.0 * ux, cy + 42.0 * uy),
        (cx - 8.0 * ux + 6.0 * nx, cy - 8.0 * uy + 6.0 * ny),
        (cx - 8.0 * ux - 6.0 * nx, cy - 8.0 * uy - 6.0 * ny),
    ]
    d.polygon(needle, fill=ICON_INK)
    d.ellipse((cx - 12.0, cy - 12.0, cx + 12.0, cy + 12.0), fill=ICON_INK)
    d.ellipse((cx - 5.0, cy - 5.0, cx + 5.0, cy + 5.0), fill=FACE)


def _draw_helm(d: ImageDraw.ImageDraw) -> None:
    cx, cy = 112.0, 80.0
    for deg in range(30, 360, 60):
        rad = math.radians(deg)
        ux, uy = math.cos(rad), math.sin(rad)
        nx, ny = -uy * 4.0, ux * 4.0
        tx, ty = cx + 52.0 * ux, cy + 52.0 * uy
        d.polygon(
            [(cx + nx, cy + ny), (tx + nx, ty + ny), (tx - nx, ty - ny), (cx - nx, cy - ny)],
            fill=ICON_INK,
        )
        d.ellipse((tx - 6.0, ty - 6.0, tx + 6.0, ty + 6.0), fill=ICON_INK)
    d.ellipse((cx - 40.0, cy - 40.0, cx + 40.0, cy + 40.0), outline=ICON_INK, width=10)
    d.ellipse((cx - 15.0, cy - 15.0, cx + 15.0, cy + 15.0), fill=ICON_INK)
    d.ellipse((cx - 6.0, cy - 6.0, cx + 6.0, cy + 6.0), fill=FACE)


def _draw_engine(d: ImageDraw.ImageDraw) -> None:
    d.rounded_rectangle((85, 36, 137, 46), radius=3, fill=ICON_INK)
    d.rectangle((105, 46, 117, 58), fill=ICON_INK)
    d.rounded_rectangle((53, 68, 63, 108), radius=3, fill=ICON_INK)
    d.rectangle((61, 83, 77, 93), fill=ICON_INK)
    d.rectangle((147, 83, 161, 93), fill=ICON_INK)
    d.rounded_rectangle((159, 70, 171, 114), radius=4, fill=ICON_INK)
    d.polygon([(75, 58), (137, 58), (149, 70), (149, 124), (95, 124), (83, 112), (75, 112)], fill=ICON_INK)
    d.polygon([(86, 69), (132, 69), (138, 75), (138, 113), (100, 113), (88, 101), (86, 101)], fill=FACE)


def _draw_hull(d: ImageDraw.ImageDraw) -> None:
    d.polygon([(78, 65), (82, 37), (116, 37), (132, 60)], fill=ICON_INK)
    d.polygon([(54, 65), (172, 55), (156, 95), (66, 95)], fill=ICON_INK)
    d.polygon([(90, 45), (111, 45), (118, 55), (89, 55)], fill=FACE)
    d.polygon([(67, 74), (157, 66), (149, 85), (74, 85)], fill=FACE)
    wave = [
        (float(px), 115.0 + 5.0 * math.sin((px - 52) / 120.0 * math.tau * 2.5))
        for px in range(52, 173, 4)
    ]
    d.line(wave, fill=ICON_INK, width=9, joint="curve")
    for ex, ey in (wave[0], wave[-1]):
        d.ellipse((ex - 4.5, ey - 4.5, ex + 4.5, ey + 4.5), fill=ICON_INK)


ICONS: dict[str, Callable[[ImageDraw.ImageDraw], None]] = {
    "fuel": _draw_fuel,
    "speed": _draw_speed,
    "helm": _draw_helm,
    "engine": _draw_engine,
    "hull": _draw_hull,
}


def bake() -> None:
    atlas = Image.new("RGB", (SIZE * len(FACES), SIZE), BG)
    draw = ImageDraw.Draw(atlas)
    num_font = ImageFont.truetype(FONT, 22)
    unit_font = ImageFont.truetype(FONT, 16)
    for i, (kind, marks, show_pct) in enumerate(FACES):
        x = i * SIZE + 128

        def point(t: float, radius: float) -> tuple[float, float]:
            angle = (t - 0.5) * 4.48
            return x + math.sin(angle) * radius, 128.0 - math.cos(angle) * radius

        for r, color in [(125, "#1b3540"), (121, "#11202b"), (110, FACE)]:
            draw.ellipse((x - r, 128 - r, x + r, 128 + r), fill=color)
        for j in range(41):
            red = (i in (0, 4) and j < 6) or (i == 3 and j > 34)
            draw.line(
                [point(j / 40, 89 if j % 5 == 0 else 101), point(j / 40, 116)],
                fill=WARN if red else INK,
                width=5 if j % 5 == 0 else 2,
            )
        for k, mark in enumerate(marks):
            pos = point(k / 4, 70)
            if mark in ("<", ">"):
                _paste_vector(atlas, pos, ARROW_SIZE, _draw_arrow(-1 if mark == "<" else 1))
            else:
                draw.text(pos, mark, anchor="mm", fill=INK, font=num_font)
        if show_pct:
            draw.text((x, 86), "%", anchor="mm", fill=ICON_INK, font=unit_font)
        _paste_vector(atlas, (x, 184), ICON_SIZE, ICONS[kind])
        draw.line((x - 24, 209, x + 24, 209), width=3, fill=ACCENT)
    atlas.save(ART / "dials.png")


if __name__ == "__main__":
    bake()
