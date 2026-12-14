"""Reproduce Boat Wave views and timing on the live Vulkan viewport, isolated from player data."""
import argparse
from pathlib import Path
import os
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
CASES = {
    'morning': ('390x844', 'cast dawn touch frames=68'),
    'evening': ('960x540', 'play sunset cross ride touch'),
    'helm': ('960x540', 'play ride night rough helm wipe touch'),
    'coast': ('1280x720', 'play wild sunset nohud'),
    'noon': ('1280x720', 'play noon ride nohud'),
    'crest': ('1280x720', 'play heave rough night ride nohud frames=246'),
    'daystorm': ('540x960', 'play extreme rough ride touch'),
    'panel': ('1280x720', 'play helm sunset ride nohud'),
    'swell': ('1280x720', 'play rough beam ride nohud'),
    'title': ('1280x720', 'title frames=55'),
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder', type=Path)
    parser.add_argument('--godot', default=os.getenv('GODOT', str(
        ROOT / '.tools/godot/Godot_v4.8-stable_win64_console.exe') if os.name == 'nt' else 'godot'))
    parser.add_argument('--cases', nargs='+', choices=list(CASES), default=list(CASES))
    parser.add_argument('--quality', type=int, choices=(0, 1, 2), default=2)
    parser.add_argument('--bench', type=int, default=0, help='repeats per scene per quality')
    parser.add_argument('--bench-only', action='store_true')
    parser.add_argument('--movie', action='store_true', help='record a continuous storm passage as AVI')
    parser.add_argument('--movie-only', action='store_true', help='skip stills and just record the passage')
    parser.add_argument('--demos', action='store_true', help='record the glass and approach demonstrations')
    parser.add_argument('--extras', action='store_true', help='fleet, instrument and biome checks')
    parser.add_argument('--position', default='2200,100')
    args = parser.parse_args()
    out = args.folder.resolve()
    out.mkdir(parents=True, exist_ok=True)

    def run(label, size, test, user_args, movie=False):
        command = [args.godot, '--path', str(ROOT / 'game'), '--disable-vsync',
                   '--fixed-fps', '60', '--position', args.position, '--resolution', size,
                   '--audio-driver', 'Dummy', '--quit-after', '1500']
        if movie:
            command.extend(['--write-movie', str(out / (label+'.avi'))])
            user_args.append('--check-audio')
        command.extend(['--script', f'res://tests/{test}.gd', '--', *user_args])
        result = subprocess.run(command, capture_output=True, timeout=240)
        log = (result.stdout + result.stderr).decode('utf-8', 'replace')
        (out / (label+'.log')).write_text(log, encoding='utf-8')
        expected = 'CAPTURE ' if test == 'capture' else 'BENCH '
        if result.returncode or expected not in log or re.search(r'(?:ERROR|WARNING):', log):
            raise RuntimeError(f'{label} failed ({result.returncode})\n{log[-1500:]}')
        print(label, *[line for line in log.splitlines() if line.startswith(('VIEW ', 'BENCH '))], flush=True)

    def shoot(label, size, flags, movie=False):
        image = out / (label+'.png')
        run(label, size, 'capture', [str(image), *flags.split(), f'q{args.quality}'], movie)
        if not image.is_file():
            raise RuntimeError(f'No image saved to {image}')

    if not args.bench_only and not args.movie_only:
        for name in args.cases:
            shoot(name, *CASES[name])
    if args.movie or args.movie_only:
        shoot('passage', '1280x720', 'play rough night heave ride nohud frames=780', True)
    if args.demos:
        shoot('glass', '1280x720', 'play night rough ride nohud demonstrate frames=630', True)
        shoot('inlet', '1280x720', 'play inlet ride nohud frames=660', True)
    if args.extras:
        for tier in range(6):
            shoot(f'fleet-{tier}', '960x540', f'play quarter tier{tier} nohud frames=45')
        for index in range(7):
            light = 'night' if index in (5, 6) else 'noon'
            shoot(f'sea-{index}', '960x540', f'play {light} biome{index} ride nohud')
        for name, size, flags in [
            ('pier', '1280x720', 'play wild twilight nohud frames=66'),
            ('folded', '960x540', 'play ride night rough helm touch'),
            ('upright', '960x540', 'play ride night rough helm glass touch'),
            ('menu', '390x844', 'nav touch'),
            ('wheel', '390x844', 'play ride rough helm wipe touch'),
            ('broadside', '1280x720', 'play beam heave rough ride night frames=345 nohud'),
            ('lightning', '1280x720', 'play rough night ride frames=544 nohud'),
        ]:
            shoot(name, size, flags)
    for repeat in range(args.bench):
        for view in ('normal', 'helm'):
            for level in range(3):
                run(f'{view}-{level}-{repeat}', '1280x720', 'bench', [view, str(level)])


if __name__ == '__main__':
    main()
