#!/usr/bin/env python3
"""
Pure-Python Organic 3D Asset Generator for Aetherblade Chronicles (v1.3.0).
Produces valid, smooth-shaded, UV-mapped, PBR-textured glTF 2.0 (.glb) models
for the hero, NPCs, all 6 enemy archetypes, all 3 bosses, and rich world props.
Zero external dependencies (stdlib only).
"""
import json, math, os, struct, zlib

OUT_DIR = "/data/user/0/ai.antigem/files/home/projects/aetherblade_chronicles/resources/models"


# ---------- Minimal PNG Encoder (stdlib zlib) ----------
def encode_png_rgba(w, h, pixels):
    """pixels: list of (r,g,b,a) floats in [0,1], row-major top-to-bottom."""
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        row_off = y * w
        for x in range(w):
            r, g, b, a = pixels[row_off + x]
            raw.append(max(0, min(255, int(r * 255.0))))
            raw.append(max(0, min(255, int(g * 255.0))))
            raw.append(max(0, min(255, int(b * 255.0))))
            raw.append(max(0, min(255, int(a * 255.0))))

    def chunk(tag, data):
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")


def hash2(x, y, seed=1):
    n = math.sin(x * 127.1 + y * 311.7 + seed * 74.7) * 43758.5453123
    return n - math.floor(n)


def smooth_noise(x, y, seed=1):
    ix, iy = math.floor(x), math.floor(y)
    fx, fy = x - ix, y - iy
    ux, uy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a = hash2(ix, iy, seed)
    b = hash2(ix + 1, iy, seed)
    c = hash2(ix, iy + 1, seed)
    d = hash2(ix + 1, iy + 1, seed)
    return (a * (1 - ux) + b * ux) * (1 - uy) + (c * (1 - ux) + d * ux) * uy


# ---------- Painted Texture Generators ----------
def tex_gradient(w, h, top_rgb, bot_rgb, accent_rgb=None, pattern="cloth", seed=1):
    px = []
    for y in range(h):
        v = y / max(1, h - 1)  # 0 = top of texture (top of mesh with flip_v=True)
        for x in range(w):
            u = x / max(1, w - 1)
            n = (smooth_noise(u * 10, v * 10, seed) - 0.5) * 0.14
            r = top_rgb[0] * (1 - v) + bot_rgb[0] * v + n
            g = top_rgb[1] * (1 - v) + bot_rgb[1] * v + n
            b = top_rgb[2] * (1 - v) + bot_rgb[2] * v + n
            if pattern == "cloth":
                fold = math.sin(u * math.tau * 7.0) * 0.06
                r += fold; g += fold; b += fold
                if accent_rgb and (v > 0.88 or v < 0.09):
                    r, g, b = accent_rgb
            elif pattern == "armor":
                band = 0.08 if abs((v * 5.0) % 1.0 - 0.5) > 0.44 else 0.0
                r += band; g += band; b += band
                if accent_rgb and (0.46 < v < 0.54 or v > 0.89 or (0.04 < v < 0.1)):
                    r, g, b = accent_rgb
            elif pattern == "moss":
                spot = smooth_noise(u * 7.5, v * 7.5, seed + 13)
                if spot > 0.58 and accent_rgb:
                    t = (spot - 0.58) / 0.42
                    r = r * (1 - t) + accent_rgb[0] * t
                    g = g * (1 - t) + accent_rgb[1] * t
                    b = b * (1 - t) + accent_rgb[2] * t
            elif pattern == "ice":
                facet = abs(math.sin((u * 6 + v * 4) * math.pi)) * 0.18
                r += facet; g += facet; b += facet
            elif pattern == "fur":
                streak = smooth_noise(u * 18, v * 5, seed + 5) * 0.18 - 0.09
                r += streak; g += streak; b += streak
            elif pattern == "wood":
                grain = math.sin(u * 26.0 + smooth_noise(u * 4, v * 8, seed) * 2.5) * 0.07
                plank = -0.11 if abs((u * 5.0) % 1.0) < 0.06 else 0.0
                r += grain + plank; g += grain * 0.8 + plank; b += grain * 0.6 + plank
            elif pattern == "stone":
                st = (smooth_noise(u * 14, v * 14, seed + 7) - 0.5) * 0.18
                seam = -0.14 if (abs((v * 6.0) % 1.0) < 0.06 or abs(((u * 3.0) + (0.5 if int(v * 6.0) % 2 else 0.0)) % 1.0) < 0.05) else 0.0
                r += st + seam; g += st + seam; b += st + seam
            elif pattern == "leaf":
                spot = smooth_noise(u * 12, v * 12, seed + 3)
                dapple = (spot - 0.5) * 0.28
                r += dapple * 0.7; g += dapple; b += dapple * 0.5
                if accent_rgb and spot > 0.68:
                    t = (spot - 0.68) / 0.32
                    r = r * (1 - t) + accent_rgb[0] * t
                    g = g * (1 - t) + accent_rgb[1] * t
                    b = b * (1 - t) + accent_rgb[2] * t
            px.append((max(0, min(1, r)), max(0, min(1, g)), max(0, min(1, b)), 1.0))
    return encode_png_rgba(w, h, px)


def tex_hero_face(w=128, h=128, skin=(0.94, 0.78, 0.64), eye_col=(0.22, 0.88, 1.0), hair=(0.14, 0.09, 0.08)):
    """
    UV layout matching add_ellipsoid(flip_v=True, u_front_plus_z=True):
      v = 0.0 -> TOP of crown (+Y)
      v = 1.0 -> BOTTOM of chin (-Y)
      u = 0.5 -> FRONT center (+Z)
      u = 0.0 / 1.0 -> BACK of head (-Z)
    """
    px = []
    for y in range(h):
        v = y / max(1, h - 1)
        for x in range(w):
            u = x / max(1, w - 1)
            r, g, b = skin
            shade = (smooth_noise(u * 8, v * 8, 9) - 0.5) * 0.04
            r += shade; g += shade; b += shade

            # Subtle jawline contour shadow near bottom of face
            if v > 0.78:
                t = (v - 0.78) / 0.22
                r *= (1.0 - t * 0.14); g *= (1.0 - t * 0.16); b *= (1.0 - t * 0.16)

            dist_front = abs(u - 0.5)
            # Soft layered fringe bangs across forehead + full hair on top, sides & back!
            bang_dip = 0.065 * max(0.0, math.cos((u - 0.5) * 28.0)) + 0.025 * math.sin(u * 54.0)
            is_hair = (
                v < 0.30
                or (v < 0.36 + bang_dip and dist_front < 0.23)
                or (dist_front > 0.21 and v < 0.78)
                or (dist_front > 0.29 and v < 0.90)
            )
            if is_hair:
                hl = 0.06 * math.sin(u * 70.0 + v * 14.0)
                r, g, b = hair[0] + hl, hair[1] + hl * 0.9, hair[2] + hl * 0.8
                # Subtle warm hair sheen across crown
                if 0.14 < v < 0.26 and dist_front < 0.28:
                    r += 0.07; g += 0.06; b += 0.05
            else:
                # Warm blush cheeks
                for cx in (0.39, 0.61):
                    d = math.hypot((u - cx) * 1.4, v - 0.62)
                    if d < 0.065:
                        t = (1.0 - d / 0.065) * 0.20
                        r = r * (1 - t) + 0.95 * t
                        g = g * (1 - t) + 0.46 * t
                        b = b * (1 - t) + 0.42 * t
                # Expressive stylized eyes (crisp sclera + glowing iris + pupil + glint)
                for ex in (0.43, 0.57):
                    dx = (u - ex) * 1.25
                    dy = (v - 0.535) * 1.45
                    ed = math.hypot(dx, dy)
                    if ed < 0.052:
                        r, g, b = (0.08, 0.09, 0.14)
                        if ed < 0.042:
                            r, g, b = (0.97, 0.98, 1.0)
                        if ed < 0.032:
                            r, g, b = eye_col
                        if ed < 0.016:
                            r, g, b = (0.05, 0.07, 0.14)
                        if math.hypot(u - (ex - 0.012), v - 0.518) < 0.011:
                            r, g, b = (1.0, 1.0, 1.0)
                    # Confident eyebrow
                    brow_tilt = (u - ex) * (-0.18 if ex < 0.5 else 0.18)
                    if abs(u - ex) < 0.044 and abs(v - 0.468 + brow_tilt) < 0.010:
                        r, g, b = hair
                # Subtle nose highlight + soft shadow
                if abs(u - 0.5) < 0.012 and 0.58 < v < 0.64:
                    r *= 0.87; g *= 0.85; b *= 0.85
                # Determined smile
                if abs(u - 0.5) < 0.040 and abs(v - 0.695 + (u - 0.5) * (u - 0.5) * 3.5) < 0.008:
                    r *= 0.68; g *= 0.54; b *= 0.52
            px.append((max(0, min(1, r)), max(0, min(1, g)), max(0, min(1, b)), 1.0))
    return encode_png_rgba(w, h, px)


