class_name ProceduralTextures
extends RefCounted
## Generates crisp 128x128 tileable stone/wood/turf textures, radial glow sprites & razor slash gradients.

static var _cache: Dictionary = {}


static func _theme_palette(theme: String) -> Dictionary:
	var d := {
		"c1": Color(0.32, 0.28, 0.24), "c2": Color(0.19, 0.16, 0.14), "accent": Color(0.22, 0.56, 0.26),
		"rough": 0.88, "metal": 0.0, "emit": Color(0, 0, 0), "emit_e": 0.0, "kind": "stone"
	}
	match theme:
		"forest":
			d["c1"] = Color(0.38, 0.34, 0.26); d["c2"] = Color(0.21, 0.18, 0.14); d["accent"] = Color(0.20, 0.54, 0.25); d["kind"] = "stone"
		"interior":
			d["c1"] = Color(0.42, 0.27, 0.16); d["c2"] = Color(0.24, 0.15, 0.09); d["accent"] = Color(0.56, 0.38, 0.22); d["rough"] = 0.72; d["kind"] = "wood"
		"cave":
			d["c1"] = Color(0.20, 0.26, 0.36); d["c2"] = Color(0.11, 0.15, 0.22); d["accent"] = Color(0.32, 0.58, 0.78); d["rough"] = 0.74; d["kind"] = "stone"
		"ruins":
			d["c1"] = Color(0.42, 0.42, 0.36); d["c2"] = Color(0.25, 0.26, 0.22); d["accent"] = Color(0.24, 0.50, 0.28); d["rough"] = 0.84; d["kind"] = "stone"
		"graveyard":
			d["c1"] = Color(0.26, 0.24, 0.33); d["c2"] = Color(0.15, 0.13, 0.20); d["accent"] = Color(0.36, 0.38, 0.46); d["rough"] = 0.90; d["kind"] = "stone"
		"snow":
			d["c1"] = Color(0.42, 0.52, 0.64); d["c2"] = Color(0.27, 0.35, 0.46); d["accent"] = Color(0.74, 0.85, 0.94); d["rough"] = 0.68; d["kind"] = "stone"
		"ice_castle":
			d["c1"] = Color(0.24, 0.44, 0.64); d["c2"] = Color(0.14, 0.28, 0.44); d["accent"] = Color(0.76, 0.93, 1.0); d["rough"] = 0.28; d["metal"] = 0.28; d["kind"] = "stone"
		"castle":
			d["c1"] = Color(0.29, 0.21, 0.24); d["c2"] = Color(0.16, 0.11, 0.14); d["accent"] = Color(0.50, 0.28, 0.24); d["rough"] = 0.80; d["kind"] = "stone"
		"sanctum":
			d["c1"] = Color(0.22, 0.19, 0.40); d["c2"] = Color(0.12, 0.10, 0.25); d["accent"] = Color(0.88, 0.74, 0.34); d["rough"] = 0.36; d["metal"] = 0.42; d["emit"] = Color(0.28, 0.18, 0.56); d["emit_e"] = 0.20; d["kind"] = "stone"
	return d


static func get_ground_material(theme: String, _is_top: bool = false) -> StandardMaterial3D:
	# Pure tileable stone/brick/wood side material (NO repeating grass stripe on vertical cliff faces!)
	var key := "ground_side_%s" % theme
	if _cache.has(key):
		return _cache[key]
	var p := _theme_palette(theme)
	var tex := _make_surface_texture(128, 128, p["c1"], p["c2"], str(p["kind"]), theme.hash())
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = float(p["rough"])
	mat.metallic = float(p["metal"])
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	if float(p["emit_e"]) > 0.0:
		mat.emission_enabled = true
		mat.emission = p["emit"]
		mat.emission_energy_multiplier = float(p["emit_e"])
	_cache[key] = mat
	return mat


