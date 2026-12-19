#!/usr/bin/env python3
"""Draw the file manager icons that NineIcons gets wrong or lacks.

Three groups. The first two come at 16 and 32 px, the two sizes NineIcons
itself ships:

  mimes/    document, binary, script, media, archive and application icons.
            NineIcons carries these names, but the artwork is from a modern
            set (a checkerboard page, an orange </>, a page with a pencil),
            and application-x-sharedlib is missing altogether.
  devices/  computer. NineIcons links that name to video-display, a flat black
            LCD monitor, which is what Thunar shows next to "Computer".
  emblems/  the three badges Thunar puts on files: symbolic link, read-only
            and unreadable. NineIcons has no emblems, so they came from
            Adwaita. 16 px only, the one size Adwaita has them in as well.

Everything follows the conventions of the pixel icons NineIcons does have
(drive-harddisk, user-trash): 1 px black outline, flat fills from the Platinum
grey ramp, and a hard #222222 drop shadow towards the bottom right. Nothing is
antialiased.

The 16 px icons are drawn by hand as character grids. Shrinking the 32 px
drawings does not work at that size: the 1 px outline falls between pixels
and disappears.

usage: mkiconsmime.py OUTDIR
writes OUTDIR/mimes/{16,32}/*.png, OUTDIR/devices/{16,32}/*.png and
OUTDIR/emblems/16/*.png
"""
import os
import sys

from PIL import Image, ImageDraw

CLEAR = (0, 0, 0, 0)
BLACK = (0, 0, 0, 255)
WHITE = (255, 255, 255, 255)
SHADOW = (34, 34, 34, 255)       # 222222
PALE = (238, 238, 238, 255)      # EEEEEE
SILVER = (221, 221, 221, 255)    # DDDDDD
LIGHT = (204, 204, 204, 255)     # CCCCCC
MID = (170, 170, 170, 255)       # AAAAAA
GREY = (136, 136, 136, 255)      # 888888
DARK = (85, 85, 85, 255)         # 555555
LAVENDER = (204, 204, 255, 255)  # CCCCFF
VIOLET = (153, 153, 255, 255)    # 9999FF
GREEN = (0, 187, 0, 255)         # 00BB00

LEGEND = {
    ".": CLEAR, "#": BLACK, "w": WHITE, "e": PALE, "d": SILVER, "l": LIGHT,
    "m": MID, "g": GREY, "k": DARK, "v": LAVENDER, "p": VIOLET, "n": GREEN,
}


# ----------------------------------------------------------------- helpers --

def with_shadow(img, offset):
    """Put a hard drop shadow behind the silhouette of img."""
    out = Image.new("RGBA", img.size, CLEAR)
    out.paste(Image.new("RGBA", img.size, SHADOW), (offset, offset),
              img.getchannel("A"))
    out.alpha_composite(img)
    return out


def from_grid(rows):
    size = len(rows)
    img = Image.new("RGBA", (size, size), CLEAR)
    px = img.load()
    for y, row in enumerate(rows):
        if len(row) != size:
            raise ValueError("row %d is %d wide, expected %d" % (y, len(row), size))
        for x, ch in enumerate(row):
            px[x, y] = LEGEND[ch]
    return img


def overlay(rows, patch, x0, y0):
    """Return rows with patch written at (x0, y0). A space leaves the cell."""
    out = [list(r) for r in rows]
    for dy, line in enumerate(patch):
        for dx, ch in enumerate(line):
            if ch != " ":
                out[y0 + dy][x0 + dx] = ch
    return ["".join(r) for r in out]


# ------------------------------------------------------------------- 16 px --

PAGE16 = [
    "..#######.......",
    "..#wwwww##......",
    "..#wwwww#l#.....",
    "..#wwwww#ll#....",
    "..#wwwww#####...",
    "..#wwwwwwwww#...",
    "..#wwwwwwwww#...",
    "..#wwwwwwwww#...",
    "..#wwwwwwwww#...",
    "..#wwwwwwwww#...",
    "..#wwwwwwwww#...",
    "..#wwwwwwwww#...",
    "..#wwwwwwwww#...",
    "..#wwwwwwwww#...",
    "..###########...",
    "................",
]

