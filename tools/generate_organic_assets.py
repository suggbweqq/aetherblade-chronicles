#!/usr/bin/env python3
"""
Pure-Python Organic 3D Asset Generator for Aetherblade Chronicles.
Produces valid, smooth-shaded, UV-mapped, PBR-textured glTF 2.0 (.glb) models
for the hero, NPCs, all 6 enemy archetypes, and all 3 bosses.
Zero external dependencies (stdlib only).
"""
import json, math, os, struct, zlib

OUT_DIR = "/data/user/0/ai.antigem/files/home/projects/aetherblade_chronicles/resources/models"


# ---------- Minimal PNG Encoder (stdlib zlib) ----------
def encode_png_rgba(w, h, pixels):
    """pixels: list of (r,g,b,a) floats in [0,1], row-major top-to-bottom."""
    raw = bytearray()
    for y in range(h):
        raw.append(0)  # filter type 0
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
        v = y / max(1, h - 1)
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
                if accent_rgb and (0.46 < v < 0.54 or v > 0.89):
                    r, g, b = accent_rgb
            elif pattern == "moss":
                spot = smooth_noise(u * 7.5, v * 7.5, seed + 13)
                if spot > 0.62 and accent_rgb:
                    t = (spot - 0.62) / 0.38
                    r = r * (1 - t) + accent_rgb[0] * t
                    g = g * (1 - t) + accent_rgb[1] * t
                    b = b * (1 - t) + accent_rgb[2] * t
            elif pattern == "ice":
                facet = abs(math.sin((u * 6 + v * 4) * math.pi)) * 0.16
                r += facet; g += facet; b += facet
            elif pattern == "fur":
                streak = smooth_noise(u * 18, v * 5, seed + 5) * 0.18 - 0.09
                r += streak; g += streak; b += streak
            px.append((max(0, min(1, r)), max(0, min(1, g)), max(0, min(1, b)), 1.0))
    return encode_png_rgba(w, h, px)


def tex_hero_face(w=128, h=128, skin=(0.94, 0.78, 0.64), eye_col=(0.28, 0.88, 1.0), hair=(0.14, 0.1, 0.09)):
    """Spherical/cylindrical UV head texture: front face around u=0.5, v=0.45..0.62."""
    px = []
    for y in range(h):
        v = y / max(1, h - 1)  # 0=top of head, 1=chin
        for x in range(w):
            u = x / max(1, w - 1)
            r, g, b = skin
            # Soft cheek/chin shading
            shade = (smooth_noise(u * 8, v * 8, 9) - 0.5) * 0.04
            r += shade; g += shade; b += shade
            # Hair cap & back of head
            dist_front = abs(u - 0.5)
            is_hair = (v < 0.34) or (dist_front > 0.27 and v < 0.72) or (v < 0.41 and math.sin(u * 38.0) > 0.2)
            if is_hair:
                hl = 0.06 * math.sin(u * 60.0 + v * 12.0)
                r, g, b = hair[0] + hl, hair[1] + hl, hair[2] + hl
            else:
                # Blush cheeks
                for cx in (0.37, 0.63):
                    d = math.hypot((u - cx) * 1.4, v - 0.62)
                    if d < 0.07:
                        t = (1.0 - d / 0.07) * 0.22
                        r = r * (1 - t) + 0.95 * t
                        g = g * (1 - t) + 0.48 * t
                        b = b * (1 - t) + 0.46 * t
                # Expressive stylized eyes
                for ex in (0.41, 0.59):
                    dx, dy = (u - ex) * 1.15, (v - 0.53)
                    ed = math.hypot(dx, dy * 1.4)
                    if ed < 0.048:
                        r, g, b = (0.08, 0.1, 0.15)  # crisp dark outline
                        if ed < 0.036:
                            r, g, b = eye_col
                        if math.hypot(u - (ex - 0.012), v - 0.515) < 0.013:
                            r, g, b = (1.0, 1.0, 1.0)  # specular glint
                    # Eyebrow
                    if abs(u - ex) < 0.05 and abs(v - 0.455 + (u - ex) * (0.12 if ex < 0.5 else -0.12)) < 0.011:
                        r, g, b = hair
                # Subtle nose shadow & determined smile
                if abs(u - 0.5) < 0.015 and 0.57 < v < 0.63:
                    r *= 0.88; g *= 0.86; b *= 0.86
                if abs(u - 0.5) < 0.042 and abs(v - 0.69) < 0.008:
                    r *= 0.72; g *= 0.62; b *= 0.62
            px.append((max(0, min(1, r)), max(0, min(1, g)), max(0, min(1, b)), 1.0))
    return encode_png_rgba(w, h, px)


