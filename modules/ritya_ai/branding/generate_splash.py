#!/usr/bin/env python3
"""Generate the Ritya AI editor splash.

Usage: python3 modules/ritya_ai/branding/generate_splash.py
Requires Pillow and numpy. The output is committed so builds do not depend on
Python imaging libraries.
"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

WIDTH, HEIGHT = 1024, 576
ACCENT = (45, 212, 191)
ACCENT_DARK = (14, 116, 144)
TEXT = (232, 241, 248)
MUTED = (138, 160, 180)
LOGO_INK = (4, 35, 31)

BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
REGULAR = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"


def load_font(path, size):
    try:
        return ImageFont.truetype(path, size)
    except OSError:
        return ImageFont.load_default()


def draw_tracked(draw, text, font, center_x, top, fill, tracking):
    widths = [draw.textlength(ch, font=font) for ch in text]
    total = sum(widths) + tracking * (len(text) - 1)
    x = center_x - total / 2
    for ch, width in zip(text, widths):
        draw.text((x, top), ch, font=font, fill=fill)
        x += width + tracking


def rounded_gradient(size, radius, top_color, bottom_color):
    width, height = size
    y = np.linspace(0, 1, height).reshape(height, 1)
    top = np.array(top_color, dtype=float)
    bottom = np.array(bottom_color, dtype=float)
    rgb = top + (bottom - top) * y
    arr = np.zeros((height, width, 4), dtype=np.uint8)
    arr[..., :3] = rgb[:, None, :].astype(np.uint8)
    arr[..., 3] = 255
    gradient = Image.fromarray(arr, "RGBA")
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, width - 1, height - 1), radius=radius, fill=255)
    gradient.putalpha(mask)
    return gradient


def main():
    repo_root = Path(__file__).resolve().parents[3]
    image = Image.new("RGBA", (WIDTH, HEIGHT), (0, 0, 0, 0))

    # Soft teal glow behind the mark.
    yy, xx = np.mgrid[0:HEIGHT, 0:WIDTH]
    cx, cy = WIDTH // 2, 232
    distance = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    alpha = (np.clip(1 - distance / 300, 0, 1) ** 3 * 55).astype(np.uint8)
    glow = np.zeros((HEIGHT, WIDTH, 4), dtype=np.uint8)
    glow[..., 0], glow[..., 1], glow[..., 2] = ACCENT
    glow[..., 3] = alpha
    image.alpha_composite(Image.fromarray(glow, "RGBA"))

    # Logo mark.
    mark_size = 168
    mark = rounded_gradient((mark_size, mark_size), 38, ACCENT, ACCENT_DARK)
    mark_x = (WIDTH - mark_size) // 2
    mark_y = 140
    image.alpha_composite(mark, (mark_x, mark_y))

    draw = ImageDraw.Draw(image)
    letter_font = load_font(BOLD, 112)
    letter = "R"
    bbox = draw.textbbox((0, 0), letter, font=letter_font)
    lx = mark_x + (mark_size - (bbox[2] - bbox[0])) / 2 - bbox[0]
    ly = mark_y + (mark_size - (bbox[3] - bbox[1])) / 2 - bbox[1] - 4
    draw.text((lx, ly), letter, font=letter_font, fill=LOGO_INK)

    # Wordmark.
    title_font = load_font(BOLD, 52)
    draw_tracked(draw, "RITYA AI", title_font, WIDTH / 2, 344, TEXT, 13)

    line_y = 420
    draw.line((WIDTH / 2 - 150, line_y, WIDTH / 2 + 150, line_y), fill=(45, 212, 191, 110), width=1)

    subtitle_font = load_font(BOLD, 18)
    draw_tracked(draw, "GODOT STUDIO", subtitle_font, WIDTH / 2, 438, ACCENT, 9)

    tagline_font = load_font(REGULAR, 13)
    draw_tracked(
        draw,
        "AI-POWERED 2D & 3D GAME DEVELOPMENT",
        tagline_font,
        WIDTH / 2,
        478,
        MUTED,
        2,
    )

    footer_font = load_font(REGULAR, 12)
    footer = "Powered by Godot Engine 4.7.2  -  MIT License  -  Unofficial fork"
    draw_tracked(draw, footer, footer_font, WIDTH / 2, 536, (138, 160, 180, 170), 1)

    output = repo_root / "main" / "splash_editor.png"
    image.save(output, optimize=True)
    print(f"wrote {output} ({output.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
