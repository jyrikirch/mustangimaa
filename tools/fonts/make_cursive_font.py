"""Builds assets/fonts/Kirjatahed.ttf, the game's handwriting font for "kirjatähed" (FR-003 AC-3).

The letters are drawn here as pen strokes (CC0, made for Mustangimaa), slanted like school handwriting and
turned into a plain TrueType file with the Python standard library only. Run from the project folder:
  python tools/fonts/make_cursive_font.py
The script fails when a character used in i18n/texts.csv has no glyph, so a new text cannot break FR-003.
"""
import csv
import io
import math
import pathlib
import struct
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "fonts" / "Kirjatahed.ttf"
UPM = 1000
PEN = 36            # half of the pen width
SLANT = 0.2         # x shift per unit of height
FAMILY = "Kirjatahed"


# ------------------------------------------------------------------ drawing helpers

def E(cx, cy, rx, ry, a0=0, a1=360, n=28):
    pts = []
    for i in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n)
        pts.append((cx + rx * math.cos(a), cy + ry * math.sin(a)))
    return pts


def P(*pts):
    return list(pts)


def S(*pts, n=6):
    """Catmull-Rom curve through the points."""
    p = [pts[0]] + list(pts) + [pts[-1]]
    out = []
    for i in range(1, len(p) - 2):
        p0, p1, p2, p3 = p[i - 1], p[i], p[i + 1], p[i + 2]
        for k in range(n):
            t = k / n
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * ((2 * p1[j]) + (-p0[j] + p2[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t2
                                    + (-p0[j] + 3 * p1[j] - 3 * p2[j] + p3[j]) * t3) for j in range(2)))
    out.append(pts[-1])
    return out


def D(x, y):
    return [(x, y)]


TAIL = lambda x: S((x, 60), (x + 40, 10), (x + 110, 60))

LOWER = {
    "a": (470, [E(200, 240, 140, 230), P((340, 470), (340, 60)), TAIL(340)]),
    "b": (400, [P((90, 740), (90, 40)), E(220, 230, 130, 225)]),
    "c": (400, [E(220, 240, 150, 235, 40, 320)]),
    "d": (470, [E(200, 240, 140, 230), P((340, 740), (340, 60)), TAIL(340)]),
    "e": (420, [S((70, 250), (360, 280), (300, 440), (200, 480), (80, 380), (70, 200), (150, 30), (280, 10), (390, 80))]),
    "f": (330, [S((330, 700), (250, 750), (170, 680), (150, 500), (150, -250)), P((50, 460), (300, 460))]),
    "g": (430, [E(200, 260, 140, 220), S((340, 480), (340, -150), (280, -260), (150, -260), (60, -180))]),
    "h": (470, [P((90, 740), (90, 0)), S((90, 280), (170, 450), (270, 480), (340, 400), (350, 250), (350, 60)), TAIL(350)]),
    "i": (270, [P((120, 460), (120, 60)), TAIL(120), D(120, 630)]),
    "j": (260, [S((170, 460), (170, -150), (120, -250), (30, -230)), D(170, 630)]),
    "k": (440, [P((90, 740), (90, 0)), P((330, 470), (100, 220)), S((150, 260), (300, 60), (360, 20), (420, 60))]),
    "l": (290, [S((70, 200), (170, 480), (200, 700), (140, 740), (110, 640), (110, 150), (160, 10), (260, 40))]),
    "m": (610, [P((80, 470), (80, 0)), S((80, 330), (150, 460), (230, 470), (280, 380), (280, 0)),
                S((280, 330), (350, 460), (430, 470), (480, 380), (480, 60)), TAIL(480)]),
    "n": (430, [P((80, 470), (80, 0)), S((80, 330), (150, 460), (240, 470), (300, 380), (300, 60)), TAIL(300)]),
    "o": (430, [E(200, 240, 140, 235)]),
    "p": (400, [P((90, 470), (90, -260)), E(220, 250, 130, 220)]),
    "q": (430, [E(190, 240, 135, 225), P((330, 470), (330, -260))]),
    "r": (350, [P((90, 470), (90, 0)), S((90, 320), (160, 440), (250, 480), (320, 440))]),
    "s": (400, [S((330, 430), (260, 480), (140, 470), (90, 390), (150, 290), (290, 210), (330, 110), (260, 20), (130, 10), (60, 70))]),
    "t": (330, [S((160, 680), (160, 100), (200, 15), (300, 40)), P((60, 460), (290, 460))]),
    "u": (460, [S((80, 470), (80, 140), (130, 20), (230, 10), (320, 100)), P((330, 470), (330, 60)), TAIL(330)]),
    "v": (410, [P((60, 470), (200, 10), (340, 470)), S((340, 470), (390, 420))]),
    "w": (550, [P((50, 470), (160, 10), (270, 350), (380, 10), (490, 470))]),
    "x": (420, [P((70, 470), (350, 10)), P((350, 470), (70, 10))]),
    "y": (430, [S((70, 470), (80, 180), (150, 60), (260, 80), (330, 200)), S((330, 470), (330, -150), (270, -260), (140, -260), (60, -180))]),
    "z": (420, [P((70, 460), (340, 460), (70, 10), (350, 10))]),
}