# ---------- Geometry Builder (Smooth Normals + UVs + Multiple Sub-Meshes) ----------
class MeshBuilder:
    def __init__(self):
        self.pos = []
        self.nrm = []
        self.uv = []
        self.idx = []

    def add_loft(self, rings, closed_u=True, cap_bottom=True, cap_top=True, mat_offset=None):
        """
        rings: list of rings, each ring is [(x,y,z), ...] of equal count N.
        Generates smooth shaded, properly wound outward-facing triangles.
        """
        n_r = len(rings)
        n_s = len(rings[0])
        base = len(self.pos)
        for ri, ring in enumerate(rings):
            v = ri / max(1, n_r - 1)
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
                # CCW outward for rings ascending along +Y with angle increasing CCW from +X toward -Z
                self.idx.extend([i0, i1, i2, i0, i2, i3])

        if cap_bottom and closed_u:
            cx = sum(p[0] for p in rings[0]) / n_s
            cy = sum(p[1] for p in rings[0]) / n_s
            cz = sum(p[2] for p in rings[0]) / n_s
            ci = len(self.pos)
            self.pos.append([cx, cy, cz]); self.nrm.append([0, -1, 0]); self.uv.append([0.5, 0.0])
            for si in range(n_s):
                sn = (si + 1) % n_s
                self.idx.extend([ci, base + sn, base + si])

        if cap_top and closed_u:
            cx = sum(p[0] for p in rings[-1]) / n_s
            cy = sum(p[1] for p in rings[-1]) / n_s
            cz = sum(p[2] for p in rings[-1]) / n_s
            ci = len(self.pos)
            top_b = base + (n_r - 1) * n_s
            self.pos.append([cx, cy, cz]); self.nrm.append([0, 1, 0]); self.uv.append([0.5, 1.0])
            for si in range(n_s):
                sn = (si + 1) % n_s
                self.idx.extend([ci, top_b + si, top_b + sn])

    def add_lathe(self, profile, segs=16, offset=(0, 0, 0), scale=(1, 1, 1), twist=0.0):
        """profile: [(radius, y), ...] bottom to top."""
        rings = []
        ox, oy, oz = offset
        sx, sy, sz = scale
        for ri, (rad, y) in enumerate(profile):
            ring = []
            for si in range(segs):
                a = -(si / segs) * math.tau + twist * ri
                x = math.cos(a) * rad * sx + ox
                z = math.sin(a) * rad * sz + oz
                ring.append((x, y * sy + oy, z))
            rings.append(ring)
        self.add_loft(rings, closed_u=True, cap_bottom=True, cap_top=True)

    def add_tube_path(self, points, radii, segs=10):
        """Sweeps a smooth circular tube along a 3D curve."""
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
        self.add_loft(rings, closed_u=True, cap_bottom=True, cap_top=True)

    def add_ellipsoid(self, center, radii, stacks=10, segs=14):
        cx, cy, cz = center
        rx, ry, rz = radii
        rings = []
        for i in range(1, stacks):
            phi = (i / stacks) * math.pi  # 0=top -> pi=bottom
            y = -math.cos(phi) * ry + cy
            sr = math.sin(phi)
            ring = []
            for s in range(segs):
                a = -(s / segs) * math.tau
                ring.append((math.cos(a) * sr * rx + cx, y, math.sin(a) * sr * rz + cz))
            rings.append(ring)
        self.add_loft(rings, closed_u=True, cap_bottom=True, cap_top=True)

    def add_wing(self, side=1.0, span=1.35, height=0.72, thick=0.045, y_off=0.0, z_off=0.0):
        """Swept scalloped bat/demon wing membrane facing +/-Z (double-sided thickness)."""
        pts = [
            (side * 0.14, y_off + 0.18, z_off),
            (side * (span * 0.42), y_off + height * 0.72, z_off - 0.08),
            (side * (span * 0.82), y_off + height * 0.56, z_off - 0.16),
            (side * span, y_off + height * 0.15, z_off - 0.2),
            (side * (span * 0.72), y_off - height * 0.22, z_off - 0.14),
            (side * (span * 0.42), y_off - height * 0.08, z_off - 0.08),
            (side * 0.14, y_off - 0.22, z_off),
        ]
        # Build thin front + back fan from root center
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

    def compute_normals(self):
        nrms = [[0.0, 0.0, 0.0] for _ in self.pos]
        for i in range(0, len(self.idx), 3):
            a, b, c = self.idx[i], self.idx[i+1], self.idx[i+2]
            pa, pb, pc = self.pos[a], self.pos[b], self.pos[c]
            e1 = vsub(pb, pa); e2 = vsub(pc, pa)
            fn = vcross(e1, e2)
            for vi in (a, b, c):
                nrms[vi][0] += fn[0]; nrms[vi][1] += fn[1]; nrms[vi][2] += fn[2]
        for i, n in enumerate(nrms):
            self.nrm[i] = list(vnorm(n))


