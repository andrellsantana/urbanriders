#!/usr/bin/env python3
"""Monta quadros 'ANTES x DEPOIS' (lado a lado) para cada captura com o mesmo nome.

Uso: python3 tools/comparar.py capturas/<data>
Requer Pillow (pip3 install pillow).
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw


def label(img: Image.Image, text: str) -> None:
    d = ImageDraw.Draw(img)
    d.rectangle([10, 10, 20 + 9 * len(text), 42], fill="black")
    d.text((18, 20), text, fill="white")


def main(folder: str) -> None:
    base = Path(folder)
    before, after = base / "antes", base / "depois"
    for shot in sorted(after.glob("*.png")):
        old = before / shot.name
        new = Image.open(shot).convert("RGB")
        w, h = new.size
        out = Image.new("RGB", (w * 2, h), "black")
        if old.exists():
            out.paste(Image.open(old).convert("RGB").resize((w, h)), (0, 0))
        out.paste(new, (w, 0))
        left = out.crop((0, 0, w, h)); label(left, "ANTES"); out.paste(left, (0, 0))
        right = out.crop((w, 0, 2 * w, h)); label(right, "DEPOIS"); out.paste(right, (w, 0))
        out.resize((w, h // 2)).save(base / f"comparacao_{shot.stem}.png")
        print("  ", base / f"comparacao_{shot.stem}.png")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "capturas")
