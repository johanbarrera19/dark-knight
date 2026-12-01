"""Build the animated main-menu layers from the reference painting.

Everything is derived from ``Assets/Menu/imagen_menu.png``.  The painting is
never modified: the script only cuts button overlays out of it and creates
masks/glows used by the menu shaders and sprites.

The four menu buttons share one canonical gothic frame (taken from the JUGAR
crop so all of them look identical); each one keeps its own lettering, cut
from its own part of the painting and recoloured to a common silver.  The
hover glow is generated once from the same canonical frame, so every button
lights up with exactly the same intensity, colour and gem positions.
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MENU_DIR = os.path.join(ROOT, "Assets", "Menu")
BUTTON_DIR = os.path.join(MENU_DIR, "buttons")
SOURCE = os.path.join(MENU_DIR, "imagen_menu.png")

REF_W, REF_H = 1672, 941
VIEW_W, VIEW_H = 640, 360

# (crop rectangle in the reference, clickable bar rectangle in the reference,
#  output base file, lettering box in normalised crop coordinates)
BUTTONS = [
    {
        "id": "jugar",
        "crop": (1080, 484, 443, 99),
        "bar": (1120, 495, 390, 75),
        "base": "jugar_base.png",
        "hover": "jugar_hover.png",
        "text_box": (0.315, 0.685, 0.215, 0.590),
    },
    {
        "id": "continuar",
        "crop": (1087, 558, 429, 90),
        "bar": (1120, 570, 390, 68),
        "base": "continuar_base.png",
        "hover": "continuar_hover.png",
        "text_box": (0.245, 0.755, 0.280, 0.512),
    },
    {
        "id": "opciones",
        "crop": (1087, 624, 429, 88),
        "bar": (1120, 637, 390, 68),
        "base": "opciones_base.png",
        "hover": "opciones_hover.png",
        "text_box": (0.260, 0.740, 0.280, 0.515),
    },
    {
        "id": "salir",
        "crop": (1087, 691, 429, 88),
        "bar": (1120, 704, 390, 68),
        "base": "salir_base.png",
        "hover": "salir_hover.png",
        "text_box": (0.365, 0.635, 0.280, 0.515),
    },
]

# Every button is normalised to the same frame size (the JUGAR crop at 2x).
COMMON_SIZE = (339, 76)
# Gem centres on the canonical frame (fractions of the button width).
GLOW_DIAMONDS = [0.105, 0.885]
# Interior of the canonical frame that is levelled to a common dark tone.
FRAME_PANEL = (0.135, 0.865, 0.195, 0.575)
# Colour used for the rebuilt lettering, in the same silver family as the frame.
TEXT_COLOR = np.array([0.80, 0.79, 0.86], dtype=np.float32)

CAPE_POLYGON = [
    (500, 300), (470, 300), (430, 320), (390, 360), (330, 410),
    (270, 470), (210, 540), (150, 620), (100, 700), (65, 760),
    (55, 800), (75, 825), (110, 840), (150, 850), (190, 862),
    (240, 875), (290, 880), (340, 875), (390, 860), (440, 840),
    (480, 815), (505, 790), (515, 750), (518, 700), (515, 650),
    (512, 600), (508, 550), (503, 500), (498, 450), (493, 400),
]

FLAG_POLYGON = [
    (175, 125), (300, 135), (295, 230), (285, 300), (300, 350),
    (250, 340), (200, 360), (160, 330), (150, 250), (160, 180),
]

SWORD_CROP = (530, 580, 270, 250)
SWORD_POLYGON = [
    (565, 640), (600, 615), (625, 630), (775, 785), (760, 815),
    (735, 805), (555, 690),
]


def view_scale() -> float:
    return VIEW_W / REF_W


def output_size(rect: tuple[int, int, int, int], scale: float = 2.0) -> tuple[int, int]:
    return (
        max(1, int(round(rect[2] * view_scale() * scale))),
        max(1, int(round(rect[3] * view_scale() * scale))),
    )


def frame_mask(
    size: tuple[int, int],
    feather: int = 5,
    inset_x_frac: float = 0.012,
    inset_y_frac: float = 0.070,
) -> np.ndarray:
    """Mask that follows the ornate frame instead of tinting the whole photo."""
    w, h = size
    inset_x = max(2, int(round(w * inset_x_frac)))
    inset_y = max(4, int(round(h * inset_y_frac)))
    radius = max(6, min(16, (h - 2 * inset_y) // 2))
    mask = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle(
        [inset_x, inset_y, w - 1 - inset_x, h - 1 - inset_y],
        radius=radius,
        fill=255,
    )
    mask = mask.filter(ImageFilter.GaussianBlur(feather))
    return np.array(mask).astype(np.float32) / 255.0


def box_mask(size: tuple[int, int], box: tuple[float, float, float, float], feather: float = 2.0) -> np.ndarray:
    """Normalised (x0, x1, y0, y1) rectangle with soft edges."""
    w, h = size
    x0, x1, y0, y1 = box
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rectangle(
        [int(x0 * w), int(y0 * h), int(x1 * w) - 1, int(y1 * h) - 1],
        fill=255,
    )
    mask = mask.filter(ImageFilter.GaussianBlur(feather))
    return np.array(mask).astype(np.float32) / 255.0


def button_shape_mask(size: tuple[int, int], feather: int = 1) -> np.ndarray:
    """Elongated hexagon with the two diamond tips and the central finial.

    This follows the actual button silhouette instead of leaving a dark
    rectangular plate around it.
    """
    w, h = size
    mask = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(mask)
    draw.polygon(
        [
            (0.018 * w, 0.50 * h),
            (0.100 * w, 0.155 * h),
            (0.900 * w, 0.155 * h),
            (0.982 * w, 0.50 * h),
            (0.900 * w, 0.845 * h),
            (0.100 * w, 0.845 * h),
        ],
        fill=255,
    )
    draw.rounded_rectangle(
        [0.468 * w, 0.140 * h, 0.532 * w, 0.860 * h],
        radius=max(2, int(w * 0.012)),
        fill=255,
    )
    mask = mask.filter(ImageFilter.GaussianBlur(feather))
    return np.array(mask).astype(np.float32) / 255.0


def luminance(rgb: np.ndarray) -> np.ndarray:
    return 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]


def normalise_crop(rgb: np.ndarray, target_peak: float = 0.66) -> np.ndarray:
    """Bring every crop to the same highlight level so the four frames and
    letterings share one tone regardless of how lit they are in the painting."""
    peak = float(np.percentile(luminance(rgb), 99.0))
    if peak <= 1e-4:
        return rgb
    gain = float(np.clip(target_peak / peak, 0.70, 1.60))
    return np.clip(rgb * gain, 0.0, 1.0)


def tint_neutral(rgb: np.ndarray) -> np.ndarray:
    gray = luminance(rgb)
    gray = np.clip(gray * 0.72 + 0.012, 0.0, 1.0)
    return np.stack([gray * 0.94, gray * 0.94, gray * 1.02], axis=-1)


def ornament_glow(rgb: np.ndarray, size: tuple[int, int], diamonds: list[float]) -> np.ndarray:
    """Transparent energy that only follows the silver frame and the two
    diamond gems.  There is no rectangular fill behind it."""
    w, h = size
    lum = np.maximum(np.maximum(rgb[:, :, 0], rgb[:, :, 1]), rgb[:, :, 2])
    bounds = frame_mask(size, feather=3, inset_x_frac=0.004, inset_y_frac=0.020)
    lines = np.clip((lum - 0.34) / 0.34, 0.0, 1.0) * bounds
    # Do not let the light bleed into the ornament of the neighbouring button.
    vertical = ((np.arange(h) >= h * 0.10) & (np.arange(h) <= h * 0.89)).astype(np.float32)
    lines *= vertical[:, None]

    # Keep the light around the frame and diamonds, never inside the lettering.
    inner = Image.new("L", (w, h), 0)
    inner_draw = ImageDraw.Draw(inner)
    inner_draw.rounded_rectangle(
        [int(w * 0.16), int(h * 0.30), int(w * 0.84), int(h * 0.70)],
        radius=max(4, int(h * 0.18)),
        fill=255,
    )
    inner = inner.filter(ImageFilter.GaussianBlur(3))
    lines *= 1.0 - np.array(inner).astype(np.float32) / 255.0
    small = np.array(
        Image.fromarray((lines * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2))
    ).astype(np.float32) / 255.0
    wide = np.array(
        Image.fromarray((lines * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9))
    ).astype(np.float32) / 255.0
    glow = small * 0.95 + wide * 0.55

    yy, xx = np.mgrid[0:h, 0:w]
    for fraction in diamonds:
        cx = fraction * w
        cy = 0.5 * h
        dx = np.abs(xx - cx) / max(1.0, w * 0.060)
        dy = np.abs(yy - cy) / max(1.0, h * 0.260)
        diamond = np.clip(1.0 - (dx + dy), 0.0, 1.0) ** 1.4
        diamond_halo = np.array(
            Image.fromarray((diamond * 255).astype(np.uint8)).filter(
                ImageFilter.GaussianBlur(6)
            )
        ).astype(np.float32) / 255.0
        glow = np.maximum(glow, diamond * 1.15)
        glow += diamond_halo * 0.45

    out = np.zeros((h, w, 4), dtype=np.float32)
    out[:, :, 0] = 148.0 / 255.0
    out[:, :, 1] = 68.0 / 255.0
    out[:, :, 2] = 1.0
    out[:, :, 3] = np.clip(glow, 0.0, 1.0)
    return out


def load_crop(source: Image.Image, rect: tuple[int, int, int, int]) -> np.ndarray:
    x, y, w, h = rect
    crop = source.crop((x, y, x + w, y + h)).convert("RGB").resize(COMMON_SIZE, Image.LANCZOS)
    return normalise_crop(np.array(crop).astype(np.float32) / 255.0)


def clear_lettering(base: np.ndarray, box: tuple[float, float, float, float]) -> np.ndarray:
    """Fill the lettering box with the dark tone of its own row, then soften
    the seam so no rectangle or ghost text is left behind."""
    h, w = base.shape[:2]
    x0, x1 = int(box[0] * w), int(box[1] * w)
    y0, y1 = int(box[2] * h), int(box[3] * h)
    patched = base.copy()
    for y in range(y0, y1):
        left = base[y, int(0.12 * w):x0]
        right = base[y, x1:int(0.88 * w)]
        if len(left) == 0 or len(right) == 0:
            continue
        fill = np.median(np.concatenate([left, right], axis=0), axis=0)
        patched[y, x0:x1] = fill
    blend = box_mask((w, h), box, feather=2.5)[:, :, None]
    return base * (1.0 - blend) + patched * blend


def build_frame(source: Image.Image) -> np.ndarray:
    """Canonical frame shared by the four buttons: the JUGAR painting with its
    lettering removed and the interior levelled to one dark tone."""
    rgb = load_crop(source, BUTTONS[0]["crop"])
    base = tint_neutral(rgb)
    body = frame_mask(COMMON_SIZE, feather=2, inset_x_frac=0.004, inset_y_frac=0.020)
    base = base * (0.52 + 0.48 * body[:, :, None])

    panel = box_mask(COMMON_SIZE, FRAME_PANEL, feather=3)
    common_dark = np.array([0.030, 0.028, 0.040], dtype=np.float32)
    base = base * (1.0 - panel[:, :, None]) + common_dark * panel[:, :, None]
    return clear_lettering(base, BUTTONS[0]["text_box"])


def lettering(rgb: np.ndarray, box: tuple[float, float, float, float]) -> tuple[np.ndarray, np.ndarray]:
    """Recover the button's own lettering as a soft alpha mask."""
    lum = luminance(rgb)
    band = box_mask(COMMON_SIZE, box, feather=1)
    alpha = np.clip((lum - 0.22) / 0.28, 0.0, 1.0) * band
    alpha = np.array(
        Image.fromarray((alpha * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6))
    ).astype(np.float32) / 255.0
    halo = np.array(
        Image.fromarray((alpha * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))
    ).astype(np.float32) / 255.0
    return alpha, halo


