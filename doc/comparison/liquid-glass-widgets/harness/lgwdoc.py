"""Images for doc/comparison/liquid-glass-widgets: UIKit | Liquidum |
liquid_glass_widgets, each scene a row, the error against UIKit under each
package's name.

  venv/bin/python -I lgwdoc.py <shots dir> <out dir>
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

D, OUT = sys.argv[1:3]
K = 3
FONT = '/System/Library/Fonts/SFNS.ttf'
SIDES = [('apple', 'UIKit, iOS 26.5'), ('liq', 'Liquidum 1.0.2'),
         ('lgw', 'liquid_glass_widgets 1.22.0')]


def font(size, weight='Regular'):
    f = ImageFont.truetype(FONT, size)
    f.set_variation_by_name(weight)
    return f


def load(name):
    return Image.open(os.path.join(D, name + '.png')).convert('RGB')


def ltrb(box):
    x, y, w, h = box
    return [round(v * K) for v in (x, y, x + w, y + h)]


# Per-widget errors from lgwcmp.py (each widget's own box): a scene of
# several widgets is scored by their mean, leaving out the switches and
# sliders given a thumb color (UIKit ignores thumbTintColor; both packages
# honor it).
METRICS = json.load(open(os.path.join(D, 'metrics.json')))


def widget_mean(scene, side):
    rows = [r for r in METRICS[scene] if 'thumb' not in r['widget']]
    return float(np.mean([r[side] for r in rows]))


def rms(a, b):
    a = np.asarray(a, dtype=np.float32)
    b = np.asarray(b, dtype=np.float32)
    return float(np.sqrt(((a - b) ** 2).mean()))


def blank(box, text):
    """A gray cell the size of box, for a side without the widget."""
    x0, y0, x1, y1 = ltrb(box)
    im = Image.new('RGB', (x1 - x0, y1 - y0), (242, 242, 247))
    ImageDraw.Draw(im).text(((x1 - x0) / 2, (y1 - y0) / 2), text,
                            font=font(48), fill=(120, 120, 126), anchor='mm')
    return im


def sheet(out, rows, scale=0.5, score=True, note=None, labels=None,
          missing=None):
    """rows: (caption, scene, box in points, score box in points or None
    [, {side: text}]); labels: the sides' headings, when not SIDES';
    missing (or a row's dict): {side: text} for sides without the widget,
    drawn as a gray cell with the text and no number."""
    gap, head, cap = 16, 64, 40
    crops = []
    for row in rows:
        caption, scene, box, sbox = row[:4]
        miss = {**(missing or {}), **(row[4] if len(row) > 4 else {})}
        ims = [None if s in miss else load(f'{s}_{scene}')
               for s, _ in SIDES]
        cs = [blank(box, miss[s]) if im is None else im.crop(ltrb(box))
              for (s, _), im in zip(SIDES, ims)]
        nums = [None] * 3
        if scene in METRICS:
            nums = [None] + [widget_mean(scene, s) for s in ('liq', 'lgw')]
        elif score:
            sb = ltrb(sbox or box)
            ref = ims[0].crop(sb)
            nums = [None] + [None if im is None else rms(im.crop(sb), ref)
                             for im in ims[1:]]
        crops.append((caption, cs, nums))
        print(f'  {scene:22}', '  '.join(
            f'{s} {"  -  " if n is None else f"{n:5.1f}"}'
            for s, n in zip(('liq', 'lgw'), nums[1:])))
    w = round(crops[0][1][0].width * scale)
    W = gap + 3 * (w + gap)
    H = head + sum(cap + round(c[1][0].height * scale) + gap for c in crops)
    if note:
        H += 44
    page = Image.new('RGB', (W, H), (255, 255, 255))
    d = ImageDraw.Draw(page)
    for i, label in enumerate(labels or [label for _, label in SIDES]):
        d.text((gap + i * (w + gap) + w / 2, head / 2), label,
               font=font(26, 'Semibold'), fill=(29, 29, 31), anchor='mm')
    y = head
    for caption, cs, nums in crops:
        h = round(cs[0].height * scale)
        d.text((gap, y + cap / 2), caption, font=font(22), fill=(90, 90, 96),
               anchor='lm')
        for i, (c, n) in enumerate(zip(cs, nums)):
            x = gap + i * (w + gap)
            if n is not None:
                d.text((x + w, y + cap / 2), f'{n:.1f} from UIKit',
                       font=font(22, 'Medium'), fill=(90, 90, 96), anchor='rm')
            page.paste(c.resize((w, h), Image.LANCZOS), (x, y + cap))
        y += cap + h + gap
    if note:
        d.text((gap, y + 14), note, font=font(20), fill=(120, 120, 126),
               anchor='lm')
    path = os.path.join(OUT, out + '.jpg')
    page.save(path, 'JPEG', quality=86, optimize=True, progressive=True)
    print(out, page.size, os.path.getsize(path) // 1024, 'KB')


NOTE = ('Numbers: RMS difference from UIKit in levels of 255 (0 is '
        'identical), over each widget\'s area, averaged over the widgets.')
AREA = ('Numbers: RMS difference from UIKit in levels of 255 (0 is '
        'identical), over the area shown.')
SCREEN = ('Numbers: RMS difference from UIKit in levels of 255 (0 is '
          'identical), over the screen below the status bar.')
BAR = (0, 848, 440, 108)
sheet('1-tab-bar', [
    ('Over color blocks', 'bar_blocks', BAR, None),
    ('Over white', 'bar_white', BAR, None),
    ('Dark mode, over color blocks', 'bar_blocks_dark', BAR, None),
    ('Dark mode, over a dark page', 'bar_dark_dark', BAR, None),
    ('Holding the Radio tab', 'held_bar', BAR, None),
], scale=0.62, note=NOTE)
sheet('2-glass', [
    ('Glass over color blocks: capsules 30, 44, 62, 100pt; circles; '
     'corners 12 and 40; clear glass', 'sizes_blocks', (54, 58, 332, 802),
     None),
], scale=0.42, note=NOTE)
sheet('3-glass-dark', [
    ('The same glass in dark mode', 'sizes_blocks_dark', (54, 58, 332, 802),
     None),
], scale=0.42, note=NOTE)
sheet('4-buttons', [
    ('Glass buttons: glass, prominent, clear, tinted, disabled, sizes',
     'buttons_blocks', (28, 68, 316, 552), None),
], scale=0.5, note=NOTE)
sheet('5-controls', [
    ('Switches, sliders and segmented controls at rest', 'controls_blocks',
     (12, 62, 416, 542), None),
], scale=0.5, note=NOTE)
sheet('6-controls-held', [
    ('Holding a switch', 'held_switch', (10, 56, 420, 54), (10, 60, 90, 50)),
    ('Holding a slider\'s thumb', 'held_slider', (10, 180, 420, 52), None),
    ('Holding a segment', 'held_segmented', (10, 330, 420, 52), None),
], scale=0.62, note=AREA + ' The switch: the first one only.')
FULL = (0, 0, 440, 956)
SCORE = (0, 60, 440, 896)
sheet('7-alert', [('Alert', 'present_alert', FULL, SCORE)], scale=0.36,
      note=SCREEN)
sheet('8-sheet', [('Sheet at its medium detent', 'present_sheet', FULL, SCORE)],
      scale=0.36, note=SCREEN)
sheet('9-popover', [('Popover from the "Anchor" label', 'present_popover',
                     FULL, SCORE)],
      scale=0.36, note=SCREEN)
sheet('10-menu', [('Pull-down menu from the ellipsis button',
                   'menu_open', (0, 150, 440, 360), None)],
      scale=0.5, note=AREA)
# Navigation bars and toolbars (the catalog's root bars page): each scene
# scored over the bar's band below the status bar.
BAND = ('Numbers: RMS difference from UIKit in levels of 255 (0 is '
        'identical), over the bar\'s band below the status bar.')
INLINE, INLINE_SCORE = (0, 40, 440, 90), (0, 60, 440, 70)
LARGE, LARGE_SCORE = (0, 40, 440, 140), (0, 60, 440, 110)
sheet('11-navigation-bar', [
    ('Inline title, over color blocks', 'nav_inline_blocks', INLINE,
     INLINE_SCORE),
    ('Inline title, over white', 'nav_inline_white', INLINE, INLINE_SCORE),
    ('Inline title, dark mode', 'nav_inline_dark', INLINE, INLINE_SCORE),
    ('Large title, over color blocks', 'nav_large_blocks', LARGE,
     LARGE_SCORE),
    ('Large title, over white', 'nav_large_white', LARGE, LARGE_SCORE),
    ('Large title, dark mode', 'nav_large_dark', LARGE, LARGE_SCORE),
], scale=0.62, note=BAND)
sheet('12-scroll-edge', [
    ('Content scrolled 300pt under the bar', 'nav_scrolled', (0, 0, 440, 220),
     (0, 60, 440, 120)),
], scale=0.62, note=BAND)
sheet('13-bar-items', [
    ('One item', 'nav_items1', INLINE, INLINE_SCORE),
    ('Two items', 'nav_inline_blocks', INLINE, INLINE_SCORE),
    ('Three items', 'nav_items3', INLINE, INLINE_SCORE),
    ('Holding the + item', 'held_navitem', INLINE, INLINE_SCORE),
], scale=0.62, note=BAND)
TOOLBAR = (0, 850, 440, 106)
sheet('14-toolbar', [
    ('Toolbar with two items', 'nav_toolbar2', TOOLBAR, None),
    ('Toolbar with four items', 'nav_toolbar4', TOOLBAR, None),
], scale=0.62, note=('Numbers: RMS difference from UIKit in levels of 255 '
                     '(0 is identical), over the area shown.'),
      labels=[SIDES[0][1], 'Liquidum main (1.0.3 fix)', SIDES[2][1]])

# The context menu, the date picker and the edit menu, each opened by its
# own touch (a long press on the tile, a tap on the date) and settled.
sheet('15-context-menu', [
    ('Context menu, long-pressing the blue tile', 'open_ctx', FULL, SCORE),
], scale=0.36, note=SCREEN)
sheet('16-date-picker', [
    ('Compact date picker', 'date_compact', (0, 180, 440, 70),
     (0, 190, 440, 50)),
    ('Compact date picker, opened by a tap', 'open_date', (0, 150, 440, 420),
     (0, 150, 440, 420)),
    ('Inline date picker', 'date_inline', (0, 180, 440, 360),
     (0, 190, 440, 340), {'liq': 'No inline style'}),
], scale=0.5, note=AREA)
sheet('17-edit-menu', [
    # Scored over the menu's band: the text above it is the harness's own
    # text field, which Flutter lays out without UIKit's tracking.
    ('Edit menu over the selected word', 'edit_text', (0, 140, 440, 160),
     (0, 205, 440, 55)),
    ('Edit menu over a view, the same three items', 'edit_box',
     (0, 380, 440, 180), None),
], scale=0.5, note=AREA + ' The selected word: over the menu\'s band.',
      missing={'lgw': 'No edit menu'})
