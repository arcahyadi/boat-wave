"""Package existing Boat Wave exports into builds/packages with CRC and SHA-256 checks."""

from __future__ import annotations

import hashlib
import os
import plistlib
import re
import shutil
import stat
import sys
import tempfile
import time
import zipfile
from pathlib import Path
from typing import Callable, TypeVar

ROOT = Path(__file__).resolve().parent.parent
BUILDS = ROOT / "builds"
OUT_DIR = BUILDS / "packages"
CHUNK = 1024 * 1024
T = TypeVar("T")

LICENSE_PATHS = (
    "game/art/godot-license.txt",
    "game/art/godot-copyright.txt",
    "game/art/fonts/outfit-OFL.txt",
    "game/art/fonts/fraunces-OFL.txt",
    "game/art/fonts/boat-ja-OFL.txt",
    "game/art/fonts/boat-zh_CN-OFL.txt",
    "game/art/fonts/boat-ko-OFL.txt",
)
LICENSES = tuple(ROOT / rel for rel in LICENSE_PATHS)

IOS_FILES = ("BoatWave.pck", "PrivacyInfo.xcprivacy")
IOS_DIRS = (
    "BoatWave",
    "BoatWave.xcodeproj",
    "BoatWave.xcframework",
    "AccessKit.xcframework",
    "MoltenVK.xcframework",
)
IOS_OPTIONAL_DIRS = (
    "libgodot_camera.visionos.debug.xcframework",
    "libgodot_camera.visionos.release.xcframework",
)
IOS_REQUIRED_FILES = (
    "BoatWave/BoatWave-Info.plist",
    "BoatWave/BoatWave.entitlements",
    "BoatWave/Launch Screen.storyboard",
    "BoatWave/en.lproj/InfoPlist.strings",
    "BoatWave/dummy.cpp",
    "BoatWave/dummy.h",
    "BoatWave/dummy.swift",
    "BoatWave/Images.xcassets/AppIcon.appiconset/Contents.json",
    "BoatWave.xcodeproj/project.pbxproj",
    "BoatWave.xcodeproj/project.xcworkspace/contents.xcworkspacedata",
    "BoatWave.xcodeproj/xcshareddata/xcschemes/BoatWave.xcscheme",
)
IOS_REQUIRED_XCFRAMEWORKS = (
    "BoatWave.xcframework",
    "AccessKit.xcframework",
    "MoltenVK.xcframework",
)
IOS_SKIP_DIRS = {
    "xcuserdata", "deriveddata", "build", "__pycache__", "cache", "caches", "tmp",
}
IOS_SKIP_EXTS = {
    ".p12", ".p8", ".pem", ".key", ".cer", ".crt", ".der", ".mobileprovision",
    ".provisionprofile", ".jks", ".keystore", ".xcuserstate", ".log", ".tmp",
    ".bak", ".swp", ".orig", ".env", ".ipa", ".dsym",
}
IOS_SKIP_NAMES = {"thumbs.db", "desktop.ini", "export_credentials.cfg"}


def _is_link(path: Path) -> bool:
    return path.is_symlink() or (hasattr(os.path, "isjunction") and os.path.isjunction(path))


def require_file(path: Path) -> Path:
    if _is_link(path) or not path.is_file():
        raise RuntimeError(f"Missing input file: {path}")
    if path.stat().st_size <= 0:
        raise RuntimeError(f"Empty input file: {path}")
    return path


def require_dir(path: Path) -> Path:
    if _is_link(path) or not path.is_dir():
        raise RuntimeError(f"Missing input directory: {path}")
    if not any(path.iterdir()):
        raise RuntimeError(f"Empty input directory: {path}")
    return path


def read_version(presets_path: Path | None = None) -> str:
    presets = require_file(ROOT / "game/export_presets.cfg" if presets_path is None else Path(presets_path))
    text = presets.read_text(encoding="utf-8")
    versions = re.findall(r'^application/short_version="([^"]*)"[ \t]*$', text, re.MULTILINE)
    if not versions:
        raise RuntimeError(f"Version not found in {presets}")
    unique = sorted(set(versions))
    if len(unique) != 1:
        raise RuntimeError(f"Conflicting versions in {presets}: {unique}")
    ver = unique[0]
    if not re.fullmatch(r"[0-9A-Za-z][0-9A-Za-z._+-]*", ver) or ".." in ver:
        raise RuntimeError(f"Invalid version '{ver}' in {presets}")
    return ver


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as fh:
        while chunk := fh.read(CHUNK):
            digest.update(chunk)
    return digest.hexdigest()