UPPER = {
    "A": (470, [P((40, 0), (230, 700), (420, 0)), P((120, 260), (340, 260))]),
    "B": (450, [P((80, 0), (80, 700)), S((80, 700), (300, 700), (370, 600), (300, 380), (80, 370)),
                S((80, 370), (330, 360), (400, 220), (320, 40), (80, 0))]),
    "C": (520, [E(300, 350, 240, 340, 40, 320)]),
    "D": (510, [P((80, 0), (80, 700)), S((80, 700), (300, 680), (440, 500), (440, 200), (300, 20), (80, 0))]),
    "E": (430, [P((360, 700), (80, 700), (80, 0), (370, 0)), P((80, 360), (310, 360))]),
    "F": (410, [P((370, 700), (80, 700), (80, 0)), P((80, 360), (310, 360))]),
    "G": (560, [E(290, 350, 240, 340, 30, 330), P((320, 300), (500, 300), (500, 60))]),
    "H": (490, [P((80, 0), (80, 700)), P((400, 0), (400, 700)), P((80, 360), (400, 360))]),
    "I": (400, [P((200, 0), (200, 700)), P((100, 700), (300, 700)), P((100, 0), (300, 0))]),
    "J": (460, [S((380, 700), (380, 160), (300, 10), (150, 0), (60, 120))]),
    "K": (460, [P((80, 0), (80, 700)), P((410, 700), (90, 300)), P((200, 400), (420, 0))]),
    "L": (420, [P((90, 700), (90, 0), (380, 0))]),
    "M": (610, [P((60, 0), (100, 700), (300, 200), (500, 700), (540, 0))]),
    "N": (510, [P((80, 0), (80, 700), (420, 0), (420, 700))]),
    "O": (610, [E(300, 350, 240, 350)]),
    "P": (450, [P((80, 0), (80, 700)), S((80, 700), (320, 700), (400, 560), (320, 380), (80, 360))]),
    "Q": (610, [E(300, 350, 240, 350), P((330, 150), (520, -60))]),
    "R": (470, [P((80, 0), (80, 700)), S((80, 700), (320, 700), (400, 560), (320, 380), (80, 360)), P((220, 360), (420, 0))]),
    "S": (490, [S((420, 620), (320, 700), (150, 690), (80, 560), (160, 420), (360, 300), (430, 150), (330, 20), (140, 10), (50, 100))]),
    "T": (490, [P((40, 700), (440, 700)), P((240, 700), (240, 0))]),
    "U": (530, [S((80, 700), (80, 220), (160, 30), (270, 0), (380, 30), (440, 220), (440, 700))]),
    "V": (490, [P((40, 700), (240, 0), (440, 700))]),
    "W": (650, [P((30, 700), (160, 0), (320, 500), (480, 0), (610, 700))]),
    "X": (490, [P((60, 700), (420, 0)), P((420, 700), (60, 0))]),
    "Y": (490, [P((40, 700), (240, 360), (440, 700)), P((240, 360), (240, 0))]),
    "Z": (490, [P((60, 700), (420, 700), (60, 0), (430, 0))]),
}

