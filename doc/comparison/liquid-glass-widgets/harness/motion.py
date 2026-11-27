"""Motion from screen recordings, aligned on the touch.

  venv/bin/python -I motion.py frames <run dir> x,y,w,h [scale]

reads <run dir>/video.mp4 (shots.sh with VIDEO=1), decodes in every frame
the clock code the comparison pages draw at 0,838 (12 bits: milliseconds
since the touch began, on the app's frame clock), and saves the frames from
the touch on, cropped to the region (points) and scaled (default 1), as
<run dir>/motion.npz: t (ms since the touch), ms (each frame's clock code)
and frames (uint8). A frame where the clock moved is timed by the clock.
UIKit's platform views animate between Flutter's frames, while the clock
stalls: such a frame is timed from the last clock frame by the video's
timestamps (whose long-run timing drifts from the app's, but not over a
few frames). Only a frame identical to the one before it is dropped; the
video has a frame for each change on screen.
"""
import subprocess
import sys

import numpy as np

K = 3  # pixels per point in the recording


def size(video):
    out = subprocess.run(
        ['ffprobe', '-v', 'error', '-select_streams', 'v', '-show_entries',
         'stream=width,height', '-of', 'csv=p=0', video],
        capture_output=True, text=True, check=True).stdout
    w, h = (int(v) for v in out.strip().split(','))
    return w, h


