"""Generates the game's simple SVG pictures into assets/ui/ (CC0, made for Mustangimaa).

Usage (from the project folder): python tools/art/make_icons.py
Every picture has a dark outline so it stands out by shape, not only by colour (NFR-003).
"""
import math
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "ui"
INK = "#1d1d1b"
SW = 'stroke="%s" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"' % INK


def svg(body: str, size: int = 128) -> str:
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" '
            f'viewBox="0 0 128 128">{body}</svg>\n')


def write(rel: str, body: str, size: int = 128) -> None:
    path = ROOT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(svg(body, size), encoding="utf-8", newline="\n")


def star_points(cx, cy, r1, r2, n=5):
    pts = []
    for i in range(n * 2):
        r = r1 if i % 2 == 0 else r2
        a = -math.pi / 2 + i * math.pi / n
        pts.append(f"{cx + r * math.cos(a):.1f},{cy + r * math.sin(a):.1f}")
    return " ".join(pts)


HEART = "M64 108 C20 78 8 54 26 34 C40 20 58 26 64 40 C70 26 88 20 102 34 C120 54 108 78 64 108 Z"
APPLE = (f'<path d="M64 38 C40 22 14 40 22 74 C28 100 48 112 64 104 C80 112 100 100 106 74 C114 40 88 22 64 38 Z" '
         f'fill="#d63a2f" {SW}/><path d="M64 38 C64 28 68 20 76 14" fill="none" {SW}/>'
         f'<path d="M70 26 C80 16 94 18 98 24 C90 32 78 32 70 26 Z" fill="#4c9a2a" {SW}/>')
CARROT = (f'<path d="M30 40 L98 58 L24 104 Z" fill="#f08a24" {SW}/>'
          f'<path d="M98 58 L118 34 M98 58 L122 52 M98 58 L110 28" fill="none" stroke="#3f8f2a" stroke-width="8" '
          f'stroke-linecap="round"/>')
HORSESHOE = (f'<path d="M30 110 L26 60 C24 28 44 14 64 14 C84 14 104 28 102 60 L98 110 L80 110 L84 60 '
             f'C86 40 76 32 64 32 C52 32 42 40 44 60 L48 110 Z" fill="#9aa3ad" {SW}/>')


def shapes():
    write("shapes/circle.svg", f'<circle cx="64" cy="64" r="46" fill="#e4572e" {SW}/>')
    write("shapes/square.svg", f'<rect x="20" y="20" width="88" height="88" fill="#2e86de" {SW}/>')
    write("shapes/triangle.svg", f'<polygon points="64,14 116,108 12,108" fill="#f6c40f" {SW}/>')
    write("shapes/star.svg", f'<polygon points="{star_points(64, 68, 54, 24)}" fill="#8e44ad" {SW}/>')
    write("shapes/heart.svg", f'<path d="{HEART}" fill="#e84393" {SW}/>')


# Dots of the answer pictures (UX-30): rows of at most five, as large as the tile allows, so that small numbers are seen
# at a glance and large ones can be counted by fives.
DOT_ROWS = {1: [1], 2: [2], 3: [1, 2], 4: [2, 2], 5: [2, 1, 2], 6: [3, 3], 7: [3, 1, 3], 8: [3, 2, 3], 9: [3, 3, 3]}


def numbers():
    for n in range(0, 21):
        rows = DOT_ROWS.get(n) or [min(5, n - i) for i in range(0, n, 5)]
        cell = min(54.0, 110 / max([len(rows)] + rows)) if rows else 0
        dots = []
        for r, count in enumerate(rows):
            for c in range(count):
                # Full rows of five fill from the left, so the last row shows how many there are over.
                x = 64 + (c - ((5 if n > 9 else count) - 1) / 2) * cell
                y = 64 + (r - (len(rows) - 1) / 2) * cell
                dots.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{cell * 0.40:.1f}" fill="#e4572e" stroke="{INK}" '
                            f'stroke-width="3"/>')
        frame = f'<rect x="4" y="4" width="120" height="120" rx="14" fill="#fff8e7" {SW}/>'
        write(f"numbers/{n}.svg", frame + "".join(dots), 176)


def items():
    write("items/apple.svg", APPLE)
    write("items/carrot.svg", CARROT)
    write("items/horseshoe.svg", HORSESHOE)