def is_ios_dir_skipped(name: str) -> bool:
    low = name.lower()
    return low.startswith(".") or low in IOS_SKIP_DIRS or low.endswith((".xcuserdatad", ".dsym"))


def is_ios_allowed(rel: Path) -> bool:
    parts = rel.parts
    if rel.is_absolute() or rel.anchor or not parts or any(p.startswith(".") for p in parts):
        return False
    if any(is_ios_dir_skipped(p) for p in parts[:-1]):
        return False
    name = parts[-1].lower()
    return name not in IOS_SKIP_NAMES and rel.suffix.lower() not in IOS_SKIP_EXTS


def _read_plist(path: Path) -> dict[str, object]:
    try:
        data = plistlib.loads(path.read_bytes())
    except Exception as exc:
        raise RuntimeError(f"Invalid plist file: {path}: {exc}") from exc
    if not isinstance(data, dict):
        raise RuntimeError(f"Expected dictionary plist: {path}")
    return data


def _walk_ios_dir(ios_dir: Path, ios_root: Path, top: Path, items: list[tuple[Path, str]]) -> None:
    if not top.resolve().is_relative_to(ios_root):
        raise RuntimeError(f"Path escapes iOS directory: {top}")
    before = len(items)
    for dirpath, dirnames, filenames in os.walk(top):
        dirnames[:] = sorted(
            d for d in dirnames
            if not is_ios_dir_skipped(d) and not _is_link(Path(dirpath) / d)
        )
        for fname in sorted(filenames):
            src = Path(dirpath) / fname
            if _is_link(src) or not src.is_file():
                continue
            rel = src.relative_to(ios_dir)
            if not is_ios_allowed(rel):
                continue
            if not src.resolve().is_relative_to(ios_root):
                raise RuntimeError(f"Path escapes iOS directory: {src}")
            items.append((src, f"BoatWave-ios-xcode/{rel.as_posix()}"))
    if len(items) == before:
        raise RuntimeError(f"No packageable files in iOS directory: {top}")


def _validate_xcframework(
    fw_dir: Path,
    ios_root: Path,
    collected: set[Path],
    require_ios_libs: bool,
) -> None:
    fw_root = fw_dir.resolve()
    plist_path = require_file(fw_dir / "Info.plist")
    plist_resolved = plist_path.resolve()
    if not plist_resolved.is_relative_to(ios_root) or plist_resolved not in collected:
        raise RuntimeError(f"XCFramework Info.plist missing from iOS package: {plist_path}")
    data = _read_plist(plist_path)
    if data.get("CFBundlePackageType") != "XFWK":
        raise RuntimeError(f"Invalid XCFramework Info.plist package type: {plist_path}")
    libs = data.get("AvailableLibraries")
    if not isinstance(libs, list) or not libs:
        raise RuntimeError(f"Missing AvailableLibraries in {plist_path}")
    if not require_ios_libs:
        return
    ios_slices = [
        entry for entry in libs
        if isinstance(entry, dict) and entry.get("SupportedPlatform") == "ios"
    ]
    if not ios_slices or not any(not entry.get("SupportedPlatformVariant") for entry in ios_slices):
        raise RuntimeError(f"Missing iOS device library slice in {plist_path}")
    for entry in ios_slices:
        lib_id = entry.get("LibraryIdentifier")
        lib_rel = entry.get("LibraryPath")
        if not isinstance(lib_id, str) or not isinstance(lib_rel, str) or not lib_id or not lib_rel:
            raise RuntimeError(f"Invalid XCFramework library entry in {plist_path}")
        id_part = Path(lib_id)
        rel_part = Path(lib_rel)
        if (
            id_part.is_absolute() or id_part.anchor or ".." in id_part.parts
            or rel_part.is_absolute() or rel_part.anchor or ".." in rel_part.parts
        ):
            raise RuntimeError(f"Unsafe XCFramework library path in {plist_path}: {lib_id}/{lib_rel}")
        lib_path = fw_dir / id_part / rel_part
        if lib_path.suffix.lower() != ".a":
            raise RuntimeError(f"Expected static library (.a) in {plist_path}: {lib_rel}")
        lib_file = require_file(lib_path)
        lib_resolved = lib_file.resolve()
        if not lib_resolved.is_relative_to(fw_root) or lib_resolved not in collected:
            raise RuntimeError(f"XCFramework library missing from iOS package: {lib_path}")