def tex_book_spines(w=64, h=64):
    """Colorful fantasy book spines for cottage/hall bookshelf."""
    palette = [
        (0.68, 0.22, 0.22), (0.22, 0.42, 0.66), (0.24, 0.52, 0.34),
        (0.72, 0.54, 0.18), (0.48, 0.28, 0.58), (0.58, 0.32, 0.2),
    ]
    px = []
    for y in range(h):
        v = y / max(1, h - 1)
        for x in range(w):
            u = x / max(1, w - 1)
            idx = int(u * 8.0) % len(palette)
            r, g, b = palette[idx]
            edge = abs((u * 8.0) % 1.0 - 0.5) > 0.44
            if edge:
                r *= 0.55; g *= 0.55; b *= 0.55
            # Gold spine bands
            if (0.16 < v < 0.22) or (0.76 < v < 0.82):
                r, g, b = (0.86, 0.72, 0.32)
            n = (smooth_noise(u * 12, v * 12, 41) - 0.5) * 0.08
            px.append((max(0, min(1, r + n)), max(0, min(1, g + n)), max(0, min(1, b + n)), 1.0))
    return encode_png_rgba(w, h, px)


# ---------- Geometry Builder (Smooth Normals + Proper UVs) ----------
def vsub(a, b): return (a[0]-b[0], a[1]-b[1], a[2]-b[2])
def vcross(a, b): return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])
def vnorm(v):
    l = math.sqrt(v[0]*v[0] + v[1]*v[1] + v[2]*v[2])
    return (v[0]/l, v[1]/l, v[2]/l) if l > 1e-8 else (0.0, 1.0, 0.0)