def bars():
    write("bars/food.svg", f'<rect x="14" y="38" width="100" height="62" rx="10" fill="#e8c35a" {SW}/>'
          f'<path d="M14 58 H114 M14 80 H114" stroke="#a77d1b" stroke-width="5"/>')
    write("bars/water.svg", f'<path d="M24 34 H104 L94 112 H34 Z" fill="#4aa3df" {SW}/>'
          f'<path d="M24 34 C24 6 104 6 104 34" fill="none" {SW}/>')
    write("bars/energy.svg", f'<polygon points="74,8 26,72 60,72 50,120 104,50 70,50 84,8" fill="#ffd21f" {SW}/>')
    write("bars/clean.svg", f'<rect x="18" y="20" width="92" height="40" rx="12" fill="#b5651d" {SW}/>'
          + "".join(f'<path d="M{28 + i * 12} 60 V100" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>'
                    for i in range(7)))
    write("bars/mood.svg", f'<circle cx="64" cy="64" r="52" fill="#ffd43b" {SW}/>'
          f'<circle cx="46" cy="52" r="7" fill="{INK}"/><circle cx="82" cy="52" r="7" fill="{INK}"/>'
          f'<path d="M38 76 C50 100 78 100 90 76" fill="none" {SW}/>')


def ages():
    for gid, candles in (("3-4", 3), ("5-6", 5), ("7-9", 7), ("10-12", 10), ("13plus", 13)):
        cake = f'<rect x="14" y="70" width="100" height="44" rx="8" fill="#f4a6c0" {SW}/>'
        parts = []
        for i in range(candles):
            x = 20 + i * (88 / max(1, candles - 1)) if candles > 1 else 64
            parts.append(f'<rect x="{x - 3:.1f}" y="44" width="6" height="26" fill="#5dade2" stroke="{INK}" '
                         f'stroke-width="2"/><ellipse cx="{x:.1f}" cy="38" rx="4" ry="7" fill="#ff9f1c"/>')
        write(f"age/{gid}.svg", cake + "".join(parts))


def menu():
    write("menu/pause.svg", f'<rect x="26" y="18" width="28" height="92" rx="6" fill="#f5b041" {SW}/>'
          f'<rect x="74" y="18" width="28" height="92" rx="6" fill="#f5b041" {SW}/>')
    write("menu/continue.svg", f'<polygon points="36,18 108,64 36,110" fill="#2ecc71" {SW}/>')
    write("menu/switch_player.svg", f'<circle cx="40" cy="40" r="18" fill="#5dade2" {SW}/>'
          f'<path d="M12 104 C12 70 68 70 68 104 Z" fill="#5dade2" {SW}/>'
          f'<circle cx="88" cy="40" r="18" fill="#f5b041" {SW}/>'
          f'<path d="M60 104 C60 70 116 70 116 104 Z" fill="#f5b041" {SW}/>')
    write("menu/switch_horse.svg", f'<path d="M34 92 L42 56 C42 32 58 22 76 22 L82 14 L86 26 C98 34 102 48 98 60 L86 62 '
          f'C80 56 74 56 68 60 L74 92 Z" fill="#c98a4b" {SW}/><circle cx="82" cy="38" r="4" fill="{INK}"/>'
          f'<path d="M20 108 H104 M92 98 L106 108 L92 118 M32 98 L18 108 L32 118" fill="none" stroke="#ffffff" '
          f'stroke-width="7" stroke-linejoin="round" stroke-linecap="round"/>')
    write("menu/quit.svg", f'<rect x="30" y="12" width="68" height="104" rx="6" fill="#a0522d" {SW}/>'
          f'<circle cx="84" cy="66" r="6" fill="{INK}"/>')
    write("menu/end_ride.svg", f'<path d="M30 116 V12" {SW}/><path d="M30 14 H104 L90 36 L104 58 H30 Z" '
          f'fill="#e74c3c" {SW}/>')