def build_buttons(source: Image.Image, out_dir: str) -> None:
    os.makedirs(out_dir, exist_ok=True)
    frame = build_frame(source)
    shape = button_shape_mask(COMMON_SIZE, feather=1)

    # One glow, reused verbatim, so all four hover states are identical.
    canonical_rgb = load_crop(source, BUTTONS[0]["crop"])
    glow = ornament_glow(canonical_rgb, COMMON_SIZE, GLOW_DIAMONDS)
    glow_image = Image.fromarray((np.clip(glow, 0, 1) * 255).astype(np.uint8), "RGBA")

    for definition in BUTTONS:
        rgb = load_crop(source, definition["crop"])
        alpha, halo = lettering(rgb, definition["text_box"])

        out = frame.copy()
        out = out * (1.0 - halo[:, :, None] * 0.35) + TEXT_COLOR * (halo[:, :, None] * 0.35)
        out = out * (1.0 - alpha[:, :, None]) + TEXT_COLOR * alpha[:, :, None]
        Image.fromarray(
            np.dstack([np.clip(out, 0, 1) * 255, shape * 255]).astype(np.uint8), "RGBA"
        ).save(os.path.join(out_dir, definition["base"]))
        glow_image.save(os.path.join(out_dir, definition["hover"]))


def build_mask(name: str, polygon: list[tuple[int, int]], blur: float, out_dir: str) -> None:
    mask = Image.new("L", (REF_W, REF_H), 0)
    draw = ImageDraw.Draw(mask)
    draw.polygon(polygon, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(blur))
    mask.save(os.path.join(out_dir, name))


