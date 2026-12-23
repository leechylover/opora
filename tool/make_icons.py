#!/usr/bin/env python3
"""Генерация иконок и splash-логотипа Opora.

Рисует концентрические круги («опора» — тихий центр) в цветах темы
и раскладывает PNG по всем плотностям Android. Запуск из корня проекта:

    python3 tool/make_icons.py
"""

from __future__ import annotations

import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")

BG = (22, 22, 26)          # #16161A — фон тёмной темы
SAGE = (167, 194, 160)     # #A7C2A0
PEACH = (232, 196, 174)    # тёплый центр
SS = 4                     # суперсэмплинг


def draw_mark(size: int, scale: float, bg: bool, fg_color=None) -> Image.Image:
    """Концентрические круги. scale — доля от радиуса холста."""
    s = size * SS
    img = Image.new("RGBA", (s, s), BG + (255,) if bg else (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = s / 2

    sage = fg_color or SAGE
    peach = fg_color or PEACH
    hole = BG + (255,) if bg else (0, 0, 0, 0)

    def circle(r_norm, color):
        r = r_norm * scale * s
        d.ellipse([c - r, c - r, c + r, c + r], fill=color)

    # внешнее кольцо
    circle(0.355, sage + (255,))
    circle(0.295, hole)
    # внутреннее кольцо
    circle(0.215, sage + (255,))
    circle(0.130, hole)
    # тёплый центр
    circle(0.055, peach + (255,))

    return img.resize((size, size), Image.LANCZOS)


def round_mask(img: Image.Image) -> Image.Image:
    s = img.size[0] * SS
    mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(mask).ellipse([0, 0, s - 1, s - 1], fill=255)
    mask = mask.resize(img.size, Image.LANCZOS)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


def save(img: Image.Image, *parts: str) -> None:
    path = os.path.join(RES, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, "PNG", optimize=True)
    print("  ", os.path.relpath(path, ROOT), img.size)


def main() -> None:
    densities = {
        "mdpi": 1,
        "hdpi": 1.5,
        "xhdpi": 2,
        "xxhdpi": 3,
        "xxxhdpi": 4,
    }

    print("Launcher icons:")
    for dpi, k in densities.items():
        legacy = draw_mark(int(48 * k), 1.0, bg=True)
        save(legacy, f"mipmap-{dpi}", "ic_launcher.png")
        save(round_mask(legacy), f"mipmap-{dpi}", "ic_launcher_round.png")

        # adaptive foreground: 108dp, рисунок в безопасной зоне
        fg = draw_mark(int(108 * k), 0.80, bg=False)
        save(fg, f"mipmap-{dpi}", "ic_launcher_foreground.png")

        mono = draw_mark(int(108 * k), 0.80, bg=False, fg_color=(255, 255, 255))
        save(mono, f"mipmap-{dpi}", "ic_launcher_monochrome.png")

    # Splash-знак — векторный drawable (res/drawable/splash_logo.xml),
    # поэтому PNG для него не нужен.


if __name__ == "__main__":
    main()