def collect_ios_files(ios_dir: Path) -> list[tuple[Path, str]]:
    ios_root = require_dir(ios_dir).resolve()
    items: list[tuple[Path, str]] = []
    for name in IOS_FILES:
        src = require_file(ios_dir / name)
        if not src.resolve().is_relative_to(ios_root):
            raise RuntimeError(f"Path escapes iOS directory: {src}")
        items.append((src, f"BoatWave-ios-xcode/{name}"))
    for name in IOS_DIRS:
        _walk_ios_dir(ios_dir, ios_root, require_dir(ios_dir / name), items)
    present_optional: list[Path] = []
    for name in IOS_OPTIONAL_DIRS:
        opt_dir = ios_dir / name
        if os.path.lexists(opt_dir):
            top = require_dir(opt_dir)
            _walk_ios_dir(ios_dir, ios_root, top, items)
            present_optional.append(top)

    collected = {src.resolve() for src, _ in items}
    _read_plist(ios_dir / "PrivacyInfo.xcprivacy")
    for rel_str in IOS_REQUIRED_FILES:
        req = require_file(ios_dir / rel_str)
        req_resolved = req.resolve()
        if not req_resolved.is_relative_to(ios_root) or req_resolved not in collected:
            raise RuntimeError(f"Mandatory iOS file missing from package: {req}")

    app_plist_path = ios_dir / "BoatWave/BoatWave-Info.plist"
    app_plist = _read_plist(app_plist_path)
    if app_plist.get("CFBundlePackageType") != "APPL" or any(
        not isinstance(app_plist.get(key), str) or not str(app_plist.get(key)).strip()
        for key in ("CFBundleIdentifier", "CFBundleExecutable", "CFBundleName")
    ):
        raise RuntimeError(f"Invalid iOS app Info.plist: {app_plist_path}")

    for fw_name in IOS_REQUIRED_XCFRAMEWORKS:
        _validate_xcframework(ios_dir / fw_name, ios_root, collected, require_ios_libs=True)
    for opt_fw in present_optional:
        _validate_xcframework(opt_fw, ios_root, collected, require_ios_libs=False)
    return items


def guide_bytes(platform: str, version: str) -> bytes:
    if platform == "Windows":
        steps = [
            "1. Ekstrak seluruh isi ZIP ke satu folder baru.",
            "2. Biarkan BoatWave.exe dan BoatWave.pck tetap berdampingan dalam folder yang sama.",
            "3. Buka BoatWave.exe untuk mulai bermain.",
        ]
        eol = "\r\n"
    elif platform == "Linux":
        steps = [
            "1. Ekstrak seluruh isi ZIP ke satu folder baru.",
            "2. Biarkan BoatWave.x86_64 dan BoatWave.pck tetap berdampingan dalam folder yang sama.",
            "3. Jalankan ./BoatWave.x86_64 dari terminal (jika izin hilang, jalankan: chmod +x BoatWave.x86_64).",
        ]
        eol = "\n"
    else:
        raise ValueError(f"Unsupported guide platform: {platform}")

    lines = [
        f"Boat Wave {version} ({platform}) - Panduan Singkat",
        "",
        "Ekstraksi & Menjalankan",
        *steps,
        "",
        "Kendali Keyboard & Mouse",
        "- W A S D / Panah          : Gas, mundur, dan belok",
        "- Klik kanan + geser/gulir : Tengok dan zoom",
        "- C                        : Pindah kamera buritan / kemudi",
        "- E                        : Ambil barang, interaksi, ambil foto",
        "- F                        : Memancing (< 5 knot; F lempar, F tarik di bidang emas)",
        "- X / L / V / H            : Mesin, lampu, wiper, klakson",
        "- U / J / R                : Bengkel kapal, Buku pelaut, radio",
        "- T                        : Autopilot (setelah upgrade)",
        "- P / Tab                  : Mode foto, sembunyikan HUD",
        "- Esc / F5                 : Jeda, simpan lokal",
        "",
        "Kendali Controller",
        "- Stik kiri / kanan : Kemudi / tengok",
        "- RB                : Ganti kamera",
        "- A / X / B / Y     : Ambil, memancing, mesin, bengkel",
        "- LB / Start        : Buku pelaut, jeda dan simpan",
        "",
        "Catatan",
        "- Seluruh permainan inti berjalan offline dengan 3 slot simpan lokal (Survival dan Creative).",
        "- Lisensi Godot dan font berada di folder licenses/.",
    ]
    return (eol.join(lines) + eol).encode("utf-8")


