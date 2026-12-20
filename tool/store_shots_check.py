#!/usr/bin/env python3
"""Check that a store screenshot set is one run, of the right size, in every language.

The frames are rendered by `flutter test test/screenshot_test.dart` under
CAPTURE_MODE, one pass per language. Nothing inside a frame says which run
produced it, so the job writes a manifest for the frames it just rendered and
this reads that manifest back. A folder assembled by hand, two runs mixed
together, a language that rendered nothing, or a frame of the wrong size fails
here instead of shipping as a screenshot set.

  python3 tool/store_shots_check.py write build/store_shots --langs tr,ar,en
  python3 tool/store_shots_check.py check build/store_shots --langs tr,ar,en
"""

import argparse
import json
import os
import struct
import sys

# The 6.1" phone slot the store compositions read. A frame of any other size is
# not a frame this set can use.
WIDTH, HEIGHT = 1170, 2532
# A set smaller than this is a walk that stopped early, not a store set.
MIN_FRAMES = 8
# A PNG smaller than this is a blank or near-blank frame.
MIN_BYTES = 2000
MANIFEST = 'manifest.json'


def png_size(path):
    with open(path, 'rb') as f:
        head = f.read(24)
    if head[:8] != b'\x89PNG\r\n\x1a\n' or head[12:16] != b'IHDR':
        raise SystemExit(f'{path}: not a PNG')
    return struct.unpack('>II', head[16:24])


def frames_of(root, lang):
    d = os.path.join(root, lang)
    if not os.path.isdir(d):
        return []
    return sorted(n for n in os.listdir(d) if n.endswith('.png'))


def run_identity():
    return {
        'run_id': os.environ.get('GITHUB_RUN_ID', ''),
        'run_attempt': os.environ.get('GITHUB_RUN_ATTEMPT', ''),
        'sha': os.environ.get('GITHUB_SHA', ''),
    }


def write(root, langs):
    manifest = run_identity()
    manifest['langs'] = {}
    for lang in langs:
        frames = frames_of(root, lang)
        if not frames:
            raise SystemExit(f'write: no frames for "{lang}" in {root}/{lang}')
        manifest['langs'][lang] = {}
        for name in frames:
            path = os.path.join(root, lang, name)
            w, h = png_size(path)
            manifest['langs'][lang][name] = {
                'width': w,
                'height': h,
                'bytes': os.path.getsize(path),
            }
    out = os.path.join(root, MANIFEST)
    with open(out, 'w', encoding='utf-8') as f:
        json.dump(manifest, f, indent=2, sort_keys=True)
        f.write('\n')
    total = sum(len(v) for v in manifest['langs'].values())
    print(f'wrote {out}: {total} frames, {len(manifest["langs"])} languages')


def fail(problems):
    for p in problems:
        print(f'::error::{p}')
    raise SystemExit(f'the set is not shippable: {len(problems)} problem(s)')


def check(root, langs):
    problems = []
    path = os.path.join(root, MANIFEST)
    if not os.path.isfile(path):
        fail([f'no {MANIFEST} in {root}: these frames were not written by a run '
              f'that recorded itself, so nothing ties them to a build'])
    with open(path, encoding='utf-8') as f:
        manifest = json.load(f)

    # One run, not one tree: a frame from an older run left in the folder makes
    # the set a mixture, and a mixture cannot be consumed by a release.
    now = run_identity()
    for key in ('run_id', 'sha'):
        if now[key] and manifest.get(key) != now[key]:
            problems.append(
                f'{MANIFEST} says {key}={manifest.get(key)!r} but this run is '
                f'{now[key]!r}: the frames are not from this build')

    recorded = manifest.get('langs', {})
    sets = {}
    for lang in langs:
        on_disk = frames_of(root, lang)
        if not on_disk:
            problems.append(f'"{lang}" rendered no frames')
            continue
        sets[lang] = on_disk
        if len(on_disk) < MIN_FRAMES:
            problems.append(
                f'"{lang}" has {len(on_disk)} frames, fewer than the '
                f'{MIN_FRAMES} a complete walk draws: it stopped early')
        if sorted(recorded.get(lang, {})) != on_disk:
            problems.append(
                f'"{lang}" on disk is not the set the run wrote: '
                f'{sorted(set(on_disk) - set(recorded.get(lang, {})))} appeared '
                f'after the run, '
                f'{sorted(set(recorded.get(lang, {})) - set(on_disk))} went missing')
        for name in on_disk:
            w, h = png_size(os.path.join(root, lang, name))
            if (w, h) != (WIDTH, HEIGHT):
                problems.append(f'{lang}/{name} is {w}x{h}, not {WIDTH}x{HEIGHT}')
            size = os.path.getsize(os.path.join(root, lang, name))
            if size < MIN_BYTES:
                problems.append(f'{lang}/{name} is {size} bytes: a blank frame')

    # The same walk in every language: a language missing a screen is a screen
    # nobody will see in that market.
    if len(sets) > 1:
        names = {lang: set(v) for lang, v in sets.items()}
        union = set().union(*names.values())
        for lang, have in names.items():
            missing = sorted(union - have)
            if missing:
                problems.append(f'"{lang}" is missing {missing}')

    if problems:
        fail(problems)
    total = sum(len(v) for v in sets.values())
    print(f'{total} frames, {len(sets)} languages ({", ".join(sorted(sets))}), '
          f'every frame {WIDTH}x{HEIGHT}, one run {manifest.get("sha", "?")} '
          f'#{manifest.get("run_attempt", "?")}')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('action', choices=['write', 'check'])
    ap.add_argument('root')
    ap.add_argument('--langs', required=True,
                    help='comma-separated language codes the app draws')
    args = ap.parse_args()
    langs = [l.strip() for l in args.langs.split(',') if l.strip()]
    if not langs:
        raise SystemExit('--langs is empty')
    if args.action == 'write':
        write(args.root, langs)
    else:
        check(args.root, langs)


if __name__ == '__main__':
    main()