# Content hints for the page. Each is placed with its top left at (4, 6), the
# 7 x 7 area inside the page margins.
HINT16 = {
    "text-x-generic": [
        "ggggggg",
        "       ",
        "ggggggg",
        "       ",
        "ggggggg",
        "       ",
        "ggggg  ",
    ],
    "application-octet-stream": [
        "# ## # ",
        "       ",
        "## # ##",
        "       ",
        "# # ## ",
        "       ",
        "## ##  ",
    ],
    "text-html": [
        "       ",
        "       ",
        " #   # ",
        "#     #",
        " #   # ",
        "       ",
        "       ",
    ],
    "text-x-script": [
        "       ",
        "#      ",
        " #     ",
        "  #    ",
        " #     ",
        "#  ####",
        "       ",
    ],
    "image-x-generic": [
        "     ##",
        "     ##",
        "  #    ",
        " ###   ",
        "##### #",
        "#######",
        "#######",
    ],
    "audio-x-generic": [
        "   ### ",
        "   # ##",
        "   #  #",
        "   #   ",
        " ###   ",
        "####   ",
        " ##    ",
    ],
    "video-x-generic": [
        " #     ",
        " ###   ",
        " ##### ",
        " ######",
        " ##### ",
        " ###   ",
        " #     ",
    ],
    "application-pdf": [
        "#######",
        "#######",
        "#######",
        "       ",
        "ggggggg",
        "       ",
        "ggggg  ",
    ],
    "font-x-generic": [
        "   #   ",
        "  ###  ",
        "  # #  ",
        " ## ## ",
        " ##### ",
        "##   ##",
        "##   ##",
    ],
    "x-office-document": [
        "## gggg",
        "##     ",
        "## gggg",
        "       ",
        "ggggggg",
        "       ",
        "ggggg  ",
    ],
    "x-office-spreadsheet": [
        "#######",
        "#l#l#l#",
        "#######",
        "# # # #",
        "#######",
        "# # # #",
        "#######",
    ],
    "x-office-presentation": [
        "#######",
        "#     #",
        "# # # #",
        "# ### #",
        "#######",
        "   #   ",
        "  ###  ",
    ],
}

APPLICATION16 = [
    ".......#........",
    "......#w#.......",
    ".....#www#......",
    "....#wwwww#.....",
    "...#www#www#....",
    "..#www###www#...",
    ".#www##w##www#..",
    "#www##www##www#.",
    ".#www##w##www#..",
    "..#www###www#...",
    "...#www#www#....",
    "....#wwwww#.....",
    ".....#www#......",
    "......#w#.......",
    ".......#........",
    "................",
]

ARCHIVE16 = [
    "................",
    "......###.......",
    "....##lll##.....",
    "..##lllllll##...",
    ".#lllllllllll#..",
    ".###lllllll###..",
    ".#ww##lll##gg#..",
    ".#wwww###gggg#..",
    ".#wwwww#ggggg#..",
    ".#wwwww#ggggg#..",
    ".#wwwww#ggggg#..",
    ".#wwwww#ggggg#..",
    ".###www#ggg###..",
    "....##w#g##.....",
    "......###.......",
    "................",
]

COMPUTER16 = [
    "................",
    "...##########...",
    "..#wwwwwwwwwm#..",
    "..#w#######dm#..",
    "..#w#vvvvv#dm#..",
    "..#w#vvvvv#dm#..",
    "..#w#vvvvv#dm#..",
    "..#w#vvvvp#dm#..",
    "..#w#######dm#..",
    "..#wddddddddm#..",
    "..#wdnddkkkkm#..",
    "..#wmmmmmmmmm#..",
    "..############..",
    "...#mmmmmmmm#...",
    "...##########...",
    "................",
]


EMBLEM16 = {
    # Arrow pointing up and to the right, the way Mac OS marks an alias.
    "emblem-symbolic-link": [
        "................",
        ".############...",
        ".#wwwwwwwwww#...",
        ".#wwww#####w#...",
        ".#wwwwww###w#...",
        ".#wwwww####w#...",
        ".#wwww###w#w#...",
        ".#www###wwww#...",
        ".#ww###wwwww#...",
        ".#w###wwwwww#...",
        ".#ww#wwwwwww#...",
        ".#wwwwwwwwww#...",
        ".############...",
        "................",
        "................",
        "................",
    ],
    # Padlock.
    "emblem-readonly": [
        "................",
        ".############...",
        ".#wwwwwwwwww#...",
        ".#www####www#...",
        ".#ww##ww##ww#...",
        ".#ww#wwww#ww#...",
        ".#ww#wwww#ww#...",
        ".#w########w#...",
        ".#w########w#...",
        ".#w###ww###w#...",
        ".#w########w#...",
        ".#wwwwwwwwww#...",
        ".############...",
        "................",
        "................",
        "................",
    ],
    # Cross.
    "emblem-unreadable": [
        "................",
        ".############...",
        ".#wwwwwwwwww#...",
        ".#w##wwww##w#...",
        ".#w###ww###w#...",
        ".#ww######ww#...",
        ".#www####www#...",
        ".#www####www#...",
        ".#ww######ww#...",
        ".#w###ww###w#...",
        ".#w##wwww##w#...",
        ".#wwwwwwwwww#...",
        ".############...",
        "................",
        "................",
        "................",
    ],
}