DIGITS = {
    "0": (450, [E(220, 340, 170, 340)]),
    "1": (420, [P((120, 560), (260, 690), (260, 0)), P((140, 0), (380, 0))]),
    "2": (460, [S((70, 560), (150, 670), (280, 690), (380, 600), (370, 450), (70, 0)), P((70, 0), (400, 0))]),
    "3": (460, [S((80, 620), (200, 690), (340, 660), (380, 540), (300, 400), (180, 380)),
                S((180, 380), (330, 350), (400, 200), (330, 40), (180, 0), (60, 60))]),
    "4": (470, [P((320, 0), (320, 690), (40, 200), (430, 200))]),
    "5": (460, [P((380, 690), (110, 690), (90, 400)), S((90, 400), (220, 440), (360, 400), (410, 240), (340, 50), (190, 0), (60, 60))]),
    "6": (460, [S((360, 640), (260, 690), (140, 650), (70, 450), (70, 200), (150, 20), (260, 0), (370, 80), (380, 240),
                  (290, 370), (160, 380), (70, 240))]),
    "7": (460, [P((60, 690), (410, 690), (170, 0))]),
    "8": (470, [E(230, 520, 140, 170), E(230, 190, 170, 190)]),
    "9": (460, [S((370, 450), (280, 320), (150, 310), (70, 450), (130, 650), (260, 690), (370, 620), (380, 400), (340, 150),
                  (250, 10), (100, 30))]),
}

PUNCT = {
    " ": (280, []),
    ".": (190, [D(80, 40)]),
    ",": (190, [S((90, 50), (90, 0), (40, -100))]),
    "!": (210, [P((100, 700), (100, 200)), D(100, 40)]),
    "?": (430, [S((70, 560), (150, 680), (300, 690), (370, 580), (320, 450), (200, 360), (200, 200)), D(200, 40)]),
    "-": (370, [P((60, 280), (300, 280))]),
    ":": (210, [D(100, 420), D(100, 60)]),
    ";": (210, [D(100, 420), S((110, 60), (110, 0), (60, -100))]),
    "(": (310, [S((260, 760), (150, 560), (110, 280), (150, 0), (260, -200))]),
    ")": (310, [S((50, 760), (160, 560), (200, 280), (160, 0), (50, -200))]),
    "{": (330, [S((280, 760), (200, 720), (190, 450), (110, 290)), S((110, 290), (190, 120), (200, -150), (280, -200))]),
    "}": (330, [S((50, 760), (130, 720), (140, 450), (220, 290)), S((220, 290), (140, 120), (130, -150), (50, -200))]),
    '"': (310, [P((100, 700), (100, 560)), P((210, 700), (210, 560))]),
    "'": (210, [P((100, 700), (100, 560))]),
    "/": (370, [P((40, -100), (320, 760))]),
    "%": (450, [E(100, 560, 60, 90), E(320, 140, 60, 90), P((60, 0), (360, 700))]),
    "+": (450, [P((60, 300), (380, 300)), P((220, 140), (220, 460))]),
    "=": (450, [P((60, 380), (380, 380)), P((60, 220), (380, 220))]),
    "*": (410, [P((200, 700), (200, 420)), P((80, 640), (320, 480)), P((320, 640), (80, 480))]),
    "_": (420, [P((0, -80), (400, -80))]),
    "<": (450, [P((380, 520), (70, 300), (380, 80))]),
    ">": (450, [P((70, 520), (380, 300), (70, 80))]),
    "\u00d7": (450, [P((90, 160), (350, 420)), P((350, 160), (90, 420))]),
    "\u00f7": (450, [P((60, 300), (380, 300)), D(220, 460), D(220, 140)]),
    "\u2212": (450, [P((60, 300), (380, 300))]),
    "\u2013": (450, [P((40, 280), (400, 280))]),
    "\u20ac": (530, [E(330, 350, 220, 330, 40, 320), P((30, 420), (330, 420)), P((30, 280), (330, 280))]),
    "\u2026": (560, [D(90, 40), D(270, 40), D(450, 40)]),
}

# Estonian letters: base letter plus a mark above (FR-003 AC-1/AC-3).
MARKS = {"\u00f5": ("o", "tilde"), "\u00e4": ("a", "dots"), "\u00f6": ("o", "dots"), "\u00fc": ("u", "dots"),
         "\u0161": ("s", "caron"), "\u017e": ("z", "caron"),
         "\u00d5": ("O", "tilde"), "\u00c4": ("A", "dots"), "\u00d6": ("O", "dots"), "\u00dc": ("U", "dots"),
         "\u0160": ("S", "caron"), "\u017d": ("Z", "caron")}
CENTER = {"o": 200, "a": 200, "u": 205, "s": 200, "z": 205, "O": 300, "A": 230, "U": 260, "S": 250, "Z": 245}


def mark(kind, cx, top):
    if kind == "tilde":
        return [S((cx - 110, top), (cx - 50, top + 60), (cx + 40, top), (cx + 110, top + 60))]
    if kind == "dots":
        return [D(cx - 75, top + 30), D(cx + 75, top + 30)]
    return [P((cx - 90, top + 70), (cx, top), (cx + 90, top + 70))]


