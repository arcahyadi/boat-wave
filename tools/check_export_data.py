"""Check the five archives and load each packaged PCK in isolated editor processes."""
from pathlib import Path
import argparse
import hashlib
import os
import re
import subprocess
import tempfile
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
TARGETS = ('windows-x86_64', 'linux-x86_64', 'macos-unsigned', 'ios-source-xcode', 'android-debug')


def play(godot, pack, out, mode, test, marker):
    # Test scripts are not exported. The editor loads the external script against
    # the actual main pack. Its slot files live under out/../.tools/qa.
    command = [godot, '--headless', '--path', str(out), '--main-pack', str(pack),
               '--fixed-fps', '60', '--quit-after', '14000', '--script',
               str(ROOT / 'game/tests' / f'test_{test}.gd'), '--', mode, 'export_qa']
    run = subprocess.run(command, cwd=out, capture_output=True, timeout=140)
    log = (run.stdout + run.stderr).decode('utf-8', 'replace')
    (out / f'{test}-{mode}.log').write_text(log, encoding="utf8")
    summary = re.search(marker + r": [1-9]\d* checks, 0 failures", log)
    if run.returncode or re.search(r"WARNING:|ERROR:|^FAIL ", log, re.MULTILINE) or not summary:
        raise RuntimeError(f'{out.name} {test} {mode} failed\n{log[-1200:]}')
    return summary.group()


def verify(args):
    qa = ROOT / '.tools/qa'
    qa.mkdir(exist_ok=True, parents=True)
    folder = Path(tempfile.mkdtemp(prefix="pack-check-", dir=qa))
    print(folder, flush=True)
    manifest = (args.folder/'SHA256SUMS.txt').read_text(encoding='utf-8')
    files = {}
    for line in manifest.splitlines():
        digest, name = line.split(maxsplit=1)
        name = name.removeprefix('*')
        if name in files or Path(name).name != name or not name.startswith('BoatWave-'):
            raise ValueError(f'Unexpected archive name {name}')
        files[name] = digest
    if len(files) != len(TARGETS):
        raise ValueError('Incomplete package set')
    for target in TARGETS:
        suffix = target + ('.apk' if target == 'android-debug' else '.zip')
        name, = [key for key in files if key.endswith('-'+suffix)]
        path = args.folder / name
        with path.open('rb') as file:
            if hashlib.file_digest(file, 'sha256').hexdigest() != files[name]:
                raise ValueError(f'Checksum mismatch for {name}')
        with ZipFile(path) as archive:
            broken = archive.testzip()
            if broken:
                raise ValueError(f'CRC error {name}: {broken}')
            if target == 'android-debug':
                for asset in ['art/dials.png', 'art/weather.png', 'sound/latch.ogg', 'sound/sweep.ogg']:
                    spec = archive.read('assets/'+asset+'.import').decode('utf-8')
                    remapped = re.findall(r'path(?:\.\w+)?="res://(.*?)"', spec)
                    if not remapped or not all('assets/'+dest in archive.namelist() for dest in remapped):
                        raise ValueError(f'Incomplete import for {asset}')
                print(target, 'SHA256 CRC and remapped assets passed', flush=True)
                continue
            out = folder / target / 'app'
            out.mkdir(parents=True)
            entry, = [s for s in archive.namelist() if s.endswith('.pck')]
            pack = out / 'BoatWave.pck'
            pack.write_bytes(archive.read(entry))
            for binary in ('BoatWave.exe','BoatWave.x86_64'):
                if 'BoatWave/'+binary in archive.namelist():
                    (out / binary).write_bytes(archive.read('BoatWave/'+binary))
                    (out / binary).chmod(0o755)
        if args.extract_only:
            continue
        for test, marker in [('game', 'Playthrough'), ('windshield', 'Windshield')]:
            for mode in ('fresh','reload'):
                result = play(args.godot, pack, out, mode, test, marker)
                print(target, mode, result, flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--folder', type=Path, default=ROOT / 'builds/packages')
    parser.add_argument('--godot', default=os.getenv('GODOT', str(
        ROOT / '.tools/godot/Godot_v4.8-stable_win64_console.exe') if os.name == 'nt' else 'godot'))
    parser.add_argument('--extract-only', action='store_true')
    verify(parser.parse_args())
