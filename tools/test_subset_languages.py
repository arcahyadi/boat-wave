"""Unit tests for tools/subset_languages.py using offline synthetic variable TTFs."""
from __future__ import annotations

from dataclasses import replace
import io
import json
from pathlib import Path
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest import mock

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import subset_languages as sl

sl.ensure_fonttools_path()

from fontTools.fontBuilder import FontBuilder, addFvar
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont, newTable
from fontTools.ttLib.tables.TupleVariation import TupleVariation


SAMPLE_OFL = (
    "Copyright 2014-2021 Adobe (http://www.adobe.com/), "
    "with Reserved Font Name 'Source'\n\n"
    "SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007\n"
)


def _box_glyph():
    pen = TTGlyphPen(None)
    pen.moveTo((100, 0))
    pen.lineTo((100, 700))
    pen.lineTo((500, 700))
    pen.lineTo((500, 0))
    pen.closePath()
    return pen.glyph()


def _empty_glyph():
    return TTGlyphPen(None).glyph()


def _make_variable_ttf(
    path: Path,
    codepoints: set[int],
    copyright_text: str = sl.DEFAULT_COPYRIGHT,
) -> None:
    fb = FontBuilder(1000, isTTF=True)
    ordered_cps = sorted(codepoints)
    glyph_order = [".notdef"]
    cmap: dict[int, str] = {}
    glyphs = {".notdef": _box_glyph()}
    metrics = {".notdef": (600, 100)}

    for cp in ordered_cps:
        gname = f"u{cp:04X}"
        glyph_order.append(gname)
        cmap[cp] = gname
        if chr(cp).isspace():
            glyphs[gname] = _empty_glyph()
            metrics[gname] = (500, 0)
        else:
            glyphs[gname] = _box_glyph()
            metrics[gname] = (600, 100)

    fb.setupGlyphOrder(glyph_order)
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics(metrics)
    fb.setupHorizontalHeader(ascent=800, descent=-200)
    fb.setupNameTable(
        {
            "copyright": copyright_text,
            "familyName": "Noto Sans Source Test",
            "styleName": "Regular",
            "uniqueFontIdentifier": "NotoSourceTest",
            "fullName": "Noto Sans Source Test Regular",
            "version": "Version 2.004",
            "psName": "NotoSansSourceTest-Regular",
            "licenseDescription": "This Font Software is licensed under the SIL Open Font License, Version 1.1.",
            "licenseInfoURL": sl.OFL_URL,
            "typographicFamily": "Noto Sans Source Test",
            "typographicSubfamily": "Regular",
            "variationsPostScriptNamePrefix": "NotoSansSource",
        },
        windows=True,
        mac=True,
    )
    fb.setupOS2(sTypoAscender=800, usWinAscent=800, usWinDescent=200, usWeightClass=400)
    fb.setupPost()

    addFvar(fb.font, [("wght", 100, 400, 900, "Weight")], [])
    gvar = newTable("gvar")
    # 4 outline points + 4 phantom points; wght=500 -> normalized 0.2 -> +20 x/advance.
    deltas = [(0, 0), (0, 0), (100, 0), (100, 0), (0, 0), (100, 0), (0, 0), (0, 0)]
    gvar.variations = {}
    for gname in glyph_order:
        if glyphs[gname].numberOfContours > 0:
            gvar.variations[gname] = [TupleVariation({"wght": (0.0, 1.0, 1.0)}, list(deltas))]
        else:
            gvar.variations[gname] = []
    fb.font["gvar"] = gvar
    fb.font.recalcTimestamp = False
    path.parent.mkdir(parents=True, exist_ok=True)
    fb.save(path)


