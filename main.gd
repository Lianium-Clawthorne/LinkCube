extends Node3D

const ConvexUtils = preload("res://scripts/convex_utils.gd")
const PuzzleEngine = preload("res://scripts/puzzle_engine.gd")
const PuzzleDefinitions = preload("res://scripts/puzzle_definitions.gd")
const PuzzleXML = preload("res://scripts/puzzle_xml.gd")
const CSGCutter = preload("res://scripts/csg_cutter.gd")
const StepGeometry = preload("res://scripts/step_geometry.gd")
const GeometryBuilder = preload("res://scripts/geometry_builder.gd")

# 閸︺劑鐡熼弬纭呫€冮棃銏″珛閹峰€熺Т鏉╁洩绻栨稉顏勫剼缁辩姾绐涚粋缁樻閿涘本閮ㄩ幏鏍ㄥ閺傜懓鎮滄潪顒€濮╃€电懓绨查惃鍕湴閵?
const DRAG_TURN_PX := 15.0
const IMPORTED_NAME_SUFFIX := "(导入)"

## 娑撹婧€閺咁垽绱伴惄鍛婃簚閵嗕胶浼呴崗澶堚偓渚€鐡熼弬瑙勮閺屾挷绗屾禍銈勭鞍閵?

var camera: Camera3D
var puzzle_container: Node3D
var hud_label: Label
var reset_button: Button
var undo_button: Button
var redo_button: Button
var color_edit_button: Button
var color_edit_panel: HBoxContainer
var color_edit_preview: ColorRect
var color_edit_edit: LineEdit
var color_edit_active: bool = false
var puzzle_toggle_button: Button
var puzzle_list_panel: PanelContainer
var puzzle_list: Container
var puzzle_buttons: Array = []
var generic_import_button: Button
var export_button: Button
var refresh_button: Button
var dots_toggle: CheckButton
var show_turnable_dots: bool = false
var debug_toggle: CheckButton
var axis_toggle: CheckButton
var tracking_toggle: CheckButton
var tracking_enabled: bool = false
var tracking_labels: Array = []
var tracking_font: Font = null
var tracking_font_choice: String = "builtin:Segoe Print"
var ui_font_scale: float = 1.0
var explosion_slider: HSlider
var outline_slider: HSlider
var show_debug_info: bool = false
var show_axes: bool = false
var explosion_strength: float = 0.0
var outline_width: float = 1.2
var axis_nodes: Array = []
var model_extent: float = 0.5
var toolbar_toggle_button: Button
var toolbar_menu: Control
var toolbar_scroll: ScrollContainer
var toolbar_visible: bool = true
var bandage_button: Button
var unbandage_button: Button
var bandage_panel: VBoxContainer
var unbandage_panel: VBoxContainer
var cut_panel: VBoxContainer
var edit_mode_button: Button
var edit_panel: VBoxContainer
var edit_cut_button: Button
var edit_array_button: Button
var edit_array_panel: VBoxContainer
var edit_array_ops_list: VBoxContainer
var edit_array_axis_option: OptionButton
var edit_array_axis_edit: LineEdit
var edit_array_axis_status: Label
var edit_mode_active: bool = false
var edit_copy_source_path: String = ""
var edit_source_text: String = ""
var edit_current_block_index: int = -1
var edit_block_ops: Array = []
var edit_undo_stack: Array = []
var edit_selected_op_index: int = -1
var edit_op_buttons: Dictionary = {}
var edit_array_custom_axis: Vector3 = Vector3.ZERO
var edit_axis_preview: Node3D
var interaction_mode: String = ""
var selected_pieces: Dictionary = {}
var selection_history: Array = []
var piece_highlight_nodes: Array = []
var bandage_outline_nodes: Array = []
var highlight_material: StandardMaterial3D
var surface_preview_nodes: Dictionary = {}
var surface_preview_visible: Dictionary = {}
var surface_preview_by_key: Dictionary = {}
var cut_candidate_groups: Array = []
var cut_candidate_by_key: Dictionary = {}
var cut_candidate_buttons: Dictionary = {}
var selected_cut_key: String = ""
var cut_preview_mat: StandardMaterial3D
var cut_preview_selected_mat: StandardMaterial3D
var embedded_mode: bool = false
var start_puzzle_source: String = ""
var desktop_shell_active: bool = false
var desktop_windows: Array = []
var desktop_focused_window: Window
var desktop_layer: CanvasLayer
var desktop_root: Control
var fm_panel: PanelContainer
var fm_list: VBoxContainer
var fm_path_label: Label
var fm_current_dir: String = "res://C/"
var fm_delete_button: Button
var fm_copy_button: Button
var fm_paste_button: Button
var fm_delete_armed: bool = false
var fm_copy_armed: bool = false
var fm_clipboard_path: String = ""
var dock_clipboard_button: Button
var saf_folder_uri: String = ""
var saf_folder_name: String = ""
var saf_folder_enabled: bool = false
var saf_folder_pending_enable: bool = false
var settings_interop_check: CheckButton
var settings_interop_hint: Label
var saf_folder_dialog: FileDialog
var fm_saf_doc_map: Dictionary = {}
var desktop_icons: Control
var storage_root: String = "res://C"
var ICON_CACHE_DIR: String = "res://C/User/Administrator/AppData/Local/IconCache"
var DESKTOP_SETTINGS_FILE: String = "res://C/User/Administrator/AppData/Local/IconCache/desktop_settings.cfg"
var TRACKING_FONT_DIR: String = "res://C/User/Administrator/AppData/Local/Fonts"
const TRACKING_SYSTEM_FONT_CHOICES := [
	"Segoe Print", "Ink Free", "Comic Sans MS", "Segoe Script", "Bradley Hand ITC", "Arial"]
const TRACKING_BUILTIN_FONTS := [
	{"name": "Segoe Print", "path": "res://fonts/SegoePrint.ttf"},
	{"name": "Ink Free", "path": "res://fonts/InkFree.ttf"},
	{"name": "Comic Sans MS", "path": "res://fonts/ComicSansMS.ttf"},
	{"name": "Segoe Script", "path": "res://fonts/SegoeScript.ttf"},
]
var desktop_theme: String = "win11"
var desktop_wallpaper_path: String = ""
var desktop_bg: TextureRect
var settings_panel: PanelContainer
var settings_wallpaper_list: VBoxContainer
var settings_theme_buttons: Dictionary = {}
var settings_wallpaper_label: Label
var icon_texture_cache: Dictionary = {}
var wallpaper_import_dialog: FileDialog
var step_model_import_dialog: FileDialog
var settings_step_model_label: Label
var settings_font_option: OptionButton
var settings_font_preview_label: Label
var settings_font_size_slider: HSlider
var settings_font_size_label: Label
var settings_language_option: OptionButton
var language_dir: String = "res://C/User/Administrator/AppData/Local/Langs"
var current_language_code: String = "cn"
var _language_messages: Dictionary = {}
var _language_phrase_keys: Array = []
static var _active_language_translation: Translation = null
static var _active_language_code: String = ""
static var _active_language_messages: Dictionary = {}
var font_import_dialog: FileDialog
var language_import_dialog: FileDialog
var desktop_icon_positions: Dictionary = {}
var icon_capture_running: bool = false
var icon_capture_mode: bool = false
var desktop_grid_cols: int = 6
var desktop_grid_rows: int = 4
var grid_cols_option: OptionButton
var grid_rows_option: OptionButton
var desktop_ui_scale: float = 1.0
var puzzle_drag_index: int = -1
var puzzle_drag_active: bool = false
var puzzle_drag_start: Vector2 = Vector2.ZERO
var puzzle_drag_preview: Control
var start_search_edit: LineEdit
var desktop_dock: PanelContainer
var dock_trash_button: Button
var dock_clear_button: Button
var dock_task_box: HBoxContainer
var exit_fullscreen_button: Button
var window_host: Node
var is_window_fullscreen: bool = false
var titlebar_drag_window: Window
var titlebar_drag_grab: Vector2 = Vector2.ZERO
var resize_window: Window
var resize_edges: String = ""
var resize_start_mouse: Vector2 = Vector2.ZERO
var resize_start_rect: Rect2
var desktop_icon_dragging: bool = false
var pending_icon_refresh: bool = false
var quick_delete_mode: bool = false
var desktop_toast: PanelContainer
var desktop_toast_label: Label
var desktop_toast_serial: int = 0
var desktop_toast_tween: Tween
var generic_import_dialog: FileDialog
var export_dialog: FileDialog
var export_format_dialog: ConfirmationDialog
var export_want_unzipped: bool = false
var message_dialog: AcceptDialog

var engine
var defs: Array = []
var cur_idx: int = 0
var selected_grip: int = -1

var piece_nodes: Array = []
var grip_nodes: Array = []
var grip_materials: Array = []
var piece_material: StandardMaterial3D = null
var line_material: ShaderMaterial = null
var internal_color: Color = Color(0.5, 0.5, 0.5)

var anim: Dictionary = {}
var pending_ui_update: bool = false
var undo_stack: Array = []
var redo_stack: Array = []

# 閸氬骸褰寸仦鏇炵磻 .lCube.xml -> .lCube.unzipped.xml
var gen_status: String = ""
var voxel_busy: bool = false
var refresh_progress: ProgressBar
var refresh_progress_label: Label
var refresh_progress_marker: Panel
var refresh_progress_active: bool = false
var refresh_progress_mode: String = "indeterminate"
var refresh_progress_phase: float = 0.0

var yaw: float = -0.7
var pitch: float = 0.55
var cam_dist: float = 3.2
# 閺佺繝缍嬮弮瀣祮閻劌协閹礁鐔€閿涘牏琚导鑹板缓鏉╁湱鎮嗛敍澶涚礉閼板奔绗夐弰顖氬綀闂勬劗娈?yaw/pitch 濞喲勫鐟欐帇鈧?
# 鏉╂瑦鐗辨稉濠佺瑓閸欘垯浜掓稉鈧惄纾嬫祮閿涘矁绉烘潻?180鎺?閸氬孩瀚嬮崝銊︽煙閸氭垳绮涢悞鍓佹祲鐎甸€涚艾鐏炲繐绠烽敍宀€娲跨憴澶夌瑐娑撳秳绱扮粣浣哄姧閸欏秴鎮滈妴?
var orbit_basis: Basis = Basis.IDENTITY

# 姒х姵鐖?鐟欙附甯堕幏鏍ㄥ閻樿埖鈧緤绱?
#   _drag_kind = ""      濞屸剝婀侀幏鏍ㄥ
#   _drag_kind = "orbit" 閺冨娴嗙憴鍡氼潡閿涘牆涔忛柨顔锯敄閻ц棄顦╅幋鏍у礁闁款喕鎹㈤幇蹇庣秴缂冾噯绱?
#   _drag_kind = "piece" 閹锋牗瀚挎鏃€鏌熼崸妤嬬礉鏉烆剙濮╃拠銉ユ健閹碘偓閸︺劎娈戠仦?
var _drag_kind: String = ""
var _drag_button: int = 0
var _drag_start: Vector2 = Vector2.ZERO
var _drag_piece: int = -1
var _drag_hit: Vector3 = Vector3.ZERO
var _drag_candidates: Array = []
var _drag_turned: bool = false
var _last_mouse: Vector2 = Vector2.ZERO
# 鍦嗘煴鐙珛杞洏鎷栧姩
var _wheel_grip: int = -1
var _wheel_center_scr: Vector2 = Vector2.ZERO
var _wheel_last_angle: float = 0.0
var _wheel_applied: float = 0.0
var _wheel_start_angle: float = 0.0
var _touches: Dictionary = {}
var _pinch_distance: float = 0.0


func _configure_storage_paths(force_mobile_layout: bool = false) -> void:
	var use_mobile := force_mobile_layout or OS.has_feature("mobile")
	var use_persistent_data := use_mobile or not OS.has_feature("editor")
	if use_persistent_data:
		storage_root = "user://C"
		if DirAccess.dir_exists_absolute("user://C"):
			if use_mobile:
				_migrate_mobile_safe_names("user://C")
			var old_order: String = "user://C/User/Administrator/AppData/Local/OrderCache.txt"
			if FileAccess.file_exists(old_order):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(old_order))
		_seed_mobile_data()
	else:
		storage_root = "res://C"
	PuzzleDefinitions.configure_storage(storage_root)
	PuzzleXML.configure_storage(PuzzleDefinitions.XML_DIR)
	ICON_CACHE_DIR = storage_root + "/User/Administrator/AppData/Local/IconCache"
	DESKTOP_SETTINGS_FILE = ICON_CACHE_DIR + "/desktop_settings.cfg"
	TRACKING_FONT_DIR = storage_root + "/User/Administrator/AppData/Local/Fonts"
	language_dir = storage_root + "/User/Administrator/AppData/Local/Langs"
	fm_current_dir = storage_root + "/"
	_ensure_storage_dirs()
	_cleanup_generated_unzipped_xml(PuzzleDefinitions.PUZZLE_DIR)
	_cleanup_generated_unzipped_xml(PuzzleDefinitions.SHARED_DIR)
	if not embedded_mode:
		_cleanup_geometry_previews()


func _cleanup_generated_unzipped_xml(dir_path: String) -> int:
	if not DirAccess.dir_exists_absolute(dir_path):
		return 0
	var removed := 0
	for file_name in DirAccess.get_files_at(dir_path):
		if not str(file_name).to_lower().ends_with(".unzipped.xml"):
			continue
		var xml_path := dir_path + "/" + str(file_name)
		var cache_path := xml_path + ".Lcub"
		if not FileAccess.file_exists(cache_path):
			continue
		if FileAccess.get_modified_time(cache_path) < FileAccess.get_modified_time(xml_path):
			continue
		if DirAccess.remove_absolute(ProjectSettings.globalize_path(xml_path)) == OK:
			removed += 1
	for sub in DirAccess.get_directories_at(dir_path):
		removed += _cleanup_generated_unzipped_xml(dir_path + "/" + str(sub))
	return removed


func _ensure_storage_dirs() -> void:
	for rel in [
			"/Program Files/Figures",
			"/User/Administrator/AppData/Local/Puzzles",
			"/User/Administrator/AppData/Local/IconCache",
			"/User/Administrator/AppData/Local/Fonts",
			"/User/Administrator/AppData/Local/Langs",
			"/User/Administrator/Downloads",
			"/User/Administrator/Desktop",
			"/User/Administrator/Documents",
			"/User/Administrator/Pictures",
		]:
		DirAccess.make_dir_recursive_absolute(storage_root + rel)


func _migrate_mobile_safe_names(dir_path: String) -> void:
	var da := DirAccess.open(dir_path)
	if da == null:
		return
	for file_name in da.get_files():
		if not (file_name.contains("（") or file_name.contains("）")):
			continue
		var new_name := file_name.replace("（", "(").replace("）", ")")
		var from := dir_path + "/" + file_name
		var to := dir_path + "/" + new_name
		if FileAccess.file_exists(to):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(from))
		else:
			DirAccess.rename_absolute(ProjectSettings.globalize_path(from),
					ProjectSettings.globalize_path(to))
	for sub in da.get_directories():
		_migrate_mobile_safe_names(dir_path + "/" + sub)


func _seed_mobile_data() -> int:
	if not DirAccess.dir_exists_absolute("res://C"):
		return 0
	return _seed_copy_tree("res://C", "user://C")


func _seed_copy_tree(src_dir: String, dst_dir: String) -> int:
	var da := DirAccess.open(src_dir)
	if da == null:
		return 0
	DirAccess.make_dir_recursive_absolute(dst_dir)
	var copied := 0
	for file_name in da.get_files():
		var from := src_dir + "/" + file_name
		var to := dst_dir + "/" + file_name
		if file_name.to_lower().ends_with(".import"):
			# Exported Godot builds keep imported textures as .ctex and omit
			# the source PNG/JPG even when include_filter names the directory.
			# Recreate the missing source image in user:// from the texture.
			var image_name := file_name.substr(0, file_name.length() - ".import".length())
			var image_to := dst_dir + "/" + image_name
			if not FileAccess.file_exists(image_to) and _seed_imported_image(src_dir + "/" + image_name, image_to):
				copied += 1
			continue
		if FileAccess.file_exists(to):
			continue
		var reader := FileAccess.open(from, FileAccess.READ)
		if reader == null:
			continue
		var data := reader.get_buffer(reader.get_length())
		reader.close()
		var writer := FileAccess.open(to, FileAccess.WRITE)
		if writer == null:
			continue
		writer.store_buffer(data)
		writer.close()
		copied += 1
	for sub in da.get_directories():
		copied += _seed_copy_tree(src_dir + "/" + sub, dst_dir + "/" + sub)
	return copied


func _seed_imported_image(from: String, to: String) -> bool:
	var ext := from.get_extension().to_lower()
	if not (ext in ["png", "jpg", "jpeg", "webp", "bmp", "svg"]):
		return false
	if not ResourceLoader.exists(from):
		return false
	var res = ResourceLoader.load(from)
	if not (res is Texture2D):
		return false
	var img: Image = (res as Texture2D).get_image()
	if img == null:
		return false
	var err := ERR_FILE_UNRECOGNIZED
	if ext == "jpg" or ext == "jpeg":
		err = img.save_jpg(to, 0.92)
	else:
		err = img.save_png(to)
	return err == OK


func _ready() -> void:
	_configure_storage_paths()
	_load_language_from_settings()
	var drop_win := get_window()
	if not drop_win.files_dropped.is_connected(_on_files_dropped):
		drop_win.files_dropped.connect(_on_files_dropped)
	if not get_viewport().size_changed.is_connected(_on_viewport_size_changed):
		get_viewport().size_changed.connect(_on_viewport_size_changed)
	# 濡楀矂娼扮粩顖滄纯閹恒儳鏁ょ粣妤€褰涚€圭偤妾崚鍡氶哺閻滃洦瑕嗛弻?3D閿涘I 閻劑鏁嬮悙纭呭殰闁倸绨查敍?
	# 閹靛婧€缁旑垱浠径?canvas_items 閹峰鍑犻敍灞肩箽鐠囦線鐝?DPI 鐏炲繐绠锋稉?UI 娴犲秶鍔ч崣顖濐嚢閵?
	if not embedded_mode and OS.has_feature("mobile"):
		var win := get_window()
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	elif not embedded_mode:
		# 桌面端同样按 1152x648 的逻辑画面整体缩放，窗口放大时 3D 与 UI 一起放大。
		var win2 := get_window()
		win2.content_scale_size = Vector2i(0, 0)
		win2.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		win2.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	# 閹靛婧€鐏炲繐绠烽柅姘埗閺?2K 娴犮儰绗傞敍灞惧瘻 75% 濞撳弶鐓?3D閿涘湶I 娴犲秴鍙忛崚鍡氶哺閻滃浄绱氶敍宀勬娴?GPU 閸樺濮忛妴?
	# Compatibility 濞撳弶鐓嬮崳銊ょ瑝閺€顖涘瘮 3D 缂傗晜鏂侀敍宀冪儲鏉╁洣浜掗崗宥嗘￥閹板繋绠熺拋鍓х枂閵?
	if not embedded_mode and OS.has_feature("mobile") \
			and RenderingServer.get_current_rendering_method() != "gl_compatibility":
		var vp := get_viewport()
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = 0.75
	if not embedded_mode:
		desktop_shell_active = true
		get_tree().root.gui_embed_subwindows = true
		defs = PuzzleDefinitions.all()
		_build_desktop_shell()
		_apply_desktop_ui_font_scale()
		return
	defs = PuzzleDefinitions.all()
	_build_environment()
	puzzle_container = Node3D.new()
	add_child(puzzle_container)
	if embedded_mode:
		# 多开窗口默认收起工具栏，让窗口可以缩得更小; 右上角 ≡ 可随时展开。
		toolbar_visible = false
	_build_hud()
	_apply_ui_font_scale_to_tree(self)
	if icon_capture_mode:
		for ch in get_children():
			if ch is CanvasLayer:
				ch.visible = false
	if defs.is_empty():
		cur_idx = -1
		_update_hud()
		_show_message("没有可加载的魔方文件。\n请把 .xml 放到 Program Files/Puzzles，\n或用“通用导入”。")
		return
	cur_idx = 0
	if not start_puzzle_source.is_empty():
		var wanted_idx := _find_def_index_for_target(start_puzzle_source)
		if wanted_idx >= 0:
			cur_idx = wanted_idx
	build_puzzle(defs[cur_idx])
	_update_hud()


func _on_viewport_size_changed() -> void:
	if desktop_shell_active:
		_update_desktop_ui_scale()
		return
	if line_material != null:
		line_material.set_shader_parameter("screen_size", get_viewport().get_visible_rect().size)


func set_window_fullscreen(v: bool) -> void:
	is_window_fullscreen = v
	if exit_fullscreen_button != null:
		exit_fullscreen_button.visible = v
	if toolbar_menu != null:
		toolbar_visible = v
		toolbar_menu.visible = v


func _request_exit_window_fullscreen() -> void:
	if window_host != null and is_instance_valid(window_host) \
			and window_host.has_method("exit_puzzle_fullscreen"):
		window_host.exit_puzzle_fullscreen(get_window())


func _build_environment() -> void:
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 55.0
	add_child(camera)
	orbit_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch)
	_apply_camera()

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-40, 30, 0)
	key_light.light_energy = 1.2
	add_child(key_light)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(35, -60, 0)
	fill.light_energy = 0.5
	add_child(fill)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	# 娑?pCubes 閻?BackgroungColor = 408080 娑撯偓閼锋番鈧?
	env.background_color = Color.html("408080")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.52, 0.58)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _build_refresh_progress(parent: Node, bottom_margin: float) -> void:
	refresh_progress = ProgressBar.new()
	refresh_progress.name = "RefreshProgress"
	refresh_progress.anchor_left = 0.0
	refresh_progress.anchor_top = 1.0
	refresh_progress.anchor_right = 0.0
	refresh_progress.anchor_bottom = 1.0
	refresh_progress.offset_left = 18.0
	refresh_progress.offset_right = 338.0
	refresh_progress.offset_top = -(bottom_margin + 34.0)
	refresh_progress.offset_bottom = -bottom_margin
	refresh_progress.min_value = 0.0
	refresh_progress.max_value = 1.0
	refresh_progress.step = 0.001
	refresh_progress.value = 0.0
	refresh_progress.show_percentage = false
	refresh_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	refresh_progress.visible = false
	refresh_progress.clip_contents = true
	refresh_progress.z_index = 1000
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.07, 0.10, 0.9)
	bg.border_color = Color(0.32, 0.38, 0.48, 0.95)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(8)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.20, 0.50, 0.94, 0.95)
	fill.set_corner_radius_all(8)
	refresh_progress.add_theme_stylebox_override("background", bg)
	refresh_progress.add_theme_stylebox_override("fill", fill)
	parent.add_child(refresh_progress)
	refresh_progress_marker = Panel.new()
	refresh_progress_marker.name = "IndeterminateMarker"
	refresh_progress_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	refresh_progress_marker.visible = false
	var marker_style := StyleBoxFlat.new()
	marker_style.bg_color = Color(0.28, 0.60, 1.0, 0.98)
	marker_style.set_corner_radius_all(8)
	refresh_progress_marker.add_theme_stylebox_override("panel", marker_style)
	refresh_progress.add_child(refresh_progress_marker)
	refresh_progress_label = Label.new()
	refresh_progress_label.text = "正在刷新模型…"
	refresh_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	refresh_progress_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	refresh_progress_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	refresh_progress_label.add_theme_font_size_override("font_size", 15)
	refresh_progress_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.96))
	refresh_progress_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	refresh_progress_label.add_theme_constant_override("outline_size", 5)
	refresh_progress.add_child(refresh_progress_label)
	refresh_progress_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _show_refresh_progress(text: String, fraction: float = -1.0) -> void:
	if refresh_progress == null:
		return
	refresh_progress_active = true
	refresh_progress_phase = 0.0
	if fraction >= 0.0:
		refresh_progress_mode = "determinate"
		refresh_progress.value = clampf(fraction, 0.0, 1.0)
		if refresh_progress_marker != null:
			refresh_progress_marker.visible = false
	else:
		refresh_progress_mode = "indeterminate"
		refresh_progress.value = 0.0
		if refresh_progress_marker != null:
			refresh_progress_marker.visible = true
			_position_refresh_progress_marker()
	refresh_progress_label.text = text
	refresh_progress.visible = true


func _set_refresh_progress(fraction: float, text: String = "") -> void:
	if refresh_progress == null or not refresh_progress_active:
		return
	refresh_progress_mode = "determinate"
	refresh_progress.value = clampf(fraction, 0.0, 1.0)
	if refresh_progress_marker != null:
		refresh_progress_marker.visible = false
	if not text.is_empty():
		refresh_progress_label.text = text


func _hide_refresh_progress() -> void:
	refresh_progress_active = false
	if refresh_progress != null:
		refresh_progress.visible = false


func _tick_refresh_progress(delta: float) -> void:
	if not refresh_progress_active or refresh_progress == null:
		return
	if refresh_progress_mode == "indeterminate":
		refresh_progress_phase = fmod(refresh_progress_phase + delta * 0.6, 1.0)
		refresh_progress.value = 0.0
		_position_refresh_progress_marker()


func _position_refresh_progress_marker() -> void:
	if refresh_progress == null or refresh_progress_marker == null:
		return
	var bar_width := refresh_progress.size.x
	if bar_width <= 1.0:
		bar_width = 320.0
	var bar_height := refresh_progress.size.y
	if bar_height <= 1.0:
		bar_height = 34.0
	var marker_width := minf(96.0, maxf(40.0, bar_width * 0.3))
	var x := -marker_width + refresh_progress_phase * (bar_width + marker_width)
	refresh_progress_marker.position = Vector2(x, 2.0)
	refresh_progress_marker.size = Vector2(marker_width, maxf(4.0, bar_height - 4.0))


func _build_hud() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	hud_label = Label.new()
	hud_label.position = Vector2(16, 16)
	hud_label.add_theme_font_size_override("font_size", 18)
	hud_label.add_theme_color_override("font_color", Color(1, 1, 1))
	hud_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_label.visible = show_debug_info
	cl.add_child(hud_label)

	# 娑撱倓閲滅紒鐔剁閻ㄥ嫯娴嗛崝銊﹀瘻闁筋噯绱伴柅鍡樻闁?/ 妞ょ儤妞傞柦鍫礉閸氬嫯鍤滄潪顒€鍩屾稉瀣╃娑擃亜鎯涢梽鍕潡鎼达负鈧?
	_build_puzzle_panel(cl)
	_build_file_dialogs()
	_refresh_turn_buttons()
	_build_refresh_progress(cl, 16.0)


# 閸欏厖绗傜憴鎺戝讲閹舵ê褰旈惃鍕摕閺傜懓鍨悰銊ｂ偓?
func _build_puzzle_panel(cl: CanvasLayer) -> void:
	var menu_scroll := ScrollContainer.new()
	menu_scroll.name = "PuzzleMenuScroll"
	menu_scroll.anchor_left = 1.0
	menu_scroll.anchor_right = 1.0
	menu_scroll.anchor_top = 0.0
	menu_scroll.anchor_bottom = 1.0
	menu_scroll.offset_left = -376
	menu_scroll.offset_right = -16
	menu_scroll.offset_top = 54
	menu_scroll.offset_bottom = -16
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	cl.add_child(menu_scroll)
	toolbar_scroll = menu_scroll
	var menu := VBoxContainer.new()
	menu.name = "PuzzleMenu"
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.custom_minimum_size = Vector2(332, 0)
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.add_theme_constant_override("separation", 6)
	# 閹舵ê褰旈弮鍓佲敄閻ц棄灏崺鐔剁瑝閹凤附鍩呮Η鐘崇垼閿涘奔绮涢崣顖涘珛閹疯姤妫嗘潪顒冾潒鐟欐帇鈧?
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_scroll.add_child(menu)
	toolbar_menu = menu_scroll
	toolbar_menu.visible = toolbar_visible

	toolbar_toggle_button = Button.new()
	toolbar_toggle_button.text = "≡"
	toolbar_toggle_button.tooltip_text = "显示 / 隐藏工具栏"
	toolbar_toggle_button.focus_mode = Control.FOCUS_NONE
	toolbar_toggle_button.add_theme_font_size_override("font_size", 20)
	toolbar_toggle_button.anchor_left = 1.0
	toolbar_toggle_button.anchor_right = 1.0
	toolbar_toggle_button.anchor_top = 0.0
	toolbar_toggle_button.anchor_bottom = 0.0
	toolbar_toggle_button.offset_left = -64
	toolbar_toggle_button.offset_right = -16
	toolbar_toggle_button.offset_top = 10
	toolbar_toggle_button.offset_bottom = 46
	toolbar_toggle_button.pressed.connect(_toggle_toolbar)
	cl.add_child(toolbar_toggle_button)

	var toolbar_title := Label.new()
	toolbar_title.text = "工具栏"
	toolbar_title.add_theme_font_size_override("font_size", 18)
	toolbar_title.modulate = Color(0.95, 0.97, 1.0)
	menu.add_child(toolbar_title)
	exit_fullscreen_button = Button.new()
	exit_fullscreen_button.text = "退出全屏"
	exit_fullscreen_button.visible = false
	exit_fullscreen_button.focus_mode = Control.FOCUS_NONE
	exit_fullscreen_button.custom_minimum_size = Vector2(0, 34)
	exit_fullscreen_button.pressed.connect(_request_exit_window_fullscreen)
	menu.add_child(exit_fullscreen_button)

	debug_toggle = CheckButton.new()
	debug_toggle.text = "显示调试信息"
	debug_toggle.button_pressed = show_debug_info
	debug_toggle.focus_mode = Control.FOCUS_NONE
	debug_toggle.add_theme_font_size_override("font_size", 15)
	debug_toggle.toggled.connect(_on_debug_toggle)
	menu.add_child(debug_toggle)

	dots_toggle = CheckButton.new()
	dots_toggle.text = "显示所有圆点"
	dots_toggle.button_pressed = show_turnable_dots
	dots_toggle.focus_mode = Control.FOCUS_NONE
	dots_toggle.add_theme_font_size_override("font_size", 15)
	dots_toggle.tooltip_text = "仅控制所有圆点的显示(包括灰色/橙色); 对齐检查始终开启"
	dots_toggle.toggled.connect(_on_dots_toggle)
	menu.add_child(dots_toggle)

	axis_toggle = CheckButton.new()
	axis_toggle.text = "显示转动轴"
	axis_toggle.button_pressed = show_axes
	axis_toggle.focus_mode = Control.FOCUS_NONE
	axis_toggle.add_theme_font_size_override("font_size", 15)
	axis_toggle.toggled.connect(_on_axes_toggle)
	menu.add_child(axis_toggle)

	tracking_toggle = CheckButton.new()
	tracking_toggle.text = "追踪"
	tracking_toggle.tooltip_text = "在每个有颜色的面上显示所属块的手写体编号"
	tracking_toggle.button_pressed = tracking_enabled
	tracking_toggle.focus_mode = Control.FOCUS_NONE
	tracking_toggle.add_theme_font_size_override("font_size", 15)
	tracking_toggle.toggled.connect(_on_tracking_toggled)
	menu.add_child(tracking_toggle)

	var turn_row := HBoxContainer.new()
	turn_row.add_theme_constant_override("separation", 8)
	menu.add_child(turn_row)
	reset_button = Button.new()
	reset_button.text = "重置"
	reset_button.custom_minimum_size = Vector2(0, 42)
	reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_button.focus_mode = Control.FOCUS_NONE
	reset_button.add_theme_font_size_override("font_size", 16)
	reset_button.pressed.connect(_reset)
	turn_row.add_child(reset_button)
	undo_button = Button.new()
	undo_button.text = "撤销"
	undo_button.custom_minimum_size = Vector2(0, 42)
	undo_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_button.focus_mode = Control.FOCUS_NONE
	undo_button.add_theme_font_size_override("font_size", 16)
	undo_button.pressed.connect(_undo)
	turn_row.add_child(undo_button)
	redo_button = Button.new()
	redo_button.text = "重做"
	redo_button.custom_minimum_size = Vector2(0, 42)
	redo_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	redo_button.focus_mode = Control.FOCUS_NONE
	redo_button.add_theme_font_size_override("font_size", 16)
	redo_button.pressed.connect(_redo)
	turn_row.add_child(redo_button)

	color_edit_button = Button.new()
	color_edit_button.text = "更换颜色"
	color_edit_button.custom_minimum_size = Vector2(0, 38)
	color_edit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	color_edit_button.focus_mode = Control.FOCUS_NONE
	color_edit_button.add_theme_font_size_override("font_size", 16)
	color_edit_button.pressed.connect(_toggle_color_edit_mode)
	menu.add_child(color_edit_button)
	color_edit_panel = HBoxContainer.new()
	color_edit_panel.visible = false
	color_edit_panel.add_theme_constant_override("separation", 6)
	menu.add_child(color_edit_panel)
	color_edit_preview = ColorRect.new()
	color_edit_preview.custom_minimum_size = Vector2(36, 34)
	color_edit_preview.color = internal_color
	color_edit_preview.tooltip_text = "当前选择的颜色预览; 输入框留空时为内部颜色"
	color_edit_panel.add_child(color_edit_preview)
	color_edit_edit = LineEdit.new()
	color_edit_edit.placeholder_text = "RRGGBB(留空=内部颜色)"
	color_edit_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	color_edit_edit.text_changed.connect(_on_color_code_changed)
	color_edit_panel.add_child(color_edit_edit)

	var edit_row := HBoxContainer.new()
	edit_row.add_theme_constant_override("separation", 8)
	menu.add_child(edit_row)
	bandage_button = Button.new()
	bandage_button.text = "捆绑"
	bandage_button.custom_minimum_size = Vector2(0, 38)
	bandage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bandage_button.focus_mode = Control.FOCUS_NONE
	bandage_button.pressed.connect(_start_bandage_mode)
	edit_row.add_child(bandage_button)
	unbandage_button = Button.new()
	unbandage_button.text = "解绑"
	unbandage_button.custom_minimum_size = Vector2(0, 38)
	unbandage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unbandage_button.focus_mode = Control.FOCUS_NONE
	unbandage_button.pressed.connect(_start_unbandage_mode)
	edit_row.add_child(unbandage_button)

	bandage_panel = VBoxContainer.new()
	bandage_panel.visible = false
	bandage_panel.add_theme_constant_override("separation", 4)
	menu.add_child(bandage_panel)
	var bind_ops := HBoxContainer.new()
	bind_ops.add_theme_constant_override("separation", 5)
	bandage_panel.add_child(bind_ops)
	var confirm_bind := Button.new()
	confirm_bind.text = "确认捆绑"
	confirm_bind.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_bind.focus_mode = Control.FOCUS_NONE
	confirm_bind.pressed.connect(_confirm_bandage)
	bind_ops.add_child(confirm_bind)
	var undo_pick := Button.new()
	undo_pick.text = "撤回一步"
	undo_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_pick.focus_mode = Control.FOCUS_NONE
	undo_pick.pressed.connect(_undo_piece_pick)
	bind_ops.add_child(undo_pick)
	var clear_pick := Button.new()
	clear_pick.text = "清空所选"
	clear_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear_pick.focus_mode = Control.FOCUS_NONE
	clear_pick.pressed.connect(_clear_piece_selection)
	bind_ops.add_child(clear_pick)

	unbandage_panel = VBoxContainer.new()
	unbandage_panel.visible = false
	unbandage_panel.add_theme_constant_override("separation", 4)
	menu.add_child(unbandage_panel)
	var unbind_ops := HBoxContainer.new()
	unbind_ops.add_theme_constant_override("separation", 5)
	unbandage_panel.add_child(unbind_ops)
	var confirm_unbind := Button.new()
	confirm_unbind.text = "确认解绑"
	confirm_unbind.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_unbind.focus_mode = Control.FOCUS_NONE
	confirm_unbind.pressed.connect(_confirm_unbandage)
	unbind_ops.add_child(confirm_unbind)
	var undo_cut_pick := Button.new()
	undo_cut_pick.text = "撤回一步"
	undo_cut_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_cut_pick.focus_mode = Control.FOCUS_NONE
	undo_cut_pick.pressed.connect(_undo_piece_pick)
	unbind_ops.add_child(undo_cut_pick)
	var clear_cut_pick := Button.new()
	clear_cut_pick.text = "清空所选"
	clear_cut_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear_cut_pick.focus_mode = Control.FOCUS_NONE
	clear_cut_pick.pressed.connect(_clear_piece_selection)
	unbind_ops.add_child(clear_cut_pick)

	cut_panel = VBoxContainer.new()
	cut_panel.visible = false
	cut_panel.add_theme_constant_override("separation", 4)
	menu.add_child(cut_panel)
	_build_edit_ui(menu)

	var explosion_label := Label.new()
	explosion_label.text = "块间距(爆炸图)"
	explosion_label.add_theme_font_size_override("font_size", 15)
	menu.add_child(explosion_label)
	explosion_slider = HSlider.new()
	explosion_slider.min_value = 0.0
	explosion_slider.max_value = 1.2
	explosion_slider.step = 0.01
	explosion_slider.value = explosion_strength
	explosion_slider.focus_mode = Control.FOCUS_NONE
	explosion_slider.custom_minimum_size = Vector2(0, 24)
	explosion_slider.value_changed.connect(_on_explosion_changed)
	menu.add_child(explosion_slider)

	var outline_label := Label.new()
	outline_label.text = "黑色描边粗细"
	outline_label.add_theme_font_size_override("font_size", 15)
	menu.add_child(outline_label)
	outline_slider = HSlider.new()
	outline_slider.min_value = 0.0
	outline_slider.max_value = 6.0
	outline_slider.step = 0.1
	outline_slider.value = outline_width
	outline_slider.focus_mode = Control.FOCUS_NONE
	outline_slider.custom_minimum_size = Vector2(0, 24)
	outline_slider.value_changed.connect(_on_outline_changed)
	menu.add_child(outline_slider)

	puzzle_toggle_button = Button.new()
	puzzle_toggle_button.text = "展开魔方列表"
	puzzle_toggle_button.custom_minimum_size = Vector2(0, 44)
	puzzle_toggle_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	puzzle_toggle_button.focus_mode = Control.FOCUS_NONE
	puzzle_toggle_button.add_theme_font_size_override("font_size", 18)
	puzzle_toggle_button.pressed.connect(_toggle_puzzle_panel)
	menu.add_child(puzzle_toggle_button)

	puzzle_list_panel = PanelContainer.new()
	puzzle_list_panel.name = "PuzzleListPanel"
	puzzle_list_panel.visible = false
	puzzle_list_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	puzzle_list_panel.anchor_left = 1.0
	puzzle_list_panel.anchor_right = 1.0
	puzzle_list_panel.anchor_top = 0.0
	puzzle_list_panel.anchor_bottom = 1.0
	puzzle_list_panel.offset_left = -540 if OS.has_feature("mobile") else -376
	puzzle_list_panel.offset_right = -16
	puzzle_list_panel.offset_top = 54
	puzzle_list_panel.offset_bottom = -16
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.11, 0.14, 1.0)
	sb.border_color = Color(0.34, 0.37, 0.44)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(8)
	puzzle_list_panel.add_theme_stylebox_override("panel", sb)
	cl.add_child(puzzle_list_panel)

	var content := VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 6)
	puzzle_list_panel.add_child(content)

	var list_header := HBoxContainer.new()
	list_header.add_theme_constant_override("separation", 6)
	content.add_child(list_header)
	var list_title := Label.new()
	list_title.text = "魔方列表"
	list_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_title.add_theme_font_size_override("font_size", 18)
	list_header.add_child(list_title)
	var close_list := Button.new()
	close_list.text = "收起"
	close_list.focus_mode = Control.FOCUS_NONE
	close_list.custom_minimum_size = Vector2(72, 32)
	close_list.pressed.connect(_toggle_puzzle_panel)
	list_header.add_child(close_list)

	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size = Vector2(0, 120)
	list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(list_scroll)
	puzzle_list = VBoxContainer.new()
	puzzle_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	puzzle_list.add_theme_constant_override("separation", 4)
	list_scroll.add_child(puzzle_list)

	var io := HBoxContainer.new()
	io.add_theme_constant_override("separation", 6)
	content.add_child(io)

	generic_import_button = Button.new()
	generic_import_button.text = "通用导入"
	generic_import_button.custom_minimum_size = Vector2(0, 38)
	generic_import_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	generic_import_button.focus_mode = Control.FOCUS_NONE
	generic_import_button.add_theme_font_size_override("font_size", 16)
	generic_import_button.tooltip_text = "内置 GDScript + CSG 三角面切割，不依赖外部程序"
	generic_import_button.pressed.connect(_open_generic_import_dialog)
	io.add_child(generic_import_button)

	export_button = Button.new()
	export_button.text = "导出 XML"
	export_button.custom_minimum_size = Vector2(0, 38)
	export_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	export_button.focus_mode = Control.FOCUS_NONE
	export_button.add_theme_font_size_override("font_size", 16)
	export_button.pressed.connect(_open_export_dialog)
	io.add_child(export_button)

	refresh_button = Button.new()
	refresh_button.text = "刷新模型"
	refresh_button.custom_minimum_size = Vector2(0, 38)
	refresh_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refresh_button.focus_mode = Control.FOCUS_NONE
	refresh_button.add_theme_font_size_override("font_size", 16)
	refresh_button.pressed.connect(_reload_definitions)
	io.add_child(refresh_button)

	_rebuild_puzzle_buttons()


func _build_edit_ui(menu: VBoxContainer) -> void:
	edit_mode_button = Button.new()
	edit_mode_button.text = "编辑模式"
	edit_mode_button.custom_minimum_size = Vector2(0, 40)
	edit_mode_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit_mode_button.focus_mode = Control.FOCUS_NONE
	edit_mode_button.add_theme_font_size_override("font_size", 16)
	edit_mode_button.pressed.connect(_toggle_edit_mode)
	menu.add_child(edit_mode_button)

	edit_panel = VBoxContainer.new()
	edit_panel.visible = false
	edit_panel.add_theme_constant_override("separation", 4)
	menu.add_child(edit_panel)

	edit_cut_button = Button.new()
	edit_cut_button.text = "切割操作"
	edit_cut_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit_cut_button.focus_mode = Control.FOCUS_NONE
	edit_cut_button.pressed.connect(_start_edit_cut_mode)
	edit_panel.add_child(edit_cut_button)

	edit_array_button = Button.new()
	edit_array_button.text = "阵列编辑"
	edit_array_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit_array_button.focus_mode = Control.FOCUS_NONE
	edit_array_button.pressed.connect(_toggle_edit_array_panel)
	edit_panel.add_child(edit_array_button)

	edit_array_panel = VBoxContainer.new()
	edit_array_panel.visible = false
	edit_array_panel.add_theme_constant_override("separation", 4)
	edit_panel.add_child(edit_array_panel)

	var ops_title := Label.new()
	ops_title.text = "选择要阵列的 #Edit# 编辑组"
	ops_title.add_theme_font_size_override("font_size", 14)
	edit_array_panel.add_child(ops_title)
	var ops_scroll := ScrollContainer.new()
	ops_scroll.custom_minimum_size = Vector2(0, 96)
	ops_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit_array_panel.add_child(ops_scroll)
	edit_array_ops_list = VBoxContainer.new()
	edit_array_ops_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit_array_ops_list.add_theme_constant_override("separation", 3)
	ops_scroll.add_child(edit_array_ops_list)
	var reuse_group_btn := Button.new()
	reuse_group_btn.text = "复用"
	reuse_group_btn.tooltip_text = "先选择上面的编辑组，再点击复用，把该组操作复制到一个新的编辑组"
	reuse_group_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reuse_group_btn.focus_mode = Control.FOCUS_NONE
	reuse_group_btn.pressed.connect(_edit_reuse_selected_group)
	edit_array_panel.add_child(reuse_group_btn)

	var axis_title := Label.new()
	axis_title.text = "阵列轴"
	axis_title.add_theme_font_size_override("font_size", 14)
	edit_array_panel.add_child(axis_title)
	edit_array_axis_option = OptionButton.new()
	edit_array_axis_option.focus_mode = Control.FOCUS_NONE
	edit_array_axis_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit_array_axis_option.clip_text = true
	edit_array_axis_option.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	edit_array_axis_option.fit_to_longest_item = false
	edit_array_panel.add_child(edit_array_axis_option)
	edit_array_axis_edit = LineEdit.new()
	edit_array_axis_edit.text = "<Axis NormVector = \"1; 0; 0\" />"
	edit_array_axis_edit.placeholder_text = "导入轴: <Axis NormVector = \"1; 0; 0\" />"
	edit_array_axis_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit_array_panel.add_child(edit_array_axis_edit)
	var axis_row := HBoxContainer.new()
	axis_row.add_theme_constant_override("separation", 6)
	edit_array_panel.add_child(axis_row)
	var import_axis_btn := Button.new()
	import_axis_btn.text = "导入轴"
	import_axis_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	import_axis_btn.focus_mode = Control.FOCUS_NONE
	import_axis_btn.pressed.connect(_edit_import_array_axis)
	axis_row.add_child(import_axis_btn)
	var array_apply := Button.new()
	array_apply.text = "生成阵列"
	array_apply.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	array_apply.focus_mode = Control.FOCUS_NONE
	array_apply.pressed.connect(_edit_apply_array)
	axis_row.add_child(array_apply)
	edit_array_axis_status = Label.new()
	edit_array_axis_status.add_theme_font_size_override("font_size", 12)
	edit_array_axis_status.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	edit_array_axis_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit_array_panel.add_child(edit_array_axis_status)


func _rebuild_puzzle_buttons() -> void:
	if puzzle_list == null:
		return
	for c in puzzle_list.get_children():
		puzzle_list.remove_child(c)
		c.queue_free()
	puzzle_buttons.clear()
	if desktop_shell_active:
		for i in defs.size():
			var b := Button.new()
			b.custom_minimum_size = Vector2(0, 72)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.focus_mode = Control.FOCUS_NONE
			b.clip_contents = true
			b.pressed.connect(_on_puzzle_selected.bind(i))
			b.button_down.connect(_on_puzzle_list_button_down.bind(i))
			var row := HBoxContainer.new()
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_theme_constant_override("separation", 8)
			b.add_child(row)
			row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			row.offset_left = 8
			row.offset_right = -8
			row.offset_top = 5
			row.offset_bottom = -5
			var tr := TextureRect.new()
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.custom_minimum_size = Vector2(52, 52)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var ip := _model_icon_path(str(defs[i].get("source", "")))
			if not ip.is_empty() and _ui_texture_exists(ip):
				tr.texture = _get_cached_icon(ip.get_file())
			else:
				tr.texture = _get_cached_icon("icon_puzzle.png")
			row.add_child(tr)
			var vb := VBoxContainer.new()
			vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.alignment = BoxContainer.ALIGNMENT_CENTER
			vb.add_theme_constant_override("separation", 1)
			row.add_child(vb)
			var name_label := Label.new()
			name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			name_label.text = _display_name(defs[i])
			name_label.clip_text = true
			name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			name_label.add_theme_font_size_override("font_size", 14)
			vb.add_child(name_label)
			var meta_label := Label.new()
			meta_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			meta_label.text = "点击打开 · 拖动到桌面"
			meta_label.add_theme_font_size_override("font_size", 11)
			meta_label.modulate = Color(1, 1, 1, 0.58)
			vb.add_child(meta_label)
			puzzle_list.add_child(b)
			puzzle_buttons.append(b)
		_apply_theme_control(puzzle_list)
		_refresh_puzzle_list()
		return
	for i in defs.size():
		var b := Button.new()
		b.text = "%d. %s" % [i + 1, _display_name(defs[i])]
		b.custom_minimum_size = Vector2(0, 38)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.clip_text = false
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		b.tooltip_text = b.text
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(_on_puzzle_selected.bind(i))
		if desktop_shell_active:
			b.button_down.connect(_on_puzzle_list_button_down.bind(i))
		puzzle_list.add_child(b)
		puzzle_buttons.append(b)
	_refresh_puzzle_list()
	if puzzle_list != null:
		_apply_ui_font_scale_to_tree(puzzle_list)


func _mobile_external_start_dir(fallback: String) -> String:
	if OS.has_feature("mobile"):
		var d := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
		if d.is_empty():
			d = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
		if not d.is_empty():
			return d
	return fallback


func _build_file_dialogs() -> void:
	var xml_dir := ProjectSettings.globalize_path(PuzzleDefinitions.XML_DIR)
	var shared_dir := ProjectSettings.globalize_path(PuzzleDefinitions.SHARED_DIR)
	DirAccess.make_dir_recursive_absolute(shared_dir)
	var is_mobile := OS.has_feature("mobile")

	generic_import_dialog = FileDialog.new()
	generic_import_dialog.title = "通用导入"
	generic_import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	generic_import_dialog.access = FileDialog.ACCESS_FILESYSTEM
	generic_import_dialog.use_native_dialog = true
	generic_import_dialog.clear_filters()
	generic_import_dialog.add_filter("*.xml", "pCubes XML",
			"text/xml, application/xml, application/octet-stream")
	generic_import_dialog.add_filter("*.zip", "魔方压缩包",
			"application/zip, application/x-zip-compressed, application/octet-stream")
	generic_import_dialog.add_filter("*.*", "所有文件", "*/*")
	generic_import_dialog.current_dir = _mobile_external_start_dir(shared_dir)
	generic_import_dialog.file_selected.connect(_on_generic_import_selected)
	add_child(generic_import_dialog)
	if is_mobile:
		saf_folder_dialog = FileDialog.new()
		saf_folder_dialog.title = "选择手机文件夹"
		saf_folder_dialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
		saf_folder_dialog.access = FileDialog.ACCESS_FILESYSTEM
		saf_folder_dialog.use_native_dialog = true
		saf_folder_dialog.current_dir = _mobile_external_start_dir(shared_dir)
		saf_folder_dialog.dir_selected.connect(_on_saf_folder_selected)
		saf_folder_dialog.canceled.connect(_on_saf_folder_canceled)
		add_child(saf_folder_dialog)

	export_dialog = FileDialog.new()
	export_dialog.title = "导出 XML 魔方"
	export_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	export_dialog.access = FileDialog.ACCESS_FILESYSTEM
	export_dialog.use_native_dialog = true
	export_dialog.current_dir = _mobile_external_start_dir(shared_dir)
	export_dialog.file_selected.connect(_on_export_xml_selected)
	add_child(export_dialog)
	export_format_dialog = ConfirmationDialog.new()
	export_format_dialog.title = "导出 XML 魔方"
	export_format_dialog.dialog_text = \
		"请选择要导出的格式: \n\n源文件格式(.xml): 保留参数化脚本与原始结构，可继续编辑。\n展开文件格式(.unzipped.xml): 导出当前已切割的块，可包含还原历史。"
	export_format_dialog.ok_button_text = "源文件 (.xml)"
	export_format_dialog.add_button("展开文件 (.unzipped.xml)", false, "unzipped")
	export_format_dialog.confirmed.connect(_on_export_format_chosen_source)
	export_format_dialog.custom_action.connect(_on_export_format_custom_action)
	add_child(export_format_dialog)


func _open_generic_import_dialog() -> void:
	if generic_import_dialog != null:
		generic_import_dialog.popup_centered_ratio(0.65)


func _drop_output_path(target: String) -> String:
	var fname := target.get_file()
	var lower := fname.to_lower()
	if lower.ends_with(".lcube.xml") or lower.ends_with(".lcube.unzipped.xml"):
		return ""
	if lower.ends_with(".unzipped.xml"):
		return target
	if lower.ends_with(".xml"):
		var stem := fname.substr(0, fname.length() - ".xml".length())
		return PuzzleDefinitions.output_dir_for_source(target) + "/" + stem + ".unzipped.xml"
	return ""


func _unzipped_name_for_cache(file_name: String) -> String:
	var low := file_name.to_lower()
	if not low.ends_with(".lcub"):
		return ""
	var base := file_name.substr(0, file_name.length() - ".Lcub".length())
	var base_low := base.to_lower()
	if base_low.ends_with(".unzipped.xml"):
		return base
	if base_low.ends_with(".xml"):
		return base.substr(0, base.length() - 4) + ".unzipped.xml"
	return base + ".unzipped.xml"


func _recover_unzipped_from_cache(src: String, target_xml: String) -> bool:
	var fa := FileAccess.open(src, FileAccess.READ)
	if fa == null:
		return false
	var cached = fa.get_var(true)
	fa.close()
	if not (cached is Dictionary) or (cached as Dictionary).is_empty():
		return false
	var rec: Dictionary = (cached as Dictionary).duplicate(true)
	if not (rec.get("grips", []) is Array) or (rec.get("grips", []) as Array).is_empty():
		return false
	var parts = rec.get("parts", [])
	var pieces = rec.get("pieces", [])
	var chosen_parts = parts
	if bool(rec.get("explicit", false)) and pieces is Array and not (pieces as Array).is_empty():
		chosen_parts = pieces
	elif (not (parts is Array) or (parts as Array).is_empty()) \
			and pieces is Array and not (pieces as Array).is_empty():
		rec["explicit"] = true
		chosen_parts = pieces
	if not (chosen_parts is Array) or (chosen_parts as Array).is_empty():
		return false
	rec["parts"] = (chosen_parts as Array).duplicate(true)
	if bool(rec.get("explicit", false)) and pieces is Array and not (pieces as Array).is_empty():
		rec["pieces"] = (chosen_parts as Array).duplicate(true)
	rec["base"] = null
	rec["split_by_axes"] = false
	rec["source"] = target_xml
	rec["unzipped"] = true
	DirAccess.make_dir_recursive_absolute(target_xml.get_base_dir())
	var cf := FileAccess.open(target_xml + ".Lcub", FileAccess.WRITE)
	if cf == null:
		return false
	cf.store_var(rec, true)
	cf.close()
	return true


func _on_files_dropped(files: PackedStringArray) -> void:
	if voxel_busy:
		_show_message("正在生成展开文件，请稍候…")
		return
	var expected_sources: Array = []
	var generate_sources: Array = []
	for sf in files:
		var src := str(sf)
		var is_content_uri := src.begins_with("content://")
		if not is_content_uri and not FileAccess.file_exists(src):
			continue
		var source_name := _source_display_name(src)
		if is_content_uri:
			if source_name.is_empty():
				source_name = "import.xml"
			elif not source_name.to_lower().ends_with(".xml"):
				source_name += ".xml"
		var lower := source_name.to_lower()
		if lower.ends_with(".lcub"):
			var cache_base := _unzipped_name_for_cache(source_name)
			if cache_base.is_empty():
				continue
			var recovered_name := _imported_file_name(cache_base, src)
			var recovered_path := PuzzleDefinitions.SHARED_DIR + "/" + recovered_name
			if _recover_unzipped_from_cache(src, recovered_path):
				expected_sources.append(recovered_path)
			continue
		if not lower.ends_with(".xml"):
			continue
		if lower.ends_with(".lcube.xml") or lower.ends_with(".lcube.unzipped.xml"):
			continue
		var unzipped := lower.ends_with(".unzipped.xml")
		# 所有拖入的魔方都放到 Downloads，不覆盖自带模型。
		var target_dir := PuzzleDefinitions.SHARED_DIR
		var target := target_dir + "/" + _imported_file_name(source_name, src)
		if is_content_uri or ProjectSettings.globalize_path(src) != ProjectSettings.globalize_path(target):
			DirAccess.make_dir_recursive_absolute(target_dir)
			var data := FileAccess.get_file_as_bytes(src)
			if data.is_empty():
				continue
			var fw := FileAccess.open(target, FileAccess.WRITE)
			if fw == null:
				continue
			fw.store_buffer(data)
			fw.close()
		var expected := _drop_output_path(target)
		if expected.is_empty():
			continue
		if unzipped:
			var cache := target + ".Lcub"
			if FileAccess.file_exists(cache):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(cache))
		else:
			# 源文件已更新: 删掉旧展开文件，强制刷新时重新生成。
			for old in [expected, expected + ".Lcub"]:
				if FileAccess.file_exists(old):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(old))
		expected_sources.append(expected)
		if not unzipped:
			generate_sources.append(target)
	if expected_sources.is_empty():
		_show_message("请拖入 .xml, .unzipped.xml 或 .Lcub 魔方文件。")
		return
	# 只生成/刷新这次拖入的文件，不遍历刷新其他模型。
	voxel_busy = true
	var drop_total := maxi(1, generate_sources.size())
	_show_refresh_progress("正在加载拖入的魔方…", 0.0 if not generate_sources.is_empty() else -1.0)
	await get_tree().process_frame
	var drop_index := 0
	for src_target in generate_sources:
		_set_refresh_progress(float(drop_index) / float(drop_total),
				"正在加载拖入的魔方 %d/%d" % [drop_index + 1, drop_total])
		var src_path := str(src_target)
		var src_record := {
			"path": src_path,
			"base": src_path.get_file(),
			"format": "xml",
			"unzipped": false,
		}
		gen_status = "正在加载拖入的魔方…"
		_update_hud()
		await _generate_expanded_source(src_record)
		drop_index += 1
		_set_refresh_progress(float(drop_index) / float(drop_total))
		await get_tree().process_frame
	voxel_busy = false
	gen_status = ""
	defs = PuzzleDefinitions.all()
	_rebuild_puzzle_buttons()
	_cleanup_generated_unzipped_xml(PuzzleDefinitions.SHARED_DIR)
	_hide_refresh_progress()
	var pick := -1
	for expected in expected_sources:
		for i in defs.size():
			if str(defs[i].get("source", "")) == expected:
				pick = i
				break
		if pick >= 0:
			break
	if pick >= 0:
		if desktop_shell_active:
			_open_puzzle_window_for_def(pick)
			_show_message("已加载拖入的魔方(已保存到 Downloads): " + _display_name(defs[pick]))
			return
		# 即使拖入后对应的下标和当前相同，也要重建当前魔方。
		cur_idx = pick
		build_puzzle(defs[pick])
		_update_hud()
		_show_message("已加载拖入的魔方(已保存到 Downloads): " + _display_name(defs[pick]))
	else:
		_show_message("拖入的魔方文件无法加载，请检查 XML 内容。")


func _ui_safe_text(text: String) -> String:
	var out := str(TranslationServer.translate(text))
	if out == text and _active_language_code != "cn" and not _language_messages.is_empty():
		for key in _language_phrase_keys:
			if text.contains(str(key)):
				out = out.replace(str(key), str(_language_messages[key]))
	return out


func _source_display_name(path: String) -> String:
	if path.begins_with("content://"):
		var hash_pos := path.find("#")
		if hash_pos >= 0:
			return path.substr(hash_pos + 1).trim_suffix("/").get_file()
		var decoded := path.uri_decode()
		for sep in ["?", "#"]:
			var cut := decoded.find(sep)
			if cut >= 0:
				decoded = decoded.substr(0, cut)
		var slash := decoded.rfind("/")
		if slash >= 0:
			decoded = decoded.substr(slash + 1)
		return decoded.strip_edges()
	return path.get_file()


func _remove_temp_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var da := DirAccess.open(path)
	if da == null:
		return
	for f in da.get_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + "/" + f))
	for d in da.get_directories():
		_remove_temp_tree(path + "/" + d)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _import_zip_archive(path: String) -> void:
	if voxel_busy:
		_show_message("正在处理魔方文件，请稍候…")
		return
	var zip_path := path
	var temp_zip := ""
	if path.begins_with("content://"):
		var raw := FileAccess.get_file_as_bytes(path)
		if raw.is_empty():
			_show_message("无法读取 ZIP 压缩包")
			return
		temp_zip = "user://lc_zip_import_%d.zip" % Time.get_ticks_usec()
		var zf := FileAccess.open(temp_zip, FileAccess.WRITE)
		if zf == null:
			_show_message("无法读取 ZIP 压缩包")
			return
		zf.store_buffer(raw)
		zf.close()
		zip_path = temp_zip
	var zr := ZIPReader.new()
	if zr.open(zip_path) != OK:
		if not temp_zip.is_empty():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_zip))
		_show_message("无法打开 ZIP 压缩包")
		return
	var temp_dir := storage_root + "/.zip_import_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(temp_dir)
	var extracted: Array = []
	var idx := 0
	for name_v in zr.get_files():
		var name := str(name_v).replace("\\", "/")
		if name.ends_with("/") or name.begins_with("__MACOSX/") or name.contains(".."):
			continue
		var base := name.get_file()
		if base.is_empty() or base.begins_with("."):
			continue
		var low := base.to_lower()
		if low.ends_with(".lcube.xml") or low.ends_with(".lcube.unzipped.xml"):
			continue
		if not (low.ends_with(".xml") or low.ends_with(".lcub")):
			continue
		var data := zr.read_file(str(name_v))
		if data.is_empty():
			continue
		var folder := temp_dir + "/%d" % idx
		DirAccess.make_dir_recursive_absolute(folder)
		var out_path := folder + "/" + base
		var fw := FileAccess.open(out_path, FileAccess.WRITE)
		if fw == null:
			continue
		fw.store_buffer(data)
		fw.close()
		extracted.append(out_path)
		idx += 1
	zr.close()
	if not temp_zip.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_zip))
	if extracted.is_empty():
		_remove_temp_tree(temp_dir)
		_show_message("ZIP 压缩包里没有可导入的 .xml 或 .Lcub 魔方文件")
		return
	await _on_files_dropped(PackedStringArray(extracted))
	_remove_temp_tree(temp_dir)


func _on_generic_import_selected(path: String) -> void:
	if voxel_busy:
		_show_message("正在生成展开文件，请稍候…")
		return
	if _source_display_name(path).to_lower().ends_with(".zip"):
		await _import_zip_archive(path)
		return
	if not path.begins_with("content://") and not FileAccess.file_exists(path):
		_show_message("无法读取文件:\n" + path)
		return
	var lower := _source_display_name(path).to_lower()
	if lower.ends_with(".lcube.xml") or lower.ends_with(".lcube.unzipped.xml"):
		_show_message("已移除 .lCube.xml 格式支持，请使用标准 XML 的高级注释切割。")
		return
	if not lower.ends_with(".xml") and not path.begins_with("content://"):
		_show_message("不支持这个文件类型。")
		return
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		_show_message("无法读取文件:\n" + path)
		return
	var sdef: Dictionary = PuzzleXML.parse(text)
	if sdef.is_empty():
		_show_message("XML 解析失败:\n" + path)
		return
	await _on_files_dropped(PackedStringArray([path]))


func _open_export_dialog() -> void:
	if export_format_dialog == null:
		return
	if defs.is_empty() or cur_idx < 0 or cur_idx >= defs.size():
		_show_message("没有可导出的魔方。")
		return
	export_format_dialog.popup_centered(Vector2i(620, 280))


func _on_export_format_chosen_source() -> void:
	_open_export_file_dialog(false)


func _on_export_format_custom_action(action: StringName) -> void:
	if str(action) == "unzipped":
		export_format_dialog.hide()
		_open_export_file_dialog(true)


func _open_export_file_dialog(want_unzipped: bool) -> void:
	if export_dialog == null:
		return
	if defs.is_empty() or cur_idx < 0 or cur_idx >= defs.size():
		_show_message("没有可导出的魔方。")
		return
	export_want_unzipped = want_unzipped
	var def: Dictionary = defs[cur_idx]
	var base_name := _name_with_import_suffix(def).validate_filename()
	if base_name.is_empty():
		base_name = "puzzle"
	export_dialog.clear_filters()
	if want_unzipped:
		export_dialog.add_filter("*.unzipped.xml", "展开文件",
				"text/xml, application/xml, application/octet-stream")
		export_dialog.current_file = base_name + ".unzipped.xml"
	else:
		export_dialog.add_filter("*.xml", "pCubes 源文件",
				"text/xml, application/xml, application/octet-stream")
		export_dialog.current_file = base_name + ".xml"
	export_dialog.current_dir = _mobile_external_start_dir(
			ProjectSettings.globalize_path(PuzzleDefinitions.SHARED_DIR))
	export_dialog.popup_centered_ratio(0.65)


func _source_path_for_def(def: Dictionary) -> String:
	var src := str(def.get("source", ""))
	if src.is_empty():
		return ""
	if not src.to_lower().ends_with(".unzipped.xml"):
		return src if FileAccess.file_exists(src) else ""
	var suffix := ".unzipped.xml"
	var candidates: Array = []
	var stem_path := src.substr(0, src.length() - suffix.length())
	candidates.append(stem_path + ".xml")
	var fname := src.get_file().substr(0, src.get_file().length() - suffix.length()) + ".xml"
	candidates.append(PuzzleDefinitions.XML_DIR + "/" + fname)
	candidates.append(PuzzleDefinitions.SHARED_DIR + "/" + fname)
	var src_stem := _xml_stem_of(src.get_file()).to_lower()
	for d in defs:
		if bool(d.get("unzipped", false)):
			continue
		var dsrc := str(d.get("source", ""))
		if _xml_stem_of(dsrc.get_file()).to_lower() == src_stem:
			candidates.append(dsrc)
	for cand_v in candidates:
		var cand := str(cand_v)
		if not cand.is_empty() and FileAccess.file_exists(cand) \
				and not cand.to_lower().ends_with(".unzipped.xml"):
			return cand
	return ""


func _export_source_def_for_current(def: Dictionary) -> Dictionary:
	if not bool(def.get("unzipped", false)):
		return def
	var suffix := ".unzipped.xml"
	var src := str(def.get("source", ""))
	var candidates: Array = []
	if src.to_lower().ends_with(suffix):
		var stem_path := src.substr(0, src.length() - suffix.length())
		candidates.append(stem_path + ".xml")
		var fname := src.get_file().substr(0, src.get_file().length() - suffix.length()) + ".xml"
		candidates.append(PuzzleDefinitions.XML_DIR + "/" + fname)
		candidates.append(PuzzleDefinitions.SHARED_DIR + "/" + fname)
	var src_stem := PuzzleDefinitions._stem(src.get_file()).to_lower()
	for d in defs:
		if bool(d.get("unzipped", false)):
			continue
		var dsrc := str(d.get("source", ""))
		if PuzzleDefinitions._stem(dsrc.get_file()).to_lower() == src_stem:
			candidates.append(dsrc)
	var tried: Dictionary = {}
	for cand_v in candidates:
		var cand := str(cand_v)
		if cand.is_empty() or tried.has(cand) or not FileAccess.file_exists(cand):
			continue
		tried[cand] = true
		var sd := PuzzleDefinitions._load_record({"path": cand})
		if not sd.is_empty() and not bool(sd.get("unzipped", false)) \
				and not bool(sd.get("source_only", false)):
			return sd
	return {}


func _on_export_xml_selected(path: String) -> void:
	if defs.is_empty() or cur_idx < 0 or cur_idx >= defs.size():
		_show_message("没有可导出的魔方。")
		return
	var def: Dictionary = defs[cur_idx]
	var want_unzipped := export_want_unzipped
	var lower := path.to_lower()
	if want_unzipped:
		if lower.ends_with(".unzipped.xml"):
			pass
		elif lower.ends_with(".xml"):
			path = path.substr(0, path.length() - 4) + ".unzipped.xml"
		else:
			path += ".unzipped.xml"
	else:
		if lower.ends_with(".unzipped.xml"):
			path = path.substr(0, path.length() - ".unzipped.xml".length()) + ".xml"
		elif not lower.ends_with(".xml"):
			path += ".xml"
	lower = path.to_lower()
	if lower.ends_with(".lcube.xml") or lower.ends_with(".lcube.unzipped.xml"):
		_show_message("已移除 .lCube.xml 格式支持，请导出为标准 .xml / .unzipped.xml。")
		return
	var export_history: Array = _current_history_records()
	var xml := ""
	var cache_def: Dictionary = {}
	if want_unzipped:
		if engine == null or engine.pieces.is_empty():
			_show_message("导出失败: 当前魔方没有展开块。")
			return
		var up: Dictionary = def.duplicate(true)
		var split_parts: Array = []
		for p in engine.pieces:
			split_parts.append({
				"vertices": p["base_vertices"],
				"faces": p["base_faces"],
				"cylinder_id": int(p.get("cylinder_id", -1)),
				"circle_axis": p.get("circle_axis", null),
				"circle_face": int(p.get("circle_face", 0)),
				"sides": p.get("sides", PackedInt32Array()),
				"cut_edges": p.get("cut_edges", PackedVector3Array()),
				"bandage_id": int(p.get("bandage_id", -1)),
			})
		up["parts"] = split_parts
		if bool(up.get("explicit", false)):
			up["pieces"] = split_parts.duplicate(true)
		up["base"] = null
		up["split_by_axes"] = false
		up["move_history"] = export_history
		cache_def = up
		xml = PuzzleXML.stringify(up)
	else:
		var source_def := _export_source_def_for_current(def)
		if source_def.is_empty():
			_show_message("找不到该魔方对应的源文件，请选择“展开文件”格式导出。")
			return
		var exp: Dictionary = source_def.duplicate(true)
		exp["move_history"] = export_history
		xml = PuzzleXML.stringify(exp)
	if xml.is_empty():
		_show_message("导出失败: 魔方数据不完整。")
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_show_message("导出失败:\n" + path)
		return
	file.store_string(xml)
	file.close()
	if not cache_def.is_empty() and not path.begins_with("content://"):
		cache_def["source"] = path
		cache_def["unzipped"] = true
		var cf := FileAccess.open(path + ".Lcub", FileAccess.WRITE)
		if cf != null:
			cf.store_var(cache_def, true)
			cf.close()
	_show_message("已导出:\n" + path)


func _show_message(text: String) -> void:
	text = _ui_safe_text(text)
	print(text)
	if DisplayServer.get_name() == "headless":
		return
	if message_dialog == null:
		message_dialog = AcceptDialog.new()
		message_dialog.title = "提示"
		add_child(message_dialog)
		message_dialog.confirmed.connect(message_dialog.hide)
		message_dialog.close_requested.connect(message_dialog.hide)
	message_dialog.dialog_text = text
	message_dialog.popup_centered()


func _toggle_puzzle_panel() -> void:
	if puzzle_list_panel == null:
		return
	puzzle_list_panel.visible = not puzzle_list_panel.visible
	puzzle_toggle_button.text = "收起魔方列表" if puzzle_list_panel.visible else "展开魔方列表"


func _on_puzzle_selected(idx: int) -> void:
	if desktop_shell_active:
		_set_start_menu_visible(false)
		_open_puzzle_window_for_def(idx)
		return
	_switch(idx)
	if puzzle_list_panel.visible:
		_toggle_puzzle_panel()


func _clear_puzzle_state() -> void:
	if interaction_mode != "":
		_exit_interaction_mode()
	_finish_color_edit_mode()
	_clear_tracking_labels()
	if puzzle_container != null:
		for c in puzzle_container.get_children():
			c.queue_free()
	piece_nodes.clear()
	piece_highlight_nodes.clear()
	bandage_outline_nodes.clear()
	grip_nodes.clear()
	grip_materials.clear()
	axis_nodes.clear()
	engine = null
	selected_grip = -1
	anim = {}
	undo_stack.clear()
	redo_stack.clear()
	cur_idx = -1


func _delete_caches_recursive(dir_path: String) -> int:
	var removed := 0
	var da := DirAccess.open(dir_path)
	if da == null:
		return 0
	for file_name in da.get_files():
		if file_name.to_lower().ends_with(".lcub"):
			var p := dir_path + "/" + file_name
			if DirAccess.remove_absolute(ProjectSettings.globalize_path(p)) == OK:
				removed += 1
	for sub in da.get_directories():
		removed += _delete_caches_recursive(dir_path + "/" + sub)
	return removed


func _delete_all_cache_files() -> int:
	var removed := 0
	for dir_path in [PuzzleDefinitions.PUZZLE_DIR, PuzzleDefinitions.SHARED_DIR]:
		if DirAccess.dir_exists_absolute(dir_path):
			removed += _delete_caches_recursive(dir_path)
	return removed


func _restore_cache_files_from_defs(saved_defs: Array, skip_cache_paths: Array = []) -> int:
	var restored := 0
	for def_v in saved_defs:
		var d: Dictionary = def_v
		if not bool(d.get("unzipped", false)):
			continue
		var source := str(d.get("source", ""))
		if not source.to_lower().ends_with(".unzipped.xml"):
			continue
		var cache_path := source + ".Lcub"
		if cache_path in skip_cache_paths or FileAccess.file_exists(cache_path):
			continue
		var f := FileAccess.open(cache_path, FileAccess.WRITE)
		if f == null:
			continue
		f.store_var(d, true)
		f.close()
		restored += 1
	return restored


func _reset_prepare_cache_reload() -> void:
	var previous_defs: Array = defs
	var skip_caches: Array = []
	if cur_idx >= 0 and cur_idx < defs.size():
		var current_def: Dictionary = defs[cur_idx]
		if bool(current_def.get("unzipped", false)):
			skip_caches.append(str(current_def.get("source", "")) + ".Lcub")
		else:
			var sp := _source_path_for_def(current_def)
			if not sp.is_empty():
				var out_path := _drop_output_path(sp)
				if not out_path.is_empty():
					skip_caches.append(out_path + ".Lcub")
	_delete_all_cache_files()
	_restore_cache_files_from_defs(previous_defs, skip_caches)


func _reload_definitions() -> void:
	if voxel_busy:
		_show_message("正在生成展开文件，请稍候…")
		return
	var old_source := ""
	if cur_idx >= 0 and cur_idx < defs.size():
			old_source = str(defs[cur_idx].get("source", ""))
	var old_defs_snapshot: Array = defs
	_delete_all_cache_files()

	# 鍒锋柊鏃跺厛妫€鏌?Program Files 鐨勬簮鏂囦欢锛屾妸缂哄け/杩囨湡鐨勫睍寮€鏂囦欢鐢熸垚鍒?Puzzles銆?
	var sources: Array = PuzzleDefinitions.all_source_records()
	var generated := 0
	if not sources.is_empty():
		voxel_busy = true
		_show_refresh_progress("正在刷新模型…", 0.0)
		for i in sources.size():
			var rec: Dictionary = sources[i]
			_set_refresh_progress(float(i) / float(sources.size()), "正在刷新模型 %d/%d" % [i + 1, sources.size()])
			gen_status = "正在刷新 %d/%d: %s" % [
				i + 1, sources.size(), str(rec.get("base", ""))]
			_update_hud()
			if await _generate_expanded_source(rec):
				generated += 1
			_set_refresh_progress(float(i + 1) / float(sources.size()))
			await get_tree().process_frame
		_restore_cache_files_from_defs(old_defs_snapshot)
		_set_refresh_progress(1.0, "正在重新加载模型定义…")
		await get_tree().process_frame

	defs = PuzzleDefinitions.all()
	_rebuild_puzzle_buttons()
	if not sources.is_empty():
		_hide_refresh_progress()
		voxel_busy = false
		gen_status = ""
	if desktop_shell_active:
		return
	if defs.is_empty():
		_clear_puzzle_state()
		_update_hud()
		_show_message("没有可加载的魔方文件。\n请把 XML 放到 Program Files/Puzzles，\n或使用通用导入。")
		return
	var pick := 0
	for i in defs.size():
		if str(defs[i].get("source", "")) == old_source:
			pick = i
			break
	cur_idx = -1
	_switch(pick)
	if puzzle_list_panel.visible:
		_toggle_puzzle_panel()
	if generated > 0:
		_show_message("刷新完成: 在 Puzzles/ 生成了 %d 个文件" % generated)


func _generate_expanded_source(rec: Dictionary, force: bool = false) -> bool:
	var src := str(rec.get("path", ""))
	if src.is_empty() or not FileAccess.file_exists(src):
		return false
	var lower := src.to_lower()
	var base := src.get_file()
	var stem := base
	if lower.ends_with(".lcube.xml") or lower.ends_with(".lcube.unzipped.xml"):
		return false
	if lower.ends_with(".xml"):
		stem = base.substr(0, base.length() - ".xml".length())
	var out_dir := PuzzleDefinitions.output_dir_for_source(src)
	var out := out_dir + "/" + stem + ".unzipped.xml"
	DirAccess.make_dir_recursive_absolute(out_dir)
	if not force and FileAccess.file_exists(out) \
			and FileAccess.get_modified_time(out) >= FileAccess.get_modified_time(src):
		return false

	var def: Dictionary = PuzzleDefinitions._load_record(rec)
	if def.is_empty():
		return false
	var xml := ""
	var cache_def: Dictionary = {}
	if bool(def.get("curved_generation", false)):
		# 标准 XML 的 #Type="Cone"/"Sphere" 高级注释: 使用 CSG 曲面切割。
		var host := Node3D.new()
		host.visible = false
		add_child(host)
		var generated: Dictionary = await CSGCutter.generate(def, host)
		host.queue_free()
		if generated.is_empty():
			return false
		generated["source"] = out
		generated["unzipped"] = true
		cache_def = generated
		var out_def: Dictionary = generated.duplicate(true)
		var tri_parts: Array = []
		for p in generated.get("pieces", []):
			tri_parts.append({
				"vertices": p["vertices"],
				"faces": p["faces"],
				"sides": p.get("sides", PackedInt32Array()),
				"cut_edges": p.get("cut_edges", PackedVector3Array()),
			})
		out_def["parts"] = tri_parts
		out_def["base"] = null
		out_def["split_by_axes"] = false
		xml = PuzzleXML.stringify(out_def)
	else:
		var parts: Array = def.get("parts", [])
		if parts.is_empty():
			return false
		var extent := 0.5
		for part in parts:
			for v in part["vertices"]:
				extent = maxf(extent, maxf(absf(v.x), maxf(absf(v.y), absf(v.z))))
		var eng = PuzzleEngine.new()
		eng.setup(parts, def.get("grips", []), float(def.get("turn", PI / 2.0)),
				float(def.get("jumble", 0.0)), extent,
				bool(def.get("split_by_axes", true)))
		if bool(def.get("remove_gray", false)):
			eng.filter_gray_pieces()
		if eng.pieces.is_empty():
			return false
		var split_parts: Array = []
		for p in eng.pieces:
			split_parts.append({
				"vertices": p["base_vertices"],
				"faces": p["base_faces"],
				"cylinder_id": int(p.get("cylinder_id", -1)),
					"circle_axis": p.get("circle_axis", null),
					"circle_face": int(p.get("circle_face", 0)),
			})
		var up: Dictionary = def.duplicate(true)
		up["parts"] = split_parts
		up["base"] = null
		up["split_by_axes"] = false
		up["unzipped"] = true
		up["source"] = out
		cache_def = up
		xml = PuzzleXML.stringify(up)

	if xml.is_empty() or cache_def.is_empty():
		return false
	var cache := out + ".Lcub"
	var cf := FileAccess.open(cache, FileAccess.WRITE)
	if cf == null:
		return false
	cf.store_var(cache_def, true)
	cf.close()
	return true


func _refresh_puzzle_list() -> void:
	if desktop_shell_active:
		return
	for i in puzzle_buttons.size():
		var b: Button = puzzle_buttons[i]
		var current := i == cur_idx
		var col := Color(1.0, 0.65, 0.15) if current else Color(0.88, 0.90, 0.95)
		b.add_theme_color_override("font_color", col)
		b.add_theme_color_override("font_hover_color",
				Color(1.0, 0.80, 0.40) if current else Color(1, 1, 1))


func _apply_camera() -> void:
	var dir := (orbit_basis * Vector3(0, 0, 1)).normalized()
	camera.position = dir * cam_dist
	var up := (orbit_basis * Vector3.UP).normalized()
	# 濮濓絽顕稉銈嗙€弮?up 閸滃矁顫嬬痪鍨挬鐞涘矉绱漧ook_at 娴兼岸鈧偓閸栨牭绱遍幑顫娑擃亜鐎惄瀛樻煙閸氭垯鈧?
	if absf(up.dot(dir)) > 0.999:
		up = (orbit_basis * Vector3.RIGHT).normalized()
	camera.look_at(Vector3.ZERO, up)


func _orbit(d: Vector2) -> void:
	if d.length() < 0.001:
		return
	var speed := 0.005
	# 鐏炲繐绠风粚娲？鏉炪劏鎶楅悶鍐跨窗閹跺﹥瀚嬮崝銊︽煙閸氭垶妲х亸鍕灇閻╁憡婧€楠炴娊娼伴崘鍛畱娑撯偓閺嶈妫嗘潪顒冮叡閵?
	# 鏉╂瑦鐗卞锕€褰稿姝岀箼缂佹洖鐫嗛獮鏇犵彨閻╁瓨鏌熼崥鎴欌偓浣风瑐娑撳妗堟潻婊呯搏鐏炲繐绠峰鏉戦挬閺傜懓鎮滈敍?
	# 娑撳秳绱伴崓蹇撴祼鐎规矮绗橀悾?Y 鏉炴挳鍋呴弽宄版躬娣囶垯璇濈搾濠呯箖 鍗?0鎺?閸氬骸鍤悳棰佺閸氭垼濡濠氭敚閵?
	var b := orbit_basis.orthonormalized()
	# 鏉?= -(鐏炲繐绠烽崣?* dy + 鐏炲繐绠锋稉?* dx)閿涙艾涔忛崣?娑撳﹣绗呴柈鑺ユЦ閳ユ粍濮勬担蹇涚摕閺傝瀚嬮崝銊⑩偓婵堟畱閺傜懓鎮滈妴?
	var axis := (b.x * (-d.y) + b.y * (-d.x)).normalized()
	var angle := d.length() * speed
	orbit_basis = Basis(axis, angle) * orbit_basis
	orbit_basis = orbit_basis.orthonormalized()
	_apply_camera()


func _zoom(sign: int) -> void:
	cam_dist = clampf(cam_dist * (1.0 + sign * 0.1), 1.2, 8.0)
	_apply_camera()


func build_puzzle(def: Dictionary) -> void:
	if interaction_mode != "":
		_exit_interaction_mode()
	_finish_color_edit_mode()
	for c in puzzle_container.get_children():
		c.queue_free()
	piece_nodes.clear()
	piece_highlight_nodes.clear()
	bandage_outline_nodes.clear()
	grip_nodes.clear()
	grip_materials.clear()
	axis_nodes.clear()
	selected_grip = -1
	anim = {}
	undo_stack.clear()
	redo_stack.clear()

	var explicit := bool(def.get("explicit", false))
	if bool(def.get("source_only", false)):
		_show_message("曲面源文件需要先生成展开文件; 请点击“刷新模型”。")
		return
	var parts: Array = def.get("pieces", []) if explicit else def.get("parts", [])
	if parts.is_empty():
		if def.has("base") and def["base"] is Dictionary:
			parts = [def["base"]]
		else:
			_show_message("魔方数据缺少 base/pieces")
			return
	var extent := 0.5
	for part in parts:
		for v in part["vertices"]:
			extent = maxf(extent, maxf(absf(v.x), maxf(absf(v.y), absf(v.z))))
	model_extent = extent

	engine = PuzzleEngine.new()
	if explicit:
		engine.setup_explicit(parts, def["grips"], def["turn"], def["jumble"], extent)
	else:
		engine.setup(parts, def["grips"], def["turn"], def["jumble"], extent,
				bool(def.get("split_by_axes", true)), def.get("cylinders", []),
				def.get("connects", []))
	if bool(def.get("remove_gray", false)):
		engine.filter_gray_pieces()
	if not explicit:
		_maybe_write_standard_unzipped(def)
	_restore_saved_history(def.get("move_history", []) as Array)

	# 閸愬懘鍎撮崸妤冩暏缂佺喍绔撮惃?body color閿?lCube.xml 閸欘垯浜掗崷?<Body Color="..."/> 闁插矁顩惄鏍モ偓?
	var internal := Color(0.5, 0.5, 0.5)
	if explicit and def.get("body_color", null) is Color:
		internal = def["body_color"]

	# 閹碘偓閺堝娼￠崗杈╂暏娑撯偓娴犱粙绮﹂懝鑼殠濡楀棙娼楃拹顭掔幢缁炬寧顢嬮悽?PRIMITIVE_LINES 缂佹ê鍩楅敍宀€鍤庣€硅姤妲哥仦蹇撶閸嶅繒绀岄敍?
	# 閺€鎯с亣閺冩湹绗夋导姘綁缁绱濋懗鎴掔箽閹?pCubes 闁絿顫掔紒鍡氣偓灞芥綆閸栤偓閻ㄥ嫬鍨忛崜鑼殠閵?
	# 妞ゅ墎鍋ｉ惈鈧懝鎻掓珤閹跺﹦鍤庡▽鑳潒缁炬寧鏌熼崥鎴濈窔閻╁憡婧€閹恒劋绔撮悙鐧哥礄閸欘亝鏁煎ǎ鍗炲閵嗕椒绗夐弨鐟扮潌楠炴洑缍呯純顕嗙礆閿?
	# 闁灝鍘ょ痪鎸庮劀婵傚€熷垱閸︺劑娼版潏閫涚瑐閺冩湹楠囬悽?z-fighting閿涘本鏂佹径褍鎮楅崙铏瑰箛閾忔氨鍤?閺傤厾鍤庨妴?
	var line_shader := Shader.new()
	line_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float depth_bias = 0.0008;
uniform float line_width_px = 1.2;
uniform vec2 screen_size = vec2(1152.0, 648.0);
uniform vec3 line_color : source_color = vec3(0.0, 0.0, 0.0);

void vertex() {
	// UV + UV2 保存线段的另一个端点与侧别; 
	// 在屏幕空间把线段向两侧扩成指定像素宽度的带状三角形。
	vec3 other = vec3(UV.x, UV.y, UV2.x);
	float side = UV2.y;
	vec4 va = VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
	vec4 vb = VIEW_MATRIX * MODEL_MATRIX * vec4(other, 1.0);
	vec3 to_cam_a = -va.xyz;
	vec3 to_cam_b = -vb.xyz;
	if (length(to_cam_a) > 0.0001) {
		va.xyz += normalize(to_cam_a) * depth_bias;
	}
	if (length(to_cam_b) > 0.0001) {
		vb.xyz += normalize(to_cam_b) * depth_bias;
	}
	vec4 ca = PROJECTION_MATRIX * va;
	vec4 cb = PROJECTION_MATRIX * vb;
	vec2 da = ca.xy / max(ca.w, 0.00001);
	vec2 db = cb.xy / max(cb.w, 0.00001);
	vec2 pd = (db - da) * screen_size * 0.5;
	if (length(pd) > 0.00001) {
		pd = normalize(pd);
	} else {
		pd = vec2(1.0, 0.0);
	}
	vec2 perp = vec2(-pd.y, pd.x);
	ca.xy += perp * (side * line_width_px * 0.5) * (2.0 / screen_size) * ca.w;
	POSITION = ca;
}

void fragment() {
	ALBEDO = line_color;
}
"""
	var line_mat := ShaderMaterial.new()
	line_mat.shader = line_shader
	line_material = line_mat
	line_material.set_shader_parameter("screen_size", get_viewport().get_visible_rect().size)
	line_material.set_shader_parameter("line_width_px", outline_width)
	internal_color = internal

	# 閹碘偓閺堝娼￠崗杈╂暏娑撯偓娴犺姤娼楃拹顭掔幢妫版粏澹婇柈钘夋躬缂冩垶鐗告い鍓佸仯閼规煡鍣烽敍灞肩瑝闂団偓鐟曚焦鐦￠崸妞剧娴犺姤娼楃拹銊ｂ偓?
	var piece_mat := StandardMaterial3D.new()
	piece_mat.vertex_color_use_as_albedo = true
	piece_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	piece_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	piece_material = piece_mat
	highlight_material = StandardMaterial3D.new()
	highlight_material.albedo_color = Color(1.0, 0.82, 0.15, 0.45)
	highlight_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	highlight_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	highlight_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	# 閺囨煡娼伴崸妤冩畱 ArrayMesh 閸欘亜婀粭顑跨濞嗏剝鐎鐚寸幢閸掑洦宕查崶鐐存降閺冨墎娲块幒銉ヮ槻閻劊鈧?
	var mesh_cache: Dictionary = def.get("mesh_cache", {})
	if not def.has("mesh_cache"):
		def["mesh_cache"] = mesh_cache
	for pi in engine.pieces.size():
		var p: Dictionary = engine.pieces[pi]
		if explicit:
			# 閺囨煡娼伴崸妞剧瑝闂団偓鐟曚線鈧劙娼扮痪鎸庮攱閿涙稐绡冩稉宥夋付鐟曚胶鏁?Node3D 閸愬秴瀵樻稉鈧仦鍌樷偓?
			# 缂冩垶鐗搁弰?unshaded 閻ㄥ嫸绱濆▔鏇犲殠閸欘垯浜掗惇浣瑰竴閿涘苯鍣虹亸鎴︺€婇悙鐟板敶鐎涙ê鎷伴弸鍕紦閺冨爼妫块妴?
			var mesh: ArrayMesh
			if mesh_cache.has(pi):
				mesh = mesh_cache[pi]
			else:
				mesh = ConvexUtils.build_mesh(
						p["base_vertices"], p["base_faces"], internal, false)
				mesh_cache[pi] = mesh
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = piece_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if bool(def.get("voxel_generated", false)) or bool(def.get("triangle_generated", false)):
				var node := Node3D.new()
				node.add_child(mi)
				var edges: PackedVector3Array = p.get("cut_edges", p.get("voxel_edges", PackedVector3Array()))
				if edges.size() >= 2:
					var line_mesh: ArrayMesh = ConvexUtils.build_thick_edge_from_segments(edges)
					var emi := MeshInstance3D.new()
					emi.mesh = line_mesh
					emi.material_override = line_mat
					emi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					node.add_child(emi)
				puzzle_container.add_child(node)
				piece_nodes.append(node)
				_add_piece_highlight(node, mesh)
			else:
				puzzle_container.add_child(mi)
				piece_nodes.append(mi)
				_add_piece_highlight(mi, mesh)
			continue

		var mesh2: ArrayMesh = ConvexUtils.build_mesh(p["base_vertices"], p["base_faces"], internal)
		var node := Node3D.new()
		var mi2 := MeshInstance3D.new()
		mi2.mesh = mesh2
		mi2.material_override = piece_mat
		node.add_child(mi2)
		# 楠炴娊娼伴崸妤冩暏闁劙娼版鎴ｅ缁炬寧顢嬬悰銊у箛閸掑洤澹婄痪瑁も偓?
		var edge_mesh: ArrayMesh = _build_piece_edge_mesh_auto(p)
		var emi := MeshInstance3D.new()
		emi.mesh = edge_mesh
		emi.material_override = line_mat
		emi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(emi)
		puzzle_container.add_child(node)
		piece_nodes.append(node)
		_add_piece_highlight(node, mesh2)

	var axis_mat := StandardMaterial3D.new()
	axis_mat.albedo_color = Color(1.0, 0.3, 0.72)
	axis_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	axis_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	axis_mat.no_depth_test = true
	var axis_neg_mat := StandardMaterial3D.new()
	axis_neg_mat.albedo_color = Color(0.25, 0.62, 1.0)
	axis_neg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	axis_neg_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	axis_neg_mat.no_depth_test = true

	for i in engine.grips.size():
		var g: Dictionary = engine.grips[i]
		var node := Node3D.new()
		var anchor := Node3D.new()
		anchor.position = engine.grip_dot_local(i)
		node.add_child(anchor)

		var mi := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.045
		sph.height = 0.09
		sph.radial_segments = 12
		sph.rings = 8
		mi.mesh = sph
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.2, 0.85, 0.85)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = mat
		anchor.add_child(mi)

		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		sb.set_meta("grip", i)
		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 0.08
		cs.shape = sp
		sb.add_child(cs)
		anchor.add_child(sb)

		puzzle_container.add_child(node)
		grip_nodes.append(node)
		grip_materials.append(mat)

		var axis := engine.grips[i]["axis_local"] as Vector3
		var base:= engine.grips[i].get("base_vector", Vector3.ZERO) as Vector3
		var half_len := model_extent * 1.9
		var axis_arrays: Array = []
		axis_arrays.resize(Mesh.ARRAY_MAX)
		axis_arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
			base, base + axis * half_len])
		var axis_mesh := ArrayMesh.new()
		axis_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, axis_arrays)
		var axis_mi := MeshInstance3D.new()
		axis_mi.mesh = axis_mesh
		axis_mi.material_override = axis_mat
		axis_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		axis_mi.visible = show_axes
		puzzle_container.add_child(axis_mi)
		axis_nodes.append(axis_mi)
		# 负半轴用蓝色，正半轴用粉色并在末端加箭头。
		var neg_arrays: Array = []
		neg_arrays.resize(Mesh.ARRAY_MAX)
		neg_arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
			base - axis * half_len, base])
		var neg_mesh := ArrayMesh.new()
		neg_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, neg_arrays)
		var neg_mi := MeshInstance3D.new()
		neg_mi.mesh = neg_mesh
		neg_mi.material_override = axis_neg_mat
		neg_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		axis_mi.add_child(neg_mi)
		var arrow := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.06
		cone.height = 0.18
		cone.radial_segments = 12
		cone.rings = 1
		arrow.mesh = cone
		arrow.material_override = axis_mat
		arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if axis.normalized().dot(Vector3.UP) < -0.9999:
			arrow.basis = Basis(Vector3.RIGHT, PI)
		else:
			arrow.basis = Basis(Quaternion(Vector3.UP, axis.normalized()))
		arrow.position = base + axis.normalized() * (half_len - 0.09)
		axis_mi.add_child(arrow)

	_refresh_bandage_outlines()
	update_transforms()
	update_selection()
	_refresh_tracking_labels()


# .xml 濠ф劖鏋冩禒鑸垫Ц缁嬪绨崠鏍х暰娑斿绱辩粭顑跨濞嗏€冲鏉炶棄鎮楃粋鑽ゅ殠鐏炴洖绱戦幋?.unzipped.xml閿?
# 閺€鎯у煂 Puzzles/ 闁插被鈧倷绠ｉ崥搴″鏉炶棄娅掓导姘喘閸忓牅濞囬悽銊ョ潔瀵偓閸氬海娈戦弬鍥︽閵?
func _maybe_write_standard_unzipped(def: Dictionary) -> void:
	if bool(def.get("unzipped", false)):
		return
	if bool(def.get("curved_generation", false)):
		return
	if (def.get("grips", []) as Array).is_empty():
		return
	var src := str(def.get("source", ""))
	if not src.to_lower().ends_with(".xml") or src.to_lower().ends_with(".unzipped.xml"):
		return
	var stem := src.get_file().get_basename()
	var out: String
	if src.begins_with(PuzzleDefinitions.XML_DIR):
		out = PuzzleDefinitions.PUZZLE_DIR + "/" + stem + ".unzipped.xml"
	else:
		# 娴犲骸鍙℃禍?Downloads 鐎电厧鍙嗛惃鍕垼閸?XML閿涘苯鐫嶅鈧弬鍥︽閸愭瑥娲栭崥宀€娲拌ぐ鏇礉
		# 娑撳秴鍟撶粔璇插З缁旑垯绗夐崣顖濐問闂傤喚娈?res:// Puzzles閵?
		out = src.get_base_dir() + "/" + stem + ".unzipped.xml"
	var cache_path := out + ".Lcub"
	if FileAccess.file_exists(cache_path) \
			and FileAccess.get_modified_time(cache_path) >= FileAccess.get_modified_time(src):
		return
	var up: Dictionary = def.duplicate(true)
	var split_parts: Array = []
	for p in engine.pieces:
		split_parts.append({
			"vertices": p["base_vertices"],
			"faces": p["base_faces"],
			"cylinder_id": int(p.get("cylinder_id", -1)),
					"circle_axis": p.get("circle_axis", null),
					"circle_face": int(p.get("circle_face", 0)),
		})
	up["parts"] = split_parts
	up["base"] = null
	up["split_by_axes"] = false
	var xml: String = PuzzleXML.stringify(up)
	if xml.is_empty():
		return
	up["source"] = out
	up["unzipped"] = true
	var cf := FileAccess.open(cache_path, FileAccess.WRITE)
	if cf != null:
		cf.store_var(up, true)
		cf.close()


func update_transforms() -> void:
	for i in piece_nodes.size():
		var pos: Vector3 = engine.piece_position(i)
		if explosion_strength > 0.0 and i < engine.pieces.size():
			var p: Dictionary = engine.pieces[i]
			var m: PackedFloat64Array = p["rot"]
			var c: Vector3 = p["centroid_local"]
			var wc := Vector3(
				m[0] * c.x + m[1] * c.y + m[2] * c.z,
				m[3] * c.x + m[4] * c.y + m[5] * c.z,
				m[6] * c.x + m[7] * c.y + m[8] * c.z) + pos
			pos += wc * explosion_strength
		piece_nodes[i].transform = Transform3D(engine.piece_basis(i), pos)
	for i in grip_nodes.size():
		grip_nodes[i].transform = Transform3D(engine.grip_basis(i), Vector3.ZERO)
	for i in axis_nodes.size():
		axis_nodes[i].transform = Transform3D(engine.grip_basis(i), Vector3.ZERO)


func _add_piece_highlight(parent: Node, mesh: ArrayMesh) -> void:
	var hi := MeshInstance3D.new()
	hi.mesh = mesh
	hi.material_override = highlight_material
	hi.scale = Vector3(1.035, 1.035, 1.035)
	hi.visible = false
	hi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(hi)
	piece_highlight_nodes.append(hi)


func _build_piece_edge_mesh_auto(p: Dictionary) -> ArrayMesh:
	var faces: Array = p["base_faces"]
	# CSG 生成的展开模型只有三角形面; 没有 .Lcub 时从彩色/灰色面的公共边重建切割线，
	# 避免把每个三角形的内部三角化边都画成密集线框。
	if faces.size() >= 20:
		var triangle_count := 0
		var colored_count := 0
		for fi in faces.size():
			var f: Dictionary = faces[fi]
			var idx: PackedInt32Array = f["indices"]
			if idx.size() == 3:
				triangle_count += 1
			if f.get("color", null) is Color:
				colored_count += 1
		if triangle_count * 100 >= faces.size() * 95 \
				and colored_count > 0 and colored_count < faces.size():
			var edges := CSGCutter._color_boundary_cut_edges(p["base_vertices"], faces)
			if edges.size() >= 2:
				return ConvexUtils.build_thick_edge_from_segments(edges)
			return ArrayMesh.new()
	return ConvexUtils.build_edge_mesh(p["base_vertices"], faces)


func _piece_edge_segments(p: Dictionary) -> PackedVector3Array:
	if engine.explicit_mode:
		if bool(p.get("force_edges", false)):
			return ConvexUtils.collect_face_edges(p["base_vertices"], p["base_faces"])
		return p.get("cut_edges", p.get("voxel_edges", PackedVector3Array()))
	return ConvexUtils.collect_face_edges(p["base_vertices"], p["base_faces"])


func _edge_key_q(a: Vector3, b: Vector3) -> String:
	var sa := "%d,%d,%d" % [int(round(a.x * 10000.0)),
		int(round(a.y * 10000.0)), int(round(a.z * 10000.0))]
	var sb := "%d,%d,%d" % [int(round(b.x * 10000.0)),
		int(round(b.y * 10000.0)), int(round(b.z * 10000.0))]
	if sa <= sb:
		return sa + "|" + sb
	return sb + "|" + sa


func _refresh_bandage_outlines() -> void:
	for n in bandage_outline_nodes:
		if is_instance_valid(n):
			n.queue_free()
	bandage_outline_nodes.clear()
	if engine == null:
		return
	# 先恢复每块自己的切割线。
	for node in piece_nodes:
		if not is_instance_valid(node):
			continue
		for child in node.get_children():
			if child is MeshInstance3D and child.material_override == line_material:
				child.visible = true
	var groups: Dictionary = {}
	for i in engine.pieces.size():
		var bid := int(engine.pieces[i].get("bandage_id", -1))
		if bid >= 0:
			if not groups.has(bid):
				groups[bid] = []
			groups[bid].append(i)
	for bid in groups.keys():
		var members: Array = groups[bid]
		if members.size() < 2:
			continue
		for i in members:
			var node = piece_nodes[int(i)]
			for child in node.get_children():
				if child is MeshInstance3D and child.material_override == line_material:
					# 捆绑组自己生成一条只含外边界的描边，内部的接缝不画。
					child.visible = false
		var anchor := int(members[0])
		var pa: Dictionary = engine.pieces[anchor]
		var ta := Transform3D(engine.piece_basis(anchor), pa.get("pos", Vector3.ZERO))
		var inv_ta := ta.affine_inverse()
		var edge_entries: Dictionary = {}
		var member_surfaces: Array = []
		for mi in members:
			var pi := int(mi)
			var pm: Dictionary = engine.pieces[pi]
			var tm := Transform3D(engine.piece_basis(pi), pm.get("pos", Vector3.ZERO))
			var rel := inv_ta * tm
			var local_faces: Array = []
			var base_verts: PackedVector3Array = pm["base_vertices"]
			var ba := AABB()
			var ba_anchor := AABB()
			if base_verts.size() > 0:
				ba = AABB(base_verts[0], Vector3.ZERO)
				ba_anchor = AABB(rel * base_verts[0], Vector3.ZERO)
				for v in base_verts:
					ba = ba.expand(v)
					ba_anchor = ba_anchor.expand(rel * v)
			for f in pm["base_faces"]:
				var poly := PackedVector3Array()
				for idx in f["indices"]:
					poly.append(base_verts[int(idx)])
				local_faces.append(poly)
			member_surfaces.append({
				"index": pi, "inv_rel": rel.affine_inverse(),
				"faces": local_faces, "aabb": ba, "aabb_anchor": ba_anchor,
			})
			var segs := _piece_edge_segments(pm)
			for k in range(0, segs.size() - 1, 2):
				var a0 := rel * segs[k]
				var b0 := rel * segs[k + 1]
				if a0.distance_squared_to(b0) < 1e-12:
					continue
				var key := _edge_key_q(a0, b0)
				if not edge_entries.has(key):
					edge_entries[key] = [a0, b0, {pi: true}]
				else:
					var owners0: Dictionary = edge_entries[key][2]
					owners0[pi] = true
		var kept := PackedVector3Array()
		for key in edge_entries.keys():
			var ent: Array = edge_entries[key]
			var owners: Dictionary = ent[2]
			if owners.size() != 1:
				continue
			# 精确公共边相消之外，还要处理两侧切割面细分不一致的情况: 
			# 把落在另一块成员表面上的部分裁掉，只保留真正露在外面的子段。
			var owner := int(owners.keys()[0])
			var exposed_parts: Array = _edge_uncovered_intervals(
				ent[0], ent[1], owner, member_surfaces)
			for part in exposed_parts:
				var seg_a: Vector3 = ent[0].lerp(ent[1], float(part[0]))
				var seg_b: Vector3 = ent[0].lerp(ent[1], float(part[1]))
				if seg_a.distance_squared_to(seg_b) > 1e-10:
					kept.append(seg_a)
					kept.append(seg_b)
		if kept.size() < 2:
			continue
		var gm := ConvexUtils.build_thick_edge_from_segments(kept)
		var gmi := MeshInstance3D.new()
		gmi.mesh = gm
		gmi.material_override = line_material
		gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece_nodes[anchor].add_child(gmi)
		bandage_outline_nodes.append(gmi)


func _edge_uncovered_intervals(a: Vector3, b: Vector3, owner: int, surfaces: Array) -> Array:
	var candidates: Array = []
	var edge_box := AABB(a, Vector3.ZERO).expand(b).grow(0.0005)
	for s in surfaces:
		if int(s["index"]) == owner:
			continue
		if (s["aabb_anchor"] as AABB).intersects(edge_box):
			candidates.append(s)
	if candidates.is_empty():
		return [[0.0, 1.0]]
	var n := 24
	var cover: Array = []
	for i in n:
		cover.append(_point_on_other_bandage_surfaces(
			a.lerp(b, (float(i) + 0.5) / float(n)), candidates))
	if not cover.has(true):
		return [[0.0, 1.0]]
	var covered: Array = []
	var i := 0
	while i < n:
		if not bool(cover[i]):
			i += 1
			continue
		var s0 := i
		while i + 1 < n and bool(cover[i + 1]):
			i += 1
		var s1 := i
		var lo := float(s0) / float(n)
		var hi := float(s1 + 1) / float(n)
		if s0 > 0:
			lo = _refine_bandage_cover_boundary(a, b, candidates,
				(float(s0) - 0.5) / float(n), (float(s0) + 0.5) / float(n))
		else:
			lo = 0.0
		if s1 < n - 1:
			hi = _refine_bandage_cover_boundary(a, b, candidates,
				(float(s1) + 0.5) / float(n), (float(s1) + 1.5) / float(n))
		else:
			hi = 1.0
		if not covered.is_empty() and lo <= float(covered[covered.size() - 1][1]) + 1e-5:
			covered[covered.size() - 1][1] = maxf(float(covered[covered.size() - 1][1]), hi)
		else:
			covered.append([lo, hi])
		i += 1
	var out: Array = []
	var cursor := 0.0
	for c in covered:
		if float(c[0]) > cursor + 0.002:
			out.append([cursor, float(c[0])])
		cursor = maxf(cursor, float(c[1]))
	if cursor < 1.0 - 0.002:
		out.append([cursor, 1.0])
	return out


func _refine_bandage_cover_boundary(a: Vector3, b: Vector3, candidates: Array,
		t_uncovered: float, t_covered: float) -> float:
	var lo := t_uncovered
	var hi := t_covered
	for _iter in 8:
		var mid := (lo + hi) * 0.5
		if _point_on_other_bandage_surfaces(a.lerp(b, mid), candidates):
			hi = mid
		else:
			lo = mid
	return (lo + hi) * 0.5


func _point_on_other_bandage_surfaces(p: Vector3, surfaces: Array) -> bool:
	for s in surfaces:
		if _point_on_bandage_surface(p, s):
			return true
	return false


func _point_on_bandage_surface(p: Vector3, s: Dictionary) -> bool:
	var eps := 0.0005
	var ab: AABB = s["aabb"]
	if ab.size.length_squared() <= 0.0 or not ab.grow(eps).has_point(p):
		return false
	for poly in s["faces"]:
		if (poly as PackedVector3Array).size() < 3:
			continue
		var pts: PackedVector3Array = poly
		var nn := Vector3.ZERO
		for i in range(1, pts.size() - 1):
			nn += (pts[i] - pts[0]).cross(pts[i + 1] - pts[0])
		if nn.length_squared() < 1e-16:
			continue
		var nrm := nn.normalized()
		if absf(nrm.dot(p - pts[0])) > eps:
			continue
		var u := Vector3.ZERO
		for i in range(1, pts.size()):
			u = pts[i] - pts[0]
			if u.length_squared() > 1e-16:
				u = u.normalized()
				break
		if u.length_squared() < 0.5:
			continue
		var v := nrm.cross(u).normalized()
		var p2 := Vector2((p - pts[0]).dot(u), (p - pts[0]).dot(v))
		var pos_side := 0
		var neg_side := 0
		for i in pts.size():
			var a2 := Vector2((pts[i] - pts[0]).dot(u), (pts[i] - pts[0]).dot(v))
			var b2 := Vector2((pts[(i + 1) % pts.size()] - pts[0]).dot(u),
				(pts[(i + 1) % pts.size()] - pts[0]).dot(v))
			var side := (b2 - a2).cross(p2 - a2)
			if side > eps:
				pos_side += 1
			elif side < -eps:
				neg_side += 1
			if pos_side > 0 and neg_side > 0:
				break
		if pos_side > 0 and neg_side > 0:
			continue
		return true
	return false


func update_selection() -> void:
	_refresh_grip_colors()
	_update_hud()
	_refresh_turn_buttons()


func _on_dots_toggle(enabled: bool) -> void:
	show_turnable_dots = enabled
	update_selection()


func _refresh_piece_highlights() -> void:
	for i in piece_highlight_nodes.size():
		var hi = piece_highlight_nodes[i]
		if is_instance_valid(hi):
			hi.visible = interaction_mode != "" and selected_pieces.has(i)


func _exit_interaction_mode() -> void:
	interaction_mode = ""
	selected_pieces.clear()
	selection_history.clear()
	if bandage_panel != null:
		bandage_panel.visible = false
	if unbandage_panel != null:
		unbandage_panel.visible = false
	if cut_panel != null:
		cut_panel.visible = false
	selected_cut_key = ""
	surface_preview_by_key.clear()
	cut_candidate_by_key.clear()
	cut_candidate_buttons.clear()
	_clear_surface_previews()
	_refresh_piece_highlights()


func _start_bandage_mode() -> void:
	if anim.size() > 0 or engine == null:
		return
	if interaction_mode == "bandage":
		_exit_interaction_mode()
		return
	interaction_mode = "bandage"
	selected_pieces.clear()
	selection_history.clear()
	bandage_panel.visible = true
	unbandage_panel.visible = false
	cut_panel.visible = false
	selected_cut_key = ""
	cut_candidate_by_key.clear()
	cut_candidate_buttons.clear()
	_clear_surface_previews()
	_refresh_piece_highlights()


func _start_unbandage_mode() -> void:
	if anim.size() > 0 or engine == null:
		return
	if edit_mode_active:
		_start_edit_cut_mode()
		return
	if interaction_mode == "cut":
		_exit_interaction_mode()
		return
	interaction_mode = "cut"
	selected_pieces.clear()
	selection_history.clear()
	bandage_panel.visible = false
	unbandage_panel.visible = true
	cut_panel.visible = true
	selected_cut_key = ""
	_rebuild_cut_candidates()
	for grp in cut_candidate_groups:
		_set_surface_preview(int(grp["gid"]), true)
	_rebuild_cut_candidates()
	_refresh_cut_surface_highlight()
	_refresh_piece_highlights()


func _toggle_piece_selection(piece_index: int) -> void:
	if piece_index < 0 or piece_index >= engine.pieces.size():
		return
	var ids: Array = [piece_index]
	var bid := int(engine.pieces[piece_index].get("bandage_id", -1))
	if bid >= 0:
		ids.clear()
		for i in engine.pieces.size():
			if int(engine.pieces[i].get("bandage_id", -1)) == bid:
				ids.append(i)
	var all_sel := true
	for i in ids:
		if not selected_pieces.has(i):
			all_sel = false
			break
	var added: Array = []
	var removed: Array = []
	if all_sel:
		for i in ids:
			selected_pieces.erase(i)
			removed.append(i)
	else:
		for i in ids:
			if not selected_pieces.has(i):
				selected_pieces[i] = true
				added.append(i)
	selection_history.append({"added": added, "removed": removed})
	_refresh_piece_highlights()


func _undo_piece_pick() -> void:
	if selection_history.is_empty():
		return
	var act: Dictionary = selection_history.pop_back()
	if act.has("cut_was"):
		_set_cut_surface(str(act.get("cut_was", "")), false)
		return
	for i in act.get("added", []):
		selected_pieces.erase(i)
	for i in act.get("removed", []):
		selected_pieces[i] = true
	_refresh_piece_highlights()


func _clear_piece_selection() -> void:
	selected_pieces.clear()
	selection_history.clear()
	_set_cut_surface("", false)
	_refresh_piece_highlights()


func _confirm_bandage() -> void:
	if engine == null or selected_pieces.size() < 2:
		_show_message("请至少选择两个块再确认捆绑。")
		return
	var max_id := 0
	for p in engine.pieces:
		max_id = maxi(max_id, int(p.get("bandage_id", 0)))
	var new_id := max_id + 1
	for i in selected_pieces.keys():
		engine.pieces[int(i)]["bandage_id"] = new_id
	_refresh_bandage_outlines()
	undo_stack.clear()
	redo_stack.clear()
	_exit_interaction_mode()
	update_selection()
	_update_hud()


func _on_selection_click(pos: Vector2) -> void:
	var pick := _pick_piece(pos)
	if pick.is_empty():
		return
	_toggle_piece_selection(int(pick["index"]))


func _confirm_unbandage() -> void:
	if edit_mode_active:
		if selected_cut_key.is_empty() or not cut_candidate_by_key.has(selected_cut_key):
			_show_message("请选择一个切割面。")
			return
		await _edit_apply_cut_candidate(selected_cut_key)
		return
	if selected_pieces.is_empty():
		_show_message("请先点击要解绑或切割的块。")
		return
	if selected_cut_key.is_empty() or not cut_candidate_by_key.has(selected_cut_key):
		_show_message("请选择一个切割面。")
		return
	var cand: Dictionary = cut_candidate_by_key[selected_cut_key]
	await _choose_cut_surface(cand["surface"])


func _pick_cut_surface_at(pos: Vector2) -> String:
	var from := camera.project_ray_origin(pos)
	var dir := camera.project_ray_normal(pos)
	var best_t := 1e30
	var best_key := ""
	for key in surface_preview_by_key.keys():
		var node_v = surface_preview_by_key[key]
		if not is_instance_valid(node_v) or not node_v.is_visible_in_tree():
			continue
		var node3: MeshInstance3D = node_v
		var mesh: Mesh = node3.mesh
		if mesh == null:
			continue
		var arrays: Array = mesh.get_mesh_arrays()
		if arrays.size() <= Mesh.ARRAY_VERTEX:
			continue
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = PackedInt32Array()
		if arrays.size() > Mesh.ARRAY_INDEX and arrays[Mesh.ARRAY_INDEX] != null:
			indices = arrays[Mesh.ARRAY_INDEX]
		var inv: Transform3D = node3.global_transform.affine_inverse()
		var lo: Vector3 = inv * from
		var ld: Vector3 = inv.basis * dir
		var tri_count := int(indices.size() / 3) if indices.size() >= 3 \
			else int(verts.size() / 3)
		for ti in tri_count:
			var ia: int
			var ib: int
			var ic: int
			if indices.size() >= 3:
				ia = int(indices[ti * 3])
				ib = int(indices[ti * 3 + 1])
				ic = int(indices[ti * 3 + 2])
			else:
				ia = ti * 3
				ib = ti * 3 + 1
				ic = ti * 3 + 2
			if ia < 0 or ib < 0 or ic < 0 \
					or ia >= verts.size() or ib >= verts.size() or ic >= verts.size():
				continue
			var t := _ray_triangle(lo, ld, verts[ia], verts[ib], verts[ic])
			if t >= 0.0 and t < best_t:
				best_t = t
				best_key = str(key)
	return best_key


func _on_cut_window_click(pos: Vector2) -> void:
	if selected_cut_key == "":
		var pick := _pick_piece(pos)
		if not pick.is_empty():
			var pi := int(pick["index"])
			# 先点击块选中它; 再次点击已选中的块，就直接选取穿过该块的切割面。
			if selected_pieces.has(pi):
				var key_here := _pick_cut_surface_at(pos)
				if key_here != "":
					_set_cut_surface(key_here)
					return
			_toggle_piece_selection(pi)
			return
		var key := _pick_cut_surface_at(pos)
		if key != "":
			_set_cut_surface(key)
	else:
		var key2 := _pick_cut_surface_at(pos)
		if key2 != "":
			if key2 == selected_cut_key:
				_set_cut_surface("")
			else:
				_set_cut_surface(key2)
			return
		var pick2 := _pick_piece(pos)
		if not pick2.is_empty():
			_toggle_piece_selection(int(pick2["index"]))


func _basis_from_up(dir: Vector3) -> Basis:
	var d := dir.normalized()
	if d.dot(Vector3.UP) < -0.9999:
		return Basis(Vector3.RIGHT, PI)
	return Basis(Quaternion(Vector3.UP, d))


func _build_cut_candidate_groups() -> void:
	var by_gid: Dictionary = {}
	for gi in engine.grips.size():
		var g: Dictionary = engine.grips[gi]
		var gid := int(g.get("axes_group", -1))
		if not by_gid.has(gid):
			by_gid[gid] = {"gid": gid, "candidates": [], "seen": {}}
		var grp: Dictionary = by_gid[gid]
		var surf: Dictionary = g.get("surface", {})
		var axis_i := int(g.get("axis_index", gi))
		var layer_i := int(g.get("layer", -1))
		if not surf.is_empty():
			var key := str(surf)
			if not grp["seen"].has(key):
				grp["seen"][key] = true
				grp["candidates"].append({
					"surface": surf,
					"axis_index": axis_i,
					"from": layer_i,
					"label": "轴 %d · 层 %d" % [axis_i, layer_i],
				})
		else:
			var ax: Vector3 = (g["axis_local"] as Vector3).normalized()
			var base: Vector3 = g.get("base_vector", Vector3.ZERO)
			for off_v in [float(g["min_offset"]), float(g["max_offset"])]:
				var off := float(off_v)
				if absf(off) >= 1e29:
					continue
				var psurf := {
					"type": "plane",
					"axis": ax,
					"distance": off + ax.dot(base),
				}
				var key2 := str(psurf)
				if not grp["seen"].has(key2):
					grp["seen"][key2] = true
					grp["candidates"].append({
						"surface": psurf,
						"axis_index": axis_i,
						"from": 0,
						"plane_offset": off,
						"label": "轴 %d · 平面 %s" % [axis_i, _format_offset(off)],
					})
	cut_candidate_groups.clear()
	var gids := by_gid.keys()
	gids.sort()
	for gid in gids:
		cut_candidate_groups.append(by_gid[gid])
	for grp in cut_candidate_groups:
		var gid_k := int(grp["gid"])
		var cands: Array = grp["candidates"]
		for ci in cands.size():
			cands[ci]["key"] = "%d:%d" % [gid_k, ci]
	var plane_hints: Array = []
	if cur_idx >= 0 and cur_idx < defs.size():
		plane_hints = defs[cur_idx].get("axis_plane_distances", [])
	for grp in cut_candidate_groups:
		for cand in grp["candidates"]:
			if str((cand.get("surface", {}) as Dictionary).get("type", "")) != "plane":
				continue
			var ai := int(cand.get("axis_index", -1))
			if ai < 0 or ai >= plane_hints.size() or not (plane_hints[ai] is Array):
				continue
			var plist: Array = plane_hints[ai]
			var off := float(cand.get("plane_offset", 0.0))
			for k in plist.size():
				if absf(float(plist[k]) - off) < 1e-5:
					cand["from"] = k + 1
					break


func _format_offset(v: float) -> String:
	return str(snappedf(v, 0.001))


func _rebuild_cut_candidates() -> void:
	for c in cut_panel.get_children():
		cut_panel.remove_child(c)
		c.queue_free()
	_build_cut_candidate_groups()
	cut_candidate_by_key.clear()
	cut_candidate_buttons.clear()
	for grp in cut_candidate_groups:
		for cand in grp["candidates"]:
			cut_candidate_by_key[str(cand["key"])] = cand
	var title := Label.new()
	title.text = "切割面候选(按 <Axes> 分组)"
	title.add_theme_font_size_override("font_size", 15)
	cut_panel.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 100)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cut_panel.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	for grp in cut_candidate_groups:
		var gid := int(grp["gid"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		list.add_child(row)
		var glabel := Label.new()
		glabel.text = "组 %d" % gid
		glabel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		glabel.add_theme_font_size_override("font_size", 14)
		row.add_child(glabel)
		var show_btn := CheckButton.new()
		show_btn.text = "显示切割面"
		show_btn.button_pressed = bool(surface_preview_visible.get(gid, false))
		show_btn.focus_mode = Control.FOCUS_NONE
		show_btn.add_theme_font_size_override("font_size", 13)
		show_btn.toggled.connect(func(enabled: bool): _set_surface_preview(gid, enabled))
		row.add_child(show_btn)
		for cand in grp["candidates"]:
			var ckey := str(cand["key"])
			if edit_mode_active and int(cand.get("from", -1)) < 1:
				continue
			var b := Button.new()
			b.text = str(cand["label"])
			b.focus_mode = Control.FOCUS_NONE
			b.toggle_mode = true
			b.button_pressed = ckey == selected_cut_key
			b.modulate = Color(1.0, 0.82, 0.3) if ckey == selected_cut_key else Color.WHITE
			b.custom_minimum_size = Vector2(0, 30)
			b.add_theme_font_size_override("font_size", 13)
			b.pressed.connect(_on_cut_candidate_pressed.bind(ckey))
			list.add_child(b)
			cut_candidate_buttons[ckey] = b
	_refresh_cut_surface_highlight()


func _clear_surface_previews() -> void:
	for gid in surface_preview_nodes.keys():
		for n in surface_preview_nodes[gid]:
			if is_instance_valid(n):
				n.queue_free()
	surface_preview_nodes.clear()
	surface_preview_visible.clear()
	surface_preview_by_key.clear()


func _set_surface_preview(gid: int, enabled: bool) -> void:
	if enabled and not surface_preview_nodes.has(gid):
		var grp: Dictionary = {}
		for g in cut_candidate_groups:
			if int(g["gid"]) == gid:
				grp = g
				break
		if grp.is_empty():
			return
		if cut_preview_mat == null:
			cut_preview_mat = StandardMaterial3D.new()
			cut_preview_mat.albedo_color = Color(0.2, 0.8, 1.0, 0.24)
			cut_preview_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			cut_preview_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			cut_preview_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			cut_preview_selected_mat = StandardMaterial3D.new()
			cut_preview_selected_mat.albedo_color = Color(1.0, 0.7, 0.12, 0.5)
			cut_preview_selected_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			cut_preview_selected_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			cut_preview_selected_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mat := cut_preview_mat
		var nodes: Array = []
		for cand in grp["candidates"]:
			var surf: Dictionary = cand["surface"]
			var typ := str(surf.get("type", "plane"))
			var mi := MeshInstance3D.new()
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if typ == "sphere":
				var sp := SphereMesh.new()
				sp.radius = float(surf.get("radius", 0.5))
				sp.height = sp.radius * 2.0
				sp.radial_segments = 32
				sp.rings = 16
				mi.mesh = sp
				mi.position = surf.get("center", Vector3.ZERO)
			elif typ == "curved_cone":
				var h := model_extent * 2.6
				var slope := float(surf.get("slope", 1.0))
				var cone := CylinderMesh.new()
				cone.top_radius = 0.0
				cone.bottom_radius = slope * h
				cone.height = h
				cone.radial_segments = 32
				cone.rings = 1
				mi.mesh = cone
				var ax := (surf.get("axis", Vector3.UP) as Vector3).normalized()
				mi.basis = _basis_from_up(-ax)
				mi.position = (surf.get("apex_point", Vector3.ZERO) as Vector3) + ax * (h * 0.5)
			elif typ == "plane":
				var pm := PlaneMesh.new()
				pm.size = Vector2(model_extent * 3.6, model_extent * 3.6)
				mi.mesh = pm
				var ax2 := (surf.get("axis", Vector3.UP) as Vector3).normalized()
				mi.basis = _basis_from_up(ax2)
				mi.position = ax2 * float(surf.get("distance", 0.0))
			else:
				mi.queue_free()
				continue
			mi.visible = enabled
			puzzle_container.add_child(mi)
			nodes.append(mi)
			surface_preview_by_key[str(cand["key"])] = mi
		surface_preview_nodes[gid] = nodes
	else:
		for n in surface_preview_nodes.get(gid, []):
			if is_instance_valid(n):
				n.visible = enabled
	surface_preview_visible[gid] = enabled
	if not enabled:
		if selected_cut_key.begins_with(str(gid) + ":"):
			_set_cut_surface("", false)
	_refresh_cut_surface_highlight()


func _set_cut_surface(key: String, record_history: bool = true) -> void:
	if key != "" and not cut_candidate_by_key.has(key):
		return
	var old_key := selected_cut_key
	if old_key == key:
		_refresh_cut_surface_highlight()
		return
	if record_history:
		selection_history.append({"cut_was": old_key, "cut_now": key})
	selected_cut_key = key
	_refresh_cut_surface_highlight()


func _on_cut_candidate_pressed(key: String) -> void:
	if edit_mode_active and interaction_mode == "cut":
		_set_cut_surface(key)
		await _edit_apply_cut_candidate(key)
		return
	if selected_cut_key == key:
		_set_cut_surface("")
	else:
		_set_cut_surface(key)


func _refresh_cut_surface_highlight() -> void:
	for key in cut_candidate_buttons.keys():
		var b = cut_candidate_buttons[key]
		if is_instance_valid(b):
			b.button_pressed = str(key) == selected_cut_key
			b.modulate = Color(1.0, 0.82, 0.3) if str(key) == selected_cut_key else Color.WHITE
	for key in surface_preview_by_key.keys():
		var n = surface_preview_by_key[key]
		if is_instance_valid(n):
			n.material_override = cut_preview_selected_mat \
				if str(key) == selected_cut_key else cut_preview_mat


func _surface_to_local(surf: Dictionary, p: Dictionary) -> Dictionary:
	var rot: PackedFloat64Array = p["rot"]
	var pos: Vector3 = p.get("pos", Vector3.ZERO)
	var tr := func(v: Vector3) -> Vector3:
		return Vector3(
			rot[0] * v.x + rot[3] * v.y + rot[6] * v.z,
			rot[1] * v.x + rot[4] * v.y + rot[7] * v.z,
			rot[2] * v.x + rot[5] * v.y + rot[8] * v.z)
	var typ := str(surf.get("type", "plane"))
	if typ == "plane":
		var n: Vector3 = surf.get("axis", Vector3.UP)
		return {"type": "plane", "axis": tr.call(n),
			"distance": float(surf.get("distance", 0.0)) - n.dot(pos)}
	if typ == "sphere":
		var c: Vector3 = surf.get("center", Vector3.ZERO)
		return {"type": "sphere", "center": tr.call(c - pos),
			"radius": float(surf.get("radius", 0.5))}
	if typ == "curved_cone":
		var out_s: Dictionary = surf.duplicate(true)
		out_s["axis"] = tr.call(surf.get("axis", Vector3.UP) as Vector3)
		if surf.has("apex_point"):
			out_s["apex_point"] = tr.call((surf["apex_point"] as Vector3) - pos)
		return out_s
	return {}


func _choose_cut_surface(surf: Dictionary) -> void:
	if anim.size() > 0 or voxel_busy or engine == null:
		return
	if edit_mode_active:
		if selected_cut_key.is_empty() or not cut_candidate_by_key.has(selected_cut_key):
			_show_message("请选择一个切割面。")
			return
		await _edit_apply_cut_candidate(selected_cut_key)
		return
	if selected_pieces.is_empty():
		_show_message("请先点击要切割的块，再选择切割面。")
		return
	voxel_busy = true
	gen_status = "正在切割选中的块…"
	_update_hud()
	await _cut_selected_pieces(surf)
	voxel_busy = false
	gen_status = ""
	_update_hud()


func _cut_selected_pieces(surf: Dictionary) -> void:
	var parts: Array = []
	var dcur: Dictionary = defs[cur_idx] if cur_idx >= 0 and cur_idx < defs.size() else {}
	var fig: Dictionary = dcur.get("figure", {})
	parts = fig.get("parts", []) if fig is Dictionary else []
	if parts.is_empty():
		parts = dcur.get("parts", [])
	var min_v := Vector3(INF, INF, INF)
	var max_v := Vector3(-INF, -INF, -INF)
	for part in parts:
		for v in part["vertices"]:
			min_v = Vector3(minf(min_v.x, v.x), minf(min_v.y, v.y), minf(min_v.z, v.z))
			max_v = Vector3(maxf(max_v.x, v.x), maxf(max_v.y, v.y), maxf(max_v.z, v.z))
	if min_v.x == INF:
		min_v = Vector3.ONE * -model_extent
		max_v = Vector3.ONE * model_extent
	var outer_colors: Dictionary = CSGCutter._outer_color_map(parts, min_v, max_v)
	var host := Node3D.new()
	host.visible = false
	add_child(host)
	var old_pieces: Array = engine.pieces
	var selected := selected_pieces.duplicate()
	var new_pieces: Array = []
	var changed_count := 0
	# 解绑: 如果所选块属于捆绑组，选择的面把组员分到两侧，就沿这个面拆开捆绑关系。
	var group_members: Dictionary = {}
	var next_bandage_id := 1
	for p in old_pieces:
		next_bandage_id = maxi(next_bandage_id, int(p.get("bandage_id", 0)) + 1)
	for i in selected.keys():
		var bid0 := int(old_pieces[int(i)].get("bandage_id", -1))
		if bid0 >= 0:
			if not group_members.has(bid0):
				group_members[bid0] = []
			group_members[bid0].append(int(i))
	for bid in group_members.keys():
		var members: Array = group_members[bid]
		if members.size() < 2:
			continue
		var pos_members: Array = []
		var neg_members: Array = []
		for i in members:
			var p0: Dictionary = old_pieces[int(i)]
			var c0: Vector3 = p0["centroid_local"]
			var m0: PackedFloat64Array = p0["rot"]
			var wc0 := Vector3(
				m0[0] * c0.x + m0[1] * c0.y + m0[2] * c0.z,
				m0[3] * c0.x + m0[4] * c0.y + m0[5] * c0.z,
				m0[6] * c0.x + m0[7] * c0.y + m0[8] * c0.z) \
				+ (p0.get("pos", Vector3.ZERO) as Vector3)
			if PuzzleEngine.surface_value(surf, wc0) >= 0.0:
				pos_members.append(int(i))
			else:
				neg_members.append(int(i))
		if pos_members.is_empty() or neg_members.is_empty():
			continue
		for side_members in [pos_members, neg_members]:
			var sid := -1
			if side_members.size() >= 2:
				sid = next_bandage_id
				next_bandage_id += 1
			for mi in side_members:
				old_pieces[int(mi)]["bandage_id"] = sid
		changed_count += 1
	for i in old_pieces.size():
		var p: Dictionary = old_pieces[i]
		if not selected.has(i):
			new_pieces.append(p)
			continue
		var local_s := _surface_to_local(surf, p)
		if local_s.is_empty():
			new_pieces.append(p)
			continue
		var typ := str(local_s.get("type", "plane"))
		if typ == "plane":
			var n_l: Vector3 = local_s["axis"]
			if n_l.length() < 1e-9:
				new_pieces.append(p)
				continue
			var res: Array = ConvexUtils.split_polyhedron(
				p["base_vertices"], p["base_faces"], n_l, float(local_s["distance"]))
			var made: Array = []
			for poly in res:
				if (poly["faces"] as Array).is_empty():
					continue
				var np: Dictionary = p.duplicate(true)
				np["base_vertices"] = poly["vertices"]
				np["base_faces"] = poly["faces"]
				np["centroid_local"] = ConvexUtils.centroid(poly["vertices"])
				np["signs"] = PackedInt32Array()
				np["sign_hash"] = -1
				np["sign_one_cache"] = {}
				np["bandage_id"] = -1
				np["cut_edges"] = PackedVector3Array()
				np["force_edges"] = true
				made.append(np)
			if made.size() <= 1:
				new_pieces.append(p)
			else:
				new_pieces.append_array(made)
				changed_count += 1
		elif typ == "sphere" or typ == "curved_cone":
			var tmp: Dictionary = {"vertices": p["base_vertices"], "faces": p["base_faces"]}
			var H := model_extent * 6.0
			var raw_pos: Dictionary = await CSGCutter._split_piece_by_surface(
				tmp, local_s, 1.0, true, host, H, 48)
			var raw_neg: Dictionary = await CSGCutter._split_piece_by_surface(
				tmp, local_s, 1.0, false, host, H, 48)
			if raw_pos.is_empty() or raw_neg.is_empty():
				new_pieces.append(p)
				continue
			for raw in [raw_pos, raw_neg]:
				var rm := CSGCutter._mesh_from_triangles(raw)
				var colored: Dictionary = CSGCutter._mesh_to_piece(
					rm, 0, engine.grips.size(), min_v, max_v, 0.0, model_extent, outer_colors)
				if colored.is_empty():
					continue
				var np2: Dictionary = p.duplicate(true)
				np2["base_vertices"] = colored["vertices"]
				np2["base_faces"] = colored["faces"]
				np2["centroid_local"] = ConvexUtils.centroid(colored["vertices"])
				np2["signs"] = PackedInt32Array()
				np2["sign_hash"] = -1
				np2["sign_one_cache"] = {}
				np2["bandage_id"] = -1
				np2["cut_edges"] = colored.get("cut_edges", PackedVector3Array())
				np2["force_edges"] = false
				new_pieces.append(np2)
			changed_count += 1
		else:
			new_pieces.append(p)
	host.queue_free()
	if changed_count == 0:
		return
	engine.pieces = new_pieces
	undo_stack.clear()
	redo_stack.clear()
	_exit_interaction_mode()
	_rebuild_piece_visuals()
	update_transforms()
	update_selection()
	_save_history_to_cache()
	_show_message("已切割 %d 个选中的块。" % changed_count)


func _rebuild_piece_visuals() -> void:
	for n in piece_nodes:
		if is_instance_valid(n):
			n.queue_free()
	piece_nodes.clear()
	piece_highlight_nodes.clear()
	bandage_outline_nodes.clear()
	var explicit: bool = engine.explicit_mode
	for pi in engine.pieces.size():
		var p: Dictionary = engine.pieces[pi]
		if explicit:
			var mesh: ArrayMesh = ConvexUtils.build_mesh(
				p["base_vertices"], p["base_faces"], internal_color, false)
			var node := Node3D.new()
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = piece_material
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(mi)
			var line_mesh: ArrayMesh = null
			if bool(p.get("force_edges", false)):
				line_mesh = ConvexUtils.build_edge_mesh(p["base_vertices"], p["base_faces"])
			else:
				var edges: PackedVector3Array = p.get("cut_edges",
					p.get("voxel_edges", PackedVector3Array()))
				if edges.size() >= 2:
					line_mesh = ConvexUtils.build_thick_edge_from_segments(edges)
			if line_mesh != null:
				var emi := MeshInstance3D.new()
				emi.mesh = line_mesh
				emi.material_override = line_material
				emi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(emi)
			puzzle_container.add_child(node)
			piece_nodes.append(node)
			_add_piece_highlight(node, mesh)
		else:
			var mesh2: ArrayMesh = ConvexUtils.build_mesh(
				p["base_vertices"], p["base_faces"], internal_color)
			var node2 := Node3D.new()
			var mi2 := MeshInstance3D.new()
			mi2.mesh = mesh2
			mi2.material_override = piece_material
			node2.add_child(mi2)
			var edge_mesh: ArrayMesh = _build_piece_edge_mesh_auto(p)
			var emi2 := MeshInstance3D.new()
			emi2.mesh = edge_mesh
			emi2.material_override = line_material
			emi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node2.add_child(emi2)
			puzzle_container.add_child(node2)
			piece_nodes.append(node2)
			_add_piece_highlight(node2, mesh2)
	_refresh_bandage_outlines()
	update_transforms()
	_refresh_tracking_labels()


func _toggle_toolbar() -> void:
	toolbar_visible = not toolbar_visible
	if toolbar_menu != null:
		toolbar_menu.visible = toolbar_visible
	if not toolbar_visible and puzzle_list_panel != null and puzzle_list_panel.visible:
		_toggle_puzzle_panel()


func _on_debug_toggle(enabled: bool) -> void:
	show_debug_info = enabled
	if hud_label != null:
		hud_label.visible = enabled


func _on_axes_toggle(enabled: bool) -> void:
	show_axes = enabled
	for n in axis_nodes:
		if is_instance_valid(n):
			n.visible = enabled


func _clear_tracking_labels() -> void:
	for label in tracking_labels:
		if label != null and is_instance_valid(label):
			label.queue_free()
	tracking_labels.clear()


func _on_tracking_toggled(enabled: bool) -> void:
	tracking_enabled = enabled
	_refresh_tracking_labels()


func _tracking_find(parent: Array, x: int) -> int:
	while int(parent[x]) != x:
		parent[x] = parent[int(parent[x])]
		x = int(parent[x])
	return x


func _tracking_face_patches(p: Dictionary) -> Array:
	# 曲面上一个可见色块往往被 CSG 拆成很多共面/相邻的小三角面。
	# 这里按“共享边且颜色相同”做连通分量，并合并同一平面上的同色碎片，
	# 这样一个色块只生成一个标签。
	var verts: PackedVector3Array = p.get("base_vertices", PackedVector3Array())
	var faces: Array = p.get("base_faces", [])
	var candidates: Array = []
	for fi in faces.size():
		if faces[fi].get("color", null) is Color:
			candidates.append(fi)
	var n := candidates.size()
	if n == 0:
		return []
	var parent: Array = []
	for i in n:
		parent.append(i)
	var edge_owner: Dictionary = {}
	for li in n:
		var face: Dictionary = faces[candidates[li]]
		var idx: PackedInt32Array = face["indices"]
		if idx.size() < 3:
			continue
		for k in idx.size():
			var ia := int(idx[k])
			var ib := int(idx[(k + 1) % idx.size()])
			if ia < 0 or ib < 0 or ia >= verts.size() or ib >= verts.size():
				continue
			var key := CSGCutter._edge_quant_key(verts[ia], verts[ib])
			if not edge_owner.has(key):
				edge_owner[key] = li
				continue
			var other := int(edge_owner[key])
			var ca = face.get("color", null)
			var cb = faces[candidates[other]].get("color", null)
			if not (ca is Color) or not (cb is Color) or not (ca as Color).is_equal_approx(cb):
				continue
			var ra := _tracking_find(parent, li)
			var rb := _tracking_find(parent, other)
			if ra != rb:
				parent[ra] = rb
	var components: Dictionary = {}
	for li in n:
		var root := _tracking_find(parent, li)
		if not components.has(root):
			components[root] = []
		components[root].append(li)
	var pieces: Array = []
	for root in components.keys():
		var area := 0.0
		var weighted := Vector3.ZERO
		var normal_sum := Vector3.ZERO
		for li in components[root]:
			var idx: PackedInt32Array = faces[candidates[int(li)]]["indices"]
			if idx.size() < 3:
				continue
			var a: Vector3 = verts[idx[0]]
			for j in range(1, idx.size() - 1):
				var b: Vector3 = verts[idx[j]]
				var c: Vector3 = verts[idx[j + 1]]
				var cr := (b - a).cross(c - a)
				var tri_area := cr.length() * 0.5
				if tri_area < 1e-15:
					continue
				area += tri_area
				normal_sum += cr
				weighted += ((a + b + c) / 3.0) * tri_area
		if area < 1e-12:
			continue
		pieces.append({
			"center": weighted / area,
			"normal": normal_sum.normalized(),
			"normal_sum": normal_sum,
			"area": area,
			"color": faces[candidates[int(components[root][0])]].get("color", null),
		})
	var total_area := 0.0
	for piece in pieces:
		total_area += float(piece["area"])
	var area_floor := maxf(1e-11, total_area * 1e-5)
	var kept_pieces: Array = []
	for piece in pieces:
		if float(piece["area"]) >= area_floor:
			kept_pieces.append(piece)
	pieces = kept_pieces
	# 相邻三角面共享边，但 T 形接缝/浮点误差可能使同一贴纸的碎片没有公共边。
	# 同色, 共面的碎片仍是同一个可见色块，合并后再出一个数字。
	var count := pieces.size()
	if count <= 1:
		return pieces
	var p2: Array = []
	for i in count:
		p2.append(i)
	var tolerance := maxf(1e-5, model_extent * 1e-4)
	for i in count:
		var ni: Vector3 = (pieces[i]["normal_sum"] as Vector3).normalized()
		for j in range(i + 1, count):
			var ci = pieces[i].get("color", null)
			var cj = pieces[j].get("color", null)
			if not (ci is Color) or not (cj is Color) or not (ci as Color).is_equal_approx(cj):
				continue
			var nj: Vector3 = (pieces[j]["normal_sum"] as Vector3).normalized()
			if absf(ni.dot(nj)) < 0.999:
				continue
			var delta: Vector3 = (pieces[j]["center"] as Vector3) - (pieces[i]["center"] as Vector3)
			if absf(ni.dot(delta)) > tolerance:
				continue
			var ri := _tracking_find(p2, i)
			var rj := _tracking_find(p2, j)
			if ri != rj:
				p2[ri] = rj
	var merged: Dictionary = {}
	for i in count:
		var root := _tracking_find(p2, i)
		if not merged.has(root):
			merged[root] = {"area": 0.0, "weighted": Vector3.ZERO, "normal_sum": Vector3.ZERO}
		var slot: Dictionary = merged[root]
		var a_i := float(pieces[i]["area"])
		slot["area"] = float(slot["area"]) + a_i
		slot["weighted"] = (slot["weighted"] as Vector3) + (pieces[i]["center"] as Vector3) * a_i
		slot["normal_sum"] = (slot["normal_sum"] as Vector3) + (pieces[i]["normal_sum"] as Vector3)
	var patches: Array = []
	for root in merged.keys():
		var slot: Dictionary = merged[root]
		var total := float(slot["area"])
		if total < 1e-12:
			continue
		patches.append({
			"center": (slot["weighted"] as Vector3) / total,
			"normal": (slot["normal_sum"] as Vector3).normalized(),
			"area": total,
		})
	return patches


func _imported_tracking_font_files() -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(TRACKING_FONT_DIR):
		return out
	var da := DirAccess.open(TRACKING_FONT_DIR)
	if da == null:
		return out
	for file_name in da.get_files():
		var low := str(file_name).to_lower()
		if low.ends_with(".ttf") or low.ends_with(".otf") or low.ends_with(".woff") or low.ends_with(".woff2"):
			out.append(str(file_name))
	out.sort()
	return out


func _tracking_font_choices() -> Array:
	var out: Array = []
	var installed := OS.get_system_fonts()
	var builtin_names := {}
	for item in TRACKING_BUILTIN_FONTS:
		builtin_names[str(item["name"])] = true
		out.append({"id": "builtin:" + str(item["name"]), "name": str(item["name"]),
			"kind": "builtin", "path": str(item["path"])})
	for font_name in TRACKING_SYSTEM_FONT_CHOICES:
		if font_name in installed and not builtin_names.has(font_name):
			out.append({"id": "system:" + font_name, "name": font_name, "kind": "system",
				"path": OS.get_system_font_path(font_name)})
	for file_name in _imported_tracking_font_files():
		out.append({"id": "file:" + file_name, "name": file_name.get_basename(),
			"kind": "file", "path": TRACKING_FONT_DIR + "/" + file_name})
	return out


func _get_tracking_font() -> Font:
	if tracking_font != null:
		return tracking_font
	var choices := _tracking_font_choices()
	var chosen: Dictionary = {}
	for c in choices:
		if str(c.get("id", "")) == tracking_font_choice:
			chosen = c
			break
	if chosen.is_empty() and not choices.is_empty():
		chosen = choices[0]
		tracking_font_choice = str(chosen["id"])
	if chosen.is_empty():
		var fallback := SystemFont.new()
		fallback.font_names = PackedStringArray(["Segoe Print", "Ink Free", "Comic Sans MS", "Arial"])
		tracking_font = fallback
		return tracking_font
	if str(chosen.get("kind", "")) == "builtin":
		var embedded = load(str(chosen["path"]))
		if embedded is Font:
			tracking_font = embedded
			return tracking_font
	if str(chosen.get("kind", "")) == "file":
		var ff := FontFile.new()
		if ff.load_dynamic_font(ProjectSettings.globalize_path(str(chosen["path"]))) == OK:
			tracking_font = ff
			return tracking_font
	var sf := SystemFont.new()
	var names: Array = [str(chosen["name"])]
	for n in TRACKING_SYSTEM_FONT_CHOICES:
		if n != str(chosen["name"]):
			names.append(n)
	sf.font_names = PackedStringArray(names)
	sf.font_weight = 500
	tracking_font = sf
	return tracking_font


func _refresh_settings_font_ui() -> void:
	if settings_font_option == null:
		return
	var choices := _tracking_font_choices()
	settings_font_option.clear()
	var selected := -1
	for i in choices.size():
		var c: Dictionary = choices[i]
		var prefix := "内置: " if str(c.get("kind", "")) == "builtin" else (
			"系统: " if str(c.get("kind", "")) == "system" else "导入: ")
		settings_font_option.add_item(prefix + str(c.get("name", "")))
		if str(c.get("id", "")) == tracking_font_choice:
			selected = i
	if selected < 0 and not choices.is_empty():
		tracking_font_choice = str(choices[0].get("id", ""))
		tracking_font = null
		selected = 0
	if selected >= 0:
		settings_font_option.select(selected)
	if settings_font_preview_label != null:
		settings_font_preview_label.add_theme_font_override("font", _get_tracking_font())
	if settings_font_size_slider != null:
		settings_font_size_slider.set_value_no_signal(ui_font_scale)
	if settings_font_size_label != null:
		settings_font_size_label.text = "%d%%" % roundi(ui_font_scale * 100.0)


func _on_settings_font_selected(index: int) -> void:
	var choices := _tracking_font_choices()
	if index < 0 or index >= choices.size():
		return
	tracking_font_choice = str(choices[index].get("id", tracking_font_choice))
	tracking_font = null
	_save_desktop_settings()
	_refresh_settings_ui()
	_refresh_tracking_labels()
	_propagate_tracking_font_to_windows()


func _apply_tracking_font_choice_from_desktop(choice: String) -> void:
	tracking_font_choice = choice
	tracking_font = null
	_refresh_tracking_labels()


func _ui_control_has_text(c: Control) -> bool:
	return c is Label or c is Button or c is LineEdit or c is TextEdit or c is RichTextLabel


func _collect_ui_font_controls(node: Node, out: Array) -> void:
	if node is Control and _ui_control_has_text(node):
		out.append(node)
	for child in node.get_children():
		_collect_ui_font_controls(child, out)


func _apply_ui_font_scale_to_tree(root_node: Node) -> void:
	if root_node == null or not is_instance_valid(root_node):
		return
	var controls: Array = []
	_collect_ui_font_controls(root_node, controls)
	# First restore known base sizes. Newly created controls can then read
	# their font size from an unscaled parent before being scaled themselves.
	for item in controls:
		var ctrl: Control = item
		if ctrl.has_meta("lc_font_base_size"):
			ctrl.add_theme_font_size_override("font_size", int(ctrl.get_meta("lc_font_base_size")))
	for item in controls:
		var ctrl: Control = item
		if not ctrl.has_meta("lc_font_base_size"):
			ctrl.set_meta("lc_font_base_size", ctrl.get_theme_font_size("font_size"))
	for item in controls:
		var ctrl: Control = item
		var base := int(ctrl.get_meta("lc_font_base_size"))
		ctrl.add_theme_font_size_override("font_size", maxi(6, int(round(float(base) * ui_font_scale))))


func _apply_desktop_ui_font_scale() -> void:
	if desktop_root == null or not is_instance_valid(desktop_root):
		return
	_apply_ui_font_scale_to_tree(self)


func _apply_ui_font_scale_from_desktop(scale_value: float) -> void:
	ui_font_scale = clampf(scale_value, 0.8, 1.5)
	_apply_ui_font_scale_to_tree(self)


func _on_ui_font_size_changed(value: float) -> void:
	value = clampf(value, 0.8, 1.5)
	if is_equal_approx(value, ui_font_scale):
		if settings_font_size_label != null:
			settings_font_size_label.text = "%d%%" % roundi(ui_font_scale * 100.0)
		return
	ui_font_scale = value
	if settings_font_size_label != null:
		settings_font_size_label.text = "%d%%" % roundi(ui_font_scale * 100.0)
	_save_desktop_settings()
	_apply_desktop_ui_font_scale()
	_propagate_ui_font_scale_to_windows()


func _propagate_ui_font_scale_to_windows() -> void:
	for w in desktop_windows:
		if not is_instance_valid(w) or not w.has_meta("puzzle_viewport"):
			continue
		var sv = w.get_meta("puzzle_viewport")
		if not (sv is Node):
			continue
		for child in (sv as Node).get_children():
			if child.has_method("_apply_ui_font_scale_from_desktop"):
				child._apply_ui_font_scale_from_desktop(ui_font_scale)

func _propagate_tracking_font_to_windows() -> void:
	for w in desktop_windows:
		if not is_instance_valid(w) or not w.has_meta("puzzle_viewport"):
			continue
		var sv = w.get_meta("puzzle_viewport")
		if not (sv is Node):
			continue
		for child in (sv as Node).get_children():
			if child.has_method("_apply_tracking_font_choice_from_desktop"):
				child._apply_tracking_font_choice_from_desktop(tracking_font_choice)


func _open_font_import_dialog() -> void:
	if font_import_dialog != null:
		font_import_dialog.popup_centered_ratio(0.65)


func _on_font_import_selected(path: String) -> void:
	var ext := path.get_extension().to_lower()
	if not (ext in ["ttf", "otf", "woff", "woff2"]):
		_show_message("仅支持 TTF, OTF, WOFF, WOFF2 字体文件。")
		return
	if not FileAccess.file_exists(path):
		_show_message("找不到字体文件:\n" + path)
		return
	var probe := FontFile.new()
	if probe.load_dynamic_font(path) != OK:
		_show_message("无法读取字体文件:\n" + path)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TRACKING_FONT_DIR))
	var stem := path.get_file().get_basename().validate_filename()
	if stem.is_empty():
		stem = "font"
	var target := TRACKING_FONT_DIR + "/custom_" + stem + "." + ext
	var serial := 2
	while FileAccess.file_exists(target):
		target = TRACKING_FONT_DIR + "/custom_%s_%d.%s" % [stem, serial, ext]
		serial += 1
	var data := FileAccess.get_file_as_bytes(path)
	if data.is_empty():
		_show_message("无法读取字体文件:\n" + path)
		return
	var fw := FileAccess.open(target, FileAccess.WRITE)
	if fw == null:
		_show_message("无法保存字体文件:\n" + target)
		return
	fw.store_buffer(data)
	fw.close()
	tracking_font_choice = "file:" + target.get_file()
	tracking_font = null
	_save_desktop_settings()
	_refresh_settings_ui()
	_refresh_tracking_labels()
	_propagate_tracking_font_to_windows()
	_show_message("字体已导入并设为追踪数字字体: \n" + target.get_file())


func _make_tracking_label(number: int, normal: Vector3, area: float) -> Label3D:
	var label := Label3D.new()
	label.name = "TrackingNumber"
	label.text = str(number)
	label.font = _get_tracking_font()
	label.font_size = 64
	label.modulate = Color(0.06, 0.06, 0.06, 1.0)
	label.outline_modulate = Color(1.0, 1.0, 1.0, 0.95)
	label.outline_size = 12
	label.double_sided = true
	label.no_depth_test = false
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var side := sqrt(maxf(area, 1e-9))
	var target_height := clampf(side * 0.42, model_extent * 0.055, model_extent * 0.20)
	label.pixel_size = maxf(0.00025, target_height / 64.0)
	var z := normal.normalized()
	var up_hint := Vector3.UP
	if absf(z.dot(up_hint)) > 0.95:
		up_hint = Vector3(0, 0, -1)
	var x := up_hint.cross(z).normalized()
	if x.length() < 1e-5:
		x = Vector3.RIGHT
	var y := z.cross(x).normalized()
	label.basis = Basis(x, y, z)
	return label


func _refresh_tracking_labels() -> void:
	_clear_tracking_labels()
	if not tracking_enabled or engine == null:
		return
	var offset := maxf(0.0015, model_extent * 0.012)
	var number := 0
	for pi in engine.pieces.size():
		if pi >= piece_nodes.size() or not is_instance_valid(piece_nodes[pi]):
			continue
		var p: Dictionary = engine.pieces[pi]
		var patches := _tracking_face_patches(p)
		if patches.is_empty():
			continue
		number += 1
		var verts: PackedVector3Array = p["base_vertices"]
		var center: Vector3 = p.get("centroid_local", ConvexUtils.centroid(verts))
		for patch in patches:
			var normal: Vector3 = patch["normal"]
			if normal.dot((patch["center"] as Vector3) - center) < 0.0:
				normal = -normal
			var label := _make_tracking_label(number, normal, float(patch["area"]))
			label.position = (patch["center"] as Vector3) + normal * offset
			piece_nodes[pi].add_child(label)
			tracking_labels.append(label)


func _on_explosion_changed(value: float) -> void:
	explosion_strength = value
	update_transforms()


func _on_outline_changed(value: float) -> void:
	outline_width = value
	if line_material != null:
		line_material.set_shader_parameter("line_width_px", value)


func _refresh_grip_colors() -> void:
	for i in grip_materials.size():
		if i < grip_nodes.size():
			grip_nodes[i].visible = show_turnable_dots
		if not show_turnable_dots:
			continue
		if i == selected_grip:
			grip_materials[i].albedo_color = Color(1.0, 0.6, 0.1)
		elif engine.is_grip_aligned(i):
			grip_materials[i].albedo_color = Color(0.2, 0.85, 0.85)
		else:
			grip_materials[i].albedo_color = Color(0.3, 0.3, 0.35)


# 缂佹洘婀為崥鎴犳祲閺堣櫣娈戞潪瀛樺瘻濮濓絾鏌熼崥鎴炴鏉烆剨绱濋崷銊ョ潌楠炴洑绗傞惇瀣崳閺夈儲妲搁柅鍡樻闁藉牞绱辨潪纾嬪剹閸氭垹娴夐張鐑樻閻╃寮介妴?
# 閻劏绻栨稉顏嗩儊閸欓攱濡搁垾婊冪潌楠炴洑绗傞惃鍕€?闁棙妞傞柦鍫氣偓婵囧床缁犳鍨氬鏇熸惛閻ㄥ嫭妫嗘潪顒佹煙閸氭垯鈧?
func _view_sign() -> float:
	if selected_grip < 0:
		return 1.0
	var n: Vector3 = engine.grip_world_axis(selected_grip)
	var pos: Vector3 = engine.grip_world_point(selected_grip)
	return 1.0 if n.dot(camera.global_position - pos) > 0.0 else -1.0


func _turn_cw() -> void:
	_start_turn(-_view_sign())


func _turn_ccw() -> void:
	_start_turn(_view_sign())


func _refresh_turn_buttons() -> void:
	var idle: bool = anim.size() == 0 and engine != null
	if reset_button != null:
		reset_button.disabled = not idle
	if undo_button != null:
		var can_undo := not edit_undo_stack.is_empty() if edit_mode_active else not undo_stack.is_empty()
		undo_button.disabled = not idle or not can_undo
	if redo_button != null:
		redo_button.disabled = not idle or redo_stack.is_empty() or edit_mode_active


func _start_turn(direction: float) -> void:
	if selected_grip < 0 or anim.size() > 0 or voxel_busy or direction == 0.0:
		return
	# jumble 閹椒绗呴敍灞藉涧閺堝鍨忛崜鏌ユ桨鐎靛綊缍堥惃鍕叡閸欘垯浜掓潪顒€濮╅敍宀勪缉閸忓秴娼＄悮顐︽晩鐠囶垰鍨忛崜?
	if not engine.is_grip_aligned(selected_grip):
		return
	# 娴犲骸缍嬮崜宥呮儧闂勫嫬鐪扮憴鎺曟祮閸掓媽顕氶弬鐟版倻娑撳﹦娈戞稉瀣╃娑擃亜鎯涢梽鍕湴鐟欐帇鈧?
	var plan: Dictionary = engine.plan_step(selected_grip, direction)
	if absf(plan["delta"]) < 1e-9:
		return
	var mv: Dictionary = engine.compute_move(selected_grip)
	anim = {
		"axis": mv["axis"],
		"pieces": mv["pieces"],
		"grips": mv["grips"],
		"remaining": plan["delta"],
		"grip": selected_grip,
		"target_angle": plan["target_angle"],
		"pivot": mv.get("pivot", Vector3.ZERO),
		"snapshot": engine.snapshot_state(),
		"move": {
			"grip": selected_grip,
			"axis": mv["axis"],
			"pivot": mv.get("pivot", Vector3.ZERO),
			"pieces": (mv["pieces"] as Array).duplicate(),
			"grips": (mv["grips"] as Array).duplicate(),
			"delta": float(plan["delta"]),
		},
	}
	_refresh_turn_buttons()


func _toggle_edit_mode() -> void:
	if voxel_busy or anim.size() > 0:
		return
	if edit_mode_active:
		await _finish_edit_mode()
	else:
		await _enter_edit_mode()


func _edit_find_blocks(text: String) -> Array:
	var result: Array = []
	var re := RegEx.new()
	re.compile("(?s)#Edit#(.*?)#/Edit#")
	for m in re.search_all(text):
		result.append({
			"start": m.get_start(),
			"end": m.get_end(),
			"body_start": m.get_start(1),
			"body_end": m.get_end(1),
		})
	return result


func _edit_remove_empty_blocks(text: String) -> String:
	var spans := _edit_find_blocks(text)
	for i in range(spans.size() - 1, -1, -1):
		var sp: Dictionary = spans[i]
		var body := text.substr(int(sp["body_start"]), int(sp["body_end"]) - int(sp["body_start"]))
		if not body.strip_edges().is_empty():
			continue
		var cut_start := int(sp["start"])
		var line_start := text.rfind("\n", cut_start)
		if line_start >= 0 and text.substr(line_start + 1, cut_start - line_start - 1).strip_edges().is_empty():
			cut_start = line_start
		var cut_end := int(sp["end"])
		if cut_end < text.length() and text[cut_end] == "\n":
			cut_end += 1
		text = text.substr(0, cut_start) + text.substr(cut_end)
	return text


func _edit_insert_empty_block(text: String) -> String:
	var pos := text.rfind("</Figure>")
	if pos < 0:
		return ""
	return text.substr(0, pos) + "\n    #Edit#\n    #/Edit#\n" + text.substr(pos)


func _edit_normalize_blocks(text: String) -> String:
	var spans := _edit_find_blocks(text)
	for i in range(spans.size() - 1, -1, -1):
		var sp: Dictionary = spans[i]
		var body := text.substr(int(sp["body_start"]), int(sp["body_end"]) - int(sp["body_start"]))
		var out_lines: Array = []
		for line in body.split("\n"):
			var trimmed := line.strip_edges()
			if not trimmed.is_empty():
				out_lines.append("        " + trimmed)
		var new_body := "\n" + "\n".join(out_lines) + "\n    "
		text = text.substr(0, int(sp["body_start"])) + new_body + text.substr(int(sp["body_end"]))
	return text


func _edit_copy_path_for_source(src: String) -> String:
	var fname := src.get_file()
	var stem := fname
	if stem.to_lower().ends_with(".xml"):
		stem = stem.substr(0, stem.length() - 4)
	if stem.contains("(编辑"):
		return src
	var path := PuzzleDefinitions.SHARED_DIR + "/" + stem + "(编辑).xml"
	var n := 2
	while FileAccess.file_exists(path) or path == src:
		path = PuzzleDefinitions.SHARED_DIR + "/" + stem + "(编辑%d).xml" % n
		n += 1
	return path


func _edit_num(value: float) -> String:
	return String.num(float(value), 12)


func _edit_axis_direction_text(v: Vector3) -> String:
	return "(%s, %s, %s)" % [
		_edit_num(snappedf(v.x, 0.001)), _edit_num(snappedf(v.y, 0.001)),
		_edit_num(snappedf(v.z, 0.001))]


func _edit_serialize_op(op: Dictionary) -> String:
	var kind := str(op.get("kind", ""))
	if kind == "turn":
		var layers_txt: Array = []
		for lv in op.get("layers", []):
			layers_txt.append(str(int(lv)))
		return "<Turn Axis=\"%d\" Layers=\"%s\" Angle=\"%s\"/>" % [
			int(op.get("axis", 0)), ";".join(layers_txt),
			_edit_num(float(op.get("angle", 0.0)))]
	if kind == "split_plane":
		return "<Split Axis=\"%d\" From=\"%d\"/>" % [
			int(op.get("axis", 0)), int(op.get("from", 1))]
	return ""


func _edit_write_current_block(remove_if_empty: bool = false) -> bool:
	if not edit_mode_active:
		return false
	var spans := _edit_find_blocks(edit_source_text)
	if edit_current_block_index < 0 or edit_current_block_index >= spans.size():
		return false
	var sp: Dictionary = spans[edit_current_block_index]
	var lines: Array = []
	for op in edit_block_ops:
		var line := _edit_serialize_op(op)
		if not line.is_empty():
			lines.append("        " + line)
	if remove_if_empty and lines.is_empty():
		var cut_start := int(sp["start"])
		var line_start := edit_source_text.rfind("\n", cut_start)
		if line_start >= 0 \
				and edit_source_text.substr(line_start + 1, cut_start - line_start - 1).strip_edges().is_empty():
			cut_start = line_start
		var cut_end := int(sp["end"])
		if cut_end < edit_source_text.length() and edit_source_text[cut_end] == "\n":
			cut_end += 1
		edit_source_text = edit_source_text.substr(0, cut_start) + edit_source_text.substr(cut_end)
	else:
		var body := ""
		if not lines.is_empty():
			body = "\n" + "\n".join(lines) + "\n    "
		else:
			body = "\n    "
		var block := "#Edit#" + body + "#/Edit#"
		edit_source_text = edit_source_text.substr(0, int(sp["start"])) \
				+ block + edit_source_text.substr(int(sp["end"]))
	edit_current_block_index = edit_current_block_index
	_edit_save_source_text()
	return true


func _edit_save_source_text() -> bool:
	if edit_copy_source_path.is_empty():
		return false
	var f := FileAccess.open(edit_copy_source_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(edit_source_text)
	f.close()
	return true


func _enter_edit_mode() -> void:
	if edit_mode_active or cur_idx < 0 or cur_idx >= defs.size() or engine == null:
		return
	var source_path := _source_path_for_def(defs[cur_idx])
	if source_path.is_empty():
		_show_message("找不到当前魔方的源文件，无法进入编辑模式。")
		return
	var source_text := FileAccess.get_file_as_string(source_path)
	if source_text.is_empty():
		_show_message("无法读取当前魔方的源文件。")
		return
	# Remove stale empty #Edit#...#/Edit# pairs before creating the new
	# working block.  The fresh working block exists only in memory until
	# the first operation is added (or is removed again on finish).
	source_text = _edit_remove_empty_blocks(source_text)
	source_text = _edit_normalize_blocks(source_text)
	var copy_path := source_path
	if not source_path.get_file().contains("(编辑"):
		copy_path = _edit_copy_path_for_source(source_path)
	var cf := FileAccess.open(copy_path, FileAccess.WRITE)
	if cf == null:
		_show_message("无法在 Downloads 中创建编辑副本。")
		return
	cf.store_string(source_text)
	cf.close()
	var new_text := _edit_insert_empty_block(source_text)
	if new_text.is_empty():
		_show_message("源文件中找不到 </Figure>，无法进入编辑模式。")
		return
	edit_copy_source_path = copy_path
	edit_source_text = new_text
	var spans := _edit_find_blocks(edit_source_text)
	edit_current_block_index = spans.size() - 1
	edit_block_ops.clear()
	edit_undo_stack.clear()
	edit_array_custom_axis = Vector3.ZERO
	_clear_edit_axis_preview()
	if edit_array_axis_edit != null:
		edit_array_axis_edit.text = "<Axis NormVector = \"1; 0; 0\" />"
	edit_mode_active = true
	if edit_mode_button != null:
		edit_mode_button.text = "完成编辑"
	if edit_panel != null:
		edit_panel.visible = true
	if edit_array_panel != null:
		edit_array_panel.visible = false
	edit_selected_op_index = -1
	await _edit_reload_from_source()


func _edit_reload_from_source() -> bool:
	if edit_copy_source_path.is_empty():
		return false
	voxel_busy = true
	_show_refresh_progress("正在生成编辑后的魔方…")
	gen_status = "正在重新读取编辑副本并生成魔方…"
	_update_hud()
	await get_tree().process_frame
	var rec := {
		"path": edit_copy_source_path,
		"base": edit_copy_source_path.get_file(),
		"format": "xml",
		"unzipped": false,
	}
	var ok: bool = await _generate_expanded_source(rec, true)
	_hide_refresh_progress()
	voxel_busy = false
	gen_status = ""
	if not ok:
		_update_hud()
		_show_message("编辑后的源文件生成失败。")
		return false
	var expected := _drop_output_path(edit_copy_source_path)
	defs = PuzzleDefinitions.all()
	_rebuild_puzzle_buttons()
	var pick := -1
	for i in defs.size():
		if str(defs[i].get("source", "")) == expected:
			pick = i
			break
	if pick < 0:
		_update_hud()
		_show_message("编辑后找不到对应的展开文件。")
		return false
	cur_idx = pick
	build_puzzle(defs[pick])
	if edit_mode_active and edit_array_custom_axis.length() > 1e-8:
		_show_edit_array_axis_preview(edit_array_custom_axis)
	_update_hud()
	_refresh_turn_buttons()
	return true


func _finish_edit_mode() -> void:
	if not edit_mode_active:
		return
	_edit_write_current_block(edit_block_ops.is_empty())
	await _edit_reload_from_source()
	edit_mode_active = false
	edit_copy_source_path = ""
	edit_source_text = ""
	edit_current_block_index = -1
	edit_block_ops.clear()
	edit_undo_stack.clear()
	edit_array_custom_axis = Vector3.ZERO
	_clear_edit_axis_preview()
	if edit_array_axis_edit != null:
		edit_array_axis_edit.text = "<Axis NormVector = \"1; 0; 0\" />"
	edit_selected_op_index = -1
	if edit_mode_button != null:
		edit_mode_button.text = "编辑模式"
	if edit_panel != null:
		edit_panel.visible = false
	if edit_array_panel != null:
		edit_array_panel.visible = false
	_exit_interaction_mode()
	_refresh_turn_buttons()


func _edit_append_ops(ops: Array, reload: bool) -> void:
	if not edit_mode_active or ops.is_empty():
		return
	edit_undo_stack.append(edit_block_ops.duplicate(true))
	edit_block_ops.append_array(ops)
	_edit_write_current_block(false)
	if reload:
		await _edit_reload_from_source()


func _edit_record_turn(grip_index: int, target_angle: float) -> void:
	if not edit_mode_active:
		return
	if grip_index < 0 or grip_index >= engine.grips.size():
		return
	var g: Dictionary = engine.grips[grip_index]
	var ai := int(g.get("axis_index", -1))
	var layer := int(g.get("layer", -1))
	if ai < 0 or layer < 0:
		return
	var snap_angle := fposmod(float(target_angle), TAU)
	if snap_angle > TAU - 1e-9:
		snap_angle = 0.0
	edit_undo_stack.append(edit_block_ops.duplicate(true))
	var merged := false
	if not edit_block_ops.is_empty():
		var last: Dictionary = edit_block_ops[edit_block_ops.size() - 1]
		if str(last.get("kind", "")) == "turn" and int(last.get("axis", -1)) == ai:
			var merged_layers: Array = []
			for lv in last.get("layers", []):
				if not merged_layers.has(int(lv)):
					merged_layers.append(int(lv))
			if not merged_layers.has(layer):
				merged_layers.append(layer)
			merged_layers.sort()
			if absf(snap_angle) < 1e-9:
				edit_block_ops.pop_back()
			else:
				last["layers"] = merged_layers
				last["angle"] = snap_angle
			merged = true
	if not merged and absf(snap_angle) >= 1e-9:
		edit_block_ops.append({
			"kind": "turn",
			"axis": ai,
			"layers": [layer],
			"angle": snap_angle,
		})
	_edit_write_current_block(false)
	_refresh_turn_buttons()


func _start_edit_cut_mode() -> void:
	if not edit_mode_active:
		return
	if anim.size() > 0 or voxel_busy or engine == null:
		return
	if interaction_mode == "cut":
		_exit_interaction_mode()
		return
	interaction_mode = "cut"
	selected_pieces.clear()
	selection_history.clear()
	if bandage_panel != null:
		bandage_panel.visible = false
	if unbandage_panel != null:
		unbandage_panel.visible = false
	if cut_panel != null:
		cut_panel.visible = true
	selected_cut_key = ""
	_rebuild_cut_candidates()
	_refresh_piece_highlights()


func _edit_apply_cut_candidate(key: String) -> void:
	if not edit_mode_active or not cut_candidate_by_key.has(key):
		return
	var cand: Dictionary = cut_candidate_by_key[key]
	var ai := int(cand.get("axis_index", -1))
	var from := int(cand.get("from", -1))
	if ai < 0 or from < 1:
		_show_message("这个切割面无法写成 <Split Axis From> 操作。")
		return
	await _edit_append_ops([{
		"kind": "split_plane", "axis": ai, "from": from,
	}], true)
	_exit_interaction_mode()


func _toggle_edit_array_panel() -> void:
	if not edit_mode_active or edit_array_panel == null:
		return
	edit_array_panel.visible = not edit_array_panel.visible
	if edit_array_panel.visible:
		_refresh_edit_array_ui()


func _edit_source_block_groups() -> Array:
	var groups: Array = []
	var spans := _edit_find_blocks(edit_source_text)
	for i in spans.size():
		var sp: Dictionary = spans[i]
		var ops: Array = []
		if i == edit_current_block_index:
			ops = edit_block_ops.duplicate(true)
		else:
			var body := edit_source_text.substr(int(sp["body_start"]),
					int(sp["body_end"]) - int(sp["body_start"]))
			ops = PuzzleXML._figure_ops(body, {})
		groups.append({"index": i, "ops": ops})
	return groups


func _refresh_edit_array_ui() -> void:
	if edit_array_ops_list == null:
		return
	for c in edit_array_ops_list.get_children():
		edit_array_ops_list.remove_child(c)
		c.queue_free()
	edit_op_buttons.clear()
	var groups := _edit_source_block_groups()
	if edit_selected_op_index >= groups.size():
		edit_selected_op_index = -1
	for i in groups.size():
		var group_ops: Array = groups[i]["ops"]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.button_pressed = i == edit_selected_op_index
		b.custom_minimum_size = Vector2(0, 40)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "编辑组 %d(%d 个操作)" % [i + 1, group_ops.size()]
		var tip: Array = []
		for op in group_ops.slice(0, 4):
			tip.append(_edit_operation_label(op))
		if group_ops.size() > 4:
			tip.append("……")
		b.tooltip_text = "\n".join(tip)
		b.pressed.connect(_edit_select_array_op.bind(i))
		edit_array_ops_list.add_child(b)
		edit_op_buttons[i] = b
	if edit_array_axis_option != null:
		var old_sel := edit_array_axis_option.selected
		edit_array_axis_option.clear()
		var dirs: Array = []
		if cur_idx >= 0 and cur_idx < defs.size():
			dirs = defs[cur_idx].get("axis_dirs", [])
		for i in dirs.size():
			var d: Vector3 = (dirs[i] as Vector3).normalized()
			edit_array_axis_option.add_item("自带轴 %d  %s" % [
				i, _edit_axis_direction_text(d)])
		if edit_array_custom_axis.length() > 1e-8:
			edit_array_axis_option.add_item("导入轴  %s" % _edit_axis_direction_text(edit_array_custom_axis))
		if old_sel >= 0 and old_sel < edit_array_axis_option.item_count:
			edit_array_axis_option.select(old_sel)
		elif edit_array_axis_option.item_count > 0:
			edit_array_axis_option.select(0)
	if edit_array_axis_status != null:
		if edit_array_custom_axis.length() > 1e-8:
			edit_array_axis_status.text = "已导入轴方向: " + _edit_axis_direction_text(edit_array_custom_axis)
		else:
			edit_array_axis_status.text = ""


func _edit_operation_label(op: Dictionary) -> String:
	var kind := str(op.get("kind", ""))
	if kind == "turn":
		var layers_txt: Array = []
		for lv in op.get("layers", []):
			layers_txt.append(str(int(lv)))
		return "旋转  轴 %d  层 %s  角 %s" % [
			int(op.get("axis", 0)), ";".join(layers_txt),
			_edit_num(float(op.get("angle", 0.0)))]
	if kind == "split_plane":
		return "切割  轴 %d  From %d" % [
			int(op.get("axis", 0)), int(op.get("from", 1))]
	return str(kind)


func _edit_select_array_op(index: int) -> void:
	edit_selected_op_index = index
	for k in edit_op_buttons.keys():
		if edit_op_buttons[k] != null:
			edit_op_buttons[k].button_pressed = int(k) == index


func _edit_reuse_selected_group() -> void:
	if not edit_mode_active or voxel_busy:
		return
	var groups := _edit_source_block_groups()
	if edit_selected_op_index < 0 or edit_selected_op_index >= groups.size():
		if edit_array_axis_status != null:
			edit_array_axis_status.text = "请先选择一个 #Edit# 编辑组。"
		return
	var source_ops: Array = groups[edit_selected_op_index]["ops"]
	if source_ops.is_empty():
		if edit_array_axis_status != null:
			edit_array_axis_status.text = "所选编辑组没有可复用的操作。"
		return
	var copied_ops: Array = source_ops.duplicate(true)
	# If the current working block already contains operations, finish it and
	# append a fresh empty block so the reused operations form a new group.
	if not edit_block_ops.is_empty():
		_edit_write_current_block(false)
		var with_new_block := _edit_insert_empty_block(edit_source_text)
		if with_new_block.is_empty():
			if edit_array_axis_status != null:
				edit_array_axis_status.text = "无法创建新的编辑组。"
			return
		edit_source_text = with_new_block
		var spans := _edit_find_blocks(edit_source_text)
		edit_current_block_index = spans.size() - 1
		edit_block_ops.clear()
	edit_block_ops.append_array(copied_ops)
	_edit_write_current_block(false)
	await _edit_reload_from_source()
	edit_selected_op_index = _edit_source_block_groups().size() - 1
	if edit_array_panel != null and edit_array_panel.visible:
		_refresh_edit_array_ui()
	if edit_array_axis_status != null:
		edit_array_axis_status.text = "已复用 %d 个操作。" % copied_ops.size()


func _clear_edit_axis_preview() -> void:
	if edit_axis_preview != null and is_instance_valid(edit_axis_preview):
		edit_axis_preview.queue_free()
	edit_axis_preview = null


func _show_edit_array_axis_preview(axis: Vector3) -> void:
	_clear_edit_axis_preview()
	if puzzle_container == null or axis.length() < 1e-8:
		return
	var d := axis.normalized()
	var half_len := model_extent * 1.9
	var base := Vector3.ZERO
	var node := Node3D.new()
	node.name = "ImportedArrayAxisPreview"
	puzzle_container.add_child(node)
	var axis_mat := StandardMaterial3D.new()
	axis_mat.albedo_color = Color(1.0, 0.3, 0.72)
	axis_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	axis_mat.no_depth_test = true
	var neg_mat := StandardMaterial3D.new()
	neg_mat.albedo_color = Color(0.25, 0.62, 1.0)
	neg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	neg_mat.no_depth_test = true
	var pos_arrays: Array = []
	pos_arrays.resize(Mesh.ARRAY_MAX)
	pos_arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		base, base + d * half_len])
	var pos_mesh := ArrayMesh.new()
	pos_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, pos_arrays)
	var pos_mi := MeshInstance3D.new()
	pos_mi.mesh = pos_mesh
	pos_mi.material_override = axis_mat
	pos_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(pos_mi)
	var neg_arrays: Array = []
	neg_arrays.resize(Mesh.ARRAY_MAX)
	neg_arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		base - d * half_len, base])
	var neg_mesh := ArrayMesh.new()
	neg_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, neg_arrays)
	var neg_mi := MeshInstance3D.new()
	neg_mi.mesh = neg_mesh
	neg_mi.material_override = neg_mat
	neg_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(neg_mi)
	var arrow := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.06
	cone.height = 0.18
	cone.radial_segments = 12
	cone.rings = 1
	arrow.mesh = cone
	arrow.material_override = axis_mat
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if d.dot(Vector3.UP) < -0.9999:
		arrow.basis = Basis(Vector3.RIGHT, PI)
	else:
		arrow.basis = Basis(Quaternion(Vector3.UP, d))
	arrow.position = base + d * (half_len - 0.09)
	node.add_child(arrow)
	edit_axis_preview = node


func _edit_import_array_axis() -> void:
	if edit_array_axis_edit == null or edit_array_axis_status == null:
		return
	var text := edit_array_axis_edit.text
	var attrs_list := PuzzleXML._all_tag_attrs(text, "Axis")
	if attrs_list.is_empty():
		edit_array_axis_status.text = "无法识别导入轴，请使用: <Axis NormVector = \"1; 0; 0\" />"
		return
	var ad: Dictionary = attrs_list[0]
	var pv: Dictionary = PuzzleXML._parse_vec3(str(ad.get("NormVector", "")), {})
	var v: Vector3 = pv.get("value", Vector3.ZERO)
	if not bool(pv.get("ok", false)) or v.length() < 1e-8:
		edit_array_axis_status.text = "无法识别导入轴，请使用: <Axis NormVector = \"1; 0; 0\" />"
		return
	edit_array_custom_axis = v.normalized()
	_show_edit_array_axis_preview(edit_array_custom_axis)
	_refresh_edit_array_ui()
	var dirs: Array = defs[cur_idx].get("axis_dirs", []) if cur_idx >= 0 and cur_idx < defs.size() else []
	if edit_array_axis_option != null and edit_array_axis_option.item_count > dirs.size():
		edit_array_axis_option.select(dirs.size())
	edit_array_axis_status.text = "已导入轴方向: " + _edit_axis_direction_text(edit_array_custom_axis)


func _edit_select_array_axis() -> Vector3:
	if edit_array_axis_option == null or cur_idx < 0 or cur_idx >= defs.size():
		return Vector3.ZERO
	var dirs: Array = defs[cur_idx].get("axis_dirs", [])
	var si := edit_array_axis_option.selected
	if si < 0:
		return Vector3.ZERO
	if si < dirs.size():
		return (dirs[si] as Vector3).normalized()
	return edit_array_custom_axis.normalized()


func _edit_match_axis_dir(dirs: Array, v: Vector3) -> Dictionary:
	var best_i := -1
	var best_dot := 0.0
	for i in dirs.size():
		var d: Vector3 = (dirs[i] as Vector3).normalized()
		var dot := d.dot(v.normalized())
		if absf(dot) > 0.999 and absf(dot) > absf(best_dot):
			best_i = i
			best_dot = dot
	if best_i < 0:
		return {}
	return {"index": best_i, "sign": 1.0 if best_dot > 0.0 else -1.0}


func _edit_array_symmetry_order(def: Dictionary, axis: Vector3) -> int:
	var dirs: Array = def.get("axis_dirs", [])
	if dirs.is_empty() or axis.length() < 1e-8:
		return 1
	for n in [6, 4, 3, 2]:
		var r := Basis(axis.normalized(), TAU / float(n))
		var ok := true
		for d_v in dirs:
			var d: Vector3 = d_v
			if _edit_match_axis_dir(dirs, r * d).is_empty():
				ok = false
				break
		if ok:
			return n
	return 1


func _edit_transform_operation(op: Dictionary, r: Basis, def: Dictionary) -> Dictionary:
	var dirs: Array = def.get("axis_dirs", [])
	var ai := int(op.get("axis", -1))
	if ai < 0 or ai >= dirs.size():
		return {}
	var d0: Vector3 = (dirs[ai] as Vector3).normalized()
	var matched := _edit_match_axis_dir(dirs, (r * d0).normalized())
	if matched.is_empty():
		return {}
	var bi := int(matched["index"])
	var flipped := float(matched["sign"]) < 0.0
	var plane_lists: Array = def.get("axis_plane_distances", [])
	var nplanes := 0
	if ai < plane_lists.size() and plane_lists[ai] is Array:
		nplanes = (plane_lists[ai] as Array).size()
	if nplanes <= 0:
		nplanes = 1
	var kind := str(op.get("kind", ""))
	if kind == "turn":
		var out_layers: Array = []
		for lv in op.get("layers", []):
			out_layers.append(nplanes - int(lv) if flipped else int(lv))
		return {
			"kind": "turn",
			"axis": bi,
			"layers": out_layers,
			"angle": -float(op.get("angle", 0.0)) if flipped else float(op.get("angle", 0.0)),
		}
	if kind == "split_plane":
		var from := int(op.get("from", 1))
		var curved_axis := false
		for grip in def.get("grips", []):
			if int(grip.get("axis_index", -1)) == ai \
					and not (grip.get("surface", {}) as Dictionary).is_empty():
				curved_axis = true
				break
		if flipped:
			# 平面轴翻转后按平面序号取反; 曲面轴翻转后需要换到
			# 轴反方向的那一侧曲面(Curvy 中 From=1 的镜像为 From=0)。
			from = nplanes - from if curved_axis else nplanes - from + 1
		if from < 1 or from > nplanes:
			if curved_axis and from == 0:
				return {"kind": "split_plane", "axis": bi, "from": from}
			return {}
		return {"kind": "split_plane", "axis": bi, "from": from}
	return {}


func _edit_op_signature(op: Dictionary) -> String:
	var kind := str(op.get("kind", ""))
	if kind == "turn":
		var layers: Array = []
		for lv in op.get("layers", []):
			layers.append(int(lv))
		return "turn|%d|%s|%.7f" % [
			int(op.get("axis", 0)), str(layers), float(op.get("angle", 0.0))]
	if kind == "split_plane":
		return "split|%d|%d" % [int(op.get("axis", 0)), int(op.get("from", 1))]
	return str(op)


func _edit_apply_array() -> void:
	if not edit_mode_active or voxel_busy:
		return
	var groups := _edit_source_block_groups()
	if edit_selected_op_index < 0 or edit_selected_op_index >= groups.size():
		if edit_array_axis_status != null:
			edit_array_axis_status.text = "请先选择一个 #Edit# 编辑组。"
		return
	var source_ops: Array = groups[edit_selected_op_index]["ops"]
	if source_ops.is_empty():
		if edit_array_axis_status != null:
			edit_array_axis_status.text = "所选 #Edit# 编辑组没有可阵列的操作。"
		return
	var axis := _edit_select_array_axis()
	if axis.length() < 1e-8:
		if edit_array_axis_status != null:
			edit_array_axis_status.text = "请选择自带轴或先导入轴。"
		return
	var dirs: Array = defs[cur_idx].get("axis_dirs", [])
	var used_custom := edit_array_axis_option != null 			and edit_array_axis_option.selected >= dirs.size()
	var def: Dictionary = defs[cur_idx]
	var order := _edit_array_symmetry_order(def, axis)
	if order < 2:
		if edit_array_axis_status != null:
			edit_array_axis_status.text = "所选阵列轴不是当前魔方的对称轴。"
		return
	var generated: Array = []
	for i in range(1, order):
		var r := Basis(axis.normalized(), TAU * float(i) / float(order))
		for op_v in source_ops:
			var op: Dictionary = op_v
			var nop := _edit_transform_operation(op, r, def)
			if nop.is_empty():
				if edit_array_axis_status != null:
					edit_array_axis_status.text = "阵列后的操作无法对应到当前魔方的旋转轴。"
				return
			generated.append(nop)
	if generated.is_empty():
		if edit_array_axis_status != null:
			edit_array_axis_status.text = "所选编辑组在所选轴下没有新的等价操作。"
		return
	edit_undo_stack.append(edit_block_ops.duplicate(true))
	edit_block_ops.append_array(generated)
	_edit_write_current_block(false)
	edit_selected_op_index = -1
	if used_custom:
		edit_array_custom_axis = Vector3.ZERO
		_clear_edit_axis_preview()
		if edit_array_axis_edit != null:
			edit_array_axis_edit.text = "<Axis NormVector = \"1; 0; 0\" />"
	await _edit_reload_from_source()
	if edit_array_panel != null and edit_array_panel.visible:
		_refresh_edit_array_ui()
	if edit_array_axis_status != null:
		edit_array_axis_status.text = "阵列生成 %d 个操作。" % generated.size()


func _capture_current_bandage_snapshot() -> Array:
	var out: Array = []
	if engine == null:
		return out
	for p in engine.pieces:
		out.append({
			"id": int(p.get("bandage_id", -1)),
			"centroid": p.get("centroid_local", Vector3.ZERO),
		})
	return out


func _restore_current_bandage_snapshot(snapshot: Array) -> bool:
	if engine == null or snapshot.size() != engine.pieces.size() or snapshot.is_empty():
		return false
	for i in snapshot.size():
		var old_centroid: Vector3 = snapshot[i].get("centroid", Vector3.ZERO)
		var new_centroid: Vector3 = engine.pieces[i].get("centroid_local", Vector3.ZERO)
		if old_centroid.distance_to(new_centroid) > maxf(1e-4, model_extent * 1e-4):
			return false
	var any := false
	for i in snapshot.size():
		var bid := int(snapshot[i].get("id", -1))
		engine.pieces[i]["bandage_id"] = bid if bid >= 1 else -1
		if bid >= 1:
			any = true
	if not any:
		return false
	_refresh_bandage_outlines()
	_sync_current_bandage_to_unzipped()
	return true


func _part_geom_centroid(part: Dictionary) -> Vector3:
	var vs: PackedVector3Array = part.get("vertices", PackedVector3Array())
	if vs.is_empty():
		return Vector3.ZERO
	var c := Vector3.ZERO
	for v in vs:
		c += v
	return c / float(vs.size())


func _capture_bandage_snapshots_from_defs() -> Array:
	var out: Array = []
	for def_v in defs:
		var d: Dictionary = def_v
		if not bool(d.get("unzipped", false)):
			continue
		var parts: Array = d.get("pieces", []) if bool(d.get("explicit", false)) else d.get("parts", [])
		if parts.is_empty():
			continue
		var items: Array = []
		var any := false
		for part_v in parts:
			var part: Dictionary = part_v
			var bid := int(part.get("bandage_id", -1))
			if bid >= 1:
				any = true
			items.append({"id": bid, "centroid": _part_geom_centroid(part)})
		if any:
			out.append({"source": str(d.get("source", "")), "items": items})
	return out


func _apply_bandage_snapshot_to_def(d: Dictionary, snapshot: Dictionary) -> bool:
	var parts: Array = d.get("pieces", []) if bool(d.get("explicit", false)) else d.get("parts", [])
	var items: Array = snapshot.get("items", [])
	if parts.size() != items.size() or parts.is_empty():
		return false
	for i in items.size():
		var old_centroid: Vector3 = items[i].get("centroid", Vector3.ZERO)
		if _part_geom_centroid(parts[i]).distance_to(old_centroid) > maxf(1e-4, model_extent * 1e-4):
			return false
	for i in items.size():
		var bid := int(items[i].get("id", -1))
		parts[i]["bandage_id"] = bid if bid >= 1 else -1
	if bool(d.get("explicit", false)) and d.has("pieces") and d.has("parts"):
		for i in items.size():
			d["parts"][i]["bandage_id"] = int(parts[i]["bandage_id"])
	return true


func _persist_def_bandages_to_unzipped(d: Dictionary) -> bool:
	var src := str(d.get("source", ""))
	if not src.to_lower().ends_with(".unzipped.xml"):
		return false
	var parts: Array = d.get("pieces", []) if bool(d.get("explicit", false)) else d.get("parts", [])
	if parts.is_empty():
		return false
	var split_parts: Array = []
	for p in parts:
		split_parts.append({
			"vertices": p["vertices"],
			"faces": p["faces"],
			"cylinder_id": int(p.get("cylinder_id", -1)),
			"circle_axis": p.get("circle_axis", null),
			"circle_face": int(p.get("circle_face", 0)),
			"sides": p.get("sides", PackedInt32Array()),
			"cut_edges": p.get("cut_edges", PackedVector3Array()),
			"bandage_id": int(p.get("bandage_id", -1)),
		})
	var up: Dictionary = d.duplicate(true)
	var was_explicit := bool(d.get("explicit", false))
	up["parts"] = split_parts
	if was_explicit:
		up["pieces"] = split_parts.duplicate(true)
	up["explicit"] = was_explicit
	up["base"] = null
	up["split_by_axes"] = false
	up["source"] = src
	up["unzipped"] = true
	var cf := FileAccess.open(src + ".Lcub", FileAccess.WRITE)
	if cf == null:
		return false
	cf.store_var(up, true)
	cf.close()
	d["parts"] = split_parts
	if was_explicit:
		d["pieces"] = split_parts.duplicate(true)
	return true


func _reset() -> void:
	if voxel_busy or anim.size() > 0 or engine == null:
		return
	_reset_prepare_cache_reload()
	if cur_idx < 0 or cur_idx >= defs.size():
		engine.reset()
		update_transforms()
		update_selection()
		return
	var def: Dictionary = defs[cur_idx]
	var source_path := _source_path_for_def(def)
	if source_path.is_empty():
		var unz_path := str(def.get("source", ""))
		if unz_path.to_lower().ends_with(".unzipped.xml") and (FileAccess.file_exists(unz_path) or FileAccess.file_exists(unz_path + ".Lcub")):
			await _refresh_current_from_unzipped(unz_path)
			return
		_show_message("找不到该魔方对应的源文件或展开文件; 已重置当前状态。")
		engine.reset()
		update_transforms()
		update_selection()
		_update_hud()
		return
	var expected := _drop_output_path(source_path)
	if expected.is_empty():
		_show_message("无法确定当前魔方的展开文件路径。")
		return
	voxel_busy = true
	_show_refresh_progress("正在刷新当前魔方…")
	gen_status = "正在重新读取源文件并生成展开文件…"
	_update_hud()
	await get_tree().process_frame
	var rec := {
		"path": source_path,
		"base": source_path.get_file(),
		"format": "xml",
		"unzipped": false,
	}
	var generated: bool = await _generate_expanded_source(rec, true)
	_hide_refresh_progress()
	voxel_busy = false
	gen_status = ""
	if not generated:
		_update_hud()
		_show_message("刷新失败: 无法从源文件重新生成展开文件。")
		return
	defs = PuzzleDefinitions.all()
	_rebuild_puzzle_buttons()
	var pick := -1
	for i in defs.size():
		if str(defs[i].get("source", "")) == expected:
			pick = i
			break
	if pick < 0:
		pick = _find_def_index_for_target(source_path)
	if pick < 0:
		_update_hud()
		_show_message("刷新失败: 找不到重新生成的魔方。")
		return
	cur_idx = pick
	build_puzzle(defs[pick])
	_update_hud()


func _refresh_current_from_unzipped(unz_path: String) -> void:
	var old_idx := cur_idx
	var old_defs: Array = defs
	voxel_busy = true
	_show_refresh_progress("正在刷新当前魔方…")
	gen_status = "正在重新读取展开文件…"
	_update_hud()
	await get_tree().process_frame
	# 只有 .unzipped.xml 时以这个文件为准: 忽略旧缓存，重新读取它并重建缓存。
	var cache_path := unz_path + ".Lcub"
	if FileAccess.file_exists(unz_path) and FileAccess.file_exists(cache_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(cache_path))
	defs = PuzzleDefinitions.all()
	_hide_refresh_progress()
	voxel_busy = false
	gen_status = ""
	var pick := -1
	for i in defs.size():
		if str(defs[i].get("source", "")) == unz_path:
			pick = i
			break
	if pick < 0:
		defs = old_defs
		cur_idx = old_idx
		_rebuild_puzzle_buttons()
		_update_hud()
		_show_message("刷新失败: 无法重新读取这个展开文件。")
		return
	_rebuild_puzzle_buttons()
	cur_idx = pick
	build_puzzle(defs[pick])
	_update_hud()


func _undo() -> void:
	if anim.size() > 0 or engine == null:
		return
	if edit_mode_active:
		if voxel_busy or edit_undo_stack.is_empty():
			return
		edit_block_ops = (edit_undo_stack.pop_back() as Array).duplicate(true)
		_edit_write_current_block(false)
		await _edit_reload_from_source()
		_refresh_turn_buttons()
		return
	if undo_stack.is_empty():
		return
	var rec: Dictionary = undo_stack.pop_back()
	redo_stack.append(rec)
	_start_replay(rec, false)


func _redo() -> void:
	if anim.size() > 0 or engine == null or redo_stack.is_empty() or edit_mode_active:
		return
	var rec: Dictionary = redo_stack.pop_back()
	undo_stack.append(rec)
	_start_replay(rec, true)


func _start_replay(rec: Dictionary, forward: bool) -> void:
	var move: Dictionary = rec.get("move", {})
	if move.is_empty() or engine == null:
		return
	var delta := float(move.get("delta", 0.0))
	if not forward:
		delta = -delta
	anim = {
		"kind": "replay",
		"axis": move["axis"],
		"pieces": (move["pieces"] as Array).duplicate(),
		"grips": (move["grips"] as Array).duplicate(),
		"remaining": delta,
		"pivot": move.get("pivot", Vector3.ZERO),
		"grip": -1,
		"target_angle": 0.0,
		"target_snapshot": rec["after"] if forward else rec["before"],
	}
	_refresh_turn_buttons()


func _history_layers_for_grip(gi: int) -> Array:
	var layers: Array = []
	if gi < 0 or gi >= engine.grips.size():
		return layers
	var gid := int(engine.grip_connect.get(gi, -1))
	if gid >= 0 and gid < engine.connect_groups.size():
		for gj in engine.connect_groups[gid]:
			layers.append(int(engine.grips[gj].get("layer", -1)))
	else:
		layers.append(int(engine.grips[gi].get("layer", -1)))
	layers.sort()
	var uniq: Array = []
	for lv in layers:
		if uniq.is_empty() or uniq[uniq.size() - 1] != lv:
			uniq.append(lv)
	return uniq


func _current_history_records() -> Array:
	var out: Array = []
	if engine == null:
		return out
	for entry in undo_stack:
		var move: Dictionary = entry.get("move", {})
		var gi := int(move.get("grip", -1))
		if gi < 0 or gi >= engine.grips.size():
			continue
		var g: Dictionary = engine.grips[gi]
		out.append({
			"axis": int(g.get("axis_index", -1)),
			"layers": _history_layers_for_grip(gi),
			"angle": float(move.get("delta", 0.0)),
		})
	return out


func _sync_current_bandage_to_unzipped() -> bool:
	if cur_idx < 0 or cur_idx >= defs.size() or engine == null:
		return false
	var def: Dictionary = defs[cur_idx]
	var src := str(def.get("source", ""))
	if not bool(def.get("unzipped", false)) or not src.to_lower().ends_with(".unzipped.xml"):
		return false
	var up: Dictionary = def.duplicate(true)
	var split_parts: Array = []
	for p in engine.pieces:
		split_parts.append({
			"vertices": p["base_vertices"],
			"faces": p["base_faces"],
			"cylinder_id": int(p.get("cylinder_id", -1)),
			"circle_axis": p.get("circle_axis", null),
			"circle_face": int(p.get("circle_face", 0)),
			"sides": p.get("sides", PackedInt32Array()),
			"cut_edges": p.get("cut_edges", PackedVector3Array()),
			"bandage_id": int(p.get("bandage_id", -1)),
		})
	up["parts"] = split_parts
	up["base"] = null
	up["split_by_axes"] = false
	up["move_history"] = _current_history_records()
	if bool(up.get("explicit", false)):
		up["pieces"] = split_parts.duplicate(true)
	up["source"] = src
	up["unzipped"] = true
	var cf := FileAccess.open(src + ".Lcub", FileAccess.WRITE)
	if cf == null:
		return false
	cf.store_var(up, true)
	cf.close()
	def["parts"] = split_parts
	if bool(up.get("explicit", false)):
		def["pieces"] = split_parts.duplicate(true)
	def["move_history"] = up["move_history"]
	return true


func _save_history_to_cache() -> void:
	if cur_idx < 0 or cur_idx >= defs.size() or engine == null:
		return
	var d: Dictionary = defs[cur_idx]
	d["move_history"] = _current_history_records()
	var src := str(d.get("source", ""))
	if not src.to_lower().ends_with(".unzipped.xml"):
		return
	var cf := FileAccess.open(src + ".Lcub", FileAccess.WRITE)
	if cf != null:
		cf.store_var(d, true)
		cf.close()


func _grip_for_history(axis_idx: int, layers: Array) -> int:
	if engine == null:
		return -1
	for pass_i in 2:
		for gi in engine.grips.size():
			var g: Dictionary = engine.grips[gi]
			if int(g.get("axis_index", -1)) != axis_idx:
				continue
			var layer := int(g.get("layer", -1))
			if not layers.is_empty() and not layers.has(layer):
				continue
			if pass_i == 1 or engine.is_grip_aligned(gi):
				return gi
	return -1


func _apply_history_record(rec: Dictionary) -> Dictionary:
	var gi := _grip_for_history(int(rec.get("axis", -1)),
			rec.get("layers", []) as Array)
	if gi < 0:
		return {}
	var angle := float(rec.get("angle", 0.0))
	var before: Dictionary = engine.snapshot_state()
	var mv: Dictionary = engine.compute_move(gi)
	engine.apply_rotation(mv["axis"], angle, mv["pieces"], mv["grips"],
			mv.get("pivot", Vector3.ZERO))
	var old_angle := float(engine.grips[gi]["angle"])
	var target := fposmod(old_angle + angle, TAU)
	engine.commit_grip_angle(gi, target)
	engine.rotate_axes_with_layer(gi, angle)
	engine.orthonormalize()
	var after: Dictionary = engine.snapshot_state()
	return {
		"before": before,
		"after": after,
		"move": {
			"grip": gi,
			"axis": mv["axis"],
			"pivot": mv.get("pivot", Vector3.ZERO),
			"pieces": (mv["pieces"] as Array).duplicate(),
			"grips": (mv["grips"] as Array).duplicate(),
			"delta": angle,
		},
	}


func _restore_saved_history(history: Array) -> void:
	undo_stack.clear()
	redo_stack.clear()
	for rec in history:
		var entry := _apply_history_record(rec)
		if entry.is_empty():
			break
		undo_stack.append(entry)


func _scramble() -> void:
	if anim.size() > 0 or engine == null:
		return
	engine.scramble(80)
	undo_stack.clear()
	redo_stack.clear()
	update_transforms()
	update_selection()
	_save_history_to_cache()


func _switch(idx: int) -> void:
	if defs.is_empty():
		_clear_puzzle_state()
		_update_hud()
		return
	if idx < 0 or idx >= defs.size() or idx == cur_idx:
		return
	cur_idx = idx
	build_puzzle(defs[idx])
	_update_hud()


func _process(delta: float) -> void:
	if desktop_shell_active:
		_tick_refresh_progress(delta)
		_desktop_tick()
		return
	_tick_refresh_progress(delta)
	# 閸斻劎鏁鹃張鈧崥搴濈鐢冨帥閹绘劒姘﹂崣妯诲床楠炲墎绮崚璁圭礉娑撳绔寸敮褍鍟€閸嬫艾顕?妫版粏澹?HUD 閺囧瓨鏌婇敍?
	# 闁灝鍘ら張鈧崥搴濈鐢冩礈娑撹櫣顑侀崣鐑藉櫢缁犳鈧苯宕辨担蹇ョ礉閻鎹ｉ弶銉ュ剼閳ユ粌浠犳稉鈧稉瀣瑜版帊缍呴垾婵勨偓?
	if pending_ui_update:
		pending_ui_update = false
		update_selection()
	if anim.size() > 0:
		var axis: Vector3 = anim["axis"]
		var pieces: Array = anim["pieces"]
		var grips: Array = anim["grips"]
		var remaining: float = anim["remaining"]
		var grip: int = anim["grip"]
		var target_angle: float = anim["target_angle"]
		var pivot: Vector3 = anim.get("pivot", Vector3.ZERO)
		var is_replay := str(anim.get("kind", "")) == "replay"
		var snap_done: Dictionary = {}
		var move_done: Dictionary = {}
		var replay_target: Dictionary = {}
		var speed := 7.0
		var step := speed * delta * (1.0 if remaining >= 0.0 else -1.0)
		if absf(step) >= absf(remaining):
			step = remaining
			snap_done = anim.get("snapshot", {})
			move_done = anim.get("move", {})
			replay_target = anim.get("target_snapshot", {})
			anim = {}
		else:
			anim["remaining"] = remaining - step
		engine.apply_rotation(axis, step, pieces, grips, pivot)
		update_transforms()
		if anim.size() == 0:
			if is_replay:
				if not replay_target.is_empty():
					engine.restore_state(replay_target)
				update_transforms()
				_save_history_to_cache()
			else:
				engine.orthonormalize()
				var before_angle := float(engine.grips[grip]["angle"])
				engine.commit_grip_angle(grip, target_angle)
				var delta_angle := float(engine.grips[grip]["angle"]) - before_angle
				engine.rotate_axes_with_layer(grip, delta_angle)
				engine.orthonormalize()
				update_transforms()
				if not snap_done.is_empty():
					undo_stack.append({
						"before": snap_done,
						"after": engine.snapshot_state(),
						"move": move_done,
					})
					if undo_stack.size() > 100:
						undo_stack.pop_front()
					redo_stack.clear()
					_save_history_to_cache()
					if edit_mode_active:
						_edit_record_turn(grip, target_angle)
			pending_ui_update = true


# --- 姒х姵鐖?/ 鐟欙附甯堕幏鏍ㄥ -------------------------------------------------------
# 鐟欙附甯堕柅姘崇箖 Godot 閻?emulate_mouse_from_touch 鏉烆剚鍨氭Η鐘崇垼娴滃娆㈤敍灞芥嫲姒х姵鐖ｉ崗杈╂暏閸氬奔绔存總?
# 闁槒绶敍姘卞仯閸﹀棛鍋ｉ柅澶庨叡閵嗕焦瀚嬮幏钘夋健鏉烆剙鐪伴妴浣瑰珛閹风晫鈹栭惂鍊熸祮鐟欏棜顫楅妴?

# M鏋歭ler閳ユ彑rumbore 鐏忓嫮鍤庢稉澶庮潡瑜般垺鐪版禍銈忕礉鏉╂柨娲栧▽?d 閻ㄥ嫯绐涚粋浼欑幢閺冪姳姘︽潻鏂挎礀 -1閵?
static func _ray_triangle(o: Vector3, d: Vector3, a: Vector3, b: Vector3, c: Vector3) -> float:
	var e1 := b - a
	var e2 := c - a
	var p := d.cross(e2)
	var det := e1.dot(p)
	if absf(det) < 1e-9:
		return -1.0
	var inv := 1.0 / det
	var tvec := o - a
	var u := tvec.dot(p) * inv
	if u < 0.0 or u > 1.0:
		return -1.0
	var q := tvec.cross(e1)
	var v := d.dot(q) * inv
	if v < 0.0 or u + v > 1.0:
		return -1.0
	var t := e2.dot(q) * inv
	if t < 0.0:
		return -1.0
	return t


# 鐏炲繐绠烽崸鎰垼 -> 閺堚偓鏉╂垼顫﹂崙璁宠厬閻?piece閿涘矁绻戦崶?{index, point, normal}閿涙稒鐥呴崙璁宠厬鏉╂柨娲?{}閵?
func _parse_color_code(text: String) -> Dictionary:
	var raw := text.strip_edges()
	if raw.is_empty():
		return {"valid": true, "internal": true, "color": internal_color}
	if raw.begins_with("#"):
		raw = raw.substr(1)
	elif raw.begins_with("0x") or raw.begins_with("0X"):
		raw = raw.substr(2)
	if raw.length() == 3:
		raw = raw[0] + raw[0] + raw[1] + raw[1] + raw[2] + raw[2]
	if raw.length() != 6 and raw.length() != 8:
		return {"valid": false, "internal": false, "color": internal_color}
	for i in raw.length():
		var c := raw[i]
		if not ((c >= "0" and c <= "9") or (c >= "a" and c <= "f") or (c >= "A" and c <= "F")):
			return {"valid": false, "internal": false, "color": internal_color}
	return {"valid": true, "internal": false, "color": Color.html(raw)}


func _refresh_color_preview() -> void:
	if color_edit_preview == null or color_edit_edit == null:
		return
	var parsed := _parse_color_code(color_edit_edit.text)
	if bool(parsed.get("valid", false)):
		color_edit_preview.color = parsed["color"]
	else:
		color_edit_preview.color = Color(0.12, 0.12, 0.14)
	color_edit_preview.queue_redraw()


func _on_color_code_changed(_text: String) -> void:
	_refresh_color_preview()


func _finish_color_edit_mode() -> void:
	color_edit_active = false
	if color_edit_button != null:
		color_edit_button.text = "更换颜色"
	if color_edit_panel != null:
		color_edit_panel.visible = false


func _start_color_edit_mode() -> void:
	if engine == null or voxel_busy or anim.size() > 0:
		return
	if edit_mode_active:
		_show_message("请先完成编辑模式，再更换颜色。")
		return
	if interaction_mode != "":
		_exit_interaction_mode()
	if color_edit_button == null or color_edit_panel == null or color_edit_edit == null:
		return
	color_edit_active = true
	color_edit_button.text = "完成更换"
	color_edit_panel.visible = true
	color_edit_edit.text = ""
	_refresh_color_preview()


func _toggle_color_edit_mode() -> void:
	if color_edit_active:
		_finish_color_edit_mode()
	else:
		_start_color_edit_mode()


func _on_color_edit_click(screen_pos: Vector2) -> void:
	if not color_edit_active or engine == null or voxel_busy or anim.size() > 0:
		return
	var parsed := _parse_color_code(color_edit_edit.text if color_edit_edit != null else "")
	if not bool(parsed.get("valid", false)):
		_show_message("颜色代码无效。请输入 RRGGBB，例如 FF9900; 留空表示内部颜色。")
		return
	var hit := _pick_piece(screen_pos)
	if hit.is_empty():
		return
	var pi := int(hit.get("index", -1))
	var fi := int(hit.get("face", -1))
	if pi < 0 or pi >= engine.pieces.size():
		return
	var faces: Array = engine.pieces[pi]["base_faces"]
	if fi < 0 or fi >= faces.size():
		return
	faces[fi]["color"] = null if bool(parsed.get("internal", false)) else parsed["color"]
	if cur_idx >= 0 and cur_idx < defs.size():
		defs[cur_idx].erase("mesh_cache")
	_rebuild_piece_visuals()


func _pick_piece(screen_pos: Vector2) -> Dictionary:
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var best_t := 1e30
	var best: Dictionary = {}
	for i in piece_nodes.size():
		var basis: Basis = engine.piece_basis(i)
		var inv := basis.inverse()
		var o := inv * from
		var d := inv * dir
		var verts: PackedVector3Array = engine.pieces[i]["base_vertices"]
		var faces: Array = engine.pieces[i]["base_faces"]
		var centroid: Vector3 = engine.pieces[i]["centroid_local"]
		for fi in faces.size():
			var f: Dictionary = faces[fi]
			var idx: PackedInt32Array = f["indices"]
			var a: Vector3 = verts[idx[0]]
			for t in range(1, idx.size() - 1):
				var b: Vector3 = verts[idx[t]]
				var c: Vector3 = verts[idx[t + 1]]
				var hit_t := _ray_triangle(o, d, a, b, c)
				if hit_t >= 0.0 and hit_t < best_t:
					var p := o + d * hit_t
					var n := (b - a).cross(c - a)
					if n.length() < 1e-9:
						continue
					n = n.normalized()
					if n.dot(p - centroid) < 0.0:
						n = -n
					best_t = hit_t
					best = {
						"index": i,
						"face": fi,
						"point": basis * p,
						"normal": (basis * n).normalized(),
					}
	return best


# 鐎靛綊鈧鑵戦惃鍕健閿涘本鏁归梿鍡樺閺堝鈧粌瀵橀崥顐ヮ嚉閸фぞ绗栬ぐ鎾冲閸欘垵娴嗛垾婵堟畱鏉炶揪绱濋獮鍫曨暕閸忓牏鐣绘總鑺ョ槨娑擃亣閰遍崷銊嚉
# 閸涙垝鑵戦悙鐟邦槱閻ㄥ嫬鐫嗛獮鏇炲瀼閸氭垿鈧喎瀹抽敍鍫㈡暏娴滃孩濡搁幏鏍ㄥ閺傜懓鎮滈弰鐘茬殸閹存劘閰遍崪灞绢劀鐠愮喐鏌熼崥鎴礆閵?
func _build_drag_candidates(piece_index: int, hit_point: Vector3) -> Array:
	var out: Array = []
	for gi in engine.grips.size():
		if not engine.is_grip_aligned(gi):
			continue
		var mv: Dictionary = engine.compute_move(gi)
		if not mv["pieces"].has(piece_index):
			continue
		var axis: Vector3 = engine.grip_world_axis(gi)
		var vel: Vector3 = axis.cross(hit_point)
		if vel.length() < 1e-5:
			continue
		var p0: Vector2 = camera.unproject_position(hit_point)
		var p1: Vector2 = camera.unproject_position(hit_point + vel * 0.12)
		var sv: Vector2 = p1 - p0
		if sv.length() < 0.05:
			continue
		out.append({"grip": gi, "sv": sv.normalized()})
	return out


func _try_drag_turn(drag: Vector2) -> bool:
	if anim.size() > 0 or _drag_candidates.is_empty():
		return false
	if drag.length() < DRAG_TURN_PX:
		return false
	var dir := drag.normalized()
	var best_grip := -1
	var best_score := 0.0
	for c in _drag_candidates:
		var sv: Vector2 = c["sv"]
		var score := sv.dot(dir)
		if absf(score) > absf(best_score):
			best_score = score
			best_grip = c["grip"]
	if best_grip < 0 or absf(best_score) < 0.3:
		return false
	selected_grip = best_grip
	update_selection()
	_start_turn(1.0 if best_score > 0.0 else -1.0)
	return anim.size() > 0


func _begin_orbit(pos: Vector2, button: int) -> void:
	_drag_kind = "orbit"
	_drag_button = button
	_last_mouse = pos


func _is_wheel_grip(index: int) -> bool:
	return index >= 0 and index < engine.grips.size() \
			and str(engine.grips[index].get("special", "")) == "wheel"


func _cylinder_grip_for_piece(piece_index: int) -> int:
	var cid := int(engine.pieces[piece_index].get("cylinder_id", -1))
	if cid < 0:
		return -1
	for i in engine.grips.size():
		if _is_wheel_grip(i) and int(engine.grips[i].get("cylinder_id", -2)) == cid:
			return i
	return -1


func _begin_wheel(pos: Vector2, grip_index: int) -> void:
	selected_grip = grip_index
	_drag_kind = "wheel"
	_wheel_grip = grip_index
	_wheel_applied = 0.0
	_wheel_start_angle = float(engine.grips[grip_index].get("angle", 0.0))
	_wheel_center_scr = camera.unproject_position(engine.grip_world_point(grip_index))
	_wheel_last_angle = (pos - _wheel_center_scr).angle()
	update_selection()


func _begin_drag(pos: Vector2) -> void:
	_drag_button = MOUSE_BUTTON_LEFT
	var pick := _pick_piece(pos)
	if not pick.is_empty():
		var wg := _cylinder_grip_for_piece(int(pick["index"]))
		if wg >= 0:
			_begin_wheel(pos, wg)
			return
	var hit := raycast_to_grip(pos)
	if hit >= 0:
		if _is_wheel_grip(hit):
			_begin_wheel(pos, hit)
			return
		# 鐐瑰湪杞村渾鐐逛笂锛氬彧閫夋嫨杞达紝涓嶅紑濮嬭浆灞傘€?
		selected_grip = hit
		update_selection()
		_drag_kind = ""
		return
	if not pick.is_empty():
		_drag_kind = "piece"
		_drag_start = pos
		_drag_piece = pick["index"]
		_drag_hit = pick["point"]
		_drag_candidates = _build_drag_candidates(_drag_piece, _drag_hit)
		_drag_turned = false
		return
	_begin_orbit(pos, MOUSE_BUTTON_LEFT)


func _finish_wheel() -> void:
	var gi := _wheel_grip
	if gi >= 0 and engine != null:
		var step := float(engine.grips[gi].get("turn", PI / 4.0))
		var absolute := _wheel_start_angle + _wheel_applied
		var target := absolute
		if step > 1e-6:
			target = round(absolute / step) * step
		var corr := target - absolute
		if absf(corr) > 1e-9:
			var mv: Dictionary = engine.compute_move(gi)
			engine.apply_rotation(mv["axis"], corr, mv["pieces"], [],
					mv.get("pivot", Vector3.ZERO))
		engine.grips[gi]["angle"] = target
		_wheel_applied = target
		update_transforms()
		update_selection()
	_wheel_grip = -1
	_wheel_applied = 0.0


func _update_drag(pos: Vector2) -> void:
	if _drag_kind == "orbit":
		var d := pos - _last_mouse
		_last_mouse = pos
		_orbit(d)
	elif _drag_kind == "wheel":
		var ang := (pos - _wheel_center_scr).angle()
		var delta := wrapf(ang - _wheel_last_angle, -PI, PI)
		_wheel_last_angle = ang
		if absf(delta) > 1e-6 and engine != null:
			var mv: Dictionary = engine.compute_move(_wheel_grip)
			var axis: Vector3 = mv["axis"]
			var center: Vector3 = engine.grip_world_point(_wheel_grip)
			# 灞忓箷瑙掑害鏄『鏃堕拡涓烘锛涜酱鎸囧悜鐩告満鏃?3D 姝ｈ鍦ㄥ睆骞曚笂鏄€嗘椂閽堛€?
			var rot_delta := -delta if axis.dot(camera.global_position - center) > 0.0 else delta
			engine.apply_rotation(axis, rot_delta, mv["pieces"], [],
					mv.get("pivot", Vector3.ZERO))
			_wheel_applied += rot_delta
			update_transforms()
	elif _drag_kind == "piece" and not _drag_turned:
		if (pos - _drag_start).length() >= DRAG_TURN_PX:
			if _try_drag_turn(pos - _drag_start):
				_drag_turned = true


func _cancel_drag() -> void:
	if _drag_kind == "wheel":
		_finish_wheel()
	_drag_kind = ""
	_drag_button = 0
	_drag_piece = -1
	_drag_candidates = []
	_drag_turned = false
	_wheel_grip = -1
	_wheel_applied = 0.0


func _end_drag(pos: Vector2) -> void:
	if _drag_kind == "piece" and not _drag_turned:
		_try_drag_turn(pos - _drag_start)
	_cancel_drag()


func _mouse_button_mask(button: int) -> int:
	match button:
		MOUSE_BUTTON_LEFT:
			return MOUSE_BUTTON_MASK_LEFT
		MOUSE_BUTTON_RIGHT:
			return MOUSE_BUTTON_MASK_RIGHT
		MOUSE_BUTTON_MIDDLE:
			return MOUSE_BUTTON_MASK_MIDDLE
	return 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel_drag()


func _input(event: InputEvent) -> void:
	if desktop_shell_active:
		_desktop_input(event)
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
			if _touches.size() >= 2:
				var keys := _touches.keys()
				_pinch_distance = (_touches[keys[0]] as Vector2).distance_to(_touches[keys[1]] as Vector2)
				_cancel_drag()
		else:
			_touches.erase(event.index)
			_pinch_distance = 0.0
		return
	if event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.size() >= 2:
			var keys := _touches.keys()
			var dist: float = (_touches[keys[0]] as Vector2).distance_to(_touches[keys[1]] as Vector2)
			if _pinch_distance > 1.0 and dist > 1.0:
				cam_dist = clampf(cam_dist * (_pinch_distance / dist), 1.2, 8.0)
				_apply_camera()
			_pinch_distance = dist
			_cancel_drag()
			return
	if event is InputEventMouseButton:
		var is_right: bool = event.button_index == MOUSE_BUTTON_RIGHT
		# 瀹革箓鏁悙鐟板煂 HUD 閹貉傛閺冩湹绗夌憰浣告倱閺冩儼袝閸欐垼顫嬬憴鎺撳珛閹?鏉炴挳鈧瀚ㄩ妴?
		# 閸欐娊鏁弰顖椻偓婊€鎹㈤幇蹇庣秴缂冾喗鏆ｆ担鎾存鏉烆兘鈧繐绱濋幍鈧禒銉ょ瑝閸欐绻栨稉顏堟閸掕翰鈧?
		if not is_right:
			if get_viewport().gui_get_hovered_control() != null:
				return
			if puzzle_toggle_button != null and puzzle_toggle_button.get_global_rect().has_point(event.position):
				return
			if puzzle_list_panel != null and puzzle_list_panel.visible \
					and puzzle_list_panel.get_global_rect().has_point(event.position):
				return

		if event.button_index == MOUSE_BUTTON_LEFT:
			# 閸欐娊鏁弮瀣祮鏉╂稖顢戞稉顓熸韫囩晫鏆愬锕傛暛閿涘矂浼╅崗宥勮⒈娑擃亝瀚嬮幏鐣屽Ц閹椒绨伴惄姝岊洬閻╂牓鈧?
			if _drag_kind == "orbit" and _drag_button == MOUSE_BUTTON_RIGHT:
				return
			if color_edit_active:
				if event.pressed:
					_on_color_edit_click(event.position)
				return
			if interaction_mode != "":
				if event.pressed:
					if interaction_mode == "cut":
						_on_cut_window_click(event.position)
					else:
						_on_selection_click(event.position)
				return
			if event.pressed:
				_begin_drag(event.position)
			elif _drag_button == MOUSE_BUTTON_LEFT:
				_end_drag(event.position)
		elif is_right:
			if event.pressed:
				_begin_orbit(event.position, MOUSE_BUTTON_RIGHT)
			elif _drag_button == MOUSE_BUTTON_RIGHT:
				_end_drag(event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1)
	elif event is InputEventMouseMotion:
		if _drag_kind.is_empty():
			return
		# 绐楀彛绗竴娆¤幏寰楃劍鐐规椂锛屾寜涓嬩簨浠跺彲鑳芥敹鍒帮紝浣嗛噴鏀句簨浠跺彲鑳借绐楀彛
		# 鎶㈣蛋锛涗箣鍚庨紶鏍囩Щ鍔ㄦ椂 button_mask 涓?0銆傝繖閲屼富鍔ㄥ彇娑堬紝閬垮厤
		# 鈥滄病鎸夐紶鏍囷紝瑙嗚鍗磋窡鐫€杞€濄€?
		var mask := _mouse_button_mask(_drag_button)
		var held: bool = (mask != 0 and (event.button_mask & mask) != 0) \
				or Input.is_mouse_button_pressed(_drag_button)
		if not held:
			_cancel_drag()
			return
		_update_drag(event.position)


func _unhandled_input(event: InputEvent) -> void:
	if desktop_shell_active:
		return
	if event is InputEventKey and event.pressed:
		if event.ctrl_pressed and event.keycode == KEY_Z:
			_undo()
			return
		if event.ctrl_pressed and event.keycode == KEY_Y:
			_redo()
			return
		match event.keycode:
			KEY_Q, KEY_RIGHT:
				_turn_cw()
			KEY_E, KEY_LEFT:
				_turn_ccw()
			KEY_R:
				_reset()
			KEY_S:
				_scramble()
			KEY_1:
				_switch(0)
			KEY_2:
				_switch(1)
			KEY_3:
				_switch(2)
			KEY_4:
				_switch(3)
			KEY_5:
				_switch(4)


func raycast_to_grip(screen_pos: Vector2) -> int:
	if not show_turnable_dots:
		return -1
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 100.0
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	q.collide_with_bodies = true
	q.collide_with_areas = false
	var res := get_world_3d().direct_space_state.intersect_ray(q)
	if res.is_empty():
		return -1
	var collider = res["collider"]
	if collider.has_meta("grip"):
		var gi: int = collider.get_meta("grip")
		var pos: Vector3 = engine.grip_world_point(gi)
		var outward: Vector3 = engine.grip_world_axis(gi)
		if outward.dot(camera.global_position - pos) > 0.0:
			return gi
	return -1


func _xml_stem_of(file_name: String) -> String:
	var low := file_name.to_lower()
	if low.ends_with(".unzipped.xml"):
		return file_name.substr(0, file_name.length() - 13)
	if low.ends_with(".xml"):
		return file_name.substr(0, file_name.length() - 4)
	return file_name.get_basename()


func _has_same_name_puzzle_file(stem: String, exclude_source: String) -> bool:
	var exclude_norm := ProjectSettings.globalize_path(exclude_source).replace("\\", "/").to_lower()
	for d in defs:
		var dsrc := str(d.get("source", ""))
		var dnorm := ProjectSettings.globalize_path(dsrc).replace("\\", "/").to_lower()
		if dnorm == exclude_norm:
			continue
		if str(d.get("name", "")) == stem or _xml_stem_of(dsrc.get_file()) == stem:
			return true
	for rec in PuzzleDefinitions.source_records():
		var p := str(rec.get("path", ""))
		if _xml_stem_of(p.get_file()) != stem:
			continue
		var p_norm := ProjectSettings.globalize_path(p).replace("\\", "/").to_lower()
		if p_norm != exclude_norm:
			return true
	for n in DirAccess.get_files_at(PuzzleDefinitions.SHARED_DIR):
		var low := str(n).to_lower()
		if not low.ends_with(".xml") or low.ends_with(".unzipped.xml"):
			continue
		if _xml_stem_of(str(n)) != stem:
			continue
		var n_norm := ProjectSettings.globalize_path(
			PuzzleDefinitions.SHARED_DIR + "/" + str(n)).replace("\\", "/").to_lower()
		if n_norm != exclude_norm:
			return true
	return false


func _imported_file_name(file_name: String, source_path: String = "") -> String:
	var low := file_name.to_lower()
	var stem := file_name
	var ext := ""
	if low.ends_with(".unzipped.xml"):
		stem = file_name.substr(0, file_name.length() - 13)
		ext = ".unzipped.xml"
	elif low.ends_with(".xml"):
		stem = file_name.substr(0, file_name.length() - 4)
		ext = ".xml"
	else:
		return file_name
	if stem.ends_with(IMPORTED_NAME_SUFFIX):
		return file_name
	if _has_same_name_puzzle_file(stem, source_path):
		return stem + IMPORTED_NAME_SUFFIX + ext
	return file_name


func _has_import_name_suffix(def: Dictionary) -> bool:
	var src := str(def.get("source", ""))
	if _xml_stem_of(src.get_file()).ends_with(IMPORTED_NAME_SUFFIX):
		return true
	return str(def.get("name", "")).ends_with(IMPORTED_NAME_SUFFIX)


func _name_with_import_suffix(def: Dictionary) -> String:
	var n := str(def.get("name", "Puzzle"))
	if _has_import_name_suffix(def) and not n.ends_with(IMPORTED_NAME_SUFFIX):
		n += IMPORTED_NAME_SUFFIX
	return n


func _display_name(def: Dictionary) -> String:
	var n := _name_with_import_suffix(def)
	var inventor := str(def.get("inventor", "")).strip_edges()
	if not inventor.is_empty():
		n += " (" + inventor + ")"
	return _ui_safe_text(n)

# ===========================================================================
# Win11 桌面外壳: 桌面快捷方式, Dock, 开始菜单, 文件资源管理器与多窗口
# ===========================================================================

func _desktop_dark_style(radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.075, 0.085, 0.115, 0.97)
	sb.border_color = Color(0.25, 0.29, 0.38, 0.9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(12)
	return sb


func _build_desktop_shell() -> void:
	_ensure_icon_cache()
	desktop_layer = CanvasLayer.new()
	desktop_layer.name = "Win11Desktop"
	add_child(desktop_layer)
	desktop_root = Control.new()
	desktop_root.name = "DesktopRoot"
	desktop_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	desktop_root.position = Vector2.ZERO
	desktop_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desktop_layer.add_child(desktop_root)
	_update_desktop_ui_scale()

	desktop_bg = TextureRect.new()
	desktop_bg.name = "Wallpaper"
	desktop_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	desktop_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	desktop_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	desktop_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	desktop_root.add_child(desktop_bg)

	desktop_icons = Control.new()
	desktop_icons.name = "DesktopIcons"
	desktop_icons.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	desktop_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desktop_root.add_child(desktop_icons)

	_build_desktop_dock()
	_build_desktop_start_menu()
	_build_file_manager()
	_build_settings_panel()
	_build_file_dialogs()
	_load_desktop_settings()
	_refresh_desktop_icons()
	_refresh_settings_ui()
	_apply_desktop_theme()
	_build_refresh_progress(desktop_root, float(_desktop_dock_reserved()) + 16.0)
	call_deferred("_generate_missing_icons")


func _build_desktop_launchers() -> void:
	var box := HBoxContainer.new()
	box.name = "DesktopLaunchers"
	box.anchor_left = 1.0
	box.anchor_right = 1.0
	box.anchor_top = 0.0
	box.anchor_bottom = 0.0
	box.offset_left = -402
	box.offset_right = -18
	box.offset_top = 16
	box.offset_bottom = 68
	box.add_theme_constant_override("separation", 8)
	desktop_root.add_child(box)
	var win_btn := _make_desktop_launcher("Win", "icon_win.png")
	win_btn.tooltip_text = "展开魔方列表"
	win_btn.pressed.connect(_toggle_start_menu)
	box.add_child(win_btn)
	var files_btn := _make_desktop_launcher("文件管理", "icon_filemanager.png")
	files_btn.tooltip_text = "打开 res://C/ 文件资源管理器"
	files_btn.pressed.connect(_toggle_file_manager)
	box.add_child(files_btn)
	var settings_btn := _make_desktop_launcher("设置", "icon_settings.png")
	settings_btn.tooltip_text = "设置: 壁纸与主题"
	settings_btn.pressed.connect(_toggle_settings)
	box.add_child(settings_btn)


func _make_desktop_launcher(text: String, icon_name: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(122, 50)
	b.add_theme_font_size_override("font_size", 17)
	b.icon = _get_cached_icon(icon_name)
	if b.icon != null:
		b.expand_icon = true
	return b


func _ensure_icon_cache() -> void:
	DirAccess.make_dir_recursive_absolute(ICON_CACHE_DIR)
	if not _ui_texture_exists(ICON_CACHE_DIR + "/icon_trash.png"):
		_make_fallback_icon(ICON_CACHE_DIR + "/icon_trash.png", "trash")
	var images: Array = []
	for n in DirAccess.get_files_at(ICON_CACHE_DIR):
		var image_name := str(n)
		if image_name.ends_with(".import"):
			image_name = image_name.substr(0, image_name.length() - 7)
		var low := image_name.to_lower()
		if low.ends_with(".png") or low.ends_with(".jpg") or low.ends_with(".jpeg") \
				or low.ends_with(".webp") or low.ends_with(".svg") or low.ends_with(".bmp"):
			if not images.has(image_name) and _ui_texture_exists(ICON_CACHE_DIR + "/" + image_name):
				images.append(image_name)
	var has_icon := false
	var has_wall := false
	for n in images:
		if str(n).begins_with("icon_"):
			has_icon = true
		elif str(n).begins_with("wallpaper_"):
			has_wall = true
	if not has_icon:
		_make_fallback_icon(ICON_CACHE_DIR + "/icon_puzzle.png", "puzzle")
		_make_fallback_icon(ICON_CACHE_DIR + "/icon_win.png", "win")
		_make_fallback_icon(ICON_CACHE_DIR + "/icon_filemanager.png", "file")
		_make_fallback_icon(ICON_CACHE_DIR + "/icon_settings.png", "settings")
	if not has_wall:
		_make_fallback_wallpaper("wallpaper_pink.png", Color(0.16, 0.04, 0.13),
				Color(0.46, 0.10, 0.32), Color(0.55, 0.14, 0.38))
		_make_fallback_wallpaper("wallpaper_blue.png", Color(0.02, 0.09, 0.20),
				Color(0.05, 0.36, 0.66), Color(0.12, 0.35, 0.62))
		_make_fallback_wallpaper("wallpaper_black.png", Color(0.015, 0.015, 0.03),
				Color(0.07, 0.07, 0.11), Color(0.20, 0.14, 0.33))
		_make_fallback_wallpaper("wallpaper_white.png", Color(0.88, 0.91, 0.97),
				Color(0.98, 0.99, 1.0), Color(0.52, 0.64, 0.86))


func _make_fallback_icon(path: String, kind: String) -> void:
	if _ui_texture_exists(path):
		return
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.22, 0.10, 0.26, 1.0))
	for y in range(8, 56):
		for x in range(8, 56):
			img.set_pixel(x, y, Color(0.95, 0.35, 0.62, 1.0) if kind == "puzzle" \
				else Color(0.45, 0.72, 1.0, 1.0))
	img.save_png(path)


func _make_fallback_wallpaper(file_name: String, top_c: Color, bot_c: Color, glow: Color) -> void:
	var path := ICON_CACHE_DIR + "/" + file_name
	if _ui_texture_exists(path):
		return
	var w := 480
	var h := 270
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		var t := float(y) / float(h - 1)
		var base := top_c.lerp(bot_c, t)
		for x in w:
			var u := float(x) / float(w - 1)
			var dx := u - 0.55
			var dy := float(y) / float(h - 1) - 0.43
			var g := maxf(0.0, 1.0 - sqrt(dx * dx + dy * dy * 2.2) * 1.8)
			img.set_pixel(x, y, base.lerp(glow, g * 0.32).clamp())
	img.save_png(path)


func _ui_texture_exists(path: String) -> bool:
	if path.is_empty():
		return false
	return ResourceLoader.exists(path) or FileAccess.file_exists(path)


func _load_ui_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if ResourceLoader.exists(path):
		var res = ResourceLoader.load(path)
		if res is Texture2D:
			return res
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null:
			return ImageTexture.create_from_image(img)
	return null


func _get_cached_icon(file_name: String) -> Texture2D:
	if icon_texture_cache.has(file_name):
		return icon_texture_cache[file_name]
	var path := ICON_CACHE_DIR + "/" + file_name
	var tex: Texture2D = _load_ui_texture(path)
	icon_texture_cache[file_name] = tex
	return tex


func _desktop_palette() -> Dictionary:
	match desktop_theme:
		"win11":
			return {
				"panel": Color(0.055, 0.07, 0.105, 0.88),
				"border": Color(1.0, 1.0, 1.0, 0.14),
				"text": Color(0.955, 0.97, 1.0),
				"muted": Color(0.69, 0.76, 0.90),
				"button": Color(1.0, 1.0, 1.0, 0.035),
				"hover": Color(1.0, 1.0, 1.0, 0.13),
				"accent": Color(0.28, 0.62, 1.0),
				"icon_bg": Color(1.0, 1.0, 1.0, 0.06),
			}
		"blue":
			return {
				"panel": Color(0.02, 0.055, 0.105, 0.95),
				"border": Color(0.10, 0.72, 0.95, 0.72),
				"text": Color(0.86, 0.97, 1.0),
				"muted": Color(0.47, 0.73, 0.88),
				"button": Color(0.04, 0.13, 0.22, 0.86),
				"hover": Color(0.06, 0.29, 0.42, 0.96),
				"accent": Color(0.0, 0.78, 0.96),
				"icon_bg": Color(0.03, 0.15, 0.23, 0.78),
			}
		"black":
			return {
				"panel": Color(0.045, 0.045, 0.05, 0.97),
				"border": Color(0.34, 0.34, 0.37, 0.9),
				"text": Color(0.95, 0.95, 0.95),
				"muted": Color(0.62, 0.62, 0.65),
				"button": Color(0.095, 0.095, 0.105, 0.94),
				"hover": Color(0.19, 0.19, 0.21, 1.0),
				"accent": Color(0.90, 0.90, 0.92),
				"icon_bg": Color(0.12, 0.12, 0.13, 0.65),
			}
		"white":
			return {
				"panel": Color(0.985, 0.985, 0.985, 0.975),
				"border": Color(0.73, 0.73, 0.76, 1.0),
				"text": Color(0.11, 0.11, 0.13),
				"muted": Color(0.45, 0.45, 0.49),
				"button": Color(0.94, 0.94, 0.94, 0.99),
				"hover": Color(0.86, 0.86, 0.87, 1.0),
				"accent": Color(0.10, 0.10, 0.12),
				"icon_bg": Color(0.90, 0.90, 0.92, 0.65),
			}
		_:
			return {
				"panel": Color(1.0, 0.974, 0.988, 0.96),
				"border": Color(1.0, 0.69, 0.83, 0.98),
				"text": Color(0.36, 0.18, 0.30),
				"muted": Color(0.63, 0.40, 0.54),
				"button": Color(1.0, 0.925, 0.955, 0.97),
				"hover": Color(1.0, 0.80, 0.89, 1.0),
				"accent": Color(1.0, 0.36, 0.62),
				"icon_bg": Color(1.0, 0.88, 0.94, 0.72),
			}


func _theme_design() -> Dictionary:
	match desktop_theme:
		"blue":
			return {
				"cardless_icons": false, "panel_radius": 8, "button_radius": 4,
				"panel_border_width": 1, "button_border_width": 1,
				"dock": {"full": true, "height": 62, "bottom": 0, "width": 0, "radius": 0,
					"bg": Color(0.018, 0.045, 0.085, 0.95), "border": Color(0.0, 0.78, 1.0, 0.85),
					"border_width": 2, "margin": 8},
			}
		"pink":
			return {
				"cardless_icons": false, "panel_radius": 22, "button_radius": 14,
				"panel_border_width": 2, "button_border_width": 1,
				"dock": {"full": false, "height": 72, "bottom": 10, "width": 700, "radius": 32,
					"bg": Color(1.0, 0.87, 0.93, 0.96), "border": Color(1.0, 1.0, 1.0, 0.98),
					"border_width": 2, "margin": 12},
			}
		"black":
			return {
				"cardless_icons": true, "panel_radius": 4, "button_radius": 4,
				"panel_border_width": 1, "button_border_width": 1,
				"dock": {"full": true, "height": 58, "bottom": 0, "width": 0, "radius": 0,
					"bg": Color(0.025, 0.025, 0.03, 0.96), "border": Color(1.0, 1.0, 1.0, 0.20),
					"border_width": 1, "margin": 6},
			}
		"white":
			return {
				"cardless_icons": true, "panel_radius": 4, "button_radius": 4,
				"panel_border_width": 1, "button_border_width": 1,
				"dock": {"full": true, "height": 58, "bottom": 0, "width": 0, "radius": 0,
					"bg": Color(0.965, 0.965, 0.97, 0.95), "border": Color(0.0, 0.0, 0.0, 0.14),
					"border_width": 1, "margin": 6},
			}
		_:
			return {
				"cardless_icons": true, "panel_radius": 16, "button_radius": 10,
				"panel_border_width": 1, "button_border_width": 1,
				"dock": {"full": true, "height": 66, "bottom": 0, "width": 0, "radius": 0,
					"bg": Color(0.04, 0.05, 0.08, 0.86), "border": Color(1.0, 1.0, 1.0, 0.12),
					"border_width": 1, "margin": 8},
			}


func _desktop_dock_reserved() -> float:
	var dd: Dictionary = _theme_design()["dock"]
	return float(dd["height"]) + float(dd["bottom"])


func _apply_theme_dock_layout() -> void:
	if desktop_dock == null:
		return
	var dd: Dictionary = _theme_design()["dock"]
	var is_full := bool(dd.get("full", true))
	desktop_dock.anchor_left = 0.0 if is_full else 0.5
	desktop_dock.anchor_right = 1.0 if is_full else 0.5
	desktop_dock.anchor_top = 1.0
	desktop_dock.anchor_bottom = 1.0
	if is_full:
		desktop_dock.offset_left = 0
		desktop_dock.offset_right = 0
	else:
		var half_w := int(dd.get("width", 700)) / 2
		desktop_dock.offset_left = -half_w
		desktop_dock.offset_right = half_w
	var bottom_margin := int(dd.get("bottom", 0))
	desktop_dock.offset_top = -int(dd.get("height", 66)) - bottom_margin
	desktop_dock.offset_bottom = -bottom_margin
	# 开始菜单始终悬浮在任务栏上方。
	if puzzle_list_panel != null:
		var bottom_off := -(_desktop_dock_reserved() + 8.0)
		puzzle_list_panel.offset_bottom = int(round(bottom_off))
		puzzle_list_panel.offset_top = int(round(bottom_off - 540.0))
	if desktop_toast != null and is_instance_valid(desktop_toast) and desktop_toast.visible:
		_layout_desktop_toast()


func _apply_theme_control(c: Node) -> void:
	var pal := _desktop_palette()
	var design := _theme_design()
	if c is PanelContainer:
		var sb := StyleBoxFlat.new()
		if c == desktop_dock:
			var dd: Dictionary = design["dock"]
			sb.bg_color = dd["bg"]
			sb.border_color = dd["border"]
			sb.set_border_width_all(int(dd["border_width"]))
			sb.set_corner_radius_all(int(dd["radius"]))
			sb.set_content_margin_all(int(dd["margin"]))
		else:
			sb.bg_color = pal["panel"]
			sb.border_color = pal["border"]
			sb.set_border_width_all(int(design["panel_border_width"]))
			sb.set_corner_radius_all(int(design["panel_radius"]))
			sb.set_content_margin_all(14)
		sb.shadow_size = 0
		(c as PanelContainer).add_theme_stylebox_override("panel", sb)
	elif c is Button:
		var b := c as Button
		b.add_theme_color_override("font_color", pal["text"])
		b.add_theme_color_override("font_hover_color", pal["text"])
		b.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
		b.add_theme_color_override("font_focus_color", pal["text"])
		var n := StyleBoxFlat.new()
		n.bg_color = pal["button"]
		n.border_color = pal["border"]
		n.set_border_width_all(1)
		n.set_corner_radius_all(int(design["button_radius"]))
		n.set_content_margin_all(6)
		n.shadow_size = 0
		var h := StyleBoxFlat.new()
		h.bg_color = pal["hover"]
		h.border_color = pal["accent"]
		h.set_border_width_all(1)
		h.set_corner_radius_all(int(design["button_radius"]))
		h.set_content_margin_all(6)
		h.shadow_size = 0
		var p := StyleBoxFlat.new()
		p.bg_color = pal["accent"]
		p.border_color = pal["accent"]
		p.set_border_width_all(1)
		p.set_corner_radius_all(int(design["button_radius"]))
		p.set_content_margin_all(6)
		p.shadow_size = 0
		b.add_theme_stylebox_override("normal", n)
		b.add_theme_stylebox_override("hover", h)
		b.add_theme_stylebox_override("pressed", p)
	elif c is LineEdit:
		var le := c as LineEdit
		le.add_theme_color_override("font_color", pal["text"])
		le.add_theme_color_override("caret_color", pal["accent"])
		le.add_theme_color_override("font_placeholder_color", pal["muted"])
		var ln := StyleBoxFlat.new()
		ln.bg_color = pal["button"]
		ln.border_color = pal["border"]
		ln.set_border_width_all(1)
		ln.set_corner_radius_all(int(design["button_radius"]))
		ln.set_content_margin_all(6)
		ln.shadow_size = 0
		var lf := StyleBoxFlat.new()
		lf.bg_color = pal["hover"]
		lf.border_color = pal["accent"]
		lf.set_border_width_all(2)
		lf.set_corner_radius_all(int(design["button_radius"]))
		lf.set_content_margin_all(6)
		lf.shadow_size = 0
		le.add_theme_stylebox_override("normal", ln)
		le.add_theme_stylebox_override("focus", lf)
	elif c is Label:
		(c as Label).add_theme_color_override("font_color", pal["text"])
	elif c is ColorRect and c.name == "DockSeparator":
		var mc: Color = pal["muted"]
		(c as ColorRect).color = Color(mc.r, mc.g, mc.b, 0.45)
	for sub in c.get_children():
		_apply_theme_control(sub)


func _apply_desktop_theme() -> void:
	if desktop_root == null:
		return
	# 默认壁纸跟随主题; 用户选择的非内置壁纸保留。
	if desktop_wallpaper_path.is_empty() \
			or desktop_wallpaper_path.get_file().begins_with("wallpaper_"):
		var candidate := ICON_CACHE_DIR + "/wallpaper_" + desktop_theme + ".png"
		if _ui_texture_exists(candidate):
			desktop_wallpaper_path = candidate
	_apply_wallpaper()
	_apply_theme_dock_layout()
	_apply_theme_control(desktop_root)
	if desktop_icons != null:
		for icon in desktop_icons.get_children():
			if icon.has_method("set_look"):
				var pal := _desktop_palette()
				if bool(_theme_design()["cardless_icons"]):
					icon.set_look(Color(1, 1, 1, 0.0), pal["hover"],
						Color(1, 1, 1, 0.0), pal["text"])
				else:
					icon.set_look(pal["button"], pal["hover"], pal["border"], pal["text"])
	if dock_task_box != null:
		_refresh_dock_tasks()
	_refresh_settings_ui()
	_save_desktop_settings()


func _apply_wallpaper() -> void:
	if desktop_bg == null:
		return
	if desktop_wallpaper_path.is_empty() or not _ui_texture_exists(desktop_wallpaper_path):
		desktop_wallpaper_path = _default_wallpaper_for_theme()
	if _ui_texture_exists(desktop_wallpaper_path):
		desktop_bg.texture = _load_ui_texture(desktop_wallpaper_path)
		if desktop_bg.texture != null:
			return
	desktop_bg.texture = null


func _default_wallpaper_for_theme() -> String:
	var candidate := ICON_CACHE_DIR + "/wallpaper_" + desktop_theme + ".png"
	if _ui_texture_exists(candidate):
		return candidate
	var names: Array = _wallpaper_files()
	if not names.is_empty():
		return ICON_CACHE_DIR + "/" + str(names[0])
	return ""


func _wallpaper_files() -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(ICON_CACHE_DIR):
		return out
	for n in DirAccess.get_files_at(ICON_CACHE_DIR):
		var image_name := str(n)
		if image_name.ends_with(".import"):
			image_name = image_name.substr(0, image_name.length() - 7)
		var low := image_name.to_lower()
		if low.begins_with("icon_"):
			continue
		if low.ends_with(".png") or low.ends_with(".jpg") or low.ends_with(".jpeg") \
				or low.ends_with(".webp") or low.ends_with(".svg"):
			if not out.has(image_name) and _ui_texture_exists(ICON_CACHE_DIR + "/" + image_name):
				out.append(image_name)
	out.sort()
	return out


func _open_wallpaper_import_dialog() -> void:
	if wallpaper_import_dialog == null:
		return
	var pics := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if not pics.is_empty() and DirAccess.dir_exists_absolute(pics):
		wallpaper_import_dialog.current_dir = pics
	else:
		wallpaper_import_dialog.current_dir = ProjectSettings.globalize_path(
			PuzzleDefinitions.DESKTOP_DIR)
	wallpaper_import_dialog.popup_centered_ratio(0.7)


func _open_step_model_import_dialog() -> void:
	if step_model_import_dialog == null:
		return
	step_model_import_dialog.popup_centered_ratio(0.65)


func _on_step_model_import_selected(path: String) -> void:
	var ext := path.get_extension().to_lower()
	if not (ext in ["stp", "step"]):
		_show_message("仅支持 STP / STEP 模型文件。")
		return
	if not FileAccess.file_exists(path):
		_show_message("找不到要导入的模型文件:\n" + path)
		return
	var parsed := StepGeometry.parse_file(path)
	if parsed.has("error"):
		settings_step_model_label.text = "导入失败: " + str(parsed.get("error", ""))
		_show_message("STP 几何解析失败: \n" + str(parsed.get("error", "")))
		return
	var xml := StepGeometry.to_figure_xml(parsed)
	if xml.is_empty():
		settings_step_model_label.text = "导入失败: 没有可导出的几何。"
		_show_message("STP 中没有可导出的平面多边形几何。")
		return
	var fig_dir := ProjectSettings.globalize_path(PuzzleDefinitions.XML_DIR + "/Figures")
	DirAccess.make_dir_recursive_absolute(fig_dir)
	var stem := path.get_file().get_basename().validate_filename()
	if stem.is_empty():
		stem = "step_model"
	var out_path := PuzzleDefinitions.XML_DIR + "/Figures/" + stem + ".xml"
	var serial := 2
	while FileAccess.file_exists(out_path):
		out_path = PuzzleDefinitions.XML_DIR + "/Figures/%s_%d.xml" % [stem, serial]
		serial += 1
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		settings_step_model_label.text = "导入失败: 无法写入 Figures 目录。"
		_show_message("无法写入几何文件:\n" + out_path)
		return
	f.store_string(xml)
	f.close()
	var stats := StepGeometry.geometry_stats(parsed)
	settings_step_model_label.text = "最近导入: %s\n%d 个顶点 / %d 个三角面\n保存到: %s" % [
		out_path.get_file(), int(stats.get("vertices", 0)), int(stats.get("triangles", 0)), out_path]
	_show_message("STP 模型已导入: \n" + out_path)


func _on_wallpaper_import_selected(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var ext := path.get_extension().to_lower()
	if not (ext in ["png", "jpg", "jpeg", "webp", "bmp"]):
		_show_message("仅支持 PNG, JPG, JPEG, WebP, BMP 图片作为壁纸。")
		return
	var data := FileAccess.get_file_as_bytes(path)
	if data.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(ICON_CACHE_DIR)
	var stem := path.get_file().get_basename().validate_filename()
	if stem.is_empty():
		stem = "wallpaper"
	var dest := ICON_CACHE_DIR + "/custom_" + stem + "." + ext
	var serial := 1
	while FileAccess.file_exists(dest) and FileAccess.get_file_as_bytes(dest) != data:
		dest = ICON_CACHE_DIR + "/custom_" + stem + "_" + str(serial) + "." + ext
		serial += 1
	var fw := FileAccess.open(dest, FileAccess.WRITE)
	if fw == null:
		_show_message("无法保存导入的壁纸。")
		return
	fw.store_buffer(data)
	fw.close()
	_refresh_settings_ui()
	_set_desktop_wallpaper(dest)


func _load_desktop_settings() -> void:
	var cfg := ConfigFile.new()
	desktop_theme = "win11"
	desktop_wallpaper_path = ""
	tracking_font_choice = "builtin:Segoe Print"
	ui_font_scale = 1.0
	current_language_code = "cn"
	saf_folder_uri = ""
	saf_folder_name = ""
	saf_folder_enabled = false
	saf_folder_pending_enable = false
	tracking_font = null
	if cfg.load(DESKTOP_SETTINGS_FILE) == OK:
		var t := str(cfg.get_value("desktop", "theme", "win11"))
		if t in ["win11", "pink", "blue", "black", "white"]:
			desktop_theme = t
		var w := str(cfg.get_value("desktop", "wallpaper", ""))
		if not w.is_empty():
			if not w.begins_with("res://"):
				w = ICON_CACHE_DIR + "/" + w
			if _ui_texture_exists(w):
				desktop_wallpaper_path = w
		var saved_positions = cfg.get_value("icon_positions", "positions", {})
		if saved_positions is Dictionary:
			desktop_icon_positions = saved_positions
		desktop_grid_cols = clampi(int(cfg.get_value("desktop", "grid_cols", 6)), 4, 10)
		desktop_grid_rows = clampi(int(cfg.get_value("desktop", "grid_rows", 4)), 3, 8)
		# 外观升级: HyperDroid / Win11 风格优先，旧配置首次迁移到 Win11 主题。
		if int(cfg.get_value("desktop", "style_version", 0)) < 2:
			desktop_theme = "win11"
			var win_wall := ICON_CACHE_DIR + "/wallpaper_win11.png"
			if _ui_texture_exists(win_wall):
				desktop_wallpaper_path = win_wall
		var saved_font := str(cfg.get_value("desktop", "tracking_font", tracking_font_choice))
		if not saved_font.is_empty():
			tracking_font_choice = saved_font
		ui_font_scale = clampf(float(cfg.get_value("desktop", "ui_font_size", 1.0)), 0.8, 1.5)
		var saved_language := str(cfg.get_value("desktop", "language", current_language_code))
		if not saved_language.is_empty():
			current_language_code = saved_language
		if current_language_code != _active_language_code:
			_apply_language(current_language_code, false)
		var saved_saf_uri := str(cfg.get_value("desktop", "saf_folder_uri", ""))
		if saved_saf_uri.begins_with("content://"):
			saf_folder_uri = saved_saf_uri
			saf_folder_name = str(cfg.get_value("desktop", "saf_folder_name", "手机文件夹"))
			saf_folder_enabled = bool(cfg.get_value("desktop", "saf_folder_enabled", false))
	if saf_folder_uri.is_empty():
		saf_folder_enabled = false
	if desktop_wallpaper_path.is_empty():
		var candidate := ICON_CACHE_DIR + "/wallpaper_" + desktop_theme + ".png"
		if _ui_texture_exists(candidate):
			desktop_wallpaper_path = candidate
		else:
			desktop_wallpaper_path = _default_wallpaper_for_theme()
	_apply_wallpaper()


func _save_desktop_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("desktop", "theme", desktop_theme)
	cfg.set_value("desktop", "wallpaper", desktop_wallpaper_path.get_file())
	cfg.set_value("desktop", "grid_cols", desktop_grid_cols)
	cfg.set_value("desktop", "grid_rows", desktop_grid_rows)
	cfg.set_value("desktop", "style_version", 2)
	cfg.set_value("desktop", "tracking_font", tracking_font_choice)
	cfg.set_value("desktop", "ui_font_size", ui_font_scale)
	cfg.set_value("desktop", "language", current_language_code)
	cfg.set_value("desktop", "saf_folder_uri", saf_folder_uri)
	cfg.set_value("desktop", "saf_folder_name", saf_folder_name)
	cfg.set_value("desktop", "saf_folder_enabled", saf_folder_enabled)
	cfg.set_value("icon_positions", "positions", desktop_icon_positions)
	cfg.save(DESKTOP_SETTINGS_FILE)


func _set_desktop_theme(theme_name: String) -> void:
	if not (theme_name in ["win11", "pink", "blue", "black", "white"]):
		return
	desktop_theme = theme_name
	# 主动切换主题时使用该主题的完整风格壁纸; 导入的自定义壁纸仍可在壁纸列表中选择。
	var theme_wall := ICON_CACHE_DIR + "/wallpaper_" + theme_name + ".png"
	if _ui_texture_exists(theme_wall):
		desktop_wallpaper_path = theme_wall
	_apply_desktop_theme()
	_refresh_desktop_icons()


func _set_desktop_wallpaper(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	desktop_wallpaper_path = path
	_apply_wallpaper()
	_refresh_settings_ui()
	_save_desktop_settings()


func _on_grid_cols_selected(index: int) -> void:
	desktop_grid_cols = clampi(index + 4, 4, 10)
	_apply_desktop_grid_change()


func _on_grid_rows_selected(index: int) -> void:
	desktop_grid_rows = clampi(index + 3, 3, 8)
	_apply_desktop_grid_change()


func _apply_desktop_grid_change() -> void:
	if desktop_shell_active:
		_refresh_desktop_icons()
	_refresh_settings_ui()
	_save_desktop_settings()


func _build_settings_panel() -> void:
	settings_panel = PanelContainer.new()
	settings_panel.name = "SettingsPanel"
	settings_panel.visible = false
	settings_panel.anchor_left = 0.5
	settings_panel.anchor_right = 0.5
	settings_panel.anchor_top = 0.5
	settings_panel.anchor_bottom = 0.5
	settings_panel.offset_left = -430
	settings_panel.offset_right = 430
	settings_panel.offset_top = -320
	settings_panel.offset_bottom = 330
	desktop_root.add_child(settings_panel)
	var settings_scroll := ScrollContainer.new()
	settings_scroll.name = "SettingsScroll"
	settings_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	settings_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	settings_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	settings_panel.add_child(settings_scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_scroll.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "设置"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	head.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "关闭"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(_close_settings)
	head.add_child(close_btn)
	var language_title := Label.new()
	language_title.text = "语言"
	language_title.add_theme_font_size_override("font_size", 17)
	box.add_child(language_title)
	settings_language_option = OptionButton.new()
	settings_language_option.name = "LanguageOption"
	settings_language_option.focus_mode = Control.FOCUS_NONE
	settings_language_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_language_option.item_selected.connect(_on_language_selected)
	var language_row := HBoxContainer.new()
	language_row.add_theme_constant_override("separation", 6)
	box.add_child(language_row)
	settings_language_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	language_row.add_child(settings_language_option)
	var import_language_btn := Button.new()
	import_language_btn.text = "导入语言"
	import_language_btn.focus_mode = Control.FOCUS_NONE
	import_language_btn.tooltip_text = "导入 lang.xx.cfg 语言配置文件"
	import_language_btn.pressed.connect(_open_language_import_dialog)
	language_row.add_child(import_language_btn)
	var theme_title := Label.new()
	theme_title.text = "主题"
	theme_title.add_theme_font_size_override("font_size", 17)
	box.add_child(theme_title)
	var theme_row := HBoxContainer.new()
	theme_row.add_theme_constant_override("separation", 8)
	box.add_child(theme_row)
	for item in [["win11", "HyperDroid(默认)"], ["blue", "蓝色"], ["pink", "粉色"],
			["black", "黑色"], ["white", "白色"]]:
		var tb := Button.new()
		tb.text = str(item[1])
		tb.focus_mode = Control.FOCUS_NONE
		tb.toggle_mode = true
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 38)
		tb.pressed.connect(_set_desktop_theme.bind(str(item[0])))
		theme_row.add_child(tb)
		settings_theme_buttons[str(item[0])] = tb
	var grid_title := Label.new()
	grid_title.text = "桌面图标网格"
	grid_title.add_theme_font_size_override("font_size", 17)
	box.add_child(grid_title)
	var grid_row := HBoxContainer.new()
	grid_row.add_theme_constant_override("separation", 8)
	box.add_child(grid_row)
	var cols_label := Label.new()
	cols_label.text = "列数"
	grid_row.add_child(cols_label)
	grid_cols_option = OptionButton.new()
	grid_cols_option.focus_mode = Control.FOCUS_NONE
	grid_cols_option.custom_minimum_size = Vector2(104, 34)
	for n in range(4, 11):
		grid_cols_option.add_item(str(n) + " 列")
	grid_cols_option.item_selected.connect(_on_grid_cols_selected)
	grid_row.add_child(grid_cols_option)
	var rows_label := Label.new()
	rows_label.text = "行数"
	grid_row.add_child(rows_label)
	grid_rows_option = OptionButton.new()
	grid_rows_option.focus_mode = Control.FOCUS_NONE
	grid_rows_option.custom_minimum_size = Vector2(104, 34)
	for n in range(3, 9):
		grid_rows_option.add_item(str(n) + " 行")
	grid_rows_option.item_selected.connect(_on_grid_rows_selected)
	grid_row.add_child(grid_rows_option)
	var grid_hint := Label.new()
	grid_hint.text = "默认 6 × 4"
	grid_hint.add_theme_font_size_override("font_size", 13)
	grid_row.add_child(grid_hint)
	var font_head := HBoxContainer.new()
	font_head.add_theme_constant_override("separation", 8)
	box.add_child(font_head)
	var font_title := Label.new()
	font_title.text = "追踪数字字体"
	font_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	font_title.add_theme_font_size_override("font_size", 17)
	font_head.add_child(font_title)
	var import_font_btn := Button.new()
	import_font_btn.text = "导入字体"
	import_font_btn.focus_mode = Control.FOCUS_NONE
	import_font_btn.custom_minimum_size = Vector2(126, 34)
	import_font_btn.tooltip_text = "导入 TTF / OTF / WOFF / WOFF2 字体用于追踪编号"
	import_font_btn.pressed.connect(_open_font_import_dialog)
	font_head.add_child(import_font_btn)
	var font_row := HBoxContainer.new()
	font_row.add_theme_constant_override("separation", 8)
	box.add_child(font_row)
	settings_font_option = OptionButton.new()
	settings_font_option.focus_mode = Control.FOCUS_NONE
	settings_font_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_font_option.fit_to_longest_item = false
	settings_font_option.clip_text = true
	settings_font_option.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	settings_font_option.item_selected.connect(_on_settings_font_selected)
	font_row.add_child(settings_font_option)
	settings_font_preview_label = Label.new()
	settings_font_preview_label.text = "123456789"
	settings_font_preview_label.custom_minimum_size = Vector2(210, 0)
	settings_font_preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_font_preview_label.add_theme_font_size_override("font_size", 24)
	settings_font_preview_label.clip_text = true
	settings_font_preview_label.tooltip_text = "当前追踪数字字体预览"
	font_row.add_child(settings_font_preview_label)
	var font_size_row := HBoxContainer.new()
	font_size_row.add_theme_constant_override("separation", 8)
	box.add_child(font_size_row)
	var font_size_title := Label.new()
	font_size_title.text = "全局字体大小"
	font_size_title.custom_minimum_size = Vector2(118, 0)
	font_size_title.add_theme_font_size_override("font_size", 15)
	font_size_row.add_child(font_size_title)
	settings_font_size_slider = HSlider.new()
	settings_font_size_slider.min_value = 0.8
	settings_font_size_slider.max_value = 1.5
	settings_font_size_slider.step = 0.05
	settings_font_size_slider.value = ui_font_scale
	settings_font_size_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_font_size_slider.focus_mode = Control.FOCUS_NONE
	settings_font_size_slider.value_changed.connect(_on_ui_font_size_changed)
	font_size_row.add_child(settings_font_size_slider)
	settings_font_size_label = Label.new()
	settings_font_size_label.text = "%d%%" % roundi(ui_font_scale * 100.0)
	settings_font_size_label.custom_minimum_size = Vector2(58, 0)
	settings_font_size_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	settings_font_size_label.add_theme_font_size_override("font_size", 14)
	font_size_row.add_child(settings_font_size_label)
	var model_head := HBoxContainer.new()
	model_head.add_theme_constant_override("separation", 8)
	box.add_child(model_head)
	var model_title := Label.new()
	model_title.text = "模型文件"
	model_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	model_title.add_theme_font_size_override("font_size", 17)
	model_head.add_child(model_title)
	var import_model_btn := Button.new()
	import_model_btn.text = "导入模型"
	import_model_btn.focus_mode = Control.FOCUS_NONE
	import_model_btn.custom_minimum_size = Vector2(126, 34)
	import_model_btn.tooltip_text = "导入 STEP / STP 文件，提取几何和面颜色并导出到 Figures"
	import_model_btn.pressed.connect(_open_step_model_import_dialog)
	model_head.add_child(import_model_btn)
	settings_step_model_label = Label.new()
	settings_step_model_label.text = "STP 几何模型将保存到 res://C/Program Files/Figures/"
	settings_step_model_label.add_theme_font_size_override("font_size", 13)
	settings_step_model_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	box.add_child(settings_step_model_label)
	var wall_head := HBoxContainer.new()
	wall_head.add_theme_constant_override("separation", 8)
	box.add_child(wall_head)
	var wall_title := Label.new()
	wall_title.text = "桌面壁纸"
	wall_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wall_title.add_theme_font_size_override("font_size", 17)
	wall_head.add_child(wall_title)
	var import_wall_btn := Button.new()
	import_wall_btn.text = "＋ 导入壁纸"
	import_wall_btn.focus_mode = Control.FOCUS_NONE
	import_wall_btn.custom_minimum_size = Vector2(126, 34)
	import_wall_btn.pressed.connect(_open_wallpaper_import_dialog)
	wall_head.add_child(import_wall_btn)
	settings_wallpaper_label = Label.new()
	settings_wallpaper_label.add_theme_font_size_override("font_size", 14)
	settings_wallpaper_label.clip_text = true
	box.add_child(settings_wallpaper_label)
	settings_wallpaper_list = VBoxContainer.new()
	settings_wallpaper_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_wallpaper_list.add_theme_constant_override("separation", 6)
	box.add_child(settings_wallpaper_list)
	var hint := Label.new()
	hint.text = "图标与壁纸文件夹: res://C/User/Administrator/AppData/Local/IconCache/"
	hint.add_theme_font_size_override("font_size", 13)
	box.add_child(hint)
	var interop_title := Label.new()
	interop_title.text = "手机互通"
	interop_title.add_theme_font_size_override("font_size", 17)
	box.add_child(interop_title)
	settings_interop_check = CheckButton.new()
	settings_interop_check.name = "InteropCheck"
	settings_interop_check.text = "开启互通"
	settings_interop_check.focus_mode = Control.FOCUS_NONE
	settings_interop_check.tooltip_text = "开启后申请系统文件夹授权，开启手机文件夹互通"
	settings_interop_check.toggled.connect(_on_saf_interop_toggled)
	box.add_child(settings_interop_check)
	settings_interop_hint = Label.new()
	settings_interop_hint.text = "开启后会申请系统文件夹授权，在文件管理器中访问手机公共文件夹。"
	settings_interop_hint.add_theme_font_size_override("font_size", 13)
	settings_interop_hint.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	box.add_child(settings_interop_hint)
	if not OS.has_feature("mobile"):
		var desktop_interop_btn := Button.new()
		desktop_interop_btn.text = "互通文件夹"
		desktop_interop_btn.focus_mode = Control.FOCUS_NONE
		desktop_interop_btn.pressed.connect(_on_desktop_open_interop_folder)
		box.add_child(desktop_interop_btn)
	wallpaper_import_dialog = FileDialog.new()
	wallpaper_import_dialog.title = "导入桌面壁纸"
	wallpaper_import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	wallpaper_import_dialog.access = FileDialog.ACCESS_FILESYSTEM
	wallpaper_import_dialog.filters = PackedStringArray([
		"*.png ; PNG 图片", "*.jpg, *.jpeg ; JPEG 图片",
		"*.webp ; WebP 图片", "*.bmp ; BMP 图片"])
	wallpaper_import_dialog.file_selected.connect(_on_wallpaper_import_selected)
	add_child(wallpaper_import_dialog)
	step_model_import_dialog = FileDialog.new()
	step_model_import_dialog.title = "导入 STP 模型"
	step_model_import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	step_model_import_dialog.access = FileDialog.ACCESS_FILESYSTEM
	step_model_import_dialog.filters = PackedStringArray([
		"*.stp, *.step ; STEP 模型文件"])
	step_model_import_dialog.use_native_dialog = not OS.has_feature("mobile")
	step_model_import_dialog.current_dir = ProjectSettings.globalize_path(PuzzleDefinitions.SHARED_DIR)
	step_model_import_dialog.file_selected.connect(_on_step_model_import_selected)
	add_child(step_model_import_dialog)
	font_import_dialog = FileDialog.new()
	font_import_dialog.title = "导入追踪字体"
	font_import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	font_import_dialog.access = FileDialog.ACCESS_FILESYSTEM
	font_import_dialog.filters = PackedStringArray([
		"*.ttf, *.otf, *.woff, *.woff2 ; 字体文件"])
	font_import_dialog.use_native_dialog = not OS.has_feature("mobile")
	font_import_dialog.current_dir = ProjectSettings.globalize_path(PuzzleDefinitions.SHARED_DIR)
	font_import_dialog.file_selected.connect(_on_font_import_selected)
	add_child(font_import_dialog)
	language_import_dialog = FileDialog.new()
	language_import_dialog.title = "导入语言配置"
	language_import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	language_import_dialog.access = FileDialog.ACCESS_FILESYSTEM
	language_import_dialog.use_native_dialog = true
	language_import_dialog.clear_filters()
	language_import_dialog.add_filter("*.cfg", "语言配置",
			"text/plain, application/octet-stream, text/cfg")
	language_import_dialog.add_filter("*.*", "所有文件", "*/*")
	language_import_dialog.current_dir = _mobile_external_start_dir(ProjectSettings.globalize_path(PuzzleDefinitions.SHARED_DIR))
	language_import_dialog.file_selected.connect(_on_language_import_selected)
	add_child(language_import_dialog)


func _open_language_import_dialog() -> void:
	if language_import_dialog != null:
		language_import_dialog.popup_centered_ratio(0.65)


func _on_language_import_selected(path: String) -> void:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		_show_message("无法读取语言配置文件。")
		return
	var cfg := ConfigFile.new()
	if cfg.parse(text) != OK:
		_show_message("无法解析语言配置文件。")
		return
	if cfg.get_section_keys("strings").is_empty():
		_show_message("语言配置文件缺少 [strings] 段。")
		return
	var display_name := _source_display_name(path)
	var code := str(cfg.get_value("meta", "code", "")).strip_edges()
	if code.is_empty():
		var low := display_name.to_lower()
		if low.begins_with("lang.") and low.ends_with(".cfg"):
			code = display_name.substr(5, display_name.length() - 9)
	if code.is_empty():
		_show_message("无法确定语言代码，请使用 lang.xx.cfg 文件名或在 [meta] code 中设置。")
		return
	var valid := RegEx.new()
	valid.compile("^[A-Za-z0-9_-]+$")
	if valid.search(code) == null:
		_show_message("语言代码只能包含字母, 数字, 下划线和连字符。")
		return
	if str(cfg.get_value("meta", "name", "")).strip_edges().is_empty():
		cfg.set_value("meta", "name", code)
	cfg.set_value("meta", "code", code)
	if str(cfg.get_value("meta", "locale", "")).is_empty():
		cfg.set_value("meta", "locale", code)
	DirAccess.make_dir_recursive_absolute(language_dir)
	var target := language_dir + "/lang." + code + ".cfg"
	if cfg.save(target) != OK:
		_show_message("无法保存语言配置文件。")
		return
	if code == current_language_code:
		_active_language_code = ""
	_apply_language(code)
	_save_desktop_settings()
	_show_desktop_toast("已导入语言: " + code, 2.8)


func _load_language_from_settings() -> void:
	var code := "cn"
	var cfg := ConfigFile.new()
	if cfg.load(DESKTOP_SETTINGS_FILE) == OK:
		code = str(cfg.get_value("desktop", "language", "cn"))
	_apply_language(code, false)


func _apply_language(code: String, refresh_ui: bool = true) -> bool:
	if code.is_empty():
		code = "cn"
	if _active_language_code == code and _active_language_translation != null:
		current_language_code = code
		_language_messages = _active_language_messages
		_language_phrase_keys = _language_messages.keys().filter(func(k): return str(k).length() >= 3)
		_language_phrase_keys.sort_custom(func(a, b): return str(a).length() > str(b).length())
		TranslationServer.set_locale(code)
		if refresh_ui:
			_refresh_language_dependent_ui()
		return true
	var path := language_dir + "/lang." + code + ".cfg"
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		if code != "cn":
			return _apply_language("cn", refresh_ui)
		return false
	var trans := Translation.new()
	trans.locale = code
	var msgs: Dictionary = {}
	for key in cfg.get_section_keys("strings"):
		var value := str(cfg.get_value("strings", key, key))
		trans.add_message(str(key), value)
		msgs[str(key)] = value
	if _active_language_translation != null:
		TranslationServer.remove_translation(_active_language_translation)
	TranslationServer.add_translation(trans)
	TranslationServer.set_locale(code)
	_active_language_translation = trans
	_active_language_code = code
	_active_language_messages = msgs
	_language_messages = _active_language_messages
	_language_phrase_keys = _language_messages.keys().filter(func(k): return str(k).length() >= 3)
	_language_phrase_keys.sort_custom(func(a, b): return str(a).length() > str(b).length())
	current_language_code = code
	if refresh_ui:
		_refresh_language_dependent_ui()
	return true


func _refresh_language_dependent_ui() -> void:
	_refresh_settings_ui()
	_rebuild_puzzle_buttons()
	_refresh_desktop_icons()
	if puzzle_list_panel != null and puzzle_list_panel.visible and start_search_edit != null:
		_filter_start_menu(start_search_edit.text)


func _available_language_codes() -> Array:
	var out: Array = []
	if DirAccess.dir_exists_absolute(language_dir):
		for file_name in DirAccess.get_files_at(language_dir):
			var name := str(file_name)
			if name.begins_with("lang.") and name.ends_with(".cfg"):
				var code := name.substr(5, name.length() - 9)
				if not code.is_empty() and not out.has(code):
					out.append(code)
	out.sort()
	if not out.has("cn"):
		out.push_front("cn")
	return out


func _refresh_language_option_ui() -> void:
	if settings_language_option == null:
		return
	settings_language_option.clear()
	var selected := 0
	for code_v in _available_language_codes():
		var code := str(code_v)
		var shown := code
		var cfg := ConfigFile.new()
		if cfg.load(language_dir + "/lang." + code + ".cfg") == OK:
			shown = str(cfg.get_value("meta", "name", code))
		var idx := settings_language_option.item_count
		settings_language_option.add_item(shown)
		settings_language_option.set_item_metadata(idx, code)
		if code == current_language_code:
			selected = idx
	settings_language_option.select(selected)


func _on_language_selected(index: int) -> void:
	if settings_language_option == null or index < 0:
		return
	var code := str(settings_language_option.get_item_metadata(index))
	if code == current_language_code:
		return
	if _apply_language(code, false):
		_save_desktop_settings()
		_refresh_language_dependent_ui()


func _refresh_settings_ui() -> void:
	if settings_wallpaper_label == null:
		return
	_refresh_settings_font_ui()
	_refresh_language_option_ui()
	_refresh_saf_interop_ui()
	if grid_cols_option != null:
		grid_cols_option.select(clampi(desktop_grid_cols - 4, 0,
			grid_cols_option.item_count - 1))
	if grid_rows_option != null:
		grid_rows_option.select(clampi(desktop_grid_rows - 3, 0,
			grid_rows_option.item_count - 1))
	settings_wallpaper_label.text = "当前壁纸: " + desktop_wallpaper_path.get_file()
	for key in settings_theme_buttons.keys():
		var tb = settings_theme_buttons[key]
		if is_instance_valid(tb):
			tb.button_pressed = str(key) == desktop_theme
			tb.modulate = Color.WHITE
	for c in settings_wallpaper_list.get_children():
		settings_wallpaper_list.remove_child(c)
		c.queue_free()
	for n in _wallpaper_files():
		var path := ICON_CACHE_DIR + "/" + str(n)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		settings_wallpaper_list.add_child(row)
		var preview := TextureRect.new()
		preview.custom_minimum_size = Vector2(112, 63)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		preview.texture = _load_ui_texture(path)
		row.add_child(preview)
		var b := Button.new()
		b.text = str(n).get_basename()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_set_desktop_wallpaper.bind(path))
		row.add_child(b)
		if str(n).begins_with("custom_"):
			var del_btn := Button.new()
			del_btn.text = ""
			del_btn.icon = _get_cached_icon("icon_trash.png")
			del_btn.expand_icon = true
			del_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			del_btn.custom_minimum_size = Vector2(44, 44)
			del_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			del_btn.focus_mode = Control.FOCUS_NONE
			del_btn.tooltip_text = "删除导入的壁纸"
			del_btn.add_theme_constant_override("icon_max_width", 24)
			del_btn.pressed.connect(_delete_imported_wallpaper.bind(path, str(n)))
			row.add_child(del_btn)
	_apply_theme_control(settings_wallpaper_list)
	if settings_panel != null:
		_apply_ui_font_scale_to_tree(settings_panel)


func _delete_imported_wallpaper(path: String, file_name: String) -> void:
	if not file_name.begins_with("custom_"):
		return
	if not path.begins_with(ICON_CACHE_DIR + "/"):
		return
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(abs_path)
	var import_sidecar := abs_path + ".import"
	if FileAccess.file_exists(import_sidecar):
		DirAccess.remove_absolute(import_sidecar)
	if desktop_wallpaper_path == path:
		desktop_wallpaper_path = ""
		var candidate := ICON_CACHE_DIR + "/wallpaper_" + desktop_theme + ".png"
		if _ui_texture_exists(candidate):
			desktop_wallpaper_path = candidate
		else:
			desktop_wallpaper_path = _default_wallpaper_for_theme()
		_apply_wallpaper()
	_refresh_settings_ui()
	_save_desktop_settings()


func _toggle_settings() -> void:
	if settings_panel == null:
		return
	if settings_panel.visible:
		_close_settings()
		return
	if puzzle_list_panel != null and puzzle_list_panel.visible:
		_set_start_menu_visible(false)
	if fm_panel != null and fm_panel.visible:
		fm_panel.visible = false
	_set_puzzle_windows_visible(false)
	_refresh_settings_ui()
	settings_panel.visible = true
	desktop_root.move_child(settings_panel, desktop_root.get_child_count() - 1)


func _close_settings() -> void:
	if settings_panel != null:
		settings_panel.visible = false
	_set_puzzle_windows_visible(true)


func _build_desktop_dock() -> void:
	desktop_dock = PanelContainer.new()
	desktop_dock.name = "Win11Dock"
	desktop_dock.anchor_left = 0.0
	desktop_dock.anchor_right = 1.0
	desktop_dock.anchor_top = 1.0
	desktop_dock.anchor_bottom = 1.0
	desktop_dock.offset_left = 0
	desktop_dock.offset_right = 0
	desktop_dock.offset_top = -66
	desktop_dock.offset_bottom = 0
	desktop_dock.add_theme_stylebox_override("panel", _desktop_dark_style(0))
	desktop_root.add_child(desktop_dock)
	var box := HBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	desktop_dock.add_child(box)

	var win_btn := _make_dock_button("Win · 魔方列表", "icon_win.png")
	win_btn.pressed.connect(_toggle_start_menu)
	box.add_child(win_btn)
	var files_btn := _make_dock_button("文件资源管理器", "icon_filemanager.png")
	files_btn.pressed.connect(_toggle_file_manager)
	box.add_child(files_btn)
	var settings_btn := _make_dock_button("设置", "icon_settings.png")
	settings_btn.pressed.connect(_toggle_settings)
	box.add_child(settings_btn)
	var trash_btn := _make_dock_button(
		"垃圾桶: 把魔方快捷方式拖到这里删除\n点击: 开启 / 关闭快捷删除模式", "icon_trash.png")
	trash_btn.toggle_mode = true
	trash_btn.toggled.connect(_on_dock_trash_toggled)
	box.add_child(trash_btn)
	dock_trash_button = trash_btn
	var clear_btn := Button.new()
	clear_btn.text = "清空桌面"
	clear_btn.icon = _get_cached_icon("icon_clear_desktop.png")
	clear_btn.expand_icon = false
	clear_btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	clear_btn.custom_minimum_size = Vector2(104, 46)
	clear_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	clear_btn.focus_mode = Control.FOCUS_NONE
	clear_btn.add_theme_font_size_override("font_size", 12)
	clear_btn.add_theme_constant_override("icon_max_width", 20)
	clear_btn.tooltip_text = "清空桌面: 删除桌面上的所有魔方快捷方式(不会删除魔方模型文件)"
	clear_btn.pressed.connect(_clear_desktop_shortcuts)
	clear_btn.visible = false
	box.add_child(clear_btn)
	dock_clear_button = clear_btn

	var sep := ColorRect.new()
	sep.name = "DockSeparator"
	sep.custom_minimum_size = Vector2(1, 28)
	sep.color = Color(1, 1, 1, 0.2)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(sep)
	dock_task_box = HBoxContainer.new()
	dock_task_box.add_theme_constant_override("separation", 2)
	box.add_child(dock_task_box)
	dock_clipboard_button = Button.new()
	dock_clipboard_button.focus_mode = Control.FOCUS_NONE
	dock_clipboard_button.custom_minimum_size = Vector2(150, 46)
	dock_clipboard_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dock_clipboard_button.clip_text = true
	dock_clipboard_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	dock_clipboard_button.visible = false
	dock_clipboard_button.pressed.connect(_on_dock_clipboard_pressed)
	box.add_child(dock_clipboard_button)


func _make_dock_button(text: String, icon_name: String) -> Button:
	var b := Button.new()
	b.text = ""
	b.tooltip_text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(50, 46)
	b.clip_contents = true
	var tr := TextureRect.new()
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture = _get_cached_icon(icon_name)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.add_child(tr)
	tr.anchor_left = 0.5
	tr.anchor_right = 0.5
	tr.anchor_top = 0.5
	tr.anchor_bottom = 0.5
	tr.offset_left = -14
	tr.offset_right = 14
	tr.offset_top = -14
	tr.offset_bottom = 14
	return b


func _on_dock_trash_toggled(v: bool) -> void:
	_set_quick_delete_mode(v)


func _set_quick_delete_mode(v: bool) -> void:
	if quick_delete_mode == v:
		if dock_trash_button != null:
			dock_trash_button.set_pressed_no_signal(v)
		if dock_clear_button != null:
			dock_clear_button.visible = v
		return
	quick_delete_mode = v
	if dock_clear_button != null:
		dock_clear_button.visible = v
	if dock_trash_button != null:
		dock_trash_button.set_pressed_no_signal(v)
		if v:
			dock_trash_button.tooltip_text = \
				"垃圾桶: 把魔方快捷方式拖到这里删除\n快捷删除模式: 单击桌面图标即可删除，再次点击本图标或按 Esc 退出"
		else:
			dock_trash_button.tooltip_text = \
				"垃圾桶: 把魔方快捷方式拖到这里删除\n点击: 开启 / 关闭快捷删除模式"
	if v:
		_show_desktop_toast("把桌面上的魔方快捷方式拖到垃圾桶图标上即可删除。\n" \
			+ "快捷删除模式已开启: \n" \
			+ "单击桌面上的魔方图标即可删除; \n" \
			+ "再次点击 Dock 垃圾桶或按 Esc 退出。", 3.5)
	else:
		_hide_desktop_toast()


func _ensure_desktop_toast() -> void:
	if desktop_toast != null and is_instance_valid(desktop_toast):
		return
	desktop_toast = PanelContainer.new()
	desktop_toast.name = "DesktopToast"
	desktop_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desktop_toast.z_index = 300
	desktop_toast.visible = false
	desktop_root.add_child(desktop_toast)
	desktop_toast_label = Label.new()
	desktop_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desktop_toast_label.add_theme_font_size_override("font_size", 14)
	desktop_toast.add_child(desktop_toast_label)
	_apply_ui_font_scale_to_tree(desktop_toast)


func _layout_desktop_toast() -> void:
	if desktop_toast == null or not is_instance_valid(desktop_toast):
		return
	var ms := desktop_toast.get_combined_minimum_size()
	desktop_toast.size = ms
	desktop_toast.position = Vector2(
		desktop_root.size.x - ms.x - 18.0,
		desktop_root.size.y - _desktop_dock_reserved() - ms.y - 14.0)


func _show_desktop_toast(text: String, seconds: float = 3.0) -> void:
	text = _ui_safe_text(text)
	_ensure_desktop_toast()
	desktop_toast_serial += 1
	var serial := desktop_toast_serial
	if desktop_toast_tween != null and desktop_toast_tween.is_valid():
		desktop_toast_tween.kill()
	desktop_toast_label.text = text
	desktop_toast.visible = true
	desktop_toast.modulate.a = 0.0
	_apply_theme_control(desktop_toast)
	_layout_desktop_toast()
	desktop_toast_tween = create_tween()
	desktop_toast_tween.tween_property(desktop_toast, "modulate:a", 1.0, 0.14)
	await get_tree().create_timer(seconds).timeout
	if serial != desktop_toast_serial or desktop_toast == null \
			or not is_instance_valid(desktop_toast):
		return
	if desktop_toast_tween != null and desktop_toast_tween.is_valid():
		desktop_toast_tween.kill()
	desktop_toast_tween = create_tween()
	desktop_toast_tween.tween_property(desktop_toast, "modulate:a", 0.0, 0.22)
	await get_tree().create_timer(0.24).timeout
	if serial == desktop_toast_serial and desktop_toast != null \
			and is_instance_valid(desktop_toast):
		desktop_toast.visible = false
		desktop_toast_tween = null


func _hide_desktop_toast() -> void:
	desktop_toast_serial += 1
	if desktop_toast_tween != null and desktop_toast_tween.is_valid():
		desktop_toast_tween.kill()
	desktop_toast_tween = null
	if desktop_toast != null and is_instance_valid(desktop_toast):
		desktop_toast.visible = false
		desktop_toast.modulate.a = 1.0


func _delete_desktop_shortcut(path: String) -> bool:
	if path.begins_with("@") or not path.to_lower().ends_with(".lnk"):
		return false
	var icon: Control = null
	for ch in desktop_icons.get_children():
		if str(ch.get("item_path")) == path:
			icon = ch
			break
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	desktop_icon_positions.erase(path)
	if icon != null:
		desktop_icons.remove_child(icon)
		icon.queue_free()
	_save_desktop_settings()
	return true


func _clear_desktop_shortcuts() -> void:
	for path_v in _desktop_item_paths():
		var path := str(path_v)
		if path.to_lower().ends_with(".lnk"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			desktop_icon_positions.erase(path)
	_save_desktop_settings()
	_refresh_desktop_icons()


func _refresh_dock_tasks() -> void:
	if dock_task_box == null:
		return
	for c in dock_task_box.get_children():
		dock_task_box.remove_child(c)
		c.queue_free()
	for w in desktop_windows:
		if not is_instance_valid(w):
			continue
		var full_title := str(w.get_meta("app_title", w.title))
		var b := Button.new()
		b.text = ""
		b.tooltip_text = full_title
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(48, 46)
		var icon_name := str(w.get_meta("app_icon", ""))
		if not icon_name.is_empty():
			b.icon = _get_cached_icon(icon_name)
			b.expand_icon = true
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.add_theme_constant_override("icon_max_width", 26)
		if not w.visible:
			b.modulate = Color(1, 1, 1, 0.55)
		var indicator := ColorRect.new()
		indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pal := _desktop_palette()
		var ind_col: Color = pal["accent"] if w.visible else pal["muted"]
		if not w.visible:
			ind_col.a = 0.4
		indicator.color = ind_col
		indicator.anchor_left = 0.5
		indicator.anchor_right = 0.5
		indicator.anchor_top = 1.0
		indicator.anchor_bottom = 1.0
		indicator.offset_left = -9
		indicator.offset_right = 9
		indicator.offset_top = -7
		indicator.offset_bottom = -3
		b.add_child(indicator)
		b.pressed.connect(_on_dock_task_pressed.bind(w))
		dock_task_box.add_child(b)
		_apply_theme_control(b)
	if dock_task_box != null:
		_apply_ui_font_scale_to_tree(dock_task_box)


func _on_dock_task_pressed(w: Window) -> void:
	if not is_instance_valid(w):
		return
	if w.visible and desktop_focused_window == w:
		_minimize_puzzle_window(w)
	else:
		_restore_puzzle_window(w)


func _minimize_puzzle_window(w: Window) -> void:
	if not is_instance_valid(w):
		return
	w.visible = false
	if desktop_focused_window == w:
		desktop_focused_window = null
	_refresh_dock_tasks()
	_desktop_tick()


func _restore_puzzle_window(w: Window) -> void:
	if not is_instance_valid(w):
		return
	w.visible = true
	desktop_windows.erase(w)
	desktop_windows.append(w)
	desktop_focused_window = w
	w.grab_focus()
	_refresh_dock_tasks()
	_desktop_tick()


func _build_desktop_start_menu() -> void:
	puzzle_list_panel = PanelContainer.new()
	puzzle_list_panel.name = "StartMenuPuzzleList"
	puzzle_list_panel.visible = false
	puzzle_list_panel.anchor_left = 0.5
	puzzle_list_panel.anchor_right = 0.5
	puzzle_list_panel.anchor_top = 1.0
	puzzle_list_panel.anchor_bottom = 1.0
	puzzle_list_panel.offset_left = -300
	puzzle_list_panel.offset_right = 300
	puzzle_list_panel.offset_top = -614
	puzzle_list_panel.offset_bottom = -74
	puzzle_list_panel.add_theme_stylebox_override("panel", _desktop_dark_style(16))
	desktop_root.add_child(puzzle_list_panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	puzzle_list_panel.add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	var title := Label.new()
	title.text = "开始"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	header.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "×"
	close_btn.tooltip_text = "关闭开始菜单"
	close_btn.custom_minimum_size = Vector2(36, 34)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(func(): _set_start_menu_visible(false))
	header.add_child(close_btn)

	start_search_edit = LineEdit.new()
	start_search_edit.placeholder_text = "搜索魔方…"
	start_search_edit.clear_button_enabled = true
	start_search_edit.custom_minimum_size = Vector2(0, 38)
	start_search_edit.add_theme_font_size_override("font_size", 15)
	start_search_edit.text_changed.connect(_filter_start_menu)
	content.add_child(start_search_edit)

	var pinned_row := HBoxContainer.new()
	content.add_child(pinned_row)
	var pinned := Label.new()
	pinned.text = "已固定的魔方"
	pinned.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pinned.add_theme_font_size_override("font_size", 14)
	pinned_row.add_child(pinned)
	var hint := Label.new()
	hint.text = "拖动磁贴到桌面可创建快捷方式"
	hint.add_theme_font_size_override("font_size", 12)
	hint.modulate = Color(1, 1, 1, 0.6)
	pinned_row.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	puzzle_list = GridContainer.new()
	puzzle_list.columns = 3
	puzzle_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	puzzle_list.add_theme_constant_override("h_separation", 8)
	puzzle_list.add_theme_constant_override("v_separation", 8)
	scroll.add_child(puzzle_list)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 6)
	content.add_child(footer)
	generic_import_button = Button.new()
	generic_import_button.text = "通用导入"
	generic_import_button.focus_mode = Control.FOCUS_NONE
	generic_import_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	generic_import_button.pressed.connect(_open_generic_import_dialog)
	footer.add_child(generic_import_button)
	export_button = Button.new()
	export_button.text = "导出 XML"
	export_button.focus_mode = Control.FOCUS_NONE
	export_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	export_button.disabled = true
	export_button.tooltip_text = "请在魔方窗口中导出"
	footer.add_child(export_button)
	refresh_button = Button.new()
	refresh_button.text = "刷新模型"
	refresh_button.focus_mode = Control.FOCUS_NONE
	refresh_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refresh_button.pressed.connect(_reload_definitions)
	footer.add_child(refresh_button)
	_rebuild_puzzle_buttons()


func _filter_start_menu(query: String) -> void:
	var q := query.strip_edges().to_lower()
	for i in puzzle_buttons.size():
		var b: Button = puzzle_buttons[i]
		var nm := _display_name(defs[i]).to_lower()
		b.visible = q.is_empty() or nm.find(q) >= 0


func _build_file_manager() -> void:
	fm_panel = PanelContainer.new()
	fm_panel.name = "FileManager"
	fm_panel.visible = false
	fm_panel.anchor_left = 0.5
	fm_panel.anchor_right = 0.5
	fm_panel.anchor_top = 0.5
	fm_panel.anchor_bottom = 0.5
	fm_panel.offset_left = -430
	fm_panel.offset_right = 430
	fm_panel.offset_top = -288
	fm_panel.offset_bottom = 262
	fm_panel.add_theme_stylebox_override("panel", _desktop_dark_style(14))
	desktop_root.add_child(fm_panel)

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 6)
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fm_panel.add_child(root_box)
	var head := HBoxContainer.new()
	root_box.add_child(head)
	var title := Label.new()
	title.text = "文件资源管理器"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 20)
	head.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "关闭"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(_close_file_manager)
	head.add_child(close_btn)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root_box.add_child(body)
	var sidebar := VBoxContainer.new()
	sidebar.custom_minimum_size = Vector2(168, 0)
	sidebar.add_theme_constant_override("separation", 3)
	body.add_child(sidebar)
	var quick_title := Label.new()
	quick_title.text = "快速访问"
	quick_title.add_theme_font_size_override("font_size", 13)
	sidebar.add_child(quick_title)
	var quick_items := [
		["此电脑  C:", storage_root],
		["桌面", PuzzleDefinitions.DESKTOP_DIR],
		["下载", PuzzleDefinitions.SHARED_DIR],
		["文档", PuzzleDefinitions.LOCAL_DIR.replace("/AppData/Local", "/Documents")],
		["图片", PuzzleDefinitions.LOCAL_DIR.replace("/AppData/Local", "/Pictures")],
		["用户", storage_root + "/User/Administrator"],
		["AppData", PuzzleDefinitions.LOCAL_DIR],
	]
	for qi in quick_items:
		var qb := Button.new()
		qb.text = "▸  " + str(qi[0])
		qb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		qb.focus_mode = Control.FOCUS_NONE
		qb.custom_minimum_size = Vector2(0, 34)
		qb.add_theme_font_size_override("font_size", 14)
		qb.pressed.connect(_fm_navigate.bind(str(qi[1])))
		sidebar.add_child(qb)
	if OS.has_feature("mobile"):
		var phone_folder_btn := Button.new()
		phone_folder_btn.text = "互通文件夹"
		phone_folder_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		phone_folder_btn.focus_mode = Control.FOCUS_NONE
		phone_folder_btn.custom_minimum_size = Vector2(0, 36)
		phone_folder_btn.add_theme_font_size_override("font_size", 14)
		phone_folder_btn.tooltip_text = "打开已授权的手机互通文件夹"
		phone_folder_btn.pressed.connect(_on_fm_phone_folder_pressed)
		sidebar.add_child(phone_folder_btn)
		var choose_folder_btn := Button.new()
		choose_folder_btn.text = "选择手机文件夹"
		choose_folder_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		choose_folder_btn.focus_mode = Control.FOCUS_NONE
		choose_folder_btn.custom_minimum_size = Vector2(0, 34)
		choose_folder_btn.add_theme_font_size_override("font_size", 13)
		choose_folder_btn.tooltip_text = "选择要互通的手机文件夹"
		choose_folder_btn.pressed.connect(_choose_saf_folder)
		sidebar.add_child(choose_folder_btn)
	else:
		var desktop_folder_btn := Button.new()
		desktop_folder_btn.text = "互通文件夹"
		desktop_folder_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		desktop_folder_btn.focus_mode = Control.FOCUS_NONE
		desktop_folder_btn.custom_minimum_size = Vector2(0, 36)
		desktop_folder_btn.add_theme_font_size_override("font_size", 14)
		desktop_folder_btn.pressed.connect(_on_desktop_open_interop_folder)
		sidebar.add_child(desktop_folder_btn)

	var main_pane := VBoxContainer.new()
	main_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_pane.add_theme_constant_override("separation", 6)
	body.add_child(main_pane)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 6)
	main_pane.add_child(nav)
	var up_btn := Button.new()
	up_btn.text = "↑ 上一级"
	up_btn.focus_mode = Control.FOCUS_NONE
	up_btn.pressed.connect(_fm_up)
	nav.add_child(up_btn)
	fm_path_label = Label.new()
	fm_path_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fm_path_label.add_theme_font_size_override("font_size", 15)
	fm_path_label.clip_text = true
	nav.add_child(fm_path_label)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	main_pane.add_child(actions)
	fm_delete_button = Button.new()
	fm_delete_button.text = "删除"
	fm_delete_button.tooltip_text = "点击后进入删除模式，再点击一个文件即可删除"
	fm_delete_button.toggle_mode = true
	fm_delete_button.focus_mode = Control.FOCUS_NONE
	fm_delete_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fm_delete_button.toggled.connect(_on_fm_delete_toggled)
	actions.add_child(fm_delete_button)
	fm_copy_button = Button.new()
	fm_copy_button.text = "复制"
	fm_copy_button.tooltip_text = "点击后再点击一个文件，把它暂存到待粘贴区"
	fm_copy_button.toggle_mode = true
	fm_copy_button.focus_mode = Control.FOCUS_NONE
	fm_copy_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fm_copy_button.toggled.connect(_on_fm_copy_toggled)
	actions.add_child(fm_copy_button)
	fm_paste_button = Button.new()
	fm_paste_button.text = "粘贴"
	fm_paste_button.tooltip_text = "把暂存的文件复制到当前文件夹"
	fm_paste_button.focus_mode = Control.FOCUS_NONE
	fm_paste_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fm_paste_button.disabled = true
	fm_paste_button.pressed.connect(_fm_paste_clipboard)
	actions.add_child(fm_paste_button)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_pane.add_child(scroll)
	fm_list = VBoxContainer.new()
	fm_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fm_list.add_theme_constant_override("separation", 3)
	scroll.add_child(fm_list)


func _desktop_item_paths() -> Array:
	var out: Array = []
	var dir_path := PuzzleDefinitions.DESKTOP_DIR
	DirAccess.make_dir_recursive_absolute(dir_path)
	if not DirAccess.dir_exists_absolute(dir_path):
		return out
	var names: Array = []
	for n in DirAccess.get_files_at(dir_path):
		var low := str(n).to_lower()
		if low.ends_with(".lnk") or low.ends_with(".xml"):
			names.append(str(n))
	names.sort()
	for n in names:
		out.append(dir_path + "/" + str(n))
	return out


func _model_icon_path(target: String) -> String:
	var idx := _find_def_index_for_target(target)
	if idx < 0:
		return ""
	var src := str(defs[idx].get("source", ""))
	var stem := PuzzleDefinitions._stem(src.get_file()).validate_filename()
	if stem.is_empty():
		return ""
	return ICON_CACHE_DIR + "/icon_model_" + stem + ".png"


func _desktop_item_icon_path(path: String) -> String:
	var target := path
	if path.to_lower().ends_with(".lnk"):
		var info := _read_shortcut(path)
		target = str(info.get("target", ""))
		if target.is_empty():
			return ICON_CACHE_DIR + "/icon_puzzle.png"
	var ip := _model_icon_path(target)
	if not ip.is_empty() and _ui_texture_exists(ip):
		return ip
	return ICON_CACHE_DIR + "/icon_puzzle.png"


func _update_desktop_ui_scale() -> void:
	if desktop_layer == null or desktop_root == null:
		return
	var ws := get_viewport().get_visible_rect().size
	if ws.x <= 0.0 or ws.y <= 0.0:
		return
	var k := minf(ws.x / 1152.0, ws.y / 648.0)
	if k < 0.01:
		k = 1.0
	var old_k := desktop_ui_scale
	var old_logical := desktop_root.size
	desktop_ui_scale = k
	# 桌面 UI 通过 CanvasLayer 手动放大; 同步提高字体过采样，避免文字被缩放后发糊。
	get_viewport().oversampling_override = maxf(1.0, k)
	desktop_layer.scale = Vector2(k, k)
	desktop_root.position = Vector2.ZERO
	desktop_root.size = ws / k
	if absf(k - old_k) > 0.001:
		var ratio := k / old_k
		for w in desktop_windows:
			if is_instance_valid(w):
				w.position = Vector2i(Vector2(w.position) * ratio)
				w.size = Vector2i(
					maxi(int(w.min_size.x), int(round(float(w.size.x) * ratio))),
					maxi(int(w.min_size.y), int(round(float(w.size.y) * ratio))))
				w.set_meta("snap_prev_pos", w.position)
				w.set_meta("snap_prev_size", w.size)
				if w.has_meta("restore_rect"):
					var rr = w.get_meta("restore_rect")
					if rr is Array and (rr as Array).size() == 2:
						w.set_meta("restore_rect", [
							Vector2i(Vector2(rr[0]) * ratio),
							Vector2i(Vector2(rr[1]) * ratio)])
	if desktop_icons != null and (absf(k - old_k) > 0.001 \
			or old_logical.distance_to(desktop_root.size) > 0.5):
		_refresh_desktop_icons()
	if desktop_toast != null and is_instance_valid(desktop_toast) and desktop_toast.visible:
		_layout_desktop_toast()


func _desktop_grid_metrics() -> Dictionary:
	var full_size := desktop_root.size if desktop_root != null else get_viewport().get_visible_rect().size
	# 底部留给当前主题的 Dock; 图标网格不占用 Dock 区域。
	var vr := Vector2(full_size.x, maxf(180.0, full_size.y - _desktop_dock_reserved()))
	var cols := clampi(desktop_grid_cols, 4, 10)
	var rows := clampi(desktop_grid_rows, 3, 8)
	var origin := Vector2(16.0, 42.0)
	var margin := 14.0
	var cell := Vector2(
		(vr.x - origin.x - margin) / float(cols),
		(vr.y - origin.y - margin) / float(rows))
	return {"origin": origin, "cell": cell, "cols": cols, "rows": rows}


func _desktop_icon_scale(metrics: Dictionary) -> float:
	var cs: Vector2 = metrics["cell"]
	return clampf(minf((cs.x - 10.0) / 108.0, (cs.y - 10.0) / 112.0), 0.42, 1.0)


func _desktop_icon_position_for_cell(cell_i: Vector2i, metrics: Dictionary, icon_scale: float) -> Vector2:
	var origin: Vector2 = metrics["origin"]
	var cs: Vector2 = metrics["cell"]
	return origin + Vector2(float(cell_i.x) * cs.x, float(cell_i.y) * cs.y) \
		+ (cs - Vector2(108.0, 112.0) * icon_scale) * 0.5


func _place_desktop_icon(icon: Control, cell_i: Vector2i, metrics: Dictionary, icon_scale: float) -> void:
	icon.position = _desktop_icon_position_for_cell(cell_i, metrics, icon_scale)
	icon.scale = Vector2(icon_scale, icon_scale)
	icon.set_meta("cell", cell_i)


func _desktop_icon_entries() -> Array:
	var entries: Array = []
	for path in _desktop_item_paths():
		var full := str(path)
		var label := full.get_file().get_basename()
		if full.to_lower().ends_with(".lnk"):
			var info := _read_shortcut(full)
			if not str(info.get("label", "")).is_empty():
				label = str(info["label"])
		entries.append({
			"id": full, "label": label,
			"icon_file": _desktop_item_icon_path(full).get_file(),
			"system": false,
		})
	var metrics := _desktop_grid_metrics()
	var cols := int(metrics["cols"])
	var rows := int(metrics["rows"])
	var cursor := 0
	for i in entries.size():
		if cursor < cols * rows:
			entries[i]["default_cell"] = Vector2i(cursor % cols, int(cursor / cols))
			cursor += 1
		else:
			entries[i]["default_cell"] = Vector2i(0, 0)
	return entries


func _refresh_desktop_icons() -> void:
	if desktop_icons == null:
		return
	if desktop_icon_dragging:
		pending_icon_refresh = true
		return
	for c in desktop_icons.get_children():
		desktop_icons.remove_child(c)
		c.queue_free()
	var pal := _desktop_palette()
	var entries := _desktop_icon_entries()
	var metrics := _desktop_grid_metrics()
	var cols := int(metrics["cols"])
	var rows := int(metrics["rows"])
	var icon_scale := _desktop_icon_scale(metrics)
	var used: Dictionary = {}
	for entry in entries:
		var cell_i: Vector2i = entry["default_cell"]
		var saved = desktop_icon_positions.get(str(entry["id"]), null)
		if saved is Vector2i and saved.x >= 0 and saved.x < cols \
				and saved.y >= 0 and saved.y < rows and not used.has(saved):
			cell_i = saved
		elif used.has(cell_i):
			# 网格缩小后的冲突: 从所有格子中找第一个空位。
			var found := false
			for yy in rows:
				for xx in cols:
					var cand := Vector2i(xx, yy)
					if not used.has(cand):
						cell_i = cand
						found = true
						break
				if found:
					break
			if not found:
				continue
		used[cell_i] = true
		var icon = load("res://scripts/desktop_icon.gd").new()
		icon.item_path = str(entry["id"])
		icon.label_text = str(entry["label"])
		icon.icon_texture = _get_cached_icon(str(entry["icon_file"]))
		icon.size = Vector2(108, 112)
		if bool(_theme_design()["cardless_icons"]):
			icon.set_look(Color(1, 1, 1, 0.0), pal["hover"], Color(1, 1, 1, 0.0), pal["text"])
		else:
			icon.set_look(pal["button"], pal["hover"], pal["border"], pal["text"])
		_place_desktop_icon(icon, cell_i, metrics, icon_scale)
		icon.activated.connect(_on_desktop_icon_activated)
		icon.moved.connect(_on_desktop_icon_moved)
		icon.drag_started.connect(_on_desktop_icon_drag_started)
		icon.drag_ended.connect(_on_desktop_icon_drag_ended)
		desktop_icons.add_child(icon)
	if desktop_icons != null:
		_apply_ui_font_scale_to_tree(desktop_icons)


func _on_desktop_icon_activated(path: String) -> void:
	if quick_delete_mode:
		if _delete_desktop_shortcut(path):
			return
		_show_message("快捷删除模式只删除桌面快捷方式; 真实魔方模型文件不会被删除。")
		return
	match path:
		"@trash":
			_show_message("把桌面上的魔方快捷方式拖到垃圾桶图标上即可删除。")
		"@win":
			_toggle_start_menu()
		"@files":
			_toggle_file_manager()
		"@settings":
			_toggle_settings()
		_:
			_on_desktop_item_pressed(path)


func _on_desktop_icon_drag_started() -> void:
	desktop_icon_dragging = true


func _on_desktop_icon_drag_ended() -> void:
	desktop_icon_dragging = false
	if pending_icon_refresh:
		pending_icon_refresh = false
		call_deferred("_refresh_desktop_icons")


func _on_desktop_icon_moved(path: String, to_position: Vector2) -> void:
	var icon: Control = null
	for ch in desktop_icons.get_children():
		if ch.has_meta("cell") and str(ch.get("item_path")) == path:
			icon = ch
			break
	if icon == null:
		return
	var metrics := _desktop_grid_metrics()
	var cols := int(metrics["cols"])
	var rows := int(metrics["rows"])
	var icon_scale := _desktop_icon_scale(metrics)
	var origin: Vector2 = metrics["origin"]
	var cs: Vector2 = metrics["cell"]
	var center := to_position + Vector2(108.0, 112.0) * icon_scale * 0.5
	var target := Vector2i(
		clampi(int(floor((center.x - origin.x) / cs.x)), 0, cols - 1),
		clampi(int(floor((center.y - origin.y) / cs.y)), 0, rows - 1))
	var old_cell: Vector2i = icon.get_meta("cell", Vector2i(0, 0))
	var center_global: Vector2 = desktop_icons.get_global_transform() * center
	if dock_trash_button != null and is_instance_valid(dock_trash_button) \
			and dock_trash_button.is_visible_in_tree() \
			and dock_trash_button.get_global_rect().grow(8.0).has_point(center_global):
		if _delete_desktop_shortcut(path):
			return
		_place_desktop_icon(icon, old_cell, metrics, icon_scale)
		return
	var occupied := false
	for ch in desktop_icons.get_children():
		if ch == icon or not ch.has_meta("cell"):
			continue
		if ch.get_meta("cell") == target:
			occupied = true
			break
	if occupied or target == old_cell:
		_place_desktop_icon(icon, old_cell, metrics, icon_scale)
		return
	_place_desktop_icon(icon, target, metrics, icon_scale)
	desktop_icon_positions[path] = target
	_save_desktop_settings()


func _generate_missing_icons() -> void:
	if not desktop_shell_active or icon_capture_running:
		return
	icon_capture_running = true
	var targets: Array = []
	for path in _desktop_item_paths():
		var full := str(path)
		if full.to_lower().ends_with(".lnk"):
			var info := _read_shortcut(full)
			targets.append(str(info.get("target", "")))
		else:
			targets.append(full)
	for d in defs:
		targets.append(str(d.get("source", "")))
	var seen_targets: Dictionary = {}
	for target_v in targets:
		var target := str(target_v)
		if target.is_empty() or seen_targets.has(target):
			continue
		seen_targets[target] = true
		if _find_def_index_for_target(target) < 0:
			continue
		var ip := _model_icon_path(target)
		if ip.is_empty() or _ui_texture_exists(ip):
			continue
		await _capture_model_icon(target, ip)
		icon_texture_cache.erase(ip.get_file())
		if desktop_shell_active:
			_refresh_desktop_icons()
			_rebuild_puzzle_buttons()
			if start_search_edit != null:
				_filter_start_menu(start_search_edit.text)
			await get_tree().process_frame
	icon_capture_running = false


func _capture_model_icon(target: String, icon_path: String) -> void:
	var host := Node.new()
	add_child(host)
	var sv := SubViewport.new()
	sv.size = Vector2i(256, 256)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(sv)
	var inst = load("res://main.tscn").instantiate()
	inst.embedded_mode = true
	inst.icon_capture_mode = true
	inst.start_puzzle_source = target
	sv.add_child(inst)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	if img != null and not img.is_empty():
		img = _crop_icon_screenshot(img)
		img.save_png(ProjectSettings.globalize_path(icon_path))
	host.queue_free()
	await get_tree().process_frame


func _crop_icon_screenshot(img: Image) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	if w <= 0 or h <= 0:
		return img
	var bg := img.get_pixel(0, 0)
	var min_x := w
	var min_y := h
	var max_x := -1
	var max_y := -1
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			if absf(c.r - bg.r) + absf(c.g - bg.g) + absf(c.b - bg.b) > 0.08:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < min_x or max_y < min_y:
		return img
	var bw := max_x - min_x + 1
	var bh := max_y - min_y + 1
	var side := maxi(bw, bh)
	side += int(side * 0.16)
	var sx := maxi(0, min_x - int((side - bw) * 0.5))
	var sy := maxi(0, min_y - int((side - bh) * 0.5))
	side = mini(side, mini(w, h))
	sx = mini(sx, w - side)
	sy = mini(sy, h - side)
	var crop := Image.create(side, side, false, img.get_format())
	crop.fill(bg)
	crop.blit_rect(img, Rect2i(sx, sy, side, side), Vector2i.ZERO)
	crop.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	return crop


func _read_shortcut(path: String) -> Dictionary:
	var info := {"target": "", "label": path.get_file().get_basename()}
	var text := FileAccess.get_file_as_string(path)
	for line in text.split("\n"):
		var s := str(line).strip_edges()
		if s.begins_with("Target="):
			info["target"] = s.substr(7).strip_edges()
		elif s.begins_with("Name="):
			info["label"] = s.substr(5).strip_edges()
	return info


func _find_def_index_for_target(target: String) -> int:
	var norm := target.replace("\\", "/").strip_edges()
	for i in defs.size():
		var src := str(defs[i].get("source", "")).replace("\\", "/")
		if src == norm:
			return i
	var want := PuzzleDefinitions._stem(norm.get_file()).to_lower()
	for i in defs.size():
		var src2 := str(defs[i].get("source", ""))
		var got := PuzzleDefinitions._stem(src2.get_file()).to_lower()
		if got == want:
			return i
	return -1


func _on_desktop_item_pressed(path: String) -> void:
	if path.to_lower().ends_with(".lnk"):
		var info := _read_shortcut(path)
		var target := str(info.get("target", ""))
		if target.is_empty():
			_show_message("快捷方式没有目标: \n" + path)
			return
		_open_target_path(target)
	else:
		_open_target_path(path)


func _on_puzzle_list_button_down(idx: int) -> void:
	puzzle_drag_index = idx
	puzzle_drag_active = false
	puzzle_drag_start = desktop_root.get_local_mouse_position()


func _desktop_input(event: InputEvent) -> void:
	if quick_delete_mode and event is InputEventKey and event.pressed \
			and event.keycode == KEY_ESCAPE:
		_set_quick_delete_mode(false)
		get_viewport().set_input_as_handled()
		return
	if puzzle_drag_index < 0:
		return
	var local := desktop_root.get_local_mouse_position()
	if event is InputEventMouseMotion:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_remove_puzzle_drag_preview()
			puzzle_drag_index = -1
			puzzle_drag_active = false
			return
		if not puzzle_drag_active and local.distance_to(puzzle_drag_start) > 8.0:
			puzzle_drag_active = true
			_make_puzzle_drag_preview(puzzle_drag_index)
		if puzzle_drag_active:
			if puzzle_drag_preview != null:
				var pp := local + Vector2(18, 18)
				pp.x = clampf(pp.x, 0.0, maxf(0.0, desktop_root.size.x - puzzle_drag_preview.size.x))
				pp.y = clampf(pp.y, 0.0, maxf(0.0, desktop_root.size.y - puzzle_drag_preview.size.y))
				puzzle_drag_preview.position = pp
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and not event.pressed:
		if puzzle_drag_active:
			get_viewport().set_input_as_handled()
			var idx := puzzle_drag_index
			_remove_puzzle_drag_preview()
			puzzle_drag_index = -1
			puzzle_drag_active = false
			var in_menu := puzzle_list_panel != null and puzzle_list_panel.visible \
				and Rect2(puzzle_list_panel.position, puzzle_list_panel.size).has_point(local)
			_set_start_menu_visible(false)
			_rebuild_puzzle_buttons()
			if idx >= 0 and not in_menu and local.x >= 0.0 and local.y >= 0.0 \
					and local.x <= desktop_root.size.x and local.y <= desktop_root.size.y:
				_create_desktop_shortcut_from_def(idx, local)
		else:
			puzzle_drag_index = -1
			puzzle_drag_active = false


func _make_puzzle_drag_preview(idx: int) -> void:
	_remove_puzzle_drag_preview()
	if idx < 0 or idx >= defs.size():
		return
	var pal := _desktop_palette()
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 200
	var sb := StyleBoxFlat.new()
	sb.bg_color = pal["panel"]
	sb.border_color = pal["accent"]
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", sb)
	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 8)
	panel.add_child(hb)
	var tr := TextureRect.new()
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.custom_minimum_size = Vector2(44, 44)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var ip := _model_icon_path(str(defs[idx].get("source", "")))
	if not ip.is_empty() and _ui_texture_exists(ip):
		tr.texture = _get_cached_icon(ip.get_file())
	else:
		tr.texture = _get_cached_icon("icon_puzzle.png")
	hb.add_child(tr)
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = "拖到桌面创建快捷方式\n" + _display_name(defs[idx])
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", pal["text"])
	hb.add_child(lbl)
	desktop_root.add_child(panel)
	panel.reset_size()
	panel.position = desktop_root.get_local_mouse_position() + Vector2(18, 18)
	puzzle_drag_preview = panel


func _remove_puzzle_drag_preview() -> void:
	if puzzle_drag_preview != null and is_instance_valid(puzzle_drag_preview):
		puzzle_drag_preview.queue_free()
	puzzle_drag_preview = null


func _preferred_shortcut_target(def: Dictionary) -> String:
	var src := str(def.get("source", ""))
	if src.to_lower().ends_with(".unzipped.xml"):
		var stem := PuzzleDefinitions._stem(src.get_file())
		for folder in [PuzzleDefinitions.XML_DIR, PuzzleDefinitions.SHARED_DIR]:
			var cand := str(folder) + "/" + stem + ".xml"
			if FileAccess.file_exists(cand):
				return cand
	return src


func _find_free_grid_cell(local_pos: Vector2) -> Vector2i:
	var metrics := _desktop_grid_metrics()
	var cols := int(metrics["cols"])
	var rows := int(metrics["rows"])
	var origin: Vector2 = metrics["origin"]
	var cs: Vector2 = metrics["cell"]
	var desired := Vector2i(
		clampi(int(floor((local_pos.x - origin.x) / cs.x)), 0, cols - 1),
		clampi(int(floor((local_pos.y - origin.y) / cs.y)), 0, rows - 1))
	var occupied: Dictionary = {}
	for ch in desktop_icons.get_children():
		if ch.has_meta("cell"):
			occupied[ch.get_meta("cell")] = true
	if not occupied.has(desired):
		return desired
	var best := Vector2i(-1, -1)
	var best_d := 1.0e30
	for yy in rows:
		for xx in cols:
			var cell_i := Vector2i(xx, yy)
			if occupied.has(cell_i):
				continue
			var ddx := float(xx) - float(desired.x)
			var ddy := float(yy) - float(desired.y)
			var dist := ddx * ddx * cs.x * cs.x + ddy * ddy * cs.y * cs.y
			if dist < best_d:
				best_d = dist
				best = cell_i
	return best


func _create_desktop_shortcut_from_def(idx: int, local_pos: Vector2) -> void:
	if idx < 0 or idx >= defs.size():
		return
	var cell_i := _find_free_grid_cell(local_pos)
	if cell_i.x < 0:
		_show_message("桌面图标格子已经满了，请在设置里增加网格数量或先清理图标。")
		return
	var def: Dictionary = defs[idx]
	var target := _preferred_shortcut_target(def)
	if target.is_empty():
		return
	var desired_name := _name_with_import_suffix(def).validate_filename()
	if desired_name.is_empty():
		desired_name = "魔方"
	if desired_name.length() > 40:
		desired_name = desired_name.substr(0, 40).strip_edges()
	var dir_path := PuzzleDefinitions.DESKTOP_DIR
	DirAccess.make_dir_recursive_absolute(dir_path)
	var file_name := desired_name + ".lnk"
	var serial := 2
	while FileAccess.file_exists(dir_path + "/" + file_name):
		file_name = desired_name + " " + str(serial) + ".lnk"
		serial += 1
	var full := dir_path + "/" + file_name
	var fw := FileAccess.open(full, FileAccess.WRITE)
	if fw == null:
		_show_message("无法创建桌面快捷方式。")
		return
	fw.store_string("[Link]\r\nName=%s\r\nTarget=%s\r\n" % [_name_with_import_suffix(def), target])
	fw.close()
	desktop_icon_positions[full] = cell_i
	_save_desktop_settings()
	_refresh_desktop_icons()
	call_deferred("_generate_missing_icons")


func _is_geometry_figure_file(path: String) -> bool:
	if not path.to_lower().ends_with(".xml"):
		return false
	var file_name := _source_display_name(path).to_lower()
	if file_name == "colors.xml":
		return false
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return false
	return text.contains("<Part") and not text.contains("<Axes")


func _geometry_preview_cache_path(preview_xml: String) -> String:
	if preview_xml.to_lower().ends_with(".xml"):
		return preview_xml.substr(0, preview_xml.length() - 4) + ".unzipped.xml.Lcub"
	return ""


func _remove_geometry_preview_files(preview_xml: String) -> void:
	if preview_xml.is_empty():
		return
	var cache_path := _geometry_preview_cache_path(preview_xml)
	for path in [preview_xml, cache_path, preview_xml + ".Lcub"]:
		if not str(path).is_empty() and FileAccess.file_exists(str(path)):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(str(path)))


func _cleanup_geometry_previews() -> void:
	if not DirAccess.dir_exists_absolute(PuzzleDefinitions.PUZZLE_DIR):
		return
	for file_name in DirAccess.get_files_at(PuzzleDefinitions.PUZZLE_DIR):
		var name := str(file_name)
		if not name.begins_with("_geometry_preview_"):
			continue
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PuzzleDefinitions.PUZZLE_DIR + "/" + name))


func _open_geometry_builder(source_path: String) -> void:
	var info := GeometryBuilder.load_features(source_path)
	if info.has("error"):
		_show_message("几何体构建失败: \n" + str(info["error"]))
		return
	var source_stem := _source_display_name(source_path).get_basename().validate_filename()
	if source_stem.is_empty():
		source_stem = "geometry"
	var preview := PuzzleDefinitions.PUZZLE_DIR + "/_geometry_preview_%d.xml" % Time.get_ticks_usec()
	var initial_turn_selection := {}
	for kind in ["face", "edge", "corner"]:
		initial_turn_selection[kind] = _geo_turn_values(info["features"], kind)
	var state := {
		"source": source_path,
		"preview": preview,
		"output": preview,
		"source_stem": source_stem,
		"confirmed": false,
		"features": info["features"],
		"name": "几何构建 - " + source_stem,
		"active": {"face": false, "edge": false, "corner": false},
		"cuts": {"face": [34.0], "edge": [34.0], "corner": [34.0]},
		"include_jumble": {"face": [], "edge": [], "corner": []},
		"include_turn": initial_turn_selection,
		"middle_turn": {"face": [false], "edge": [false], "corner": [false]},
	}
	var xml: String = GeometryBuilder.build_xml(
		state["features"], state["active"], state["cuts"], str(state["name"]),
		state["include_jumble"], state["include_turn"], state["middle_turn"])
	if xml.is_empty():
		_show_message("几何体构建失败: 无法生成魔方文件")
		return
	var writer := FileAccess.open(preview, FileAccess.WRITE)
	if writer == null:
		_show_message("几何体构建失败: 无法写入预览文件")
		return
	writer.store_string(xml)
	writer.close()
	defs = PuzzleDefinitions.all()
	_rebuild_puzzle_buttons()
	var idx := -1
	for i in defs.size():
		if str(defs[i].get("source", "")) == preview:
			idx = i
			break
	if idx < 0:
		_remove_geometry_preview_files(preview)
		_show_message("几何预览无法加载")
		return
	_open_puzzle_window_for_def(idx)
	if desktop_windows.is_empty():
		_remove_geometry_preview_files(preview)
		return
	var pw: Window = desktop_windows[desktop_windows.size() - 1]
	pw.size = Vector2i(pw.size.x + int(round(260.0 * desktop_ui_scale)), pw.size.y)
	pw.set_meta("geometry_builder_state", state)
	_attach_geometry_builder_bar(pw)
	_fit_geometry_builder_viewport(pw)
	_show_desktop_toast("几何预览已生成: 点击右侧“确认导入”才会保存到 Downloads", 3.5)


func _fit_geometry_builder_viewport(pw: Window) -> void:
	if not is_instance_valid(pw) or not pw.has_meta("puzzle_viewport"):
		return
	var holder = pw.find_child("PuzzleViewportHost", true, false)
	if holder is SubViewportContainer:
		_fit_puzzle_viewport(pw, holder, pw.get_meta("puzzle_viewport"))


func _geometry_builder_attach_and_fit(pw: Window) -> void:
	_attach_geometry_builder_bar(pw)
	_fit_geometry_builder_viewport(pw)


func _attach_geometry_builder_bar(pw: Window) -> void:
	if not is_instance_valid(pw) or not pw.has_meta("geometry_builder_state"):
		return
	var inst = pw.get_meta("puzzle_instance", null)
	if inst is Node:
		for child in (inst as Node).get_children():
			if child is CanvasLayer:
				child.visible = false
	var old_bar = pw.get_node_or_null("GeometryBuilderBar")
	if old_bar != null:
		pw.remove_child(old_bar)
		old_bar.queue_free()
	var bar := PanelContainer.new()
	bar.name = "GeometryBuilderBar"
	bar.anchor_left = 1.0
	bar.anchor_right = 1.0
	bar.anchor_top = 0.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -260.0
	bar.offset_right = 0.0
	bar.offset_top = 32.0
	bar.offset_bottom = 0.0
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.add_theme_stylebox_override("panel", _desktop_dark_style(10))
	pw.add_child(bar)
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 6)
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bar.add_child(root_box)
	var state: Dictionary = pw.get_meta("geometry_builder_state")
	var titles := {"face": "面", "edge": "棱", "corner": "角"}
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_box.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	scroll.add_child(content)
	for kind in ["face", "edge", "corner"]:
		var sec := VBoxContainer.new()
		sec.add_theme_constant_override("separation", 3)
		content.add_child(sec)
		var btn := Button.new()
		btn.name = "GeoButton_" + kind
		btn.text = str(titles[kind])
		btn.toggle_mode = true
		btn.button_pressed = bool(state["active"].get(kind, false))
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(0, 36)
		btn.add_theme_font_size_override("font_size", 16)
		btn.tooltip_text = "点击激活这一类切割线，再点一次取消"
		btn.toggled.connect(_on_geo_group_toggled.bind(pw, kind))
		sec.add_child(btn)
		var add_btn := Button.new()
		add_btn.name = "GeoAdd_" + kind
		add_btn.text = "+"
		add_btn.tooltip_text = "增加一条同种切割线"
		add_btn.focus_mode = Control.FOCUS_NONE
		add_btn.custom_minimum_size = Vector2(0, 28)
		add_btn.add_theme_font_size_override("font_size", 18)
		add_btn.pressed.connect(_on_geo_add_cut.bind(pw, kind))
		sec.add_child(add_btn)
		var cuts: Array = state["cuts"].get(kind, [34.0])
		for ci in cuts.size():
			var slider := HSlider.new()
			slider.name = "GeoSlider_%s_%d" % [kind, ci]
			slider.min_value = 0.0
			slider.max_value = 100.0
			slider.step = 0.01
			slider.value = float(cuts[ci])
			slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slider.focus_mode = Control.FOCUS_NONE
			slider.tooltip_text = "切割深度(0~100%, 支持小数)"
			slider.value_changed.connect(_on_geo_depth_changed.bind(pw, kind, ci))
			var slider_row := HBoxContainer.new()
			slider_row.add_theme_constant_override("separation", 4)
			sec.add_child(slider_row)
			var middle_btn := CheckButton.new()
			middle_btn.name = "GeoMiddle_%s_%d" % [kind, ci]
			var middle_flags: Array = state["middle_turn"].get(kind, [])
			var allow_middle := ci < middle_flags.size() and bool(middle_flags[ci])
			middle_btn.button_pressed = allow_middle
			middle_btn.text = "是" if allow_middle else "否"
			middle_btn.tooltip_text = "是否允许旋转中层(默认否; 否时写入 FixedLayers)"
			middle_btn.focus_mode = Control.FOCUS_NONE
			middle_btn.custom_minimum_size = Vector2(52, 28)
			middle_btn.add_theme_font_size_override("font_size", 12)
			middle_btn.toggled.connect(_on_geo_middle_toggled.bind(pw, kind, ci))
			slider_row.add_child(middle_btn)
			slider_row.add_child(slider)
			var delete_btn := Button.new()
			delete_btn.name = "GeoDelete_%s_%d" % [kind, ci]
			delete_btn.text = "×"
			delete_btn.tooltip_text = "删除这条切割线"
			delete_btn.focus_mode = Control.FOCUS_NONE
			delete_btn.custom_minimum_size = Vector2(28, 28)
			delete_btn.pressed.connect(_on_geo_delete_cut.bind(pw, kind, ci))
			slider_row.add_child(delete_btn)
			var value_label := Label.new()
			value_label.name = "GeoValue_%s_%d" % [kind, ci]
			value_label.text = "%.2f%%" % float(cuts[ci])
			value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			value_label.add_theme_font_size_override("font_size", 13)
			sec.add_child(value_label)
		var turn_values := _geo_turn_values(state["features"], kind)
		for angle in turn_values:
			var turn_selected := _geo_angle_selected(state["include_turn"].get(kind, []), float(angle))
			var turn_btn := Button.new()
			turn_btn.name = "GeoTurn_%s_%d" % [kind, int(round(rad_to_deg(float(angle)) * 100.0))]
			turn_btn.text = "旋转角 %.2f°" % rad_to_deg(float(angle))
			turn_btn.toggle_mode = true
			turn_btn.button_pressed = turn_selected
			turn_btn.modulate = Color(1, 1, 1, 1) if turn_selected else Color(0.42, 0.42, 0.42, 0.78)
			turn_btn.tooltip_text = "点击启用这个旋转角; 再点一次变暗并从导入数据中移除"
			turn_btn.focus_mode = Control.FOCUS_NONE
			turn_btn.custom_minimum_size = Vector2(0, 30)
			turn_btn.add_theme_font_size_override("font_size", 14)
			turn_btn.toggled.connect(_on_geo_turn_toggled.bind(pw, kind, float(angle)))
			sec.add_child(turn_btn)
		var jumble_values := _geo_jumble_values(state["features"], kind)
		for angle in jumble_values:
			var is_selected := _geo_angle_selected(state["include_jumble"].get(kind, []), float(angle))
			var jumble_btn := Button.new()
			jumble_btn.name = "GeoJumble_%s_%d" % [kind, int(round(rad_to_deg(float(angle)) * 100.0))]
			jumble_btn.text = "Jumble %.2f°" % rad_to_deg(float(angle))
			jumble_btn.toggle_mode = true
			jumble_btn.button_pressed = is_selected
			jumble_btn.modulate = Color(1, 1, 1, 1) if is_selected else Color(0.42, 0.42, 0.42, 0.78)
			jumble_btn.tooltip_text = "点击启用这个 Jumble 角; 再点一次变暗并从导入数据中移除"
			jumble_btn.focus_mode = Control.FOCUS_NONE
			jumble_btn.custom_minimum_size = Vector2(0, 30)
			jumble_btn.add_theme_font_size_override("font_size", 14)
			jumble_btn.toggled.connect(_on_geo_jumble_toggled.bind(pw, kind, float(angle)))
			sec.add_child(jumble_btn)
		if jumble_values.is_empty():
			var no_jumble := Label.new()
			no_jumble.text = "无 Jumble 角"
			no_jumble.modulate = Color(1, 1, 1, 0.45)
			no_jumble.add_theme_font_size_override("font_size", 13)
			sec.add_child(no_jumble)
		sec.add_child(HSeparator.new())
	var confirm_btn := Button.new()
	confirm_btn.name = "GeoConfirm"
	confirm_btn.text = "已导入" if bool(state.get("confirmed", false)) else "确认导入"
	confirm_btn.disabled = bool(state.get("confirmed", false))
	confirm_btn.focus_mode = Control.FOCUS_NONE
	confirm_btn.custom_minimum_size = Vector2(0, 40)
	confirm_btn.add_theme_font_size_override("font_size", 16)
	confirm_btn.pressed.connect(_on_geo_confirm_import.bind(pw))
	root_box.add_child(confirm_btn)
	_apply_theme_control(bar)
	_apply_ui_font_scale_to_tree(bar)


func _on_geo_group_toggled(active: bool, pw: Window, kind: String) -> void:
	if not is_instance_valid(pw) or not pw.has_meta("geometry_builder_state"):
		return
	var state: Dictionary = pw.get_meta("geometry_builder_state")
	state["active"][kind] = active
	_geometry_builder_regenerate(pw)


func _on_geo_add_cut(pw: Window, kind: String) -> void:
	if not is_instance_valid(pw) or not pw.has_meta("geometry_builder_state"):
		return
	var state: Dictionary = pw.get_meta("geometry_builder_state")
	var cuts: Array = state["cuts"][kind]
	cuts.append(34.0)
	state["middle_turn"][kind].append(false)
	_geometry_builder_attach_and_fit(pw)
	if bool(state["active"].get(kind, false)):
		_geometry_builder_regenerate(pw)


func _on_geo_depth_changed(value: float, pw: Window, kind: String, index: int) -> void:
	if not is_instance_valid(pw) or not pw.has_meta("geometry_builder_state"):
		return
	var state: Dictionary = pw.get_meta("geometry_builder_state")
	var cuts: Array = state["cuts"][kind]
	if index < 0 or index >= cuts.size():
		return
	cuts[index] = value
	var value_label = pw.find_child("GeoValue_%s_%d" % [kind, index], true, false)
	if value_label is Label:
		(value_label as Label).text = "%.2f%%" % value
	var token := Time.get_ticks_msec()
	pw.set_meta("geo_rebuild_token", token)
	_geometry_builder_debounce(pw, token)


func _geo_angle_selected(selected: Array, angle: float) -> bool:
	for value in selected:
		if absf(float(value) - angle) <= 1e-4:
			return true
	return false


func _geo_jumble_values(features: Dictionary, kind: String) -> Array:
	var out: Array = []
	for feature in features.get(kind, []):
		var angle := float(feature.get("jumble", 0.0))
		if angle <= 1e-4 or _geo_angle_selected(out, angle):
			continue
		out.append(angle)
	out.sort()
	return out


func _on_geo_middle_toggled(active: bool, pw: Window, kind: String, index: int) -> void:
	if not is_instance_valid(pw) or not pw.has_meta("geometry_builder_state"):
		return
	var state: Dictionary = pw.get_meta("geometry_builder_state")
	var middle_flags: Array = state["middle_turn"][kind]
	if index < 0 or index >= middle_flags.size():
		return
	middle_flags[index] = active
	var middle_btn = pw.find_child("GeoMiddle_%s_%d" % [kind, index], true, false)
	if middle_btn is CheckButton:
		(middle_btn as CheckButton).text = "是" if active else "否"
	_geometry_builder_regenerate(pw)


func _geo_turn_values(features: Dictionary, kind: String) -> Array:
	var out: Array = []
	for feature in features.get(kind, []):
		var angle := float(feature.get("turn", 0.0))
		if angle <= 1e-4 or _geo_angle_selected(out, angle):
			continue
		out.append(angle)
	out.sort()
	return out


func _on_geo_turn_toggled(active: bool, pw: Window, kind: String, angle: float) -> void:
	if not is_instance_valid(pw) or not pw.has_meta("geometry_builder_state"):
		return
	var state: Dictionary = pw.get_meta("geometry_builder_state")
	var selected: Array = state["include_turn"].get(kind, [])
	if active:
		if not _geo_angle_selected(selected, angle):
			selected.append(angle)
	else:
		var kept: Array = []
		for value in selected:
			if absf(float(value) - angle) > 1e-4:
				kept.append(value)
		selected = kept
	state["include_turn"][kind] = selected
	var turn_btn = pw.find_child("GeoTurn_%s_%d" % [kind, int(round(rad_to_deg(angle) * 100.0))], true, false)
	if turn_btn is Button:
		(turn_btn as Button).modulate = Color(1, 1, 1, 1) if active else Color(0.42, 0.42, 0.42, 0.78)
	_geometry_builder_regenerate(pw)


func _on_geo_jumble_toggled(active: bool, pw: Window, kind: String, angle: float) -> void:
	if not is_instance_valid(pw) or not pw.has_meta("geometry_builder_state"):
		return
	var state: Dictionary = pw.get_meta("geometry_builder_state")
	var selected: Array = state["include_jumble"].get(kind, [])
	if active:
		if not _geo_angle_selected(selected, angle):
			selected.append(angle)
	else:
		var kept: Array = []
		for value in selected:
			if absf(float(value) - angle) > 1e-4:
				kept.append(value)
		selected = kept
	state["include_jumble"][kind] = selected
	var jumble_btn = pw.find_child("GeoJumble_%s_%d" % [kind, int(round(rad_to_deg(angle) * 100.0))], true, false)
	if jumble_btn is Button:
		(jumble_btn as Button).modulate = Color(1, 1, 1, 1) if active else Color(0.42, 0.42, 0.42, 0.78)
	_geometry_builder_regenerate(pw)


func _on_geo_delete_cut(pw: Window, kind: String, index: int) -> void:
	if not is_instance_valid(pw) or not pw.has_meta("geometry_builder_state"):
		return
	var state: Dictionary = pw.get_meta("geometry_builder_state")
	var cuts: Array = state["cuts"][kind]
	if index < 0 or index >= cuts.size():
		return
	cuts.remove_at(index)
	var middle_flags: Array = state["middle_turn"][kind]
	if index < middle_flags.size():
		middle_flags.remove_at(index)
	_geometry_builder_attach_and_fit(pw)
	if bool(state["active"].get(kind, false)):
		_geometry_builder_regenerate(pw)


func _geometry_builder_debounce(pw: Window, token: int) -> void:
	await get_tree().create_timer(0.22).timeout
	if not is_instance_valid(pw) or not pw.has_meta("geometry_builder_state"):
		return
	if int(pw.get_meta("geo_rebuild_token", -1)) != token:
		return
	_geometry_builder_regenerate(pw)


func _geometry_builder_load_preview_def(inst: Node, target: String) -> bool:
	(inst as Node).set("defs", PuzzleDefinitions.all())
	var inst_defs: Array = (inst as Node).get("defs")
	var idx := -1
	var target_unzipped := target + ".unzipped.xml"
	if target.to_lower().ends_with(".xml"):
		target_unzipped = target.substr(0, target.length() - 4) + ".unzipped.xml"
	for i in inst_defs.size():
		var src := str(inst_defs[i].get("source", ""))
		if src == target or src == target_unzipped:
			idx = i
			break
	if idx < 0:
		return false
	(inst as Node).set("cur_idx", idx)
	(inst as Node).call("build_puzzle", inst_defs[idx])
	(inst as Node).call("_update_hud")
	return true


func _geometry_builder_regenerate(pw: Window) -> void:
	if not is_instance_valid(pw) or not pw.has_meta("geometry_builder_state"):
		return
	var state: Dictionary = pw.get_meta("geometry_builder_state")
	var xml: String = GeometryBuilder.build_xml(
		state["features"], state["active"], state["cuts"], str(state["name"]),
		state["include_jumble"], state["include_turn"], state["middle_turn"])
	if xml.is_empty():
		_show_message("几何体构建失败")
		return
	var target := str(state["output"])
	var writer := FileAccess.open(target, FileAccess.WRITE)
	if writer == null:
		_show_message("几何体构建失败: 无法更新魔方文件")
		return
	writer.store_string(xml)
	writer.close()
	var old_cache := _geometry_preview_cache_path(target)
	if not old_cache.is_empty() and FileAccess.file_exists(old_cache):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(old_cache))
	var inst = pw.get_meta("puzzle_instance", null)
	if not (inst is Node):
		return
	if not _geometry_builder_load_preview_def(inst as Node, target):
		_show_message("几何魔方已更新，但无法重新加载")


func _on_geo_confirm_import(pw: Window) -> void:
	if not is_instance_valid(pw) or not pw.has_meta("geometry_builder_state"):
		return
	var state: Dictionary = pw.get_meta("geometry_builder_state")
	if bool(state.get("confirmed", false)):
		return
	var base_name := str(state.get("source_stem", "geometry")).validate_filename()
	if base_name.is_empty():
		base_name = "geometry"
	var target := PuzzleDefinitions.SHARED_DIR + "/" + base_name + "_geometry.xml"
	var serial := 2
	while FileAccess.file_exists(target):
		target = PuzzleDefinitions.SHARED_DIR + "/%s_geometry_%d.xml" % [base_name, serial]
		serial += 1
	var xml: String = GeometryBuilder.build_xml(
		state["features"], state["active"], state["cuts"], str(state["name"]),
		state["include_jumble"], state["include_turn"], state["middle_turn"])
	if xml.is_empty():
		_show_message("几何体构建失败")
		return
	var writer := FileAccess.open(target, FileAccess.WRITE)
	if writer == null:
		_show_message("导入失败: 无法写入 Downloads")
		return
	writer.store_string(xml)
	writer.close()
	var preview := str(state.get("preview", ""))
	_remove_geometry_preview_files(preview)
	state["output"] = target
	state["confirmed"] = true
	var inst = pw.get_meta("puzzle_instance", null)
	if inst is Node:
		_geometry_builder_load_preview_def(inst as Node, target)
	defs = PuzzleDefinitions.all()
	_rebuild_puzzle_buttons()
	var confirm_btn = pw.find_child("GeoConfirm", true, false)
	if confirm_btn is Button:
		(confirm_btn as Button).disabled = true
		(confirm_btn as Button).text = "已导入"
	_show_desktop_toast("已导入到 Downloads: " + target.get_file(), 3.2)


func _open_target_path(target: String) -> void:
	var idx := _find_def_index_for_target(target)
	if idx < 0:
		_show_message("快捷方式指向的魔方文件无法加载: \n" + target)
		return
	_open_puzzle_window_for_def(idx)


func _open_puzzle_window_for_def(idx: int) -> void:
	if not desktop_shell_active or idx < 0 or idx >= defs.size():
		return
	var target := str(defs[idx].get("source", ""))
	var pw := Window.new()
	pw.title = "Link Cube  ·  " + _display_name(defs[idx])
	var ui_k := desktop_ui_scale
	pw.size = Vector2i(int(round(740.0 * ui_k)), int(round(420.0 * ui_k)))
	var count := desktop_windows.size()
	pw.position = Vector2i(
		int(round((12.0 + 24.0 * (count % 6)) * ui_k)),
		int(round((78.0 + 24.0 * (count % 5)) * ui_k)))
	pw.min_size = Vector2i(int(round(500.0 * ui_k)), int(round(340.0 * ui_k)))
	pw.borderless = true
	pw.set_meta("app_title", _display_name(defs[idx]))
	var app_icon_path := _model_icon_path(target)
	pw.set_meta("app_icon", app_icon_path.get_file() if not app_icon_path.is_empty() \
		and _ui_texture_exists(app_icon_path) else "icon_puzzle.png")
	pw.close_requested.connect(_close_puzzle_window.bind(pw))
	pw.focus_entered.connect(_on_puzzle_window_focus.bind(pw))
	add_child(pw)
	pw.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var holder := SubViewportContainer.new()
	holder.name = "PuzzleViewportHost"
	holder.stretch = true
	holder.position = Vector2(0, 32)
	holder.size = Vector2(740, 388)
	holder.set_meta("titlebar_height", 32.0)
	pw.add_child(holder)
	var sv := SubViewport.new()
	sv.name = "PuzzleViewport"
	sv.size = Vector2i(740, 388)
	sv.own_world_3d = true
	sv.handle_input_locally = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	holder.add_child(sv)
	var inst = load("res://main.tscn").instantiate()
	inst.embedded_mode = true
	inst.start_puzzle_source = target
	inst.tracking_font_choice = tracking_font_choice
	inst.ui_font_scale = ui_font_scale
	inst.window_host = self
	sv.add_child(inst)
	pw.set_meta("puzzle_instance", inst)
	_build_window_titlebar(pw, defs[idx])
	_build_window_resize_handles(pw)
	pw.set_meta("puzzle_viewport", sv)
	pw.size_changed.connect(_fit_puzzle_viewport.bind(pw, holder, sv))
	pw.size_changed.connect(_resize_window_titlebar.bind(pw))
	_fit_puzzle_viewport(pw, holder, sv)
	desktop_windows.append(pw)
	desktop_focused_window = pw
	pw.grab_focus()
	_refresh_dock_tasks()
	_desktop_tick()


func _close_puzzle_window(pw: Window) -> void:
	desktop_windows.erase(pw)
	if desktop_focused_window == pw:
		desktop_focused_window = null
	var removed_preview := false
	if is_instance_valid(pw) and pw.has_meta("geometry_builder_state"):
		var geo_state: Dictionary = pw.get_meta("geometry_builder_state")
		if not bool(geo_state.get("confirmed", false)):
			_remove_geometry_preview_files(str(geo_state.get("preview", "")))
			removed_preview = true
	if is_instance_valid(pw):
		pw.queue_free()
	if removed_preview:
		defs = PuzzleDefinitions.all()
		_rebuild_puzzle_buttons()
	_refresh_dock_tasks()
	_desktop_tick()


func _on_puzzle_window_focus(pw: Window) -> void:
	if not is_instance_valid(pw):
		return
	if not desktop_windows.has(pw):
		return
	if desktop_windows.size() > 0 and desktop_windows[desktop_windows.size() - 1] == pw \
			and desktop_focused_window == pw:
		return
	desktop_windows.erase(pw)
	desktop_windows.append(pw)
	desktop_focused_window = pw
	pw.grab_focus()
	_desktop_tick()


func _set_puzzle_windows_visible(v: bool) -> void:
	for w in desktop_windows:
		if is_instance_valid(w):
			w.visible = v
			if not v:
				var sv = w.get_meta("puzzle_viewport", null)
				if sv is SubViewport:
					sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if v:
		_desktop_tick()


func _fit_puzzle_viewport(pw: Window, holder: SubViewportContainer, sv: SubViewport) -> void:
	if not is_instance_valid(pw) or not is_instance_valid(holder) or not is_instance_valid(sv):
		return
	var root_scale := get_viewport().get_final_transform().get_scale().x
	if root_scale < 0.01:
		root_scale = 1.0
	var titlebar_h := float(holder.get_meta("titlebar_height", 0.0))
	var builder_bar_w := 260.0 if pw.has_meta("geometry_builder_state") else 0.0
	var want_size := Vector2(maxf(1.0, float(pw.size.x) - builder_bar_w) * root_scale,
		maxf(1.0, float(pw.size.y) - titlebar_h) * root_scale)
	if holder.has_meta("fit_scale") \
			and is_equal_approx(float(holder.get_meta("fit_scale")), root_scale) \
			and holder.size.distance_to(want_size) < 0.5:
		return
	holder.scale = Vector2(1.0 / root_scale, 1.0 / root_scale)
	holder.position = Vector2(0.0, titlebar_h)
	holder.size = want_size
	holder.set_meta("fit_scale", root_scale)


func _build_window_titlebar(pw: Window, def: Dictionary) -> void:
	var tb := PanelContainer.new()
	tb.name = "Win11WindowTitlebar"
	tb.position = Vector2.ZERO
	tb.size = Vector2(pw.size.x, 32)
	tb.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.12, 0.98)
	sb.border_color = Color(0.28, 0.32, 0.43, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 10
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	tb.add_theme_stylebox_override("panel", sb)
	pw.add_child(tb)
	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 0)
	tb.add_child(hb)
	var lbl := Label.new()
	lbl.text = "Link Cube  ·  " + _display_name(def)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.clip_text = true
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.94, 0.95, 1.0))
	hb.add_child(lbl)
	var min_btn := _make_titlebar_button("─", "最小化")
	min_btn.pressed.connect(_minimize_puzzle_window.bind(pw))
	hb.add_child(min_btn)
	var max_btn := _make_titlebar_button("□", "最大化 / 还原")
	max_btn.pressed.connect(_toggle_puzzle_window_maximize.bind(pw))
	hb.add_child(max_btn)
	var close_btn := _make_titlebar_button("✕", "关闭")
	close_btn.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	close_btn.pressed.connect(_close_puzzle_window.bind(pw))
	hb.add_child(close_btn)
	tb.gui_input.connect(_on_titlebar_gui_input.bind(pw))
	_apply_ui_font_scale_to_tree(tb)
	pw.set_meta("titlebar", tb)


func _build_window_resize_handles(pw: Window) -> void:
	_add_window_resize_handle(pw, "right", 1.0, 1.0, 0.0, 1.0, -14, 0, 32, 0,
		Control.CURSOR_HSIZE)
	_add_window_resize_handle(pw, "left", 0.0, 0.0, 0.0, 1.0, 0, 14, 32, 0,
		Control.CURSOR_HSIZE)
	_add_window_resize_handle(pw, "bottom", 0.0, 1.0, 1.0, 1.0, 0, 0, -14, 0,
		Control.CURSOR_VSIZE)
	_add_window_resize_handle(pw, "top", 0.0, 1.0, 0.0, 0.0, 0, 0, 0, 10,
		Control.CURSOR_VSIZE)
	_add_window_resize_handle(pw, "bottom_left", 0.0, 0.0, 1.0, 1.0, 0, 24, -24, 0,
		Control.CURSOR_BDIAGSIZE)
	_add_window_resize_handle(pw, "bottom_right", 1.0, 1.0, 1.0, 1.0, -24, 0, -24, 0,
		Control.CURSOR_FDIAGSIZE)
	_add_window_resize_handle(pw, "top_left", 0.0, 0.0, 0.0, 0.0, 0, 24, 0, 24,
		Control.CURSOR_FDIAGSIZE)


func _add_window_resize_handle(pw: Window, edges: String,
		al: float, ar: float, at: float, ab: float,
		ol: float, orr: float, ot: float, ob: float, cursor_shape: int) -> void:
	var h := Control.new()
	h.name = "ResizeHandle_" + edges
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	h.mouse_default_cursor_shape = cursor_shape
	h.anchor_left = al
	h.anchor_right = ar
	h.anchor_top = at
	h.anchor_bottom = ab
	h.offset_left = ol
	h.offset_right = orr
	h.offset_top = ot
	h.offset_bottom = ob
	h.z_index = 40
	h.gui_input.connect(_on_window_resize_gui_input.bind(pw, edges))
	pw.add_child(h)


func _on_window_resize_gui_input(event: InputEvent, pw: Window, edges: String) -> void:
	if not is_instance_valid(pw):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			resize_window = pw
			resize_edges = edges
			resize_start_mouse = get_viewport().get_mouse_position()
			resize_start_rect = Rect2(Vector2(pw.position), Vector2(pw.size))
		elif resize_window == pw:
			resize_window = null
			resize_edges = ""
			_desktop_tick()
	elif event is InputEventMouseMotion and resize_window == pw:
		_apply_window_resize(pw, get_viewport().get_mouse_position())


func _apply_window_resize(pw: Window, mouse: Vector2) -> void:
	if not is_instance_valid(pw):
		return
	var delta := mouse - resize_start_mouse
	var left := resize_start_rect.position.x
	var top := resize_start_rect.position.y
	var right := resize_start_rect.end.x
	var bottom := resize_start_rect.end.y
	var vr := get_viewport().get_visible_rect().size
	var minw := float(pw.min_size.x)
	var minh := float(pw.min_size.y)
	if resize_edges.contains("left"):
		left = clampf(left + delta.x, 0.0, maxf(0.0, right - minw))
	if resize_edges.contains("right"):
		right = clampf(right + delta.x, left + minw, vr.x)
	if resize_edges.contains("top"):
		top = clampf(top + delta.y, 0.0, maxf(0.0, bottom - minh))
	if resize_edges.contains("bottom"):
		bottom = clampf(bottom + delta.y, top + minh, vr.y)
	pw.position = Vector2i(roundi(left), roundi(top))
	pw.size = Vector2i(roundi(right - left), roundi(bottom - top))


func _make_titlebar_button(text: String, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(46, 30)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color(0.90, 0.92, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0, 0, 0, 0)
	n.border_color = Color(0, 0, 0, 0)
	n.set_border_width_all(0)
	n.set_content_margin_all(0)
	var h := StyleBoxFlat.new()
	h.bg_color = Color(1, 1, 1, 0.16)
	h.border_color = Color(0, 0, 0, 0)
	h.set_border_width_all(0)
	h.set_content_margin_all(0)
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(1, 1, 1, 0.25)
	pressed.border_color = Color(0, 0, 0, 0)
	pressed.set_border_width_all(0)
	pressed.set_content_margin_all(0)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", n)
	return b


func _resize_window_titlebar(pw: Window) -> void:
	if not is_instance_valid(pw):
		return
	var tb = pw.get_meta("titlebar", null)
	if tb is Control:
		tb.size.x = pw.size.x


func _on_titlebar_gui_input(event: InputEvent, pw: Window) -> void:
	if not is_instance_valid(pw):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			titlebar_drag_window = pw
			titlebar_drag_grab = get_viewport().get_mouse_position() - Vector2(pw.position)
		elif titlebar_drag_window == pw:
			titlebar_drag_window = null
	elif event is InputEventMouseMotion and titlebar_drag_window == pw:
		var np := get_viewport().get_mouse_position() - titlebar_drag_grab
		pw.position = Vector2i(int(round(np.x)), int(round(np.y)))


func _toggle_puzzle_window_maximize(pw: Window) -> void:
	if not is_instance_valid(pw):
		return
	var vr := get_viewport().get_visible_rect().size
	if pw.position == Vector2i.ZERO and pw.size.x >= int(vr.x) - 1 and pw.size.y >= int(vr.y) - 1:
		exit_puzzle_fullscreen(pw)
		return
	pw.set_meta("restore_rect", [pw.position, pw.size])
	pw.position = Vector2i.ZERO
	pw.size = Vector2i(int(vr.x), int(vr.y))
	pw.set_meta("snap_prev_pos", pw.position)
	pw.set_meta("snap_prev_size", pw.size)
	_desktop_tick()


func _desktop_tick() -> void:
	if not desktop_shell_active:
		return
	var vr := get_viewport().get_visible_rect()
	var any_full_before := false
	for wb in desktop_windows:
		if is_instance_valid(wb) and wb.visible and wb.position == Vector2i.ZERO \
				and wb.size.x >= int(vr.size.x) - 1 and wb.size.y >= int(vr.size.y) - 1:
			any_full_before = true
			break
	var work_bottom := vr.size.y - (0.0 if any_full_before else _desktop_dock_reserved() * desktop_ui_scale)
	var i := 0
	while i < desktop_windows.size():
		var w = desktop_windows[i]
		if not is_instance_valid(w):
			desktop_windows.remove_at(i)
			continue
		if w.visible:
			var holder = w.get_node_or_null("PuzzleViewportHost")
			var vsv = w.get_meta("puzzle_viewport", null)
			if holder is SubViewportContainer and vsv is SubViewport:
				_fit_puzzle_viewport(w, holder, vsv)
			if w.size.x > int(vr.size.x):
				w.size.x = int(vr.size.x)
			if w.size.y > int(work_bottom):
				w.size.y = int(work_bottom)
			var px := clampf(float(w.position.x), 0.0, maxf(0.0, vr.size.x - w.size.x))
			var py := clampf(float(w.position.y), 0.0, maxf(0.0, work_bottom - w.size.y))
			if w.position != Vector2i(int(px), int(py)):
				w.position = Vector2i(int(px), int(py))
		i += 1
	var any_full := false
	for wf in desktop_windows:
		if not is_instance_valid(wf):
			continue
		var is_full: bool = wf.visible and wf.position == Vector2i.ZERO \
			and wf.size.x >= int(vr.size.x) - 1 and wf.size.y >= int(vr.size.y) - 1
		if is_full:
			any_full = true
		if bool(wf.get_meta("was_fullscreen", false)) != is_full:
			wf.set_meta("was_fullscreen", is_full)
			var svf = wf.get_meta("puzzle_viewport", null)
			if svf is SubViewport and svf.get_child_count() > 0:
				var inst = svf.get_child(0)
				if inst.has_method("set_window_fullscreen"):
					inst.set_window_fullscreen(is_full)
	if desktop_dock != null:
		desktop_dock.visible = not any_full
	# 遮挡剔除: 被更高层窗口覆盖的窗口停止更新自己的 Viewport。
	for k in desktop_windows.size():
		var wk = desktop_windows[k]
		if not is_instance_valid(wk) or not wk.visible:
			continue
		var rect := Rect2(Vector2(wk.position), Vector2(wk.size))
		var covered := false
		for j in range(k + 1, desktop_windows.size()):
			var wj = desktop_windows[j]
			if not is_instance_valid(wj) or not wj.visible:
				continue
			var rect_j := Rect2(Vector2(wj.position), Vector2(wj.size))
			if rect.intersects(rect_j):
				covered = true
				break
		var sv = wk.get_meta("puzzle_viewport", null)
		if sv is SubViewport:
			var target_mode: int = SubViewport.UPDATE_DISABLED if covered else SubViewport.UPDATE_ALWAYS
			if sv.render_target_update_mode != target_mode:
				sv.render_target_update_mode = target_mode


func exit_puzzle_fullscreen(pw: Window) -> void:
	if not is_instance_valid(pw):
		return
	var restore = pw.get_meta("restore_rect", null)
	if restore is Array and (restore as Array).size() == 2:
		pw.position = restore[0]
		pw.size = restore[1]
	else:
		pw.size = Vector2i(int(round(740.0 * desktop_ui_scale)),
			int(round(420.0 * desktop_ui_scale)))
		pw.position = Vector2i(int(round(12.0 * desktop_ui_scale)),
			int(round(78.0 * desktop_ui_scale)))
	pw.remove_meta("restore_rect")
	pw.set_meta("snap_prev_pos", pw.position)
	pw.set_meta("snap_prev_size", pw.size)
	_desktop_tick()


func _set_start_menu_visible(v: bool) -> void:
	if puzzle_list_panel == null:
		return
	if v and fm_panel != null and fm_panel.visible:
		fm_panel.visible = false
	puzzle_list_panel.visible = v
	_set_puzzle_windows_visible(not v)
	if v:
		if start_search_edit != null:
			start_search_edit.text = ""
		_filter_start_menu("")
		_refresh_puzzle_list()
		puzzle_list_panel.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(puzzle_list_panel, "modulate:a", 1.0, 0.12)
		if start_search_edit != null and not OS.has_feature("mobile"):
			start_search_edit.call_deferred("grab_focus")
	else:
		puzzle_list_panel.modulate.a = 1.0


func _toggle_start_menu() -> void:
	if puzzle_list_panel == null:
		return
	_set_start_menu_visible(not puzzle_list_panel.visible)


func _toggle_file_manager() -> void:
	if fm_panel == null:
		return
	if fm_panel.visible:
		_close_file_manager()
		return
	if puzzle_list_panel != null and puzzle_list_panel.visible:
		_set_start_menu_visible(false)
	_set_puzzle_windows_visible(false)
	_fm_navigate(fm_current_dir)
	fm_panel.visible = true
	desktop_root.move_child(fm_panel, desktop_root.get_child_count() - 1)


func _close_file_manager() -> void:
	if fm_panel != null:
		fm_panel.visible = false
	_set_puzzle_windows_visible(true)


func _fm_up() -> void:
	var dir := fm_current_dir
	if _is_saf_path(dir):
		var parent_saf := _saf_parent_dir(dir)
		if parent_saf != dir:
			_fm_navigate(parent_saf)
		return
	if dir == storage_root or dir == storage_root + "/":
		return
	var parent := dir.get_base_dir()
	if parent.begins_with(storage_root):
		_fm_navigate(parent)


func _fm_navigate(dir: String) -> void:
	if fm_list == null:
		return
	if fm_path_label == null:
		return
	_fm_navigate_async(dir)


func _is_saf_path(path: String) -> bool:
	return path.begins_with("content://")


func _saf_tree_of(path: String) -> String:
	var h := path.find("#")
	return path.substr(0, h) if h >= 0 else path


func _saf_rel_of(path: String) -> String:
	var h := path.find("#")
	if h < 0:
		return ""
	return path.substr(h + 1).trim_prefix("/").trim_suffix("/")


func _saf_join(dir_path: String, item_name: String) -> String:
	if dir_path.ends_with("#"):
		return dir_path + item_name
	return dir_path.trim_suffix("/") + "/" + item_name


func _saf_parent_dir(path: String) -> String:
	var h := path.find("#")
	if h < 0:
		return path
	var base := path.substr(0, h + 1)
	var rel := path.substr(h + 1).trim_suffix("/")
	var cut := rel.rfind("/")
	if cut < 0:
		return base
	return base + rel.substr(0, cut) + "/"


func _fm_display_path(dir: String) -> String:
	if _is_saf_path(dir):
		var root_name := saf_folder_name if not saf_folder_name.is_empty() else "手机文件夹"
		var rel := _saf_rel_of(dir)
		return root_name + "/" + (rel + "/" if not rel.is_empty() else "")
	return dir.trim_suffix("/") + "/"


func _fm_join_path(dir_path: String, item_name: String) -> String:
	if _is_saf_path(dir_path):
		return _saf_join(dir_path, item_name)
	return dir_path.path_join(item_name)


func _fm_file_exists_any(path: String) -> bool:
	if _is_saf_path(path):
		return FileAccess.file_exists(path)
	return FileAccess.file_exists(path)


func _fm_dir_writable(dir_path: String) -> bool:
	if _is_saf_path(dir_path):
		return fm_saf_doc_map.has(dir_path)
	return dir_path.begins_with(storage_root + "/")


func _saf_label_for_uri(uri: String) -> String:
	var decoded := uri.uri_decode()
	var tail := decoded
	var pos := decoded.find("/tree/")
	if pos >= 0:
		tail = decoded.substr(pos + 6)
	var colon := tail.rfind(":")
	if colon >= 0:
		tail = tail.substr(colon + 1)
	tail = tail.trim_suffix("/")
	if tail.is_empty():
		return "手机文件夹"
	return tail.get_file() if tail.contains("/") else tail


func _saf_update_folder_permission(uri: String, persist: bool) -> bool:
	if not OS.has_feature("mobile") or uri.is_empty():
		return false
	var runtime = Engine.get_singleton("AndroidRuntime")
	if runtime == null:
		return false
	if runtime.has_method("updatePersistableUriPermission"):
		var updated = runtime.updatePersistableUriPermission(uri, persist)
		if bool(updated):
			return true
	# Some providers only grant read access for persistable URIs. Try the
	# read+write flags first, then fall back to read-only through ContentResolver.
	var activity = runtime.getActivity()
	if activity == null:
		return false
	var resolver = activity.getContentResolver()
	var UriClass = JavaClassWrapper.wrap("android.net.Uri")
	var parsed = UriClass.parse(uri)
	if parsed == null:
		return false
	JavaClassWrapper.get_exception()
	for flags in ([3, 1] if persist else [3, 1]):
		if persist:
			resolver.takePersistableUriPermission(parsed, flags)
		else:
			resolver.releasePersistableUriPermission(parsed, flags)
		if JavaClassWrapper.get_exception() == null:
			return true
	return false


func _saf_tree_document_id(tree_uri: String) -> String:
	if not OS.has_feature("mobile"):
		return ""
	var runtime = Engine.get_singleton("AndroidRuntime")
	if runtime == null:
		return ""
	var UriClass = JavaClassWrapper.wrap("android.net.Uri")
	var DocumentsContract = JavaClassWrapper.wrap("android.provider.DocumentsContract")
	var tree = UriClass.parse(tree_uri)
	if tree == null:
		return ""
	return str(DocumentsContract.getTreeDocumentId(tree))


func _saf_current_doc_id(dir_path: String) -> String:
	if fm_saf_doc_map.has(dir_path):
		return str(fm_saf_doc_map[dir_path])
	if _is_saf_path(dir_path) and _saf_rel_of(dir_path).is_empty():
		var doc_id := _saf_tree_document_id(_saf_tree_of(dir_path))
		if not doc_id.is_empty():
			fm_saf_doc_map[dir_path] = doc_id
		return doc_id
	return ""


func _saf_name_from_document_id(doc_id: String) -> String:
	var name := doc_id
	var slash := name.rfind("/")
	if slash >= 0:
		name = name.substr(slash + 1)
	else:
		var colon := name.rfind(":")
		if colon >= 0:
			name = name.substr(colon + 1)
	return name


func _saf_list_children(tree_uri: String, parent_doc_id: String) -> Array:
	var out: Array = []
	if not OS.has_feature("mobile"):
		return out
	var runtime = Engine.get_singleton("AndroidRuntime")
	if runtime == null:
		return out
	var activity = runtime.getActivity()
	if activity == null:
		return out
	var resolver = activity.getContentResolver()
	var UriClass = JavaClassWrapper.wrap("android.net.Uri")
	var DocumentsContract = JavaClassWrapper.wrap("android.provider.DocumentsContract")
	var tree = UriClass.parse(tree_uri)
	if tree == null:
		return out
	var children_uri = DocumentsContract.buildChildDocumentsUriUsingTree(tree, parent_doc_id)
	var projection: Array[String] = ["document_id", "display_name", "mime_type", "size"]
	var no_args: Array[String] = []
	var cursor = resolver.query(children_uri, projection, "", no_args, "")
	if cursor == null:
		return out
	var id_idx: int = cursor.getColumnIndex("document_id")
	var name_idx: int = cursor.getColumnIndex("display_name")
	var mime_idx: int = cursor.getColumnIndex("mime_type")
	var size_idx: int = cursor.getColumnIndex("size")
	while cursor.moveToNext():
		if id_idx < 0 or name_idx < 0:
			continue
		var raw_id = cursor.getString(id_idx)
		if raw_id == null:
			continue
		var doc_id := str(raw_id)
		if doc_id.is_empty():
			continue
		var raw_name = cursor.getString(name_idx) if name_idx >= 0 else null
		var display_name := str(raw_name) if raw_name != null else ""
		if display_name.is_empty() or display_name == "<null>" or display_name == "null":
			display_name = _saf_name_from_document_id(doc_id)
		if display_name.is_empty():
			continue
		var mime := str(cursor.getString(mime_idx)) if mime_idx >= 0 else ""
		var item_size := int(cursor.getLong(size_idx)) if size_idx >= 0 else 0
		out.append({"doc_id": doc_id, "name": display_name,
			"is_dir": mime == "vnd.android.document/directory", "size": item_size})
	cursor.close()
	return out


func _saf_delete_document(path: String, doc_id: String) -> bool:
	if not OS.has_feature("mobile") or doc_id.is_empty():
		return false
	var runtime = Engine.get_singleton("AndroidRuntime")
	if runtime == null:
		return false
	var activity = runtime.getActivity()
	if activity == null:
		return false
	var resolver = activity.getContentResolver()
	var UriClass = JavaClassWrapper.wrap("android.net.Uri")
	var DocumentsContract = JavaClassWrapper.wrap("android.provider.DocumentsContract")
	var tree = UriClass.parse(_saf_tree_of(path))
	if tree == null:
		return false
	var doc_uri = DocumentsContract.buildDocumentUriUsingTree(tree, doc_id)
	return bool(DocumentsContract.deleteDocument(resolver, doc_uri))


func _saf_mime_for_file(file_name: String) -> String:
	var low := file_name.to_lower()
	if low.ends_with(".xml"):
		return "application/xml"
	if low.ends_with(".zip"):
		return "application/zip"
	if low.ends_with(".png"):
		return "image/png"
	if low.ends_with(".jpg") or low.ends_with(".jpeg"):
		return "image/jpeg"
	if low.ends_with(".txt") or low.ends_with(".cfg"):
		return "text/plain"
	return "*/*"


func _saf_unique_file_name(dir_path: String, file_name: String) -> String:
	var names: Dictionary = {}
	var doc_id := _saf_current_doc_id(dir_path)
	for entry in _saf_list_children(_saf_tree_of(dir_path), doc_id):
		names[str(entry.get("name", "")).to_lower()] = true
	if not names.has(file_name.to_lower()):
		return file_name
	var stem := file_name.get_basename()
	var ext := file_name.substr(stem.length())
	var serial := 2
	var candidate := "%s (%d)%s" % [stem, serial, ext]
	while names.has(candidate.to_lower()):
		serial += 1
		candidate = "%s (%d)%s" % [stem, serial, ext]
	return candidate


func _saf_create_document_with_bytes(dir_path: String, file_name: String, data: PackedByteArray) -> bool:
	if not OS.has_feature("mobile"):
		return false
	var parent_doc_id := _saf_current_doc_id(dir_path)
	if parent_doc_id.is_empty():
		return false
	var runtime = Engine.get_singleton("AndroidRuntime")
	if runtime == null:
		return false
	var activity = runtime.getActivity()
	if activity == null:
		return false
	var resolver = activity.getContentResolver()
	var UriClass = JavaClassWrapper.wrap("android.net.Uri")
	var DocumentsContract = JavaClassWrapper.wrap("android.provider.DocumentsContract")
	var tree = UriClass.parse(_saf_tree_of(dir_path))
	if tree == null:
		return false
	var parent_uri = DocumentsContract.buildDocumentUriUsingTree(tree, parent_doc_id)
	var new_uri = DocumentsContract.createDocument(resolver, parent_uri,
		_saf_mime_for_file(file_name), file_name)
	if new_uri == null:
		return false
	var doc_uri := str(new_uri.toString())
	var writer := FileAccess.open(doc_uri, FileAccess.WRITE)
	if writer == null:
		DocumentsContract.deleteDocument(resolver, new_uri)
		return false
	var wrote := writer.store_buffer(data)
	writer.close()
	if not wrote or FileAccess.get_size(doc_uri) != data.size():
		DocumentsContract.deleteDocument(resolver, new_uri)
		return false
	return true


func _refresh_saf_interop_ui() -> void:
	if settings_interop_check == null:
		return
	var can_use := OS.has_feature("mobile")
	settings_interop_check.disabled = not can_use
	settings_interop_check.visible = can_use
	settings_interop_check.set_pressed_no_signal(saf_folder_enabled)
	if settings_interop_hint != null:
		if can_use:
			settings_interop_hint.text = "开启后会申请系统文件夹授权，在文件管理器中访问手机公共文件夹。"
		else:
			settings_interop_hint.text = "电脑版与电脑共用软件文件夹，点击“互通文件夹”可在软件文件管理器中打开。"
	if not can_use:
		settings_interop_check.tooltip_text = "仅在 Android 手机上可用"
	elif saf_folder_enabled:
		settings_interop_check.tooltip_text = "互通已开启: " + saf_folder_name
	else:
		settings_interop_check.tooltip_text = "开启后申请系统文件夹授权，开启手机文件夹互通"


func _on_saf_interop_toggled(enabled: bool) -> void:
	if not OS.has_feature("mobile"):
		saf_folder_enabled = false
		_refresh_saf_interop_ui()
		return
	if enabled:
		if saf_folder_uri.is_empty():
			saf_folder_pending_enable = true
			saf_folder_enabled = false
			_choose_saf_folder()
			return
		saf_folder_pending_enable = false
		saf_folder_enabled = true
		_save_desktop_settings()
		_refresh_saf_interop_ui()
		_show_desktop_toast("互通已开启: " + saf_folder_name, 2.6)
		if fm_panel != null and fm_panel.visible:
			fm_saf_doc_map.clear()
			_fm_navigate(saf_folder_uri + "#")
	else:
		saf_folder_pending_enable = false
		saf_folder_enabled = false
		_save_desktop_settings()
		_refresh_saf_interop_ui()
		if _is_saf_path(fm_current_dir):
			fm_current_dir = storage_root
			if fm_panel != null and fm_panel.visible:
				_fm_navigate(storage_root)
		_show_desktop_toast("互通已关闭", 2.2)


func _on_saf_folder_canceled() -> void:
	if saf_folder_pending_enable:
		saf_folder_pending_enable = false
		saf_folder_enabled = false
		_refresh_saf_interop_ui()


func _choose_saf_folder() -> void:
	if saf_folder_dialog != null:
		saf_folder_dialog.popup_centered_ratio(0.65)


func _on_saf_folder_selected(uri: String) -> void:
	if not uri.begins_with("content://"):
		_show_message("没有获得可用的文件夹授权")
		return
	if not saf_folder_uri.is_empty() and saf_folder_uri != uri:
		_saf_update_folder_permission(saf_folder_uri, false)
	_saf_update_folder_permission(uri, true)
	saf_folder_uri = uri
	saf_folder_name = _saf_label_for_uri(uri)
	saf_folder_enabled = true
	saf_folder_pending_enable = false
	fm_saf_doc_map.clear()
	_save_desktop_settings()
	_refresh_saf_interop_ui()
	_show_desktop_toast("互通已开启: " + saf_folder_name, 2.6)
	_fm_navigate(uri + "#")


func _on_desktop_open_interop_folder() -> void:
	var folder := PuzzleDefinitions.SHARED_DIR
	DirAccess.make_dir_recursive_absolute(folder)
	if settings_panel != null and settings_panel.visible:
		settings_panel.visible = false
	if fm_panel == null:
		return
	if not fm_panel.visible:
		_toggle_file_manager()
	else:
		desktop_root.move_child(fm_panel, desktop_root.get_child_count() - 1)
	_fm_navigate(folder)


func _on_fm_phone_folder_pressed() -> void:
	if saf_folder_uri.is_empty():
		_on_saf_interop_toggled(true)
		return
	if not saf_folder_enabled:
		_on_saf_interop_toggled(true)
	fm_saf_doc_map.clear()
	_fm_navigate(saf_folder_uri + "#")


func _fm_navigate_saf(dir_path: String) -> void:
	if not dir_path.contains("#"):
		dir_path += "#"
	var tree_uri := _saf_tree_of(dir_path)
	var doc_id := _saf_current_doc_id(dir_path)
	fm_current_dir = dir_path
	fm_path_label.text = _ui_safe_text(_fm_display_path(dir_path))
	for c in fm_list.get_children():
		fm_list.remove_child(c)
		c.queue_free()
	if doc_id.is_empty():
		_show_desktop_toast("文件夹授权已失效，请重新选择手机文件夹", 3.0)
		return
	var entries := _saf_list_children(tree_uri, doc_id)
	var dirs: Array = []
	var files: Array = []
	for entry in entries:
		if bool(entry.get("is_dir", false)):
			dirs.append(entry)
		else:
			files.append(entry)
	dirs.sort_custom(func(a, b): return str(a["name"]).to_lower() < str(b["name"]).to_lower())
	files.sort_custom(func(a, b): return str(a["name"]).to_lower() < str(b["name"]).to_lower())
	for entry in dirs:
		var child_dir := _saf_join(dir_path, str(entry["name"])) + "/"
		fm_saf_doc_map[child_dir] = str(entry["doc_id"])
		var b := Button.new()
		b.text = "▸ " + _ui_safe_text(str(entry["name"]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(_fm_navigate.bind(child_dir))
		fm_list.add_child(b)
	for entry in files:
		var child_path := _saf_join(dir_path, str(entry["name"]))
		fm_saf_doc_map[child_path] = str(entry["doc_id"])
		var low := str(entry["name"]).to_lower()
		var tag := "·  "
		if low.ends_with(".xml"):
			tag = "◆  "
		elif low.ends_with(".zip") or low.ends_with(".lcub"):
			tag = "▣  "
		var b2 := Button.new()
		b2.text = tag + _ui_safe_text(str(entry["name"]))
		b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b2.focus_mode = Control.FOCUS_NONE
		b2.custom_minimum_size = Vector2(0, 34)
		b2.add_theme_font_size_override("font_size", 15)
		b2.pressed.connect(_fm_file_clicked.bind(child_path))
		fm_list.add_child(b2)
	if dirs.is_empty() and files.is_empty():
		var empty := Label.new()
		empty.text = "(空文件夹)"
		empty.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
		fm_list.add_child(empty)
	_apply_ui_font_scale_to_tree(fm_list)
	_fm_update_clipboard_ui()


func _fm_navigate_async(dir: String) -> void:
	if dir.begins_with("content://"):
		_fm_navigate_saf(dir)
		return
	if not DirAccess.dir_exists_absolute(dir):
		dir = storage_root
	fm_current_dir = dir
	fm_path_label.text = _ui_safe_text(_fm_display_path(dir))
	for c in fm_list.get_children():
		fm_list.remove_child(c)
		c.queue_free()
	var da := DirAccess.open(dir)
	if da == null:
		return
	var dirs: Array = []
	var files: Array = []
	da.list_dir_begin()
	var n := da.get_next()
	while n != "":
		if not n.begins_with("."):
			if da.current_is_dir():
				dirs.append(n)
			else:
				files.append(n)
		n = da.get_next()
	da.list_dir_end()
	dirs.sort()
	files.sort()
	for d in dirs:
		var b := Button.new()
		b.text = "▸  " + _ui_safe_text(str(d))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(_fm_navigate.bind(dir.path_join(str(d))))
		fm_list.add_child(b)
	for f in files:
		var low := str(f).to_lower()
		var b2 := Button.new()
		var tag := "·  "
		if low.ends_with(".lnk"):
			tag = "↗  "
		elif low.ends_with(".xml"):
			tag = "◇  "
		b2.text = tag + _ui_safe_text(str(f))
		b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b2.focus_mode = Control.FOCUS_NONE
		b2.custom_minimum_size = Vector2(0, 34)
		b2.add_theme_font_size_override("font_size", 15)
		b2.pressed.connect(_fm_file_clicked.bind(dir.path_join(str(f))))
		fm_list.add_child(b2)
	if dirs.is_empty() and files.is_empty():
		var empty := Label.new()
		empty.text = "(空文件夹)"
		empty.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
		fm_list.add_child(empty)
	if fm_list != null:
		_apply_ui_font_scale_to_tree(fm_list)
	_fm_update_clipboard_ui()


func _on_fm_delete_toggled(active: bool) -> void:
	fm_delete_armed = active
	if active:
		fm_copy_armed = false
		if fm_copy_button != null:
			fm_copy_button.set_pressed_no_signal(false)
	if fm_delete_button != null:
		fm_delete_button.text = "删除: 点击文件" if active else "删除"


func _on_fm_copy_toggled(active: bool) -> void:
	fm_copy_armed = active
	if active:
		fm_delete_armed = false
		if fm_delete_button != null:
			fm_delete_button.set_pressed_no_signal(false)
	if fm_copy_button != null:
		fm_copy_button.text = "复制: 点击文件" if active else "复制"


func _fm_file_clicked(path: String) -> void:
	if fm_delete_armed:
		fm_delete_armed = false
		if fm_delete_button != null:
			fm_delete_button.set_pressed_no_signal(false)
			fm_delete_button.text = "删除"
		_fm_delete_file(path)
		return
	if fm_copy_armed:
		fm_copy_armed = false
		if fm_copy_button != null:
			fm_copy_button.set_pressed_no_signal(false)
			fm_copy_button.text = "复制"
		_fm_stage_clipboard(path)
		return
	_fm_open_file(path)


func _fm_delete_file(path: String) -> void:
	if _is_saf_path(path):
		var saf_doc_id := str(fm_saf_doc_map.get(path, ""))
		if not _saf_delete_document(path, saf_doc_id):
			_show_desktop_toast("删除失败: 无法删除手机文件夹中的文件")
			return
		if fm_clipboard_path == path:
			fm_clipboard_path = ""
		_show_desktop_toast("已删除: " + _ui_safe_text(str(path).get_file()), 2.4)
		_fm_navigate(fm_current_dir)
		_fm_update_clipboard_ui()
		return
	if not path.begins_with(storage_root + "/"):
		_show_desktop_toast("不能删除应用数据目录之外的文件")
		return
	if not FileAccess.file_exists(path):
		_show_desktop_toast("文件不存在")
		_fm_navigate_async(fm_current_dir)
		return
	var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if err != OK:
		_show_desktop_toast("删除失败: " + _ui_safe_text(path.get_file()))
		return
	if fm_clipboard_path == path:
		fm_clipboard_path = ""
	_show_desktop_toast("已删除: " + _ui_safe_text(path.get_file()), 2.4)
	_fm_navigate_async(fm_current_dir)
	defs = PuzzleDefinitions.all()
	_rebuild_puzzle_buttons()
	_fm_update_clipboard_ui()


func _fm_stage_clipboard(path: String) -> void:
	if not _fm_file_exists_any(path):
		return
	fm_clipboard_path = path
	_fm_update_clipboard_ui()
	_show_desktop_toast("已暂存到 Dock，打开目标文件夹后点击粘贴: " + _ui_safe_text(path.get_file()), 2.8)


func _fm_update_clipboard_ui() -> void:
	var has_clip := not fm_clipboard_path.is_empty() and _fm_file_exists_any(fm_clipboard_path)
	if fm_paste_button != null:
		fm_paste_button.disabled = not has_clip
	if dock_clipboard_button != null:
		dock_clipboard_button.visible = has_clip
		if has_clip:
			dock_clipboard_button.text = "待粘贴: " + _ui_safe_text(fm_clipboard_path.get_file())
			dock_clipboard_button.tooltip_text = "已暂存: " + _ui_safe_text(fm_clipboard_path)


func _fm_paste_clipboard() -> void:
	if fm_clipboard_path.is_empty() or not _fm_file_exists_any(fm_clipboard_path):
		fm_clipboard_path = ""
		_fm_update_clipboard_ui()
		_show_desktop_toast("待粘贴文件不存在")
		return
	if not _fm_dir_writable(fm_current_dir):
		return
	var target_name := fm_clipboard_path.get_file()
	var data := FileAccess.get_file_as_bytes(fm_clipboard_path)
	if _is_saf_path(fm_current_dir):
		# Android SAF: create the document explicitly, then write through its real
		# content URI. Opening a tree-fragment path for WRITE can leave a ghost
		# document whose display name is null.
		target_name = _saf_unique_file_name(fm_current_dir, target_name)
		if not _saf_create_document_with_bytes(fm_current_dir, target_name, data):
			_show_desktop_toast("粘贴失败: 无法写入")
			return
	else:
		var target := _fm_join_path(fm_current_dir, target_name)
		if FileAccess.file_exists(target):
			var stem := target_name.get_basename()
			var ext := target_name.substr(stem.length())
			var serial := 2
			while FileAccess.file_exists(target):
				target_name = "%s (%d)%s" % [stem, serial, ext]
				target = _fm_join_path(fm_current_dir, target_name)
				serial += 1
		var writer := FileAccess.open(target, FileAccess.WRITE)
		if writer == null:
			_show_desktop_toast("粘贴失败: 无法写入")
			return
		writer.store_buffer(data)
		writer.close()
	fm_clipboard_path = ""
	_fm_update_clipboard_ui()
	_show_desktop_toast("已粘贴: " + _ui_safe_text(target_name), 2.4)
	_fm_navigate_async(fm_current_dir)
	var low := target_name.to_lower()
	if low.ends_with(".xml") or low.ends_with(".lcub"):
		defs = PuzzleDefinitions.all()
		_rebuild_puzzle_buttons()


func _on_dock_clipboard_pressed() -> void:
	if fm_panel == null:
		return
	if not fm_panel.visible:
		_toggle_file_manager()
	if not fm_clipboard_path.is_empty():
		if _is_saf_path(fm_clipboard_path):
			_fm_navigate(_saf_parent_dir(fm_clipboard_path))
		else:
			_fm_navigate(fm_clipboard_path.get_base_dir())


func _fm_open_file(path: String) -> void:
	if _is_geometry_figure_file(path):
		_close_file_manager()
		_open_geometry_builder(path)
		return
	if _is_saf_path(path):
		var source_low := _source_display_name(path).to_lower()
		if source_low.ends_with(".lcub"):
			_on_files_dropped(PackedStringArray([path]))
			_close_file_manager()
		elif source_low.ends_with(".xml") or source_low.ends_with(".zip"):
			_on_generic_import_selected(path)
			_close_file_manager()
		else:
			_show_message("手机文件夹里可以直接导入 .xml, .unzipped.xml, .Lcub 或 .zip 魔方文件。")
		return
	var low := path.to_lower()
	if low.ends_with(".lcub"):
		_on_files_dropped(PackedStringArray([path]))
		_close_file_manager()
		return
	if low.ends_with(".lnk"):
		var info := _read_shortcut(path)
		var target := str(info.get("target", ""))
		if not target.is_empty():
			_close_file_manager()
			_open_target_path(target)
		else:
			_show_message("快捷方式没有目标: \n" + path)
		return
	if low.ends_with(".xml"):
		var idx := _find_def_index_for_target(path)
		if idx >= 0:
			_close_file_manager()
			_open_puzzle_window_for_def(idx)
		else:
			_show_message("这不是可加载的魔方定义文件: \n" + path)
		return
	_show_message("文件资源管理器当前可以打开魔方 XML 和快捷方式: \n" + path)


func _update_hud() -> void:
	if hud_label == null:
		_refresh_puzzle_list()
		return
	if defs.is_empty() or cur_idx < 0 or cur_idx >= defs.size():
		hud_label.text = "Link Cube(pCubes 逻辑重构)\n" + \
				"没有可加载的魔方文件\n\n" + \
				"把模型放到 Program Files/Puzzles，\n" + \
				"或使用通用导入。"
		if reset_button != null:
			reset_button.disabled = true
		if undo_button != null:
			undo_button.disabled = true
		if redo_button != null:
			redo_button.disabled = true
		return
	var def: Dictionary = defs[cur_idx]
	var grip_txt := "无"
	if selected_grip >= 0:
		var layer_deg := rad_to_deg(engine.grips[selected_grip]["angle"])
		layer_deg = fposmod(layer_deg + 180.0, 360.0) - 180.0
		var sgn := "+" if layer_deg >= 0.0 else ""
		grip_txt = "%d   层角: %s%.1f°" % [selected_grip, sgn, layer_deg]
	var jval := float(def["jumble"])
	if selected_grip >= 0 and engine != null and selected_grip < engine.grips.size():
		jval = float(engine.grips[selected_grip].get("jumble", jval))
	var jt := "无"
	if jval > 1e-9:
		jt = "%.1f°" % (jval * 180.0 / PI)
	var allowed_count := 0
	if engine != null:
		allowed_count = engine.allowed_angles(selected_grip).size()
	var status_line := ""
	if not gen_status.is_empty():
		status_line = gen_status + "\n"
	hud_label.text = "Link Cube(pCubes 逻辑重构)\n" + \
			"当前魔方 [%d/%d]: %s\n" % [cur_idx + 1, defs.size(), _display_name(def)] + \
			status_line + \
			"Jumble 角: %s   吸附档位: %d 个\n\n" % [jt, allowed_count] + \
			"操作: \n" + \
			"  左键 / 单指点击圆点 = 选择该转动轴\n" + \
			"  左键 / 单指拖拽魔方块 = 转动该层\n" + \
			"  左键 / 单指拖拽空白 = 旋转视角\n" + \
			"  右键拖拽任意位置 = 整体旋转\n" + \
			"  滚轮 = 缩放\n" + \
			"  工具栏: 重置 / 撤销 / 重做\n" + \
			"  Q / E(或 ← / →)= 顺时针 / 逆时针\n" + \
			"  R = 复位    S = 打乱\n" + \
			"  1..5 = 切换魔方\n" + \
			"  青色圆点 = 可转动   灰色圆点 = 已卡住(jumble)\n\n" + \
			"已选轴: %s" % grip_txt
	_refresh_puzzle_list()
