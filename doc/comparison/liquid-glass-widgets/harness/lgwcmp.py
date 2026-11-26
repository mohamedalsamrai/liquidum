"""UIKit vs Liquidum vs liquid_glass_widgets: per-widget error against UIKit.

  venv/bin/python -I lgwcmp.py <shots dir> [scene ...]

Shots are <side>_<scene>.png (sides apple, liq, lgw, and lgw_<scene>_premium
when captured), bare backgrounds bare_<bg>.png. Each widget's box is where
UIKit's or the other side's pixels differ from the bare background (inside
a window around the widget), with 3pt to spare; the error is the RMS over
that box against UIKit, in levels of 255 (all three channels). Prints a
table and writes <shots dir>/metrics.json.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

D = sys.argv[1]
K = 3  # pixels per point

# The comparison sets' rectangles (example/lib/native_glass.dart).
SIZES = [
    ('capsule 300x30', (70, 70, 300, 30)),
    ('capsule 300x44', (70, 120, 300, 44)),
    ('capsule 300x62', (70, 184, 300, 62)),
    ('capsule 300x100', (70, 266, 300, 100)),
    ('circle 48', (70, 386, 48, 48)),
    ('circle 100', (138, 386, 100, 100)),
    ('rect 300x120 r12', (70, 506, 300, 120)),
    ('rect 300x120 r40', (70, 646, 300, 120)),
    ('clear capsule 300x62', (70, 786, 300, 62)),
]
BUTTONS = [
    ('Button', (40, 80)), ('icon', (160, 80)), ('Add + icon', (230, 80)),
    ('prominent Button', (40, 160)), ('prominent icon', (160, 160)),
    ('prominent Add', (230, 160)),
    ('clear Button', (40, 240)), ('clear icon', (160, 240)),
    ('clear prominent', (230, 240)),
    ('red Button', (40, 320)), ('red prominent', (160, 320)),
    ('disabled', (40, 400)), ('disabled prominent', (160, 400)),
    ('small Button', (40, 480)), ('small icon', (160, 480)),
    ('large Button', (40, 560)), ('large icon', (160, 560)),
    ('mini Button', (260, 560)),
]
CONTROLS = [
    ('switch on', (20, 70, 63, 28)), ('switch off', (110, 70, 63, 28)),
    ('switch red', (200, 70, 63, 28)),
    ('switch yellow thumb', (290, 70, 63, 28)),
    ('switch on disabled', (20, 130, 63, 28)),
    ('switch off disabled', (110, 130, 63, 28)),
    ('switch off', (200, 130, 63, 28)), ('switch on', (290, 130, 63, 28)),
    ('slider 0.4', (20, 190, 400, 34)), ('slider red 0.5', (20, 240, 400, 34)),
    ('slider disabled', (20, 290, 190, 34)),
    ('slider yellow thumb', (230, 290, 190, 34)),
    ('segmented 3', (20, 340, 400, 32)), ('segmented 2', (20, 396, 88, 32)),
    ('segmented red', (220, 396, 200, 32)),
    ('segmented 5', (20, 452, 400, 32)),
    ('segmented disabled', (20, 508, 200, 32)),
    ('segmented small', (240, 508, 180, 32)),
    ('segmented 3', (20, 564, 400, 32)),
]


def windows(kind):
    """(name, window) in points: where each widget may draw."""
    if kind == 'bar':
        return [('tab bar', (0, 845, 440, 111))]
    if kind == 'sizes':
        return [(n, (x - 16, y - 12, w + 32, h + 30)) for n, (x, y, w, h) in SIZES]
    if kind == 'controls':
        return [(n, (x - 10, y - 8, w + 20, h + 16))
                for n, (x, y, w, h) in CONTROLS]
    if kind == 'buttons':
        out = []
        for n, (x, y) in BUTTONS:
            right = min([bx for _, (bx, by) in BUTTONS if by == y and bx > x]
                        + [x + 160])
            out.append((n, (x - 10, y - 10, right - x + 6, 80)))
        return out
    raise ValueError(kind)


def load(name):
    p = os.path.join(D, name + '.png')
    if not os.path.exists(p):
        return None
    return np.asarray(Image.open(p).convert('RGB'), dtype=np.float32)


def bbox(shot, bare, win):
    x, y, w, h = [round(v * K) for v in win]
    a = shot[y:y + h, x:x + w]
    b = bare[y:y + h, x:x + w]
    m = np.abs(a - b).max(axis=2) > 14
    # The marker band (bar scenes have it in the bare shot too).
    band = slice(max(0, 809 * K - y), max(0, 833 * K - y))
    if band.start < m.shape[0] and band.stop > 0:
        m[band] = False
    ys, xs = np.nonzero(m)
    if len(xs) == 0:
        return None
    return (x + xs.min(), y + ys.min(), x + xs.max() + 1, y + ys.max() + 1)


def union(a, b, win):
    boxes = [v for v in (a, b) if v is not None]
    x, y, w, h = [round(v * K) for v in win]
    if not boxes:
        return (x, y, x + w, y + h)
    pad = 3 * K
    return (max(x, min(v[0] for v in boxes) - pad),
            max(y, min(v[1] for v in boxes) - pad),
            min(x + w, max(v[2] for v in boxes) + pad),
            min(y + h, max(v[3] for v in boxes) + pad))


def rms(a, b, box):
    x0, y0, x1, y1 = box
    d = a[y0:y1, x0:x1] - b[y0:y1, x0:x1]
    return float(np.sqrt((d * d).mean()))


def scene(name):
    kind = name.split('_')[0]
    bg = name.split('_')[1]
    bare = load('bare_' + bg)
    apple = load('apple_' + name)
    sides = {s: load(f'{s}_{name}') for s in ('liq', 'lgw')}
    premium = load(f'lgw_{name}_premium')
    if premium is not None:
        sides['lgw premium'] = premium
    rows = []
    for wname, win in windows(kind):
        ab = bbox(apple, bare, win)
        row = {'widget': wname, 'uikit box': None if ab is None else
               [round(v / K, 1) for v in ab]}
        for s, img in sides.items():
            if img is None:
                continue
            sb = bbox(img, bare, win)
            box = union(ab, sb, win)
            row[s] = round(rms(img, apple, box), 1)
            row[s + ' box'] = None if sb is None else [round(v / K, 1) for v in sb]
        rows.append(row)
    return rows


def main():
    names = sys.argv[2:] or sorted(
        f[6:-4] for f in os.listdir(D) if f.startswith('apple_')
        and f[6:-4].split('_')[0] in ('bar', 'sizes', 'buttons', 'controls'))
    out = {}
    for n in names:
        rows = scene(n)
        out[n] = rows
        sides = [s for s in ('liq', 'lgw', 'lgw premium') if s in rows[0]]
        print(f'\n{n}')
        print(f'  {"widget":24}' + ''.join(f'{s:>13}' for s in sides))
        for r in rows:
            print(f'  {r["widget"]:24}' + ''.join(f'{r[s]:13.1f}' for s in sides))
        print(f'  {"mean":24}' + ''.join(
            f'{np.mean([r[s] for r in rows]):13.1f}' for s in sides))
    with open(os.path.join(D, 'metrics.json'), 'w') as f:
        json.dump(out, f, indent=1)


main()
