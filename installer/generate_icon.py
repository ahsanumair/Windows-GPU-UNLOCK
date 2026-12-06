#!/usr/bin/env python3
"""
Generate a crisp multi-resolution Windows .ico icon and Inno Setup wizard
BMP banners using only the Python standard library (no Pillow required).
"""
import math
import os
import struct
import zlib
from pathlib import Path


def clamp(v, lo=0.0, hi=1.0):
    return lo if v < lo else (hi if v > hi else v)


def lerp(a, b, t):
    return a + (b - a) * t


def blend(dst, src):
    """Alpha-composite src (r,g,b,a) over dst (r,g,b,a), values 0..255."""
    sa = src[3] / 255.0
    da = dst[3] / 255.0
    out_a = sa + da * (1.0 - sa)
    if out_a <= 1e-6:
        return (0, 0, 0, 0)
    r = (src[0] * sa + dst[0] * da * (1.0 - sa)) / out_a
    g = (src[1] * sa + dst[1] * da * (1.0 - sa)) / out_a
    b = (src[2] * sa + dst[2] * da * (1.0 - sa)) / out_a
    return (int(round(r)), int(round(g)), int(round(b)), int(round(out_a * 255.0)))


def sd_rounded_box(px, py, bx, by, r):
    qx = abs(px) - bx + r
    qy = abs(py) - by + r
    return math.hypot(max(qx, 0.0), max(qy, 0.0)) + min(max(qx, qy), 0.0) - r


def sd_circle(px, py, cx, cy, r):
    return math.hypot(px - cx, py - cy) - r


def sd_ring(px, py, cx, cy, r, thickness):
    return abs(math.hypot(px - cx, py - cy) - r) - thickness