class MeshBuilder:
    def __init__(self):
        self.pos = []
        self.nrm = []
        self.uv = []
        self.idx = []

    def add_loft(self, rings, closed_u=True, cap_bottom=True, cap_top=True, flip_v=True):
        """
        rings: list of rings ordered bottom -> top.
        With flip_v=True: v=0.0 maps to TOP ring (matches PNG y=0 top row in glTF/Godot!),
        v=1.0 maps to BOTTOM ring (matches PNG y=h-1 bottom row!).
        """
        n_r = len(rings)
        n_s = len(rings[0])
        base = len(self.pos)
        for ri, ring in enumerate(rings):
            t_r = ri / max(1, n_r - 1)
            v = (1.0 - t_r) if flip_v else t_r
            for si, p in enumerate(ring):
                u = si / n_s if closed_u else si / max(1, n_s - 1)
                self.pos.append(list(p))
                self.nrm.append([0.0, 0.0, 0.0])
                self.uv.append([u, v])

        for ri in range(n_r - 1):
            for si in range(n_s if closed_u else n_s - 1):
                sn = (si + 1) % n_s
                i0 = base + ri * n_s + si
                i1 = base + ri * n_s + sn
                i2 = base + (ri + 1) * n_s + sn
                i3 = base + (ri + 1) * n_s + si
                self.idx.extend([i0, i1, i2, i0, i2, i3])

        if cap_bottom and closed_u:
            cx = sum(p[0] for p in rings[0]) / n_s
            cy = sum(p[1] for p in rings[0]) / n_s
            cz = sum(p[2] for p in rings[0]) / n_s
            ci = len(self.pos)
            self.pos.append([cx, cy, cz]); self.nrm.append([0, -1, 0]); self.uv.append([0.5, 1.0 if flip_v else 0.0])
            for si in range(n_s):
                sn = (si + 1) % n_s
                self.idx.extend([ci, base + sn, base + si])

        if cap_top and closed_u:
            cx = sum(p[0] for p in rings[-1]) / n_s
            cy = sum(p[1] for p in rings[-1]) / n_s
            cz = sum(p[2] for p in rings[-1]) / n_s
            ci = len(self.pos)
            top_b = base + (n_r - 1) * n_s
            self.pos.append([cx, cy, cz]); self.nrm.append([0, 1, 0]); self.uv.append([0.5, 0.0 if flip_v else 1.0])
            for si in range(n_s):
                sn = (si + 1) % n_s
                self.idx.extend([ci, top_b + si, top_b + sn])

    def add_lathe(self, profile, segs=16, offset=(0, 0, 0), scale=(1, 1, 1), twist=0.0, u_front_plus_z=True):
        """profile: [(radius, y), ...] bottom to top."""
        rings = []
        ox, oy, oz = offset
        sx, sy, sz = scale
        a0 = -math.pi * 0.5 if u_front_plus_z else 0.0
        for ri, (rad, y) in enumerate(profile):
            ring = []
            for si in range(segs):
                a = a0 - (si / segs) * math.tau + twist * ri
                x = math.cos(a) * rad * sx + ox
                z = math.sin(a) * rad * sz + oz
                ring.append((x, y * sy + oy, z))
            rings.append(ring)
        self.add_loft(rings, closed_u=True, cap_bottom=True, cap_top=True, flip_v=True)

    def add_tube_path(self, points, radii, segs=10):
        rings = []
        n = len(points)
        for i in range(n):
            p = points[i]
            if i == 0:
                t = vsub(points[1], points[0])
            elif i == n - 1:
                t = vsub(points[-1], points[-2])
            else:
                t = vsub(points[i + 1], points[i - 1])
            t = vnorm(t)
            up = (0.0, 1.0, 0.0) if abs(t[1]) < 0.9 else (1.0, 0.0, 0.0)
            b1 = vnorm(vcross(t, up))
            b2 = vnorm(vcross(t, b1))
            rad = radii[i]
            ring = []
            for s in range(segs):
                a = -(s / segs) * math.tau
                ca, sa = math.cos(a) * rad, math.sin(a) * rad
                ring.append((p[0] + b1[0]*ca + b2[0]*sa, p[1] + b1[1]*ca + b2[1]*sa, p[2] + b1[2]*ca + b2[2]*sa))
            rings.append(ring)
        self.add_loft(rings, closed_u=True, cap_bottom=True, cap_top=True, flip_v=True)

    def add_ellipsoid(self, center, radii, stacks=12, segs=18, u_front_plus_z=True):
        """
        Smooth ellipsoid with UV seam at BACK (-Z), u=0.5 straight FORWARD (+Z),
        v=0.0 at TOP (+Y), v=1.0 at BOTTOM (-Y)!
        """
        cx, cy, cz = center
        rx, ry, rz = radii
        rings = []
        a0 = -math.pi * 0.5 if u_front_plus_z else 0.0
        for i in range(1, stacks):
            phi = (i / stacks) * math.pi  # small=bottom (-ry) -> pi=top (+ry)
            y = -math.cos(phi) * ry + cy
            sr = math.sin(phi)
            ring = []
            for s in range(segs):
                a = a0 - (s / segs) * math.tau
                ring.append((math.cos(a) * sr * rx + cx, y, math.sin(a) * sr * rz + cz))
            rings.append(ring)
        self.add_loft(rings, closed_u=True, cap_bottom=True, cap_top=True, flip_v=True)

    def add_box(self, center, size):
        """Clean outward-wound box with proper per-face UVs & sharp-ish look."""
        cx, cy, cz = center
        hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
        faces = [
            # (normal, 4 CCW corners)
            ((0, 0, 1),  [(cx-hx, cy-hy, cz+hz), (cx+hx, cy-hy, cz+hz), (cx+hx, cy+hy, cz+hz), (cx-hx, cy+hy, cz+hz)]),
            ((0, 0, -1), [(cx+hx, cy-hy, cz-hz), (cx-hx, cy-hy, cz-hz), (cx-hx, cy+hy, cz-hz), (cx+hx, cy+hy, cz-hz)]),
            ((1, 0, 0),  [(cx+hx, cy-hy, cz+hz), (cx+hx, cy-hy, cz-hz), (cx+hx, cy+hy, cz-hz), (cx+hx, cy+hy, cz+hz)]),
            ((-1, 0, 0), [(cx-hx, cy-hy, cz-hz), (cx-hx, cy-hy, cz+hz), (cx-hx, cy+hy, cz+hz), (cx-hx, cy+hy, cz-hz)]),
            ((0, 1, 0),  [(cx-hx, cy+hy, cz+hz), (cx+hx, cy+hy, cz+hz), (cx+hx, cy+hy, cz-hz), (cx-hx, cy+hy, cz-hz)]),
            ((0, -1, 0), [(cx-hx, cy-hy, cz-hz), (cx+hx, cy-hy, cz-hz), (cx+hx, cy-hy, cz+hz), (cx-hx, cy-hy, cz+hz)]),
        ]
        uvs = [(0, 1), (1, 1), (1, 0), (0, 0)]
        for nrm, corners in faces:
            b = len(self.pos)
            for p, uv in zip(corners, uvs):
                self.pos.append(list(p)); self.nrm.append(list(nrm)); self.uv.append(list(uv))
            self.idx.extend([b, b+1, b+2, b, b+2, b+3])

    def add_wing(self, side=1.0, span=1.35, height=0.72, thick=0.045, y_off=0.0, z_off=0.0):
        pts = [
            (side * 0.14, y_off + 0.18, z_off),
            (side * (span * 0.42), y_off + height * 0.72, z_off - 0.08),
            (side * (span * 0.82), y_off + height * 0.56, z_off - 0.16),
            (side * span, y_off + height * 0.15, z_off - 0.2),
            (side * (span * 0.72), y_off - height * 0.22, z_off - 0.14),
            (side * (span * 0.42), y_off - height * 0.08, z_off - 0.08),
            (side * 0.14, y_off - 0.22, z_off),
        ]
        root_f = (side * 0.22, y_off + 0.04, z_off + thick * 0.5)
        root_b = (side * 0.22, y_off + 0.04, z_off - thick * 0.5)
        rf_i = len(self.pos); self.pos.append(list(root_f)); self.nrm.append([0,0,1]); self.uv.append([0.1,0.5])
        rb_i = len(self.pos); self.pos.append(list(root_b)); self.nrm.append([0,0,-1]); self.uv.append([0.1,0.5])
        f_idx = []; b_idx = []
        for idx_p, p in enumerate(pts):
            u = idx_p / max(1, len(pts) - 1)
            f_idx.append(len(self.pos)); self.pos.append([p[0], p[1], p[2] + thick * 0.4]); self.nrm.append([0,0,1]); self.uv.append([u, 0.8])
            b_idx.append(len(self.pos)); self.pos.append([p[0], p[1], p[2] - thick * 0.4]); self.nrm.append([0,0,-1]); self.uv.append([u, 0.2])
        for k in range(len(pts) - 1):
            if side > 0:
                self.idx.extend([rf_i, f_idx[k+1], f_idx[k]])
                self.idx.extend([rb_i, b_idx[k], b_idx[k+1]])
            else:
                self.idx.extend([rf_i, f_idx[k], f_idx[k+1]])
                self.idx.extend([rb_i, b_idx[k+1], b_idx[k]])

    def add_arch_half(self, cx, cy, cz, r_in, r_out, depth, segs=12):
        """Semicircular stone arch spanning from -X to +X above cy."""
        hz = depth * 0.5
        for i in range(segs):
            t0 = i / segs
            t1 = (i + 1) / segs
            a0 = t0 * math.pi
            a1 = t1 * math.pi
            c0, s0 = math.cos(a0), math.sin(a0)
            c1, s1 = math.cos(a1), math.sin(a1)
            pi0f = (cx + c0*r_in, cy + s0*r_in, cz+hz)
            pi1f = (cx + c1*r_in, cy + s1*r_in, cz+hz)
            po0f = (cx + c0*r_out, cy + s0*r_out, cz+hz)
            po1f = (cx + c1*r_out, cy + s1*r_out, cz+hz)
            pi0b = (cx + c0*r_in, cy + s0*r_in, cz-hz)
            pi1b = (cx + c1*r_in, cy + s1*r_in, cz-hz)
            po0b = (cx + c0*r_out, cy + s0*r_out, cz-hz)
            po1b = (cx + c1*r_out, cy + s1*r_out, cz-hz)
            # front, back, outer, inner quads
            for quad in [
                (po0f, po1f, pi1f, pi0f),
                (pi0b, pi1b, po1b, po0b),
                (po0b, po1b, po1f, po0f),
                (pi0f, pi1f, pi1b, pi0b),
            ]:
                b = len(self.pos)
                for p, uv in zip(quad, [(t0,0), (t1,0), (t1,1), (t0,1)]):
                    self.pos.append(list(p)); self.nrm.append([0,0,1]); self.uv.append(list(uv))
                self.idx.extend([b, b+1, b+2, b, b+2, b+3])

    def compute_normals(self):
        nrms = [[0.0, 0.0, 0.0] for _ in self.pos]
        for i in range(0, len(self.idx), 3):
            a, b, c = self.idx[i], self.idx[i+1], self.idx[i+2]
            pa, pb, pc = self.pos[a], self.pos[b], self.pos[c]
            fn = vcross(vsub(pb, pa), vsub(pc, pa))
            for vi in (a, b, c):
                nrms[vi][0] += fn[0]; nrms[vi][1] += fn[1]; nrms[vi][2] += fn[2]
        for i, n in enumerate(nrms):
            self.nrm[i] = list(vnorm(n))


