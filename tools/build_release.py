#!/usr/bin/env python3
"""リリース用の zip を dist/ に作る。

    python3 tools/build_release.py --version 0.1.0

zip の中身は patch/ 以下と LICENSE。ゲームのデータが紛れ込んでいないかも確認する。
"""
import argparse
import os
import zipfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))

# 配布物に入れてよい拡張子
ALLOWED = {'.ps1', '.bat', '.txt', '.fnt', '.dds'}
# 入っていたらおかしいもの (ゲームのデータ)
FORBIDDEN = {'.exe', '.dll', '.dpc', '.lpc', '.bin', '.csv'}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--version', required=True)
    a = ap.parse_args()
    name = f'FBLR-GT_Japanese_Patch-{a.version}'
    os.makedirs(os.path.join(ROOT, 'dist'), exist_ok=True)
    out = os.path.join(ROOT, 'dist', name + '.zip')

    files = []
    src = os.path.join(ROOT, 'patch')
    for dirpath, _, names in os.walk(src):
        for n in sorted(names):
            p = os.path.join(dirpath, n)
            ext = os.path.splitext(n)[1].lower()
            if ext in FORBIDDEN or ext not in ALLOWED:
                raise SystemExit(f'配布物に入れられないファイルです: {os.path.relpath(p, ROOT)}')
            files.append((p, os.path.join(name, os.path.relpath(p, src))))
    files.append((os.path.join(ROOT, 'LICENSE'), os.path.join(name, 'LICENSE.txt')))

    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for p, arc in sorted(files, key=lambda t: t[1]):
            z.write(p, arc)
    print(f'{out} ({os.path.getsize(out) / 1e6:.1f} MB, {len(files)} files)')


if __name__ == '__main__':
    main()
