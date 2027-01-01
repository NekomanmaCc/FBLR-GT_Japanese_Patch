#!/usr/bin/env python3
"""FAST BEAT LOOP RACER GT 用の日本語フォント (BMFont XML + DDS A8L8) を生成する。

ゲームの英語フォント 30e / 48eAll と同じ形式・同じページ数で、
Noto Sans CJK JP Medium から白文字 + 黒縁取りのグリフを描き出す。

使い方:
    python3 tools/makefont.py --font NotoSansCJK-Medium.ttc \
        --text ssxtxt_en.bin --text ssxtxt_jp.bin --out patch/jpfont

  --text には、ゲームから取り出したテキスト表 (fblr_extract.ps1 で取り出せる
  Data\\002 の ID 297 / 298) を渡す。中で使われている文字がすべて収録される。
  省略すると JIS X 0208 第1水準 + ASCII + かな のみになる。

必要なもの: Python 3, Pillow, numpy
同梱の patch/jpfont は Pillow 12.3.0 / Noto Sans CJK 2.004
(Debian fonts-noto-cjk 1:20230817) で生成したもの。
バージョンが違うと出力のバイト列が変わり、パッチのハッシュ値も変わる点に注意。
"""
import argparse
import os
import struct

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

PAGE = 1024

# ゲームの元フォントに合わせた設定
FONTS = {
    #  名前      サイズ 行高 ベース 余白 ページ数 セル高 縁取り幅 ぼかし
    '30e':    dict(size=28, line=28, base=25, pad=2, pages=8,  cellh=32, dil=5, blur=0.8),
    '48eAll': dict(size=45, line=45, base=40, pad=3, pages=18, cellh=51, dil=7, blur=1.2),
}


def dds_header_a8l8(w, h):
    """非圧縮 A8L8 (16bit: 下位=輝度, 上位=不透明度) の DDS ヘッダ 128 バイト。"""
    ddsd = 0x1 | 0x2 | 0x4 | 0x8 | 0x1000          # CAPS|HEIGHT|WIDTH|PITCH|PIXELFORMAT
    pf = struct.pack('<II4sIIIII', 32, 0x20000 | 0x1, b'\0\0\0\0',  # LUMINANCE|ALPHAPIXELS
                     16, 0xFF, 0xFF, 0xFF, 0xFF00)
    hdr = struct.pack('<4sIIIIIII', b'DDS ', 124, ddsd, h, w, w * 2, 0, 1)
    hdr += b'\0' * 44 + pf + struct.pack('<5I', 0x1000, 0, 0, 0, 0)
    assert len(hdr) == 128
    return hdr


def read_text_table(path):
    """ssxtxt_*.bin を読み、本文に使われている文字の集合を返す。"""
    d = open(path, 'rb').read()
    n = struct.unpack('<I', d[:4])[0]
    chars = set()
    for i in range(n):
        o = struct.unpack('<I', d[8 + 8 * i:12 + 8 * i])[0]
        e = o
        while d[e:e + 2] != b'\0\0':
            e += 2
        chars |= {ord(c) for c in d[o:e].decode('utf-16le') if ord(c) >= 32}
    return chars


def charset(text_files):
    s = {13} | set(range(32, 127))
    # JIS X 0208 の非漢字 (1〜8区) と第1水準漢字 (16〜47区)
    for row in list(range(1, 9)) + list(range(16, 48)):
        for cell in range(1, 95):
            try:
                s.add(ord(bytes([0xA0 + row, 0xA0 + cell]).decode('euc_jp')))
            except UnicodeDecodeError:
                pass
    s |= set(range(0xFF01, 0xFF5F)) | set(range(0x3041, 0x3097)) | set(range(0x30A1, 0x30FF))
    for p in text_files:
        s |= read_text_table(p)
    return sorted(s)


