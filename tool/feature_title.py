#!/usr/bin/env python3
"""Rewrite the title block of this app's feature graphic, in place.

The banner design is fixed: a gradient, an app icon, a headline, a subtitle and
phone mockups. Only the words change, so this measures the banner as committed,
repaints the pixels of the text it replaces with the background that was behind
them, and draws the new words in the same font, size, colour and anchor.
Everything else in the image is left untouched.

The size and position are not guessed: --selftest redraws the words that are
already there and searches the size and offset that reproduce them best, then
diffs the result. A mean of about 1 of 255 means the renderer matches the design
and only the letters differ.

  python3 tool/feature_title.py --probe     # print what it measured
  python3 tool/feature_title.py --selftest  # redraw the current words; expect a no-op
  python3 tool/feature_title.py --write     # draw the new words
"""
import argparse
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
FONTS = os.path.join(REPO, 'assets', 'fonts')

# Boxes are measured off the committed banner: the rows and columns that hold the
# headline and the subtitle, with a margin. Nothing outside them is repainted.
# Lines are written out rather than wrapped, so the committed line breaks are the
# ones the selftest reproduces.
APPS = {
    'ehliyetsinav': dict(
        fonts=('barlow/Barlow-Bold.ttf', 'barlow/Barlow-Regular.ttf',
               'almarai/Almarai-ExtraBold.ttf', 'almarai/Almarai-Regular.ttf'),
        jobs=[dict(locale='en-US', mode='title',
                   title_box=(20, 580, 195, 345),
                   current_lines=('Ehliyet Sınavı', '2027'),
                   new_lines=('Turkey Driving Test', '2027'))]),
    'kpssales': dict(
        fonts=('ptserif/PTSerif-Bold.ttf', 'ptserif/PTSerif-Regular.ttf',
               'almarai/Almarai-ExtraBold.ttf', 'almarai/Almarai-Regular.ttf'),
        jobs=[dict(locale='ar', mode='subtitle',
                   sub_box=(480, 1015, 345, 402),
                   current_sub='أسئلة بالشرح واختبارات تجريبية مؤقتة',
                   new_sub='أسئلة بالشرح واختبارات تجريبية موقوتة')]),
    'series7series63': dict(
        fonts=('ubuntu/Ubuntu-Bold.ttf', 'ubuntu/Ubuntu-Regular.ttf',
               'almarai/Almarai-ExtraBold.ttf', 'almarai/Almarai-Regular.ttf'),
        jobs=[dict(locale='ar', mode='subtitle',
                   sub_box=(480, 1015, 345, 402),
                   current_sub='أسئلة بالشرح واختبارات تجريبية مؤقتة',
                   new_sub='أسئلة بالشرح واختبارات تجريبية موقوتة')]),
    'dgsprep': dict(
        fonts=('poppins/Poppins-Bold.ttf', 'poppins/Poppins-Regular.ttf',
               'almarai/Almarai-ExtraBold.ttf', 'almarai/Almarai-Regular.ttf'),
        jobs=[dict(locale='ar', mode='subtitle',
                   sub_box=(480, 1015, 345, 402),
                   current_sub='أسئلة بالشرح واختبارات مؤقتة',
                   new_sub='أسئلة بالشرح واختبارات موقوتة')]),
    'cdlprep': dict(
        fonts=('barlow/Barlow-Bold.ttf', 'barlow/Barlow-Regular.ttf',
               'almarai/Almarai-ExtraBold.ttf', 'almarai/Almarai-Regular.ttf'),
        jobs=[dict(locale='ar', mode='title',
                   title_box=(420, 1005, 205, 310),
                   current_lines=('CDL Prep 2027',),
                   new_lines=('تحضير CDL 2027',)),
              dict(locale='es-US', mode='all', template='en-US',
                   title_box=(40, 630, 220, 320),
                   sub_box=(40, 630, 320, 380),
                   current_lines=('CDL Prep 2027',),
                   new_lines=('CDL Prep: Clase A y B',),
                   current_sub='Practice questions with sources',
                   new_sub='Preguntas de práctica con fuentes')]),
}


def app_name():
    return os.path.basename(REPO)