def page16(name):
    return from_grid(overlay(PAGE16, HINT16[name], 4, 6))


# ------------------------------------------------------------------- 32 px --

SZ = 32
PAGE32 = [(5, 1), (19, 1), (25, 7), (25, 29), (5, 29)]
FOLD32 = [(19, 1), (25, 7), (19, 7)]


def canvas():
    img = Image.new("RGBA", (SZ, SZ), CLEAR)
    return img, ImageDraw.Draw(img)


def page(d):
    d.polygon(PAGE32, fill=WHITE, outline=BLACK)
    d.polygon(FOLD32, fill=LIGHT, outline=BLACK)


def bars(d, count, x0, x1, y0, step=4, colour=GREY):
    for i in range(count):
        d.rectangle((x0, y0 + i * step, x1, y0 + i * step + 1), fill=colour)


def doc_generic():
    img, d = canvas()
    page(d)
    bars(d, 3, 9, 21, 12)
    bars(d, 1, 9, 17, 24)
    return img


def doc_binary():
    """Page with broken black rules, for octet-stream and other raw data."""
    img, d = canvas()
    page(d)
    rows = (
        ((9, 11), (13, 17), (19, 21)),
        ((9, 13), (15, 16), (18, 21)),
        ((9, 10), (12, 15), (17, 21)),
        ((9, 12), (14, 18)),
    )
    for i, segments in enumerate(rows):
        y = 12 + i * 4
        for x0, x1 in segments:
            d.rectangle((x0, y, x1, y + 1), fill=BLACK)
    return img


def doc_html():
    img, d = canvas()
    page(d)
    d.line([(13, 14), (9, 19), (13, 24)], fill=BLACK, width=2)
    d.line([(18, 14), (22, 19), (18, 24)], fill=BLACK, width=2)
    return img


def doc_script():
    img, d = canvas()
    page(d)
    d.line([(10, 14), (14, 18), (10, 22)], fill=BLACK, width=2)
    d.rectangle((15, 21, 21, 22), fill=BLACK)
    return img


def doc_image():
    img, d = canvas()
    page(d)
    d.rectangle((9, 13, 21, 25), outline=BLACK, fill=WHITE)
    d.ellipse((11, 15, 14, 18), fill=BLACK)
    d.polygon([(10, 24), (15, 17), (20, 24)], fill=GREY)
    d.polygon([(14, 24), (18, 19), (21, 24)], fill=BLACK)
    return img


def doc_audio():
    img, d = canvas()
    page(d)
    d.rectangle((17, 12, 18, 23), fill=BLACK)
    d.polygon([(18, 12), (22, 14), (22, 17), (18, 15)], fill=BLACK)
    d.ellipse((12, 21, 19, 26), fill=BLACK)
    return img


def doc_video():
    img, d = canvas()
    page(d)
    d.rectangle((9, 13, 21, 25), outline=BLACK, fill=WHITE)
    for y in range(14, 25, 4):
        d.rectangle((10, y, 11, y + 1), fill=BLACK)
        d.rectangle((19, y, 20, y + 1), fill=BLACK)
    d.polygon([(13, 16), (18, 19), (13, 22)], fill=BLACK)
    return img


def doc_pdf():
    img, d = canvas()
    page(d)
    d.rectangle((9, 13, 21, 19), fill=BLACK)
    bars(d, 1, 9, 21, 22)
    bars(d, 1, 9, 17, 26)
    return img


def doc_font():
    img, d = canvas()
    page(d)
    d.polygon([(15, 12), (21, 26), (18, 26), (15, 17), (12, 26), (9, 26)], fill=BLACK)
    d.rectangle((12, 21, 18, 22), fill=BLACK)
    return img


def doc_office():
    """Formatted document: a picture block with text running around it."""
    img, d = canvas()
    page(d)
    d.rectangle((9, 12, 13, 17), fill=BLACK)
    bars(d, 2, 15, 21, 12)
    bars(d, 1, 9, 21, 20)
    bars(d, 1, 9, 17, 24)
    return img