def glyph_table():
    table = {}
    for src in (LOWER, UPPER, DIGITS, PUNCT):
        table.update(src)
    for ch, (base, kind) in MARKS.items():
        adv, strokes = table[base]
        top = 820 if base.isupper() else 590
        table[ch] = (adv, strokes + mark(kind, CENTER[base], top))
    return table


# ------------------------------------------------------------------ strokes to outlines

def disc(x, y, r=PEN, n=12):
    return [(x + r * math.cos(-2 * math.pi * i / n), y + r * math.sin(-2 * math.pi * i / n)) for i in range(n)]


def area(poly):
    return sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1]
               for i in range(len(poly))) / 2


def clockwise(poly):
    return poly if area(poly) < 0 else poly[::-1]


def outline(strokes):
    contours = []
    for s in strokes:
        pts = [(x + SLANT * y, y) for x, y in s]
        for i, (x, y) in enumerate(pts):
            contours.append(clockwise(disc(x, y)))
            if i == 0:
                continue
            (x0, y0) = pts[i - 1]
            dx, dy = x - x0, y - y0
            ln = math.hypot(dx, dy)
            if ln < 1:
                continue
            nx, ny = -dy / ln * PEN, dx / ln * PEN
            contours.append(clockwise([(x0 + nx, y0 + ny), (x + nx, y + ny), (x - nx, y - ny), (x0 - nx, y0 - ny)]))
    return [[(int(round(x)), int(round(y))) for x, y in c] for c in contours]


# ------------------------------------------------------------------ TrueType writer

def glyf_entry(contours):
    if not contours:
        return b"", (0, 0, 0, 0), 0, 0
    xs = [p[0] for c in contours for p in c]
    ys = [p[1] for c in contours for p in c]
    bbox = (min(xs), min(ys), max(xs), max(ys))
    data = struct.pack(">hhhhh", len(contours), *bbox)
    end = -1
    for c in contours:
        end += len(c)
        data += struct.pack(">H", end)
    data += struct.pack(">H", 0)
    pts = [p for c in contours for p in c]
    data += bytes([0x01] * len(pts))
    px = py = 0
    xd = yd = b""
    for x, y in pts:
        xd += struct.pack(">h", x - px)
        yd += struct.pack(">h", y - py)
        px, py = x, y
    data += xd + yd
    if len(data) % 4:
        data += b"\0" * (4 - len(data) % 4)
    return data, bbox, len(pts), len(contours)


