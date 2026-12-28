"""Makes a paper of about 200 pages, with maths, footnotes and pictures.

Usage: python3 tool/make_papers.py FOLDER
Writes main.typ and pictures/ into FOLDER. All text and pictures are made up
here. The same command always gives the same bytes, on every system.
"""

import struct
import sys
import zlib
from pathlib import Path
from random import Random

CHAPTERS, SECTIONS, PICTURES = 10, 16, 40
WIDTH, HEIGHT = 600, 400

WHO = ["The market women", "Two of the fishermen", "The older neighbours", "My host family",
       "The members of the café", "Most of the students", "The bus drivers", "A few newcomers"]
DID = ["described", "remembered", "questioned", "avoided", "compared", "laughed about", "defended", "explained"]
WHAT = ["the price of rice", "the new road", "the language of the office", "the yearly feast",
        "a quarrel over water", "the rules of the co-operative", "the naïve plans of the council", "their own work"]
WHEN = ["during the long afternoons", "after the second visit", "before the rain came", "at the kitchen table",
        "on the way back to the harbour", "when nobody else was listening", "in the first week", "later that year"]
SO = ["This changed how I asked my questions", "The notes of that day are short", "Nobody wrote this down",
      "It returned in almost every conversation", "That answer came as a surprise", "Others told it differently"]

PREAMBLE = """#set page(paper: "a4", margin: 2.5cm, numbering: "1")
#set text(size: 12pt, lang: "en")
#set par(justify: true, leading: 1em, spacing: 1.6em)
#set heading(numbering: "1.1")

#align(center, text(20pt)[*A year at the harbour*])

#outline(depth: 1)
"""

# random() is the only method that promises the same numbers in every Python.
random = Random(2026).random


def pick(options):
    return options[int(random() * len(options))]


def sentence():
    if random() < 0.25:
        return pick(SO) + "."
    return f"{pick(WHO)} {pick(DID)} {pick(WHAT)} {pick(WHEN)}."


def paragraph():
    text = " ".join(sentence() for _ in range(9))
    note = f"#footnote[Field notes, day {1 + int(random() * 365)}. {sentence()}]"
    return f"{text}{note} {sentence()} _{pick(WHAT).capitalize()}_ was *not* the only reason."


def formula():
    a, b = 2 + int(random() * 8), 2 + int(random() * 8)
    return f"$ S_{a} = sum_(k=1)^n (x_k - macron(x))^{b} / (n - 1) + integral_0^{a} sqrt(t^{b} + {a}) dif t $"


def chunk(name, data):
    body = name + data
    return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))


def picture(number):
    """A PNG of slanted stripes with noise, other ones for every number."""
    wave = bytes(int(abs(x * number % 510 - 255) * 0.7 + random() * 76) for x in range((WIDTH + HEIGHT) * 3))
    rows = b"".join(b"\0" + wave[y * 3:][:WIDTH * 3] for y in range(HEIGHT))
    # Stored without compression, because zlib versions compress differently.
    size = 65535
    blocks = [rows[i:i + size] for i in range(0, len(rows), size)]
    data = b"".join(struct.pack("<BHH", block is blocks[-1], len(block), size - len(block)) + block
                    for block in blocks)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", WIDTH, HEIGHT, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", b"\x78\x01" + data + struct.pack(">I", zlib.adler32(rows))) + chunk(b"IEND", b""))


def main():
    folder = Path(sys.argv[1])
    (folder / "pictures").mkdir(parents=True, exist_ok=True)
    for number in range(1, PICTURES + 1):
        (folder / "pictures" / f"{number}.png").write_bytes(picture(number))

    parts, section = [PREAMBLE], 0
    for chapter in range(1, CHAPTERS + 1):
        parts.append(f"= Chapter {chapter}: {pick(WHAT)}")
        for _ in range(SECTIONS):
            section += 1
            parts.append(f"== {pick(WHO)} and {pick(WHAT)}")
            parts += [paragraph(), paragraph(), formula(), paragraph(), paragraph()]
            if section * PICTURES % (CHAPTERS * SECTIONS) == 0:
                number = section * PICTURES // (CHAPTERS * SECTIONS)
                parts.append(f'#figure(image("pictures/{number}.png", width: 80%), caption: [{sentence()}])')
    (folder / "main.typ").write_bytes(("\n\n".join(parts) + "\n").encode())


main()
