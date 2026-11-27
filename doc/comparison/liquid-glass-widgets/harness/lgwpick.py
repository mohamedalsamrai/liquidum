"""Picks the held and open frames for the comparison doc, the same rule for
every side: lgwpick.py <scratchpad> <side>... (apple, liq, lgw,
lgw_premium; lgw_premium has only the bar), and where their runs exist the held
navigation bar item and the opened date picker and context menu. Frames that differ by 50 levels or more are the
home screen, after the test ends.

Held: the first frame that differs from the run's first (resting) frame by
more than 1.5 levels over the widget's region, then four frames later,
staying in the first plateau (before a release changes it). Menu: the
first frame that differs by more than 3 levels, then three later."""
import glob
import os
import shutil
import sys

import numpy as np
from PIL import Image

SP = sys.argv[1]
REGIONS = {'switch': (10, 60, 90, 50), 'slider': (10, 180, 420, 52),
           'segmented': (10, 330, 420, 52), 'bar': (0, 845, 440, 111)}
RUNS = {'switch': 'hold_controls', 'slider': 'hold_slider',
        'segmented': 'hold_segmented', 'bar': 'hold_bar'}


def frames(run):
    fs = sorted(glob.glob(f'{SP}/shots/{run}/[0-9]*.png'))
    return fs, [np.asarray(Image.open(f).convert('RGB'), dtype=np.float32)
                for f in fs]


def changes(ims, box):
    x, y, w, h = [v * 3 for v in box]
    base = ims[0][y:y + h, x:x + w]
    return [float(np.abs(im[y:y + h, x:x + w] - base).mean()) for im in ims]


def held_item(side):
    """The held navigation bar item: its run starts before the app is up
    on UIKit's side, so changes count from the resting bar's own screenshot
    (<side>_nav_inline_blocks.png), after the first frame that matches it."""
    fs, ims = frames(f'{side}_hold_baritem')
    rest = np.asarray(Image.open(f'{SP}/lgw/{side}_nav_inline_blocks.png')
                      .convert('RGB'), dtype=np.float32)
    d = changes([rest] + ims, (300, 60, 140, 55))[1:]
    up = next(i for i, v in enumerate(d) if v < 1.5)
    first = next(i for i, v in enumerate(d) if i > up and v > 1.5)
    i = min(first + 4, len(fs) - 1)
    while i > first and abs(d[i] - d[first + 1]) > 0.35 * d[first + 1]:
        i -= 1
    shutil.copy(fs[i], f'{SP}/lgw/{side}_held_navitem.png')
    print(f'{side:12} nav item  ', ' '.join(f'{v:.0f}' for v in d), '->', i)


def opened(side, run):
    """A menu opened by a tap or a long press, after it settles: the first
    change after a still frame, then two frames after the change stops."""
    fs, ims = frames(f'{side}_{run}')
    small = [im[180::4, ::4] for im in ims]
    step = [float(np.abs(small[i + 1] - small[i]).mean())
            for i in range(len(small) - 1)]
    onset = next(i for i in range(1, len(step))
                 if step[i] > 5 and step[i - 1] < 2)
    still = next(j for j in range(onset + 1, len(step)) if step[j] < 0.5)
    i = min(still + 2, len(fs) - 1)
    shutil.copy(fs[i], f'{SP}/lgw/{side}_{run}.png')
    print(f'{side:12} {run:10}', ' '.join(f'{v:.0f}' for v in step), '->', i)


for side in sys.argv[2:]:
    if os.path.isdir(f'{SP}/shots/{side}_hold_baritem'):
        held_item(side)
    for run in ('open_date', 'open_ctx'):
        if os.path.isdir(f'{SP}/shots/{side}_{run}'):
            opened(side, run)
    names = ['bar'] if side == 'lgw_premium' else list(RUNS)
    for n in names:
        fs, ims = frames(f'{side}_{RUNS[n]}')
        d = changes(ims, REGIONS[n])
        first = next(i for i, v in enumerate(d) if v > 1.5)
        i = min(first + 4, len(fs) - 1)
        while i > first and abs(d[i] - d[first + 1]) > 0.35 * d[first + 1]:
            i -= 1
        shutil.copy(fs[i], f'{SP}/lgw/{side}_held_{n}.png')
        shutil.copy(fs[0], f'{SP}/lgw/{side}_rest_{n}.png')
        print(f'{side:12} {n:10}', ' '.join(f'{v:.0f}' for v in d), '->', i)
    if side == 'lgw_premium':
        continue
    fs, ims = frames(f'{side}_menu')
    if not fs:
        continue
    d = changes(ims, (0, 150, 440, 350))
    first = next((i for i, v in enumerate(d) if 3 < v < 50), None)
    if first is None:
        # The catalog's run starts with the menu open (its shots begin
        # late): the middle of the frames before the home screen.
        i = len([v for v in d if v < 3]) // 2
    else:
        i = min(first + 3, len(fs) - 1)
    shutil.copy(fs[i], f'{SP}/lgw/{side}_menu_open.png')
    print(f'{side:12} menu      ', ' '.join(f'{v:.0f}' for v in d), '->', i)