def build(name, cfg, fontpath, chars, outdir):
    font = ImageFont.truetype(fontpath, cfg['size'], index=0)  # index 0 = JP
    pad, base, cellh, pages = cfg['pad'], cfg['base'], cfg['cellh'], cfg['pages']
    sp = 2
    L = [np.zeros((PAGE, PAGE), np.uint8) for _ in range(pages)]
    A = [np.zeros((PAGE, PAGE), np.uint8) for _ in range(pages)]
    x = y = pg = 0
    entries = []
    for cp in chars:
        ch = chr(cp)
        if cp == 13:
            adv, ink = font.getlength(' '), None
        else:
            adv, ink = font.getlength(ch), font.getbbox(ch, anchor='ls')
        l, r = (0, 1) if ink is None or ink[2] <= ink[0] else (ink[0], ink[2])
        gw = int(r - l) + 2 * pad + 2
        if x + gw > PAGE:
            x, y = 0, y + cellh + sp
        if y + cellh > PAGE:
            pg, x, y = pg + 1, 0, 0
            if pg >= pages:
                raise SystemExit(f'{name}: {pages} ページに収まりません ({len(entries)}/{len(chars)} 文字)')
        cell = Image.new('L', (gw, cellh), 0)
        if ink is not None and cp not in (13, 32):
            ImageDraw.Draw(cell).text((pad + 1 - l, pad + base), ch, font=font, fill=255, anchor='ls')
        outline = cell.filter(ImageFilter.MaxFilter(cfg['dil'])).filter(ImageFilter.GaussianBlur(cfg['blur']))
        a = np.maximum(np.clip(np.array(outline, np.float32) * 1.6, 0, 255), np.array(cell)).astype(np.uint8)
        L[pg][y:y + cellh, x:x + gw] = np.array(cell)   # 輝度 = 白い文字本体
        A[pg][y:y + cellh, x:x + gw] = a                # 不透明度 = 文字 + 黒い縁取り
        entries.append((cp, x, y, gw, cellh, int(round(l)) - pad - 1, -pad, int(round(adv)), pg))
        x += gw + sp

    fmt = '{:02d}' if pages > 10 else '{}'
    out = ['<?xml version="1.0"?>', '<font>',
           f'  <info face="Noto Sans CJK JP Medium" size="{cfg["size"]}" bold="1" italic="0" charset="" unicode="1" '
           f'stretchH="100" smooth="1" aa="4" padding="{pad},{pad},{pad},{pad}" spacing="2,2" outline="0"/>',
           f'  <common lineHeight="{cfg["line"]}" base="{base}" scaleW="{PAGE}" scaleH="{PAGE}" pages="{pages}" '
           f'packed="0" alphaChnl="0" redChnl="4" greenChnl="4" blueChnl="4"/>',
           '  <pages>']
    out += [f'    <page id="{i}" file="{name}_{fmt.format(i)}.tga" />' for i in range(pages)]
    out += ['  </pages>', f'  <chars count="{len(entries)}">']
    out += [f'    <char id="{cp}" x="{x}" y="{y}" width="{w}" height="{h}" xoffset="{xo}" yoffset="{yo}" '
            f'xadvance="{adv}" page="{p}" chnl="15" />' for cp, x, y, w, h, xo, yo, adv, p in sorted(entries)]
    out += ['  </chars>', '</font>', '']
    with open(os.path.join(outdir, f'{name}.fnt'), 'wb') as f:
        f.write('\r\n'.join(out).encode('utf-8'))
    hdr = dds_header_a8l8(PAGE, PAGE)
    for i in range(pages):
        with open(os.path.join(outdir, f'{name}_{fmt.format(i)}.dds'), 'wb') as f:
            f.write(hdr + np.stack([L[i], A[i]], -1).tobytes())
    print(f'{name}: {len(entries)} 文字, {pg + 1}/{pages} ページ使用')


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--font', required=True, help='NotoSansCJK-Medium.ttc のパス')
    ap.add_argument('--text', action='append', default=[], help='ssxtxt_*.bin (複数指定可)')
    ap.add_argument('--out', default='patch/jpfont')
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    chars = charset(a.text)
    for name, cfg in FONTS.items():
        build(name, cfg, a.font, chars, a.out)


if __name__ == '__main__':
    main()