# ---------- Binary glTF 2.0 (.glb) Writer ----------
def write_glb(filename, primitives):
    blob = bytearray()
    buffer_views = []
    accessors = []
    images = []
    textures = []
    materials = []
    meshes = []
    nodes = []

    def pad4():
        while len(blob) % 4 != 0:
            blob.append(0)

    def add_bv(data_bytes, target=None):
        pad4()
        off = len(blob)
        blob.extend(data_bytes)
        bv = {"buffer": 0, "byteOffset": off, "byteLength": len(data_bytes)}
        if target is not None:
            bv["target"] = target
        buffer_views.append(bv)
        return len(buffer_views) - 1

    for pi, prim in enumerate(primitives):
        mb = prim["builder"]
        mb.compute_normals()
        pos_bytes = b"".join(struct.pack("<fff", *p) for p in mb.pos)
        nrm_bytes = b"".join(struct.pack("<fff", *n) for n in mb.nrm)
        uv_bytes = b"".join(struct.pack("<ff", *u) for u in mb.uv)
        idx_bytes = b"".join(struct.pack("<I", idx) for idx in mb.idx)
        xs = [p[0] for p in mb.pos]; ys = [p[1] for p in mb.pos]; zs = [p[2] for p in mb.pos]
        pos_acc = len(accessors)
        accessors.append({"bufferView": add_bv(pos_bytes, 34962), "componentType": 5126, "count": len(mb.pos), "type": "VEC3",
                          "min": [min(xs), min(ys), min(zs)], "max": [max(xs), max(ys), max(zs)]})
        nrm_acc = len(accessors)
        accessors.append({"bufferView": add_bv(nrm_bytes, 34962), "componentType": 5126, "count": len(mb.nrm), "type": "VEC3"})
        uv_acc = len(accessors)
        accessors.append({"bufferView": add_bv(uv_bytes, 34962), "componentType": 5126, "count": len(mb.uv), "type": "VEC2"})
        idx_acc = len(accessors)
        accessors.append({"bufferView": add_bv(idx_bytes, 34963), "componentType": 5125, "count": len(mb.idx), "type": "SCALAR"})

        img_bv = add_bv(prim["png_bytes"])
        img_i = len(images); images.append({"bufferView": img_bv, "mimeType": "image/png"})
        tex_i = len(textures); textures.append({"source": img_i})

        mat = {
            "name": f"mat_{pi}",
            "pbrMetallicRoughness": {
                "baseColorTexture": {"index": tex_i},
                "metallicFactor": prim.get("metallic", 0.05),
                "roughnessFactor": prim.get("roughness", 0.65),
            },
            "doubleSided": prim.get("double_sided", False)
        }
        if prim.get("emissive"):
            mat["emissiveFactor"] = list(prim["emissive"])
        mat_i = len(materials); materials.append(mat)
        mesh_i = len(meshes)
        meshes.append({"name": prim["name"], "primitives": [{"attributes": {"POSITION": pos_acc, "NORMAL": nrm_acc, "TEXCOORD_0": uv_acc}, "indices": idx_acc, "material": mat_i}]})
        nodes.append({"name": prim["name"], "mesh": mesh_i})

    pad4()
    gltf = {
        "asset": {"version": "2.0", "generator": "Aetherblade Organic Asset Generator v1.3"},
        "scene": 0,
        "scenes": [{"nodes": list(range(len(nodes)))}],
        "nodes": nodes, "meshes": meshes, "materials": materials,
        "textures": textures, "images": images, "accessors": accessors,
        "bufferViews": buffer_views, "buffers": [{"byteLength": len(blob)}]
    }
    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "
    total_len = 12 + 8 + len(json_bytes) + 8 + len(blob)
    header = struct.pack("<III", 0x46546C67, 2, total_len)
    j_chunk = struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
    b_chunk = struct.pack("<II", len(blob), 0x004E4942) + bytes(blob)
    with open(os.path.join(OUT_DIR, filename), "wb") as f:
        f.write(header + j_chunk + b_chunk)
    print(f"  wrote {filename:24s} ({total_len/1024:6.1f} KB, {sum(len(p['builder'].idx)//3 for p in primitives):4d} tris)")


