"""Puts the screenshots of docs/screens into an iPhone 18 Pro frame and makes the pictures of docs/images.

The screenshots come from a simulator at 603 x 1311 pixels. The script replaces their status bar with 9:41, full signal and a full battery, as on Apple product pictures.
Output: hero.png and screens.png for the README, and one phone-<name>.png with a clear background for each screen.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SCREENS = ROOT / "docs" / "screens"
OUT = ROOT / "docs" / "images"
ICON = ROOT / "App" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon.png"
FONTS = Path("/usr/share/fonts/opentype/inter")

# Screen width in pixels of the drawing. The screenshots are scaled up 2 times, then every picture is scaled down, which smooths the edges.
W = 1206
# Proportions of an iPhone Pro with a 6.3 inch screen, in points: the screen is 402 wide, its corners have a radius of 55.
PT = W / 402
SCREEN_RADIUS = 55 * PT
BEZEL = 7 * PT
BAND = 5 * PT
ISLAND = (112 * PT, 34 * PT, 11 * PT)

# Colours of the aluminium frame: light edge, middle, dark edge.
FINISHES = {
    "orange": ((236, 150, 96), (196, 98, 48), (120, 52, 22)),
    "blue": ((92, 112, 150), (40, 56, 88), (18, 26, 44)),
    "silver": ((238, 238, 240), (186, 188, 194), (110, 112, 118)),
}

CAPTIONS = {
    "stage": ("Stage", "Songs, loop and channel strips"),
    "channel-strip": ("Channel strip", "Body, drive and delay on a guitar"),
    "drums": ("Drums", "Four kits for a MIDI drum pad"),
    "drum-editor": ("Drum editor", "Sound, level and tuning per pad"),
    "key-and-tempo": ("Key and tempo", "Scale, tap tempo and pedal"),
}


def font(weight, size):
    return ImageFont.truetype(str(FONTS / f"Inter-{weight}.otf"), int(size))


def rounded_mask(size, radius, inset=0):
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((inset, inset, size[0] - 1 - inset, size[1] - 1 - inset), radius, fill=255)
    return mask


def gradient(size, stops, angle=135):
    """Linear gradient across the image. stops is a list of (position 0 to 1, RGB colour)."""
    w, h = size
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    a = math.radians(angle)
    t = x * math.cos(a) + y * math.sin(a)
    t = (t - t.min()) / max(t.max() - t.min(), 1)
    positions = [p for p, _ in stops]
    channels = [np.interp(t, positions, [c[i] for _, c in stops]) for i in range(3)]
    return Image.fromarray(np.dstack(channels).astype(np.uint8), "RGB")


def clean_status_bar(screen):
    """Draws a status bar with 9:41, four signal bars, Wi-Fi and a full battery over the one of the simulator."""
    screen = screen.resize((W, screen.height * W // screen.width), Image.LANCZOS)
    background = screen.getpixel((40, 40))
    draw = ImageDraw.Draw(screen)
    draw.rectangle((0, 0, W, 180), fill=background)
    draw.text((220, 98), "9:41", font=font("SemiBold", 52), fill="white", anchor="mm")
    # Signal: four bars.
    for i in range(4):
        x = 836 + i * 18
        draw.rounded_rectangle((x, 112 - 12 - i * 7, x + 11, 112), 3, fill="white")
    # Wi-Fi: three arcs and a dot.
    cx, cy = 945, 114
    for r, colour in ((38, "white"), (29, background), (24, "white"), (15, background), (10, "white")):
        draw.pieslice((cx - r, cy - r, cx + r, cy + r), 225, 315, fill=colour)
    # Battery: frame, charge and the cap.
    draw.rounded_rectangle((990, 84, 1052, 113), 9, outline=(140, 140, 140), width=3)
    draw.rounded_rectangle((995, 89, 1047, 108), 5, fill="white")
    draw.rounded_rectangle((1055, 93, 1060, 104), 2, fill=(140, 140, 140))
    return screen


def phone(screen, finish):
    """Returns the phone with the screen as an RGBA image."""
    sw, sh = screen.size
    side = BEZEL + BAND
    button = 3 * PT
    w, h = int(sw + 2 * side), int(sh + 2 * side)
    radius = SCREEN_RADIUS + side
    out = Image.new("RGBA", (w + 2 * int(button), h), (0, 0, 0, 0))
    ox = int(button)
    light, mid, dark = FINISHES[finish]

    # Buttons. Left: Action button and volume. Right: side button and Camera Control.
    draw = ImageDraw.Draw(out)
    for x0, top, length in ((0, 0.20, 0.06), (0, 0.29, 0.10), (0, 0.41, 0.10), (1, 0.31, 0.15), (1, 0.62, 0.08)):
        x = 0 if x0 == 0 else ox + w - 2
        draw.rounded_rectangle((x, h * top, x + button + 2, h * (top + length)), button, fill=mid)

    body = gradient((w, h), [(0, light), (0.35, mid), (0.7, dark), (1, mid)])
    out.paste(body, (ox, 0), rounded_mask((w, h), radius))
    # Thin light line on the outer edge of the frame, and the black glass around the screen.
    edge = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(edge).rounded_rectangle((1, 1, w - 2, h - 2), radius, outline=light + (150,), width=3)
    out.alpha_composite(edge, (ox, 0))
    glass = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(glass).rounded_rectangle((BAND, BAND, w - 1 - BAND, h - 1 - BAND), radius - BAND, fill=(6, 6, 8, 255))
    out.alpha_composite(glass, (ox, 0))
    out.paste(screen.convert("RGB"), (ox + int(side), int(side)), rounded_mask(screen.size, SCREEN_RADIUS))

    # Dynamic Island.
    iw, ih, top = ISLAND
    x = ox + w / 2 - iw / 2
    ImageDraw.Draw(out).rounded_rectangle((x, side + top, x + iw, side + top + ih), ih / 2, fill=(0, 0, 0))

    # A soft reflection on the glass, from the top left corner.
    shine = gradient((w, h), [(0, (255, 255, 255)), (0.45, (0, 0, 0)), (1, (0, 0, 0))], angle=120).convert("L")
    shine = shine.point(lambda v: v * 0.10)
    glare = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    glare.putalpha(ImageChops.multiply(shine, rounded_mask((w, h), radius, BAND)))
    out.alpha_composite(glare, (ox, 0))
    return out


def perspective(image, turn):
    """Turns the phone around its vertical axis. A positive turn moves the right edge away: it gets shorter."""
    w, h = image.size
    squeeze = abs(turn) * h
    narrow = w * (1 - abs(turn) * 0.9)
    if turn > 0:
        quad = [(0, 0), (narrow, squeeze), (narrow, h - squeeze), (0, h)]
    else:
        quad = [(w - narrow, squeeze), (w, 0), (w, h), (w - narrow, h - squeeze)]
    source = [(0, 0), (w, 0), (w, h), (0, h)]
    rows = []
    for (x, y), (u, v) in zip(quad, source):
        rows.append([x, y, 1, 0, 0, 0, -u * x, -u * y])
        rows.append([0, 0, 0, x, y, 1, -v * x, -v * y])
    coefficients = np.linalg.solve(np.array(rows, float), np.array([c for p in source for c in p], float))
    return image.transform((w, h), Image.PERSPECTIVE, coefficients, Image.BICUBIC)


def shadow(image, blur, opacity, offset):
    alpha = image.getchannel("A").point(lambda v: v * opacity)
    pad = blur * 3
    canvas = Image.new("L", (image.width + 2 * pad, image.height + 2 * pad), 0)
    canvas.paste(alpha, (pad + offset[0], pad + offset[1]))
    canvas = canvas.filter(ImageFilter.GaussianBlur(blur))
    out = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    out.putalpha(canvas)
    return out, pad


def place(canvas, image, center, height, blur=40, opacity=0.6):
    image = image.resize((image.width * height // image.height, height), Image.LANCZOS)
    s, pad = shadow(image, blur, opacity, (0, height // 30))
    x, y = int(center[0] - image.width / 2), int(center[1] - image.height / 2)
    canvas.alpha_composite(s, (x - pad, y - pad))
    canvas.alpha_composite(image, (x, y))


def backdrop(size):
    """Dark background with an orange glow on the left and a cyan glow on the right, the colours of the first two inputs."""
    w, h = size
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    base = np.dstack([np.full((h, w), c, np.float32) for c in (10, 12, 17)])
    for (gx, gy, r), colour, strength in (((0.62, 0.55, 0.55), (255, 149, 0), 0.30), ((0.92, 0.35, 0.5), (0, 200, 220), 0.26)):
        d = np.sqrt((x / w - gx) ** 2 + ((y / h - gy) * h / w) ** 2) / r
        glow = np.clip(1 - d, 0, 1) ** 2 * strength
        base += glow[..., None] * (np.array(colour, np.float32) - base)
    return Image.fromarray(base.clip(0, 255).astype(np.uint8), "RGB").convert("RGBA")


def hero(screens):
    canvas = backdrop((2400, 1260))
    left = perspective(phone(screens["channel-strip"], "orange"), -0.06)
    right = perspective(phone(screens["drums"], "blue"), 0.06)
    place(canvas, left, (1390, 660), 1040)
    place(canvas, right, (2060, 660), 1040)
    place(canvas, phone(screens["stage"], "silver"), (1725, 640), 1160, blur=60, opacity=0.8)

    icon = Image.open(ICON).convert("RGBA").resize((168, 168), Image.LANCZOS)
    icon.putalpha(rounded_mask(icon.size, 38))
    canvas.alpha_composite(icon, (150, 330))
    draw = ImageDraw.Draw(canvas)
    draw.text((146, 540), "MobileLogicPro", font=font("Bold", 104), fill="white")
    lines = ["A live rig for voice, guitar and drums", "on one iPhone and a USB audio interface."]
    for i, line in enumerate(lines):
        draw.text((150, 690 + i * 58), line, font=font("Regular", 42), fill=(184, 188, 198))
    x = 150
    for label, colour in (("Pitch correction", (255, 149, 0)), ("Body", (0, 200, 220)), ("Looper", (52, 199, 89)), ("Drums", (255, 69, 58)), ("Pedal", (191, 90, 242))):
        f = font("SemiBold", 30)
        tw = draw.textlength(label, font=f)
        draw.rounded_rectangle((x, 850, x + tw + 48, 906), 28, fill=(255, 255, 255, 18), outline=colour + (200,), width=2)
        draw.text((x + 24, 878), label, font=f, fill=colour, anchor="lm")
        x += tw + 64
    return canvas


def lineup(screens):
    names = list(CAPTIONS)
    finishes = ["silver", "blue", "orange", "blue", "silver"]
    canvas = backdrop((2600, 1220))
    draw = ImageDraw.Draw(canvas)
    step = (2600 - 120) / len(names)
    for i, name in enumerate(names):
        cx = 60 + step * (i + 0.5)
        place(canvas, phone(screens[name], finishes[i]), (cx, 530), 940, blur=30, opacity=0.7)
        title, detail = CAPTIONS[name]
        draw.text((cx, 1065), title, font=font("SemiBold", 40), fill="white", anchor="mm")
        draw.text((cx, 1118), detail, font=font("Regular", 28), fill=(160, 164, 174), anchor="mm")
    return canvas


def main():
    OUT.mkdir(exist_ok=True)
    screens = {n: clean_status_bar(Image.open(SCREENS / f"{n}.png").convert("RGB")) for n in CAPTIONS}
    hero(screens).convert("RGB").resize((1600, 840), Image.LANCZOS).save(OUT / "hero.png", optimize=True)
    lineup(screens).convert("RGB").resize((1950, 915), Image.LANCZOS).save(OUT / "screens.png", optimize=True)
    for name, screen in screens.items():
        image = phone(screen, "silver")
        image.resize((image.width * 900 // image.height, 900), Image.LANCZOS).save(OUT / f"phone-{name}.png", optimize=True)


main()
