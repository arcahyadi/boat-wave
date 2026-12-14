"""Build and verify reproducible offline CJK static weight-500 font subsets."""
from __future__ import annotations

import argparse
from dataclasses import dataclass
import hashlib
import io
import json
import os
from pathlib import Path
import re
import sys
import tempfile
from typing import Iterable
import unicodedata
import urllib.parse
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_FONTTOOLS_DIR = ROOT / ".tools/qa/i18n11/python"
DEFAULT_FONTSRC_DIR = ROOT / ".tools/qa/i18n11/fontsrc"
DEFAULT_I18N_DIR = ROOT / "game/i18n"
DEFAULT_OUT_DIR = ROOT / "game/art/fonts"

GOOGLE_FONTS_COMMIT = "97b86ff6f36da243cc5de16185f9e82eebec2970"
RAW_BASE_URL = f"https://raw.githubusercontent.com/google/fonts/{GOOGLE_FONTS_COMMIT}/ofl"
TARGET_WEIGHT = 500
OFL_URL = "https://scripts.sil.org/OFL"
OFL_MARKER = "SIL OPEN FONT LICENSE Version 1.1"
DEFAULT_COPYRIGHT = (
    "Copyright 2014-2021 Adobe (http://www.adobe.com/), "
    "with Reserved Font Name 'Source'"
)
COPYRIGHT_MARKER_RE = re.compile(r"(?:\bcopyright\b|\(c\)|\u00a9)", re.IGNORECASE)

# PUSHW[0] 511; SCANCTRL; PUSHB[0] 4; SCANTYPE (dropout control for unhinted TTFs).
PREP_NONHINTING_BYTECODE = b"\xb8\x01\xff\x85\xb0\x04\x8d"
GASP_ALL_SMOOTH_AND_GRIDFIT = 0x000F

VARIATION_TABLES = ("fvar", "gvar", "avar", "cvar", "HVAR", "VVAR", "MVAR")
PRIMARY_NAME_IDS = (1, 3, 4, 6, 16, 18, 21, 25)
REPLACE_NAME_IDS = (1, 2, 3, 4, 6, 16, 17, 18, 21, 22, 25)
RESERVED_NAME_FRAGMENTS = ("source", "noto")

ASCII_PRINTABLE = "".join(chr(cp) for cp in range(0x20, 0x7F))
CORE_CJK_PUNCTUATION = (
    "\u3000\u3001\u3002"
    "\u3008\u3009\u300a\u300b\u300c\u300d\u300e\u300f\u3010\u3011"
    "\uff01\uff08\uff09\uff0c\uff0e\uff1a\uff1b\uff1f\uff5e"
    "\u2014\u2026\u00b7\u00b0"
)
EXTRA_PUNCTUATION_AND_SYMBOLS = (
    "\u00a0\u00a5\u00a9\u00ae\u00b1\u00d7\u00f7"
    "\u2013\u2015\u2018\u2019\u201c\u201d\u2022\u2032\u2033\u20a9"
    "\u2103\u2122\u2190\u2191\u2192\u2193\u2212"
    "\u3005\u3014\u3015\u301c\u301d\u301e\u30fb\u30fc"
    "\uff03\uff05\uff06\uff0a\uff0b\uff0d\uff0f\uff1c\uff1d\uff1e\uff20"
    "\uff3b\uff3d\uff3f\uff5b\uff5c\uff5d\uffe5\uffe6"
)
EXTRA_NATIVE_NAMES = (
    "English",
    "Bahasa Indonesia",
    "Espa\u00f1ol",
    "Fran\u00e7ais",
    "Deutsch",
    "Portugu\u00eas",
    "Italiano",
    "Nederlands",
    "Polski",
    "T\u00fcrk\u00e7e",
    "Ti\u1ebfng Vi\u1ec7t",
    "\u0420\u0443\u0441\u0441\u043a\u0438\u0439",
    "\u0423\u043a\u0440\u0430\u0457\u043d\u0441\u044c\u043a\u0430",
    "\u65e5\u672c\u8a9e",
    "\u7b80\u4f53\u4e2d\u6587",
    "\u7e41\u9ad4\u4e2d\u6587",
    "\ud55c\uad6d\uc5b4",
)