# ---------- Asset Builders ----------
def build_all():
    os.makedirs(OUT_DIR, exist_ok=True)
    print("=== Generating Organic Sculpted .glb 3D Models (v1.3.0) ===")

    # 1. Hero Torso (contoured tunic + flared armored skirt + layered pauldrons + chest trim)
    ht = MeshBuilder()
    ht.add_lathe([(0.32, -0.14), (0.28, 0.04), (0.23, 0.16), (0.26, 0.34), (0.31, 0.50), (0.25, 0.59), (0.14, 0.65)], segs=18, scale=(1.06, 1.0, 0.74))
    ht.add_ellipsoid((-0.32, 0.50, 0.0), (0.165, 0.115, 0.175), 8, 12)
    ht.add_ellipsoid(( 0.32, 0.50, 0.0), (0.165, 0.115, 0.175), 8, 12)
    ht_tex = tex_gradient(64, 64, (0.16, 0.40, 0.58), (0.09, 0.21, 0.34), (0.88, 0.74, 0.30), "armor", 1)
    write_glb("hero_torso.glb", [{"name": "HeroTorso", "builder": ht, "png_bytes": ht_tex, "metallic": 0.24, "roughness": 0.46}])

    # 2. Hero Head (FIXED UV top-down + face straight along +Z + FULL connected layered crown hair!)
    hh = MeshBuilder()
    hh.add_ellipsoid((0, 0.0, 0), (0.22, 0.24, 0.21), stacks=14, segs=22, u_front_plus_z=True)
    hh_hair = MeshBuilder()
    # Solid hugging hair skull-cap over top & back so ZERO bald spots or floating gaps!
    hh_hair.add_ellipsoid((0, 0.075, -0.025), (0.235, 0.195, 0.225), stacks=10, segs=18)
    hh_hair.add_ellipsoid((0, -0.03, -0.105), (0.215, 0.18, 0.165), stacks=8, segs=14)
    # Sculpted swept anime hair locks anchored DEEP inside the crown!
    locks = [
        # (start, mid, tip, r0, r1, r2)
        (( 0.0,   0.19, -0.02), ( 0.0,   0.26, -0.16), ( 0.0,   0.20, -0.32), 0.10, 0.08, 0.02),
        ((-0.11,  0.17, -0.03), (-0.15,  0.23, -0.17), (-0.19,  0.16, -0.30), 0.09, 0.07, 0.02),
        (( 0.11,  0.17, -0.03), ( 0.15,  0.23, -0.17), ( 0.19,  0.16, -0.30), 0.09, 0.07, 0.02),
        ((-0.18,  0.09,  0.02), (-0.23,  0.08, -0.10), (-0.25, -0.02, -0.22), 0.08, 0.06, 0.02),
        (( 0.18,  0.09,  0.02), ( 0.23,  0.08, -0.10), ( 0.25, -0.02, -0.22), 0.08, 0.06, 0.02),
        # Swept forehead side-bang framing the face cleanly
        ((-0.12,  0.18,  0.09), (-0.17,  0.14,  0.16), (-0.14,  0.06,  0.20), 0.065, 0.048, 0.018),
        (( 0.12,  0.18,  0.09), ( 0.17,  0.14,  0.16), ( 0.14,  0.06,  0.20), 0.065, 0.048, 0.018),
    ]
    for p0, p1, p2, r0, r1, r2 in locks:
        hh_hair.add_tube_path([p0, p1, p2], [r0, r1, r2], segs=8)
    hh_face_tex = tex_hero_face(128, 128, (0.95, 0.79, 0.65), (0.20, 0.88, 1.0), (0.14, 0.09, 0.08))
    hh_hair_tex = tex_gradient(32, 32, (0.22, 0.15, 0.11), (0.10, 0.07, 0.06), None, "fur", 3)
    write_glb("hero_head.glb", [
        {"name": "HeroHead", "builder": hh, "png_bytes": hh_face_tex, "roughness": 0.58},
        {"name": "HeroHair", "builder": hh_hair, "png_bytes": hh_hair_tex, "roughness": 0.68},
    ])

    # 3. Hero Cape (curved flowing scalloped cloth)
    hc = MeshBuilder()
    rings = []
    for ri in range(8):
        t = ri / 7.0
        y = -t * 0.94
        w = 0.25 + t * 0.18
        z = -0.05 - t * 0.20 - math.sin(t * math.pi) * 0.06
        ring = []
        for si in range(7):
            u = (si / 6.0) * 2.0 - 1.0
            scallop = -abs(math.sin(u * math.pi * 2.0)) * 0.08 * t
            ring.append((u * w, y + scallop, z + abs(u) * 0.055))
        rings.append(ring)
    hc.add_loft(rings, closed_u=False, cap_bottom=False, cap_top=False, flip_v=True)
    hc_tex = tex_gradient(64, 64, (0.80, 0.18, 0.24), (0.44, 0.07, 0.12), (0.94, 0.76, 0.30), "cloth", 5)
    write_glb("hero_cape.glb", [{"name": "HeroCape", "builder": hc, "png_bytes": hc_tex, "roughness": 0.76, "double_sided": True}])

    # 4. Hero Smooth Limb (tapered capsule arm/leg segment)
    hl = MeshBuilder()
    hl.add_lathe([(0.064, -0.30), (0.076, -0.22), (0.086, -0.08), (0.098, 0.0)], segs=12)
    hl_tex = tex_gradient(32, 32, (0.20, 0.42, 0.56), (0.14, 0.22, 0.30), None, "cloth", 2)
    write_glb("hero_limb.glb", [{"name": "HeroLimb", "builder": hl, "png_bytes": hl_tex, "roughness": 0.62}])

    # 5. Hero Rounded Adventurer Boot (replaces boxy cube feet!)
    hb = MeshBuilder()
    hb.add_lathe([(0.095, 0.0), (0.092, 0.11), (0.115, 0.17)], segs=12, offset=(0, 0, -0.01))
    hb.add_ellipsoid((0, 0.065, 0.075), (0.105, 0.075, 0.165), 8, 12)
    hb_tex = tex_gradient(32, 32, (0.34, 0.22, 0.14), (0.18, 0.11, 0.08), (0.82, 0.66, 0.28), "armor", 6)
    write_glb("hero_boot.glb", [{"name": "HeroBoot", "builder": hb, "png_bytes": hb_tex, "roughness": 0.68}])

    # 6. NPC Villager (draped robe + sleeves + fixed upright face + pointed wizard/elder hat)
    nv_robe = MeshBuilder()
    nv_robe.add_lathe([(0.44, 0.0), (0.39, 0.22), (0.31, 0.55), (0.26, 0.85), (0.32, 1.08), (0.29, 1.24), (0.14, 1.34)], segs=16, scale=(1.05, 1.0, 0.85))
    nv_robe.add_tube_path([(-0.28, 1.15, 0.0), (-0.42, 0.92, 0.08), (-0.36, 0.72, 0.16)], [0.11, 0.1, 0.08], 8)
    nv_robe.add_tube_path([( 0.28, 1.15, 0.0), ( 0.42, 0.92, 0.08), ( 0.36, 0.72, 0.16)], [0.11, 0.1, 0.08], 8)
    nv_head = MeshBuilder()
    nv_head.add_ellipsoid((0, 1.50, 0.02), (0.20, 0.22, 0.20), 12, 18, u_front_plus_z=True)
    nv_hat = MeshBuilder()
    nv_hat.add_lathe([(0.40, 1.62), (0.28, 1.68), (0.19, 1.88), (0.09, 2.08), (0.02, 2.22)], segs=14, offset=(0, 0, -0.02))
    nv_tex = tex_gradient(64, 64, (0.48, 0.38, 0.66), (0.24, 0.18, 0.36), (0.88, 0.74, 0.32), "cloth", 11)
    nv_face = tex_hero_face(128, 128, (0.91, 0.76, 0.62), (0.22, 0.18, 0.14), (0.72, 0.72, 0.76))
    write_glb("npc_villager.glb", [
        {"name": "NpcRobe", "builder": nv_robe, "png_bytes": nv_tex, "roughness": 0.74},
        {"name": "NpcHead", "builder": nv_head, "png_bytes": nv_face, "roughness": 0.64},
        {"name": "NpcHat", "builder": nv_hat, "png_bytes": nv_tex, "roughness": 0.72},
    ])

    # 7. Enemies (smooth sculpted silhouettes)
    em = MeshBuilder()
    em.add_ellipsoid((0, 0.48, 0), (0.46, 0.42, 0.42), 12, 16)
    em.add_ellipsoid((-0.2, 0.12, 0.1), (0.14, 0.12, 0.18), 6, 8)
    em.add_ellipsoid(( 0.2, 0.12, 0.1), (0.14, 0.12, 0.18), 6, 8)
    em.add_tube_path([(-0.18, 0.8, 0), (-0.34, 1.05, -0.06), (-0.42, 1.22, -0.14)], [0.1, 0.08, 0.015], 7)
    em.add_tube_path([( 0.18, 0.8, 0), ( 0.34, 1.05, -0.06), ( 0.42, 1.22, -0.14)], [0.1, 0.08, 0.015], 7)
    em_tex = tex_gradient(64, 64, (0.34, 0.76, 0.36), (0.14, 0.38, 0.18), (0.62, 0.92, 0.38), "moss", 21)
    write_glb("enemy_mossling.glb", [{"name": "Mossling", "builder": em, "png_bytes": em_tex, "roughness": 0.6}])

    eb = MeshBuilder()
    eb.add_ellipsoid((0, 0.92, 0), (0.28, 0.32, 0.28), 10, 14)
    eb.add_tube_path([(-0.14, 1.18, 0), (-0.2, 1.42, -0.02)], [0.09, 0.01], 6)
    eb.add_tube_path([( 0.14, 1.18, 0), ( 0.2, 1.42, -0.02)], [0.09, 0.01], 6)
    eb.add_wing(1.0, span=1.22, height=0.68, y_off=0.95)
    eb.add_wing(-1.0, span=1.22, height=0.68, y_off=0.95)
    eb_tex = tex_gradient(64, 64, (0.34, 0.24, 0.48), (0.14, 0.09, 0.24), (0.58, 0.36, 0.72), "fur", 22)
    write_glb("enemy_bat.glb", [{"name": "GloomBat", "builder": eb, "png_bytes": eb_tex, "roughness": 0.74, "double_sided": True}])

    ec = MeshBuilder()
    ec.add_ellipsoid((0, 0.66, 0), (0.62, 0.46, 0.46), 12, 16)
    ec.add_ellipsoid((0.46, 0.62, 0), (0.34, 0.28, 0.32), 8, 12)
    for lx, lz in [(-0.32, 0.22), (-0.32, -0.22), (0.32, 0.22), (0.32, -0.22)]:
        ec.add_tube_path([(lx, 0.45, lz), (lx, 0.05, lz)], [0.14, 0.09], 8)
    ec_horns = MeshBuilder()
    ec_horns.add_tube_path([(0.56, 0.72, 0.20), (0.86, 0.88, 0.28), (0.98, 1.12, 0.22)], [0.09, 0.055, 0.015], 7)
    ec_horns.add_tube_path([(0.56, 0.72, -0.20), (0.86, 0.88, -0.28), (0.98, 1.12, -0.22)], [0.09, 0.055, 0.015], 7)
    ec_tex = tex_gradient(64, 64, (0.68, 0.30, 0.22), (0.34, 0.14, 0.11), (0.9, 0.52, 0.24), "fur", 23)
    ivory_tex = tex_gradient(32, 32, (0.96, 0.93, 0.82), (0.76, 0.68, 0.52), None, "cloth", 24)
    write_glb("enemy_charger.glb", [
        {"name": "ChargerBody", "builder": ec, "png_bytes": ec_tex, "roughness": 0.72},
        {"name": "ChargerHorns", "builder": ec_horns, "png_bytes": ivory_tex, "roughness": 0.42},
    ])

    es = MeshBuilder()
    es.add_tube_path([(0, 0.0, 0), (-0.08, 0.48, 0), (0.04, 0.92, 0)], [0.18, 0.12, 0.10], 10)
    es.add_ellipsoid((0.06, 1.05, 0), (0.42, 0.34, 0.34), 10, 14)
    es.add_wing(1.0, span=0.68, height=0.28, y_off=0.12)
    es.add_wing(-1.0, span=0.68, height=0.28, y_off=0.12)
    es_tex = tex_gradient(64, 64, (0.68, 0.24, 0.42), (0.2, 0.42, 0.2), (0.96, 0.48, 0.62), "moss", 25)
    write_glb("enemy_snapper.glb", [{"name": "BrambleSnap", "builder": es, "png_bytes": es_tex, "roughness": 0.58, "double_sided": True}])

    ew = MeshBuilder()
    ew.add_lathe([(0.44, 0.35), (0.34, 0.72), (0.28, 1.08), (0.34, 1.32), (0.24, 1.56), (0.04, 1.72)], segs=14)
    ew_halo = MeshBuilder()
    ew_halo.add_lathe([(0.56, 1.25), (0.60, 1.30), (0.56, 1.35)], segs=20)
    ew_tex = tex_gradient(64, 64, (0.38, 0.56, 0.94), (0.14, 0.22, 0.46), (0.62, 0.92, 1.0), "cloth", 26)
    glow_tex = tex_gradient(32, 32, (0.55, 0.94, 1.0), (0.28, 0.68, 1.0), None, "ice", 27)
    write_glb("enemy_wisp.glb", [
        {"name": "WispShroud", "builder": ew, "png_bytes": ew_tex, "roughness": 0.52, "emissive": (0.12, 0.22, 0.48)},
        {"name": "WispHalo", "builder": ew_halo, "png_bytes": glow_tex, "roughness": 0.2, "emissive": (0.35, 0.78, 1.0)},
    ])

    ek = MeshBuilder()
    ek.add_lathe([(0.42, 0.0), (0.36, 0.48), (0.28, 0.78), (0.38, 1.18), (0.32, 1.38), (0.18, 1.48)], segs=16, scale=(1.08, 1.0, 0.78))
    ek.add_ellipsoid((-0.44, 1.24, 0.0), (0.20, 0.16, 0.20), 8, 12)
    ek.add_ellipsoid(( 0.44, 1.24, 0.0), (0.20, 0.16, 0.20), 8, 12)
    ek.add_lathe([(0.24, 1.48), (0.25, 1.72), (0.18, 1.90), (0.04, 1.98)], segs=14)
    ek.add_tube_path([(0.0, 1.92, -0.02), (0.0, 2.08, -0.18), (0.0, 1.94, -0.34)], [0.07, 0.09, 0.03], 6)
    ek_tex = tex_gradient(64, 64, (0.48, 0.52, 0.62), (0.2, 0.22, 0.28), (0.86, 0.76, 0.48), "armor", 28)
    write_glb("enemy_knight.glb", [{"name": "HollowKnight", "builder": ek, "png_bytes": ek_tex, "metallic": 0.68, "roughness": 0.34}])

    # 8. Bosses — v1.4.1 Menacing Sculpted Titans (connected broad shoulders, gauntlets, crowns & wide wings!)
    bc = MeshBuilder()
    bc.add_lathe([(0.92, 0.0), (0.86, 0.42), (0.70, 0.98), (0.98, 1.55), (1.16, 2.15), (0.94, 2.52), (0.48, 2.75)], segs=14, scale=(1.12, 1.0, 0.80))
    bc.add_ellipsoid((-1.10, 2.18, 0.0), (0.46, 0.36, 0.44), 8, 12)
    bc.add_ellipsoid(( 1.10, 2.18, 0.0), (0.46, 0.36, 0.44), 8, 12)
    bc.add_tube_path([(-1.08, 2.15, 0.0), (-1.36, 1.48, 0.14), (-1.28, 0.72, 0.28)], [0.32, 0.30, 0.36], 10)
    bc.add_tube_path([( 1.08, 2.15, 0.0), ( 1.36, 1.48, 0.14), ( 1.28, 0.72, 0.28)], [0.32, 0.30, 0.36], 10)
    bc.add_ellipsoid((0.0, 2.86, 0.08), (0.46, 0.40, 0.42), 9, 14)
    bc.add_tube_path([(-0.28, 3.08, -0.02), (-0.72, 3.56, -0.08), (-1.05, 3.92, -0.14)], [0.15, 0.095, 0.03], 7)
    bc.add_tube_path([(-0.62, 3.45, -0.06), (-0.42, 3.85, 0.04)], [0.08, 0.025], 6)
    bc.add_tube_path([( 0.28, 3.08, -0.02), ( 0.72, 3.56, -0.08), ( 1.05, 3.92, -0.14)], [0.15, 0.095, 0.03], 7)
    bc.add_tube_path([( 0.62, 3.45, -0.06), ( 0.42, 3.85, 0.04)], [0.08, 0.025], 6)
    bc_tex = tex_gradient(128, 128, (0.34, 0.25, 0.16), (0.16, 0.12, 0.08), (0.28, 0.66, 0.26), "moss", 31)
    write_glb("boss_colossus.glb", [{"name": "ElderrootColossus", "builder": bc, "png_bytes": bc_tex, "roughness": 0.84}])

    bg = MeshBuilder()
    bg.add_lathe([(0.88, 0.0), (0.78, 0.55), (0.64, 1.15), (1.06, 1.95), (0.86, 2.48), (0.44, 2.75)], segs=8, scale=(1.14, 1.0, 0.82))
    bg.add_ellipsoid((-1.08, 2.10, 0.0), (0.44, 0.34, 0.42), 6, 8)
    bg.add_ellipsoid(( 1.08, 2.10, 0.0), (0.44, 0.34, 0.42), 6, 8)
    bg.add_tube_path([(-0.98, 2.15, 0.0), (-1.52, 2.92, -0.06)], [0.26, 0.03], 6)
    bg.add_tube_path([( 0.98, 2.15, 0.0), ( 1.52, 2.92, -0.06)], [0.26, 0.03], 6)
    bg.add_tube_path([(-1.05, 2.08, 0.0), (-1.34, 1.38, 0.14), (-1.24, 0.72, 0.26)], [0.30, 0.28, 0.34], 7)
    bg.add_tube_path([( 1.05, 2.08, 0.0), ( 1.34, 1.38, 0.14), ( 1.24, 0.72, 0.26)], [0.30, 0.28, 0.34], 7)
    bg.add_ellipsoid((0.0, 2.86, 0.06), (0.42, 0.42, 0.40), 7, 8)
    for ang in (-0.42, 0.0, 0.42):
        bg.add_tube_path([(math.sin(ang)*0.22, 3.05, 0.0), (math.sin(ang)*0.38, 3.68 + (0.14 if ang == 0.0 else 0.0), -0.04)], [0.12, 0.02], 5)
    bg_tex = tex_gradient(128, 128, (0.50, 0.80, 0.96), (0.14, 0.34, 0.58), (0.82, 0.96, 1.0), "ice", 32)
    write_glb("boss_glacier.glb", [{"name": "GlacierWarden", "builder": bg, "png_bytes": bg_tex, "metallic": 0.38, "roughness": 0.22}])

    bs = MeshBuilder()
    bs.add_lathe([(0.18, 0.12), (0.52, 0.65), (0.76, 1.25), (0.58, 1.75), (0.94, 2.38), (0.64, 2.75), (0.36, 3.05)], segs=16, scale=(1.08, 1.0, 0.78))
    bs.add_ellipsoid((0.0, 3.08, 0.06), (0.38, 0.42, 0.38), 10, 14)
    bs.add_wing(1.0, span=2.55, height=1.78, y_off=2.18, thick=0.07)
    bs.add_wing(-1.0, span=2.55, height=1.78, y_off=2.18, thick=0.07)
    bs.add_tube_path([(-0.22, 3.22, 0.0), (-0.58, 3.72, -0.04), (-0.42, 4.18, -0.06)], [0.12, 0.075, 0.02], 7)
    bs.add_tube_path([( 0.22, 3.22, 0.0), ( 0.58, 3.72, -0.04), ( 0.42, 4.18, -0.06)], [0.12, 0.075, 0.02], 7)
    bs_tex = tex_gradient(128, 128, (0.34, 0.15, 0.56), (0.10, 0.04, 0.22), (0.92, 0.50, 0.96), "armor", 33)
    write_glb("boss_sovereign.glb", [{"name": "EclipseSovereign", "builder": bs, "png_bytes": bs_tex, "metallic": 0.48, "roughness": 0.28, "emissive": (0.14, 0.04, 0.24), "double_sided": True}])

    # ---------- NEW v1.3.0 SCULPTED WORLD PROPS ----------
    wood_tex = tex_gradient(64, 64, (0.44, 0.27, 0.15), (0.24, 0.14, 0.08), None, "wood", 51)
    stone_tex = tex_gradient(64, 64, (0.52, 0.50, 0.48), (0.28, 0.27, 0.27), None, "stone", 52)
    iron_tex = tex_gradient(32, 32, (0.26, 0.28, 0.32), (0.12, 0.13, 0.16), None, "armor", 53)
    brass_tex = tex_gradient(32, 32, (0.92, 0.76, 0.30), (0.64, 0.48, 0.16), None, "armor", 54)
    amber_tex = tex_gradient(32, 32, (1.0, 0.92, 0.62), (0.96, 0.66, 0.22), None, "cloth", 55)
    bark_tex = tex_gradient(64, 64, (0.34, 0.23, 0.15), (0.18, 0.12, 0.08), None, "wood", 56)
    leaf_tex = tex_gradient(64, 64, (0.26, 0.58, 0.26), (0.11, 0.30, 0.16), (0.48, 0.76, 0.28), "leaf", 57)
    pine_tex = tex_gradient(64, 64, (0.16, 0.40, 0.28), (0.08, 0.22, 0.18), (0.34, 0.60, 0.44), "leaf", 58)
    cyan_tex = tex_gradient(32, 32, (0.62, 0.96, 1.0), (0.20, 0.68, 0.96), None, "ice", 59)

    # 9. prop_door.glb — Arched carved stone doorway + oak planks + wrought iron straps & warm ring handle!
    dr_stone = MeshBuilder()
    dr_stone.add_box((-0.78, 0.85, 0.0), (0.28, 1.70, 0.44))
    dr_stone.add_box(( 0.78, 0.85, 0.0), (0.28, 1.70, 0.44))
    dr_stone.add_box(( 0.0,  0.07, 0.06), (1.92, 0.14, 0.56))  # threshold step
    dr_stone.add_arch_half(0.0, 1.65, 0.0, 0.64, 0.94, 0.44, segs=12)
    dr_wood = MeshBuilder()
    dr_wood.add_box((0.0, 0.88, -0.06), (1.30, 1.76, 0.14))
    dr_wood.add_arch_half(0.0, 1.65, -0.06, 0.0, 0.66, 0.14, segs=12)
    dr_iron = MeshBuilder()
    dr_iron.add_box((-0.30, 0.56, 0.03), (0.68, 0.10, 0.05))
    dr_iron.add_box((-0.30, 1.30, 0.03), (0.68, 0.10, 0.05))
    dr_iron.add_box(( 0.36, 0.92, 0.05), (0.10, 0.22, 0.05))  # handle plate
    dr_brass = MeshBuilder()
    dr_brass.add_ellipsoid((0.36, 0.92, 0.095), (0.065, 0.065, 0.04), 6, 10)
    dr_glow = MeshBuilder()
    dr_glow.add_box((0.0, 1.92, 0.02), (0.46, 0.22, 0.05))
    write_glb("prop_door.glb", [
        {"name": "DoorStone", "builder": dr_stone, "png_bytes": stone_tex, "roughness": 0.86},
        {"name": "DoorWood", "builder": dr_wood, "png_bytes": wood_tex, "roughness": 0.72},
        {"name": "DoorIron", "builder": dr_iron, "png_bytes": iron_tex, "metallic": 0.78, "roughness": 0.38},
        {"name": "DoorHandle", "builder": dr_brass, "png_bytes": brass_tex, "metallic": 0.85, "roughness": 0.28},
        {"name": "DoorWindow", "builder": dr_glow, "png_bytes": amber_tex, "roughness": 0.2, "emissive": (1.0, 0.72, 0.30)},
    ])

    # 10. prop_chest.glb — Curved barrel-lid treasure chest + iron straps + brass lock clasp!
    ch_wood = MeshBuilder()
    ch_wood.add_box((0.0, 0.26, 0.0), (1.08, 0.52, 0.68))
    # Barrel curved top lid along X
    lid_rings = []
    for xi in range(3):
        x = -0.54 + xi * 0.54
        ring = []
        for s in range(10):
            a = (s / 9.0) * math.pi
            ring.append((x, 0.52 + math.sin(a) * 0.24, math.cos(a) * 0.35))
        lid_rings.append(ring)
    ch_wood.add_loft(lid_rings, closed_u=False, cap_bottom=False, cap_top=False, flip_v=True)
    # Side caps for barrel lid
    ch_wood.add_box((-0.52, 0.62, 0.0), (0.05, 0.20, 0.66))
    ch_wood.add_box(( 0.52, 0.62, 0.0), (0.05, 0.20, 0.66))
    ch_brass = MeshBuilder()
    for sx in (-0.36, 0.36):
        ch_brass.add_box((sx, 0.39, 0.0), (0.09, 0.78, 0.74))
    ch_brass.add_box((0.0, 0.48, 0.36), (0.18, 0.20, 0.08))  # lock clasp
    write_glb("prop_chest.glb", [
        {"name": "ChestWood", "builder": ch_wood, "png_bytes": wood_tex, "roughness": 0.62, "double_sided": True},
        {"name": "ChestBrass", "builder": ch_brass, "png_bytes": brass_tex, "metallic": 0.85, "roughness": 0.26},
    ])

    # 11. prop_waystone.glb — Stepped carved stone pedestal + runed obelisk prongs + glowing crystal core!
    ws_stone = MeshBuilder()
    ws_stone.add_lathe([(0.92, 0.0), (0.86, 0.22), (0.68, 0.34), (0.62, 0.56)], segs=8)
    for ang in (0.0, math.pi * 0.66, math.pi * 1.33):
        px, pz = math.cos(ang) * 0.36, math.sin(ang) * 0.36
        ws_stone.add_tube_path([(px, 0.48, pz), (px * 1.12, 1.45, pz * 1.12), (px * 0.58, 2.28, pz * 0.58)], [0.14, 0.11, 0.04], 6)
    ws_crys = MeshBuilder()
    ws_crys.add_lathe([(0.02, 0.92), (0.24, 1.45), (0.26, 1.88), (0.02, 2.48)], segs=6)
    write_glb("prop_waystone.glb", [
        {"name": "WaystoneBase", "builder": ws_stone, "png_bytes": stone_tex, "roughness": 0.82},
        {"name": "WaystoneCrystal", "builder": ws_crys, "png_bytes": cyan_tex, "metallic": 0.2, "roughness": 0.15, "emissive": (0.28, 0.85, 1.0)},
    ])

    # 12. prop_lantern.glb — Wrought-iron post + OPEN cage (clear gap y=2.84..3.24!) + warm amber glass lantern!
    ln_iron = MeshBuilder()
    ln_iron.add_lathe([(0.20, 0.0), (0.14, 0.16), (0.065, 0.32), (0.055, 2.72), (0.24, 2.82), (0.22, 2.86)], segs=10)
    ln_iron.add_lathe([(0.34, 3.26), (0.28, 3.36), (0.10, 3.52), (0.03, 3.62)], segs=8)
    for ang in (0.0, math.pi*0.5, math.pi, math.pi*1.5):
        ln_iron.add_tube_path([(math.cos(ang)*0.20, 2.82, math.sin(ang)*0.20), (math.cos(ang)*0.23, 3.28, math.sin(ang)*0.23)], [0.022, 0.022], 5)
    ln_glass = MeshBuilder()
    ln_glass.add_lathe([(0.15, 2.84), (0.18, 3.04), (0.16, 3.25)], segs=10)
    write_glb("prop_lantern.glb", [
        {"name": "LanternIron", "builder": ln_iron, "png_bytes": iron_tex, "metallic": 0.78, "roughness": 0.36},
        {"name": "LanternGlass", "builder": ln_glass, "png_bytes": amber_tex, "roughness": 0.2, "emissive": (1.0, 0.78, 0.34)},
    ])

    # 13. prop_tree.glb — Flared rooted trunk + forked boughs + organic dappled leaf canopy clusters!
    tr_bark = MeshBuilder()
    tr_bark.add_lathe([(0.56, 0.0), (0.36, 0.45), (0.26, 1.4), (0.22, 2.6), (0.18, 3.1)], segs=10)
    tr_bark.add_tube_path([(0.0, 2.4, 0.0), (-0.75, 3.2, 0.1), (-1.1, 3.6, 0.15)], [0.16, 0.11, 0.05], 7)
    tr_bark.add_tube_path([(0.0, 2.3, 0.0), ( 0.85, 3.1, -0.05), ( 1.2, 3.45, -0.1)], [0.15, 0.10, 0.05], 7)
    for r_ang in (0.3, 2.1, 4.2):
        tr_bark.add_tube_path([(math.cos(r_ang)*0.22, 0.42, math.sin(r_ang)*0.22), (math.cos(r_ang)*0.68, 0.0, math.sin(r_ang)*0.68)], [0.14, 0.06], 6)
    tr_leaf = MeshBuilder()
    for cx, cy, cz, rx, ry, rz in [
        ( 0.0,   4.15, 0.0,  1.42, 1.08, 1.24),
        (-1.05,  3.62, 0.18, 1.05, 0.85, 0.92),
        ( 1.08,  3.52, -0.1, 1.02, 0.82, 0.92),
        (-0.48,  4.85, -0.2, 0.88, 0.72, 0.82),
        ( 0.56,  4.68, 0.25, 0.84, 0.68, 0.80),
        ( 0.05,  5.25, 0.0,  0.76, 0.58, 0.72),
    ]:
        tr_leaf.add_ellipsoid((cx, cy, cz), (rx, ry, rz), stacks=8, segs=12)
    write_glb("prop_tree.glb", [
        {"name": "TreeTrunk", "builder": tr_bark, "png_bytes": bark_tex, "roughness": 0.9},
        {"name": "TreeCanopy", "builder": tr_leaf, "png_bytes": leaf_tex, "roughness": 0.82},
    ])

    # 14. prop_pine.glb — Layered evergreen pine (used for Frostpeak & atmospheric menu/forest depth!)
    pn_bark = MeshBuilder()
    pn_bark.add_lathe([(0.34, 0.0), (0.24, 0.5), (0.16, 2.8), (0.08, 4.6)], segs=8)
    pn_leaf = MeshBuilder()
    for y_b, r_b, h_b in [(1.2, 1.65, 1.85), (2.35, 1.38, 1.75), (3.45, 1.08, 1.60), (4.45, 0.78, 1.45)]:
        rings = []
        for ri, (rr, yy) in enumerate([(r_b, y_b), (r_b * 0.52, y_b + h_b * 0.55), (0.06, y_b + h_b)]):
            ring = []
            for s in range(10):
                a = -(s / 10.0) * math.tau
                scallop = (1.14 if s % 2 == 0 else 0.84) if ri == 0 else 1.0
                ring.append((math.cos(a) * rr * scallop, yy, math.sin(a) * rr * scallop))
            rings.append(ring)
        pn_leaf.add_loft(rings, closed_u=True, cap_bottom=True, cap_top=True, flip_v=True)
    write_glb("prop_pine.glb", [
        {"name": "PineTrunk", "builder": pn_bark, "png_bytes": bark_tex, "roughness": 0.9},
        {"name": "PineNeedles", "builder": pn_leaf, "png_bytes": pine_tex, "roughness": 0.84},
    ])

    # 15. prop_urn.glb — Sculpted curved clay amphora vase (replaces cylinder urns!)
    urn = MeshBuilder()
    urn.add_lathe([(0.22, 0.0), (0.34, 0.22), (0.40, 0.48), (0.32, 0.70), (0.20, 0.82), (0.26, 0.92), (0.21, 0.96)], segs=14)
    urn_tex = tex_gradient(64, 64, (0.72, 0.44, 0.28), (0.42, 0.24, 0.14), (0.86, 0.72, 0.40), "cloth", 61)
    write_glb("prop_urn.glb", [{"name": "AmphoraUrn", "builder": urn, "png_bytes": urn_tex, "roughness": 0.68}])

    # 16. Interior Furniture: prop_bed.glb, prop_bookshelf.glb, prop_table.glb, prop_fireplace.glb
    bd_wood = MeshBuilder()
    bd_wood.add_box((0.0, 0.22, 0.0), (2.25, 0.26, 1.15))
    bd_wood.add_box((-1.08, 0.62, 0.0), (0.14, 1.12, 1.22))  # headboard
    bd_wood.add_box(( 1.08, 0.42, 0.0), (0.14, 0.72, 1.22))  # footboard
    bd_blanket = MeshBuilder()
    bd_blanket.add_box((0.18, 0.44, 0.0), (1.70, 0.28, 1.08))
    bd_pillow = MeshBuilder()
    bd_pillow.add_ellipsoid((-0.78, 0.54, 0.0), (0.22, 0.14, 0.40), 7, 10)
    blanket_tex = tex_gradient(64, 64, (0.72, 0.22, 0.26), (0.46, 0.12, 0.16), (0.90, 0.74, 0.34), "cloth", 62)
    pillow_tex = tex_gradient(32, 32, (0.96, 0.94, 0.88), (0.82, 0.78, 0.70), None, "cloth", 63)
    write_glb("prop_bed.glb", [
        {"name": "BedFrame", "builder": bd_wood, "png_bytes": wood_tex, "roughness": 0.74},
        {"name": "BedBlanket", "builder": bd_blanket, "png_bytes": blanket_tex, "roughness": 0.82},
        {"name": "BedPillow", "builder": bd_pillow, "png_bytes": pillow_tex, "roughness": 0.85},
    ])

    bs_wood = MeshBuilder()
    bs_wood.add_box((0.0, 1.32, -0.18), (1.92, 2.64, 0.10))  # back
    bs_wood.add_box((-0.92, 1.32, 0.0), (0.12, 2.64, 0.48))
    bs_wood.add_box(( 0.92, 1.32, 0.0), (0.12, 2.64, 0.48))
    for sy in (0.12, 0.82, 1.52, 2.22, 2.62):
        bs_wood.add_box((0.0, sy, 0.0), (1.92, 0.10, 0.48))
    bs_books = MeshBuilder()
    for sy in (0.46, 1.16, 1.86):
        bs_books.add_box((0.0, sy, 0.02), (1.66, 0.54, 0.32))
    write_glb("prop_bookshelf.glb", [
        {"name": "ShelfWood", "builder": bs_wood, "png_bytes": wood_tex, "roughness": 0.76},
        {"name": "ShelfBooks", "builder": bs_books, "png_bytes": tex_book_spines(64, 64), "roughness": 0.72},
    ])

    tb = MeshBuilder()
    tb.add_box((0.0, 0.82, 0.0), (1.76, 0.12, 0.92))
    for lx, lz in [(-0.74, 0.34), (-0.74, -0.34), (0.74, 0.34), (0.74, -0.34)]:
        tb.add_box((lx, 0.41, lz), (0.11, 0.82, 0.11))
    write_glb("prop_table.glb", [{"name": "WoodTable", "builder": tb, "png_bytes": wood_tex, "roughness": 0.72}])

    fp_stone = MeshBuilder()
    fp_stone.add_box((-0.92, 0.92, 0.0), (0.58, 1.84, 0.74))
    fp_stone.add_box(( 0.92, 0.92, 0.0), (0.58, 1.84, 0.74))
    fp_stone.add_box(( 0.0,  1.66, 0.0), (2.56, 0.34, 0.86))  # mantle shelf
    fp_stone.add_box(( 0.0,  2.85, -0.08), (1.52, 2.25, 0.58))  # chimney flue
    fp_stone.add_box(( 0.0,  0.08, 0.12), (2.48, 0.16, 0.96))  # hearth slab
    fp_fire = MeshBuilder()
    fp_fire.add_lathe([(0.36, 0.18), (0.30, 0.52), (0.14, 0.92), (0.02, 1.15)], segs=8)
    fp_fire.add_ellipsoid((-0.24, 0.34, 0.05), (0.18, 0.28, 0.18), 6, 8)
    fp_fire.add_ellipsoid(( 0.24, 0.36, 0.05), (0.16, 0.26, 0.18), 6, 8)
    fire_tex = tex_gradient(32, 32, (1.0, 0.95, 0.52), (0.98, 0.36, 0.10), None, "cloth", 64)
    write_glb("prop_fireplace.glb", [
        {"name": "FireplaceStone", "builder": fp_stone, "png_bytes": stone_tex, "roughness": 0.88},
        {"name": "FireplaceFlame", "builder": fp_fire, "png_bytes": fire_tex, "roughness": 0.2, "emissive": (1.0, 0.52, 0.14)},
    ])

    print("=== All 25 Organic .glb Models Ready ===")


if __name__ == "__main__":
    build_all()