def doc_sheet():
    """Spreadsheet: a grid with a shaded header row."""
    img, d = canvas()
    page(d)
    d.rectangle((9, 12, 21, 24), fill=WHITE, outline=BLACK)
    d.rectangle((10, 13, 20, 15), fill=LIGHT)
    for x in (13, 17):
        d.line([(x, 12), (x, 24)], fill=BLACK)
    for y in (16, 20):
        d.line([(9, y), (21, y)], fill=BLACK)
    return img


def doc_slides():
    """Presentation: a projection screen on a stand, showing a bar chart."""
    img, d = canvas()
    page(d)
    d.rectangle((9, 12, 21, 21), fill=WHITE, outline=BLACK)
    d.rectangle((11, 17, 12, 19), fill=BLACK)
    d.rectangle((14, 15, 15, 19), fill=GREY)
    d.rectangle((17, 14, 18, 19), fill=BLACK)
    d.line([(15, 22), (15, 25)], fill=BLACK)
    d.line([(12, 26), (18, 26)], fill=BLACK)
    return img


def application():
    """Mac OS 9's generic application was a diamond, not a page."""
    img, d = canvas()
    d.polygon([(14, 1), (27, 14), (14, 27), (1, 14)], fill=WHITE, outline=BLACK)
    d.polygon([(14, 6), (22, 14), (14, 22), (6, 14)], fill=BLACK)
    d.polygon([(14, 10), (18, 14), (14, 18), (10, 14)], fill=WHITE)
    return img


def archive():
    """A box, for archives and package data files."""
    img, d = canvas()
    d.polygon([(2, 8), (14, 2), (26, 8), (14, 14)], fill=LIGHT, outline=BLACK)
    d.polygon([(2, 8), (14, 14), (14, 27), (2, 21)], fill=WHITE, outline=BLACK)
    d.polygon([(26, 8), (14, 14), (14, 27), (26, 21)], fill=GREY, outline=BLACK)
    d.line([(8, 5), (20, 11)], fill=BLACK)
    return img


def computer():
    """A compact all-in-one desktop computer seen from the front."""
    img, d = canvas()
    # Case
    d.rectangle((5, 1, 25, 24), fill=SILVER, outline=BLACK)
    for x, y in ((5, 1), (25, 1)):
        img.putpixel((x, y), CLEAR)
    d.point([(6, 2), (24, 2)], fill=BLACK)
    d.line([(7, 2), (23, 2)], fill=WHITE)           # top highlight
    d.line([(6, 3), (6, 23)], fill=WHITE)           # left highlight
    d.line([(24, 3), (24, 23)], fill=MID)           # right shade
    d.line([(7, 23), (24, 23)], fill=MID)           # bottom shade
    # Screen, set into the case
    d.rectangle((8, 4, 22, 16), fill=BLACK)
    d.rectangle((9, 5, 21, 15), fill=LAVENDER)
    d.line([(21, 6), (21, 15)], fill=VIOLET)
    d.line([(10, 15), (21, 15)], fill=VIOLET)
    d.line([(9, 17), (22, 17)], fill=PALE)          # lip under the screen
    # Power light and floppy slot
    d.rectangle((9, 20, 10, 21), fill=GREEN)
    d.rectangle((15, 20, 22, 21), fill=DARK)
    d.line([(15, 20), (22, 20)], fill=BLACK)
    # Foot
    d.rectangle((7, 25, 23, 28), fill=MID, outline=BLACK)
    d.line([(8, 26), (22, 26)], fill=SILVER)
    return img


# ------------------------------------------------------------------- tables --

MIME_BASE = {
    "text-x-generic": (doc_generic, lambda: page16("text-x-generic")),
    "application-octet-stream": (doc_binary, lambda: page16("application-octet-stream")),
    "text-html": (doc_html, lambda: page16("text-html")),
    "text-x-script": (doc_script, lambda: page16("text-x-script")),
    "image-x-generic": (doc_image, lambda: page16("image-x-generic")),
    "audio-x-generic": (doc_audio, lambda: page16("audio-x-generic")),
    "video-x-generic": (doc_video, lambda: page16("video-x-generic")),
    "application-pdf": (doc_pdf, lambda: page16("application-pdf")),
    "font-x-generic": (doc_font, lambda: page16("font-x-generic")),
    "x-office-document": (doc_office, lambda: page16("x-office-document")),
    "x-office-spreadsheet": (doc_sheet, lambda: page16("x-office-spreadsheet")),
    "x-office-presentation": (doc_slides, lambda: page16("x-office-presentation")),
    "application-x-executable": (application, lambda: from_grid(APPLICATION16)),
    "package-x-generic": (archive, lambda: from_grid(ARCHIVE16)),
}