@dataclass(frozen=True)
class FontSpec:
    locale: str
    source_ttf_name: str
    source_ofl_name: str
    output_ttf_name: str
    output_ofl_name: str
    family_name: str
    postscript_name: str
    native_name: str
    upstream_dir: str
    upstream_ttf: str
    sha256: str
    extra_required_chars: str = ""

    @property
    def ttf_url(self) -> str:
        return f"{RAW_BASE_URL}/{self.upstream_dir}/{urllib.parse.quote(self.upstream_ttf)}"

    @property
    def ofl_url(self) -> str:
        return f"{RAW_BASE_URL}/{self.upstream_dir}/OFL.txt"


SPECS: tuple[FontSpec, ...] = (
    FontSpec(
        locale="ja",
        source_ttf_name="NotoSansJP.ttf",
        source_ofl_name="NotoSansJP-OFL.txt",
        output_ttf_name="boat-ja.ttf",
        output_ofl_name="boat-ja-OFL.txt",
        family_name="Boat Wave JP",
        postscript_name="BoatWaveJP-Regular",
        native_name="\u65e5\u672c\u8a9e",
        upstream_dir="notosansjp",
        upstream_ttf="NotoSansJP[wght].ttf",
        sha256="c2f3b4d463500a2ddcd3849cded1fceeb9fd6d1c32e6cbecd568453ba50fc68f",
        extra_required_chars="\u30fb\u30fc",
    ),
    FontSpec(
        locale="zh_CN",
        source_ttf_name="NotoSansSC.ttf",
        source_ofl_name="NotoSansSC-OFL.txt",
        output_ttf_name="boat-zh_CN.ttf",
        output_ofl_name="boat-zh_CN-OFL.txt",
        family_name="Boat Wave SC",
        postscript_name="BoatWaveSC-Regular",
        native_name="\u7b80\u4f53\u4e2d\u6587",
        upstream_dir="notosanssc",
        upstream_ttf="NotoSansSC[wght].ttf",
        sha256="a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da",
    ),
    FontSpec(
        locale="ko",
        source_ttf_name="NotoSansKR.ttf",
        source_ofl_name="NotoSansKR-OFL.txt",
        output_ttf_name="boat-ko.ttf",
        output_ofl_name="boat-ko-OFL.txt",
        family_name="Boat Wave KR",
        postscript_name="BoatWaveKR-Regular",
        native_name="\ud55c\uad6d\uc5b4",
        upstream_dir="notosanskr",
        upstream_ttf="NotoSansKR[wght].ttf",
        sha256="194018e6b2b293a7964f037b25c0249ce1418bc9ab3c971060a03aa57861e252",
    ),
)


def ensure_fonttools_path(fonttools_dir: Path = DEFAULT_FONTTOOLS_DIR) -> None:
    """Add coordinator-provisioned local fontTools directory to sys.path."""
    if fonttools_dir.is_dir():
        path_str = str(fonttools_dir)
        if path_str not in sys.path:
            sys.path.insert(0, path_str)


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        while chunk := handle.read(65536):
            digest.update(chunk)
    return digest.hexdigest()


def _assert_sha256(label: str, actual: str, expected: str) -> None:
    if actual != expected.lower():
        raise ValueError(
            f"SHA-256 mismatch for {label}: expected {expected.lower()}, got {actual}"
        )


