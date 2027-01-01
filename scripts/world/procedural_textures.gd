class_name ProceduralTextures
extends RefCounted
## PBR texture synthesizer: Albedo, Displacement (heightmap), Ambient Occlusion, Roughness, Clearcoat & Equirectangular HDRI Sky.

static var _cache: Dictionary = {}


static func _theme_palette(theme: String) -> Dictionary:
	var d := {
		"c1": Color(0.32, 0.28, 0.24), "c2": Color(0.19, 0.16, 0.14), "accent": Color(0.22, 0.56, 0.26),
		"rough": 0.86, "metal": 0.0, "clearcoat": 0.0, "cc_rough": 0.35, "height_scale": 1.8,
		"emit": Color(0, 0, 0), "emit_e": 0.0, "kind": "stone"
	}
	match theme:
		"forest":
			d["c1"] = Color(0.38, 0.34, 0.26); d["c2"] = Color(0.21, 0.18, 0.14); d["accent"] = Color(0.20, 0.54, 0.25)
			d["clearcoat"] = 0.08; d["height_scale"] = 2.0
		"interior":
			d["c1"] = Color(0.42, 0.27, 0.16); d["c2"] = Color(0.24, 0.15, 0.09); d["accent"] = Color(0.56, 0.38, 0.22)
			d["rough"] = 0.62; d["clearcoat"] = 0.28; d["cc_rough"] = 0.28; d["height_scale"] = 1.4; d["kind"] = "wood"
		"cave":
			d["c1"] = Color(0.20, 0.26, 0.36); d["c2"] = Color(0.11, 0.15, 0.22); d["accent"] = Color(0.32, 0.58, 0.78)
			d["rough"] = 0.54; d["clearcoat"] = 0.45; d["cc_rough"] = 0.22; d["height_scale"] = 2.4
		"ruins":
			d["c1"] = Color(0.42, 0.42, 0.36); d["c2"] = Color(0.25, 0.26, 0.22); d["accent"] = Color(0.24, 0.50, 0.28)
			d["rough"] = 0.78; d["clearcoat"] = 0.12; d["height_scale"] = 2.3
		"graveyard":
			d["c1"] = Color(0.26, 0.24, 0.33); d["c2"] = Color(0.15, 0.13, 0.20); d["accent"] = Color(0.36, 0.38, 0.46)
			d["rough"] = 0.80; d["clearcoat"] = 0.18; d["cc_rough"] = 0.32; d["height_scale"] = 2.2
		"snow":
			d["c1"] = Color(0.42, 0.52, 0.64); d["c2"] = Color(0.27, 0.35, 0.46); d["accent"] = Color(0.74, 0.85, 0.94)
			d["rough"] = 0.58; d["clearcoat"] = 0.32; d["cc_rough"] = 0.26; d["height_scale"] = 2.0
		"ice_castle":
			d["c1"] = Color(0.24, 0.44, 0.64); d["c2"] = Color(0.14, 0.28, 0.44); d["accent"] = Color(0.76, 0.93, 1.0)
			d["rough"] = 0.26; d["metal"] = 0.28; d["clearcoat"] = 0.88; d["cc_rough"] = 0.08; d["height_scale"] = 1.9
		"castle":
			d["c1"] = Color(0.29, 0.21, 0.24); d["c2"] = Color(0.16, 0.11, 0.14); d["accent"] = Color(0.50, 0.28, 0.24)
			d["rough"] = 0.72; d["clearcoat"] = 0.22; d["cc_rough"] = 0.30; d["height_scale"] = 2.4
		"sanctum":
			d["c1"] = Color(0.22, 0.19, 0.40); d["c2"] = Color(0.12, 0.10, 0.25); d["accent"] = Color(0.88, 0.74, 0.34)
			d["rough"] = 0.34; d["metal"] = 0.42; d["clearcoat"] = 0.75; d["cc_rough"] = 0.12; d["height_scale"] = 1.8
			d["emit"] = Color(0.28, 0.18, 0.56); d["emit_e"] = 0.20
	return d