def cmap_table(char_to_gid):
    codes = sorted(char_to_gid)
    segs = [(c, c, char_to_gid[c]) for c in codes] + [(0xFFFF, 0xFFFF, 0)]
    n = len(segs)
    search = 2 ** int(math.log2(n)) * 2
    sub = struct.pack(">HHHHHHH", 4, 0, 0, n * 2, search, int(math.log2(search // 2)), n * 2 - search)
    sub += b"".join(struct.pack(">H", e) for _, e, _ in segs) + b"\0\0"
    sub += b"".join(struct.pack(">H", s) for s, _, _ in segs)
    sub += b"".join(struct.pack(">h", ((g - s) + 0x8000) % 0x10000 - 0x8000 if s != 0xFFFF else 1) for s, _, g in segs)
    sub += b"".join(struct.pack(">H", 0) for _ in segs)
    sub = sub[:2] + struct.pack(">H", len(sub)) + sub[4:]
    # platform 0 (Unicode BMP) and platform 3 encoding 1 (Windows BMP) share one subtable at offset 20
    return struct.pack(">HH", 0, 2) + struct.pack(">HHI", 0, 3, 20) + struct.pack(">HHI", 3, 1, 20) + sub


def name_table():
    strings = {0: "Made for Mustangimaa, CC0 1.0", 1: FAMILY, 2: "Regular", 3: FAMILY + " Regular 1.0",
               4: FAMILY + " Regular", 5: "Version 1.0", 6: FAMILY + "-Regular",
               13: "CC0 1.0 Universal (public domain dedication)"}
    recs, data = b"", b""
    for nid, s in sorted(strings.items()):
        enc = s.encode("utf-16-be")
        recs += struct.pack(">HHHHHH", 3, 1, 0x409, nid, len(enc), len(data))
        data += enc
    return struct.pack(">HHH", 0, len(strings), 6 + 12 * len(strings)) + recs + data


def checksum(b):
    b += b"\0" * ((4 - len(b) % 4) % 4)
    return sum(struct.unpack(">%dI" % (len(b) // 4), b)) & 0xFFFFFFFF


def build(table):
    chars = sorted(table, key=ord)
    glyphs = [(500, [P((50, 0), (50, 700), (450, 700), (450, 0), (50, 0))])] + [table[c] for c in chars]
    char_to_gid = {ord(c): i + 1 for i, c in enumerate(chars)}
    glyf, loca, hmtx = b"", [0], b""
    max_pts = max_cont = 0
    xmin = ymin = 10 ** 6
    xmax = ymax = -10 ** 6
    adv_max = 0
    for adv, strokes in glyphs:
        data, bbox, npts, ncont = glyf_entry(outline(strokes))
        glyf += data
        loca.append(len(glyf))
        hmtx += struct.pack(">Hh", adv, bbox[0])
        max_pts, max_cont, adv_max = max(max_pts, npts), max(max_cont, ncont), max(adv_max, adv)
        if ncont:
            xmin, ymin = min(xmin, bbox[0]), min(ymin, bbox[1])
            xmax, ymax = max(xmax, bbox[2]), max(ymax, bbox[3])
    n = len(glyphs)
    now = int(time.mktime((2026, 1, 1, 0, 0, 0, 0, 0, 0))) + 2082844800
    head = struct.pack(">IIIIHHqqhhhhHHhhh", 0x00010000, 0x00010000, 0, 0x5F0F3CF5, 0x0009, UPM, now, now,
                       xmin, ymin, xmax, ymax, 0, 8, 2, 1, 0)
    hhea = struct.pack(">IhhhHhhhhhhhhhhhH", 0x00010000, 900, -300, 0, adv_max, xmin, 0, xmax, 1, 0, 0,
                       0, 0, 0, 0, 0, n)
    maxp = struct.pack(">IHHHHHHHHHHHHHH", 0x00010000, n, max_pts, max_cont, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0)
    last_char = min(0xFFFF, max(char_to_gid))
    os2 = struct.pack(">HhHHHhhhhhhhhhhh", 4, 450, 400, 5, 0, 650, 600, 0, 75, 650, 600, 0, 350, 50, 300, 0)
    os2 += b"\0" * 10 + struct.pack(">IIII", 7, 0, 0, 0) + b"MSTG" + struct.pack(">HHH", 0xC0, 32, last_char)
    os2 += struct.pack(">hhhHH", 900, -300, 0, 1000, 300) + struct.pack(">II", 1, 0)
    os2 += struct.pack(">hhHHH", 480, 700, 0, 32, 2)
    post = struct.pack(">IihhIIIII", 0x00030000, -(11 << 16), -100, 50, 0, 0, 0, 0, 0)
    tables = {b"OS/2": os2, b"cmap": cmap_table(char_to_gid), b"glyf": glyf, b"head": head, b"hhea": hhea,
              b"hmtx": hmtx, b"loca": b"".join(struct.pack(">I", x) for x in loca), b"maxp": maxp,
              b"name": name_table(), b"post": post}
    tags = sorted(tables)
    num = len(tags)
    es = int(math.log2(num))
    out = struct.pack(">IHHHH", 0x00010000, num, (2 ** es) * 16, es, num * 16 - (2 ** es) * 16)
    offset = 12 + 16 * num
    body = b""
    for t in tags:
        data = tables[t]
        out += struct.pack(">4sIII", t, checksum(data), offset + len(body), len(data))
        body += data + b"\0" * ((4 - len(data) % 4) % 4)
    font = bytearray(out + body)
    adj = (0xB1B0AFBA - checksum(bytes(font))) & 0xFFFFFFFF
    head_off = offset + sum(len(tables[t]) + (4 - len(tables[t]) % 4) % 4 for t in tags[:tags.index(b"head")])
    font[head_off + 8:head_off + 12] = struct.pack(">I", adj)
    return bytes(font)


def used_chars():
    rows = list(csv.reader(io.StringIO((ROOT / "i18n" / "texts.csv").read_text(encoding="utf-8"))))
    return {ch for r in rows[1:] if len(r) > 1 for ch in r[1] if ord(ch) > 32}


def main():
    table = glyph_table()
    missing = sorted(used_chars() - set(table))
    if missing:
        print("no glyph for:", "".join(missing))
        return 1
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(build(table))
    print(f"{len(table)} glyphs written to {OUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