def write_bytes_atomic(path: Path, data: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp_path: Path | None = None
    try:
        with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as tmp:
            tmp.write(data)
            tmp.flush()
            tmp_path = Path(tmp.name)
        os.replace(tmp_path, path)
    except Exception:
        if tmp_path is not None and tmp_path.exists():
            tmp_path.unlink(missing_ok=True)
        raise


def download_file(
    url: str,
    dest: Path,
    *,
    expected_sha256: str | None = None,
    required_text: str | None = None,
    timeout: int = 60,
) -> None:
    request = urllib.request.Request(
        url,
        headers={"User-Agent": "BoatWave-FontSubset/1.0"},
    )
    with urllib.request.urlopen(request, timeout=timeout) as response:
        data = response.read()
    if expected_sha256 is not None:
        _assert_sha256(url, hashlib.sha256(data).hexdigest(), expected_sha256)
    if required_text is not None:
        decoded = data.decode("utf-8")
        if required_text not in decoded:
            raise ValueError(f"Downloaded {url} is missing expected notice text")
    write_bytes_atomic(dest, data)


def ensure_sources(
    specs: Iterable[FontSpec],
    fontsrc_dir: Path,
    *,
    download: bool = False,
) -> None:
    for spec in specs:
        ttf_path = fontsrc_dir / spec.source_ttf_name
        ofl_path = fontsrc_dir / spec.source_ofl_name
        if download:
            need_ttf = not ttf_path.is_file() or (
                bool(spec.sha256) and sha256_file(ttf_path) != spec.sha256.lower()
            )
            if need_ttf:
                download_file(spec.ttf_url, ttf_path, expected_sha256=spec.sha256 or None)
            if not ofl_path.is_file():
                download_file(spec.ofl_url, ofl_path, required_text=OFL_MARKER)

        if not ttf_path.is_file():
            raise FileNotFoundError(
                f"Missing source TTF {ttf_path}. Run with --download or restore fontsrc."
            )
        if not ofl_path.is_file():
            raise FileNotFoundError(
                f"Missing source OFL notice {ofl_path}. Run with --download or restore fontsrc."
            )
        if spec.sha256:
            _assert_sha256(str(ttf_path), sha256_file(ttf_path), spec.sha256)


def is_ignored_control(cp: int) -> bool:
    return cp == 0xFEFF or unicodedata.category(chr(cp)) == "Cc"


def load_locale_texts(path: Path) -> dict[str, str]:
    if not path.is_file():
        raise FileNotFoundError(f"Missing locale catalog: {path}")
    data = json.loads(path.read_text(encoding="utf-8-sig"))
    if not isinstance(data, dict):
        raise ValueError(f"{path} must contain a flat JSON object")
    for key, value in data.items():
        if not isinstance(key, str) or not isinstance(value, str):
            raise ValueError(f"{path} must map string keys to string values (key={key!r})")
    return data


def extract_codepoints(texts: Iterable[str]) -> set[int]:
    return {
        ord(ch)
        for text in texts
        for ch in text
        if not is_ignored_control(ord(ch))
    }


HANGUL_RANGES = (
    (0x1100, 0x11FF),
    (0x3130, 0x318F),
    (0xA960, 0xA97F),
    (0xAC00, 0xD7AF),
    (0xD7B0, 0xD7FF),
)
KANA_RANGES = ((0x3040, 0x309F), (0x30A0, 0x30FA), (0x30FD, 0x30FF), (0x31F0, 0x31FF))
CJK_IDEOGRAPH_RANGES = (
    (0x3400, 0x4DBF),
    (0x4E00, 0x9FFF),
    (0xF900, 0xFAFF),
    (0x20000, 0x2CEAF),
)
FOREIGN_SCRIPT_RANGES = (
    (0x0100, 0x024F),
    (0x0400, 0x052F),
    (0x0590, 0x109F),
    (0x1780, 0x17FF),
    (0x1E00, 0x1EFF),
    (0xFB50, 0xFE2F),
)


def _in_ranges(cp: int, ranges: tuple[tuple[int, int], ...]) -> bool:
    return any(start <= cp <= end for start, end in ranges)


def is_cjk_script(cp: int) -> bool:
    return (
        _in_ranges(cp, HANGUL_RANGES)
        or _in_ranges(cp, KANA_RANGES)
        or _in_ranges(cp, CJK_IDEOGRAPH_RANGES)
    )


def is_foreign_script_for_locale(cp: int, locale: str) -> bool:
    """Return True for scripts outside this regional Noto Sans CJK font."""
    if locale != "ko" and _in_ranges(cp, HANGUL_RANGES):
        return True
    if locale != "ja" and _in_ranges(cp, KANA_RANGES):
        return True
    # Simplified-only '简' in "简体中文" may be absent from regional JP/KR builds.
    if locale != "zh_CN" and cp == 0x7B80:
        return True
    # Non-ASCII Latin diacritics, Cyrillic, and non-CJK writing systems use non-CJK fonts.
    if 0x00C0 <= cp <= 0x00FF and cp not in (0x00D7, 0x00F7):
        return True
    return _in_ranges(cp, FOREIGN_SCRIPT_RANGES)


def collect_requested_codepoints(spec: FontSpec, texts: dict[str, str]) -> set[int]:
    return extract_codepoints(
        [
            *texts.values(),
            ASCII_PRINTABLE,
            CORE_CJK_PUNCTUATION,
            spec.native_name,
            spec.extra_required_chars,
            EXTRA_PUNCTUATION_AND_SYMBOLS,
            *EXTRA_NATIVE_NAMES,
        ]
    )


def collect_required_codepoints(spec: FontSpec, texts: dict[str, str]) -> set[int]:
    base = extract_codepoints(
        [
            ASCII_PRINTABLE,
            CORE_CJK_PUNCTUATION,
            spec.native_name,
            spec.extra_required_chars,
        ]
    )
    locale_cps = {
        cp
        for cp in extract_codepoints(texts.values())
        if not is_foreign_script_for_locale(cp, spec.locale)
    }
    return base | locale_cps


def format_codepoints(codepoints: Iterable[int], limit: int = 16) -> str:
    ordered = sorted(codepoints)
    shown = [f"U+{cp:04X} ({chr(cp)!r})" for cp in ordered[:limit]]
    if len(ordered) > limit:
        shown.append(f"... (+{len(ordered) - limit} more)")
    return ", ".join(shown)


def subset_font(font, codepoints: set[int]):
    from fontTools import subset
    from fontTools.ttLib import TTFont

    options = subset.Options(
        hinting=True,
        notdef_glyph=True,
        notdef_outline=True,
        recalc_timestamp=False,
        recalc_bounds=True,
        recalc_average_width=True,
        prune_unicode_ranges=True,
        prune_codepage_ranges=True,
        name_IDs=list(range(256)),
        name_legacy=False,
        name_languages=[0x0409],
        ignore_missing_unicodes=True,
    )
    subsetter = subset.Subsetter(options)
    subsetter.populate(unicodes=sorted(codepoints))
    subsetter.subset(font)

    # Round-trip through memory so instancer sees freshly compiled subset tables.
    buf = io.BytesIO()
    font.recalcTimestamp = False
    font.save(buf)
    font.close()
    buf.seek(0)
    return TTFont(buf, recalcTimestamp=False, recalcBBoxes=True)


def instantiate_static_weight(font, weight: int = TARGET_WEIGHT):
    from fontTools.varLib import instancer

    if "fvar" in font:
        wght_axes = [axis for axis in font["fvar"].axes if axis.axisTag == "wght"]
        if not wght_axes:
            raise ValueError("Source variable font has no 'wght' axis")
        axis = wght_axes[0]
        if not (axis.minValue <= weight <= axis.maxValue):
            raise ValueError(
                f"Target weight {weight} outside wght range [{axis.minValue}, {axis.maxValue}]"
            )
        font = instancer.instantiateVariableFont(
            font,
            {"wght": float(weight)},
            inplace=True,
            static=True,
            downgradeCFF2="CFF2" in font,
        )

    if "OS/2" in font:
        os2 = font["OS/2"]
        os2.usWeightClass = weight
        # Single static regular style at weight 500: clear Italic/Bold, set Regular.
        os2.fsSelection = (os2.fsSelection & ~((1 << 0) | (1 << 5) | (1 << 6))) | (1 << 6)
        os2.recalcAvgCharWidth(font)
    if "head" in font:
        font["head"].macStyle = 0
    return font


def ensure_hint_tables(font) -> None:
    """Keep existing hinting tables and supply valid gasp/prep if missing on TTFs."""
    from fontTools.ttLib import newTable
    from fontTools.ttLib.tables import ttProgram

    if "glyf" not in font:
        return

    if "gasp" not in font or not getattr(font["gasp"], "gaspRange", None):
        gasp = newTable("gasp")
        gasp.version = 1
        gasp.gaspRange = {0xFFFF: GASP_ALL_SMOOTH_AND_GRIDFIT}
        font["gasp"] = gasp

    if not any(tag in font for tag in ("prep", "fpgm", "cvt ")):
        program = ttProgram.Program()
        program.fromBytecode(PREP_NONHINTING_BYTECODE)
        prep = newTable("prep")
        prep.program = program
        font["prep"] = prep
        if "maxp" in font and font["maxp"].tableVersion == 0x00010000:
            font["maxp"].maxStackElements = max(font["maxp"].maxStackElements, 1)
            font["maxp"].maxSizeOfInstructions = max(
                font["maxp"].maxSizeOfInstructions,
                len(PREP_NONHINTING_BYTECODE),
            )


def update_font_names(font, spec: FontSpec, weight: int = TARGET_WEIGHT) -> None:
    """Rename internal family records for OFL compliance while preserving license metadata."""
    from fontTools.ttLib import newTable

    name_table = font["name"] if "name" in font else newTable("name")
    if "name" not in font:
        font["name"] = name_table

    raw_copyright = name_table.getDebugName(0)
    copyright_text = (
        raw_copyright if raw_copyright and raw_copyright.strip() else DEFAULT_COPYRIGHT
    )
    raw_version = name_table.getDebugName(5) or "Version 1.000"
    base_version = raw_version.split(";BoatWave-")[0]
    version_text = f"{base_version};BoatWave-w{weight}"
    existing_license = name_table.getDebugName(13) or ""
    if "SIL Open Font License" in existing_license:
        license_text = existing_license
    else:
        license_text = (
            "This Font Software is licensed under the SIL Open Font License, Version 1.1."
        )

    for name_id in REPLACE_NAME_IDS:
        name_table.removeNames(nameID=name_id)

    records = (
        (0, copyright_text),
        (1, spec.family_name),
        (2, "Regular"),
        (3, f"BoatWave:{spec.postscript_name}:w{weight}"),
        (4, f"{spec.family_name} Regular"),
        (5, version_text),
        (6, spec.postscript_name),
        (13, license_text),
        (14, OFL_URL),
    )
    for name_id, value in records:
        name_table.setName(value, name_id, 3, 1, 0x0409)

    name_table.names.sort(
        key=lambda rec: (rec.platformID, rec.platEncID, rec.langID, rec.nameID)
    )


def format_ofl_notice(
    spec: FontSpec,
    source_ofl_text: str,
    weight: int = TARGET_WEIGHT,
) -> str:
    normalized = source_ofl_text.replace("\r\n", "\n").replace("\r", "\n").strip()
    header = "\n".join(
        [
            f"Boat Wave Static Subset Font Notice: {spec.output_ttf_name}",
            f"Internal Family Name: {spec.family_name} (PostScript: {spec.postscript_name})",
            f"Static Weight: {weight} (Regular)",
            f"Derived From: {spec.upstream_ttf} (google/fonts commit {GOOGLE_FONTS_COMMIT})",
            f"Upstream Source SHA-256: {spec.sha256}",
            "Distribution License: SIL Open Font License, Version 1.1 (Modified Version; no Reserved Font Name used in primary font names).",
            "",
            "===========================================================",
            "",
        ]
    )
    return header + normalized + "\n"


def build_language_font(
    spec: FontSpec,
    *,
    fontsrc_dir: Path = DEFAULT_FONTSRC_DIR,
    i18n_dir: Path = DEFAULT_I18N_DIR,
    out_dir: Path = DEFAULT_OUT_DIR,
    weight: int = TARGET_WEIGHT,
) -> dict[str, int]:
    from fontTools.ttLib import TTFont

    texts = load_locale_texts(i18n_dir / f"{spec.locale}.json")
    requested_cps = collect_requested_codepoints(spec, texts)
    required_cps = collect_required_codepoints(spec, texts)

    source_ttf = fontsrc_dir / spec.source_ttf_name
    source_ofl = fontsrc_dir / spec.source_ofl_name
    font = TTFont(source_ttf, recalcTimestamp=False, recalcBBoxes=True)
    try:
        source_cmap = font.getBestCmap() or {}
        missing_in_source = required_cps - set(source_cmap.keys())
        if missing_in_source:
            raise ValueError(
                f"{source_ttf.name} is missing required {spec.locale} codepoints: "
                f"{format_codepoints(missing_in_source)}"
            )
        expected_retained = requested_cps & set(source_cmap.keys())

        font = subset_font(font, requested_cps)
        font = instantiate_static_weight(font, weight=weight)
        ensure_hint_tables(font)
        update_font_names(font, spec, weight=weight)

        out_buf = io.BytesIO()
        font.recalcTimestamp = False
        font.save(out_buf)
        raw_bytes = out_buf.getvalue()
        output_cmap = font.getBestCmap() or {}
        glyph_count = len(font.getGlyphOrder())
    finally:
        font.close()

    dropped = expected_retained - set(output_cmap.keys())
    if dropped:
        raise RuntimeError(
            f"Subsetting {spec.output_ttf_name} dropped supported codepoints: "
            f"{format_codepoints(dropped)}"
        )

    write_bytes_atomic(out_dir / spec.output_ttf_name, raw_bytes)
    notice_text = format_ofl_notice(spec, source_ofl.read_text(encoding="utf-8"), weight=weight)
    write_bytes_atomic(out_dir / spec.output_ofl_name, notice_text.encode("utf-8"))

    return {
        "glyphs": glyph_count,
        "codepoints": len(output_cmap),
        "bytes": len(raw_bytes),
    }


def has_valid_copyright_notice(text: str) -> bool:
    """Accept Copyright, (c), or © markers when meaningful notice text remains."""
    if not COPYRIGHT_MARKER_RE.search(text):
        return False
    remainder = COPYRIGHT_MARKER_RE.sub("", text)
    return any(ch.isalnum() for ch in remainder)


def _check_metadata_and_hints(font, spec: FontSpec, weight: int) -> list[str]:
    errors: list[str] = []
    present_var = [tag for tag in VARIATION_TABLES if tag in font]
    if present_var:
        errors.append(
            f"{spec.output_ttf_name}: expected static font, found variation tables {present_var}"
        )

    if "OS/2" not in font:
        errors.append(f"{spec.output_ttf_name}: missing OS/2 table")
    else:
        os2 = font["OS/2"]
        if os2.usWeightClass != weight:
            errors.append(
                f"{spec.output_ttf_name}: expected OS/2 usWeightClass={weight}, got {os2.usWeightClass}"
            )
        if not (os2.fsSelection & (1 << 6)) or (os2.fsSelection & ((1 << 0) | (1 << 5))):
            errors.append(
                f"{spec.output_ttf_name}: OS/2 fsSelection=0x{os2.fsSelection:04X} is not Regular"
            )

    if "head" not in font or font["head"].macStyle != 0:
        actual_style = font["head"].macStyle if "head" in font else None
        errors.append(f"{spec.output_ttf_name}: expected head.macStyle=0, got {actual_style}")

    if "name" not in font:
        errors.append(f"{spec.output_ttf_name}: missing name table")
    else:
        name_table = font["name"]
        expected_names = (
            (1, spec.family_name),
            (2, "Regular"),
            (4, f"{spec.family_name} Regular"),
            (6, spec.postscript_name),
        )
        for name_id, expected in expected_names:
            actual = name_table.getDebugName(name_id)
            if actual != expected:
                errors.append(
                    f"{spec.output_ttf_name}: nameID {name_id} expected {expected!r}, got {actual!r}"
                )
        for rec in name_table.names:
            if rec.nameID in PRIMARY_NAME_IDS:
                text = rec.toUnicode(errors="replace").lower()
                for forbidden in RESERVED_NAME_FRAGMENTS:
                    if forbidden in text:
                        errors.append(
                            f"{spec.output_ttf_name}: nameID {rec.nameID} still contains "
                            f"forbidden name {forbidden!r}: {text!r}"
                        )
        copyright_text = name_table.getDebugName(0) or ""
        if not has_valid_copyright_notice(copyright_text):
            errors.append(f"{spec.output_ttf_name}: missing copyright notice in nameID 0")
        license_text = name_table.getDebugName(13) or ""
        if "SIL Open Font License" not in license_text:
            errors.append(f"{spec.output_ttf_name}: missing SIL OFL notice in nameID 13")
        license_url = name_table.getDebugName(14) or ""
        if "scripts.sil.org/OFL" not in license_url:
            errors.append(f"{spec.output_ttf_name}: missing OFL URL in nameID 14")

    if "glyf" in font:
        if "gasp" not in font or not getattr(font["gasp"], "gaspRange", None):
            errors.append(f"{spec.output_ttf_name}: missing or empty gasp hint table")
        if not any(tag in font for tag in ("prep", "fpgm", "cvt ")):
            errors.append(f"{spec.output_ttf_name}: missing TrueType hint table (prep/fpgm/cvt)")
        elif "prep" in font and not font["prep"].program.getBytecode():
            errors.append(f"{spec.output_ttf_name}: empty prep hint program")

    return errors


def _check_glyph_coverage(font, spec: FontSpec, required_cps: set[int]) -> tuple[list[str], set[int]]:
    errors: list[str] = []
    cmap = font.getBestCmap() or {}
    glyph_order = set(font.getGlyphOrder())
    glyf = font["glyf"] if "glyf" in font else None

    missing: set[int] = set()
    invalid: set[int] = set()
    for cp in required_cps:
        glyph_name = cmap.get(cp)
        if not glyph_name or glyph_name == ".notdef" or glyph_name not in glyph_order:
            missing.add(cp)
            continue
        if glyf is not None and unicodedata.category(chr(cp)) not in ("Zs", "Cf", "Cc"):
            if glyf[glyph_name].numberOfContours == 0:
                invalid.add(cp)

    if missing:
        errors.append(
            f"{spec.output_ttf_name}: missing {len(missing)} required glyphs: "
            f"{format_codepoints(missing)}"
        )
    if invalid:
        errors.append(
            f"{spec.output_ttf_name}: {len(invalid)} empty non-space glyphs: "
            f"{format_codepoints(invalid)}"
        )
    return errors, set(cmap.keys())


def _check_ofl_notice(spec: FontSpec, out_dir: Path) -> list[str]:
    notice_path = out_dir / spec.output_ofl_name
    if not notice_path.is_file():
        return [f"Missing SIL OFL notice file: {notice_path}"]
    text = notice_path.read_text(encoding="utf-8")
    errors: list[str] = []
    for needle in (OFL_MARKER, "Copyright", spec.family_name, spec.output_ttf_name):
        if needle not in text:
            errors.append(f"{notice_path.name}: missing required text {needle!r}")
    return errors


def check_single_font(
    spec: FontSpec,
    *,
    i18n_dir: Path = DEFAULT_I18N_DIR,
    out_dir: Path = DEFAULT_OUT_DIR,
    weight: int = TARGET_WEIGHT,
) -> tuple[list[str], set[int], set[int]]:
    from fontTools.ttLib import TTFont

    errors: list[str] = []
    try:
        texts = load_locale_texts(i18n_dir / f"{spec.locale}.json")
    except (OSError, ValueError) as exc:
        return [str(exc)], set(), set()

    all_json_cps = extract_codepoints(texts.values())
    required_cps = collect_required_codepoints(spec, texts)
    errors.extend(_check_ofl_notice(spec, out_dir))

    font_path = out_dir / spec.output_ttf_name
    if not font_path.is_file():
        errors.append(f"Missing subset font: {font_path}")
        return errors, set(), all_json_cps

    with TTFont(font_path, recalcTimestamp=False) as font:
        errors.extend(_check_metadata_and_hints(font, spec, weight))
        cov_errors, cmap_cps = _check_glyph_coverage(font, spec, required_cps)
        errors.extend(cov_errors)
    return errors, cmap_cps, all_json_cps


def check_all_fonts(
    specs: Iterable[FontSpec] = SPECS,
    *,
    i18n_dir: Path = DEFAULT_I18N_DIR,
    out_dir: Path = DEFAULT_OUT_DIR,
    weight: int = TARGET_WEIGHT,
) -> list[str]:
    spec_list = tuple(specs)
    errors: list[str] = []
    union_cmap: set[int] = set()
    union_cjk_needed: set[int] = set()

    for spec in spec_list:
        spec_errors, cmap_cps, json_cps = check_single_font(
            spec,
            i18n_dir=i18n_dir,
            out_dir=out_dir,
            weight=weight,
        )
        errors.extend(spec_errors)
        union_cmap.update(cmap_cps)
        union_cjk_needed.update(cp for cp in json_cps if is_cjk_script(cp))
        union_cjk_needed.update(extract_codepoints([spec.native_name]))

    missing_union = union_cjk_needed - union_cmap
    if missing_union:
        errors.append(
            f"Combined CJK subset fonts are missing {len(missing_union)} CJK glyphs: "
            f"{format_codepoints(missing_union)}"
        )
    return errors


def build_all_fonts(
    specs: Iterable[FontSpec] = SPECS,
    *,
    fontsrc_dir: Path = DEFAULT_FONTSRC_DIR,
    i18n_dir: Path = DEFAULT_I18N_DIR,
    out_dir: Path = DEFAULT_OUT_DIR,
    download: bool = False,
    weight: int = TARGET_WEIGHT,
) -> list[str]:
    spec_list = tuple(specs)
    ensure_sources(spec_list, fontsrc_dir, download=download)
    for spec in spec_list:
        stats = build_language_font(
            spec,
            fontsrc_dir=fontsrc_dir,
            i18n_dir=i18n_dir,
            out_dir=out_dir,
            weight=weight,
        )
        print(
            f"Built {spec.output_ttf_name}: {stats['glyphs']} glyphs, "
            f"{stats['codepoints']} codepoints, {stats['bytes']} bytes"
        )
    return check_all_fonts(spec_list, i18n_dir=i18n_dir, out_dir=out_dir, weight=weight)


def main(argv: list[str] | None = None) -> int:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--check",
        action="store_true",
        help="Verify existing subset fonts and OFL notices using only local files.",
    )
    parser.add_argument(
        "--download",
        action="store_true",
        help="Download missing/mismatched source TTFs and OFL notices from pinned URLs.",
    )
    args = parser.parse_args(argv)
    if args.check and args.download:
        parser.error("--check uses only local files and cannot be combined with --download")

    ensure_fonttools_path()

    try:
        if args.check:
            errors = check_all_fonts()
        else:
            errors = build_all_fonts(download=args.download)
    except Exception as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1

    if errors:
        for error in errors:
            print(f"FAIL: {error}", file=sys.stderr)
        return 1

    mode = "Checked" if args.check else "Verified"
    print(f"OK: {mode} {len(SPECS)} CJK subset fonts at static weight {TARGET_WEIGHT}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