def path(loc):
    return os.path.join(REPO, 'fastlane', 'metadata', 'android', loc, 'images',
                        'featureGraphic.png')


def blur(a, r=9):
    """Box blur, used only to tell strokes from the smooth background."""
    k = 2 * r + 1
    p = np.pad(a, ((r, r), (r, r), (0, 0)), mode='edge')
    c = np.cumsum(np.cumsum(p, axis=0), axis=1)
    c = np.pad(c, ((1, 0), (1, 0), (0, 0)))
    out = (c[k:, k:] - c[:-k, k:] - c[k:, :-k] + c[:-k, :-k]) / float(k * k)
    return out[:a.shape[0], :a.shape[1]]


def ink_of(a, box, thr=25):
    """Where the text is inside the box: pixels brighter than their surroundings.

    The background is a wide blur, so a glyph's interior is detected too, not just
    its edges, and a smooth gradient or a colour field reads as no ink at all.
    """
    x0, x1, y0, y1 = box
    pad = 30
    px0, py0 = max(0, x0 - pad), max(0, y0 - pad)
    big = a[py0:y1 + pad, px0:x1 + pad]
    bg = blur(big, 25)
    ox, oy = x0 - px0, y0 - py0
    h, w = y1 - y0, x1 - x0
    sub = big[oy:oy + h, ox:ox + w]
    bg = bg[oy:oy + h, ox:ox + w]
    return (sub - bg).max(axis=2) > thr


def dilate(mask, n=2):
    m = mask
    for _ in range(n):
        d = m.copy()
        d[1:, :] |= m[:-1, :]
        d[:-1, :] |= m[1:, :]
        d[:, 1:] |= m[:, :-1]
        d[:, :-1] |= m[:, 1:]
        m = d
    return m


def repaint(a, box):
    """Fill the box's ink with the background that was behind it."""
    x0, x1, y0, y1 = box
    mask = dilate(ink_of(a, box))
    sub = a[y0:y1, x0:x1].copy()
    h, w = mask.shape
    for y in range(h):
        row = mask[y]
        if not row.any():
            continue
        free = np.nonzero(~row)[0]
        if len(free) == 0:
            continue
        for x in np.nonzero(row)[0]:
            left = free[free < x]
            right = free[free > x]
            if len(left) and len(right):
                l, r = left[-1], right[0]
                t = (x - l) / float(r - l)
                sub[y, x] = sub[y, l] * (1 - t) + sub[y, r] * t
            elif len(left):
                sub[y, x] = sub[y, left[-1]]
            else:
                sub[y, x] = sub[y, right[0]]
    a[y0:y1, x0:x1] = sub
    return a


def render(lines, font_path, size, advance, rtl, canvas=(1400, 500), origin=(700, 200)):
    """Render the lines at a known origin; return the mask and its ink bbox."""
    tile = Image.new('L', canvas, 0)
    d = ImageDraw.Draw(tile)
    font = ImageFont.truetype(font_path, size)
    anchor = 'ra' if rtl else 'la'
    x, y = origin
    for line in lines:
        d.text((x, y), line, font=font, fill=255, anchor=anchor)
        y += advance
    m = np.asarray(tile) > 127
    ys, xs = np.nonzero(m)
    return m, (int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max()))


def place(m, bbox, box, edge, top, rtl, origin=(700, 200)):
    """Move the rendered ink so its leading edge and top land where the design has them.

    edge and top are box-relative; the render bbox is canvas-relative to origin.
    """
    ox, oy = origin
    x0, y0, x1, y1 = bbox
    rx0, ry0, rx1, ry1 = x0 - ox, y0 - oy, x1 - ox, y1 - oy
    shift_x = edge - (rx1 if rtl else rx0)
    shift_y = top - ry0
    out = np.zeros((box[3] - box[2], box[1] - box[0]), bool)
    ys = np.arange(y0, y1 + 1)
    xs = np.arange(x0, x1 + 1)
    ty = (ys - oy) + shift_y
    tx = (xs - ox) + shift_x
    keep_y = (ty >= 0) & (ty < out.shape[0])
    keep_x = (tx >= 0) & (tx < out.shape[1])
    if not keep_y.any() or not keep_x.any():
        return out
    sub = m[np.ix_(ys[keep_y], xs[keep_x])]
    out[np.ix_(ty[keep_y], tx[keep_x])] = sub
    return out


