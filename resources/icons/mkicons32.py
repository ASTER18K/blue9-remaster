#!/usr/bin/env python3
"""Draw the 32x32 session and power icons used by the Xfce logout dialog.

NineIcons ships these names as symlinks into actions/32, a directory that does
not exist in the theme, so xfsm-logout, xfsm-reboot and xfsm-shutdown resolve to
nothing and GTK paints its image-missing placeholder instead.

Classic Mac icons were 32x32, so these are drawn at that size natively rather
than scaled up from 16. Everything is drawn with aliased primitives to keep the
hard pixel edges of the Platinum look: 2 px black outline, white fill.
"""
import os
import sys
from PIL import Image, ImageDraw

SZ = 32
BLACK = (0, 0, 0, 255)
WHITE = (255, 255, 255, 255)
GREY = (136, 136, 136, 255)
CLEAR = (0, 0, 0, 0)


def canvas():
    img = Image.new("RGBA", (SZ, SZ), CLEAR)
    return img, ImageDraw.Draw(img)


def ring(d, box, width, fill=BLACK):
    """Aliased circle outline."""
    d.ellipse(box, outline=fill, width=width)


def shutdown():
    img, d = canvas()
    # Ring with a gap at the top, drawn as an arc so nothing has to be cut out.
    # PIL angles start at 3 o'clock and increase clockwise, so 300 -> 240 runs
    # the long way round and leaves the gap at 270, which is the top.
    d.arc((5, 8, 27, 30), start=300, end=240, fill=BLACK, width=3)
    d.rectangle((14, 4, 17, 17), fill=BLACK)
    return img


def reboot():
    img, d = canvas()
    # Ring open at the top right, with the head sitting on that opening.
    d.arc((5, 8, 27, 30), start=340, end=190, fill=BLACK, width=4)
    d.polygon([(21, 15), (31, 15), (26, 4)], fill=BLACK)
    return img


def logout():
    img, d = canvas()
    # Door
    d.rectangle((3, 3, 16, 28), outline=BLACK, width=2, fill=WHITE)
    d.rectangle((5, 5, 14, 26), outline=BLACK, width=1)
    d.ellipse((11, 14, 13, 17), fill=BLACK)
    # Arrow leaving the door
    d.rectangle((17, 14, 26, 17), fill=BLACK)
    d.polygon([(24, 10), (31, 15), (24, 21)], fill=BLACK)
    return img


def crescent(img=None, d=None, cx=16, cy=16, r=12, cut=6):
    if img is None:
        img, d = canvas()
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=BLACK)
    d.ellipse((cx - r + cut + 1, cy - r + 1, cx + r + cut + 1, cy + r - 1), fill=CLEAR)
    return img, d


def suspend():
    img, d = crescent()
    return img


def zed(d, x, y, w, h, t):
    """A blocky Z, width and height given separately so it stays upright.
    A single square Z reads as a diagonal smear at this size."""
    d.polygon([
        (x, y), (x + w, y), (x + w, y + t),
        (x + t, y + h - t), (x + w, y + h - t), (x + w, y + h),
        (x, y + h), (x, y + h - t),
        (x + w - t, y + t), (x, y + t),
    ], fill=BLACK)


def hibernate():
    img, d = canvas()
    zed(d, 2, 17, 10, 13, 3)
    zed(d, 14, 9, 8, 10, 3)
    zed(d, 23, 3, 6, 7, 2)
    return img


def hybrid_sleep():
    img, d = crescent(cx=12, cy=19, r=11, cut=6)
    zed(d, 18, 10, 7, 9, 2)
    zed(d, 25, 2, 6, 7, 2)
    return img


def person(d, cx, top, scale=1.0):
    hr = int(4 * scale)
    d.ellipse((cx - hr, top, cx + hr, top + hr * 2), fill=BLACK)
    bw = int(8 * scale)
    bh = int(9 * scale)
    d.pieslice((cx - bw, top + hr * 2 + 1, cx + bw, top + hr * 2 + 1 + bh * 2),
               start=180, end=360, fill=BLACK)


def switch_user():
    img, d = canvas()
    person(d, 11, 6, 1.0)
    person(d, 22, 11, 0.8)
    return img


def lock_screen():
    img, d = canvas()
    # Shackle
    d.arc((9, 3, 23, 19), start=180, end=360, fill=BLACK, width=3)
    d.rectangle((9, 11, 11, 16), fill=BLACK)
    d.rectangle((21, 11, 23, 16), fill=BLACK)
    # Body
    d.rectangle((5, 15, 27, 29), outline=BLACK, width=2, fill=WHITE)
    d.ellipse((14, 19, 19, 24), fill=BLACK)
    d.rectangle((15, 22, 17, 27), fill=BLACK)
    return img


ICONS = {
    "system-shutdown": shutdown,
    "system-reboot": reboot,
    "system-log-out": logout,
    "system-suspend": suspend,
    "system-hibernate": hibernate,
    "system-suspend-hibernate": hybrid_sleep,
    "system-switch-user": switch_user,
    "system-lock-screen": lock_screen,
}

# Names the Xfce logout dialog looks up first, plus the legacy aliases that
# NineIcons already links to. All of them get a real file.
ALIASES = {
    "xfsm-shutdown": "system-shutdown",
    "xfsm-reboot": "system-reboot",
    "xfsm-logout": "system-log-out",
    "xfsm-suspend": "system-suspend",
    "xfsm-hibernate": "system-hibernate",
    "xfsm-hybrid-sleep": "system-suspend-hibernate",
    "xfsm-switch-user": "system-switch-user",
    "xfsm-lock": "system-lock-screen",
    "gnome-logout": "system-log-out",
    "gnome-shutdown": "system-shutdown",
    "gnome-session-reboot": "system-reboot",
    "gnome-session-suspend": "system-suspend",
    "gnome-session-hibernate": "system-hibernate",
    "gnome-session-logout": "system-log-out",
    "gnome-session-halt": "system-shutdown",
    "gnome-log-out": "system-log-out",
    "system-shut-down": "system-shutdown",
    "system-users": "system-switch-user",
    "application-exit": "system-log-out",
}

PALETTE_CHARS = {BLACK: "#", WHITE: "w", GREY: "g", CLEAR: "."}


def to_ascii(img):
    px = img.convert("RGBA").load()
    rows = []
    for y in range(SZ):
        row = []
        for x in range(SZ):
            p = px[x, y]
            if p[3] == 0:
                row.append(".")
            elif p[0] < 96:
                row.append("#")
            elif p[0] > 200:
                row.append("w")
            else:
                row.append("g")
        rows.append("".join(row))
    return rows


def build():
    out = {}
    for name, fn in ICONS.items():
        out[name] = fn()
    for alias, target in ALIASES.items():
        out[alias] = out[target].copy()
    return out


if __name__ == "__main__":
    outdir = sys.argv[1] if len(sys.argv) > 1 else "/tmp/icons32"
    os.makedirs(outdir, exist_ok=True)
    icons = build()
    for name, img in sorted(icons.items()):
        img.save(os.path.join(outdir, name + ".png"))
    print("wrote %d icons to %s" % (len(icons), outdir))
