#!/usr/bin/env python3
"""Reads one PC test run folder (tools/win/run_pc.ps1) and writes its facts to summary.txt.

    python -I tools/read_run.py out/pc_runs/<name>

The run's screenshots (screenshot-NNN.ppm, the launcher's format) become PNGs, and sheet.png puts
them all on one page at a quarter of their size, so one image shows how the run went. The summary
is what to read before anything else: how the run ended, guest time and frames, speed and frame
rate over the perf lines, untranslated call targets, unmapped accesses, and every line that looks
like an error. Each fact names the file it came from. Pure Python (zlib only), so it runs anywhere.
"""
import os
import re
import statistics
import struct
import sys
import zlib


def read_ppm(path):
    with open(path, 'rb') as f:
        data = f.read()
    # P6, width, height, maxval, one whitespace byte, then RGB bytes. Comments are not written.
    m = re.match(rb'P6\s+(\d+)\s+(\d+)\s+(\d+)\s', data)
    if not m:
        raise ValueError('not a P6 PPM')
    w, h = int(m.group(1)), int(m.group(2))
    return w, h, data[m.end():m.end() + w * h * 3]


def write_png(path, w, h, rgb):
    raw = b''.join(b'\x00' + rgb[y * w * 3:(y + 1) * w * 3] for y in range(h))

    def chunk(kind, body):
        return struct.pack('>I', len(body)) + kind + body + struct.pack('>I', zlib.crc32(kind + body) & 0xFFFFFFFF)

    with open(path, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n')
        f.write(chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)))
        f.write(chunk(b'IDAT', zlib.compress(raw, 6)))
        f.write(chunk(b'IEND', b''))


def shrink(w, h, rgb, k):
    """Every kth pixel of every kth row: enough to see a scene at a glance."""
    sw, sh = w // k, h // k
    rows = []
    for y in range(sh):
        row = rgb[(y * k) * w * 3:(y * k + 1) * w * 3]
        rows.append(b''.join(row[x * k * 3:x * k * 3 + 3] for x in range(sw)))
    return sw, sh, rows


def contact_sheet(shots, out, columns=4, k=4):
    tiles = [shrink(*s, k) for s in shots]
    tw = max(t[0] for t in tiles)
    th = max(t[1] for t in tiles)
    cols = min(columns, len(tiles))
    nrows = (len(tiles) + cols - 1) // cols
    W, H = tw * cols, th * nrows
    canvas = [bytearray(W * 3) for _ in range(H)]
    for i, (sw, sh, rows) in enumerate(tiles):
        ox, oy = (i % cols) * tw, (i // cols) * th
        for y in range(sh):
            canvas[oy + y][ox * 3:(ox + sw) * 3] = rows[y]
    write_png(out, W, H, b''.join(bytes(r) for r in canvas))
    return W, H


def main():
    if len(sys.argv) != 2 or not os.path.isdir(sys.argv[1]):
        sys.exit(__doc__)
    d = sys.argv[1]
    lines = []

    def say(s=''):
        lines.append(s)

    log_path = os.path.join(d, 'run.log')
    log = open(log_path, encoding='utf-8', errors='replace').read() if os.path.exists(log_path) else ''
    rep_path = os.path.join(d, 'report.txt')
    rep = open(rep_path, encoding='utf-8', errors='replace').read() if os.path.exists(rep_path) else ''

    say('run: ' + os.path.basename(os.path.normpath(d)))
    m = re.search(r'^== run .*exit (\S+)', log, re.M)
    say('exit: %s (run.log)' % (m.group(1) if m else 'unknown: no run.log header'))
    if 'stopped by run_pc.ps1' in log:
        say('HUNG: the real-time limit stopped it (run.log)')
    if not rep:
        say('NO REPORT: the launcher ended before writing report.txt (a crash or a kill)')
    for key in ('stop', 'guest', 'host', 'untranslated call targets', 'unmapped memory accesses'):
        m = re.search(r'^%s: (.*)$' % re.escape(key), rep, re.M)
        if m:
            say('%s: %s (report.txt)' % (key, m.group(1).strip()))

    perf = re.findall(r'^perf: ([\d.]+) fps shown, .*?speed (-?[\d.]+)x \| game (-?\d+)%', log, re.M)
    if perf:
        fps = [float(p[0]) for p in perf]
        spd = [float(p[1]) for p in perf]
        busy = [int(p[2]) for p in perf]
        # Readings with the menu open or a load in them can be negative or near zero: shown as-is.
        say('perf lines: %d (run.log, every 5 s)' % len(perf))
        say('  speed: min %.2fx, median %.2fx, max %.2fx' % (min(spd), statistics.median(spd), max(spd)))
        say('  fps shown: min %.1f, median %.1f' % (min(fps), statistics.median(fps)))
        say('  game thread busy: median %d%%, max %d%%' % (statistics.median(busy), max(busy)))
        slow = [i for i, s in enumerate(spd) if 0 < s < 0.95]
        if slow:
            say('  below 0.95x: lines %s' % ', '.join(str(i + 1) for i in slow[:20]))

    # A count of none ("0 failed", "0 errors") is not an error.
    errs = [l for l in log.splitlines()
            if re.search(r'(?i)\b(error|errors|fault|exception|assert|abort|failed|cannot|unknown option)\b',
                         re.sub(r'(?i)\b0 (failed|errors?|faults?)\b', '', l))
            and not l.startswith('==')]
    say('error-like lines: %d (run.log)' % len(errs))
    for l in errs[:15]:
        say('  ' + l[:200])

    ppms = sorted(f for f in os.listdir(d) if re.match(r'screenshot-\d+\.ppm$', f))
    shots, names = [], []
    for f in ppms:
        try:
            w, h, rgb = read_ppm(os.path.join(d, f))
        except (OSError, ValueError) as e:
            say('screenshot %s unreadable: %s' % (f, e))
            continue
        write_png(os.path.join(d, f[:-4] + '.png'), w, h, rgb)
        os.remove(os.path.join(d, f))
        shots.append((w, h, rgb))
        names.append(f[:-4])
    pngs = [f for f in os.listdir(d) if re.match(r'screenshot-\d+\.png$', f)]
    say('screenshots: %d (screenshot-NNN.png)%s' % (len(pngs), '' if shots or not pngs else ', converted on an earlier read'))
    if shots:
        W, H = contact_sheet(shots, os.path.join(d, 'sheet.png'))
        say('sheet: sheet.png (%dx%d, in order, left to right)' % (W, H))
        flat = [i for i, (w, h, rgb) in enumerate(shots) if len(set(rgb[::997])) <= 2]
        if flat:
            say('  one colour (black or blank?): %s' % ', '.join(names[i] for i in flat))

    text = '\n'.join(lines) + '\n'
    with open(os.path.join(d, 'summary.txt'), 'w', encoding='utf-8') as f:
        f.write(text)
    sys.stdout.write(text)
    return 0


if __name__ == '__main__':
    sys.exit(main())