class SubsetLanguagesTests(unittest.TestCase):
    def _setup_fixture(self, tmp: Path, copyright_text: str = sl.DEFAULT_COPYRIGHT):
        fontsrc = tmp / "fontsrc"
        i18n = tmp / "i18n"
        out = tmp / "out"
        fontsrc.mkdir()
        i18n.mkdir()

        catalogs = {
            "ja": {
                "title": "\u8239\u3068\u6ce2\n30\u00b0",
                "lang_ja": "\u65e5\u672c\u8a9e",
                "lang_zh": "\u7b80\u4f53\u4e2d\u6587",
                "lang_ko": "\ud55c\uad6d\uc5b4",
                "lang_vi": "Ti\u1ebfng Vi\u1ec7t",
            },
            "zh_CN": {
                "title": "\u5de8\u6d6a\u8b66\u62a5\uff01",
                "lang_zh": "\u7b80\u4f53\u4e2d\u6587",
            },
            "ko": {
                "title": "\ud30c\ub3c4 \uacbd\ubcf4!",
                "lang_ko": "\ud55c\uad6d\uc5b4",
            },
        }
        for locale, payload in catalogs.items():
            (i18n / f"{locale}.json").write_text(
                json.dumps(payload, ensure_ascii=False, indent=2),
                encoding="utf-8",
            )

        # Simulate realistic regional Noto CJK fonts (each lacks other scripts' glyphs).
        base_cps = sl.extract_codepoints([sl.ASCII_PRINTABLE, sl.CORE_CJK_PUNCTUATION])
        per_locale_extra = {
            "ja": sl.extract_codepoints(["\u8239\u3068\u6ce2\u65e5\u672c\u8a9e\u30fb\u30fc\u4f53\u4e2d\u6587\u98a8"]),
            "zh_CN": sl.extract_codepoints(["\u5de8\u6d6a\u8b66\u62a5\u7b80\u4f53\u4e2d\u6587\u6d77"]),
            "ko": sl.extract_codepoints(["\ud30c\ub3c4\uacbd\ubcf4\ud55c\uad6d\uc5b4\ubc14\ub2e4"]),
        }

        specs = []
        for spec in sl.SPECS:
            ttf_path = fontsrc / spec.source_ttf_name
            _make_variable_ttf(
                ttf_path,
                base_cps | per_locale_extra[spec.locale],
                copyright_text=copyright_text,
            )
            (fontsrc / spec.source_ofl_name).write_text(SAMPLE_OFL, encoding="utf-8")
            specs.append(replace(spec, sha256=sl.sha256_file(ttf_path)))

        return tuple(specs), fontsrc, i18n, out

    def test_build_reproducible_static_weight_500_and_offline_check(self) -> None:
        with tempfile.TemporaryDirectory() as tmp_dir:
            tmp = Path(tmp_dir)
            specs, fontsrc, i18n, out = self._setup_fixture(tmp)

            errors = sl.build_all_fonts(specs, fontsrc_dir=fontsrc, i18n_dir=i18n, out_dir=out)
            self.assertEqual(errors, [])

            first_hashes = {
                spec.output_ttf_name: sl.sha256_file(out / spec.output_ttf_name)
                for spec in specs
            }

            # Rebuilding must be byte-for-byte reproducible.
            errors_second = sl.build_all_fonts(
                specs, fontsrc_dir=fontsrc, i18n_dir=i18n, out_dir=out
            )
            self.assertEqual(errors_second, [])
            second_hashes = {
                spec.output_ttf_name: sl.sha256_file(out / spec.output_ttf_name)
                for spec in specs
            }
            self.assertEqual(first_hashes, second_hashes)

            # Verify weight-500 instantiation shifted advance width (600 -> 620) and dropped unused glyph.
            with TTFont(out / "boat-ja.ttf") as ja_font:
                self.assertNotIn("fvar", ja_font)
                self.assertNotIn("gvar", ja_font)
                self.assertEqual(ja_font["OS/2"].usWeightClass, 500)
                self.assertIn("gasp", ja_font)
                self.assertIn("prep", ja_font)
                cmap = ja_font.getBestCmap()
                self.assertIn(ord("\u6ce2"), cmap)
                self.assertNotIn(ord("\u98a8"), cmap)  # unused kanji pruned
                self.assertEqual(ja_font["hmtx"][cmap[ord("\u6ce2")]][0], 620)

            # Remove fontsrc completely: --check must succeed using only local i18n + output fonts.
            for item in fontsrc.iterdir():
                item.unlink()
            fontsrc.rmdir()
            self.assertEqual(sl.check_all_fonts(specs, i18n_dir=i18n, out_dir=out), [])

    def test_check_detects_missing_new_glyph_in_i18n_json(self) -> None:
        with tempfile.TemporaryDirectory() as tmp_dir:
            tmp = Path(tmp_dir)
            specs, fontsrc, i18n, out = self._setup_fixture(tmp)
            self.assertEqual(
                sl.build_all_fonts(specs, fontsrc_dir=fontsrc, i18n_dir=i18n, out_dir=out),
                [],
            )

            ja_path = i18n / "ja.json"
            data = json.loads(ja_path.read_text(encoding="utf-8"))
            data["new_text"] = "\u98a8"  # '風' not present in built boat-ja.ttf
            ja_path.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")

            errors = sl.check_all_fonts(specs, i18n_dir=i18n, out_dir=out)
            self.assertTrue(any("U+98A8" in err for err in errors), errors)

    def test_check_detects_missing_hint_table_and_unrenamed_family(self) -> None:
        with tempfile.TemporaryDirectory() as tmp_dir:
            tmp = Path(tmp_dir)
            specs, fontsrc, i18n, out = self._setup_fixture(tmp)
            self.assertEqual(
                sl.build_all_fonts(specs, fontsrc_dir=fontsrc, i18n_dir=i18n, out_dir=out),
                [],
            )

            ja_font_path = out / "boat-ja.ttf"
            buf = io.BytesIO()
            with TTFont(ja_font_path, recalcTimestamp=False) as font:
                del font["gasp"]
                font["name"].setName("Source Han Boat", 1, 3, 1, 0x0409)
                font.save(buf)
            ja_font_path.write_bytes(buf.getvalue())

            errors = sl.check_all_fonts(specs, i18n_dir=i18n, out_dir=out)
            self.assertTrue(any("gasp" in err for err in errors), errors)
            self.assertTrue(any("forbidden name 'source'" in err for err in errors), errors)

    def test_source_sha256_mismatch_and_download_guard(self) -> None:
        with tempfile.TemporaryDirectory() as tmp_dir:
            tmp = Path(tmp_dir)
            specs, fontsrc, _, _ = self._setup_fixture(tmp)
            bad_spec = replace(specs[0], sha256="0" * 64)

            with self.assertRaises(ValueError):
                sl.ensure_sources([bad_spec], fontsrc, download=False)

            fake_response = mock.MagicMock()
            fake_response.__enter__.return_value.read.return_value = b"corrupted-font"
            dest = tmp / "downloaded.ttf"
            with mock.patch("urllib.request.urlopen", return_value=fake_response):
                with self.assertRaises(ValueError):
                    sl.download_file(bad_spec.ttf_url, dest, expected_sha256="1" * 64)
            self.assertFalse(dest.exists())

    def test_pinned_specs_and_cli_rejects_check_with_download(self) -> None:
        by_locale = {spec.locale: spec for spec in sl.SPECS}
        self.assertEqual(by_locale["ja"].source_ttf_name, "NotoSansJP.ttf")
        self.assertEqual(by_locale["ja"].source_ofl_name, "NotoSansJP-OFL.txt")
        self.assertEqual(by_locale["ja"].output_ttf_name, "boat-ja.ttf")
        self.assertEqual(by_locale["ja"].output_ofl_name, "boat-ja-OFL.txt")
        self.assertEqual(by_locale["zh_CN"].source_ttf_name, "NotoSansSC.ttf")
        self.assertEqual(by_locale["zh_CN"].source_ofl_name, "NotoSansSC-OFL.txt")
        self.assertEqual(by_locale["zh_CN"].output_ttf_name, "boat-zh_CN.ttf")
        self.assertEqual(by_locale["zh_CN"].output_ofl_name, "boat-zh_CN-OFL.txt")
        self.assertEqual(by_locale["ko"].source_ttf_name, "NotoSansKR.ttf")
        self.assertEqual(by_locale["ko"].source_ofl_name, "NotoSansKR-OFL.txt")
        self.assertEqual(by_locale["ko"].output_ttf_name, "boat-ko.ttf")
        self.assertEqual(by_locale["ko"].output_ofl_name, "boat-ko-OFL.txt")
        self.assertEqual(
            by_locale["ja"].sha256,
            "c2f3b4d463500a2ddcd3849cded1fceeb9fd6d1c32e6cbecd568453ba50fc68f",
        )
        self.assertEqual(
            by_locale["zh_CN"].sha256,
            "a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da",
        )
        self.assertEqual(
            by_locale["ko"].sha256,
            "194018e6b2b293a7964f037b25c0249ce1418bc9ab3c971060a03aa57861e252",
        )
        with self.assertRaises(SystemExit):
            sl.main(["--check", "--download"])

    def test_instantiate_static_weight_only_downgrades_cff2(self) -> None:
        from fontTools.varLib import instancer

        axis = SimpleNamespace(axisTag="wght", minValue=100.0, maxValue=900.0)
        fvar = SimpleNamespace(axes=[axis])

        ttf_like = {"fvar": fvar, "glyf": object()}
        cff2_like = {"fvar": fvar, "CFF2": object()}

        with mock.patch.object(
            instancer, "instantiateVariableFont", side_effect=lambda f, *a, **kw: f
        ) as mocked:
            sl.instantiate_static_weight(ttf_like, weight=500)
            self.assertFalse(mocked.call_args.kwargs["downgradeCFF2"])

            sl.instantiate_static_weight(cff2_like, weight=500)
            self.assertTrue(mocked.call_args.kwargs["downgradeCFF2"])

    def test_copyright_notice_markers_and_upstream_preservation(self) -> None:
        adobe_notice = (
            "(c) 2014-2021 Adobe (http://www.adobe.com/), "
            "with Reserved Font Name 'Source'."
        )
        for valid in (
            adobe_notice,
            sl.DEFAULT_COPYRIGHT,
            "(C) 2021 Example Foundry",
            "\u00a9 2014-2021 Adobe",
            "Copyright (c) 2021 Adobe",
        ):
            self.assertTrue(sl.has_valid_copyright_notice(valid), valid)
        for invalid in (
            "",
            "   ",
            "(c)",
            "(C)   .",
            "Copyright",
            "Copyright   ",
            "\u00a9",
            "Copyright (c) \u00a9",
            "2014-2021 Adobe",
            "c 2014-2021 Adobe",
            "uncopyrighted 2021 Adobe",
        ):
            self.assertFalse(sl.has_valid_copyright_notice(invalid), invalid)

        with tempfile.TemporaryDirectory() as tmp_dir:
            tmp = Path(tmp_dir)
            specs, fontsrc, i18n, out = self._setup_fixture(tmp, copyright_text=adobe_notice)
            self.assertEqual(
                sl.build_all_fonts(specs, fontsrc_dir=fontsrc, i18n_dir=i18n, out_dir=out),
                [],
            )
            self.assertEqual(sl.check_all_fonts(specs, i18n_dir=i18n, out_dir=out), [])

            for spec in specs:
                with TTFont(out / spec.output_ttf_name, recalcTimestamp=False) as built:
                    self.assertEqual(built["name"].getDebugName(0), adobe_notice)

            ja_spec = specs[0]
            ja_font_path = out / ja_spec.output_ttf_name

            def rewrite_name0(text: str) -> list[str]:
                buf = io.BytesIO()
                with TTFont(ja_font_path, recalcTimestamp=False) as font:
                    font["name"].removeNames(nameID=0)
                    font["name"].setName(text, 0, 3, 1, 0x0409)
                    font.save(buf)
                ja_font_path.write_bytes(buf.getvalue())
                errors, _, _ = sl.check_single_font(ja_spec, i18n_dir=i18n, out_dir=out)
                return errors

            self.assertEqual(rewrite_name0("\u00a9 2014-2021 Adobe"), [])
            for bad_notice in ("(c)", "Copyright   ", "2014-2021 Adobe"):
                errors = rewrite_name0(bad_notice)
                self.assertTrue(
                    any("missing copyright notice in nameID 0" in err for err in errors),
                    (bad_notice, errors),
                )


if __name__ == "__main__":
    unittest.main()
