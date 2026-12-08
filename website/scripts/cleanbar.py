"""Replace a phone capture's real status bar with a clean one: 09:41, wifi, full signal and
a battery pill reading 100 (Samsung ignores Android demo mode, so the bar is painted over).
Icons are dark on a light screen and light on a dark one.

Two kinds of screen:
* Plain (the app's own background colour at the top): the app moves EXTRA px down under
  a band of its own top colour, so it keeps some breathing room below the new bar.
* Scene (a photo behind the status bar: a file named with "rain" or "birds"): nothing
  moves; the old icons are inpainted away so the photo carries on behind the new ones.

With --bare (what the website uses) there is no status bar at all: the old one is filled
with the app's top colour (or painted in from the photo) and the gesture handle is erased.

usage: uv run --with numpy --with pillow --with opencv-python-headless \
         python scripts/cleanbar.py [--bare] shots/device/x.png shots/ready/x.png
(1080x2400 capture from an S21, or with --bare a 1440x3040 one from a Pixel 4 XL in demo mode;
never run it on its own output)"""
import sys
from pathlib import Path
import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

BAR = 92  # status bar height in px on a 1080x2400 / 480dpi screen
EXTRA = 28  # extra band above the app (plain screens)
HANDLE = (351, 2372, 729, 2384)  # gesture handle pill: x0, y0, x1, y1
LEFT, RIGHT, MID = 64, 1016, 50  # time's left edge, battery's right edge, vertical centre
FONT = Path(__file__).resolve().parents[2] / "android/app/src/main/res/font/google_sans.ttf"
S = 4  # draw supersampled, then shrink for clean edges


def draw_bar(width):
    """An alpha mask (L) of the whole bar at width x BAR."""
    m = Image.new("L", (width * S, BAR * S), 0)
    d = ImageDraw.Draw(m)
    s = lambda *v: [round(x * S) for x in v]
    f = lambda px: ImageFont.truetype(str(FONT), px * S)

    # Google Sans ships here as Regular only: a thin stroke gives the clock its weight.
    d.text(s(LEFT, MID), "09:41", font=f(38), fill=255, anchor="lm", stroke_width=round(1.1 * S), stroke_fill=255)

    # battery: a filled pill with "100" cut out of it, and a small cap
    x = RIGHT
    bw, bh = 60, 30
    d.rounded_rectangle(s(x + 2, MID - 6, x + 6, MID + 6), radius=2 * S, fill=150)
    d.rounded_rectangle(s(x - bw, MID - bh / 2, x, MID + bh / 2), radius=11 * S, fill=255)
    d.text(s(x - bw / 2, MID + 0.5), "100", font=f(21), fill=0, anchor="mm", stroke_width=round(0.6 * S), stroke_fill=0)
    x -= bw + 20

    # signal: four rounded bars rising to the right
    bar_w, gap, tall = 7, 5, 28
    left = x - (4 * bar_w + 3 * gap)
    base = MID + tall / 2
    for i in range(4):
        h = tall * (0.4 + 0.2 * i)
        bx = left + i * (bar_w + gap)
        d.rounded_rectangle(s(bx, base - h, bx + bar_w, base), radius=2.5 * S, fill=255)
    x = left - 18

    # wifi: a fan of three bands with a filled tip, cut from solid wedges
    r, cx = 25, x - 25 * 0.72
    cy = MID + 12
    box = lambda rr: s(cx - rr, cy - rr, cx + rr, cy + rr)
    for rr, fill in ((r, 255), (r - 7, 0), (r - 11, 255), (r - 18, 0), (r - 22, 255)):
        d.pieslice(box(rr), 225, 315, fill=fill)
    return m.resize((width, BAR), Image.LANCZOS)


def handle_mask(h, w):
    m = Image.new("L", (w * S, h * S), 0)
    x0, y0, x1, y1 = HANDLE
    ImageDraw.Draw(m).rounded_rectangle([x0 * S, y0 * S, x1 * S, y1 * S], radius=(y1 - y0) / 2 * S, fill=255)
    return np.asarray(m.resize((w, h), Image.LANCZOS)).astype(np.float32)[..., None] / 255


