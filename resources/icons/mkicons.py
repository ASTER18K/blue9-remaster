#!/usr/bin/env python3
"""Draw the Mac OS 9 / Platinum style status icons that NineIcons is missing.

Every icon is a 16x16 pixel grid written as text so it can be reviewed and
edited by hand. Legend:
    .  transparent
    #  black       #000000
    g  mid grey    #888888
    l  light grey  #CCCCCC
    w  the inside of a shape. It is drawn as Platinum grey with a white
       highlight under the top and left outline and a darker shade above the
       bottom and right outline. ACCENT below turns it yellow for some icons.

Mac OS 9 tray and Control Strip pictures were small colour icons, so the
drawings are shaded and the battery level, the screen of the monitor and the
warning signs carry colour.
"""
import os
import sys
from PIL import Image

PALETTE = {
    ".": (0, 0, 0, 0),
    "#": (0, 0, 0, 255),
    "W": (255, 255, 255, 255),
    "g": (136, 136, 136, 255),
    "l": (204, 204, 204, 255),
    "d": (221, 221, 221, 255),
    "a": (170, 170, 170, 255),
    "P": (204, 204, 255, 255),
    "S": (102, 102, 204, 255),
    "f": (255, 255, 153, 255),
    "Y": (255, 204, 0, 255),
    "O": (204, 153, 0, 255),
    "G": (0, 187, 0, 255),
    "H": (153, 255, 153, 255),
    "N": (0, 119, 0, 255),
    "R": (221, 0, 0, 255),
    "Q": (255, 102, 102, 255),
    "Z": (153, 0, 0, 255),
}
# shaded materials: (highlight, fill, shade)
MATERIAL = {
    "w": ("W", "d", "a"),
    "y": ("f", "Y", "O"),
    "v": ("P", "S", "S"),
}
# Icons whose inside is yellow instead of grey.
ACCENT = {
    "blue9-remaster-lock-small": "y",
    "blue9-remaster-key": "y",
    "blue9-remaster-warning": "y",
    "notification-symbolic": "y",
    "network-wired-symbolic": "v",
    "network-wired-disconnected-symbolic": "v",
    "network-offline-symbolic": "v",
}

# --------------------------------------------------------------- speaker ---
# Cone occupies columns 1..7. Waves are drawn on top per volume level.
SPEAKER = [
    "................",
    "................",
    "................",
    "......##........",
    ".....#w#........",
    "....#ww#........",
    "...#www#........",
    ".###www#........",
    ".#wwwww#........",
    ".#wwwww#........",
    ".###www#........",
    "...#www#........",
    "....#ww#........",
    ".....#w#........",
    "......##........",
    "................",
]

WAVE1 = [(9, 6), (10, 7), (10, 8), (9, 9)]
WAVE2 = [(11, 4), (12, 5), (12, 6), (12, 7), (12, 8), (12, 9), (11, 10)]
WAVE3 = [(13, 2), (14, 3), (14, 4), (14, 5), (14, 6), (14, 7),
         (14, 8), (14, 9), (14, 10), (14, 11), (13, 12)]
# Clean 5x5 cross so the muted state reads at 16 px.
MUTE_X = [(10, 5), (14, 5), (11, 6), (13, 6), (12, 7), (11, 8), (13, 8),
          (10, 9), (14, 9)]

# --------------------------------------------------------------- battery ---
# Body outline columns 1..12, terminal nub columns 13..14.
BATTERY = [
    "................",
    "................",
    "................",
    "................",
    ".############...",
    ".#wwwwwwwwww#...",
    ".#wwwwwwwwww#.##",
    ".#wwwwwwwwww#.##",
    ".#wwwwwwwwww#.##",
    ".#wwwwwwwwww#.##",
    ".#wwwwwwwwww#...",
    ".############...",
    "................",
    "................",
    "................",
    "................",
]
BATTERY_CELLS = list(range(2, 12))   # 10 fillable columns
BATTERY_ROWS = list(range(5, 11))    # 6 fillable rows

