class_name ModelLoader
extends RefCounted
## Cached loader for sculpted glTF 2.0 (.glb) 3D models with safe material tint & hit-flash helpers.

static var _cache: Dictionary = {}


static func instantiate_glb(res_path: String) -> Node3D:
	if not _cache.has(res_path):
		var res: Resource = load(res_path)
		if res is PackedScene:
			_cache[res_path] = res
		else:
			push_error("ModelLoader: Failed to load GLB PackedScene at %s" % res_path)
			return Node3D.new()
	var packed: PackedScene = _cache[res_path]
	var inst := packed.instantiate() as Node3D
	return inst if inst != null else Node3D.new()


static func collect_meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		out.append(root as MeshInstance3D)
	for c in root.get_children():
		out.append_array(collect_meshes(c))
	return out


static func make_unique_materials(root: Node) -> Array[StandardMaterial3D]:
	var mats: Array[StandardMaterial3D] = []
	for mi in collect_meshes(root):
		var mesh := mi.mesh
		if mesh == null:
			continue
		for si in range(mesh.get_surface_count()):
			var src := mi.get_active_material(si)
			if src is StandardMaterial3D:
				var dup := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
				mi.set_surface_override_material(si, dup)
				mats.append(dup)
			elif src == null:
				var fresh := StandardMaterial3D.new()
				mi.set_surface_override_material(si, fresh)
				mats.append(fresh)
	return mats


static func set_flash(mats: Array[StandardMaterial3D], enabled: bool, color: Color = Color(1.0, 0.25, 0.25), energy: float = 1.6) -> void:
	for m in mats:
		if m == null:
			continue
		if enabled:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = energy
		else:
			m.emission_enabled = false
