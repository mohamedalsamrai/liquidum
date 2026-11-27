"""Motion images for doc/comparison/liquid-glass-widgets (18 to 20) and
their numbers, from the runs motionrec.sh records and motion.py frames
extracts (the switch's region 10,60,90,50; the tab bar's 0,845,440,111 at
half scale):

  venv/bin/python -I motiondoc.py <scratchpad> <out dir>
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import motion  # noqa: E402

SP, OUT = sys.argv[1:3]
SIDES = ['apple', 'liq', 'lgw']
NAMES = ['UIKit, iOS 26.5', 'Liquidum 1.0.2', 'liquid_glass_widgets 1.22.0']
ROWS = ['UIKit', 'Liquidum', 'liquid_glass_\nwidgets']
SHORT = ['UIKit', 'Liquidum', 'liquid_glass_widgets']
COLORS = [motion.BLUE, motion.ORANGE, motion.AQUA]
# The tab bar crop, from 848pt down (above it, the clock code's last row).
BAR = slice(round(3 * 1.5), None)
BAND = slice(round((868 - 845) * 1.5), round((882 - 845) * 1.5))
PILLS = slice(round((866 - 845) * 1.5), round((930 - 845) * 1.5))


def runs(m):
    return [f'{SP}/shots/mv_{s}_{m}' for s in SIDES]


results = {}
for m, rows, lens, times, xmax in [
    ('switch', slice(0, None), None,
     [0, 50, 100, 150, 200, 250, 300, 400, 500, 700], 1000),
    ('tabtap', BAR, (BAND, PILLS),
     [0, 100, 150, 200, 300, 600], 1000),
    ('tabdrag', BAR, (BAND, PILLS),
     [0, 600, 800, 1000, 1200, 1800], 2000),
]:
    ms = motion.measure(runs(m), rows, lens)
    results[m] = ms
    span = max(x['settle'] for x in ms)
    for name, x in zip(SHORT, ms):
        r = [d for t, d in x['rms'] if t <= span]
        x['mean_rms'] = float(np.mean(r))
        print(f'{m:8} {name:22} settled {x["settle"]:5.0f}  arrived '
              f'{x["arrival"]:5.0f}  settling {x["settling"]:4.0f}'
              + (f'  overshoot {x["overshoot"]:4.1f}pt'
                 if 'overshoot' in x else '')
              + f'  mean RMS from UIKit to {span:.0f} ms {x["mean_rms"]:5.1f}')
    diff = dict(series=[(c, x['rms']) for c, x in zip(COLORS[1:], ms[1:])],
                size=(1000, 430), title='Difference from UIKit, frame by frame',
                ylabel='RMS, levels', ymax=80, xmax=xmax, labels=SHORT[1:])
    if lens is None:
        first = dict(series=[(c, x['to_end']) for c, x in zip(COLORS, ms)],
                     size=(1000, 430),
                     title='Difference from its own settled frame',
                     ylabel='RMS, levels', ymax=80, xmax=xmax, labels=SHORT)
    else:
        first = dict(series=[(c, x['path']) for c, x in zip(COLORS, ms)],
                     size=(1000, 430), title='The lens\'s center',
                     ylabel='x, points', ymin=40, ymax=300, xmax=xmax,
                     labels=SHORT)
    out = {'switch': '18-motion-switch', 'tabtap': '19-motion-tab-tap',
           'tabdrag': '20-motion-tab-drag'}[m]
    if lens is None:
        motion.figure(runs(m), ms, times, f'{OUT}/{out}.jpg', ROWS,
                      [first, diff])
    else:
        # Home to Radio, under the clock code.
        sub = (round(20 * 1.5), round(14 * 1.5), round(330 * 1.5),
               round(96 * 1.5))
        motion.figure(runs(m), ms, times, f'{OUT}/{out}.jpg', NAMES,
                      [first, diff], sub=sub, by_time=True)
for v in results.values():
    for x in v:
        for k in ('rms', 'to_end', 'path'):
            x.pop(k, None)
json.dump(results, open(f'{SP}/motion_summary.json', 'w'), indent=1)