# A bolt drawn inside the battery body for the charging states.
# Charging states use a narrower body so the bolt can sit clear of the fill,
# on the right where the terminal nub normally is.
CHARGE_BATTERY = [
    "................",
    "................",
    "................",
    "................",
    ".##########.....",
    ".#wwwwwwww#.....",
    ".#wwwwwwww#.....",
    ".#wwwwwwww#.....",
    ".#wwwwwwww#.....",
    ".#wwwwwwww#.....",
    ".#wwwwwwww#.....",
    ".##########.....",
    "................",
    "................",
    "................",
    "................",
]
CHARGE_CELLS = list(range(2, 10))   # 8 fillable columns
CHARGE_ROWS = list(range(5, 11))

BOLT = [
    (15, 3),
    (14, 4), (15, 4),
    (13, 5), (14, 5),
    (12, 6), (13, 6), (14, 6), (15, 6),
    (13, 7), (14, 7), (15, 7),
    (12, 8), (13, 8),
    (12, 9), (13, 9),
    (12, 10),
]

# ---------------------------------------------------------------- others ---
GRIDS = {
    "ac-adapter-symbolic": [
        "................",
        "....##....##....",
        "....##....##....",
        "....##....##....",
        "..############..",
        "..#wwwwwwwwww#..",
        "..#wwwwwwwwww#..",
        "..#wwwwwwwwww#..",
        "...##########...",
        "....########....",
        "......####......",
        ".......##.......",
        ".......##.......",
        ".......##.......",
        "................",
        "................",
    ],
    "charging-symbolic": [
        "................",
        "..........##....",
        ".........##.....",
        "........##......",
        ".......##.......",
        "......##........",
        ".....########...",
        "....########....",
        "........##......",
        ".......##.......",
        "......##........",
        ".....##.........",
        "....##..........",
        "...##...........",
        "................",
        "................",
    ],
    "battery-missing-symbolic": [
        "................",
        "................",
        "................",
        "................",
        ".############...",
        ".#wwwwwwwwww#...",
        ".#w##wwww##w#.##",
        ".#ww##ww##ww#.##",
        ".#www####www#.##",
        ".#ww##ww##ww#.##",
        ".#w##wwww##w#...",
        ".############...",
        "................",
        "................",
        "................",
        "................",
    ],
    "battery-caution-symbolic": [
        "................",
        "................",
        "................",
        "................",
        ".############...",
        ".#wwww##wwww#...",
        ".#wwww##wwww#.##",
        ".#wwww##wwww#.##",
        ".#wwwwwwwwww#.##",
        ".#wwww##wwww#.##",
        ".#wwwwwwwwww#...",
        ".############...",
        "................",
        "................",
        "................",
        "................",
    ],
    # Control Strip modules. The tab is the Mac OS 9 grabber at the right end
    # of the strip; clicking it collapses the strip to the screen edge.
    "blue9-remaster-strip-tab": [
        "................",
        "................",
        "...##########...",
        "...#wwwwwwww#...",
        "...#w#w#w#ww#...",
        "...#w#w#w#ww#...",
        "...#w#w#w#ww#...",
        "...#w#w#w#ww#...",
        "...#w#w#w#ww#...",
        "...#w#w#w#ww#...",
        "...#w#w#w#ww#...",
        "...#wwwwwwww#...",
        "...##########...",
        "................",
        "................",
        "................",
    ],
    "blue9-remaster-strip-monitors": [
        "................",
        "..############..",
        "..#wwwwwwwwww#..",
        "..#w########w#..",
        "..#w#wwwwww#w#..",
        "..#w#wwwwww#w#..",
        "..#w#wwwwww#w#..",
        "..#w########w#..",
        "..#wwwwwwwwww#..",
        "..############..",
        ".....######.....",
        "....########....",
        "................",
        "................",
        "................",
        "................",
    ],
    "blue9-remaster-strip-sound": [
        "................",
        "................",
        "......##........",
        ".....#w#...#....",
        "....#ww#.#.#....",
        ".####ww#.#.#....",
        ".#wwwww#.#.#....",
        ".#wwwww#.#.#....",
        ".####ww#.#.#....",
        "....#ww#.#.#....",
        ".....#w#...#....",
        "......##........",
        "................",
        "................",
        "................",
        "................",
    ],
    # Extra faces needed to cover the names nm-applet asks for.
    "blue9-remaster-lock-small": [
        "................",
        "................",
        ".....######.....",
        "....#......#....",
        "....#......#....",
        "...##########...",
        "...#wwwwwwww#...",
        "...#www##www#...",
        "...#ww####ww#...",
        "...#www##www#...",
        "...#www##www#...",
        "...#wwwwwwww#...",
        "...##########...",
        "................",
        "................",
        "................",
    ],
    "blue9-remaster-wwan": [
        "................",
        "................",
        "..#..........#..",
        "...#........#...",
        "....#......#....",
        ".....#....#.....",
        ".......##.......",
        ".......##.......",
        ".......##.......",
        ".......##.......",
        ".......##.......",
        "......####......",
        ".....######.....",
        "....########....",
        "................",
        "................",
    ],
    "blue9-remaster-warning": [
        "................",
        ".......##.......",
        "......#ww#......",
        "......#ww#......",
        ".....#w##w#.....",
        ".....#w##w#.....",
        "....#ww##ww#....",
        "....#ww##ww#....",
        "...#wwwwwwww#...",
        "...#www##www#...",
        "..#wwwwwwwwww#..",
        "..#wwwwwwwwww#..",
        ".##############.",
        "................",
        "................",
        "................",
    ],
    "blue9-remaster-key": [
        "................",
        "................",
        "................",
        "...#####........",
        "..#wwwww#.......",
        "..#w###w#.......",
        "..#w#.#w#.......",
        "..#w###w#.......",
        "..#wwwww########",
        "...#####...#.#..",
        "...........#.#..",
        "...........#.#..",
        "................",
        "................",
        "................",
        "................",
    ],
    "notification-symbolic": [
        "................",
        ".......##.......",
        "......#ww#......",
        ".....#wwww#.....",
        ".....#wwww#.....",
        "....#wwwwww#....",
        "....#wwwwww#....",
        "...#wwwwwwww#...",
        "...#wwwwwwww#...",
        "..#wwwwwwwwww#..",
        "..############..",
        "................",
        "......####......",
        "......#ww#......",
        ".......##.......",
        "................",
    ],
    "network-wired-symbolic": [
        "................",
        ".#######........",
        ".#wwwww#........",
        ".#wwwww#........",
        ".#######........",
        "..#####.........",
        "...##...........",
        "...#########....",
        "...........#....",
        "...........#....",
        "........#######.",
        "........#wwwww#.",
        "........#wwwww#.",
        "........#######.",
        ".........#####..",
        "................",
    ],
    "network-wired-disconnected-symbolic": [
        "................",
        ".#######........",
        ".#wwwww#........",
        ".#wwwww#........",
        ".#######........",
        "..#####.........",
        "...##...........",
        "...####..###....",
        "...........#....",
        "...........#....",
        "........#######.",
        "........#wwwww#.",
        "........#wwwww#.",
        "........#######.",
        ".........#####..",
        "................",
    ],
    "network-offline-symbolic": [
        "................",
        ".#######......#.",
        ".#wwwww#.....##.",
        ".#wwwww#....##..",
        ".#######...##...",
        "..#####...##....",
        "...##....##.....",
        "...####.##......",
        ".......###......",
        "......##.#......",
        ".....##.#######.",
        "....##..#wwwww#.",
        "...##...#wwwww#.",
        "..##....#######.",
        "..#......#####..",
        "................",
    ],
}