def vsub(a, b): return (a[0]-b[0], a[1]-b[1], a[2]-b[2])
def vcross(a, b): return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])
def vnorm(v):
    l = math.sqrt(v[0]*v[0] + v[1]*v[1] + v[2]*v[2])
    return (v[0]/l, v[1]/l, v[2]/l) if l > 1e-8 else (0.0, 1.0, 0.0)


# ---------- Binary glTF 2.0 (.glb) Writer ----------
def write_glb(filename, primitives):
    """
    primitives: list of dict(builder=MeshBuilder, name=str, png_bytes=bytes, metallic=float, roughness=float, emissive=(r,g,b)|None)
    """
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
        img_i = len(images)
        images.append({"bufferView": img_bv, "mimeType": "image/png"})
        tex_i = len(textures)
        textures.append({"source": img_i})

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
        mat_i = len(materials)
        materials.append(mat)

        mesh_i = len(meshes)
        meshes.append({
            "name": prim["name"],
            "primitives": [{
                "attributes": {"POSITION": pos_acc, "NORMAL": nrm_acc, "TEXCOORD_0": uv_acc},
                "indices": idx_acc,
                "material": mat_i
            }]
        })
        nodes.append({"name": prim["name"], "mesh": mesh_i})

    pad4()
    gltf = {
        "asset": {"version": "2.0", "generator": "Aetherblade Organic Asset Generator"},
        "scene": 0,
        "scenes": [{"nodes": list(range(len(nodes)))}],
        "nodes": nodes,
        "meshes": meshes,
        "materials": materials,
        "textures": textures,
        "images": images,
        "accessors": accessors,
        "bufferViews": buffer_views,
        "buffers": [{"byteLength": len(blob)}]
    }
    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "

    total_len = 12 + 8 + len(json_bytes) + 8 + len(blob)
    header = struct.pack("<III", 0x46546C67, 2, total_len)
    j_chunk = struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
    b_chunk = struct.pack("<II", len(blob), 0x004E4942) + bytes(blob)
    out_path = os.path.join(OUT_DIR, filename)
    with open(out_path, "wb") as f:
        f.write(header + j_chunk + b_chunk)
    print(f"  wrote {filename:24s} ({total_len/1024:6.1f} KB, {sum(len(p['builder'].idx)//3 for p in primitives):4d} tris)")


