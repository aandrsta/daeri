"""Build Daeri's Dongle fonts from the original OFL Dongle 2.000 files.

Run python scripts/normalize_dongle.py <upstream-font-directory> with
fonttools 4.69.1. Flutter keeps the public family alias from pubspec.yaml.
"""

import sys
from pathlib import Path

from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.ttLib.scaleUpem import scale_upem


def normalize(source, output):
    font = TTFont(source, recalcTimestamp=False)
    names = font["name"]
    if names.getDebugName(1) != "Dongle" or font["head"].unitsPerEm != 1000:
        raise ValueError("Expected the original Dongle font")

    # Dongle's lowercase x is 295–300 units high, versus Nunito's 493–497.
    # Scale the Latin outlines, advances, kerning and accent positioning
    # together. Leave Hangul and full-width symbols at their original size.
    scaled = TTFont(source)
    scale_upem(scaled, 1600)
    preserve = {
        name for code, name in font.getBestCmap().items()
        if code >= 0x2400 and not 0xFB00 <= code <= 0xFB06
    }
    # Full-width forms can reuse the very Latin outlines we are replacing.
    original = font.getGlyphSet()
    for name in preserve:
        if font["glyf"][name].isComposite():
            outlines = DecomposingRecordingPen(original)
            original[name].draw(outlines)
            pen = TTGlyphPen(None)
            outlines.replay(pen)
            font["glyf"][name] = pen.glyph()

    for name in font.getGlyphOrder():
        if name in preserve:
            continue
        font["glyf"][name] = scaled["glyf"][name]
        font["hmtx"][name] = scaled["hmtx"][name]
    font["GPOS"] = scaled["GPOS"]

    # Match Nunito's 1.364 em line box with space below for Hangul.
    os2 = font["OS/2"]
    font["hhea"].ascent = os2.sTypoAscender = 954
    font["hhea"].descent = os2.sTypoDescender = -410
    # Use typographic line spacing on Windows, keeping accent clipping bounds.
    os2.fsSelection |= 1 << 7  # USE_TYPO_METRICS
    os2.sxHeight = scaled["OS/2"].sxHeight
    os2.sCapHeight = scaled["OS/2"].sCapHeight
    os2.yStrikeoutPosition = os2.sxHeight // 2
    os2.usWinAscent = max(
        getattr(font["glyf"][name], "yMax", 0) for name in font.getGlyphOrder()
    )
    os2.recalcAvgCharWidth(font)
    font["post"].underlinePosition = -250

    for record in names.names:
        if record.nameID in (1, 3, 4, 6):
            record.string = record.toUnicode().replace("Dongle", "DaeriDongle")
    del font["DSIG"]
    font.save(output)


if __name__ == "__main__":
    assets = Path(__file__).resolve().parents[1] / "assets" / "fonts"
    for weight in ("Regular", "Bold"):
        filename = f"Dongle-{weight}.ttf"
        normalize(Path(sys.argv[1]) / filename, assets / filename)