# Wireless: a base dot with up to four arcs.
WIRELESS_BASE = [
    "................",
    "................",
    "................",
    "................",
    "................",
    "................",
    "................",
    "................",
    "................",
    "................",
    "................",
    "................",
    ".......##.......",
    "......####......",
    ".......##.......",
    "................",
]
WIRELESS_ARCS = [
    [(5, 10), (6, 9), (7, 9), (8, 9), (9, 9), (10, 10)],
    [(3, 8), (4, 7), (5, 6), (6, 6), (7, 6), (8, 6), (9, 6), (10, 6), (11, 7), (12, 8)],
    [(1, 6), (2, 5), (3, 4), (4, 3), (5, 3), (6, 3), (7, 3), (8, 3), (9, 3),
     (10, 3), (11, 3), (12, 4), (13, 5), (14, 6)],
]


def blank():
    return [list("." * 16) for _ in range(16)]


def from_rows(rows):
    return [list(r) for r in rows]


def put(grid, pts, ch="#"):
    for x, y in pts:
        if 0 <= x < 16 and 0 <= y < 16:
            grid[y][x] = ch
    return grid


def level_colours(level):
    """Fill of the battery: top row, middle rows, bottom row."""
    if level <= 10:
        return "Q", "R", "Z"
    if level <= 20:
        return "f", "Y", "O"
    return "H", "G", "N"


