#!/usr/bin/env python3
"""patch/jpfont のフォントで文字列を描き、表示の確認用の PNG を作る。

ゲームと同じ合成 (色 = 輝度, 不透明度 = アルファ) で背景の上に描く。

    python3 tools/preview_font.py --out docs/images/font_preview.png
    python3 tools/preview_font.py --text "確認したい文字列" --out /tmp/check.png
"""
import argparse
import os
import re

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
FONTDIR = os.path.join(HERE, '..', 'patch', 'jpfont')


def load(name):
    xml = open(os.path.join(FONTDIR, name + '.fnt'), encoding='utf-8').read()
    glyphs = {}
    for m in re.finditer(r'<char id="(\d+)" x="(\d+)" y="(\d+)" width="(\d+)" height="(\d+)" '
                         r'xoffset="(-?\d+)" yoffset="(-?\d+)" xadvance="(-?\d+)" page="(\d+)"', xml):
        v = list(map(int, m.groups()))
        glyphs[v[0]] = v[1:]
    pages = []
    for f in re.findall(r'file="([^"]+)\.tga"', xml):
        raw = open(os.path.join(FONTDIR, f + '.dds'), 'rb').read()[128:]
        pages.append(np.frombuffer(raw, np.uint8).reshape(1024, 1024, 2))
    return glyphs, pages


def draw(text, glyphs, pages, bg=(60, 90, 140), margin=10):
    space = glyphs[32]
    width = margin * 2 + sum(glyphs.get(ord(c), space)[6] for c in text)
    height = margin * 2 + space[3]
    out = np.zeros((height, width, 3), np.float32)
    out[:] = bg
    pen = margin
    for c in text:
        x, y, w, h, xo, yo, adv, p = glyphs.get(ord(c), space)
        cell = pages[p][y:y + h, x:x + w].astype(np.float32) / 255
        ox, oy = pen + xo, margin + yo
        x0, y0 = max(ox, 0), max(oy, 0)
        region = out[y0:oy + h, x0:ox + w]
        sub = cell[y0 - oy:y0 - oy + region.shape[0], x0 - ox:x0 - ox + region.shape[1]]
        lum, alpha = sub[..., 0:1] * 255, sub[..., 1:2]
        region[:] = region * (1 - alpha) + lum * alpha
        pen += adv
    return Image.fromarray(out.clip(0, 255).astype(np.uint8))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--text', help='描く文字列 (省略時は見本)')
    ap.add_argument('--out', required=True)
    a = ap.parse_args()
    big, small = load('48eAll'), load('30e')
    if a.text:
        rows = [draw(a.text, *big), draw(a.text, *small)]
    else:
        rows = [draw('日本語化パッチ　ひらがな・カタカナ・漢字', *big),
                draw('生成フォントの表示例：Noto Sans CJK JP Medium ABC 0123', *small)]
    im = Image.new('RGB', (max(r.width for r in rows), sum(r.height for r in rows)), (60, 90, 140))
    y = 0
    for r in rows:
        im.paste(r, (0, y))
        y += r.height
    im.save(a.out)
    print(a.out, im.size)


if __name__ == '__main__':
    main()