def explain():
    # The gate with its lock, and a horseshoe-shaped way over an obstacle.
    write("explain/gate.svg", f'<path d="M10 40 H118 M10 70 H118 M10 100 H118 M18 20 V116 M110 20 V116" fill="none" stroke="{INK}" '
          f'stroke-width="16"/><path d="M10 40 H118 M10 70 H118 M10 100 H118 M18 20 V116 M110 20 V116" fill="none" '
          f'stroke="#c98a4b" stroke-width="8"/><path d="M50 62 V48 C50 30 78 30 78 48 V62" fill="none" {SW}/>'
          f'<rect x="40" y="60" width="48" height="40" rx="6" fill="#ffd21f" {SW}/><circle cx="64" cy="78" r="6" fill="{INK}"/>', 176)
    rail = "".join(f'<rect x="{34 + i * 15}" y="72" width="15" height="12" fill="{"#d63a2f" if i % 2 == 0 else "#ffffff"}"/>'
                   for i in range(4))
    write("explain/riding.svg", f'<path d="M10 116 H118" {SW}/>{rail}<rect x="34" y="72" width="60" height="12" fill="none" {SW}/>'
          f'<path d="M30 116 V58 M98 116 V58" {SW}/><path d="M12 92 C20 8 108 8 114 82 M100 70 L115 86 L124 66" fill="none" '
          f'stroke="#2e86de" stroke-width="8" stroke-linejoin="round" stroke-linecap="round"/>', 176)


def misc():
    write("app_icon.svg", f'<rect x="0" y="0" width="128" height="128" rx="24" fill="#6ab04c"/>'
          f'<path d="M30 112 L40 60 C40 30 60 14 84 14 L92 6 L96 20 C110 30 116 50 112 64 L96 68 '
          f'C90 60 80 58 72 64 L80 112 Z" fill="#8b5a2b" {SW}/><circle cx="92" cy="36" r="5" fill="{INK}"/>')
    write("gear.svg", f'<polygon points="{star_points(64, 64, 58, 44, 8)}" fill="#7f8c8d" {SW}/>'
          f'<circle cx="64" cy="64" r="16" fill="#ecf0f1" {SW}/>')
    write("speaker.svg", f'<polygon points="16,48 40,48 70,20 70,108 40,80 16,80" fill="#34495e" {SW}/>'
          f'<path d="M86 44 C96 56 96 72 86 84 M98 30 C118 50 118 78 98 98" fill="none" {SW}/>')
    write("star.svg", f'<polygon points="{star_points(64, 68, 56, 24)}" fill="#ffd21f" {SW}/>')
    write("star_empty.svg", f'<polygon points="{star_points(64, 68, 56, 24)}" fill="#ffffff" {SW}/>')
    write("helmet.svg", f'<path d="M14 84 C14 30 114 30 114 84 Z" fill="#2c3e50" {SW}/>'
          f'<path d="M14 84 H120" {SW}/>')


def places():
    write("places/stall.svg", f'<polygon points="64,10 120,54 8,54" fill="#c0392b" {SW}/>'
          f'<rect x="18" y="54" width="92" height="62" fill="#d35400" {SW}/><rect x="48" y="74" width="32" height="42" '
          f'fill="#6e2c00" {SW}/>')
    write("places/paddock.svg", f'<path d="M10 50 H118 M10 84 H118" {SW}/>'
          + "".join(f'<path d="M{16 + i * 32} 30 V112" {SW}/>' for i in range(4)))
    write("places/arena.svg", f'<rect x="10" y="30" width="108" height="76" rx="10" fill="#e5c07b" {SW}/>'
          f'<path d="M40 90 V60 M40 60 H88 M88 90 V60" stroke="#ffffff" stroke-width="7"/>')
    write("places/meadow.svg", f'<rect x="6" y="60" width="116" height="60" fill="#58b368" {SW}/>'
          f'<circle cx="96" cy="32" r="18" fill="#ffd21f" {SW}/><circle cx="34" cy="82" r="8" fill="#ffffff"/>'
          f'<circle cx="62" cy="98" r="8" fill="#ffffff"/>')


