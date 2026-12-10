"""Ajoute des champs de formulaire (texte + cases à cocher) sur le PDF rendu.

- chaque suite de « _ » devient un champ texte posé sur la ligne ;
- chaque « ☐ » devient une case à cocher.
"""
import re
import sys
from collections import defaultdict

import pdfplumber
import pymupdf

src, dst = sys.argv[1], sys.argv[2]

INK = (0.05, 0.1, 0.45)  # bleu encre pour la saisie


def lines_of(chars):
    rows = defaultdict(list)
    for c in chars:
        rows[round(c["bottom"])].append(c)
    for key in sorted(rows):
        yield sorted(rows[key], key=lambda c: c["x0"])


def clean(label):
    label = re.sub(r"[\s:]+$", "", label).strip()
    label = re.sub(r"\s+", " ", label)
    return label or "Champ"


plumb = pdfplumber.open(src)
doc = pymupdf.open(src)
used = defaultdict(int)
n_text = n_box = 0


def unique(name):
    import unicodedata
    name = unicodedata.normalize("NFKD", name).encode("ascii", "ignore").decode()
    name = re.sub(r"[^A-Za-z0-9]+", "_", name).strip("_")[:60]
    used[name] += 1
    return name if used[name] == 1 else f"{name}_{used[name]}"


for pno, (ppage, page) in enumerate(zip(plumb.pages, doc), start=1):
    for row in lines_of(ppage.chars):
        # Champs texte : suites de « _ ».
        i = 0
        while i < len(row):
            if row[i]["text"] != "_":
                i += 1
                continue
            j = i
            while j + 1 < len(row) and row[j + 1]["text"] == "_" and row[j + 1]["x0"] - row[j]["x1"] < 1.5:
                j += 1
            if j - i >= 3:
                first, last = row[i], row[j]
                before = "".join(c["text"] for c in row[:i])
                label = clean(before.split("_")[-1]) if before.strip("_ ") else "Ligne libre"
                size = first["size"]
                h = max(size * 1.15, 9)
                base = first["bottom"] - size * 0.2
                w = pymupdf.Widget()
                w.field_type = pymupdf.PDF_WIDGET_TYPE_TEXT
                w.rect = pymupdf.Rect(first["x0"] + 1, base - h, last["x1"] - 1, base + 0.5)
                w.field_name = unique(f"p{pno} {label[:60]}")
                w.field_label = label
                w.text_font = "Helv"
                w.text_fontsize = 9 if size > 9 else 7
                w.text_color = INK
                w.border_width = 0
                w.fill_color = None
                page.add_widget(w)
                n_text += 1
            i = j + 1

        # Cases à cocher.
        for k, c in enumerate(row):
            if c["text"] != "☐":
                continue
            after = "".join(x["text"] for x in row[k + 1:]).split("☐")[0]
            label = clean(after)
            side = (c["bottom"] - c["top"]) * 0.78
            cx, cy = (c["x0"] + c["x1"]) / 2, c["top"] + (c["bottom"] - c["top"]) * 0.56
            w = pymupdf.Widget()
            w.field_type = pymupdf.PDF_WIDGET_TYPE_CHECKBOX
            w.rect = pymupdf.Rect(cx - side / 2, cy - side / 2, cx + side / 2, cy + side / 2)
            w.field_name = unique(f"p{pno} case {label[:50]}")
            w.field_label = label
            w.border_width = 0
            w.fill_color = None
            w.text_color = INK
            w.field_value = False
            page.add_widget(w)
            n_box += 1

doc.set_metadata({"title": "Contrat de location — logement nu", "author": "", "creator": "", "producer": ""})
doc.save(dst, garbage=3, deflate=True)
print(f"{n_text} champs texte, {n_box} cases à cocher -> {dst}")