def fill_cell(grid, col, rows, level):
    top, mid, bottom = level_colours(level)
    for row in rows:
        grid[row][col] = top if row == rows[0] else bottom if row == rows[-1] else mid


def charging_battery(level):
    """Narrow battery body with the level fill, plus a solid bolt to its right.
    Keeping the bolt outside the body avoids it straddling the fill edge, which
    is unreadable at 16 px."""
    g = from_rows(CHARGE_BATTERY)
    cells = int(round(level / 100.0 * len(CHARGE_CELLS)))
    for i in range(cells):
        fill_cell(g, CHARGE_CELLS[i], CHARGE_ROWS, level)
    put(g, BOLT, "#")
    return g


def colour_of(grid, x, y):
    """Palette key for one cell. Materials are shaded from the outline next to them."""
    ch = grid[y][x]
    if ch not in MATERIAL:
        return ch
    hi, fill, shade = MATERIAL[ch]

    def outline(cx, cy):
        return 0 <= cx < 16 and 0 <= cy < 16 and grid[cy][cx] == "#"

    lit = outline(x - 1, y) or outline(x, y - 1)
    far = outline(x + 1, y) or outline(x, y + 1)
    if lit and not far:
        return hi
    if far and not lit:
        return shade
    return fill


def render(grid, path, scale=1):
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = img.load()
    for y in range(16):
        for x in range(16):
            px[x, y] = PALETTE[colour_of(grid, x, y)]
    if scale != 1:
        img = img.resize((16 * scale, 16 * scale), Image.NEAREST)
    img.save(path)


def build():
    out = {}

    # volume
    for name, waves in [
        ("audio-volume-muted-symbolic", None),
        ("audio-volume-low-symbolic", [WAVE1]),
        ("audio-volume-medium-symbolic", [WAVE1, WAVE2]),
        ("audio-volume-high-symbolic", [WAVE1, WAVE2, WAVE3]),
    ]:
        g = from_rows(SPEAKER)
        if waves is None:
            put(g, MUTE_X, "R")
        else:
            for w in waves:
                put(g, w)
        out[name] = g

    # battery levels
    for level in range(0, 101, 10):
        cells = round(level / 10.0)
        g = from_rows(BATTERY)
        for i in range(cells):
            fill_cell(g, BATTERY_CELLS[i], BATTERY_ROWS, level)
        out["battery-level-%d-symbolic" % level] = g

        if level < 100:
            out["battery-level-%d-charging-symbolic" % level] = charging_battery(level)

    out["battery-level-100-charged-symbolic"] = charging_battery(100)
    out["battery-low-symbolic"] = out["battery-level-10-symbolic"]
    out["battery-action-symbolic"] = GRIDS["battery-caution-symbolic"] \
        if isinstance(GRIDS["battery-caution-symbolic"], list) else None

    # wireless
    for name, n in [
        ("network-wireless-signal-none-symbolic", 0),
        ("network-wireless-signal-weak-symbolic", 1),
        ("network-wireless-signal-ok-symbolic", 2),
        ("network-wireless-signal-good-symbolic", 3),
        ("network-wireless-signal-excellent-symbolic", 3),
    ]:
        g = from_rows(WIRELESS_BASE)
        for i in range(n):
            put(g, WIRELESS_ARCS[i])
        out[name] = g

    for name, rows in GRIDS.items():
        g = from_rows(rows)
        if name in ACCENT:
            for row in g:
                for x, ch in enumerate(row):
                    if ch == "w":
                        row[x] = ACCENT[name]
        if name == "blue9-remaster-strip-monitors":
            # the screen inside the case
            for y in (4, 5, 6):
                for x in range(5, 11):
                    g[y][x] = "v"
            g[4][5] = "P"
        out[name] = g

    out["battery-action-symbolic"] = from_rows(GRIDS["battery-caution-symbolic"])
    return out


if __name__ == "__main__":
    outdir = sys.argv[1] if len(sys.argv) > 1 else "/tmp/icons"
    scale = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    os.makedirs(outdir, exist_ok=True)
    icons = build()
    for name, grid in sorted(icons.items()):
        render(grid, os.path.join(outdir, name + ".png"), scale)
    print("wrote %d icons to %s" % (len(icons), outdir))
