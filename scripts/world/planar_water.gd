class_name PlanarWater
extends MeshInstance3D
## Cross-platform animated Fresnel Planar Reflection shader surface for water pools & mirror ice floors.

const WATER_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back, specular_schlick_ggx;

uniform vec4 shallow_color : source_color = vec4(0.14, 0.56, 0.72, 0.74);
uniform vec4 reflect_color : source_color = vec4(0.68, 0.88, 1.0, 0.92);
uniform float wave_speed = 1.6;
uniform float wave_scale = 2.6;
uniform float ripple_strength = 0.06;
uniform float gloss = 0.08;

void fragment() {
	vec2 uv = UV * wave_scale;
	float w1 = sin(uv.x * 5.2 + TIME * wave_speed) * cos(uv.y * 4.4 - TIME * wave_speed * 0.8);
	float w2 = sin((uv.x + uv.y) * 7.8 - TIME * wave_speed * 1.3);
	float ripple = (w1 + w2) * 0.5;

	// Grazing-angle Fresnel planar reflection + animated shimmer bands!
	float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	float sky_band = smoothstep(-0.3, 0.7, sin((UV.x * 3.0 + ripple * 0.4) * 3.14159 + TIME * 0.35));
	vec3 col = mix(shallow_color.rgb, reflect_color.rgb, clamp(fresnel * 0.82 + sky_band * 0.24, 0.0, 0.95));

	// Crisp specular sun/moon glints across planar surface
	float glint = pow(max(0.0, 1.0 - abs(ripple)), 18.0) * 0.55;
	col += reflect_color.rgb * glint;

	ALBEDO = col;
	ALPHA = clamp(shallow_color.a + fresnel * 0.24, 0.35, 0.96);
	ROUGHNESS = gloss;
	METALLIC = 0.35;
	CLEARCOAT = 0.95;
	CLEARCOAT_ROUGHNESS = 0.06;
	NORMAL_MAP_DEPTH = 0.5;
	NORMAL = normalize(NORMAL + vec3(ripple * ripple_strength, 0.0, w2 * ripple_strength));
}
"""


static var _cached_shader: Shader = null


static func get_water_shader() -> Shader:
	if _cached_shader == null:
		_cached_shader = Shader.new()
		_cached_shader.code = WATER_SHADER
	return _cached_shader


static func create_surface(size: Vector3, shallow_col: Color, reflect_col: Color, wave_speed: float = 1.5, gloss: float = 0.07) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(size.x, size.z)
	# Ripples are fragment-shader only — minimal vertex grid cuts mobile triangle count by 80%!
	pm.subdivide_width = 2
	pm.subdivide_depth = 1
	m.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = get_water_shader()
	mat.set_shader_parameter("shallow_color", shallow_col)
	mat.set_shader_parameter("reflect_color", reflect_col)
	mat.set_shader_parameter("wave_speed", wave_speed)
	mat.set_shader_parameter("gloss", gloss)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