static func get_cap_material(theme: String) -> StandardMaterial3D:
	# Separate overhanging grass/snow/moss/plank cap slab material (only used on thin top cap mesh!)
	var key := "ground_cap_%s" % theme
	if _cache.has(key):
		return _cache[key]
	var p := _theme_palette(theme)
	var base: Color = p["accent"]
	var dark := base.darkened(0.24)
	var tex := _make_cap_texture(64, 64, base, dark, str(p["kind"]), theme.hash() + 33)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.78 if theme != "sanctum" and theme != "ice_castle" else 0.34
	mat.metallic = 0.35 if theme == "sanctum" else (0.18 if theme == "ice_castle" else 0.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
	_cache[key] = mat
	return mat


static func _make_surface_texture(w: int, h: int, c1: Color, c2: Color, kind: String, seed_val: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for y in range(h):
		for x in range(w):
			var n := rng.randf_range(-0.045, 0.045)
			var col := c1
			if kind == "wood":
				var plank_idx := y / 22
				var seam := (y % 22 == 0) or ((x + plank_idx * 41) % 96 == 0)
				var grain := sin(float(x) * 0.14 + float(plank_idx) * 2.1) * 0.045
				col = c2 if seam else c1.lightened((plank_idx % 3 - 1) * 0.035 + grain)
				if not seam and (y % 22 == 1):
					col = col.lightened(0.08)
			else:
				var row := y / 24
				var mortar_h := (y % 24 < 2)
				var mortar_v := ((x + (24 if row % 2 == 1 else 0)) % 48 < 2)
				var block_hash := fmod(absf(sin(float(row * 17 + ((x + (24 if row % 2 == 1 else 0)) / 48) * 31) * 43.1)), 1.0)
				if mortar_h or mortar_v:
					col = c2.darkened(0.18)
				else:
					col = c1.lerp(c2, block_hash * 0.28)
					if y % 24 == 2 or (x + (24 if row % 2 == 1 else 0)) % 48 == 2:
						col = col.lightened(0.10) # top-left stone bevel highlight!
					elif y % 24 == 23:
						col = col.darkened(0.12) # bottom bevel shadow!
			col.r = clampf(col.r + n, 0.0, 1.0)
			col.g = clampf(col.g + n, 0.0, 1.0)
			col.b = clampf(col.b + n, 0.0, 1.0)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_cap_texture(w: int, h: int, c_light: Color, c_dark: Color, kind: String, seed_val: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for y in range(h):
		for x in range(w):
			var n := rng.randf_range(-0.06, 0.06)
			var wave := 0.5 + 0.5 * sin(float(x) * 0.35 + float(y) * 0.25)
			var col := c_dark.lerp(c_light, wave * 0.72 + rng.randf() * 0.28)
			if kind == "wood" and y % 12 == 0:
				col = col.darkened(0.16)
			col.r = clampf(col.r + n, 0.0, 1.0)
			col.g = clampf(col.g + n, 0.0, 1.0)
			col.b = clampf(col.b + n, 0.0, 1.0)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func get_glow_dot_texture() -> ImageTexture:
	var key := "glow_dot_64"
	if _cache.has(key):
		return _cache[key]
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var d := Vector2(float(x) - c, float(y) - c).length() / c
			var a := clampf(1.0 - d, 0.0, 1.0)
			var core := pow(a, 2.2)
			var halo := pow(a, 1.1) * 0.55
			var val := clampf(core + halo * 0.4, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, val * val))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func get_slash_texture() -> ImageTexture:
	var key := "slash_grad_64"
	if _cache.has(key):
		return _cache[key]
	var w := 64
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var v := float(y) / float(h - 1) # 0=inner trail -> 1=razor outer edge!
		var edge := pow(v, 2.2)
		var white_hot := clampf((v - 0.72) / 0.28, 0.0, 1.0)
		for x in range(w):
			var u := float(x) / float(w - 1)
			var tip_fade := pow(sin(u * PI), 0.65)
			var a := clampf(edge * tip_fade * 1.15, 0.0, 1.0)
			var r := lerpf(0.62, 1.0, white_hot)
			var g := lerpf(0.92, 1.0, white_hot)
			var b := 1.0
			img.set_pixel(x, y, Color(r, g, b, a))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func get_emissive_material(color: Color, energy: float = 1.6, alpha: float = 1.0) -> StandardMaterial3D:
	var key := "em_%s_%.2f_%.2f" % [color.to_html(), energy, alpha]
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.25
	if alpha < 0.99:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cache[key] = mat
	return mat


static func get_simple_material(color: Color, roughness: float = 0.65, metallic: float = 0.0) -> StandardMaterial3D:
	var key := "sm_%s_%.2f_%.2f" % [color.to_html(), roughness, metallic]
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	_cache[key] = mat
	return mat
