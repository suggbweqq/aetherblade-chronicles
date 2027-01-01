class_name ProceduralTextures
extends RefCounted
## Generates crisp, tileable procedural albedo/bump textures per biome with caching.

static var _cache: Dictionary = {}


static func get_ground_material(theme: String, is_top: bool = false) -> StandardMaterial3D:
	var key := "ground_%s_%s" % [theme, "top" if is_top else "side"]
	if _cache.has(key):
		return _cache[key]

	var c1 := Color(0.28, 0.24, 0.2)
	var c2 := Color(0.2, 0.17, 0.14)
	var accent := Color(0.25, 0.56, 0.3)
	var roughness := 0.88
	var metallic := 0.0
	var emit := Color(0, 0, 0)
	var emit_e := 0.0

	match theme:
		"forest":
			c1 = Color(0.32, 0.24, 0.16)
			c2 = Color(0.22, 0.16, 0.11)
			accent = Color(0.24, 0.58, 0.28)
		"interior":
			c1 = Color(0.42, 0.28, 0.17)
			c2 = Color(0.28, 0.18, 0.1)
			accent = Color(0.56, 0.38, 0.22)
			roughness = 0.72
		"cave":
			c1 = Color(0.2, 0.26, 0.35)
			c2 = Color(0.12, 0.16, 0.24)
			accent = Color(0.32, 0.54, 0.72)
			roughness = 0.74
		"ruins":
			c1 = Color(0.42, 0.41, 0.35)
			c2 = Color(0.28, 0.29, 0.24)
			accent = Color(0.28, 0.48, 0.3)
			roughness = 0.84
		"graveyard":
			c1 = Color(0.26, 0.24, 0.31)
			c2 = Color(0.16, 0.14, 0.21)
			accent = Color(0.36, 0.38, 0.42)
			roughness = 0.9
		"snow":
			c1 = Color(0.48, 0.58, 0.68)
			c2 = Color(0.34, 0.43, 0.54)
			accent = Color(0.9, 0.96, 1.0)
			roughness = 0.62
		"ice_castle":
			c1 = Color(0.26, 0.46, 0.64)
			c2 = Color(0.16, 0.31, 0.48)
			accent = Color(0.72, 0.91, 1.0)
			roughness = 0.28
			metallic = 0.25
		"castle":
			c1 = Color(0.28, 0.21, 0.24)
			c2 = Color(0.17, 0.13, 0.16)
			accent = Color(0.46, 0.28, 0.26)
			roughness = 0.8
		"sanctum":
			c1 = Color(0.24, 0.2, 0.42)
			c2 = Color(0.14, 0.12, 0.28)
			accent = Color(0.84, 0.71, 0.36)
			roughness = 0.38
			metallic = 0.4
			emit = Color(0.28, 0.18, 0.55)
			emit_e = 0.18

	var tex := _make_block_texture(64, 64, c1, c2, accent, is_top, theme.hash())
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = roughness
	mat.metallic = metallic
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.42, 0.42, 0.42)
	if emit_e > 0.0:
		mat.emission_enabled = true
		mat.emission = emit
		mat.emission_energy_multiplier = emit_e
	_cache[key] = mat
	return mat


static func _make_block_texture(w: int, h: int, c1: Color, c2: Color, accent: Color, is_top: bool, seed_val: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + (99 if is_top else 7)
	for y in range(h):
		for x in range(w):
			var mortar := (y % 16 == 0) or ((x + (16 if (y / 16) % 2 == 1 else 0)) % 32 == 0)
			var n := rng.randf_range(-0.06, 0.06)
			var col := c2 if mortar else c1
			if not mortar and (y % 16 == 1):
				col = col.lightened(0.08)
			if is_top and y < 14 + int(3.0 * sin(float(x) * 0.45)):
				col = accent.lerp(accent.lightened(0.1), rng.randf() * 0.5)
			elif not is_top and y < 5:
				col = accent.lerp(c1, float(y) / 5.0)
			col.r = clampf(col.r + n, 0.0, 1.0)
			col.g = clampf(col.g + n, 0.0, 1.0)
			col.b = clampf(col.b + n, 0.0, 1.0)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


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