def raw(video, crop, scale=1.0):
    """Every frame (passthrough timing) of the crop (pixels), as uint8."""
    x, y, w, h = crop
    vf = f'crop={w}:{h}:{x}:{y}'
    ow, oh = w, h
    if scale != 1.0:
        ow, oh = round(w * scale), round(h * scale)
        vf += f',scale={ow}:{oh}:flags=area'
    data = subprocess.run(
        ['ffmpeg', '-v', 'error', '-i', video, '-vf', vf, '-fps_mode',
         'passthrough', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'],
        capture_output=True, check=True).stdout
    return np.frombuffer(data, np.uint8).reshape(-1, oh, ow, 3)


def clocks(video):
    """Each frame's clock code (ms), or -1 where no bit is set."""
    strip = raw(video, (0, 838 * K, 110 * K, 8 * K)).astype(np.float32)
    out = []
    for f in strip:
        v = 0
        for bit in range(12):
            x0 = (4 + bit * 8) * K + 3
            cell = f[6:18, x0:x0 + 12]
            v = v * 2 + (1 if cell.mean() < 60 else 0)
        out.append(v if v else -1)
    return np.array(out)


def stamps(video):
    out = subprocess.run(
        ['ffprobe', '-v', 'error', '-select_streams', 'v', '-show_entries',
         'frame=pts_time', '-of', 'csv=p=0', video],
        capture_output=True, text=True, check=True).stdout
    return np.array([float(v.strip(',')) for v in out.split() if v.strip(',')])


def frames(run, box, scale=1.0):
    video = f'{run}/video.mp4'
    ms = clocks(video)
    pts = stamps(video)
    x, y, w, h = (round(v * K) for v in box)
    crops = raw(video, (x, y, w, h), scale)
    n = min(len(ms), len(pts), len(crops))
    # The touch: the first frame with a clock after none (8ms, or later
    # when the frames just after the touch were not recorded). The frame
    # before it, the screen at the touch, counts as 0ms.
    start = next(i for i in range(1, n) if ms[i] > 0 and ms[i - 1] <= 0)
    keep, times = [start - 1, start], [0.0, float(ms[start])]
    anchor = (float(ms[start]), pts[start])
    for i in range(start + 1, n):
        if ms[i] > 0 and ms[i] > anchor[0] and ms[i] < 4095:
            anchor = (float(ms[i]), pts[i])
            ti = anchor[0]
        else:
            ti = anchor[0] + (pts[i] - anchor[1]) * 1000
        if ti > 4000 or ms[i] < 0:
            break
        if not np.array_equal(crops[i], crops[keep[-1]]):
            keep.append(i)
            times.append(max(ti, times[-1] + 0.1))
    t = np.array(times)
    np.savez_compressed(f'{run}/motion.npz', t=t, ms=ms[keep],
                        frames=crops[keep])
    gaps = np.diff(t)
    early = gaps[t[1:] < 1500]
    print(f'{run.split("/")[-1]}: {len(keep)} frames to {t[-1]:.0f} ms, '
          f'largest gap {early.max() if len(early) else 0:.0f} ms in the '
          'first 1.5 s')


if __name__ == '__main__':
    if sys.argv[1] == 'frames':
        frames(sys.argv[2], [float(v) for v in sys.argv[3].split(',')],
               float(sys.argv[4]) if len(sys.argv) > 4 else 1.0)


def at(z, t):
    """The frame on screen at t ms: the last one shown at or before t."""
    i = max(int(np.searchsorted(z['t'], t, side='right')) - 1, 0)
    return z['frames'][i]


def load(run):
    return dict(np.load(f'{run}/motion.npz'))


def strip(runs, times, out, labels):
    """Frames at the given times (rows: runs; columns: times)."""
    from PIL import Image, ImageDraw, ImageFont
    zs = [load(r) for r in runs]
    h, w = zs[0]['frames'][0].shape[:2]
    lab, gap, head = 150, 6, 30
    page = Image.new('RGB', (lab + len(times) * (w + gap), head + len(zs) *
                             (h + gap)), (255, 255, 255))
    d = ImageDraw.Draw(page)
    f = ImageFont.truetype('/System/Library/Fonts/SFNS.ttf', 18)
    for j, t in enumerate(times):
        d.text((lab + j * (w + gap) + w / 2, head / 2), f'{t} ms', font=f,
               fill=(90, 90, 96), anchor='mm')
    for i, (z, name) in enumerate(zip(zs, labels)):
        y = head + i * (h + gap)
        d.text((8, y + h / 2), name, font=f, fill=(29, 29, 31), anchor='lm')
        for j, t in enumerate(times):
            page.paste(Image.fromarray(at(z, t)), (lab + j * (w + gap), y))
    page.save(out)


STEP = 1000 / 60  # the grid every side is sampled on (the display's frames)


def rms(a, b):
    d = a.astype(np.float32) - b.astype(np.float32)
    return float(np.sqrt((d * d).mean()))


def lens_track(z, rows, pills):
    """The tab bar lens's center x (crop pixels) at each grid time: the
    horizontal centroid of how a frame differs from the bar with nothing
    selected (the first frame, with the first pill's columns taken from the
    last frame, where that tab is no longer selected), over `rows` (pixel
    rows of the crop: the band above the icons, which shift as the bar
    swells under the finger); the pills are found over `pills` rows."""
    first, last = z['frames'][0], z['frames'][-1]
    cols = np.abs(first[pills].astype(np.float32) -
                  last[pills].astype(np.float32)).mean(axis=(0, 2))
    on = np.nonzero(cols > 10)[0]
    # The first pill: the differing columns left of their widest gap (the
    # space between the two pills).
    split = int(np.argmax(np.diff(on))) + 1
    a, b = on[0], on[split - 1] + 1
    ref = first.copy()
    ref[:, a:b] = last[:, a:b]
    ref = ref[rows].astype(np.float32)
    xs = np.arange(first.shape[1])
    # Not the bar's ends, which move as the bar swells under the finger.
    inner = (xs > 30 * 1.5) & (xs < 410 * 1.5)
    out = []
    for t in np.arange(0, z['t'][-1], STEP):
        w = np.abs(at(z, t)[rows].astype(np.float32) - ref).mean(axis=(0, 2))
        w = np.where((w > 4) & inner, w, 0)
        out.append((t, float((w * xs).sum() / w.sum()) if w.sum() else
                    float('nan')))
    return out


def measure(runs, rows, lens=None, end=3900):
    """Per side: the frame-by-frame RMS from the first run's (UIKit's) at
    each grid time over `rows` of the crop, when it starts (2 levels from
    the touch's frame), when it arrives (within a tenth of its largest
    difference from its settled frame) and settles (within 2 levels of its
    last frame from then on), and, with `lens` (band rows, pill rows), the
    tab bar lens's path (points) and how far past where it settles it
    goes."""
    zs = [load(r) for r in runs]
    grid = np.arange(0, end, STEP)
    out = []
    for z in zs:
        first, last = at(z, 0)[rows], at(z, end)[rows]
        dist0 = [rms(at(z, t)[rows], first) for t in grid]
        dist1 = [rms(at(z, t)[rows], last) for t in grid]
        start = next(t for t, d in zip(grid, dist0) if d > 2)
        moving = [t for t, d in zip(grid, dist1) if d > 2]
        settle = (moving[-1] + STEP) if moving else 0.0
        # Arrival: the first time the frame is within a tenth of its largest
        # difference from where it settles.
        peak = max(dist1)
        arrival = next(t for t, d in zip(grid, dist1) if d <= 0.1 * peak)
        m = {'start': float(start), 'settle': float(settle),
             'arrival': float(arrival),
             'settling': float(max(0.0, settle - arrival)),
             'to_end': [[float(t), d] for t, d in zip(grid, dist1)]}
        if lens is not None:
            path = lens_track(z, *lens)
            raw_xs = np.array([x for _, x in path]) / 1.5
            ts = np.array([t for t, _ in path])
            # A 5-frame median: the centroid jumps for a frame now and then
            # as the lens's rim passes the icons.
            xs = np.array([np.nanmedian(raw_xs[max(0, i - 2):i + 3])
                           for i in range(len(raw_xs))])
            done = np.nanmedian(xs[ts > end - 1400])
            way = np.sign(done - xs[0])
            m['path'] = [[float(t), float(x)] for t, x in zip(ts, xs)]
            m['overshoot'] = float(max(0.0, np.nanmax(way * (xs - done))))
        out.append(m)
    ref = zs[0]
    for z, m in zip(zs, out):
        m['rms'] = [[float(t), rms(at(z, t)[rows], at(ref, t)[rows])]
                    for t in grid]
    return out


BLUE, ORANGE, AQUA = (0x25, 0x7d, 0xe0), (0xf4, 0x72, 0x30), (0x00, 0xb8, 0x94)
INK, INK2, GRID = (29, 29, 31), (110, 110, 116), (228, 228, 232)


def chart(series, size, title, ylabel, ymax, xmax, labels, ymin=0.0):
    """A line chart (PIL): series = [(color, [[t, y], ...]), ...], each
    named at its line's end (labels) and in a legend row."""
    from PIL import Image, ImageDraw, ImageFont
    w, h = size
    im = Image.new('RGB', size, (255, 255, 255))
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype('/System/Library/Fonts/SFNS.ttf', 22)
    fs = ImageFont.truetype('/System/Library/Fonts/SFNS.ttf', 19)
    left, right, top, bottom = 70, 230, 112, 56
    pw, ph = w - left - right, h - top - bottom
    d.text((left, 14), title, font=f, fill=INK)
    x = left
    for (color, _), name in zip(series, labels):
        d.rounded_rectangle((x, 48, x + 14, 62), 3, fill=color)
        d.text((x + 20, 55), name, font=fs, fill=INK2, anchor='lm')
        x += 34 + d.textlength(name, font=fs)

    def px(t, y):
        return (left + pw * t / xmax,
                top + ph * (1 - (y - ymin) / (ymax - ymin)))
    step = 10 ** np.floor(np.log10((ymax - ymin) / 2))
    if (ymax - ymin) / step > 8:
        step *= 2
    y = np.ceil(ymin / step) * step
    while y <= ymax:
        _, yy = px(0, y)
        d.line((left, yy, left + pw, yy), fill=GRID, width=1)
        d.text((left - 10, yy), f'{y:g}', font=fs, fill=INK2, anchor='rm')
        y += step
    for t in range(0, int(xmax) + 1, 250 if xmax <= 1500 else 500):
        xx, _ = px(t, ymin)
        d.line((xx, top + ph, xx, top + ph + 6), fill=INK2, width=1)
        d.text((xx, top + ph + 10), f'{t}', font=fs, fill=INK2, anchor='mt')
    d.text((left + pw, h - 6), 'ms after touch-down', font=fs, fill=INK2,
           anchor='rb')
    d.text((left - 60, top - 24), ylabel, font=fs, fill=INK2, anchor='lm')
    ends = []
    for (color, pts), name in zip(series, labels):
        pts = [(t, v) for t, v in pts if t <= xmax and v == v]
        d.line([px(t, min(max(v, ymin), ymax)) for t, v in pts], fill=color,
               width=3, joint='curve')
        ends.append([px(*pts[-1])[1], name, color])
    # Direct labels at the lines' ends, kept 24px apart.
    ends.sort()
    for i in range(1, len(ends)):
        ends[i][0] = max(ends[i][0], ends[i - 1][0] + 24)
    for yy, name, color in ends:
        d.text((left + pw + 10, yy), name, font=fs, fill=INK, anchor='lm')
    return im


def figure(runs, metrics, times, out, labels, charts, sub=None,
           by_time=False):
    """The doc's motion figure: the frames (a row per side and a column per
    time, or with `by_time` a column per side and a row per time), cropped
    to `sub` (crop pixels: x0, y0, x1, y1), over the charts."""
    from PIL import Image, ImageDraw, ImageFont
    W = 2000
    zs = [load(r) for r in runs]

    def frame(z, t):
        im = at(z, t)
        if sub:
            im = im[sub[1]:sub[3], sub[0]:sub[2]]
        return Image.fromarray(np.ascontiguousarray(im))
    w0, h0 = frame(zs[0], 0).size
    rows, cols = (times, zs) if by_time else (zs, times)
    lab, gap = (120 if by_time else 250), 8
    cw = (W - lab - gap * len(cols)) // len(cols)
    ch = round(h0 * cw / w0)
    f = ImageFont.truetype('/System/Library/Fonts/SFNS.ttf', 22)
    fh = ImageFont.truetype('/System/Library/Fonts/SFNS.ttf', 23)
    head = 44
    strip_h = head + len(rows) * (ch + gap)
    chart_ims = [chart(**c) for c in charts]
    chart_h = max(c.height for c in chart_ims) if chart_ims else 0
    page = Image.new('RGB', (W, strip_h + 20 + chart_h), (255, 255, 255))
    d = ImageDraw.Draw(page)
    heads = labels if by_time else [f'{t} ms' for t in times]
    sides = [f'{t} ms' for t in times] if by_time else labels
    for j, name in enumerate(heads):
        d.text((lab + j * (cw + gap) + cw / 2, head / 2), name,
               font=fh if by_time else f, fill=INK if by_time else INK2,
               anchor='mm')
    for i, name in enumerate(sides):
        y = head + i * (ch + gap)
        d.text((10, y + ch / 2), name, font=f if by_time else fh,
               fill=INK2 if by_time else INK, anchor='lm')
        for j in range(len(cols)):
            z, t = (zs[j], times[i]) if by_time else (zs[i], times[j])
            page.paste(frame(z, t).resize((cw, ch), Image.LANCZOS),
                       (lab + j * (cw + gap), y))
    x = 0
    for c in chart_ims:
        page.paste(c, (x, strip_h + 20))
        x += c.width
    page.save(out, 'JPEG', quality=88, optimize=True, progressive=True)