static func _get_pbr_maps(theme: String) -> Dictionary:
	var key := "pbr_maps_%s" % theme
	if _cache.has(key):
		return _cache[key]
	var p := _theme_palette(theme)
	var w := 128
	var h := 128
	var img_albedo := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var img_height := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var img_ao := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var img_rough := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var c1: Color = p["c1"]
	var c2: Color = p["c2"]
	var kind := str(p["kind"])
	var base_r := float(p["rough"])

	var rng := RandomNumberGenerator.new()
	rng.seed = theme.hash()
	for y in range(h):
		for x in range(w):
			var n := rng.randf_range(-0.045, 0.045)
			var col := c1
			var h_val := 0.72
			var ao_val := 0.96
			var r_val := base_r

			if kind == "wood":
				var plank_idx := y / 22
				var seam_h := (y % 22 == 0)
				var seam_v := ((x + plank_idx * 41) % 96 == 0)
				var seam := seam_h or seam_v
				var grain := sin(float(x) * 0.14 + float(plank_idx) * 2.1) * 0.045
				col = c2 if seam else c1.lightened((plank_idx % 3 - 1) * 0.035 + grain)
				if not seam and (y % 22 == 1):
					col = col.lightened(0.08)
				h_val = 0.22 if seam else clampf(0.76 + grain * 1.4, 0.4, 0.98)
				ao_val = 0.42 if seam else (0.78 if (y % 22 <= 2) else 1.0)
				r_val = 0.90 if seam else clampf(base_r - grain * 0.8, 0.22, 0.92)
			else:
				var row := y / 24
				var ox := x + (24 if row % 2 == 1 else 0)
				var mortar_h := (y % 24 < 2)
				var mortar_v := (ox % 48 < 2)
				var near_m := (y % 24 < 4) or (ox % 48 < 4) or (y % 24 > 21) or (ox % 48 > 45)
				var block_hash := fmod(absf(sin(float(row * 17 + (ox / 48) * 31) * 43.1)), 1.0)
				if mortar_h or mortar_v:
					col = c2.darkened(0.18)
					h_val = 0.14 # Deep mortar groove for Displacement/Parallax!
					ao_val = 0.36 # Strong crevice AO!
					r_val = 0.95 # Matte mortar
				else:
					col = c1.lerp(c2, block_hash * 0.28)
					if y % 24 == 2 or ox % 48 == 2:
						col = col.lightened(0.10)
					elif y % 24 == 23:
						col = col.darkened(0.12)
					h_val = clampf(0.78 + block_hash * 0.18 + n * 1.2, 0.4, 1.0)
					ao_val = 0.76 if near_m else 1.0
					r_val = clampf(base_r + (block_hash - 0.5) * 0.24 + n, 0.12, 0.98)

			col.r = clampf(col.r + n, 0.0, 1.0)
			col.g = clampf(col.g + n, 0.0, 1.0)
			col.b = clampf(col.b + n, 0.0, 1.0)
			img_albedo.set_pixel(x, y, col)
			img_height.set_pixel(x, y, Color(h_val, h_val, h_val, 1.0))
			img_ao.set_pixel(x, y, Color(ao_val, ao_val, ao_val, 1.0))
			img_rough.set_pixel(x, y, Color(r_val, r_val, r_val, 1.0))

	var out := {
		"albedo": ImageTexture.create_from_image(img_albedo),
		"height": ImageTexture.create_from_image(img_height),
		"ao": ImageTexture.create_from_image(img_ao),
		"rough": ImageTexture.create_from_image(img_rough),
	}
	_cache[key] = out
	return out


static func get_ground_material(theme: String, _is_top: bool = false) -> StandardMaterial3D:
	var key := "ground_pbr_%s" % theme
	if _cache.has(key):
		return _cache[key]
	var p := _theme_palette(theme)
	var maps := _get_pbr_maps(theme)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = maps["albedo"]
	# Roughness map (5)
	mat.roughness = 1.0
	mat.roughness_texture = maps["rough"]
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.metallic = float(p["metal"])
	# Ambient Occlusion map (3)
	mat.ao_enabled = true
	mat.ao_texture = maps["ao"]
	mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.ao_light_affect = 0.65
	# Displacement / Parallax Height Map (1)
	mat.heightmap_enabled = true
	mat.heightmap_texture = maps["height"]
	mat.heightmap_scale = float(p["height_scale"])
	mat.heightmap_deep_parallax = true
	mat.heightmap_min_layers = 2
	mat.heightmap_max_layers = 5 # Crisp mortar parallax at ~2x lower fragment cost on Adreno/Mali GPUs!
	# Clearcoat sheen (2)
	var cc := float(p["clearcoat"])
	if cc > 0.01:
		mat.clearcoat_enabled = true
		mat.clearcoat = cc
		mat.clearcoat_roughness = float(p["cc_rough"])
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.uv1_triplanar = false # Required so Godot executes real deep-parallax Displacement Mapping!
	mat.uv1_scale = Vector3(1.0, 1.0, 1.0)
	if float(p["emit_e"]) > 0.0:
		mat.emission_enabled = true
		mat.emission = p["emit"]
		mat.emission_energy_multiplier = float(p["emit_e"])
	_cache[key] = mat
	return mat


static func get_cap_material(theme: String) -> StandardMaterial3D:
	var key := "ground_cap_%s" % theme
	if _cache.has(key):
		return _cache[key]
	var p := _theme_palette(theme)
	var base: Color = p["accent"]
	var dark := base.darkened(0.24)
	var tex := _make_cap_texture(64, 64, base, dark, str(p["kind"]), theme.hash() + 33)
	var maps := _get_pbr_maps(theme)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.72 if theme != "sanctum" and theme != "ice_castle" else 0.24
	mat.metallic = 0.35 if theme == "sanctum" else (0.18 if theme == "ice_castle" else 0.0)
	mat.ao_enabled = true
	mat.ao_texture = maps["ao"]
	mat.ao_light_affect = 0.35
	if float(p["clearcoat"]) > 0.15:
		mat.clearcoat_enabled = true
		mat.clearcoat = float(p["clearcoat"])
		mat.clearcoat_roughness = float(p["cc_rough"])
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
	_cache[key] = mat
	return mat


