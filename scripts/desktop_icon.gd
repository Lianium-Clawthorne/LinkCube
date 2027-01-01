extends Control

signal activated(path: String)
signal moved(path: String, to_position: Vector2)
signal drag_started
signal drag_ended

var item_path: String = ""
var label_text: String = ""
var icon_texture: Texture2D
var card_color: Color = Color(1.0, 0.92, 0.96, 0.96)
var card_hover_color: Color = Color(1.0, 0.82, 0.91, 0.98)
var border_color: Color = Color(1.0, 0.78, 0.88, 1.0)
var text_color: Color = Color(0.28, 0.17, 0.29, 1.0)

var _icon_rect: TextureRect
var _label: Label
var _hovering: bool = false
var _pressing: bool = false
var _dragging: bool = false
var _press_parent: Vector2 = Vector2.ZERO
var _drag_grab: Vector2 = Vector2.ZERO
var _press_position: Vector2 = Vector2.ZERO


func _ready() -> void:
	custom_minimum_size = Vector2(108, 112)
	size = Vector2(108, 112)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_icon_rect = TextureRect.new()
	_icon_rect.position = Vector2(26, 8)
	_icon_rect.size = Vector2(56, 56)
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_rect.texture = icon_texture
	add_child(_icon_rect)
	_label = Label.new()
	_label.position = Vector2(2, 66)
	_label.size = Vector2(104, 42)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", text_color)
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	_label.text = label_text
	add_child(_label)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	resized.connect(_layout)
	_layout()
	queue_redraw()


func _layout() -> void:
	if _icon_rect == null or _label == null:
		return
	_icon_rect.position = Vector2((size.x - 56.0) * 0.5, 8.0)
	_label.position = Vector2(2.0, 66.0)
	_label.size = Vector2(size.x - 4.0, maxf(24.0, size.y - 68.0))


func _on_mouse_entered() -> void:
	_hovering = true
	queue_redraw()


func _on_mouse_exited() -> void:
	_hovering = false
	queue_redraw()


func set_look(button_color: Color, hover_color: Color, edge_color: Color, label_color: Color) -> void:
	card_color = button_color
	card_hover_color = hover_color
	border_color = edge_color
	text_color = label_color
	if _label != null:
		_label.add_theme_color_override("font_color", text_color)
		# 浅色文字(深色/亮色壁纸)加暗色投影，保持桌面标签可读。
		if label_color.get_luminance() > 0.55:
			_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.62))
		else:
			_label.add_theme_color_override("font_shadow_color", Color(1, 1, 1, 0.0))
	queue_redraw()


func _draw() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = card_hover_color if (_hovering or _dragging) else card_color
	sb.border_color = border_color
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.shadow_size = 0
	draw_style_box(sb, Rect2(Vector2.ZERO, size))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressing = true
			_dragging = false
			_press_position = position
			var parent := get_parent() as Control
			_press_parent = parent.get_local_mouse_position() if parent != null else event.position
			_drag_grab = _press_parent - position
			z_index = 30
			accept_event()
		elif _pressing:
			_pressing = false
			z_index = 0
			if _dragging:
				_dragging = false
				drag_ended.emit()
				moved.emit(item_path, position)
			else:
				activated.emit(item_path)
			queue_redraw()
			accept_event()
	elif event is InputEventMouseMotion and _pressing:
		var parent := get_parent() as Control
		if parent == null:
			return
		var mouse_parent := parent.get_local_mouse_position()
		if not _dragging and mouse_parent.distance_to(_press_parent) > 5.0:
			_dragging = true
			drag_started.emit()
		if _dragging:
			var np: Vector2 = mouse_parent - _drag_grab
			np.x = clampf(np.x, 0.0, maxf(0.0, parent.size.x - size.x))
			np.y = clampf(np.y, 0.0, maxf(0.0, parent.size.y - size.y))
			position = np
			queue_redraw()
			accept_event()