def care_and_food():
    write("care/brush.svg", f'<rect x="18" y="30" width="92" height="40" rx="12" fill="#b5651d" {SW}/>'
          + "".join(f'<path d="M{28 + i * 12} 70 V104" stroke="{INK}" stroke-width="6"/>' for i in range(7)))
    write("care/comb.svg", f'<rect x="12" y="24" width="104" height="28" rx="8" fill="#e67e22" {SW}/>'
          + "".join(f'<path d="M{22 + i * 12} 52 V108" stroke="{INK}" stroke-width="6"/>' for i in range(9)))
    write("care/hooves.svg", HORSESHOE.replace("#9aa3ad", "#7f8c8d"))
    write("care/water.svg", f'<path d="M24 34 H104 L94 112 H34 Z" fill="#4aa3df" {SW}/>')
    write("food/hay.svg", f'<rect x="14" y="38" width="100" height="62" rx="10" fill="#e8c35a" {SW}/>')
    write("food/oats.svg", f'<path d="M30 112 L40 40 H88 L98 112 Z" fill="#f5deb3" {SW}/>'
          f'<path d="M40 40 C50 24 78 24 88 40" fill="none" {SW}/>')
    write("food/carrot.svg", CARROT)
    write("food/apple.svg", APPLE)
    write("food/bread_crust.svg", f'<path d="M14 90 C14 40 114 40 114 90 Z" fill="#a0522d" {SW}/>')
    write("food/sugar_cube.svg", f'<rect x="28" y="28" width="72" height="72" rx="8" fill="#ffffff" {SW}/>')
    write("food/swede.svg", f'<circle cx="64" cy="72" r="40" fill="#c39bd3" {SW}/>'
          f'<path d="M64 32 L52 8 M64 32 L76 8" stroke="#3f8f2a" stroke-width="8" stroke-linecap="round"/>')


def awards():
    for tier, col in (("bronze", "#cd7f32"), ("silver", "#c0c0c0"), ("gold", "#ffd700")):
        write(f"awards/medal_{tier}.svg", f'<path d="M44 8 L64 50 L84 8" fill="none" stroke="#2e86de" '
              f'stroke-width="12"/><circle cx="64" cy="80" r="38" fill="{col}" {SW}/>')
    write("awards/rosette.svg", f'<polygon points="{star_points(64, 54, 48, 36, 12)}" fill="#3498db" {SW}/>'
          f'<circle cx="64" cy="54" r="20" fill="#ffffff" {SW}/><path d="M48 90 L40 124 M80 90 L88 124" {SW}/>')
    write("awards/trophy.svg", f'<path d="M34 14 H94 V44 C94 74 34 74 34 44 Z" fill="#ffd700" {SW}/>'
          f'<rect x="56" y="76" width="16" height="22" fill="#ffd700" {SW}/>'
          f'<rect x="36" y="98" width="56" height="16" fill="#8e5b2b" {SW}/>')


SKIN = {"light": "#f6d2b8", "medium": "#d9a066", "dark": "#7b4a2b"}
HAIR = {"blond": "#d9b877", "brown": "#7b4a12", "red": "#c0392b", "black": "#1b1b1b", "curly": "#4a2c12"}
FACES = [("face1", "light", "blond"), ("face2", "light", "brown"), ("face3", "light", "red"),
         ("face4", "medium", "black"), ("face5", "medium", "brown"), ("face6", "dark", "black"),
         ("face7", "dark", "curly"), ("face8", "light", "curly")]


def faces():
    for gender in ("boy", "girl"):
        for fid, skin, hair in FACES:
            h = HAIR[hair]
            long_hair = (f'<path d="M22 60 C18 110 40 118 40 118 L88 118 C88 118 110 110 106 60 Z" fill="{h}" {SW}/>'
                         if gender == "girl" else "")
            curls = "".join(f'<circle cx="{34 + i * 15}" cy="30" r="10" fill="{h}" {SW}/>' for i in range(5)) \
                if hair == "curly" else f'<path d="M26 56 C26 14 102 14 102 56 C88 40 40 40 26 56 Z" fill="{h}" {SW}/>'
            body = (long_hair + f'<circle cx="64" cy="66" r="40" fill="{SKIN[skin]}" {SW}/>' + curls
                    + f'<circle cx="50" cy="64" r="5" fill="{INK}"/><circle cx="78" cy="64" r="5" fill="{INK}"/>'
                    f'<path d="M50 84 C58 92 70 92 78 84" fill="none" stroke="{INK}" stroke-width="5" '
                    f'stroke-linecap="round"/>')
            write(f"faces/{gender}_{fid}.svg", body)


if __name__ == "__main__":
    for fn in (shapes, numbers, items, bars, ages, menu, explain, misc, places, care_and_food, awards, faces):
        fn()
    print("pictures written to", ROOT)