static func make_tiled_box_mesh(size: Vector3, tile_m: float = 3.2) -> ArrayMesh:
	# Cached BoxMesh with uniform world-space UV tiling per face (zero stretching, shared GPU VBO, real Displacement/AO!)
	var key := "tbox_%.2f_%.2f_%.2f_%.2f" % [size.x, size.y, size.z, tile_m]
	if _cache.has(key):
		return _cache[key]
	var bm := BoxMesh.new()
	bm.size = size
	var arr := bm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var out_uvs := PackedVector2Array()
	out_uvs.resize(uvs.size())
	var inv_t := 1.0 / maxf(0.5, tile_m)
	for i in range(verts.size()):
		var v := verts[i]
		var n := norms[i]
		var ax := absf(n.x)
		var ay := absf(n.y)
		var az := absf(n.z)
		if ay >= ax and ay >= az:
			out_uvs[i] = Vector2((v.x + size.x * 0.5) * inv_t, (v.z + size.z * 0.5) * inv_t)
		elif ax >= az:
			out_uvs[i] = Vector2((v.z + size.z * 0.5) * inv_t, (size.y * 0.5 - v.y) * inv_t)
		else:
			out_uvs[i] = Vector2((v.x + size.x * 0.5) * inv_t, (size.y * 0.5 - v.y) * inv_t)
	arr[Mesh.ARRAY_TEX_UV] = out_uvs
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_cache[key] = am
	return am


static func get_hdri_sky_texture(theme: String, top_col: Color, bot_col: Color, sun_col: Color) -> ImageTexture:
	# Equirectangular 256x128 panoramic HDR-style sky (off-axis atmospheric glow, stars, clouds, nebula)
	var key := "hdri_sky_v2_%s_%s_%s" % [theme, top_col.to_html(), bot_col.to_html()]
	if _cache.has(key):
		return _cache[key]
	var w := 256
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var is_night := theme in ["cave", "graveyard", "castle", "sanctum", "interior"]
	var rng := RandomNumberGenerator.new()
	rng.seed = theme.hash() + 777
	# Place celestial glow high & off-center so it never creates a bullseye behind the hero or 3D eclipse!
	var sun_u := 0.24
	var sun_v := 0.17
	for y in range(h):
		var v := float(y) / float(h - 1) # 0=zenith, 0.5=horizon, 1=nadir
		for x in range(w):
			var u := float(x) / float(w - 1)
			var col := Color.BLACK
			if v <= 0.52:
				var ht := pow(clampf(v / 0.52, 0.0, 1.0), 1.35)
				col = top_col.lerp(bot_col, ht)
				# Atmospheric horizon scatter band
				var scat := exp(-pow((v - 0.50) * 14.0, 2.0))
				col = col.lerp(sun_col.lightened(0.25), scat * (0.24 if is_night else 0.44))
				# Soft panoramic cloud bands (or cosmic nebula in sanctum!)
				var cloud := sin(u * TAU * 4.0 + v * 10.0) * sin(u * TAU * 7.0 - v * 6.0)
				if cloud > 0.25 and v < 0.48:
					var ct := (cloud - 0.25) * 0.30
					if theme == "sanctum":
						col = col.lerp(Color(0.68, 0.34, 0.96), ct * 1.3)
					elif theme == "castle":
						col = col.lerp(Color(0.86, 0.28, 0.18), ct * 1.1)
					else:
						col = col.lerp(bot_col.lightened(0.32), ct)
				# Subtle broad sky ambient glow (never a harsh dot behind the camera sightline)
				var du := minf(absf(u - sun_u), 1.0 - absf(u - sun_u))
				var dv := v - sun_v
				var d := Vector2(du * 2.0, dv).length()
				var halo := exp(-d * d * 12.0) * (0.22 if is_night else 0.34)
				col = col.lerp(sun_col.lightened(0.35), clampf(halo, 0.0, 0.42))
				# Subtle stars in night/cosmic skies
				if is_night and v < 0.44 and rng.randf() > 0.992:
					col = col.lerp(Color(0.95, 0.97, 1.0), rng.randf_range(0.50, 0.88))
			else:
				var gt := clampf((v - 0.52) / 0.48, 0.0, 1.0)
				col = bot_col.darkened(0.18).lerp(top_col.darkened(0.58), gt)
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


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
		var v := float(y) / float(h - 1)
		var edge := pow(v, 2.2)
		var white_hot := clampf((v - 0.72) / 0.28, 0.0, 1.0)
		for x in range(w):
			var u := float(x) / float(w - 1)
			var tip_fade := pow(sin(u * PI), 0.65)
			var a := clampf(edge * tip_fade * 1.15, 0.0, 1.0)
			img.set_pixel(x, y, Color(lerpf(0.62, 1.0, white_hot), lerpf(0.92, 1.0, white_hot), 1.0, a))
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