DEVICE_BASE = {
    "computer": (computer, lambda: from_grid(COMPUTER16)),
}

# Every other mime name that should land on one of the drawings above.
MIME_ALIASES = {
    # binary data
    "application-x-sharedlib": "application-octet-stream",
    "application-x-object": "application-octet-stream",
    "application-x-core": "application-octet-stream",
    "binary": "application-octet-stream",
    "unknown": "application-octet-stream",
    # Fallback names that only the inherited Adwaita theme had. Without them
    # 114 registered content types (application/cbor, application/fits and so
    # on) were drawn with Adwaita's application-x-generic.
    "application-x-generic": "application-octet-stream",
    "application-x-firmware": "application-octet-stream",
    "inode-symlink": "application-octet-stream",
    "application-certificate": "text-x-generic",
    "application-x-addon": "package-x-generic",
    "x-package-repository": "package-x-generic",
    # plain documents
    "empty": "text-x-generic",
    "gnome-fs-regular": "text-x-generic",
    "gtk-file": "text-x-generic",
    "text-plain": "text-x-generic",
    "text-x-preview": "text-x-generic",
    "document": "text-x-generic",
    "text": "text-x-generic",
    "txt": "text-x-generic",
    # markup and source
    "text-xml": "text-x-script",
    "application-xml": "text-x-script",
    "application-json": "text-x-script",
    "text-x-source": "text-x-script",
    "text-x-csrc": "text-x-script",
    "text-x-chdr": "text-x-script",
    "text-x-c++src": "text-x-script",
    "text-x-python": "text-x-script",
    "text-x-perl": "text-x-script",
    "text-x-ruby": "text-x-script",
    "text-x-java": "text-x-script",
    "text-x-shellscript": "text-x-script",
    "application-x-shellscript": "text-x-script",
    "application-x-javascript": "text-x-script",
    "text-x-javascript": "text-x-script",
    "text-css": "text-x-script",
    "text-x-css": "text-x-script",
    "html": "text-html",
    "text-html_alt": "text-html",
    "application-xhtml+xml": "text-html",
    # media
    "image": "image-x-generic",
    "image-png": "image-x-generic",
    "image-jpeg": "image-x-generic",
    "image-gif": "image-x-generic",
    "image-x-svg+xml": "image-x-generic",
    "audio": "audio-x-generic",
    "audio-mpeg": "audio-x-generic",
    "audio-x-wav": "audio-x-generic",
    "video": "video-x-generic",
    "video-x-matroska": "video-x-generic",
    # archives and packages
    "application-zip": "package-x-generic",
    "application-x-zip": "package-x-generic",
    "application-x-tar": "package-x-generic",
    "application-x-compressed-tar": "package-x-generic",
    "application-x-gzip": "package-x-generic",
    "application-x-bzip": "package-x-generic",
    "application-x-7z-compressed": "package-x-generic",
    "application-x-rar": "package-x-generic",
    "application-x-deb": "package-x-generic",
    "application-x-rpm": "package-x-generic",
    "application-x-archive": "package-x-generic",
    "archive": "package-x-generic",
    "package": "package-x-generic",
    "zip": "package-x-generic",
    "tar": "package-x-generic",
    # documents
    "application-postscript": "application-pdf",
    "gnome-mime-application-pdf": "application-pdf",
    "font": "font-x-generic",
    "font_truetype": "font-x-generic",
    "application-x-font-ttf": "font-x-generic",
    # Office documents and the rest of the modern artwork NineIcons carries
    # as real files. Everything that links to these names follows along.
    "office-document": "x-office-document",
    "x-office-document-template": "x-office-document",
    "application-msword": "x-office-document",
    "libreoffice-text": "x-office-document",
    "libreoffice-text-template": "x-office-document",
    "libreoffice-formula": "x-office-document",
    "application-epub+zip": "x-office-document",
    "application-x-fictionbook+xml": "x-office-document",
    "x-office-spreadsheet-template": "x-office-spreadsheet",
    "application-vnd.ms-excel": "x-office-spreadsheet",
    "application-vnd.ms-access": "x-office-spreadsheet",
    "application-vnd.oasis.opendocument.chart": "x-office-spreadsheet",
    "libreoffice-spreadsheet": "x-office-spreadsheet",
    "libreoffice-spreadsheet-template": "x-office-spreadsheet",
    "libreoffice-database": "x-office-spreadsheet",
    "office-database": "x-office-spreadsheet",
    "x-office-presentation-template": "x-office-presentation",
    "application-vnd.ms-powerpoint": "x-office-presentation",
    "libreoffice-presentation": "x-office-presentation",
    "libreoffice-presentation-template": "x-office-presentation",
    "x-office-drawing": "image-x-generic",
    "x-office-drawing-template": "image-x-generic",
    "libreoffice-drawing": "image-x-generic",
    "libreoffice-drawing-template": "image-x-generic",
    "application-illustrator": "image-x-generic",
    "image-vnd.adobe.photoshop": "image-x-generic",
    "image-x-xcf": "image-x-generic",
    "application-javascript": "text-x-script",
    "application-x-php": "text-x-script",
    "application-x-sln": "text-x-script",
    "text-x-lua": "text-x-script",
    "text-x-vala": "text-x-script",
    "internet-feed": "text-html",
    "authors": "text-x-generic",
    "text-x-authors": "text-x-generic",
    "text-x-readme": "text-x-generic",
    "text-x-install": "text-x-generic",
    "text-x-generic-template": "text-x-generic",
    "office-contact": "text-x-generic",
    "audio-x-playlist": "audio-x-generic",
    "audio-x-smart-playlist": "audio-x-generic",
    "media-audio": "audio-x-generic",
    "application-x-flash-video": "video-x-generic",
    "application-x-cd-image": "package-x-generic",
    "extension": "package-x-generic",
    "application-x-bittorrent": "application-octet-stream",
    "application-pgp": "application-octet-stream",
    "multipart-encrypted": "application-octet-stream",
    "model": "application-octet-stream",
    # Names NineIcons links out of mimes/ to application icons.
    "deb": "package-x-generic",
    "rpm": "package-x-generic",
    "gnome-mime-application-x-deb": "package-x-generic",
    "gnome-mime-application-x-rpm": "package-x-generic",
    "application-install": "package-x-generic",
    "application-x-python-bytecode": "application-octet-stream",
    "contents2": "text-x-generic",
    "x-office-calendar": "x-office-spreadsheet",
    "vcalendar": "x-office-spreadsheet",
    "gnome-mime-text-x-vcalendar": "x-office-spreadsheet",
    "stock_calendar": "x-office-spreadsheet",
    "plan": "x-office-spreadsheet",
    "openofficeorg3-database": "x-office-spreadsheet",
    "x-office-address-book": "x-office-document",
    "stock_addressbook": "x-office-document",
    "gnome-mime-text-x-vcard": "x-office-document",
    # Real files in mimes/16 only.
    "gnome-mime-image-x-psd": "image-x-generic",
    "text-x-changelog": "text-x-generic",
    "text-x-java-source": "text-x-script",
    # executables
    "exec": "application-x-executable",
    "gnome-fs-executable": "application-x-executable",
    "application-x-ms-dos-executable": "application-x-executable",
    "application-x-desktop": "application-x-executable",
}