def set_zip_mode(info: zipfile.ZipInfo, mode: int | None) -> None:
    info.compress_type = zipfile.ZIP_DEFLATED
    if mode is not None:
        info.create_system = 3  # Unix external_attr requires create_system=3 for unzip permissions.
        info.external_attr = (stat.S_IFREG | mode) << 16


def add_file(zf: zipfile.ZipFile, src: Path, arcname: str, mode: int | None = None) -> None:
    info = zipfile.ZipInfo.from_file(src, arcname, strict_timestamps=False)
    set_zip_mode(info, mode)
    with src.open("rb") as fh, zf.open(info, "w") as dst:
        shutil.copyfileobj(fh, dst, CHUNK)


def add_bytes(zf: zipfile.ZipFile, arcname: str, data: bytes, mode: int | None = None) -> None:
    info = zipfile.ZipInfo(arcname, date_time=time.localtime()[:6])
    info.create_system = 0
    info.external_attr = 0x20
    set_zip_mode(info, mode)
    zf.writestr(info, data)


def atomic_write(dst: Path, writer: Callable[[Path], T]) -> T:
    tmp = dst.with_name(f"{dst.name}.tmp")
    try:
        result = writer(tmp)
        os.replace(tmp, dst)
        return result
    except BaseException:
        tmp.unlink(missing_ok=True)
        raise


def write_zip_atomic(
    dst: Path,
    writer: Callable[[zipfile.ZipFile], None],
    validator: Callable[[Path], T] | None = None,
) -> T | None:
    def _build(tmp: Path) -> T | None:
        with zipfile.ZipFile(tmp, "w", compression=zipfile.ZIP_DEFLATED) as zf:
            writer(zf)
        return validator(tmp) if validator is not None else None

    return atomic_write(dst, _build)


def copy_unchanged(src: Path, dst: Path) -> str:
    src_size = src.stat().st_size
    src_hash = sha256_file(src)

    def _copy_and_verify(tmp: Path) -> str:
        shutil.copyfile(src, tmp)
        if tmp.stat().st_size != src_size:
            raise RuntimeError(f"Copied size mismatch: {dst}")
        tmp_hash = sha256_file(tmp)
        if tmp_hash != src_hash:
            raise RuntimeError(f"Copied hash mismatch: {dst}")
        return tmp_hash

    return atomic_write(dst, _copy_and_verify)


def check_zip(
    path: Path,
    expected_sizes: dict[str, int] | None = None,
    required_names: set[str] | None = None,
    exec_names: set[str] | None = None,
    require_substring: str | None = None,
) -> int:
    with zipfile.ZipFile(path, "r") as zf:
        bad = zf.testzip()
        if bad is not None:
            raise RuntimeError(f"CRC check failed in {path}: {bad}")
        entries = zf.infolist()
        if not entries:
            raise RuntimeError(f"Empty archive: {path}")
        file_names = [i.filename for i in entries if not i.is_dir()]
        if len(set(file_names)) != len(file_names):
            raise RuntimeError(f"Duplicate entries in {path}")
        infos = {i.filename: i for i in entries}
        if expected_sizes is not None:
            if len(infos) != len(entries):
                raise RuntimeError(f"Duplicate entries in {path}")
            if set(infos) != set(expected_sizes):
                missing = sorted(set(expected_sizes) - set(infos))
                extra = sorted(set(infos) - set(expected_sizes))
                raise RuntimeError(f"Unexpected entries in {path}: missing={missing}, extra={extra}")
            for name, size in expected_sizes.items():
                if infos[name].file_size != size:
                    raise RuntimeError(f"Size mismatch for {name} in {path}: {infos[name].file_size} != {size}")
        for name in required_names or ():
            info = infos.get(name)
            if info is None or info.is_dir() or info.file_size <= 0:
                raise RuntimeError(f"Missing or empty entry {name} in {path}")
        for name in exec_names or ():
            info = infos.get(name)
            unix_mode = info.external_attr >> 16 if info is not None else 0
            if (
                info is None
                or info.file_size <= 0
                or info.create_system != 3
                or not stat.S_ISREG(unix_mode)
                or stat.S_IMODE(unix_mode) != 0o755
            ):
                raise RuntimeError(f"Missing Unix 0755 permission on {name} in {path}")
        if require_substring and not any(
            require_substring in name and not info.is_dir() and info.file_size > 0
            for name, info in infos.items()
        ):
            raise RuntimeError(f"Expected '{require_substring}' entry in {path}")
        return len(entries)


