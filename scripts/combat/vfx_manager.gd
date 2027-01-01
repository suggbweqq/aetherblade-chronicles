class_name VFXManager
extends Node3D
## Pooled soft-glowing particle bursts, shockwaves, slash rings, and floating damage numbers.

var _spark_pool: ObjectPool
var _label_pool: ObjectPool
var _ring_pool: ObjectPool
var _spark_mesh: QuadMesh
var _ring_mesh: TorusMesh
var _spark_mat_cache: Dictionary = {}
var _ring_mat_cache: Dictionary = {}
var _active_fx: Array[Dictionary] = []


func _ready() -> void:
	set_process(false) # Idle-sleep: zero CPU cost when no VFX are playing!
	_spark_mesh = QuadMesh.new()
	_spark_mesh.size = Vector2(0.32, 0.32)

	_ring_mesh = TorusMesh.new()
	_ring_mesh.inner_radius = 0.35
	_ring_mesh.outer_radius = 0.50
	_ring_mesh.rings = 20
	_ring_mesh.ring_segments = 8

	_spark_pool = ObjectPool.new()
	_spark_pool.name = "SparkPool"
	add_child(_spark_pool)
	_spark_pool.configure(self, _make_spark, 24, 64)

	_ring_pool = ObjectPool.new()
	_ring_pool.name = "RingPool"
	add_child(_ring_pool)
	_ring_pool.configure(self, _make_ring, 6, 16)

	_label_pool = ObjectPool.new()
	_label_pool.name = "LabelPool"
	add_child(_label_pool)
	_label_pool.configure(self, _make_label, 12, 28)


func _make_spark() -> Node3D:
	var m := MeshInstance3D.new()
	m.mesh = _spark_mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _make_ring() -> Node3D:
	var m := MeshInstance3D.new()
	m.mesh = _ring_mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _make_label() -> Node3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 44
	l.outline_size = 10
	l.pixel_size = 0.012
	return l


func _process(delta: float) -> void:
	if _active_fx.is_empty():
		set_process(false)
		return
	var i := _active_fx.size() - 1
	while i >= 0:
		var fx: Dictionary = _active_fx[i]
		fx["life"] = float(fx["life"]) + delta
		var t := float(fx["life"]) / float(fx["dur"])
		var node: Node3D = fx["node"]
		if not is_instance_valid(node) or t >= 1.0:
			var pool: ObjectPool = fx["pool"]
			if pool != null and is_instance_valid(node):
				pool.release(node)
			_active_fx.remove_at(i)
		else:
			var kind := str(fx["kind"])
			if kind == "spark":
				var vel: Vector3 = fx["vel"]
				vel.y -= float(fx["grav"]) * delta
				fx["vel"] = vel
				node.position += vel * delta
				node.scale = Vector3.ONE * lerpf(float(fx["scale0"]), 0.12, t)
			elif kind == "ring":
				var s := lerpf(0.4, float(fx["scale1"]), t)
				node.scale = Vector3(s, s, s * 0.4)
				var mat := node.get("material_override") as StandardMaterial3D
				if mat != null:
					mat.albedo_color.a = (1.0 - t) * 0.85
			elif kind == "label":
				node.position += Vector3(0.0, 1.55 * delta, 0.0)
				(node as Label3D).modulate.a = 1.0 - t * t
		i -= 1
	if _active_fx.is_empty():
		set_process(false)


func _get_spark_mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html(false)
	if _spark_mat_cache.has(key):
		return _spark_mat_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ProceduralTextures.get_glow_dot_texture()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.95)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat_cache[key] = mat
	return mat


func spawn_burst(pos: Vector3, color: Color, count: int = 8, speed: float = 6.5, grav: float = 14.0, size: float = 1.0) -> void:
	var actual := maxi(2, int(round(float(count) * GraphicsManager.particles_multiplier())))
	var mat := _get_spark_mat(color)
	for i in range(actual):
		var sp := _spark_pool.acquire() as MeshInstance3D
		if sp == null:
			break
		sp.material_override = mat
		sp.position = pos + Vector3(randf_range(-0.18, 0.18), randf_range(-0.18, 0.18), randf_range(-0.12, 0.12))
		sp.scale = Vector3.ONE * size
		var ang := randf() * TAU
		var spd := randf_range(speed * 0.4, speed)
		var vel := Vector3(cos(ang) * spd, absf(sin(ang)) * spd + 1.4, randf_range(-1.5, 1.5))
		_active_fx.append({"kind": "spark", "node": sp, "pool": _spark_pool, "life": 0.0, "dur": randf_range(0.24, 0.46), "vel": vel, "grav": grav, "scale0": size})
	set_process(true)


func spawn_ring(pos: Vector3, color: Color, end_scale: float = 2.4, duration: float = 0.28, vertical: bool = false) -> void:
	var r := _ring_pool.acquire() as MeshInstance3D
	if r == null:
		return
	var mat := r.material_override as StandardMaterial3D
	if mat == null:
		mat = StandardMaterial3D.new()
		mat.emission_enabled = true
		mat.emission_energy_multiplier = 2.2
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		r.material_override = mat
	mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	mat.emission = color
	r.position = pos
	r.rotation = Vector3(0.0, 0.0, 0.0) if vertical else Vector3(PI * 0.5, 0.0, 0.0)
	r.scale = Vector3.ONE * 0.4
	_active_fx.append({"kind": "ring", "node": r, "pool": _ring_pool, "life": 0.0, "dur": duration, "scale1": end_scale})
	set_process(true)


func spawn_damage_text(pos: Vector3, text: String, color: Color = Color(1.0, 0.92, 0.35), scale_mult: float = 1.0) -> void:
	var l := _label_pool.acquire() as Label3D
	if l == null:
		return
	l.text = text
	l.modulate = color
	l.position = pos + Vector3(randf_range(-0.3, 0.3), 1.45, 0.5)
	l.scale = Vector3.ONE * scale_mult
	_active_fx.append({"kind": "label", "node": l, "pool": _label_pool, "life": 0.0, "dur": 0.72})
	set_process(true)


func clear_all() -> void:
	_active_fx.clear()
	set_process(false)
	_spark_pool.release_all()
	_ring_pool.release_all()
	_label_pool.release_all()
