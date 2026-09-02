# Extract every tile scan from the distribution-sheet PDF into
# tiles/<category>/, keeping the original embedded JPEG bytes.
# Run with:  uv run --with pymupdf extract_tiles.py
import re
from pathlib import Path

import fitz

PDF = Path(__file__).parent / "carc_all-tile-distribution-sheets_by_zac-toups.pdf"
OUT = Path(__file__).parent / "tiles"

SECTION_DIRS = {
    "Carcassonne": "base_game",
    "The River": "river",
    "The River II": "river_ii",
    "King": "king",
    "Inns and Cathedrals": "inns_and_cathedrals",
    "Traders and Builders": "traders_and_builders",
    "The Princess and Dragon": "princess_and_dragon",
    "The Tower": "tower",
    "The Cathars": "cathars",
}


def page_headers(page: fitz.Page) -> list[tuple[str, fitz.Rect]]:
    """Section headers (bold title spans) with their bounding boxes."""
    headers = []
    for block in page.get_text("dict")["blocks"]:
        for line in block.get("lines", []):
            for span in line["spans"]:
                text = span["text"].strip().rstrip(" –-")
                if text in SECTION_DIRS and "Bold" in span["font"]:
                    headers.append((text, fitz.Rect(span["bbox"])))
    return headers


def quantity_labels(page: fitz.Page) -> list[tuple[int, fitz.Rect]]:
    """Printed tile counts: short numeric spans like '3' or '4*'."""
    labels = []
    for block in page.get_text("dict")["blocks"]:
        for line in block.get("lines", []):
            for span in line["spans"]:
                m = re.fullmatch(r"(\d+)\*?", span["text"].strip())
                if m:
                    labels.append((int(m.group(1)), fitz.Rect(span["bbox"])))
    return labels


def assign_section(img: fitz.Rect, headers: list[tuple[str, fitz.Rect]]) -> str:
    above = [(name, r) for name, r in headers if r.y1 <= img.y0 + 2]
    if not above:
        raise ValueError(f"no header above image at {img}")
    name, _ = max(above, key=lambda h: h[1].y1)
    # The River and The River II sit side by side in two columns:
    # split the shared band at River II's header x-position.
    if name == "The River":
        r2 = [r for n, r in headers if n == "The River II"]
        if r2 and img.x0 >= r2[0].x0 - 10:
            name = "The River II"
    return name


def main() -> None:
    doc = fitz.open(PDF)
    per_section: dict[str, list] = {name: [] for name in SECTION_DIRS}

    for page in doc:
        headers = page_headers(page)
        labels = quantity_labels(page)
        for info in page.get_image_info(xrefs=True):
            rect = fitz.Rect(info["bbox"])
            if rect.width < 20 or rect.height < 20:  # skip decorations, if any
                continue
            # quantity = nearest number label right of the tile, same band
            qty = None
            candidates = [
                (r.x0 - rect.x1, q)
                for q, r in labels
                if r.x0 >= rect.x1 - 2 and r.x0 - rect.x1 < 35
                and r.y0 < rect.y1 + 10 and r.y1 > rect.y0 - 10
            ]
            if candidates:
                qty = min(candidates)[1]
            per_section[assign_section(rect, headers)].append(
                (rect, info["xref"], qty, page)
            )

    total = 0
    for name, images in per_section.items():
        outdir = OUT / SECTION_DIRS[name]
        outdir.mkdir(parents=True, exist_ok=True)
        # sort into rows (tiles in a row share y within about half a tile)
        images.sort(key=lambda t: t[0].y0)
        rows: list[list] = []
        for item in images:
            if rows and abs(item[0].y0 - rows[-1][0][0].y0) < item[0].height / 2:
                rows[-1].append(item)
            else:
                rows.append([item])
        ordered = [t for row in rows for t in sorted(row, key=lambda t: t[0].x0)]

        qty_sum = 0
        for i, (rect, xref, qty, page) in enumerate(ordered, 1):
            img = page.parent.extract_image(xref)
            suffix = f"_x{qty}" if qty else ""
            (outdir / f"tile_{i:02d}{suffix}.{img['ext']}").write_bytes(img["image"])
            qty_sum += qty or 0
        total += len(ordered)
        print(f"{SECTION_DIRS[name]:22} {len(ordered):3} designs, {qty_sum:3} tiles")
    print(f"{'total':22} {total:3} images")


if __name__ == "__main__":
    main()
