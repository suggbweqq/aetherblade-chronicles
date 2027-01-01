class_name TouchPadButton
extends Control
## Premium circular multi-touch button supporting simultaneous touches and mouse fallback.

signal pressed
signal released

var label_text: String = ""
var sub_text: String = ""
var accent_color: Color = Color(0.28, 0.78, 0.96)
var fill_alpha: float = 0.34
var is_down: bool = false
var edit_mode: bool = false
var edit_selected: bool = false
var _touch_index: int = -1
var _mouse_down: bool = false


func setup(p_label: String, p_accent: Color, p_sub: String = "") -> void:
	label_text = p_label
	accent_color = p_accent
	sub_text = p_sub
	queue_redraw()


func set_label(p_label: String, p_sub: String = "") -> void:
	label_text = p_label
	sub_text = p_sub
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


func force_release() -> void:
	if is_down:
		is_down = false
		_touch_index = -1
		_mouse_down = false
		released.emit()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if edit_mode:
		return # Drag & resize handled cleanly by TouchHUD in edit mode!
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed and _touch_index == -1:
			_touch_index = te.index
			is_down = true
			pressed.emit()
			queue_redraw()
			accept_event()
		elif not te.pressed and te.index == _touch_index:
			_touch_index = -1
			is_down = false
			released.emit()
			queue_redraw()
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and _touch_index == -1:
			if mb.pressed and not _mouse_down:
				_mouse_down = true
				is_down = true
				pressed.emit()
				queue_redraw()
				accept_event()
			elif not mb.pressed and _mouse_down:
				_mouse_down = false
				is_down = false
				released.emit()
				queue_redraw()
				accept_event()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.46
	if r <= 4.0:
		return

	# Outer soft shadow ring
	draw_circle(c + Vector2(0, 2), r + 2.0, Color(0.0, 0.0, 0.0, 0.35))
	# Translucent inner fill
	var bg := Color(0.06, 0.1, 0.18, 0.72 if is_down else 0.52)
	draw_circle(c, r, bg)
	var glow_fill := Color(accent_color.r, accent_color.g, accent_color.b, 0.55 if is_down else fill_alpha)
	draw_circle(c, r * 0.88, glow_fill)
	# Crisp rim
	var rim := Color(1.0, 1.0, 1.0, 0.95) if is_down else Color(accent_color.r, accent_color.g, accent_color.b, 0.92)
	draw_arc(c, r, 0.0, TAU, 40, rim, 3.2 if is_down else 2.6, true)

	# Edit mode highlight ring (golden for selected button, subtle dashed cyan otherwise)
	if edit_mode:
		if edit_selected:
			draw_arc(c, r + 6.0, 0.0, TAU, 40, Color(1.0, 0.86, 0.28, 0.96), 3.4, true)
		else:
			for seg in range(12):
				var a0 := float(seg) * (TAU / 12.0)
				draw_arc(c, r + 4.5, a0, a0 + 0.32, 6, Color(0.85, 0.95, 1.0, 0.65), 1.8, true)

	# Typography
	var font := ThemeDB.fallback_font
	var fsize := maxi(13, int(round(r * 0.42)))
	if label_text.length() >= 4:
		fsize = maxi(11, int(round(r * 0.30)))
	elif label_text.length() == 1:
		fsize = maxi(18, int(round(r * 0.68)))
	var ts := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
	var y_off := -4.0 if sub_text != "" else fsize * 0.34
	draw_string(font, Vector2(c.x - ts.x * 0.5, c.y + y_off), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.98, 0.99, 1.0, 0.98))

	if sub_text != "":
		var sf := maxi(10, int(round(r * 0.24)))
		var ss := font.get_string_size(sub_text, HORIZONTAL_ALIGNMENT_CENTER, -1, sf)
		draw_string(font, Vector2(c.x - ss.x * 0.5, c.y + sf + 6.0), sub_text, HORIZONTAL_ALIGNMENT_LEFT, -1, sf, Color(0.92, 0.96, 1.0, 0.88))