def package_desktop(
    dst: Path,
    binary: Path,
    pck: Path,
    licenses: tuple[Path, ...],
    guide: bytes,
    unix_perms: bool,
) -> tuple[int, str]:
    bin_arc = f"BoatWave/{binary.name}"
    pck_arc = f"BoatWave/{pck.name}"
    guide_arc = "BoatWave/PANDUAN.txt"
    expected = {
        bin_arc: binary.stat().st_size,
        pck_arc: pck.stat().st_size,
        guide_arc: len(guide),
        **{f"BoatWave/licenses/{lic.name}": lic.stat().st_size for lic in licenses},
    }
    if len(expected) != 3 + len(licenses):
        raise RuntimeError(f"Duplicate archive entry name in desktop package: {dst}")

    def write(zf: zipfile.ZipFile) -> None:
        add_file(zf, binary, bin_arc, 0o755 if unix_perms else None)
        add_file(zf, pck, pck_arc, 0o644 if unix_perms else None)
        add_bytes(zf, guide_arc, guide, 0o644 if unix_perms else None)
        for lic in licenses:
            add_file(zf, lic, f"BoatWave/licenses/{lic.name}", 0o644 if unix_perms else None)

    def verify(tmp: Path) -> tuple[int, str]:
        count = check_zip(tmp, expected_sizes=expected, exec_names={bin_arc} if unix_perms else None)
        return count, sha256_file(tmp)

    result = write_zip_atomic(dst, write, verify)
    if result is None:
        raise RuntimeError(f"Verification did not run for {dst}")
    return result


class RollbackError(RuntimeError):
    """Raised when publishing fails and one or more destinations could not be restored."""


def commit_staged(staged_pairs: list[tuple[Path, Path]], backup_dir: Path) -> None:
    for staged, dst in staged_pairs:
        require_file(staged)
        if not _is_link(dst) and dst.is_dir():
            raise RuntimeError(f"Destination path is a directory: {dst}")

    backup_dir.mkdir(parents=True, exist_ok=True)
    applied: list[tuple[Path, Path | None]] = []
    try:
        for idx, (staged, dst) in enumerate(staged_pairs):
            backup: Path | None = None
            moved_existing = False
            if os.path.lexists(dst):
                backup = backup_dir / f"{idx}-{dst.name}"
                if not _is_link(dst):
                    try:
                        # Hard link keeps dst in place if replacement fails, without copying large archives.
                        os.link(dst, backup)
                    except OSError:
                        os.replace(dst, backup)
                        moved_existing = True
                else:
                    os.replace(dst, backup)
                    moved_existing = True
            if moved_existing:
                applied.append((dst, backup))
            os.replace(staged, dst)
            if not moved_existing:
                applied.append((dst, backup))
    except BaseException as exc:
        rollback_errors: list[str] = []
        for dst, backup in reversed(applied):
            try:
                if backup is not None:
                    os.replace(backup, dst)
                else:
                    dst.unlink(missing_ok=True)
            except OSError as rb_exc:
                rollback_errors.append(f"{dst.name}: {rb_exc}")
        if rollback_errors:
            raise RollbackError(
                f"Failed to publish packages ({exc}); rollback errors "
                f"(backups in {backup_dir}): {'; '.join(rollback_errors)}"
            ) from exc
        raise