def build_sword(source: Image.Image, out_dir: str) -> None:
    x, y, w, h = SWORD_CROP
    crop = source.crop((x, y, x + w, y + h)).convert("RGBA")
    mask = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(mask)
    draw.polygon([(px - x, py - y) for px, py in SWORD_POLYGON], fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(4))
    arr = np.array(crop).astype(np.float32) / 255.0
    m = np.array(mask).astype(np.float32) / 255.0
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    purple = np.clip(((b - r) * 1.8 + (b - g) * 1.0), 0.0, 1.0)
    lum = np.maximum(np.maximum(r, g), b)
    highlight = np.clip((lum - 0.55) / 0.45, 0.0, 1.0)
    alpha = np.clip(m * (purple * 1.25 + highlight * 0.65), 0.0, 1.0)

    size = output_size(SWORD_CROP)
    core = Image.fromarray(
        np.dstack([arr[:, :, :3] * 255, alpha * 255]).astype(np.uint8), "RGBA"
    ).resize(size, Image.LANCZOS)
    core.save(os.path.join(out_dir, "sword_core.png"))

    aura_mask = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(18))
    aura = np.zeros((h, w, 4), np.uint8)
    aura[:, :, 0] = 105
    aura[:, :, 1] = 35
    aura[:, :, 2] = 255
    aura[:, :, 3] = np.array(aura_mask) * 0.65
    Image.fromarray(aura, "RGBA").resize(size, Image.LANCZOS).save(
        os.path.join(out_dir, "sword_aura.png")
    )


def main() -> None:
    out_dir = BUTTON_DIR
    menu_dir = MENU_DIR
    if len(sys.argv) > 2 and sys.argv[1] == "--out":
        # Preview mode: write every layer to an alternative folder.
        out_dir = os.path.join(sys.argv[2], "buttons")
        menu_dir = sys.argv[2]
    source = Image.open(SOURCE).convert("RGB")
    build_buttons(source, out_dir)
    build_mask("cape_mask.png", CAPE_POLYGON, 5.0, menu_dir)
    build_mask("flag_mask.png", FLAG_POLYGON, 3.0, menu_dir)
    build_sword(source, menu_dir)
    print("menu assets written to", menu_dir)


if __name__ == "__main__":
    main()
