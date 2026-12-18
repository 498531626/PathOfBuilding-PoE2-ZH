"""Build the Chinese glyph pages. Input: Noto Sans SC variable TTF, Pillow."""
from pathlib import Path
import argparse
import hashlib
from PIL import Image, ImageFont, ImageDraw


def render(font, output, size):
    # One slot per code point. Keep this ordering in sync with ChineseText.lua.
    chars = list(range(0x4e00, 0xa000)) + list(range(0x3000, 0x3040)) + list(range(0xff01, 0xff61))
    chars.extend(map(ord, '—–‘’“”…·℃×'))
    step = size + 2
    cols = 4096 // step
    rows = (len(chars) + cols - 1) // cols
    assert rows * step <= 4096
    face = ImageFont.truetype(str(font), size * 2)
    face.set_variation_by_axes([500])
    mask = Image.new('L', (cols * step, rows * step))
    tile = Image.new('L', (2 * step, 2 * step))
    draw = ImageDraw.Draw(tile)
    for i, cp in enumerate(chars):
        draw.rectangle((0, 0, 2 * step, 2 * step), fill=0)
        draw.text((2, 2 + round(1.76 * size)), chr(cp), font=face, anchor='ls', fill=255)
        mask.paste(tile.resize((step, step), Image.Resampling.LANCZOS),
                   (i % cols * step, i // cols * step))
    image = Image.new('LA', mask.size, (255, 255))
    image.putalpha(mask)
    image.save(output / f'zh-{size}.png')
    print(size, mask.size, len(chars), flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('font', type=Path)
    args = parser.parse_args()
    print('Font SHA256:', hashlib.sha256(args.font.read_bytes()).hexdigest(), flush=True)
    out = Path(__file__).resolve().parents[2] / 'src/Localization'
    out.mkdir(exist_ok=True)
    for pixels in (16, 24):
        render(args.font, out, pixels)