def main(
    root: Path | None = None,
    builds_dir: Path | None = None,
    out_dir: Path | None = None,
) -> int:
    base_root = ROOT if root is None else Path(root)
    builds = (BUILDS if root is None else base_root / "builds") if builds_dir is None else Path(builds_dir)
    packages_dir = (
        (OUT_DIR if root is None and builds_dir is None else builds / "packages")
        if out_dir is None
        else Path(out_dir)
    )
    license_inputs = LICENSES if root is None else tuple(base_root / rel for rel in LICENSE_PATHS)

    ver = read_version(base_root / "game/export_presets.cfg")
    win_exe = require_file(builds / "windows/BoatWave.exe")
    win_pck = require_file(builds / "windows/BoatWave.pck")
    lin_bin = require_file(builds / "linux/BoatWave.x86_64")
    lin_pck = require_file(builds / "linux/BoatWave.pck")
    mac_src = require_file(builds / "macos/BoatWave.zip")
    and_src = require_file(builds / "android/BoatWave.apk")
    licenses = tuple(require_file(p) for p in license_inputs)
    ios_items = collect_ios_files(builds / "ios")

    check_zip(mac_src, require_substring=".app/")
    check_zip(and_src, required_names={"AndroidManifest.xml"})

    outputs = [
        packages_dir / f"BoatWave-{ver}-windows-x86_64.zip",
        packages_dir / f"BoatWave-{ver}-linux-x86_64.zip",
        packages_dir / f"BoatWave-{ver}-macos-unsigned.zip",
        packages_dir / f"BoatWave-{ver}-android-debug.apk",
        packages_dir / f"BoatWave-{ver}-ios-source-xcode.zip",
    ]
    sums_path = packages_dir / "SHA256SUMS.txt"

    created_packages_dir = not packages_dir.exists()
    packages_dir.mkdir(parents=True, exist_ok=True)
    stage_dir = Path(tempfile.mkdtemp(prefix=".package-stage-", dir=packages_dir))
    published = False
    keep_stage = False
    results: list[tuple[Path, int, str]] = []
    try:
        staged_outputs = [stage_dir / out.name for out in outputs]

        count, digest = package_desktop(
            staged_outputs[0], win_exe, win_pck, licenses, guide_bytes("Windows", ver), unix_perms=False
        )
        results.append((outputs[0], count, digest))

        count, digest = package_desktop(
            staged_outputs[1], lin_bin, lin_pck, licenses, guide_bytes("Linux", ver), unix_perms=True
        )
        results.append((outputs[1], count, digest))

        mac_hash = copy_unchanged(mac_src, staged_outputs[2])
        mac_count = check_zip(staged_outputs[2], require_substring=".app/")
        results.append((outputs[2], mac_count, mac_hash))

        and_hash = copy_unchanged(and_src, staged_outputs[3])
        and_count = check_zip(staged_outputs[3], required_names={"AndroidManifest.xml"})
        results.append((outputs[3], and_count, and_hash))

        ios_expected = {arcname: src.stat().st_size for src, arcname in ios_items}
        if len(ios_expected) != len(ios_items):
            raise RuntimeError(f"Duplicate archive entry name in iOS package: {outputs[4]}")

        def write_ios(zf: zipfile.ZipFile) -> None:
            for src, arcname in ios_items:
                add_file(zf, src, arcname)

        def verify_ios(tmp: Path) -> tuple[int, str]:
            return check_zip(tmp, expected_sizes=ios_expected), sha256_file(tmp)

        ios_result = write_zip_atomic(staged_outputs[4], write_ios, verify_ios)
        if ios_result is None:
            raise RuntimeError(f"Verification did not run for {outputs[4]}")
        ios_count, ios_digest = ios_result
        results.append((outputs[4], ios_count, ios_digest))

        staged_sums = stage_dir / sums_path.name
        sums_bytes = ("\n".join(f"{digest}  {out.name}" for out, _, digest in results) + "\n").encode("utf-8")

        def write_and_verify_sums(tmp: Path) -> None:
            tmp.write_bytes(sums_bytes)
            parsed = [line.split("  ", 1) for line in tmp.read_text(encoding="utf-8").splitlines()]
            if len(parsed) != len(results) or any(
                len(parts) != 2 or parts[0] != digest or parts[1] != out.name
                for parts, (out, _, digest) in zip(parsed, results)
            ):
                raise RuntimeError(f"Invalid checksum manifest: {sums_path}")

        atomic_write(staged_sums, write_and_verify_sums)

        staged_pairs = [*zip(staged_outputs, outputs), (staged_sums, sums_path)]
        try:
            commit_staged(staged_pairs, stage_dir / "backup")
        except RollbackError:
            keep_stage = True
            raise
        published = True
    finally:
        if not keep_stage:
            shutil.rmtree(stage_dir, ignore_errors=True)
            if not published and created_packages_dir:
                try:
                    packages_dir.rmdir()
                except OSError:
                    pass

    for out, count, digest in results:
        size = out.stat().st_size
        print(f"OK {out.name} ({size:,} bytes, {count} entries) {digest[:12]}")
    print(f"OK {sums_path.name} ({len(results)} checksums)")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        raise SystemExit(1)
