extends Node3D
## Orchestrates active zone loading, transitions, camera, player, VFX, HUD, and menus.

var _zone_root: Node3D
var _proj_root: Node3D
var _pickups_root: Node3D
var _vfx: VFXManager
var _player: PlayerController
var _camera: SideCamera25D
var _hud: CanvasLayer
var _post_fx: PostFXOverlay
var _menu: CanvasLayer
var _transitioning: bool = false


func _ready() -> void:
	GameState.is_in_game = true
	GameState.is_paused = false

	_zone_root = Node3D.new(); _zone_root.name = "ZoneRoot"; add_child(_zone_root)
	_proj_root = Node3D.new(); _proj_root.name = "ProjectilesRoot"; add_child(_proj_root)
	_pickups_root = Node3D.new(); _pickups_root.name = "PickupsRoot"; add_child(_pickups_root)
	_vfx = VFXManager.new(); _vfx.name = "VFX"; add_child(_vfx)

	_camera = SideCamera25D.new(); _camera.name = "SideCamera"; add_child(_camera)

	_player = PlayerController.new(); _player.name = "Player"
	_player.vfx = _vfx
	_player.projectiles_parent = _proj_root
	add_child(_player)
	_camera.target = _player
	_player.camera_rumble_requested.connect(func(i: float, d: float) -> void: _camera.rumble(i, d))
	_player.player_died.connect(func() -> void:
		_hud.call("set_controls_visible", false)
		_menu.call("show_death")
	)

	_post_fx = PostFXOverlay.new()
	_post_fx.name = "PostFX"
	_post_fx.set_player(_player)
	add_child(_post_fx)
	_player.sword_hitbox.hit_landed.connect(func(_t: Node, _d: float) -> void: _post_fx.trigger_blur_pulse(0.009))
	_player.spell_cast.connect(func(_sid: String) -> void: _post_fx.trigger_blur_pulse(0.011))

	var hud_script: GDScript = load("res://scripts/ui/touch_hud.gd")
	_hud = CanvasLayer.new()
	_hud.set_script(hud_script)
	_hud.set("player", _player)
	add_child(_hud)

	var menu_script: GDScript = load("res://scripts/ui/menu_overlay.gd")
	_menu = CanvasLayer.new()
	_menu.set_script(menu_script)
	add_child(_menu)

	_hud.connect("pause_requested", func() -> void:
		_hud.call("set_controls_visible", false)
		_menu.call("open_tab", "stats")
	)
	_hud.connect("menu_requested", func(tab: String) -> void:
		_hud.call("set_controls_visible", false)
		_menu.call("open_tab", tab)
	)
	_menu.connect("resume_requested", func() -> void:
		_hud.call("set_controls_visible", true)
	)
	_menu.connect("edit_controls_requested", func() -> void:
		_hud.call("set_controls_visible", true)
		_hud.call("enter_edit_mode")
	)
	_menu.connect("respawn_requested", _respawn_at_checkpoint)

	GameState.zone_transition_requested.connect(_transition_to_zone)
	GameState.campaign_completed.connect(func() -> void:
		_hud.call("set_controls_visible", false)
		_menu.call("show_victory")
	)

	_load_zone(GameState.current_zone, GameState.current_spawn)
	_register_web_preview_bridge()


var _js_warp_cb: Variant = null

func _register_web_preview_bridge() -> void:
	# Strictly debug Web preview helper so automated visual QA can inspect all 11 zones & 3 bosses.
	if OS.has_feature("web") and OS.is_debug_build():
		_js_warp_cb = JavaScriptBridge.create_callback(func(args: Array) -> void:
			if args.size() >= 1:
				var zid := str(args[0])
				var sid := str(args[1]) if args.size() >= 2 else ""
				_load_zone(zid, sid)
				if args.size() >= 4:
					_player.global_position = Vector3(float(args[2]), float(args[3]), 0.0)
					_player.velocity = Vector3.ZERO
					_camera.snap_to_target()
		)
		var win: Variant = JavaScriptBridge.get_interface("window")
		if win != null:
			win.__warpZone = _js_warp_cb


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			if bool(_hud.call("is_edit_mode")):
				_hud.call("exit_edit_mode", true)
			elif _menu.visible:
				_menu.call("close_all")
			else:
				_hud.call("set_controls_visible", false)
				_menu.call("open_tab", "stats")


func _load_zone(zone_id: String, spawn_id: String) -> void:
	# Immediately lock portals so spawn placement/broadphase & deferred queue_free can never ping-pong!
	GameState.set_meta("portal_lock_until", Time.get_ticks_msec() + 900)
	for c in _zone_root.get_children():
		if c is Area3D:
			(c as Area3D).monitoring = false
			(c as Area3D).monitorable = false
			(c as Area3D).collision_mask = 0
			if c.is_in_group("zone_portal"):
				c.remove_from_group("zone_portal")
		c.set_physics_process(false)
		c.set_process(false)
		c.queue_free()
	for c in _proj_root.get_children():
		c.queue_free()
	for c in _pickups_root.get_children():
		c.queue_free()
	_vfx.clear_all()
	GameState.set_phase_mode(false)
	if GameState.has_meta("nearby_interact"):
		GameState.remove_meta("nearby_interact")
		GameState.remove_meta("nearby_label")
	GameState.boss_bar_changed.emit(false, "", 0.0, 1.0, 1)

	GameState.current_zone = zone_id
	GameState.current_spawn = spawn_id
	GameState.mark_zone_visited(zone_id)

	var info := ZoneBuilder.build_zone(_zone_root, zone_id, _vfx, _proj_root, _pickups_root)
	var spawn_pos := ZoneBuilder.get_spawn_pos(zone_id, spawn_id)
	_player.global_position = spawn_pos + Vector3(0.0, 0.08, 0.0)
	_player.velocity = Vector3.ZERO
	_player.set("_was_on_floor", true)
	_player.set("_spawn_grace", 0.32)
	_player.set("_last_safe_pos", _player.global_position)

	_camera.set_bounds(info["bounds_min"], info["bounds_max"])
	_camera.snap_to_target()

	var zdef := GameData.get_zone(zone_id)
	if _post_fx != null:
		_post_fx.apply_biome_grade(str(info["theme"]))
	_hud.call("set_zone_banner", str(zdef.get("name", zone_id)))
	AudioManager.play_music(str(info["music"]))
	AudioManager.play_ambient(str(info["theme"]))
	SaveManager.save_game()


func _transition_to_zone(zone_id: String, spawn_id: String) -> void:
	if _transitioning:
		return
	_transitioning = true
	call_deferred("_finish_transition", zone_id, spawn_id)


func _finish_transition(zone_id: String, spawn_id: String) -> void:
	_load_zone(zone_id, spawn_id)
	_transitioning = false


func _respawn_at_checkpoint() -> void:
	_load_zone(GameState.checkpoint_zone, GameState.checkpoint_spawn)
	if GameState.has_checkpoint_pos and GameState.checkpoint_zone == GameState.current_zone:
		_player.respawn_at(GameState.checkpoint_pos)
	else:
		_player.respawn_at(ZoneBuilder.get_spawn_pos(GameState.current_zone, GameState.current_spawn))
	_hud.call("set_controls_visible", true)