def luma(rgb):
    return 0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]


# Where each phone draws its status bar icons (y0, y1, x0, x1) and its gesture handle
# (x0, y0, x1, y1), by capture size. --bare paints both away from the pixels around them.
PHONES = {
    (1080, 2400): dict(icons=[(10, BAR - 4, 30, 360), (10, BAR - 4, 740, 1062)], handle=HANDLE),  # S21
    (1440, 3040): dict(icons=[(20, 82, 55, 575), (20, 82, 920, 1375)], handle=(531, 2991, 908, 3004)),  # Pixel 4 XL
}


def erase_handle(a, handle=HANDLE):
    """Paint the gesture handle away from the pixels around it."""
    x0, y0, x1, y1 = handle
    mask = np.zeros(a.shape[:2], np.uint8)
    mask[y0 - 6: y1 + 6, x0 - 8: x1 + 8] = 255
    return cv2.inpaint(np.ascontiguousarray(a.astype(np.uint8)), mask, 7, cv2.INPAINT_TELEA).astype(np.float32)


def main():
    args = [x for x in sys.argv[1:] if not x.startswith("--")]
    bare = "--bare" in sys.argv  # no status bar and no gesture handle at all
    src, out = args[0], args[1]
    orig = np.asarray(Image.open(src).convert("RGB"))
    h, w = orig.shape[:2]
    row = orig[BAR + 2].astype(np.float32)
    scene = any(k in Path(src).stem for k in ("rain", "birds"))  # a photo behind the bar

    if bare:
        # The icons painted in from what is around them: the app's own colour on a plain
        # screen, the picture on one with art under the bar.
        phone = PHONES[(w, h)]
        mask = np.zeros((h, w), np.uint8)
        for y0, y1, x0, x1 in phone["icons"]:
            mask[y0:y1, x0:x1] = 255
        top = max(y1 for _, y1, _, _ in phone["icons"]) + 8
        a = orig.copy()
        a[:top] = cv2.inpaint(np.ascontiguousarray(orig[:top]), mask[:top], 9, cv2.INPAINT_TELEA)
        a = erase_handle(a.astype(np.float32), phone["handle"])
        Path(out).parent.mkdir(parents=True, exist_ok=True)
        Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(out)
        print(out, "bare")
        return

    if scene:
        # Erase the old icons: the clock and notification icons on the left, the system
        # icons on the right, each painted in from the photo around it.
        strip = orig[:BAR]
        mask = np.zeros(strip.shape[:2], np.uint8)
        mask[10:BAR - 4, 30:360] = 255
        mask[10:BAR - 4, 740:1062] = 255
        a = orig.copy()
        a[:BAR] = cv2.inpaint(np.ascontiguousarray(strip), mask, 9, cv2.INPAINT_TELEA)
        a = a.astype(np.float32)
        light_bg = luma(a[:BAR].reshape(-1, 3)).mean() > 140
    else:
        top = BAR + EXTRA
        a = np.empty_like(orig)
        a[top:] = orig[BAR: h - EXTRA]  # the app, moved down
        a[:top] = np.median(orig[BAR + 2], 0)  # a band of the app's own top colour
        # put the gesture handle back at the bottom, over the moved app
        hm = handle_mask(h, w)
        a = a * (1 - hm) + orig * hm
        light_bg = luma(row.mean(0)) > 140

    fg = (26, 23, 18) if light_bg else (250, 247, 240)
    mask = np.asarray(draw_bar(w)).astype(np.float32)[..., None] / 255
    a[:BAR] = a[:BAR] * (1 - mask) + np.array(fg, np.float32) * mask
    Path(out).parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(out)
    print(out, "scene" if scene else "plain", "light" if light_bg else "dark")


if __name__ == "__main__":
    main()
