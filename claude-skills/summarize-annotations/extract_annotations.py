# /// script
# requires-python = ">=3.10"
# dependencies = ["pymupdf==1.28.2"]
# ///
"""
Print a PDF's annotations as JSON, one record per annotation, in reading order.

Usage: `uv run extract_annotations.py <pdf> <image dir>`

Each record has these fields:

- `page`: 1-based page number.
- `label`: the printed page label, or an empty string if the PDF has none.
- `type`: the annotation type, e.g. `Highlight`, `Text`, or `Ink`.
- `color`: the annotation's color as a hex string, or an empty string if it has none.
- `category`: `red`, `yellow`, `green`, `blue`, or `other`, from the color's hue.
- `text`: for text markup annotations, the page words under the markup.
- `comment`: the annotation's note text.
- `replies`: the note text of each reply to the annotation.
- `image`: for Ink annotations, the path of a PNG of the drawing and its surroundings.
- `nearby_text`: for Ink annotations, the page words within the PNG's area.
"""

import colorsys
import json
import sys
from pathlib import Path

import pymupdf

MARKUP_TYPES = {"Highlight", "Underline", "StrikeOut", "Squiggly"}

# Margin around an ink drawing, in points, included in its PNG for context
INK_MARGIN = 36

# Zoom factor for rendering ink PNGs
INK_ZOOM = 2

def color_hex(rgb):
    """Format an RGB tuple with components in [0, 1] as a hex string like `#ffcc00`."""
    return "#" + "".join(f"{round(255 * c):02x}" for c in rgb)

def color_category(rgb):
    """
    Classify an RGB color as `red`, `yellow`, `green`, `blue`, or `other` by its hue.

    Hue bands are wide so that the different shades Acrobat uses on each device classify alike. Colors that are nearly gray, nearly black, or outside the four bands (orange, purple, or pink) are `other`.
    """
    if not rgb:
        return "other"
    h, s, v = colorsys.rgb_to_hsv(*rgb)
    if s < 0.12 or v < 0.25:
        return "other"
    hue = 360 * h
    if hue < 15 or hue >= 340:
        return "red"
    if 45 <= hue < 72:
        return "yellow"
    if 72 <= hue < 170:
        return "green"
    if 180 <= hue < 255:
        return "blue"
    return "other"

def annotation_rgb(annot):
    """Return an annotation's stroke color, falling back to its fill color, or `None` if it has neither."""
    colors = annot.colors
    return colors.get("stroke") or colors.get("fill") or None

def words_under_quads(words, vertices):
    """
    Return the words mostly covered by an annotation's quads, joined in reading order.

    `words` are tuples from `get_text("words")`, and `vertices` lists the quads' corners, four points per quad. A word counts if at least half its area lies inside one quad's bounding rectangle.
    """
    rects = [
        pymupdf.Quad(vertices[i:i + 4]).rect for i in range(0, len(vertices) - 3, 4)
    ]
    selected = []
    for w in words:
        word_rect = pymupdf.Rect(w[:4])
        area = word_rect.get_area()
        if area == 0:
            continue
        if any((word_rect & r).get_area() >= 0.5 * area for r in rects):
            selected.append(w)
    # Sort by block, line, and word number
    selected.sort(key=lambda w: (w[5], w[6], w[7]))
    return " ".join(w[4] for w in selected)

def render_ink(page, annot, words, image_dir, page_number):
    """
    Render an ink annotation and its surroundings to a PNG, and collect the words around it.

    Returns the PNG's path and the words within the rendered area, joined in reading order.
    """
    clip = (annot.rect + (-INK_MARGIN, -INK_MARGIN, INK_MARGIN, INK_MARGIN)) & page.rect
    pix = page.get_pixmap(matrix=pymupdf.Matrix(INK_ZOOM, INK_ZOOM), clip=clip, annots=True)
    path = image_dir / f"page{page_number}-xref{annot.xref}.png"
    pix.save(path)
    nearby = [w for w in words if pymupdf.Rect(w[:4]).intersects(clip)]
    nearby.sort(key=lambda w: (w[5], w[6], w[7]))
    return str(path), " ".join(w[4] for w in nearby)

def extract(pdf_path, image_dir):
    """Return a list of records, one per annotation (excluding popups and replies), in page order and then top to bottom."""
    doc = pymupdf.open(pdf_path)
    records = []
    for page in doc:
        page_number = page.number + 1
        label = page.get_label()
        words = page.get_text("words")
        annots = [a for a in page.annots() if a.type[1] != "Popup"]
        # Collect the note text of each reply, keyed by the xref of the annotation it answers
        replies = {}
        for a in annots:
            if a.irt_xref > 0:
                replies.setdefault(a.irt_xref, []).append(a.info.get("content", ""))
        top_level = [a for a in annots if a.irt_xref <= 0]
        top_level.sort(key=lambda a: (a.rect.y0, a.rect.x0))
        for a in top_level:
            kind = a.type[1]
            rgb = annotation_rgb(a)
            text = words_under_quads(words, a.vertices) if kind in MARKUP_TYPES else ""
            record = {
                "page": page_number,
                "label": label,
                "type": kind,
                "color": color_hex(rgb) if rgb else "",
                "category": color_category(rgb),
                "text": text,
                "comment": a.info.get("content", ""),
                "replies": replies.get(a.xref, []),
            }
            if kind == "Ink":
                record["image"], record["nearby_text"] = render_ink(
                    page, a, words, image_dir, page_number,
                )
            records.append(record)
    return records

def main():
    if len(sys.argv) != 3:
        sys.exit("Usage: uv run extract_annotations.py <pdf> <image dir>")
    pdf_path = Path(sys.argv[1]).expanduser()
    image_dir = Path(sys.argv[2]).expanduser()
    if not pdf_path.is_file():
        sys.exit(f"No such file: {pdf_path}")
    image_dir.mkdir(parents=True, exist_ok=True)
    try:
        records = extract(pdf_path, image_dir)
    except pymupdf.FileDataError as e:
        sys.exit(f"Could not open {pdf_path} as a PDF: {e}")
    json.dump(records, sys.stdout, indent=2, ensure_ascii=False)
    print()

if __name__ == "__main__":
    main()
