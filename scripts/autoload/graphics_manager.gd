extends Node
## Adaptive graphics quality presets for smooth Android frame pacing.

signal preset_changed(preset: int)

const PRESET_LOW: int = 0
const PRESET_MEDIUM: int = 1
const PRESET_HIGH: int = 2

var current_preset: int = PRESET_MEDIUM


func _ready() -> void:
	GameState.settings_changed.connect(_on_settings_changed)
	apply_preset(GameState.graphics_preset)


func _on_settings_changed() -> void:
	if GameState.graphics_preset != current_preset:
		apply_preset(GameState.graphics_preset)


func apply_preset(preset: int) -> void:
	current_preset = clampi(preset, PRESET_LOW, PRESET_HIGH)
	GameState.graphics_preset = current_preset
	var vp := get_viewport()
	if vp != null:
		match current_preset:
			PRESET_LOW:
				vp.scaling_3d_scale = 0.72
				vp.msaa_3d = Viewport.MSAA_DISABLED
			PRESET_MEDIUM:
				vp.scaling_3d_scale = 0.90
				vp.msaa_3d = Viewport.MSAA_DISABLED
			PRESET_HIGH:
				vp.scaling_3d_scale = 1.0
				vp.msaa_3d = Viewport.MSAA_2X
	preset_changed.emit(current_preset)


func shadows_enabled() -> bool:
	return current_preset >= PRESET_MEDIUM


func particles_multiplier() -> float:
	match current_preset:
		PRESET_LOW: return 0.45
		PRESET_MEDIUM: return 0.8
		_: return 1.0


func preset_name(p: int) -> String:
	match p:
		PRESET_LOW: return "Low (Battery Saver)"
		PRESET_MEDIUM: return "Medium (Balanced)"
		_: return "High (Visuals)"