def render_icon_rgba(size):
    """Render a stylized GPU chip + unlocked padlock icon at size x size."""
    pixels = bytearray(size * size * 4)
    aa = 1.4 / size  # anti-aliasing feather in normalized [-1, 1] space

    for y in range(size):
        ny = ((y + 0.5) / size) * 2.0 - 1.0
        for x in range(size):
            nx = ((x + 0.5) / size) * 2.0 - 1.0

            col = (0, 0, 0, 0)

            # 1. Rounded dark slate tile background
            d_tile = sd_rounded_box(nx, ny, 0.90, 0.90, 0.24)
            if d_tile < aa:
                alpha = clamp((aa - d_tile) / (2.0 * aa))
                t = clamp((nx + ny + 2.0) / 4.0)
                bg_r = int(lerp(13, 28, t))
                bg_g = int(lerp(20, 42, t))
                bg_b = int(lerp(36, 62, t))
                col = blend(col, (bg_r, bg_g, bg_b, int(alpha * 255)))

                # Subtle emerald-teal border glow
                d_border = abs(d_tile + 0.03) - 0.025
                if d_border < aa:
                    ba = clamp((aa - d_border) / (2.0 * aa)) * 0.85
                    col = blend(col, (34, 211, 153, int(ba * 255)))

            # 2. GPU circuit pins radiating from inner chip frame
            pin_positions = (-0.36, -0.12, 0.12, 0.36)
            for p in pin_positions:
                # Left & right pins
                d_pl = sd_rounded_box(nx + 0.62, ny - p, 0.10, 0.032, 0.015)
                d_pr = sd_rounded_box(nx - 0.62, ny - p, 0.10, 0.032, 0.015)
                # Top & bottom pins
                d_pt = sd_rounded_box(nx - p, ny + 0.62, 0.032, 0.10, 0.015)
                d_pb = sd_rounded_box(nx - p, ny - 0.62, 0.032, 0.10, 0.015)
                d_pin = min(d_pl, d_pr, d_pt, d_pb)
                if d_pin < aa:
                    pa = clamp((aa - d_pin) / (2.0 * aa))
                    col = blend(col, (56, 189, 248, int(pa * 210)))

            # 3. Inner silicon die frame
            d_chip = sd_rounded_box(nx, ny, 0.50, 0.50, 0.11)
            if d_chip < aa:
                ca = clamp((aa - d_chip) / (2.0 * aa))
                col = blend(col, (15, 23, 42, int(ca * 245)))
                d_chip_edge = abs(d_chip + 0.02) - 0.022
                if d_chip_edge < aa:
                    ea = clamp((aa - d_chip_edge) / (2.0 * aa))
                    col = blend(col, (16, 185, 129, int(ea * 230)))

            # 4. Unlocked padlock shackle (open on the right side)
            # Shackle arc centered at (0.0, -0.14), radius 0.16, shifted slightly up/open
            sh_cx, sh_cy, sh_r, sh_t = 0.0, -0.16, 0.155, 0.042
            d_arc = sd_ring(nx, ny, sh_cx, sh_cy, sh_r, sh_t)
            # Keep upper half of arc, plus left vertical stem down to lock body
            in_upper = ny <= sh_cy + 0.01
            in_left_stem = (abs(nx - (sh_cx - sh_r)) <= sh_t + aa) and (sh_cy <= ny <= 0.06)
            # Right side opens slightly above lock body (unlocked!)
            in_right_stub = (abs(nx - (sh_cx + sh_r)) <= sh_t + aa) and (sh_cy <= ny <= -0.09)
            d_shackle = 10.0
            if in_upper:
                d_shackle = min(d_shackle, d_arc)
            if in_left_stem:
                d_shackle = min(d_shackle, sd_rounded_box(nx - (sh_cx - sh_r), ny - (-0.05), sh_t, 0.12, sh_t * 0.5))
            if in_right_stub:
                d_shackle = min(d_shackle, sd_rounded_box(nx - (sh_cx + sh_r), ny - (-0.125), sh_t, 0.045, sh_t * 0.5))
            if d_shackle < aa:
                sa = clamp((aa - d_shackle) / (2.0 * aa))
                col = blend(col, (110, 231, 183, int(sa * 255)))

            # 5. Padlock body (bright emerald gradient)
            d_body = sd_rounded_box(nx, ny - 0.16, 0.25, 0.18, 0.055)
            if d_body < aa:
                ba = clamp((aa - d_body) / (2.0 * aa))
                bt = clamp((ny - (-0.02)) / 0.36)
                lr = int(lerp(52, 16, bt))
                lg = int(lerp(211, 185, bt))
                lb = int(lerp(153, 129, bt))
                col = blend(col, (lr, lg, lb, int(ba * 255)))

                # Keyhole cutout
                d_kh_top = sd_circle(nx, ny, 0.0, 0.13, 0.052)
                d_kh_bot = sd_rounded_box(nx, ny - 0.20, 0.025, 0.055, 0.012)
                d_kh = min(d_kh_top, d_kh_bot)
                if d_kh < aa:
                    ka = clamp((aa - d_kh) / (2.0 * aa))
                    col = blend(col, (15, 23, 42, int(ka * 255)))

            idx = (y * size + x) * 4
            pixels[idx] = col[0]
            pixels[idx + 1] = col[1]
            pixels[idx + 2] = col[2]
            pixels[idx + 3] = col[3]

    return bytes(pixels)


def encode_png(width, height, rgba_bytes):
    """Encode raw RGBA bytes as a valid PNG image."""
    def png_chunk(chunk_type, data):
        chunk = chunk_type + data
        return struct.pack(">I", len(data)) + chunk + struct.pack(">I", zlib.crc32(chunk) & 0xFFFFFFFF)

    sig = b"\x89PNG\r\n\x1a\n"
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)  # filter type 0 (None)
        raw.extend(rgba_bytes[y * stride : (y + 1) * stride])
    compressed = zlib.compress(bytes(raw), 9)
    return sig + png_chunk(b"IHDR", ihdr) + png_chunk(b"IDAT", compressed) + png_chunk(b"IEND", b"")


def write_ico(path, sizes=(16, 32, 48, 64, 128, 256)):
    """Write a multi-resolution Windows .ico file using PNG-encoded frames."""
    images = []
    for s in sizes:
        rgba = render_icon_rgba(s)
        png_data = encode_png(s, s, rgba)
        images.append((s, png_data))

    header = struct.pack("<HHH", 0, 1, len(images))
    offset = 6 + 16 * len(images)
    entries = bytearray()
    payload = bytearray()

    for s, png_data in images:
        dim = 0 if s >= 256 else s
        entries.extend(struct.pack("<BBBBHHII", dim, dim, 0, 0, 1, 32, len(png_data), offset))
        payload.extend(png_data)
        offset += len(png_data)

    Path(path).write_bytes(header + bytes(entries) + bytes(payload))