def bands(ink, min_rows=4, min_px=3):
    rows = ink.sum(axis=1)
    out, start = [], None
    for i, v in enumerate(rows):
        if v > min_px:
            if start is None:
                start = i
        elif start is not None:
            if i - start >= min_rows:
                out.append((start, i - 1))
            start = None
    if start is not None and len(rows) - start >= min_rows:
        out.append((start, len(rows) - 1))
    return out


def fit_layout(a, box, lines, font_path, rtl):
    """The size that best reproduces the text already in the box, with its placement."""
    ink = ink_of(a, box, 45)
    if not ink.any():
        raise SystemExit('no ink in %s' % (box,))
    bs = bands(ink)
    ys, xs = np.nonzero(ink)
    edge = int(xs.max()) if rtl else int(xs.min())
    top = int(bs[0][0])
    adv = int(bs[1][0] - bs[0][0]) if len(bs) > 1 else 0
    best = None
    for size in range(20, 92):
        advance = adv or int(round(size * 1.3))
        m, bbox = render(lines, font_path, size, advance, rtl)
        cand = place(m, bbox, box, edge, top, rtl)
        inter = np.logical_and(cand, ink).sum()
        if not inter:
            continue
        score = inter / float(np.logical_or(cand, ink).sum())
        if best is None or score > best[0]:
            best = (score, size, edge, top, advance)
    return best


def text_color(a, box):
    """The colour the words are drawn in: the median of the ink pixels."""
    x0, x1, y0, y1 = box
    ink = ink_of(a, box)
    if not ink.any():
        return (255, 255, 255)
    px = a[y0:y1, x0:x1][ink]
    return tuple(int(round(v)) for v in np.median(px, axis=0))


def color_of(a, box, q=0.985):
    x0, x1, y0, y1 = box
    sub = a[y0:y1, x0:x1].reshape(-1, 3)
    lum = sub.mean(axis=1)
    keep = sub[lum >= np.quantile(lum, q)]
    return tuple(int(round(v)) for v in np.median(keep, axis=0))


def draw(a, box, lines, font_path, size, anchor_x, first_top, advance, fill, rtl,
         canvas=(1400, 500), origin=(700, 200)):
    """Paint the lines in the box so their ink top and leading edge land on the fit."""
    x0, x1, y0, y1 = box
    ox, oy = origin
    tile = Image.new('L', canvas, 0)
    d = ImageDraw.Draw(tile)
    font = ImageFont.truetype(font_path, size)
    anchor = 'ra' if rtl else 'la'
    x, y = origin
    for line in lines:
        d.text((x, y), line, font=font, fill=255, anchor=anchor)
        y += advance
    g = np.asarray(tile, dtype=float) / 255.0
    ys, xs = np.nonzero(g > 0.02)
    if not len(ys):
        return a
    rx0, ry0, rx1 = int(xs.min()) - ox, int(ys.min()) - oy, int(xs.max()) - ox
    shift_x = (anchor_x - x0) - (rx1 if rtl else rx0)
    shift_y = (first_top - y0) - ry0
    out = np.zeros((y1 - y0, x1 - x0))
    ys, xs = np.arange(ys.min(), ys.max() + 1), np.arange(xs.min(), xs.max() + 1)
    sub = g[np.ix_(ys, xs)]
    ty = (ys - oy) + shift_y
    tx = (xs - ox) + shift_x
    keep_y = (ty >= 0) & (ty < out.shape[0])
    keep_x = (tx >= 0) & (tx < out.shape[1])
    if keep_y.any() and keep_x.any():
        out[np.ix_(ty[keep_y], tx[keep_x])] = sub[np.ix_(keep_y, keep_x)]
    al = out[:, :, None]
    a[y0:y1, x0:x1] = a[y0:y1, x0:x1] * (1 - al) + np.array(fill, dtype=float) * al
    return a


def width_of(text, font_path, size):
    f = ImageFont.truetype(font_path, size)
    b = ImageDraw.Draw(Image.new('L', (8, 8))).textbbox((0, 0), text, font=f)
    return b[2] - b[0]


