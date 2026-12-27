"""Turns a recording build's counts from the Switch into the .gcda files a PGO build reads.

    python tools/pgo_merge.py --tool <aarch64-none-elf-gcov-tool> --record <recording build folder>
                              --out <folder> counts.gcfn [more.gcfn ...]

A recording build (tools/win/build_switch.ps1 -Record) writes one stream per launch: for each source
file a "gcfn" record with the name the .gcda would have had on the PC, then its .gcda data.
gcov-tool merge-stream adds the streams up in those places. This script then moves the files out of
the recording build's folder, to the same relative paths under --out, and fills in what the stream
form leaves at 0: the run count and the highest counter, from which GCC decides what is hot (its
threshold is the highest counter / 10000; with 0 every line that ran once would count as hot).
"""
import argparse, os, shutil, struct, subprocess, sys

DATA, SUMMARY, FUNCTION, ARCS = 0x67636461, 0xA1000000, 0x01000000, 0x01A10000


def records(b):
    """(tag, offset of the data, length in bytes; negative for counters that are all 0)"""
    if len(b) < 16 or struct.unpack_from('<I', b)[0] != DATA:
        raise ValueError('not a gcda file')
    at = 16
    while at + 8 <= len(b):
        tag, n = struct.unpack_from('<Ii', b, at)
        if tag == 0:
            break
        at += 8
        if n > 0 and at + n > len(b):
            raise ValueError('cut short')
        yield tag, at, n
        at += max(n, 0)


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--tool', required=True)
    p.add_argument('--record', required=True)
    p.add_argument('--out', required=True)
    p.add_argument('streams', nargs='+')
    a = p.parse_args()
    rec = os.path.abspath(a.record)

    def found():
        return [os.path.join(d, f) for d, _, fs in os.walk(rec) for f in fs if f.endswith('.gcda')]

    for f in found():  # left over from an earlier merge: they would be added in again
        os.remove(f)
    for s in a.streams:
        r = subprocess.run([a.tool, 'merge-stream', s], capture_output=True, text=True)
        if r.returncode:
            sys.exit(f'{s}: gcov-tool failed: {(r.stderr or r.stdout).strip()[:400]}')
    files = found()
    if not files:
        sys.exit(f'nothing merged into {rec}: are the counts from this recording build?')
    data, top, ran, functions = {}, 0, 0, 0
    for f in files:
        b = bytearray(open(f, 'rb').read())
        for tag, at, n in records(b):
            functions += tag == FUNCTION
            if tag == ARCS and n > 0:
                c = struct.unpack_from(f'<{n // 8}Q', b, at)
                ran += any(c)
                top = max(top, max(c))
        data[f] = b
    if not top:
        sys.exit('every counter is 0')
    if os.path.isdir(a.out):
        shutil.rmtree(a.out)
    for f, b in data.items():
        for tag, at, n in records(b):
            if tag == SUMMARY:
                struct.pack_into('<II', b, at, len(a.streams), min(top, 0xFFFFFFFF))
        to = os.path.join(a.out, os.path.relpath(f, rec))
        os.makedirs(os.path.dirname(to), exist_ok=True)
        open(to, 'wb').write(b)
        os.remove(f)
    print(f'{len(a.streams)} stream(s): {len(files)} files, {functions} functions, {ran} of them ran, '
          f'highest counter {top}')


if __name__ == '__main__':
    main()
