class_name PostFXOverlay
extends CanvasLayer
## Cross-platform directional screen-space Motion Blur + cinematic Color Grading & soft vignette.

const POST_SHADER := """
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 blur_dir = vec2(0.0, 0.0);
uniform float blur_strength = 0.0;
uniform vec3 grade_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float vignette_strength = 0.24;
uniform float contrast_boost = 1.06;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen_tex, uv).rgb;

	// Velocity-driven directional Motion Blur (5-tap fast mobile kernel)
	if (blur_strength > 0.002) {
		vec2 step_uv = blur_dir * blur_strength;
		col = col * 0.36
			+ texture(screen_tex, clamp(uv + step_uv, vec2(0.0), vec2(1.0))).rgb * 0.22
			+ texture(screen_tex, clamp(uv - step_uv, vec2(0.0), vec2(1.0))).rgb * 0.22
			+ texture(screen_tex, clamp(uv + step_uv * 2.0, vec2(0.0), vec2(1.0))).rgb * 0.10
			+ texture(screen_tex, clamp(uv - step_uv * 2.0, vec2(0.0), vec2(1.0))).rgb * 0.10;
	}

	// Subtle per-biome color grading tint & S-curve contrast
	col = (col - 0.5) * contrast_boost + 0.5;
	col *= grade_tint;

	// Soft cinematic edge vignette
	vec2 d = uv - vec2(0.5);
	float vig = smoothstep(0.42, 0.92, length(d) * 1.15);
	col *= 1.0 - vig * vignette_strength;

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
"""

static var _cached_shader: Shader = null

var _rect: ColorRect
var _mat: ShaderMaterial
var _player: Node3D = null
var _pulse_blur: float = 0.0
var _last_blur_dir: Vector2 = Vector2.ZERO
var _last_blur_str: float = -1.0


func _ready() -> void:
	layer = 5 # Beneath HUD (layer=10) so buttons & text stay razor-sharp!
	_rect = ColorRect.new()
	_rect.name = "PostFXRect"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _cached_shader == null:
		_cached_shader = Shader.new()
		_cached_shader.code = POST_SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = _cached_shader
	_rect.material = _mat
	add_child(_rect)
	apply_biome_grade("forest")


func set_player(p: Node3D) -> void:
	_player = p


func trigger_blur_pulse(strength: float = 0.012) -> void:
	_pulse_blur = maxf(_pulse_blur, strength)


func apply_biome_grade(theme: String) -> void:
	if _mat == null:
		return
	var tint := Color(1.0, 1.0, 1.0)
	var vig := 0.22
	var cont := 1.05
	match theme:
		"interior": tint = Color(1.05, 0.98, 0.90); vig = 0.28; cont = 1.06
		"forest": tint = Color(0.98, 1.03, 0.98); vig = 0.18; cont = 1.04
		"cave": tint = Color(0.92, 0.99, 1.08); vig = 0.22; cont = 1.04
		"ruins": tint = Color(1.02, 1.02, 0.94); vig = 0.22; cont = 1.05
		"graveyard": tint = Color(0.94, 0.92, 1.08); vig = 0.26; cont = 1.07
		"snow": tint = Color(0.94, 0.99, 1.06); vig = 0.16; cont = 1.03
		"ice_castle": tint = Color(0.88, 0.97, 1.08); vig = 0.20; cont = 1.05
		"castle": tint = Color(1.08, 0.93, 0.90); vig = 0.28; cont = 1.06
		"sanctum": tint = Color(1.0, 0.94, 1.08); vig = 0.26; cont = 1.07
	_mat.set_shader_parameter("grade_tint", tint)
	_mat.set_shader_parameter("vignette_strength", vig)
	_mat.set_shader_parameter("contrast_boost", cont)


func _process(delta: float) -> void:
	if _mat == null:
		return
	var enabled := GraphicsManager.current_preset >= GraphicsManager.PRESET_MEDIUM
	if _rect.visible != enabled:
		_rect.visible = enabled
	if not enabled:
		return
	if _pulse_blur > 0.0:
		_pulse_blur = maxf(0.0, _pulse_blur - delta * 0.055)
	var b_dir := Vector2(1.0, 0.0)
	var b_str := _pulse_blur
	if _player != null and is_instance_valid(_player) and "velocity" in _player:
		var vel: Vector3 = _player.get("velocity")
		var spd := vel.length()
		if spd > 10.5:
			b_dir = Vector2(vel.x, -vel.y).normalized()
			b_str = maxf(b_str, clampf((spd - 10.5) * 0.00055, 0.0, 0.008))
	if absf(b_str - _last_blur_str) > 0.0002 or (b_str > 0.002 and b_dir.distance_squared_to(_last_blur_dir) > 0.01):
		_last_blur_str = b_str
		_last_blur_dir = b_dir
		_mat.set_shader_parameter("blur_dir", b_dir)
		_mat.set_shader_parameter("blur_strength", b_str)