EMBLEM_BASE = {name: (None, (lambda rows=rows: from_grid(rows)))
               for name, rows in EMBLEM16.items()}


def build(base, aliases):
    """Return {size: {name: image}} for one icon context."""
    out = {16: {}, 32: {}}
    for name, (draw32, draw16) in base.items():
        if draw32 is not None:
            out[32][name] = with_shadow(draw32(), 2)
        out[16][name] = with_shadow(draw16(), 1)
    for alias, target in aliases.items():
        for size in out:
            if target in out[size]:
                out[size][alias] = out[size][target].copy()
    return {size: icons for size, icons in out.items() if icons}


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    outdir = sys.argv[1]
    total = 0
    for context, base, aliases in (("mimes", MIME_BASE, MIME_ALIASES),
                                   ("devices", DEVICE_BASE, {}),
                                   ("emblems", EMBLEM_BASE, {})):
        for size, icons in build(base, aliases).items():
            dest = os.path.join(outdir, context, str(size))
            os.makedirs(dest, exist_ok=True)
            for name, img in sorted(icons.items()):
                if img.size != (size, size):
                    raise ValueError("%s is %s, expected %d" % (name, img.size, size))
                img.save(os.path.join(dest, name + ".png"))
                total += 1
    print("wrote %d icon files under %s" % (total, outdir))


if __name__ == "__main__":
    main()
