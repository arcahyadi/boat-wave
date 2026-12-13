"""Unit tests for tools/package_builds.py using isolated synthetic fixtures."""

from __future__ import annotations

import contextlib
import hashlib
import io
import os
import plistlib
import shutil
import stat
import subprocess
import sys
import tempfile
import time
import unittest
import warnings
import zipfile
from pathlib import Path
from unittest import mock

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import package_builds as pb


def _write_file(path: Path, data: bytes) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    return path


def _write_zip(
    path: Path,
    entries: dict[str, bytes],
    compression: int = zipfile.ZIP_DEFLATED,
) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(path, "w", compression=compression) as zf:
        for name, data in entries.items():
            zf.writestr(name, data)
    return path


def _plist_bytes(data: dict[str, object]) -> bytes:
    return plistlib.dumps(data, fmt=plistlib.FMT_XML)


def _ios_app_plist() -> bytes:
    return _plist_bytes({
        "CFBundleIdentifier": "$(PRODUCT_BUNDLE_IDENTIFIER)",
        "CFBundleExecutable": "$(EXECUTABLE_NAME)",
        "CFBundleName": "$(PRODUCT_NAME)",
        "CFBundlePackageType": "APPL",
        "LSRequiresIPhoneOS": True,
    })


def _privacy_plist() -> bytes:
    return _plist_bytes({
        "NSPrivacyTracking": False,
        "NSPrivacyAccessedAPITypes": [],
    })


def _xcfw_plist(slices: list[dict[str, object]]) -> bytes:
    return _plist_bytes({
        "CFBundlePackageType": "XFWK",
        "XCFrameworkFormatVersion": "1.0",
        "AvailableLibraries": slices,
    })


def _write_macos_zip(path: Path, salt: str = "v1") -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("BoatWave.app/Contents/Info.plist", f"<plist>BoatWave-{salt}</plist>".encode("utf-8"))
        zf.writestr("BoatWave.app/Contents/Resources/BoatWave.pck", f"GDPC-macos-pck-{salt}".encode("utf-8"))
        bin_info = zipfile.ZipInfo("BoatWave.app/Contents/MacOS/BoatWave", date_time=(2026, 12, 13, 0, 0, 0))
        bin_info.compress_type = zipfile.ZIP_DEFLATED
        bin_info.create_system = 3
        bin_info.external_attr = (stat.S_IFREG | 0o755) << 16
        zf.writestr(bin_info, f"macho-binary-data-{salt}".encode("utf-8"))
    return path


def _snapshot_dir(path: Path) -> dict[str, bytes]:
    snap: dict[str, bytes] = {}
    for entry in sorted(path.iterdir()):
        if entry.is_dir():
            raise AssertionError(f"Unexpected leftover directory in {path}: {entry.name}")
        snap[entry.name] = entry.read_bytes()
    return snap


