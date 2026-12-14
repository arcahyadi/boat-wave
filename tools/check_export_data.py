"""Check the five archives and load each packaged PCK in isolated editor processes."""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import time
from zipfile import ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
TARGETS: tuple[str, ...] = (
    'windows-x86_64',
    'linux-x86_64',
    'macos-unsigned',
    'ios-source-xcode',
    'android-debug',
)
APK_IMPORT_ASSETS: tuple[str, ...] = (
    'art/dials.png',
    'art/weather.png',
    'sound/latch.ogg',
    'sound/sweep.ogg',
    'art/fonts/boat-ja.ttf',
    'art/fonts/boat-zh_CN.ttf',
    'art/fonts/boat-ko.ttf',
)
APK_I18N_FILES: tuple[str, ...] = (
    'i18n/id.json',
    'i18n/en.json',
    'i18n/ms.json',
    'i18n/pt_BR.json',
    'i18n/es.json',
    'i18n/ja.json',
    'i18n/zh_CN.json',
    'i18n/ko.json',
)
PCK_TESTS: tuple[tuple[str, str], ...] = (
    ('game', 'Playthrough'),
    ('windshield', 'Windshield'),
    ('languages', 'Languages'),
)
REMAP_PATH_RE = re.compile(r'^path(?:\.\w+)?="res://([^"\r\n]+)"', re.MULTILINE)


def _check_apk_remap_targets(
    archive: ZipFile,
    infos: dict[str, ZipInfo],
    spec_entry: str,
    asset: str,
    kind: str,
) -> None:
    if spec_entry not in infos or infos[spec_entry].file_size <= 0:
        raise ValueError(f'Missing or empty {kind} for {asset}')
    spec = archive.read(spec_entry).decode('utf-8')
    remapped = REMAP_PATH_RE.findall(spec)
    if not remapped or not all(
        f'assets/{dest}' in infos and infos[f'assets/{dest}'].file_size > 0
        for dest in remapped
    ):
        raise ValueError(f'Incomplete {kind} for {asset}')


def check_apk_assets(archive: ZipFile) -> None:
    infos = {info.filename: info for info in archive.infolist() if not info.is_dir()}
    for asset in APK_IMPORT_ASSETS:
        _check_apk_remap_targets(archive, infos, f'assets/{asset}.import', asset, 'import')
    for asset in APK_I18N_FILES:
        raw_name = f'assets/{asset}'
        remap_name = f'assets/{asset}.remap'
        has_raw = raw_name in infos
        has_remap = remap_name in infos
        if not has_raw and not has_remap:
            raise ValueError(f'Missing i18n resource for {asset}')
        if has_remap:
            _check_apk_remap_targets(archive, infos, remap_name, asset, 'remap')
        if has_raw:
            if infos[raw_name].file_size <= 0:
                raise ValueError(f'Empty i18n resource for {asset}')
            try:
                data = json.loads(archive.read(raw_name).decode('utf-8-sig'))
            except (UnicodeDecodeError, json.JSONDecodeError) as exc:
                raise ValueError(f'Invalid JSON resource for {asset}: {exc}') from exc
            if not isinstance(data, dict) or not data:
                raise ValueError(f'Expected non-empty JSON object for {asset}')


def play(
    godot: str,
    pack: Path,
    out: Path,
    mode: str,
    test: str,
    marker: str,
    key: str = 'export_qa',
) -> str:
    # Test scripts are not exported. The editor loads the external script against
    # the actual main pack. Its slot files live under out/../.tools/qa.
    command = [
        godot, '--headless', '--path', str(out), '--main-pack', str(pack),
        '--fixed-fps', '60', '--quit-after', '14000', '--script',
        str(ROOT / 'game/tests' / f'test_{test}.gd'), '--', mode, key,
    ]
    run = subprocess.run(command, cwd=out, capture_output=True, timeout=180)
    log = (run.stdout + run.stderr).decode('utf-8', 'replace')
    (out / f'{test}-{mode}.log').write_text(log, encoding='utf-8')
    summary = re.search(rf'^{re.escape(marker)}: [1-9]\d* checks, 0 failures\b', log, re.MULTILINE)
    if run.returncode or re.search(r'WARNING:|ERROR:|^FAIL ', log, re.MULTILINE) or not summary:
        raise RuntimeError(f'{out.parent.name} {test} {mode} failed\n{log[-1200:]}')
    return summary.group()


def verify(args: argparse.Namespace) -> None:
    qa = ROOT / '.tools/qa'
    qa.mkdir(exist_ok=True, parents=True)
    folder = Path(tempfile.mkdtemp(prefix='pack-check-', dir=qa))
    print(folder, flush=True)
    manifest = (args.folder / 'SHA256SUMS.txt').read_text(encoding='utf-8')
    files: dict[str, str] = {}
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
        name, = [key for key in files if key.endswith('-' + suffix)]
        path = args.folder / name
        with path.open('rb') as file:
            if hashlib.file_digest(file, 'sha256').hexdigest() != files[name]:
                raise ValueError(f'Checksum mismatch for {name}')
        with ZipFile(path) as archive:
            broken = archive.testzip()
            if broken:
                raise ValueError(f'CRC error {name}: {broken}')
            if target == 'android-debug':
                check_apk_assets(archive)
                print(target, 'SHA256 CRC, i18n, font imports and remapped assets passed', flush=True)
                continue
            out = folder / target / 'app'
            out.mkdir(parents=True)
            entry, = [s for s in archive.namelist() if s.endswith('.pck')]
            pack = out / 'BoatWave.pck'
            pack.write_bytes(archive.read(entry))
            for binary in ('BoatWave.exe', 'BoatWave.x86_64'):
                if 'BoatWave/' + binary in archive.namelist():
                    (out / binary).write_bytes(archive.read('BoatWave/' + binary))
                    (out / binary).chmod(0o755)
        if args.extract_only:
            continue
        for test, marker in PCK_TESTS:
            key = f'{test}_{time.time_ns()}'
            for mode in ('fresh', 'reload'):
                result = play(args.godot, pack, out, mode, test, marker, key)
                print(target, mode, result, flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--folder', type=Path, default=ROOT / 'builds/packages')
    parser.add_argument('--godot', default=os.getenv('GODOT', str(
        ROOT / '.tools/godot/Godot_v4.8-stable_win64_console.exe') if os.name == 'nt' else 'godot'))
    parser.add_argument('--extract-only', action='store_true')
    verify(parser.parse_args())
