#!/usr/bin/env python3

from pathlib import Path
import sys

from PIL import Image, ImageDraw, ImageFont


def main() -> int:
    if len(sys.argv) != 3:
        print("usage: render_terminal_png.py <input.txt> <output.png>", file=sys.stderr)
        return 1

    src = Path(sys.argv[1])
    dst = Path(sys.argv[2])
    text = src.read_text(encoding="utf-8")

    try:
        font = ImageFont.truetype("DejaVuSansMono.ttf", 20)
    except OSError:
        font = ImageFont.load_default()

    lines = text.splitlines() or [""]
    padding = 24
    line_gap = 10

    probe = Image.new("RGB", (1, 1))
    draw = ImageDraw.Draw(probe)
    line_heights = []
    max_width = 0

    for line in lines:
        bbox = draw.textbbox((0, 0), line or " ", font=font)
        width = bbox[2] - bbox[0]
        height = bbox[3] - bbox[1]
        line_heights.append(height)
        max_width = max(max_width, width)

    total_height = padding * 2 + sum(line_heights) + line_gap * max(len(lines) - 1, 0)
    total_width = max(1100, max_width + padding * 2)

    image = Image.new("RGB", (total_width, total_height), "#111827")
    draw = ImageDraw.Draw(image)

    y = padding
    for idx, line in enumerate(lines):
        draw.text((padding, y), line, font=font, fill="#e5e7eb")
        y += line_heights[idx] + line_gap

    dst.parent.mkdir(parents=True, exist_ok=True)
    image.save(dst)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