def _build_synthetic_workspace(root: Path, version: str = "0.2.3", salt: str = "v1") -> list[str]:
    _write_file(
        root / "game/export_presets.cfg",
        (
            "[preset.2.options]\n"
            f'application/short_version="{version}"\n'
            "\n"
            "[preset.4.options]\n"
            f'application/short_version="{version}"\n'
            "application/export_project_only=true\n"
        ).encode("utf-8"),
    )
    for idx, rel in enumerate(pb.LICENSE_PATHS):
        _write_file(root / rel, f"license-{idx}-{rel}-{salt}\n".encode("utf-8"))

    _write_file(root / "builds/windows/BoatWave.exe", f"MZ-synthetic-win-exe-{salt}".encode("utf-8"))
    _write_file(root / "builds/windows/BoatWave.pck", f"GDPC-synthetic-win-pck-{salt}".encode("utf-8"))
    _write_file(root / "builds/linux/BoatWave.x86_64", f"\x7fELF-synthetic-linux-bin-{salt}".encode("utf-8"))
    _write_file(root / "builds/linux/BoatWave.pck", f"GDPC-synthetic-linux-pck-{salt}".encode("utf-8"))
    _write_macos_zip(root / "builds/macos/BoatWave.zip", salt=salt)
    _write_zip(
        root / "builds/android/BoatWave.apk",
        {
            "AndroidManifest.xml": f"<manifest package='com.arcahyadi.boatwave' v='{salt}'/>".encode("utf-8"),
            "classes.dex": f"dex-synthetic-payload-{salt}".encode("utf-8"),
        },
    )

    ios_dir = root / "builds/ios"
    ios_files: dict[str, bytes] = {
        "BoatWave.pck": f"GDPC-ios-pck-{salt}".encode("utf-8"),
        "PrivacyInfo.xcprivacy": _privacy_plist(),
        "BoatWave/BoatWave-Info.plist": _ios_app_plist(),
        "BoatWave/BoatWave.entitlements": _plist_bytes({}),
        "BoatWave/Launch Screen.storyboard": b"<document/>",
        "BoatWave/en.lproj/InfoPlist.strings": b"/* localized */\n",
        "BoatWave/dummy.cpp": b"// dummy\n",
        "BoatWave/dummy.h": b"// dummy\n",
        "BoatWave/dummy.swift": b"// dummy\n",
        "BoatWave/dylibs/empty": b"Dummy file to make dylibs folder exported",
        "BoatWave/Images.xcassets/AppIcon.appiconset/Contents.json": b'{"images":[]}',
        "BoatWave.xcodeproj/project.pbxproj": f"// !$*UTF8*$!\n/* {salt} */\n".encode("utf-8"),
        "BoatWave.xcodeproj/project.xcworkspace/contents.xcworkspacedata": b"<Workspace/>",
        "BoatWave.xcodeproj/xcshareddata/xcschemes/BoatWave.xcscheme": b"<Scheme/>",
        "BoatWave.xcframework/Info.plist": _xcfw_plist([
            {"LibraryIdentifier": "ios-arm64", "LibraryPath": "libgodot.a", "SupportedPlatform": "ios"},
            {
                "LibraryIdentifier": "ios-arm64_x86_64-simulator",
                "LibraryPath": "libgodot.a",
                "SupportedPlatform": "ios",
                "SupportedPlatformVariant": "simulator",
            },
        ]),
        "BoatWave.xcframework/ios-arm64/libgodot.a": f"ar-godot-arm64-{salt}".encode("utf-8"),
        "BoatWave.xcframework/ios-arm64_x86_64-simulator/libgodot.a": f"ar-godot-sim-{salt}".encode("utf-8"),
        "AccessKit.xcframework/Info.plist": _xcfw_plist([
            {"LibraryIdentifier": "ios-arm64", "LibraryPath": "libaccesskit.a", "SupportedPlatform": "ios"},
            {
                "LibraryIdentifier": "ios-arm64-simulator",
                "LibraryPath": "libaccesskit.a",
                "SupportedPlatform": "ios",
                "SupportedPlatformVariant": "simulator",
            },
        ]),
        "AccessKit.xcframework/ios-arm64/libaccesskit.a": f"ar-accesskit-arm64-{salt}".encode("utf-8"),
        "AccessKit.xcframework/ios-arm64-simulator/libaccesskit.a": f"ar-accesskit-sim-{salt}".encode("utf-8"),
        # Mirror Godot 4.8 MoltenVK Info.plist, which lists non-iOS slices absent from Windows iOS exports.
        "MoltenVK.xcframework/Info.plist": _xcfw_plist([
            {"LibraryIdentifier": "ios-arm64", "LibraryPath": "libMoltenVK.a", "SupportedPlatform": "ios"},
            {
                "LibraryIdentifier": "ios-arm64_x86_64-simulator",
                "LibraryPath": "libMoltenVK.a",
                "SupportedPlatform": "ios",
                "SupportedPlatformVariant": "simulator",
            },
            {"LibraryIdentifier": "macos-arm64_x86_64", "LibraryPath": "libMoltenVK.a", "SupportedPlatform": "macos"},
            {"LibraryIdentifier": "tvos-arm64_arm64e", "LibraryPath": "libMoltenVK.a", "SupportedPlatform": "tvos"},
            {"LibraryIdentifier": "xros-arm64", "LibraryPath": "libMoltenVK.a", "SupportedPlatform": "xros"},
        ]),
        "MoltenVK.xcframework/ios-arm64/libMoltenVK.a": f"ar-moltenvk-arm64-{salt}".encode("utf-8"),
        "MoltenVK.xcframework/ios-arm64_x86_64-simulator/libMoltenVK.a": f"ar-moltenvk-sim-{salt}".encode("utf-8"),
        # Mirror Godot 4.8 Windows export where visionOS camera frameworks ship Info.plist + empty stubs only.
        "libgodot_camera.visionos.debug.xcframework/Info.plist": _xcfw_plist([
            {"LibraryIdentifier": "xros-arm64", "LibraryPath": "libgodot_camera.a", "SupportedPlatform": "xros"},
            {
                "LibraryIdentifier": "xros-arm64-simulator",
                "LibraryPath": "libgodot_camera.a",
                "SupportedPlatform": "xros",
                "SupportedPlatformVariant": "simulator",
            },
        ]),
        "libgodot_camera.visionos.debug.xcframework/xros-arm64/empty": b"Dummy file to make dylibs folder exported",
        "libgodot_camera.visionos.debug.xcframework/xros-arm64-simulator/empty": b"Dummy file to make dylibs folder exported",
        "libgodot_camera.visionos.release.xcframework/Info.plist": _xcfw_plist([
            {"LibraryIdentifier": "xros-arm64", "LibraryPath": "libgodot_camera.a", "SupportedPlatform": "xros"},
            {
                "LibraryIdentifier": "xros-arm64-simulator",
                "LibraryPath": "libgodot_camera.a",
                "SupportedPlatform": "xros",
                "SupportedPlatformVariant": "simulator",
            },
        ]),
        "libgodot_camera.visionos.release.xcframework/xros-arm64/empty": b"Dummy file to make dylibs folder exported",
        "libgodot_camera.visionos.release.xcframework/xros-arm64-simulator/empty": b"Dummy file to make dylibs folder exported",
    }
    for rel, data in ios_files.items():
        _write_file(ios_dir / rel, data)

    # Stray root entries and sensitive/cache files that must never enter the iOS package.
    excluded_ios = [
        "BoatWave.zip",
        "stray.txt",
        "export_credentials.cfg",
        "extra_dir/notes.txt",
        "BoatWave/.DS_Store",
        "BoatWave/.env",
        "BoatWave/.godot/export_credentials.cfg",
        "BoatWave/export_credentials.cfg",
        "BoatWave/Thumbs.db",
        "BoatWave/desktop.ini",
        "BoatWave/cert.P12",
        "BoatWave/AuthKey.p8",
        "BoatWave/dev.mobileprovision",
        "BoatWave/release.keystore",
        "BoatWave/debug.log",
        "BoatWave/prod.env",
        "BoatWave/BoatWave.ipa",
        "BoatWave/DerivedData/cache.o",
        "BoatWave/Build/temp.o",
        "BoatWave/BoatWave.app.dSYM/Contents/Info.plist",
        "BoatWave/__pycache__/helper.pyc",
        "BoatWave/tmp/junk.bin",
        "BoatWave.xcodeproj/xcuserdata/dev.xcuserdatad/UserInterfaceState.xcuserstate",
        "BoatWave.xcodeproj/project.xcworkspace/xcuserdata/me.xcuserdatad/state.xcuserstate",
    ]
    for rel in excluded_ios:
        _write_file(ios_dir / rel, f"excluded:{rel}".encode("utf-8"))

    return list(ios_files)


def _run_main(root: Path) -> tuple[int, str]:
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        code = pb.main(root=root)
    return code, buf.getvalue()