def write_bmp_24(path, width, height, rgb_fn):
    """Write a 24-bit uncompressed Windows BMP (bottom-up rows, 4-byte padded)."""
    row_stride = (width * 3 + 3) & ~3
    pixel_size = row_stride * height
    file_size = 54 + pixel_size

    file_header = struct.pack("<2sIHHI", b"BM", file_size, 0, 0, 54)
    info_header = struct.pack(
        "<IIIHHIIIIII",
        40,
        width,
        height,
        1,
        24,
        0,
        pixel_size,
        2835,
        2835,
        0,
        0,
    )

    body = bytearray(pixel_size)
    for y in range(height):
        bmp_row = (height - 1 - y) * row_stride
        for x in range(width):
            r, g, b = rgb_fn(x, y, width, height)
            pos = bmp_row + x * 3
            body[pos] = b
            body[pos + 1] = g
            body[pos + 2] = r

    Path(path).write_bytes(file_header + info_header + bytes(body))


def generate_wizard_images(out_dir):
    """Generate Inno Setup WizardImageFile (164x314) and WizardSmallImageFile (55x58)."""
    # Pre-render 96x96 icon for sidebar and 44x44 icon for small banner
    icon_big_sz = 96
    icon_big = render_icon_rgba(icon_big_sz)
    icon_sm_sz = 44
    icon_sm = render_icon_rgba(icon_sm_sz)

    def sidebar_pixel(x, y, w, h):
        ty = y / max(h - 1, 1)
        tx = x / max(w - 1, 1)
        # Deep slate vertical gradient with subtle emerald glow at top-left
        r = lerp(11, 20, ty)
        g = lerp(18, 34, ty)
        b = lerp(34, 52, ty)

        # Subtle circuit grid lines
        if (x % 24 == 0) or (y % 24 == 0):
            r += 5
            g += 12
            b += 14

        # Subtle emerald radial glow behind icon
        dx = (x - w * 0.5) / 80.0
        dy = (y - 96.0) / 80.0
        glow = max(0.0, 1.0 - math.hypot(dx, dy))
        r += glow * 10
        g += glow * 45
        b += glow * 32

        # Bottom accent bar
        if y >= h - 6:
            r, g, b = 16, 185, 129

        base = (int(clamp(r / 255.0) * 255), int(clamp(g / 255.0) * 255), int(clamp(b / 255.0) * 255), 255)

        # Composite centered 96x96 icon at y=48..144
        ix = x - (w - icon_big_sz) // 2
        iy = y - 48
        if 0 <= ix < icon_big_sz and 0 <= iy < icon_big_sz:
            idx = (iy * icon_big_sz + ix) * 4
            src = (icon_big[idx], icon_big[idx + 1], icon_big[idx + 2], icon_big[idx + 3])
            base = blend(base, src)

        return (base[0], base[1], base[2])

    def small_pixel(x, y, w, h):
        base = (248, 250, 252, 255)
        ix = x - (w - icon_sm_sz) // 2
        iy = y - (h - icon_sm_sz) // 2
        if 0 <= ix < icon_sm_sz and 0 <= iy < icon_sm_sz:
            idx = (iy * icon_sm_sz + ix) * 4
            src = (icon_sm[idx], icon_sm[idx + 1], icon_sm[idx + 2], icon_sm[idx + 3])
            base = blend(base, src)
        return (base[0], base[1], base[2])

    write_bmp_24(out_dir / "wizard-sidebar.bmp", 164, 314, sidebar_pixel)
    write_bmp_24(out_dir / "wizard-small.bmp", 55, 58, small_pixel)


def main():
    out_dir = Path(__file__).resolve().parent / "assets"
    out_dir.mkdir(parents=True, exist_ok=True)
    ico_path = out_dir / "gpu-unlock.ico"
    write_ico(ico_path)
    generate_wizard_images(out_dir)
    print(f"Generated: {ico_path}")
    print(f"Generated: {out_dir / 'wizard-sidebar.bmp'}")
    print(f"Generated: {out_dir / 'wizard-small.bmp'}")


if __name__ == "__main__":
    main()