def fit_width(text, font_path, target, lo=14, hi=92):
    best = (1e9, lo)
    for s in range(lo, hi):
        d = abs(width_of(text, font_path, s) - target)
        if d < best[0]:
            best = (d, s)
    return best[1]


def run(job, cfg, write, selftest):
    loc = job['locale']
    rtl = loc == 'ar'
    bold, reg = ((cfg['fonts'][2], cfg['fonts'][3]) if rtl
                 else (cfg['fonts'][0], cfg['fonts'][1]))
    bold = os.path.join(FONTS, bold)
    reg = os.path.join(FONTS, reg)
    src = path(job.get('template', loc))
    a = np.asarray(Image.open(src).convert('RGB'), dtype=float).copy()
    print('-- %s (%s) from %s' % (loc, job['mode'], os.path.basename(src)))
    plan = {}
    if 'title_box' in job:
        lines = job['current_lines']
        score, size, ax, top, adv = fit_layout(a, job['title_box'], lines, bold, rtl)
        plan['title'] = (size, ax + job['title_box'][0], top + job['title_box'][2], adv)
        print('   title fit: IoU %.3f  size %d  anchor %d  top %d  advance %d'
              % (score, size, ax, top, adv))
    if 'sub_box' in job:
        score, size, ax, top, adv = fit_layout(a, job['sub_box'], [job['current_sub']],
                                               reg, rtl)
        plan['sub'] = (size, ax + job['sub_box'][0], top + job['sub_box'][2], adv)
        print('   sub fit:   IoU %.3f  size %d  anchor %d  top %d'
              % (score, size, ax, top))
    if not (write or selftest):
        return plan

    if 'title_box' in job:
        size, ax, top, adv = plan['title']
        fill = text_color(a, job['title_box'])
        a = repaint(a, job['title_box'])
        lines = job['current_lines'] if selftest else job['new_lines']
        max_w = job['title_box'][1] - job['title_box'][0] - 8
        widest = max(width_of(l, bold, size) for l in lines)
        if widest > max_w:
            size = int(size * max_w / float(widest))
            print('   title too wide, size down to', size)
        print('   title:', lines, 'size', size)
        a = draw(a, job['title_box'], lines, bold, size, ax, top, adv, fill, rtl)
    if 'sub_box' in job:
        size, ax, top, adv = plan['sub']
        fill = text_color(a, job['sub_box'])
        a = repaint(a, job['sub_box'])
        text = job['current_sub'] if selftest else job['new_sub']
        max_w = job['sub_box'][1] - job['sub_box'][0] - 6
        if width_of(text, reg, size) > max_w:
            size = int(size * max_w / float(width_of(text, reg, size)))
            print('   sub too wide, size down to', size)
        print('   sub:', text, 'size', size)
        a = draw(a, job['sub_box'], [text], reg, size, ax, top, size + 8, fill, rtl)
    return a


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--probe', action='store_true')
    ap.add_argument('--selftest', action='store_true')
    ap.add_argument('--write', action='store_true')
    args = ap.parse_args()
    name = app_name()
    if name not in APPS:
        raise SystemExit('no config for %s' % name)
    cfg = APPS[name]
    for job in cfg['jobs']:
        out = run(job, cfg, args.write, args.selftest)
        if isinstance(out, np.ndarray):
            img = Image.fromarray(np.clip(np.rint(out), 0, 255).astype(np.uint8))
            if args.selftest:
                base = np.asarray(Image.open(path(job.get('template', job['locale'])))
                                  .convert('RGB'), dtype=float)
                d = np.abs(np.asarray(img, dtype=float) - base).max(axis=2)
                print('   selftest %s: mean %.3f  >24 %.3f%%'
                      % (job['locale'], d.mean(), 100.0 * (d > 24).mean()))
                img.save('/tmp/selftest_%s_%s.png' % (name, job['locale']))
            else:
                img.save(path(job['locale']))
                img.save('/tmp/new_%s_%s.png' % (name, job['locale']))
                print('   wrote', path(job['locale']))
    return 0


if __name__ == '__main__':
    sys.exit(main())