# ---------- Asset Builders ----------
def build_all():
    os.makedirs(OUT_DIR, exist_ok=True)
    print("=== Generating Organic Sculpted .glb 3D Models ===")

    # 1. Hero Torso (contoured tunic + flared skirt + layered pauldrons + chest trim)
    ht = MeshBuilder()
    ht.add_lathe([(0.31, -0.14), (0.28, 0.04), (0.23, 0.16), (0.26, 0.34), (0.31, 0.50), (0.25, 0.59), (0.13, 0.65)], segs=16, scale=(1.05, 1.0, 0.72))
    ht.add_ellipsoid((-0.31, 0.50, 0.0), (0.16, 0.11, 0.17), 7, 10)  # left pauldron
    ht.add_ellipsoid(( 0.31, 0.50, 0.0), (0.16, 0.11, 0.17), 7, 10)  # right pauldron
    ht_tex = tex_gradient(64, 64, (0.18, 0.42, 0.58), (0.10, 0.22, 0.34), (0.86, 0.72, 0.28), "armor", 1)
    write_glb("hero_torso.glb", [{"name": "HeroTorso", "builder": ht, "png_bytes": ht_tex, "metallic": 0.22, "roughness": 0.5}])

    # 2. Hero Head (sculpted rounded face + swept layered hair locks!)
    hh = MeshBuilder()
    hh.add_ellipsoid((0, 0.0, 0), (0.22, 0.24, 0.21), 12, 18)
    hh_hair = MeshBuilder()
    # Sculpted curved spiky anime hair tufts
    for ang, tilt, ln in [(-0.7, -0.5, 0.24), (0.0, -0.7, 0.28), (0.7, -0.5, 0.24), (-1.2, -0.3, 0.2), (1.2, -0.3, 0.2)]:
        pts = [(math.sin(ang)*0.12, 0.14, -0.05), (math.sin(ang)*0.18, 0.22 + ln*0.35, -0.14), (math.sin(ang)*0.22, 0.16 + ln*0.1, -0.26 + tilt*0.1)]
        hh_hair.add_tube_path(pts, [0.09, 0.075, 0.015], segs=7)
    hh_face_tex = tex_hero_face(128, 128, (0.94, 0.78, 0.64), (0.22, 0.9, 1.0), (0.15, 0.1, 0.09))
    hh_hair_tex = tex_gradient(32, 32, (0.2, 0.14, 0.11), (0.1, 0.07, 0.06), None, "fur", 3)
    write_glb("hero_head.glb", [
        {"name": "HeroHead", "builder": hh, "png_bytes": hh_face_tex, "roughness": 0.62},
        {"name": "HeroHair", "builder": hh_hair, "png_bytes": hh_hair_tex, "roughness": 0.72},
    ])

    # 3. Hero Cape (curved flowing scalloped cloth)
    hc = MeshBuilder()
    rings = []
    for ri in range(7):
        t = ri / 6.0
        y = -t * 0.92
        w = 0.24 + t * 0.16
        z = -0.04 - t * 0.18 - math.sin(t * math.pi) * 0.05
        ring = []
        for si in range(7):
            u = (si / 6.0) * 2.0 - 1.0
            scallop = -abs(math.sin(u * math.pi * 2.0)) * 0.08 * t
            ring.append((u * w, y + scallop, z + abs(u) * 0.05))
        rings.append(ring)
    hc.add_loft(rings, closed_u=False, cap_bottom=False, cap_top=False)
    hc_tex = tex_gradient(64, 64, (0.76, 0.18, 0.24), (0.42, 0.08, 0.12), (0.92, 0.74, 0.28), "cloth", 5)
    write_glb("hero_cape.glb", [{"name": "HeroCape", "builder": hc, "png_bytes": hc_tex, "roughness": 0.78, "double_sided": True}])

    # 4. Hero Smooth Limb (tapered capsule arm/leg segment)
    hl = MeshBuilder()
    hl.add_lathe([(0.062, -0.30), (0.075, -0.22), (0.084, -0.08), (0.095, 0.0)], segs=12)
    hl_tex = tex_gradient(32, 32, (0.2, 0.42, 0.56), (0.14, 0.22, 0.3), None, "cloth", 2)
    write_glb("hero_limb.glb", [{"name": "HeroLimb", "builder": hl, "png_bytes": hl_tex, "roughness": 0.65}])

    # 5. NPC Villager (draped layered robe + shawl + sleeves + sculpted face + pointed hat — NO PIPE!)
    nv_robe = MeshBuilder()
    nv_robe.add_lathe([(0.44, 0.0), (0.39, 0.22), (0.31, 0.55), (0.26, 0.85), (0.32, 1.08), (0.29, 1.24), (0.14, 1.34)], segs=16, scale=(1.05, 1.0, 0.85))
    nv_robe.add_tube_path([(-0.28, 1.15, 0.0), (-0.42, 0.92, 0.08), (-0.36, 0.72, 0.16)], [0.11, 0.1, 0.08], 8)
    nv_robe.add_tube_path([( 0.28, 1.15, 0.0), ( 0.42, 0.92, 0.08), ( 0.36, 0.72, 0.16)], [0.11, 0.1, 0.08], 8)
    nv_head = MeshBuilder()
    nv_head.add_ellipsoid((0, 1.50, 0.02), (0.20, 0.22, 0.20), 10, 16)
    nv_hat = MeshBuilder()
    nv_hat.add_lathe([(0.40, 1.62), (0.28, 1.68), (0.19, 1.88), (0.09, 2.08), (0.02, 2.22)], segs=14, offset=(0, 0, -0.02))
    nv_tex = tex_gradient(64, 64, (0.45, 0.36, 0.62), (0.24, 0.18, 0.36), (0.88, 0.74, 0.32), "cloth", 11)
    nv_face = tex_hero_face(128, 128, (0.91, 0.76, 0.62), (0.22, 0.18, 0.14), (0.72, 0.72, 0.76))
    write_glb("npc_villager.glb", [
        {"name": "NpcRobe", "builder": nv_robe, "png_bytes": nv_tex, "roughness": 0.76},
        {"name": "NpcHead", "builder": nv_head, "png_bytes": nv_face, "roughness": 0.68},
        {"name": "NpcHat", "builder": nv_hat, "png_bytes": nv_tex, "roughness": 0.74},
    ])

    # 6. Enemy: Mossling (rounded leafy forest sprite + curved leaf ears + stubby feet!)
    em = MeshBuilder()
    em.add_ellipsoid((0, 0.48, 0), (0.46, 0.42, 0.42), 12, 16)
    em.add_ellipsoid((-0.2, 0.12, 0.1), (0.14, 0.12, 0.18), 6, 8)
    em.add_ellipsoid(( 0.2, 0.12, 0.1), (0.14, 0.12, 0.18), 6, 8)
    em.add_tube_path([(-0.18, 0.8, 0), (-0.34, 1.05, -0.06), (-0.42, 1.22, -0.14)], [0.1, 0.08, 0.015], 7)
    em.add_tube_path([( 0.18, 0.8, 0), ( 0.34, 1.05, -0.06), ( 0.42, 1.22, -0.14)], [0.1, 0.08, 0.015], 7)
    em_tex = tex_gradient(64, 64, (0.34, 0.76, 0.36), (0.14, 0.38, 0.18), (0.62, 0.92, 0.38), "moss", 21)
    write_glb("enemy_mossling.glb", [{"name": "Mossling", "builder": em, "png_bytes": em_tex, "roughness": 0.62}])

    # 7. Enemy: Gloom Bat (furry body + pointed ears + scalloped bat wings!)
    eb = MeshBuilder()
    eb.add_ellipsoid((0, 0.92, 0), (0.28, 0.32, 0.28), 10, 14)
    eb.add_tube_path([(-0.14, 1.18, 0), (-0.2, 1.42, -0.02)], [0.09, 0.01], 6)
    eb.add_tube_path([( 0.14, 1.18, 0), ( 0.2, 1.42, -0.02)], [0.09, 0.01], 6)
    eb.add_wing(1.0, span=1.22, height=0.68, y_off=0.95)
    eb.add_wing(-1.0, span=1.22, height=0.68, y_off=0.95)
    eb_tex = tex_gradient(64, 64, (0.34, 0.24, 0.48), (0.14, 0.09, 0.24), (0.58, 0.36, 0.72), "fur", 22)
    write_glb("enemy_bat.glb", [{"name": "GloomBat", "builder": eb, "png_bytes": eb_tex, "roughness": 0.75, "double_sided": True}])

    # 8. Enemy: Horn Charger (hulking hunched boar/beast + curved ivory horns + muscular legs!)
    ec = MeshBuilder()
    ec.add_ellipsoid((0, 0.66, 0), (0.62, 0.46, 0.46), 12, 16)
    ec.add_ellipsoid((0.46, 0.62, 0), (0.34, 0.28, 0.32), 8, 12)  # snout head
    for lx, lz in [(-0.32, 0.22), (-0.32, -0.22), (0.32, 0.22), (0.32, -0.22)]:
        ec.add_tube_path([(lx, 0.45, lz), (lx, 0.05, lz)], [0.14, 0.09], 8)
    ec_horns = MeshBuilder()
    ec_horns.add_tube_path([(0.56, 0.72, 0.20), (0.86, 0.88, 0.28), (0.98, 1.12, 0.22)], [0.09, 0.055, 0.015], 7)
    ec_horns.add_tube_path([(0.56, 0.72, -0.20), (0.86, 0.88, -0.28), (0.98, 1.12, -0.22)], [0.09, 0.055, 0.015], 7)
    ec_tex = tex_gradient(64, 64, (0.68, 0.30, 0.22), (0.34, 0.14, 0.11), (0.9, 0.52, 0.24), "fur", 23)
    ivory_tex = tex_gradient(32, 32, (0.96, 0.93, 0.82), (0.76, 0.68, 0.52), None, "cloth", 24)
    write_glb("enemy_charger.glb", [
        {"name": "ChargerBody", "builder": ec, "png_bytes": ec_tex, "roughness": 0.74},
        {"name": "ChargerHorns", "builder": ec_horns, "png_bytes": ivory_tex, "roughness": 0.42},
    ])

    # 9. Enemy: Bramble Snap (organic stalk + serrated jaw bloom + leaf base!)
    es = MeshBuilder()
    es.add_tube_path([(0, 0.0, 0), (-0.08, 0.48, 0), (0.04, 0.92, 0)], [0.18, 0.12, 0.10], 10)
    es.add_ellipsoid((0.06, 1.05, 0), (0.42, 0.34, 0.34), 10, 14)
    es.add_wing(1.0, span=0.68, height=0.28, y_off=0.12)
    es.add_wing(-1.0, span=0.68, height=0.28, y_off=0.12)
    es_tex = tex_gradient(64, 64, (0.68, 0.24, 0.42), (0.2, 0.42, 0.2), (0.96, 0.48, 0.62), "moss", 25)
    write_glb("enemy_snapper.glb", [{"name": "BrambleSnap", "builder": es, "png_bytes": es_tex, "roughness": 0.6, "double_sided": True}])

    # 10. Enemy: Wisp Caster (floating tattered shroud + glowing rune halo!)
    ew = MeshBuilder()
    ew.add_lathe([(0.44, 0.35), (0.34, 0.72), (0.28, 1.08), (0.34, 1.32), (0.24, 1.56), (0.04, 1.72)], segs=14)
    ew_halo = MeshBuilder()
    ew_halo.add_lathe([(0.56, 1.25), (0.60, 1.30), (0.56, 1.35)], segs=20)
    ew_tex = tex_gradient(64, 64, (0.38, 0.56, 0.94), (0.14, 0.22, 0.46), (0.62, 0.92, 1.0), "cloth", 26)
    glow_tex = tex_gradient(32, 32, (0.55, 0.94, 1.0), (0.28, 0.68, 1.0), None, "ice", 27)
    write_glb("enemy_wisp.glb", [
        {"name": "WispShroud", "builder": ew, "png_bytes": ew_tex, "roughness": 0.55, "emissive": (0.12, 0.22, 0.48)},
        {"name": "WispHalo", "builder": ew_halo, "png_bytes": glow_tex, "roughness": 0.2, "emissive": (0.35, 0.78, 1.0)},
    ])

    # 11. Enemy: Hollow Knight (sculpted armored warrior + greathelm crest + kite shield!)
    ek = MeshBuilder()
    ek.add_lathe([(0.42, 0.0), (0.36, 0.48), (0.28, 0.78), (0.38, 1.18), (0.32, 1.38), (0.18, 1.48)], segs=16, scale=(1.08, 1.0, 0.78))
    ek.add_ellipsoid((-0.44, 1.24, 0.0), (0.20, 0.16, 0.20), 8, 12)
    ek.add_ellipsoid(( 0.44, 1.24, 0.0), (0.20, 0.16, 0.20), 8, 12)
    ek.add_lathe([(0.24, 1.48), (0.25, 1.72), (0.18, 1.90), (0.04, 1.98)], segs=14)
    ek.add_tube_path([(0.0, 1.92, -0.02), (0.0, 2.08, -0.18), (0.0, 1.94, -0.34)], [0.07, 0.09, 0.03], 6)  # helm plume!
    ek_tex = tex_gradient(64, 64, (0.48, 0.52, 0.62), (0.2, 0.22, 0.28), (0.86, 0.76, 0.48), "armor", 28)
    write_glb("enemy_knight.glb", [{"name": "HollowKnight", "builder": ek, "png_bytes": ek_tex, "metallic": 0.68, "roughness": 0.34}])

    # 12. Bosses: Elderroot Colossus, Glacier Warden, Eclipse Sovereign
    bc = MeshBuilder()
    bc.add_lathe([(0.95, 0.0), (0.78, 0.7), (0.64, 1.3), (0.98, 2.05), (0.72, 2.55), (0.38, 2.85)], segs=16, scale=(1.12, 1.0, 0.86))
    bc.add_tube_path([(-0.92, 2.05, 0), (-1.28, 1.35, 0.18), (-1.18, 0.55, 0.3)], [0.34, 0.28, 0.22], 10)
    bc.add_tube_path([( 0.92, 2.05, 0), ( 1.28, 1.35, 0.18), ( 1.18, 0.55, 0.3)], [0.34, 0.28, 0.22], 10)
    bc.add_tube_path([(-0.28, 2.75, 0), (-0.72, 3.35, -0.1), (-0.95, 3.72, -0.18)], [0.14, 0.09, 0.025], 7)  # antler
    bc.add_tube_path([( 0.28, 2.75, 0), ( 0.72, 3.35, -0.1), ( 0.95, 3.72, -0.18)], [0.14, 0.09, 0.025], 7)  # antler
    bc_tex = tex_gradient(128, 128, (0.36, 0.28, 0.19), (0.18, 0.14, 0.09), (0.34, 0.78, 0.32), "moss", 31)
    write_glb("boss_colossus.glb", [{"name": "ElderrootColossus", "builder": bc, "png_bytes": bc_tex, "roughness": 0.8}])

    bg = MeshBuilder()
    bg.add_lathe([(0.88, 0.0), (0.72, 0.8), (0.58, 1.4), (0.96, 2.15), (0.70, 2.68), (0.28, 3.25)], segs=8, scale=(1.1, 1.0, 0.88))
    bg.add_tube_path([(-0.92, 2.15, 0), (-1.42, 2.65, -0.1)], [0.28, 0.04], 6)
    bg.add_tube_path([( 0.92, 2.15, 0), ( 1.42, 2.65, -0.1)], [0.28, 0.04], 6)
    bg.add_tube_path([(-0.96, 2.0, 0), (-1.28, 1.15, 0.22)], [0.32, 0.22], 7)
    bg.add_tube_path([( 0.96, 2.0, 0), ( 1.28, 1.15, 0.22)], [0.32, 0.22], 7)
    bg_tex = tex_gradient(128, 128, (0.58, 0.88, 1.0), (0.18, 0.42, 0.68), (0.88, 0.98, 1.0), "ice", 32)
    write_glb("boss_glacier.glb", [{"name": "GlacierWarden", "builder": bg, "png_bytes": bg_tex, "metallic": 0.35, "roughness": 0.2}])

    bs = MeshBuilder()
    bs.add_lathe([(0.32, 0.1), (0.72, 0.95), (0.54, 1.6), (0.86, 2.3), (0.52, 2.75), (0.22, 3.2)], segs=16, scale=(1.06, 1.0, 0.82))
    bs.add_wing(1.0, span=2.1, height=1.45, y_off=2.1, thick=0.06)
    bs.add_wing(-1.0, span=2.1, height=1.45, y_off=2.1, thick=0.06)
    bs.add_tube_path([(-0.22, 3.0, 0), (-0.58, 3.55, 0), (-0.42, 3.92, 0)], [0.12, 0.075, 0.02], 7)
    bs.add_tube_path([( 0.22, 3.0, 0), ( 0.58, 3.55, 0), ( 0.42, 3.92, 0)], [0.12, 0.075, 0.02], 7)
    bs_tex = tex_gradient(128, 128, (0.36, 0.18, 0.58), (0.12, 0.06, 0.26), (0.94, 0.52, 0.96), "armor", 33)
    write_glb("boss_sovereign.glb", [{"name": "EclipseSovereign", "builder": bs, "png_bytes": bs_tex, "metallic": 0.45, "roughness": 0.32, "emissive": (0.18, 0.06, 0.26), "double_sided": True}])

    print("=== All 12 Organic .glb Models Ready ===")


if __name__ == "__main__":
    build_all()