class PackageBuildsTests(unittest.TestCase):
    def test_full_packaging_contents_permissions_and_checksums(self) -> None:
        version = "0.2.3"
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            _build_synthetic_workspace(root, version=version)

            code, out = _run_main(root)
            self.assertEqual(code, 0)
            self.assertIn("OK SHA256SUMS.txt (5 checksums)", out)

            pkg_dir = root / "builds/packages"
            expected_outputs = [
                f"BoatWave-{version}-windows-x86_64.zip",
                f"BoatWave-{version}-linux-x86_64.zip",
                f"BoatWave-{version}-macos-unsigned.zip",
                f"BoatWave-{version}-android-debug.apk",
                f"BoatWave-{version}-ios-source-xcode.zip",
            ]
            self.assertEqual(
                sorted(p.name for p in pkg_dir.iterdir()),
                sorted([*expected_outputs, "SHA256SUMS.txt"]),
            )

            expected_licenses = {f"BoatWave/licenses/{Path(rel).name}" for rel in pb.LICENSE_PATHS}

            with zipfile.ZipFile(pkg_dir / expected_outputs[0], "r") as zf:
                self.assertIsNone(zf.testzip())
                self.assertEqual(
                    set(zf.namelist()),
                    {"BoatWave/BoatWave.exe", "BoatWave/BoatWave.pck", "BoatWave/PANDUAN.txt", *expected_licenses},
                )
                self.assertEqual(
                    zf.read("BoatWave/BoatWave.exe"),
                    (root / "builds/windows/BoatWave.exe").read_bytes(),
                )
                self.assertEqual(
                    zf.read("BoatWave/BoatWave.pck"),
                    (root / "builds/windows/BoatWave.pck").read_bytes(),
                )
                win_guide = zf.read("BoatWave/PANDUAN.txt")
                self.assertIn(b"\r\n", win_guide)
                self.assertIn(f"Boat Wave {version} (Windows)".encode("utf-8"), win_guide)
                self.assertIn(b"BoatWave.exe", win_guide)

            with zipfile.ZipFile(pkg_dir / expected_outputs[1], "r") as zf:
                self.assertIsNone(zf.testzip())
                self.assertEqual(
                    set(zf.namelist()),
                    {"BoatWave/BoatWave.x86_64", "BoatWave/BoatWave.pck", "BoatWave/PANDUAN.txt", *expected_licenses},
                )
                lin_guide = zf.read("BoatWave/PANDUAN.txt")
                self.assertNotIn(b"\r", lin_guide)
                self.assertIn(f"Boat Wave {version} (Linux)".encode("utf-8"), lin_guide)
                self.assertIn(b"chmod +x BoatWave.x86_64", lin_guide)
                for info in zf.infolist():
                    self.assertEqual(info.create_system, 3, info.filename)
                    unix_mode = info.external_attr >> 16
                    self.assertTrue(stat.S_ISREG(unix_mode), info.filename)
                    want_perm = 0o755 if info.filename == "BoatWave/BoatWave.x86_64" else 0o644
                    self.assertEqual(stat.S_IMODE(unix_mode), want_perm, info.filename)

            self.assertEqual(
                (pkg_dir / expected_outputs[2]).read_bytes(),
                (root / "builds/macos/BoatWave.zip").read_bytes(),
            )
            self.assertEqual(
                (pkg_dir / expected_outputs[3]).read_bytes(),
                (root / "builds/android/BoatWave.apk").read_bytes(),
            )

            raw_sums = (pkg_dir / "SHA256SUMS.txt").read_bytes()
            self.assertNotIn(b"\r", raw_sums)
            self.assertTrue(raw_sums.endswith(b"\n"))
            lines = raw_sums.decode("utf-8").splitlines()
            self.assertEqual(len(lines), 5)
            for line, filename in zip(lines, expected_outputs):
                digest, recorded = line.split("  ", 1)
                self.assertEqual(recorded, filename)
                self.assertEqual(len(digest), 64)
                actual = hashlib.sha256((pkg_dir / filename).read_bytes()).hexdigest()
                self.assertEqual(digest, actual)

    def test_ios_inclusion_and_exclusions(self) -> None:
        version = "0.2.3"
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            expected_ios = _build_synthetic_workspace(root, version=version)

            code, _ = _run_main(root)
            self.assertEqual(code, 0)

            ios_zip = root / f"builds/packages/BoatWave-{version}-ios-source-xcode.zip"
            with zipfile.ZipFile(ios_zip, "r") as zf:
                self.assertIsNone(zf.testzip())
                names = zf.namelist()
                self.assertEqual(set(names), {f"BoatWave-ios-xcode/{rel}" for rel in expected_ios})
                for name in names:
                    self.assertNotIn("\\", name)
                    rel = name.removeprefix("BoatWave-ios-xcode/")
                    self.assertEqual(zf.read(name), (root / "builds/ios" / rel).read_bytes())

            self.assertFalse(pb.is_ios_allowed(Path("/etc/passwd")))
            self.assertFalse(pb.is_ios_allowed(root.resolve() / "BoatWave/Info.plist"))
            self.assertFalse(pb.is_ios_allowed(Path("../BoatWave/Info.plist")))

    def test_ios_optional_visionos_absent_still_passes(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            expected_ios = _build_synthetic_workspace(root)
            ios_dir = root / "builds/ios"
            for name in pb.IOS_OPTIONAL_DIRS:
                shutil.rmtree(ios_dir / name)

            items = pb.collect_ios_files(ios_dir)
            want = {
                f"BoatWave-ios-xcode/{rel}"
                for rel in expected_ios
                if not any(rel.startswith(f"{name}/") for name in pb.IOS_OPTIONAL_DIRS)
            }
            self.assertEqual({arc for _, arc in items}, want)

    def test_ios_validation_failures(self) -> None:
        cases = (
            ("missing_privacy", lambda ios: (ios / "PrivacyInfo.xcprivacy").unlink()),
            ("invalid_privacy_plist", lambda ios: (ios / "PrivacyInfo.xcprivacy").write_bytes(b"not-a-plist")),
            ("missing_app_info_plist", lambda ios: (ios / "BoatWave/BoatWave-Info.plist").unlink()),
            ("corrupt_app_info_plist", lambda ios: (ios / "BoatWave/BoatWave-Info.plist").write_bytes(b"<broken")),
            (
                "incomplete_app_info_plist",
                lambda ios: (ios / "BoatWave/BoatWave-Info.plist").write_bytes(_plist_bytes({"CFBundlePackageType": "APPL"})),
            ),
            ("missing_entitlements", lambda ios: (ios / "BoatWave/BoatWave.entitlements").unlink()),
            ("missing_storyboard", lambda ios: (ios / "BoatWave/Launch Screen.storyboard").unlink()),
            ("missing_infoplist_strings", lambda ios: (ios / "BoatWave/en.lproj/InfoPlist.strings").unlink()),
            ("missing_dummy_swift", lambda ios: (ios / "BoatWave/dummy.swift").unlink()),
            ("missing_appicon_json", lambda ios: (ios / "BoatWave/Images.xcassets/AppIcon.appiconset/Contents.json").unlink()),
            (
                "stub_app_dir_only_empty",
                lambda ios: (
                    shutil.rmtree(ios / "BoatWave"),
                    _write_file(ios / "BoatWave/dylibs/empty", b"stub"),
                ),
            ),
            ("empty_pbxproj", lambda ios: (ios / "BoatWave.xcodeproj/project.pbxproj").write_bytes(b"")),
            ("missing_pbxproj", lambda ios: (ios / "BoatWave.xcodeproj/project.pbxproj").unlink()),
            ("missing_xcworkspace", lambda ios: (ios / "BoatWave.xcodeproj/project.xcworkspace/contents.xcworkspacedata").unlink()),
            ("missing_xcscheme", lambda ios: (ios / "BoatWave.xcodeproj/xcshareddata/xcschemes/BoatWave.xcscheme").unlink()),
            ("missing_godot_arm64_lib", lambda ios: (ios / "BoatWave.xcframework/ios-arm64/libgodot.a").unlink()),
            ("empty_moltenvk_lib", lambda ios: (ios / "MoltenVK.xcframework/ios-arm64/libMoltenVK.a").write_bytes(b"")),
            (
                "stub_accesskit_xcfw_no_libs",
                lambda ios: (
                    shutil.rmtree(ios / "AccessKit.xcframework/ios-arm64"),
                    shutil.rmtree(ios / "AccessKit.xcframework/ios-arm64-simulator"),
                    _write_file(ios / "AccessKit.xcframework/ios-arm64/empty", b"stub"),
                ),
            ),
            (
                "xcfw_simulator_only_no_device_slice",
                lambda ios: (ios / "AccessKit.xcframework/Info.plist").write_bytes(
                    _xcfw_plist([
                        {
                            "LibraryIdentifier": "ios-arm64-simulator",
                            "LibraryPath": "libaccesskit.a",
                            "SupportedPlatform": "ios",
                            "SupportedPlatformVariant": "simulator",
                        },
                    ])
                ),
            ),
            (
                "xcfw_non_static_library_path",
                lambda ios: (
                    _write_file(ios / "AccessKit.xcframework/ios-arm64/empty", b"stub"),
                    (ios / "AccessKit.xcframework/Info.plist").write_bytes(
                        _xcfw_plist([
                            {"LibraryIdentifier": "ios-arm64", "LibraryPath": "empty", "SupportedPlatform": "ios"},
                        ])
                    ),
                ),
            ),
            (
                "xcfw_traversal_library_path",
                lambda ios: (ios / "AccessKit.xcframework/Info.plist").write_bytes(
                    _xcfw_plist([
                        {"LibraryIdentifier": "../BoatWave.xcframework/ios-arm64", "LibraryPath": "libgodot.a", "SupportedPlatform": "ios"},
                    ])
                ),
            ),
            (
                "optional_visionos_dir_missing_plist",
                lambda ios: (ios / "libgodot_camera.visionos.debug.xcframework/Info.plist").unlink(),
            ),
            (
                "only_skipped_in_required_dir",
                lambda ios: (
                    shutil.rmtree(ios / "MoltenVK.xcframework"),
                    _write_file(ios / "MoltenVK.xcframework/.DS_Store", b"junk"),
                    _write_file(ios / "MoltenVK.xcframework/tmp/debug.log", b"log"),
                ),
            ),
        )
        for label, mutate in cases:
            with self.subTest(label):
                with tempfile.TemporaryDirectory() as td:
                    root = Path(td)
                    _build_synthetic_workspace(root)
                    mutate(root / "builds/ios")
                    with self.assertRaises(RuntimeError):
                        _run_main(root)
                    self.assertFalse((root / "builds/packages").exists())

    def test_ios_symlinks_excluded_and_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            expected_ios = _build_synthetic_workspace(root)
            ios_dir = root / "builds/ios"
            outside_file = _write_file(root / "outside.txt", b"secret")
            outside_dir = root / "outside_dir"
            _write_file(outside_dir / "nested.txt", b"secret-dir")
            try:
                os.symlink(outside_file, ios_dir / "BoatWave/link.txt")
                os.symlink(outside_dir, ios_dir / "BoatWave/link_dir", target_is_directory=True)
            except (OSError, NotImplementedError) as exc:
                self.skipTest(f"Symlinks unavailable on this host: {exc}")

            items = pb.collect_ios_files(ios_dir)
            self.assertEqual(
                {arc for _, arc in items},
                {f"BoatWave-ios-xcode/{rel}" for rel in expected_ios},
            )

            (ios_dir / "PrivacyInfo.xcprivacy").unlink()
            os.symlink(outside_file, ios_dir / "PrivacyInfo.xcprivacy")
            with self.assertRaises(RuntimeError):
                pb.collect_ios_files(ios_dir)

            (ios_dir / "PrivacyInfo.xcprivacy").unlink()
            _write_file(ios_dir / "PrivacyInfo.xcprivacy", _privacy_plist())
            (ios_dir / "BoatWave.xcframework/ios-arm64/libgodot.a").unlink()
            os.symlink(outside_file, ios_dir / "BoatWave.xcframework/ios-arm64/libgodot.a")
            with self.assertRaises(RuntimeError):
                pb.collect_ios_files(ios_dir)

    def test_linux_permission_check_failures_and_desktop_guards(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            cases = (
                ("mode_0644", 3, (stat.S_IFREG | 0o644) << 16, b"elf"),
                ("dos_create_system", 0, (stat.S_IFREG | 0o755) << 16, b"elf"),
                ("missing_ifreg", 3, 0o755 << 16, b"elf"),
                ("symlink_ifmt", 3, (stat.S_IFLNK | 0o755) << 16, b"elf"),
                ("empty_exec", 3, (stat.S_IFREG | 0o755) << 16, b""),
            )
            for label, create_sys, ext_attr, data in cases:
                with self.subTest(label):
                    archive = root / f"{label}.zip"
                    with zipfile.ZipFile(archive, "w", compression=zipfile.ZIP_DEFLATED) as zf:
                        info = zipfile.ZipInfo("BoatWave/BoatWave.x86_64", date_time=(2026, 12, 13, 0, 0, 0))
                        info.compress_type = zipfile.ZIP_DEFLATED
                        info.create_system = create_sys
                        info.external_attr = ext_attr
                        zf.writestr(info, data)
                    with self.assertRaises(RuntimeError):
                        pb.check_zip(archive, exec_names={"BoatWave/BoatWave.x86_64"})

            bin_path = _write_file(root / "BoatWave.x86_64", b"\x7fELF")
            pck_path = _write_file(root / "BoatWave.pck", b"GDPC")
            lic_a = _write_file(root / "a/LICENSE.txt", b"a")
            lic_b = _write_file(root / "b/LICENSE.txt", b"b")
            dst = root / "dup.zip"
            with self.assertRaises(RuntimeError):
                pb.package_desktop(dst, bin_path, pck_path, (lic_a, lic_b), pb.guide_bytes("Linux", "0.1.0"), True)
            self.assertFalse(dst.exists())
            self.assertFalse(dst.with_name(f"{dst.name}.tmp").exists())

            with self.assertRaises(ValueError):
                pb.guide_bytes("macOS", "0.1.0")

    def test_archive_and_input_failures(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            _build_synthetic_workspace(root)
            (root / "builds/windows/BoatWave.exe").unlink()
            with self.assertRaises(RuntimeError):
                _run_main(root)
            self.assertFalse((root / "builds/packages").exists())

        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            _build_synthetic_workspace(root)
            (root / "builds/linux/BoatWave.pck").write_bytes(b"")
            with self.assertRaises(RuntimeError):
                _run_main(root)
            self.assertFalse((root / "builds/packages").exists())

        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            _build_synthetic_workspace(root)
            payload = b"BoatWave-Plist-CRC-Target-Payload"
            mac_zip = _write_zip(
                root / "builds/macos/BoatWave.zip",
                {"BoatWave.app/Contents/Info.plist": payload},
                compression=zipfile.ZIP_STORED,
            )
            raw = bytearray(mac_zip.read_bytes())
            idx = raw.index(payload)
            raw[idx] ^= 0xFF
            mac_zip.write_bytes(bytes(raw))
            with self.assertRaisesRegex(RuntimeError, "CRC check failed"):
                _run_main(root)
            self.assertFalse((root / "builds/packages").exists())

        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            empty_zip = _write_zip(root / "empty.zip", {})
            with self.assertRaisesRegex(RuntimeError, "Empty archive"):
                pb.check_zip(empty_zip)

            dir_only_app = _write_zip(root / "dir_only.zip", {"BoatWave.app/": b""})
            with self.assertRaises(RuntimeError):
                pb.check_zip(dir_only_app, require_substring=".app/")

            no_manifest = _write_zip(root / "no_manifest.apk", {"classes.dex": b"dex"})
            with self.assertRaises(RuntimeError):
                pb.check_zip(no_manifest, required_names={"AndroidManifest.xml"})

            empty_manifest = _write_zip(root / "empty_manifest.apk", {"AndroidManifest.xml": b""})
            with self.assertRaises(RuntimeError):
                pb.check_zip(empty_manifest, required_names={"AndroidManifest.xml"})

            dup_apk = root / "dup.apk"
            with warnings.catch_warnings():
                warnings.simplefilter("ignore", UserWarning)
                with zipfile.ZipFile(dup_apk, "w", compression=zipfile.ZIP_DEFLATED) as zf:
                    zf.writestr("AndroidManifest.xml", b"first")
                    zf.writestr("AndroidManifest.xml", b"second")
            with self.assertRaisesRegex(RuntimeError, "Duplicate entries"):
                pb.check_zip(dup_apk, required_names={"AndroidManifest.xml"})

            sample = _write_zip(root / "sample.zip", {"a.txt": b"1234", "b.txt": b"56"})
            with self.assertRaisesRegex(RuntimeError, "Unexpected entries"):
                pb.check_zip(sample, expected_sizes={"a.txt": 4})
            with self.assertRaisesRegex(RuntimeError, "Size mismatch"):
                pb.check_zip(sample, expected_sizes={"a.txt": 99, "b.txt": 2})

    def test_version_validation_failures(self) -> None:
        cases = (
            ("missing", '[preset.0.options]\napplication/product_name="Boat Wave"\n'),
            (
                "conflicting",
                'application/short_version="0.1.0"\napplication/short_version="0.2.0"\n',
            ),
            ("empty", 'application/short_version=""\n'),
            ("path_traversal", 'application/short_version="../0.1.0"\n'),
            ("whitespace", 'application/short_version="0.1.0 beta"\n'),
        )
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            for label, text in cases:
                with self.subTest(label):
                    cfg = _write_file(root / f"{label}.cfg", text.encode("utf-8"))
                    with self.assertRaises(RuntimeError):
                        pb.read_version(cfg)

    def test_atomic_write_and_copy_checksum_failure_preserve_destination(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            dst = _write_file(root / "existing.zip", b"previous-good")

            def failing_writer(tmp: Path) -> None:
                tmp.write_bytes(b"corrupt-partial")
                raise RuntimeError("boom")

            with self.assertRaisesRegex(RuntimeError, "boom"):
                pb.atomic_write(dst, failing_writer)
            self.assertEqual(dst.read_bytes(), b"previous-good")
            self.assertFalse(dst.with_name(f"{dst.name}.tmp").exists())

            src = _write_file(root / "src.apk", b"valid-apk-bytes")
            with mock.patch.object(pb, "sha256_file", side_effect=["a" * 64, "b" * 64]):
                with self.assertRaisesRegex(RuntimeError, "Copied hash mismatch"):
                    pb.copy_unchanged(src, dst)
            self.assertEqual(dst.read_bytes(), b"previous-good")
            self.assertFalse(dst.with_name(f"{dst.name}.tmp").exists())

    def test_mid_batch_validation_failure_preserves_previous_outputs_and_unrelated_files(self) -> None:
        version = "0.2.3"
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            _build_synthetic_workspace(root, version=version, salt="v1")
            self.assertEqual(_run_main(root)[0], 0)

            pkg_dir = root / "builds/packages"
            _write_file(pkg_dir / "keep-notes.txt", b"do-not-delete")
            _write_file(pkg_dir / "BoatWave-0.1.0-windows-x86_64.zip", b"older-release")
            v1_snapshot = _snapshot_dir(pkg_dir)

            _build_synthetic_workspace(root, version=version, salt="v2")

            real_copy = pb.copy_unchanged

            def fail_android_copy(src: Path, dst: Path) -> str:
                if dst.name.endswith("-android-debug.apk"):
                    raise RuntimeError("simulated android copy failure")
                return real_copy(src, dst)

            with self.subTest("android_copy_failure"):
                with mock.patch.object(pb, "copy_unchanged", side_effect=fail_android_copy):
                    with self.assertRaisesRegex(RuntimeError, "simulated android copy failure"):
                        _run_main(root)
                self.assertEqual(_snapshot_dir(pkg_dir), v1_snapshot)

            real_check = pb.check_zip

            def fail_ios_staged_check(path: Path, *args: object, **kwargs: object) -> int:
                if path.name.startswith(f"BoatWave-{version}-ios-source-xcode.zip"):
                    raise RuntimeError("simulated ios crc failure")
                return real_check(path, *args, **kwargs)

            with self.subTest("ios_verify_failure"):
                with mock.patch.object(pb, "check_zip", side_effect=fail_ios_staged_check):
                    with self.assertRaisesRegex(RuntimeError, "simulated ios crc failure"):
                        _run_main(root)
                self.assertEqual(_snapshot_dir(pkg_dir), v1_snapshot)

            real_atomic = pb.atomic_write

            def fail_sums_write(dst: Path, writer: object) -> object:
                if dst.name == "SHA256SUMS.txt":
                    raise RuntimeError("simulated sums failure")
                return real_atomic(dst, writer)

            with self.subTest("checksum_manifest_failure"):
                with mock.patch.object(pb, "atomic_write", side_effect=fail_sums_write):
                    with self.assertRaisesRegex(RuntimeError, "simulated sums failure"):
                        _run_main(root)
                self.assertEqual(_snapshot_dir(pkg_dir), v1_snapshot)

            # A clean retry publishes v2 and still preserves unrelated files.
            self.assertEqual(_run_main(root)[0], 0)
            v2_snapshot = _snapshot_dir(pkg_dir)
            self.assertEqual(v2_snapshot["keep-notes.txt"], b"do-not-delete")
            self.assertEqual(v2_snapshot["BoatWave-0.1.0-windows-x86_64.zip"], b"older-release")
            self.assertNotEqual(v2_snapshot["SHA256SUMS.txt"], v1_snapshot["SHA256SUMS.txt"])
            self.assertEqual(
                v2_snapshot[f"BoatWave-{version}-macos-unsigned.zip"],
                (root / "builds/macos/BoatWave.zip").read_bytes(),
            )
            self.assertEqual(
                v2_snapshot[f"BoatWave-{version}-android-debug.apk"],
                (root / "builds/android/BoatWave.apk").read_bytes(),
            )

    def test_replacement_error_rolls_back_and_preserves_unrelated_files(self) -> None:
        version = "0.2.3"
        real_replace = pb.os.replace

        with self.subTest("rollback_existing_hardlink_path"):
            with tempfile.TemporaryDirectory() as td:
                root = Path(td)
                _build_synthetic_workspace(root, version=version, salt="v1")
                self.assertEqual(_run_main(root)[0], 0)
                pkg_dir = root / "builds/packages"
                _write_file(pkg_dir / "keep-notes.txt", b"unrelated-user-file")
                v1_snapshot = _snapshot_dir(pkg_dir)

                _build_synthetic_workspace(root, version=version, salt="v2")
                target_dst = pkg_dir / f"BoatWave-{version}-android-debug.apk"
                forward: list[str] = []
                restored: list[str] = []

                def fail_android_replace(src: object, dst: object) -> None:
                    src_p, dst_p = Path(src), Path(dst)
                    if dst_p == target_dst:
                        raise PermissionError("locked android apk")
                    real_replace(src, dst)
                    if dst_p.parent == pkg_dir:
                        if src_p.parent.name.startswith(".package-stage-"):
                            forward.append(dst_p.name)
                        elif src_p.parent.name == "backup":
                            restored.append(dst_p.name)

                with mock.patch.object(pb.os, "replace", side_effect=fail_android_replace):
                    with self.assertRaisesRegex(PermissionError, "locked android apk"):
                        _run_main(root)

                self.assertEqual(len(forward), 3)
                self.assertEqual(restored, list(reversed(forward)))
                self.assertEqual(_snapshot_dir(pkg_dir), v1_snapshot)

        with self.subTest("rollback_existing_rename_fallback_on_sums"):
            with tempfile.TemporaryDirectory() as td:
                root = Path(td)
                _build_synthetic_workspace(root, version=version, salt="v1")
                self.assertEqual(_run_main(root)[0], 0)
                pkg_dir = root / "builds/packages"
                _write_file(pkg_dir / "keep-notes.txt", b"unrelated-user-file")
                v1_snapshot = _snapshot_dir(pkg_dir)

                _build_synthetic_workspace(root, version=version, salt="v2")
                sums_dst = pkg_dir / "SHA256SUMS.txt"
                failed_once = False

                def fail_sums_once(src: object, dst: object) -> None:
                    nonlocal failed_once
                    src_p, dst_p = Path(src), Path(dst)
                    if not failed_once and dst_p == sums_dst and src_p.parent.name.startswith(".package-stage-"):
                        failed_once = True
                        raise PermissionError("locked sums manifest")
                    real_replace(src, dst)

                with mock.patch.object(pb.os, "link", side_effect=OSError("hardlinks unsupported")), mock.patch.object(
                    pb.os, "replace", side_effect=fail_sums_once
                ):
                    with self.assertRaisesRegex(PermissionError, "locked sums manifest"):
                        _run_main(root)

                self.assertTrue(failed_once)
                self.assertEqual(_snapshot_dir(pkg_dir), v1_snapshot)

        with self.subTest("rollback_fresh_publish_keeps_unrelated_file"):
            with tempfile.TemporaryDirectory() as td:
                root = Path(td)
                _build_synthetic_workspace(root, version=version, salt="v1")
                pkg_dir = root / "builds/packages"
                _write_file(pkg_dir / "keep-notes.txt", b"unrelated-user-file")
                target_dst = pkg_dir / f"BoatWave-{version}-macos-unsigned.zip"

                def fail_mac_replace(src: object, dst: object) -> None:
                    if Path(dst) == target_dst:
                        raise PermissionError("locked mac zip")
                    real_replace(src, dst)

                with mock.patch.object(pb.os, "replace", side_effect=fail_mac_replace):
                    with self.assertRaisesRegex(PermissionError, "locked mac zip"):
                        _run_main(root)

                self.assertEqual(_snapshot_dir(pkg_dir), {"keep-notes.txt": b"unrelated-user-file"})

        with self.subTest("rollback_nonexistent_packages_dir_cleans_up"):
            with tempfile.TemporaryDirectory() as td:
                root = Path(td)
                _build_synthetic_workspace(root, version=version, salt="v1")
                pkg_dir = root / "builds/packages"
                target_dst = pkg_dir / f"BoatWave-{version}-linux-x86_64.zip"

                def fail_linux_replace(src: object, dst: object) -> None:
                    if Path(dst) == target_dst:
                        raise PermissionError("locked linux zip")
                    real_replace(src, dst)

                with mock.patch.object(pb.os, "replace", side_effect=fail_linux_replace):
                    with self.assertRaisesRegex(PermissionError, "locked linux zip"):
                        _run_main(root)

                self.assertFalse(pkg_dir.exists())

    def test_export_ps1_root_paths_and_freshness(self) -> None:
        ps = shutil.which("powershell")
        if ps is None:
            self.skipTest("Windows PowerShell unavailable on this host")

        export_script = TOOLS_DIR / "export.ps1"
        fake_godot_body = r"""
$gamePath = $args[2]
$target = $args[4]
$outPath = $args[5]
$outDir = Split-Path -Parent $outPath
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
[System.IO.File]::WriteAllText((Join-Path $outDir 'invoked.txt'), "$((Get-Location).Path)|$gamePath|$outPath")
$mode = $env:FAKE_GODOT_MODE
if ($mode -eq 'missing_pck' -or $mode -eq 'stale_pck') {
    [System.IO.File]::WriteAllText($outPath, 'fresh-binary')
} elseif ($mode -eq 'empty_pck') {
    [System.IO.File]::WriteAllText($outPath, 'fresh-binary')
    [System.IO.File]::WriteAllBytes((Join-Path $outDir 'BoatWave.pck'), [byte[]]@())
} elseif ($mode -eq 'ios_ok') {
    $pbx = Join-Path $outDir 'BoatWave.xcodeproj\project.pbxproj'
    $app = Join-Path $outDir 'BoatWave\BoatWave-Info.plist'
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $pbx) | Out-Null
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $app) | Out-Null
    [System.IO.File]::WriteAllText($pbx, 'DEVELOPMENT_TEAM = $(BOAT_WAVE_TEAM_ID);')
    [System.IO.File]::WriteAllText((Join-Path $outDir 'BoatWave.pck'), 'ios-pck')
    [System.IO.File]::WriteAllText($app, '<plist/>')
    [System.IO.File]::WriteAllText((Join-Path $outDir 'PrivacyInfo.xcprivacy'), '<plist/>')
} elseif ($mode -eq 'ios_stale_pbx') {
    $app = Join-Path $outDir 'BoatWave\BoatWave-Info.plist'
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $app) | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $outDir 'BoatWave.pck'), 'ios-pck')
    [System.IO.File]::WriteAllText($app, '<plist/>')
    [System.IO.File]::WriteAllText((Join-Path $outDir 'PrivacyInfo.xcprivacy'), '<plist/>')
} elseif ($mode -eq 'nonzero_exit') {
    [System.IO.File]::WriteAllText($outPath, 'fresh-binary')
    [System.IO.File]::WriteAllText((Join-Path $outDir 'BoatWave.pck'), 'fresh-pck')
    $global:LASTEXITCODE = 1
    exit 1
} else {
    [System.IO.File]::WriteAllText($outPath, 'fresh-binary')
    if ($target -eq 'Windows' -or $target -eq 'Linux') {
        [System.IO.File]::WriteAllText((Join-Path $outDir 'BoatWave.pck'), 'fresh-pck')
    }
}
Write-Output '[ DONE ] export'
$global:LASTEXITCODE = 0
exit 0
""".lstrip()

        with tempfile.TemporaryDirectory() as td:
            base = Path(td)
            synth_root = base / "repo"
            outside_cwd = base / "outside"
            outside_cwd.mkdir(parents=True)
            _write_file(synth_root / "game/project.godot", b'config_version=5\n')
            _write_file(synth_root / ".tools/fake_godot.ps1", fake_godot_body.encode("utf-8"))

            def run_export(target: str, mode: str = "ok") -> subprocess.CompletedProcess[str]:
                env = {**os.environ, "FAKE_GODOT_MODE": mode}
                return subprocess.run(
                    [
                        ps,
                        "-NoProfile",
                        "-NonInteractive",
                        "-ExecutionPolicy",
                        "Bypass",
                        "-File",
                        str(export_script),
                        "-Root",
                        str(synth_root),
                        "-Godot",
                        r".\.tools\fake_godot.ps1",
                        "-Target",
                        target,
                    ],
                    cwd=outside_cwd,
                    env=env,
                    text=True,
                    capture_output=True,
                    timeout=60,
                    check=False,
                )

            with self.subTest("windows_fresh_and_root_relative_godot_from_outside_cwd"):
                res = run_export("Windows", "ok")
                self.assertEqual(res.returncode, 0, res.stdout + res.stderr)
                self.assertIn("OK Windows", res.stdout)
                self.assertIn("BoatWave.exe=", res.stdout)
                self.assertIn("BoatWave.pck=", res.stdout)
                cwd_seen, game_seen, out_seen = (
                    synth_root / "builds/windows/invoked.txt"
                ).read_text(encoding="utf-8").strip().split("|")
                self.assertEqual(Path(cwd_seen).resolve(), synth_root.resolve())
                self.assertEqual(Path(game_seen).resolve(), (synth_root / "game").resolve())
                self.assertEqual(Path(out_seen).resolve(), (synth_root / "builds/windows/BoatWave.exe").resolve())

            with self.subTest("windows_missing_pck_fails"):
                (synth_root / "builds/windows/BoatWave.pck").unlink()
                res = run_export("Windows", "missing_pck")
                combined = res.stdout + res.stderr
                self.assertNotEqual(res.returncode, 0, combined)
                self.assertIn("Failed Windows", combined)
                self.assertIn("missing:", combined)
                self.assertIn("BoatWave.pck", combined)

            with self.subTest("windows_stale_pck_fails"):
                stale_pck = _write_file(synth_root / "builds/windows/BoatWave.pck", b"old-pck")
                old = time.time() - 120
                os.utime(stale_pck, (old, old))
                res = run_export("Windows", "stale_pck")
                combined = res.stdout + res.stderr
                self.assertNotEqual(res.returncode, 0, combined)
                self.assertIn("Failed Windows", combined)
                self.assertIn("stale:", combined)
                self.assertIn("BoatWave.pck", combined)

            with self.subTest("linux_empty_pck_fails"):
                res = run_export("Linux", "empty_pck")
                combined = res.stdout + res.stderr
                self.assertNotEqual(res.returncode, 0, combined)
                self.assertIn("Failed Linux", combined)
                self.assertIn("empty:", combined)
                self.assertIn("BoatWave.pck", combined)

            with self.subTest("linux_fresh_ok"):
                res = run_export("Linux", "ok")
                self.assertEqual(res.returncode, 0, res.stdout + res.stderr)
                self.assertIn("OK Linux", res.stdout)
                self.assertIn("BoatWave.x86_64=", res.stdout)
                self.assertIn("BoatWave.pck=", res.stdout)

            with self.subTest("ios_fresh_quotes_team_id"):
                res = run_export("iOS", "ios_ok")
                self.assertEqual(res.returncode, 0, res.stdout + res.stderr)
                pbx = synth_root / "builds/ios/BoatWave.xcodeproj/project.pbxproj"
                self.assertIn(' = "$(BOAT_WAVE_TEAM_ID)";', pbx.read_text(encoding="utf-8"))

            with self.subTest("ios_stale_pbxproj_fails_without_rewriting"):
                pbx = _write_file(
                    synth_root / "builds/ios/BoatWave.xcodeproj/project.pbxproj",
                    b"DEVELOPMENT_TEAM = $(BOAT_WAVE_TEAM_ID);",
                )
                old = time.time() - 120
                os.utime(pbx, (old, old))
                res = run_export("iOS", "ios_stale_pbx")
                combined = res.stdout + res.stderr
                self.assertNotEqual(res.returncode, 0, combined)
                self.assertIn("stale:", combined)
                self.assertIn("project.pbxproj", combined)
                self.assertEqual(pbx.read_text(encoding="utf-8"), "DEVELOPMENT_TEAM = $(BOAT_WAVE_TEAM_ID);")

            with self.subTest("nonzero_exit_fails_even_with_fresh_outputs"):
                res = run_export("Windows", "nonzero_exit")
                combined = res.stdout + res.stderr
                self.assertNotEqual(res.returncode, 0, combined)
                self.assertIn("Failed Windows (1)", combined)


if __name__ == "__main__":
    unittest.main()
