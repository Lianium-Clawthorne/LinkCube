extends RefCounted

## 魔方 XML 的解析 / 导出。
##
## 支持两种格式：
##   1. pCubes Data_Version = 2(<xml> 根节点)，这是新的导出格式；
##   2. 旧版 cubelink(<puzzle> 根节点)，只保留解析能力以兼容旧文件。
##
## 新格式要点：
##   <Interface><Name>名字</Name><Inventor>发明者</Inventor>...</Interface>
##   <Script> 参数脚本(W、D 等)，几何和轴引用这些变量
##   <Axes TurningAngles=... JumbleAngle=... PlaneDistances=... FixedLayers=...>
##       <Axis NormVector = "..."/>
##   </Axes>
##   <Figure><Part>...<SplitByAxes/></Figure>
##
## 同一条直线上的两条旧轴会合并成一个 <Axis>。PlaneDistances 给出沿轴方向的
## 切割平面坐标，层号从轴反方向(0)向正方向递增；FixedLayers 列出不能转的层。

const PuzzleEngine = preload("res://scripts/puzzle_engine.gd")
const ConvexUtils = preload("res://scripts/convex_utils.gd")

const FAR := 1e30
const EPS := 1e-9
# Circle 不用绝对零厚度，给一个极小厚度，避免投影区间退化成点。
const CIRCLE_THICKNESS := 0.0002
static var PROGRAM_FILES_DIR := "res://C/Program Files"
static var COLOR_CODES_PATH := "res://C/Program Files/Figures/Colors.xml"
static var _color_codes: Dictionary = {}


static func configure_storage(program_files_dir: String) -> void:
	PROGRAM_FILES_DIR = program_files_dir
	COLOR_CODES_PATH = program_files_dir + "/Figures/Colors.xml"
	_color_codes = {}


# ===========================================================================
# 公共入口
# ===========================================================================

static func parse(text: String) -> Dictionary:
	var clean := _strip_xml_comments(text)
	if _has_tag(clean, "xml"):
		return _parse_pcubes(clean)
	if _has_tag(clean, "puzzle"):
		return _parse_cubelink(clean)
	push_error("PuzzleXML: 未知的 XML 根节点")
	return {}


static func _strip_xml_comments(text: String) -> String:
	var re := RegEx.new()
	re.compile("(?s)<!--.*?-->")
	return re.sub(text, "", true)


static func stringify(def: Dictionary) -> String:
	return _stringify_pcubes(def)


# ===========================================================================
# 旧版 cubelink 解析
# ===========================================================================

static func _parse_cubelink(text: String) -> Dictionary:
	var re_puzzle := RegEx.new()
	re_puzzle.compile("<puzzle\\b([^>]*)>")
	var pm := re_puzzle.search(text)
	if pm == null:
		push_error("PuzzleXML: 缺少 <puzzle> 根节点")
		return {}
	var pa := _attrs(pm.get_string(1))

	var verts := PackedVector3Array()
	var re_vertex := RegEx.new()
	re_vertex.compile("<vertex\\b([^>]*?)/?>")
	for m in re_vertex.search_all(text):
		var a := _attrs(m.get_string(1))
		verts.append(Vector3(
			float(a.get("x", "0")),
			float(a.get("y", "0")),
			float(a.get("z", "0"))))

	var faces: Array = []
	var re_face := RegEx.new()
	re_face.compile("<face\\b([^>]*?)/?>")
	for m in re_face.search_all(text):
		var a := _attrs(m.get_string(1))
		var idx := PackedInt32Array()
		for n in _numbers(str(a.get("indices", ""))):
			idx.append(int(n))
		var c := _numbers(str(a.get("color", "1,1,1,1")))
		var col := Color(1.0, 1.0, 1.0, 1.0)
		if c.size() >= 3:
			var alpha: float = float(c[3]) if c.size() >= 4 else 1.0
			col = Color(float(c[0]), float(c[1]), float(c[2]), alpha)
		if idx.size() >= 3:
			faces.append({"indices": idx, "color": col})

	var grips: Array = []
	var re_grip := RegEx.new()
	re_grip.compile("<grip\\b([^>]*?)/?>")
	for m in re_grip.search_all(text):
		var a := _attrs(m.get_string(1))
		var ax := _numbers(str(a.get("axis", "")))
		if ax.size() >= 3:
			var off := float(a.get("offset", "0"))
			grips.append({
				"axis": Vector3(float(ax[0]), float(ax[1]), float(ax[2])),
				"offset": off,
				"min_offset": off,
				"max_offset": FAR,
			})

	if verts.size() < 4 or faces.size() < 4 or grips.is_empty():
		push_error("PuzzleXML: 顶点/面/转动轴数据不完整")
		return {}

	var part := {"vertices": verts, "faces": faces}
	return {
		"name": str(pa.get("name", "Imported Puzzle")).xml_unescape(),
		"inventor": "",
		"menu": "",
		"programmer": "",
		"added": "",
		"link": "",
		"parts": [part],
		"base": part,
		"grips": grips,
		"turn": float(pa.get("turn", str(PI / 2.0))),
		"jumble": float(pa.get("jumble", "0")),
		"split_by_axes": true,
	}


# ===========================================================================
# pCubes Data_Version = 2 解析
# ===========================================================================

static func _parse_pcubes(text: String) -> Dictionary:
	text = _apply_advanced_comments(text)
	var vars := _eval_script(_section(text, "Script"))
	for k in ["DWX", "DWY", "DWZ"]:
		if not vars.has(k):
			vars[k] = 0.0
	var iface := _section(text, "Interface")
	var nm := _tag_text(iface, "Name")
	if nm.is_empty():
		nm = "Imported Puzzle"

	var def := {
		"name": nm,
		"inventor": _tag_text(iface, "Inventor"),
		"menu": _tag_text(iface, "Menu"),
		"programmer": _tag_text(iface, "Programmer"),
		"added": _tag_text(iface, "Added"),
		"link": _tag_text(iface, "Link"),
	}

	var grips: Array = []
	var axis_order: Array = []
	var axis_dirs: Array = []
	var axis_bases: Array = []
	var axis_planes: Array = []
	var axes_group := 0
	var turn := -1.0
	var jumble := 0.0

	for sec in _sections_with_self(text, "Axes"):
		var base_attrs := _attrs(sec["attrs"])
		var axis_attrs := _all_tag_attrs(sec["body"], "Axis")
		var group_id := axes_group
		if axis_attrs.is_empty():
			axis_attrs = [{}]
		for at in axis_attrs:
			var a := base_attrs.duplicate()
			for k in at.keys():
				a[k] = at[k]

			var first_new := grips.size()
			var nvecs: Array = []
			if a.has("NormVector"):
				var pv := _parse_vec3(str(a["NormVector"]), vars)
				if pv["ok"]:
					nvecs.append(pv["value"])
			if nvecs.is_empty() and a.has("NormVectors"):
				nvecs = _vectors_from_arrays(str(a["NormVectors"]), vars)
			for n in nvecs:
				if n.length() >= EPS:
					var nn: Vector3 = (n as Vector3).normalized()
					axis_dirs.append(nn)
					var bv := _parse_vec3(str(a.get("BaseVector", "")), vars)
					axis_bases.append(bv["value"] if bv["ok"] else Vector3.ZERO)
					var pl: Array = _parse_number_list(str(a.get("PlaneDistances", "0")), vars)
					if pl.is_empty():
						pl = [0.0]
					# 与 pCubes 一致：相同的 PlaneDistances 只保留一个切面。
					pl = _unique_sorted(pl)
					axis_planes.append(pl)
					axis_order.append(_canonical_axis(n))
				var gi_before := grips.size()
				_append_axis_grips(grips, n, a, vars)
				var ai_now := axis_dirs.size() - 1
				for gi_axis in range(gi_before, grips.size()):
					grips[gi_axis]["axis_index"] = ai_now

			var tv := -1.0
			var tlist := _parse_number_list(str(a.get("TurningAngles", "Pi / 2")), vars)
			if not tlist.is_empty():
				tv = _pick_turn(tlist)
				if turn < 0.0 and tv > EPS:
					turn = tv
			var jv := _eval_expr(str(a.get("JumbleAngle", "0")), vars)
			if not is_nan(jv):
				jumble = maxf(jumble, jv)
			var taw := int(round(_eval_expr(str(a.get("TurnAxesWithLayer", "-1")), vars)))
			for gi in range(first_new, grips.size()):
				# TurningAngles 可以按层给不同角度，例如
				# "Pi/4; Pi/2; Pi/2; Pi/2; Pi/4" 对应 5 层。
				var gt := tv if tv > EPS else 0.0
				var layer := int(grips[gi].get("layer", 0))
				if not tlist.is_empty() and layer >= 0 and layer < tlist.size():
					gt = float(tlist[layer])
				grips[gi]["turn"] = gt
				grips[gi]["jumble"] = jv if not is_nan(jv) else 0.0
				var grip_surface = grips[gi].get("surface", {})
				var curved_grip: bool = grip_surface is Dictionary and not grip_surface.is_empty()
				# 曲面轴由 Side 决定转动侧，忽略 TurnAxesWithLayer。
				grips[gi]["axes_with_layer"] = -1 if curved_grip else taw
				grips[gi]["axes_group"] = group_id
		axes_group += 1

	if turn < 0.0:
		turn = PI / 2.0
	if grips.is_empty() and not nm.begins_with("几何构建"):
		push_warning("PuzzleXML: pCubes 文件中没有可转动的轴")
		return {}

	var fig := _parse_figure(text, vars)
	var parts: Array = fig.get("parts", [])
	var cone_present := false
	for g in grips:
		var sg: Dictionary = g.get("surface", {})
		var st := str(sg.get("type", ""))
		if st == "curved_cone" or st == "sphere":
			cone_present = true
			break
	var figure_base_parts: Array = parts.duplicate(true)
	var figure_ops: Array = []
	if not parts.is_empty():
		var ops: Array = fig.get("ops", [])
		figure_ops = ops.duplicate(true)
		var has_turn := false
		for op in ops:
			if str(op.get("kind", "")) == "turn":
				has_turn = true
				break
		# <Turn> 是几何构造操作：转动一层，再 SplitByAxes，再转回去。
		# 必须在解析阶段按顺序执行，最终得到已经切好的 Figure 块。
		if has_turn and not cone_present:
			parts = _apply_figure_ops(parts, ops, axis_dirs, axis_bases,
					axis_planes, grips, turn, jumble)
			fig["split_by_axes"] = false
		if bool(fig.get("remove_gray", false)):
			parts = _filter_gray_parts(parts)
	if parts.is_empty():
		push_warning("PuzzleXML: 跳过只有 LoadFrom / 没有可用 <Part> 的 pCubes 文件")
		return {}

	def["parts"] = parts
	def["base"] = parts[0]
	def["cylinders"] = fig.get("cylinders", [])
	var conns: Array = []
	for c in fig.get("connects", []):
		var ai := int(c.get("axis_index", -1))
		if ai < 0 or ai >= axis_dirs.size():
			continue
		conns.append({
			"axis_index": ai,
			"axis": axis_dirs[ai],
			"layers": c.get("layers", []),
		})
	def["connects"] = conns
	def["grips"] = grips
	def["axis_order"] = axis_order
	def["axis_dirs"] = axis_dirs
	def["axis_plane_distances"] = axis_planes.duplicate(true)
	def["turn"] = turn
	def["jumble"] = jumble
	def["split_by_axes"] = false if cone_present else bool(fig.get("split_by_axes", false))
	def["remove_gray"] = bool(fig.get("remove_gray", false))
	# 当前转动历史位于 Figure 之后：#History# ... #/History#。
	# Figure 之外的旧 <Undo> 块不再读取；Figure 内的 <Undo> 构造操作不受影响。
	var saved_history: Array = []
	var fig_end := text.rfind("</Figure>")
	if fig_end >= 0:
		var tail := text.substr(fig_end + 9)
		var hist_body := ""
		var hstart := tail.find("#History#")
		if hstart >= 0:
			var body_start := hstart + "#History#".length()
			var hend := tail.find("#/History#", body_start)
			if hend >= 0:
				hist_body = tail.substr(body_start, hend - body_start)
		if not hist_body.is_empty():
			var hist_re := RegEx.new()
			hist_re.compile("<Turn\\b([^>]*?)/?>")
			for hm in hist_re.search_all(hist_body):
				var ha := _attrs(hm.get_string(1))
				var hi_axis := int(round(_eval_expr(str(ha.get("Axis", "0")), vars)))
				var hi_angle := _eval_expr(str(ha.get("Angle", "0")), vars)
				if is_nan(hi_angle):
					continue
				var hi_layers: Array = []
				for lv in str(ha.get("Layers", "")).split(";", false):
					var lval := _eval_expr(lv, vars)
					if not is_nan(lval):
						hi_layers.append(int(round(lval)))
				saved_history.append({
					"axis": hi_axis,
					"layers": hi_layers,
					"angle": hi_angle,
				})
	def["move_history"] = saved_history
	var has_explicit_parts := false
	for p in parts:
		if p.has("sides") or p.has("cut_edges"):
			has_explicit_parts = true
			break
	if has_explicit_parts:
		def["explicit"] = true
		def["pieces"] = (def.get("parts", []) as Array).duplicate(true)
		def["split_by_axes"] = false
		def["triangle_generated"] = true
		def["csg_generated"] = true
		def["curved_generation"] = true
		def["needs_generate"] = false
		def["source_only"] = false
	if cone_present and not bool(def.get("explicit", false)):
		def["curved_generation"] = true
		def["figure"] = {"parts": figure_base_parts, "ops": figure_ops}
		def["source_only"] = true
	return def


# 一个 <Axes> 里可能只有一个 NormVectors 属性(数组形式的轴)，也可能有多个
# <Axis NormVector=.../>。这里把每个轴展开成引擎使用的 grip。
static func _append_axis_grips(grips: Array, n: Vector3, attrs: Dictionary, vars: Dictionary) -> void:
	var nlen := n.length()
	if nlen < EPS:
		return
	var c := n / nlen

	var planes := _parse_number_list(str(attrs.get("PlaneDistances", "0")), vars)
	if planes.is_empty():
		planes = [0.0]
	planes = _unique_sorted(planes)

	var bv := _parse_vec3(str(attrs.get("BaseVector", "")), vars)
	var base_vector: Vector3 = bv["value"] if bv["ok"] else Vector3.ZERO
	var avail := _parse_number_list(str(attrs.get("AvailableAngles", "")), vars)
	var surf_type_name := str(attrs.get("Type", "Plane")).strip_edges().to_lower()
	var cone_type := surf_type_name == "cone"
	var sphere_type := surf_type_name == "sphere"
	var cone_angle := 0.0
	var sphere_radius := 0.0
	var surface_side := 1.0
	if cone_type:
		cone_angle = _eval_expr(str(attrs.get("SlopeAngle", "0")), vars)
		if is_nan(cone_angle):
			cone_angle = 0.0
	if sphere_type:
		sphere_radius = _eval_expr(str(attrs.get("Radius", "0")), vars)
		if is_nan(sphere_radius) or sphere_radius <= EPS:
			sphere_type = false
	if cone_type or sphere_type:
		if attrs.has("Side"):
			var sv := _eval_expr(str(attrs["Side"]), vars)
			if not is_nan(sv):
				surface_side = -1.0 if sv < 0.0 else 1.0

	var fixed := {}
	for s in str(attrs.get("FixedLayers", "")).split(";", false):
		var fv := _eval_expr(s, vars)
		if not is_nan(fv):
			fixed[int(round(fv))] = true

	# 层 0 = 轴反方向最外层，层号向轴正方向递增。
	# 层 i 的范围是 (planes[i-1], planes[i])，两端用无穷远。
	for idx in planes.size() + 1:
		if fixed.has(idx):
			continue
		var lo := -FAR
		var hi := FAR
		if idx > 0:
			lo = float(planes[idx - 1])
		if idx < planes.size():
			hi = float(planes[idx])
		if lo <= -FAR * 0.5 and hi >= FAR * 0.5:
			continue
		var grip := {
			"axis": c,
			"offset": lo if lo > -FAR * 0.5 else hi,
			"min_offset": lo,
			"max_offset": hi,
			"layer": idx,
			"base_vector": base_vector,
			"available_angles": avail,
		}
		if cone_type or sphere_type:
			var boundary := 0.0
			var sign := 1.0
			if hi < FAR * 0.5:
				boundary = hi
				sign = -1.0
			elif lo > -FAR * 0.5:
				boundary = lo
				sign = 1.0
			var axis_out := c * sign
			var apex := base_vector + c * boundary
			var side_out := surface_side
			# 负数边界保持在其原本一侧。若镜像到正侧，会把两个相对的
			# 球冠/圆锥层变成同一个曲面的内外两侧，导致其中一个 grip
			# 旋转成“整块减去所选层”的补集。
			if cone_type:
				grip["surface"] = {
					"type": "curved_cone",
					"axis": axis_out.normalized(),
					"apex_point": apex,
					"slope": tan(cone_angle),
					"branch": 1,
					"depth": 0.0,
				}
				grip["side"] = side_out
			elif sphere_type:
				var center := apex + axis_out.normalized() * sphere_radius
				grip["surface"] = {
					"type": "sphere",
					"center": center,
					"radius": sphere_radius,
				}
				# 球面的 surface_value 是“球外为正”，与圆锥相反。
				# 注释 Side=1 时选择球内(层所在的球冠一侧)。
				grip["side"] = -side_out
		grips.append(grip)


static func _parse_figure(text: String, vars: Dictionary, depth: int = 0) -> Dictionary:
	var fig := _section(text, "Figure")
	if fig.is_empty():
		# 外部几何文件(如 Figures/Cuboid.xml)可能直接以 <Part> 为根内容。
		if _has_tag(text, "Part"):
			fig = text
		else:
			return {"parts": [], "split_by_axes": false}
	var parts: Array = []
	for sec in _sections_with_self(fig, "Part"):
		var p := _parse_part(sec["body"], vars)
		if p["vertices"].size() >= 3 and p["faces"].size() > 0:
			parts.append(p)

	# pCubes 的几何体放在 Figures/ 目录，由 <LoadFrom File="..."/> 引用。
	# 支持相对 Figures/ 和相对 Program Files 的路径。
	if depth < 8:
		for attrs in _all_tag_attrs(fig, "LoadFrom"):
			var file := str(attrs.get("File", attrs.get("Filename", ""))).strip_edges()
			if file.is_empty():
				continue
			var external := _load_external_figure(file, vars, depth + 1)
			parts.append_array(external)

	var connects: Array = []
	for ca in _all_tag_attrs(fig, "Connect"):
		var axis_idx := int(round(_eval_expr(str(ca.get("Axis", "0")), vars)))
		var layers := _parse_number_list(str(ca.get("Layers", "")), vars)
		if not layers.is_empty():
			connects.append({"axis_index": axis_idx, "layers": layers})

	# <Cylinder Radius="..." Color="..."><Base .../><Top ... Color="..."/></Cylinder>
	var cylinders: Array = []

	for sec in _sections_with_self(fig, "Cylinder"):
		var ca := _attrs(sec["attrs"])
		var radius := _eval_expr(str(ca.get("Radius", "0")), vars)
		if is_nan(radius) or radius <= EPS:
			continue
		var bases := _all_tag_attrs(sec["body"], "Base")
		var tops := _all_tag_attrs(sec["body"], "Top")
		if bases.is_empty() or tops.is_empty():
			continue
		var ba: Dictionary = bases[0]
		var ta: Dictionary = tops[0]
		var base := _point_xyz(ba, vars)
		var top := _point_xyz(ta, vars)
		if (top - base).length() < EPS:
			continue
		var side_col = _parse_color(str(ca.get("Color", "-1")), vars)
		var top_col = _parse_color(str(ta.get("Color", ca.get("Color", "-1"))), vars)
		var base_col = _parse_color(str(ba.get("Color", ca.get("Color", "-1"))), vars)
		var cyl := _make_cylinder_part(base, top, radius, side_col, top_col, base_col)
		if not cyl.is_empty():
			var cid := cylinders.size()
			cyl["cylinder_id"] = cid
			parts.append(cyl)
			var step := _eval_expr(str(ca.get("Step", "Pi / 4")), vars)
			if is_nan(step) or step <= EPS:
				step = PI / 4.0
			cylinders.append({
				"id": cid,
				"axis": (top - base).normalized(),
				"dot": base if base.length() >= top.length() else top,
				"radius": radius,
				"step": step,
			})

	# <Circle Radius="..." Color="..." Center="x; y; z"/>：零厚度圆盘，
	# 圆盘法线沿原点到 Center 的方向。
	for sec in _sections_with_self(fig, "Circle"):
		var ca := _attrs(sec["attrs"])
		var radius := _eval_expr(str(ca.get("Radius", "0")), vars)
		if is_nan(radius) or radius <= EPS:
			continue
		var cv := _parse_vec3(str(ca.get("Center", "")), vars)
		if not cv["ok"]:
			continue
		var center: Vector3 = cv["value"]
		if center.length() < EPS:
			continue
		var col = _parse_color(str(ca.get("Color", "-1")), vars)
		var circle := _make_circle_part(center, radius, col)
		if not circle.is_empty():
			parts.append(circle)

	return {
		"parts": parts,
		"cylinders": cylinders,
		"connects": connects,
		"split_by_axes": _has_tag(fig, "SplitByAxes"),
		"ops": _figure_ops(fig, vars),
		"remove_gray": _has_tag(fig, "RemoveGrayParts"),
	}


static func _figure_ops(fig: String, vars: Dictionary) -> Array:
	var ops: Array = []
	var re := RegEx.new()
	re.compile("(?s)<SplitByAxes\\b[^>]*?/?>|<Split\\b([^>]*?)/?>|<Turn\\b([^>]*?)/?>|<Undo\\b([^>]*?)/?>")
	for m in re.search_all(fig):
		var tag := m.get_string()
		if tag.to_lower().begins_with("<splitbyaxes"):
			ops.append({"kind": "split"})
			continue
		if tag.to_lower().begins_with("<split"):
			var sa := _attrs(m.get_string(1))
			ops.append({
				"kind": "split_plane",
				"axis": int(round(_eval_expr(str(sa.get("Axis", "0")), vars))),
				"from": int(round(_eval_expr(str(sa.get("From", "1")), vars))),
			})
			continue
		if tag.to_lower().begins_with("<undo"):
			var ua := _attrs(m.get_string(3))
			var rep := int(round(_eval_expr(str(ua.get("Repeat", "1")), vars)))
			ops.append({"kind": "undo", "repeat": maxi(1, rep)})
			continue
		var at := _attrs(m.get_string(2))
		var angle := _eval_expr(str(at.get("Angle", "0")), vars)
		if is_nan(angle):
			continue
		var turn_layers: Array = []
		if at.has("Layers"):
			for lv in str(at.get("Layers", "")).replace(",", ";").split(";", false):
				var lval := _eval_expr(str(lv).strip_edges(), vars)
				if not is_nan(lval):
					turn_layers.append(int(round(lval)))
		elif at.has("Layer"):
			var one := _eval_expr(str(at.get("Layer", "0")), vars)
			if not is_nan(one):
				turn_layers.append(int(round(one)))
		if turn_layers.is_empty():
			turn_layers.append(0)
		ops.append({
			"kind": "turn",
			"axis": int(round(_eval_expr(str(at.get("Axis", "0")), vars))),
			"layers": turn_layers,
			"angle": angle,
		})
	# 高级注释：#Subtract SphereRadius = "..." /#
	var sre := RegEx.new()
	sre.compile("#+\\s*Subtract\\b([^#]*?)(?:/)?#")
	for sm in sre.search_all(fig):
		var sa := _attrs(sm.get_string(1))
		var sr := _eval_expr(str(sa.get("SphereRadius", "0")), vars)
		if not is_nan(sr) and sr > 0.0:
			ops.append({"kind": "subtract_sphere", "radius": sr})
	return ops


static func _apply_figure_ops(parts: Array, ops: Array, axis_dirs: Array,
		axis_bases: Array, axis_planes: Array, grips: Array,
		turn: float, jumble: float) -> Array:
	var current: Array = parts
	var history: Array = []
	for op in ops:
		if str(op.get("kind", "")) == "split":
			current = _split_parts_by_axes(current, grips, turn, jumble)
			continue
		if str(op.get("kind", "")) == "split_plane":
			var ai := int(op.get("axis", -1))
			var from := int(op.get("from", 1))
			if ai < 0 or ai >= axis_dirs.size() or from < 1:
				continue
			var pl: Array = axis_planes[ai]
			if from > pl.size():
				continue
			var dir: Vector3 = axis_dirs[ai]
			var bv: Vector3 = axis_bases[ai] if ai < axis_bases.size() else Vector3.ZERO
			var d := float(pl[from - 1]) + dir.dot(bv)
			current = _split_parts_by_plane(current, dir, d)
			continue
		if str(op.get("kind", "")) == "undo":
			var repeat := int(op.get("repeat", 1))
			var start := maxi(0, history.size() - repeat)
			for p in current:
				var hist: Array = p.get("turn_history", [])
				var undo_list: Array = []
				for h in hist:
					if int(h) >= start:
						undo_list.append(int(h))
				undo_list.sort()
				undo_list.reverse()
				for h in undo_list:
					var rec: Dictionary = history[h]
					_rotate_part_around(p, rec["axis"], rec["pivot"], -float(rec["angle"]))
					hist.erase(h)
				p["turn_history"] = hist
			history.resize(start)
			continue
		if str(op.get("kind", "")) != "turn":
			continue
		var ai := int(op.get("axis", -1))
		if ai < 0 or ai >= axis_dirs.size():
			continue
		var layer_values: Array = op.get("layers", [op.get("layer", -1)])
		if layer_values.is_empty():
			layer_values = [-1]
		var turn_angle := float(op.get("angle", 0.0))
		var shared_rid := -1
		var shared_axis := Vector3.ZERO
		# Turn 的 Axis 索引对应按顺序展开的所有 <Axis>。
		# 两个 <Axes> 组即使方向相同，也是不同的 Axis 编号：
		# 第一组 0..2，第二组 3..5。不要按方向自动合并。
		for lv in layer_values:
			var li := int(lv)
			if li < 0:
				continue
			var turn_axis: Vector3 = axis_dirs[ai]
			var planes: Array = axis_planes[ai]
			if li > planes.size():
				# 兼容旧写法 Axis 指向第一组但 Layer 只存在于同方向的另一组。
				# 只有在当前组层号无效时才回退，避免把合法的 Layer=2 错配到
				# 5 层组的中间层。
				for k in axis_dirs.size():
					if absf((axis_dirs[k] as Vector3).dot(turn_axis)) < 0.999:
						continue
					var pk: Array = axis_planes[k]
					if li <= pk.size():
						planes = pk
						turn_axis = axis_dirs[k]
						break
			if li > planes.size():
				continue
			var lo := -FAR
			var hi := FAR
			if li > 0:
				lo = float(planes[li - 1])
			if li < planes.size():
				hi = float(planes[li])
			var pivot: Vector3 = axis_bases[ai] if ai < axis_bases.size() else Vector3.ZERO
			var rid := shared_rid
			if rid < 0 or not turn_axis.is_equal_approx(shared_axis):
				rid = history.size()
				history.append({
					"axis": turn_axis, "pivot": pivot,
					"angle": turn_angle,
				})
				shared_rid = rid
				shared_axis = turn_axis
			current = _turn_parts_layer(current, turn_axis, pivot, lo, hi,
					turn_angle, rid)
	return current


static func _split_parts_by_plane(parts: Array, n: Vector3, d: float) -> Array:
	var out: Array = []
	for p in parts:
		var res: Array = ConvexUtils.split_polyhedron(p["vertices"], p["faces"], n, d)
		for poly in [res[0], res[1]]:
			if (poly["faces"] as Array).is_empty():
				continue
			out.append({
				"vertices": poly["vertices"],
				"faces": poly["faces"],
				"cylinder_id": int(p.get("cylinder_id", -1)),
				"circle_axis": p.get("circle_axis", null),
				"circle_face": int(p.get("circle_face", 0)),
				"turn_history": (p.get("turn_history", []) as Array).duplicate(),
			})
	return out


static func _split_parts_by_axes(parts: Array, grips: Array,
		turn: float, jumble: float) -> Array:
	if parts.is_empty():
		return []
	var extent := 0.5
	for p in parts:
		for v in p["vertices"]:
			extent = maxf(extent, maxf(absf(v.x), maxf(absf(v.y), absf(v.z))))
	var eng = PuzzleEngine.new()
	eng.setup(parts, grips, turn, jumble, extent, true)
	var out: Array = []
	for p in eng.pieces:
		out.append({
			"vertices": p["base_vertices"],
			"faces": p["base_faces"],
			"cylinder_id": int(p.get("cylinder_id", -1)),
			"circle_axis": p.get("circle_axis", null),
			"circle_face": int(p.get("circle_face", 0)),
			"turn_history": (p.get("turn_history", []) as Array).duplicate(),
		})
	return out


static func _turn_parts_layer(parts: Array, axis: Vector3, pivot: Vector3,
		lo: float, hi: float, angle: float, record_index: int = -1) -> Array:
	var b := Basis(axis.normalized(), angle)
	for p in parts:
		var c := _centroid(p["vertices"])
		var proj := (c - pivot).dot(axis)
		if proj < lo - 1e-7 or proj > hi + 1e-7:
			continue
		var verts := PackedVector3Array()
		for v in p["vertices"]:
			verts.append(b * (v - pivot) + pivot)
		p["vertices"] = verts
		if record_index >= 0:
			var hist: Array = p.get("turn_history", [])
			hist.append(record_index)
			p["turn_history"] = hist
	return parts


static func _rotate_part_around(p: Dictionary, axis: Vector3, pivot: Vector3,
		angle: float) -> void:
	var b := Basis(axis.normalized(), angle)
	var verts := PackedVector3Array()
	for v in p["vertices"]:
		verts.append(b * (v - pivot) + pivot)
	p["vertices"] = verts


static func _filter_gray_parts(parts: Array) -> Array:
	var kept: Array = []
	for p in parts:
		var colored := false
		for f in p["faces"]:
			var col = f.get("color", null)
			if col is Color:
				var c: Color = col
				if not (absf(c.r - 0.5) < 0.01 and absf(c.g - 0.5) < 0.01 \
						and absf(c.b - 0.5) < 0.01):
					colored = true
					break
		if colored:
			kept.append(p)
	return kept


static func _load_external_figure(file: String, vars: Dictionary, depth: int) -> Array:
	var rel := file.replace("\\", "/")
	var candidates: Array = []
	if rel.begins_with("res://") or rel.is_absolute_path():
		candidates.append(rel)
	else:
		candidates.append(PROGRAM_FILES_DIR + "/" + rel)
		candidates.append(PROGRAM_FILES_DIR + "/Figures/" + rel)
		candidates.append(PROGRAM_FILES_DIR + "/Figures/" + rel.get_file())
	for path in candidates:
		if not FileAccess.file_exists(path):
			continue
		var raw := FileAccess.get_file_as_string(path)
		if raw.is_empty():
			continue
		var clean := _strip_xml_comments(raw)
		var merged := vars.duplicate()
		var local_vars := _eval_script(_section(clean, "Script"))
		for k in local_vars:
			merged[k] = local_vars[k]
		var fig := _parse_figure(clean, merged, depth)
		if not (fig["parts"] as Array).is_empty():
			return fig["parts"]
	push_warning("PuzzleXML: 找不到外部几何体: " + file)
	return []


static func _point_xyz(attrs: Dictionary, vars: Dictionary) -> Vector3:
	var s := "%s; %s; %s" % [
		str(attrs.get("X", "0")), str(attrs.get("Y", "0")), str(attrs.get("Z", "0"))]
	var pv := _parse_vec3(s, vars)
	return pv["value"] if pv["ok"] else Vector3.ZERO


static func _make_circle_part(center: Vector3, radius: float, col) -> Dictionary:
	var axis := center.normalized()
	var helper := Vector3.UP if absf(axis.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var u := helper.cross(axis).normalized()
	var v := axis.cross(u).normalized()
	var n := 64
	var h := CIRCLE_THICKNESS * 0.5
	var front_c := center + axis * h
	var back_c := center - axis * h
	var verts := PackedVector3Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		verts.append(front_c + (u * cos(a) + v * sin(a)) * radius)
	for i in n:
		var a := TAU * float(i) / float(n)
		verts.append(back_c + (u * cos(a) + v * sin(a)) * radius)

	var faces: Array = []
	var front := PackedInt32Array()
	var back := PackedInt32Array()
	for i in n:
		front.append(i)
		back.append(2 * n - 1 - i)
	faces.append({"indices": front, "color": col})
	faces.append({"indices": back, "color": col})
	for i in n:
		var j := (i + 1) % n
		faces.append({
			"indices": PackedInt32Array([i, j, n + j, n + i]),
			"color": col,
		})
	var part := {
		"vertices": verts,
		"faces": faces,
		# 圆盘只属于它自己的面轴，不能被其它轴的层带走。
		"circle_axis": axis,
		"circle_face": 1 if center.dot(axis) >= 0.0 else -1,
	}
	_orient_part_faces(part, center)
	return part


static func _make_cylinder_part(base: Vector3, top: Vector3, radius: float,
		side_col, top_col, base_col) -> Dictionary:
	var axis := (top - base).normalized()
	# 两端各向外抬一点，避免端面与立方体表面完全共面而被 z-buffer 盖住。
	# 必须小于 PuzzleEngine.ALIGN_EPS，否则端面会伸出最外层切割平面，
	# 导致所有外层 grip 被误判为“未对齐”，整个魔方无法转层。
	var lift := 0.00005
	var base_c := base - axis * lift
	var top_c := top + axis * lift
	var helper := Vector3.UP if absf(axis.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var u := helper.cross(axis).normalized()
	var v := axis.cross(u).normalized()
	var n := 64
	var verts := PackedVector3Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		verts.append(base_c + (u * cos(a) + v * sin(a)) * radius)
	for i in n:
		var a := TAU * float(i) / float(n)
		verts.append(top_c + (u * cos(a) + v * sin(a)) * radius)

	var faces: Array = []
	for i in n:
		var j := (i + 1) % n
		faces.append({
			"indices": PackedInt32Array([i, j, n + j, n + i]),
			"color": side_col,
		})
	var top_idx := PackedInt32Array()
	var base_idx := PackedInt32Array()
	for i in n:
		top_idx.append(n + i)
		base_idx.append(n - 1 - i)
	faces.append({"indices": top_idx, "color": top_col})
	faces.append({"indices": base_idx, "color": base_col})

	var part := {"vertices": verts, "faces": faces}
	_orient_part_faces(part, (base_c + top_c) * 0.5)
	return part


static func _orient_part_faces(part: Dictionary, center: Vector3) -> void:
	var verts: PackedVector3Array = part["vertices"]
	for f in part["faces"]:
		var idx: PackedInt32Array = f["indices"]
		if idx.size() < 3:
			continue
		var a := verts[idx[0]]
		var b := verts[idx[1]]
		var c := verts[idx[2]]
		var normal := (b - a).cross(c - a)
		var fc := (a + b + c) / 3.0
		if normal.dot(fc - center) < 0.0:
			var rev := PackedInt32Array()
			for k in range(idx.size() - 1, -1, -1):
				rev.append(idx[k])
			f["indices"] = rev


static func _parse_part(body: String, vars: Dictionary) -> Dictionary:
	var verts := PackedVector3Array()
	for vs in _sections_with_self(body, "Vertices"):
		var va := _attrs(vs["attrs"])
		var vectors := str(va.get("Vectors", ""))
		if not vectors.is_empty():
			for v in _vectors_from_arrays(vectors, vars):
				verts.append(v)
		for add in _all_tag_attrs(vs["body"], "Add"):
			var pv := _parse_vec3(str(add.get("Vector", "")), vars)
			if pv["ok"]:
				verts.append(pv["value"])

	var faces: Array = []
	for fs in _sections_with_self(body, "Faces"):
		for fa in _all_tag_attrs(fs["body"], "Face"):
			var idx := PackedInt32Array()
			for s in str(fa.get("VertexIndexes", "")).replace(",", ";").split(";", false):
				var iv := _eval_expr(s, vars)
				if not is_nan(iv):
					idx.append(int(round(iv)))
			if idx.size() < 3:
				continue
			var valid := true
			for i in idx:
				if i < 0 or i >= verts.size():
					valid = false
					break
			if not valid:
				continue
			faces.append({
				"indices": idx,
				"color": _parse_color(str(fa.get("Color", "-1")), vars),
			})
	var out := {"vertices": verts, "faces": faces}
	for ss in _sections_with_self(body, "Sides"):
		var sa := _attrs(ss["attrs"])
		var sides := PackedInt32Array()
		for sv in str(sa.get("Values", "")).replace(",", ";").split(";", false):
			var svv := _eval_expr(sv, vars)
			if not is_nan(svv):
				sides.append(int(round(svv)))
		if sides.size() > 0:
			out["sides"] = sides
	for cs in _sections_with_self(body, "CutEdges"):
		var ce := PackedVector3Array()
		for add in _all_tag_attrs(cs["body"], "Add"):
			var ev := _parse_vec3(str(add.get("Vector", "")), vars)
			if ev["ok"]:
				ce.append(ev["value"])
		if ce.size() >= 2:
			out["cut_edges"] = ce
	for bs in _sections_with_self(body, "Bandage"):
		var ba := _attrs(bs["attrs"])
		var gs := str(ba.get("Group", "")).strip_edges()
		if gs.is_valid_int() and int(gs) >= 1:
			out["bandage_id"] = int(gs)
			break
	return out


# ===========================================================================
# 表达式 / 脚本
# ===========================================================================

static func _eval_script(text: String) -> Dictionary:
	var vars := {}
	if text.strip_edges().is_empty():
		return vars
	var src := _strip_script_comments(text)
	var re := RegEx.new()
	re.compile("([A-Za-z_][A-Za-z0-9_]*)\\s*(?:\\[\\s*([^\\]]+?)\\s*\\])?\\s*:=\\s*([^;]+);")
	for m in re.search_all(src):
		var name := m.get_string(1)
		var idx_s := m.get_string(2)
		var expr := m.get_string(3).strip_edges()
		if expr.is_empty():
			continue
		if idx_s.is_empty():
			var v := _eval_expr(expr, vars)
			if not is_nan(v):
				vars[name] = v
				vars[name.to_lower()] = v
		else:
			var iv := _eval_expr(idx_s, vars)
			if is_nan(iv):
				continue
			var idx := int(round(iv))
			if idx < 0:
				continue
			var arr = vars.get(name, [])
			if not (arr is Array):
				arr = []
			while arr.size() <= idx:
				arr.append(0.0)
			var val := _eval_expr(expr, vars)
			if not is_nan(val):
				arr[idx] = val
				vars[name] = arr
				vars[name.to_lower()] = arr
	return vars


static func _strip_script_comments(text: String) -> String:
	var re_line := RegEx.new()
	re_line.compile("//[^\\n]*")
	var out := re_line.sub(text, "", true)
	var re_block := RegEx.new()
	re_block.compile("(?s)\\{.*?\\}")
	out = re_block.sub(out, "", true)
	var re_block2 := RegEx.new()
	re_block2.compile("(?s)\\(\\*.*?\\*\\)")
	out = re_block2.sub(out, "", true)
	return out


static func _eval_expr(expr: String, vars: Dictionary) -> float:
	var tokens := _tokenize(expr)
	if tokens.is_empty():
		return NAN
	var st := {"tokens": tokens, "pos": 0, "vars": vars, "ok": true}
	var v = _parse_add(st)
	if not st["ok"] or st["pos"] < tokens.size():
		return NAN
	if v is float:
		return v
	if v is int:
		return float(v)
	return NAN


static func _tokenize(s: String) -> Array:
	var out: Array = []
	var i := 0
	var n := s.length()
	while i < n:
		var c := s[i]
		if c == " " or c == "\t" or c == "\r" or c == "\n":
			i += 1
			continue
		if _is_digit(c) or c == ".":
			var start := i
			var seen_dot := false
			while i < n and (_is_digit(s[i]) or (s[i] == "." and not seen_dot)):
				if s[i] == ".":
					seen_dot = true
				i += 1
			if i < n and (s[i] == "e" or s[i] == "E"):
				var save := i
				i += 1
				if i < n and (s[i] == "+" or s[i] == "-"):
					i += 1
				if i < n and _is_digit(s[i]):
					while i < n and _is_digit(s[i]):
						i += 1
				else:
					i = save
			out.append(["num", s.substr(start, i - start).to_float()])
			continue
		if _is_ident_start(c):
			var start := i
			i += 1
			while i < n and _is_ident_char(s[i]):
				i += 1
			out.append(["id", s.substr(start, i - start)])
			continue
		if c in ["+", "-", "*", "/", "^", "(", ")", "[", "]", ","]:
			out.append(["op", c])
			i += 1
			continue
		out.append(["bad", c])
		i += 1
	return out


static func _parse_add(st: Dictionary) -> float:
	var v: float = _parse_mul(st)
	while st["ok"]:
		var t = _peek(st)
		if t.is_empty() or t[0] != "op" or (t[1] != "+" and t[1] != "-"):
			break
		_advance(st)
		var r: float = _parse_mul(st)
		if not st["ok"]:
			return NAN
		v = v + r if t[1] == "+" else v - r
	return v


static func _parse_mul(st: Dictionary) -> float:
	var v: float = _parse_pow(st)
	while st["ok"]:
		var t = _peek(st)
		if t.is_empty() or t[0] != "op" or (t[1] != "*" and t[1] != "/"):
			break
		_advance(st)
		var r: float = _parse_pow(st)
		if not st["ok"]:
			return NAN
		v = v * r if t[1] == "*" else v / r
	return v


static func _parse_pow(st: Dictionary) -> float:
	var v: float = _parse_unary(st)
	var t = _peek(st)
	if st["ok"] and not t.is_empty() and t[0] == "op" and t[1] == "^":
		_advance(st)
		var r: float = _parse_pow(st)
		if not st["ok"]:
			return NAN
		return pow(v, r)
	return v


static func _parse_unary(st: Dictionary) -> float:
	var t = _peek(st)
	if not t.is_empty() and t[0] == "op" and (t[1] == "+" or t[1] == "-"):
		_advance(st)
		var v: float = _parse_unary(st)
		return -v if t[1] == "-" else v
	return _parse_primary(st)


static func _parse_primary(st: Dictionary) -> float:
	var t = _peek(st)
	if t.is_empty():
		st["ok"] = false
		return NAN
	if t[0] == "num":
		_advance(st)
		return float(t[1])
	if t[0] == "op" and t[1] == "(":
		_advance(st)
		var v: float = _parse_add(st)
		_expect_op(st, ")")
		return v
	if t[0] == "id":
		_advance(st)
		var name := str(t[1])
		var nxt = _peek(st)
		if not nxt.is_empty() and nxt[0] == "op":
			if nxt[1] == "(":
				_advance(st)
				var args := _parse_args(st)
				if not st["ok"]:
					return NAN
				return _call_func(name, args, st)
			if nxt[1] == "[":
				_advance(st)
				var idx := _parse_add(st)
				var ok := _expect_op(st, "]")
				if not ok:
					return NAN
				var arr = _lookup_raw(name, st["vars"])
				if not (arr is Array):
					st["ok"] = false
					return NAN
				var i := int(round(idx))
				if i < 0 or i >= arr.size():
					st["ok"] = false
					return NAN
				return float(arr[i])
		return _lookup_num(name, st)
	st["ok"] = false
	return NAN


static func _parse_args(st: Dictionary) -> Array:
	var args: Array = []
	var t = _peek(st)
	if not t.is_empty() and t[0] == "op" and t[1] == ")":
		_advance(st)
		return args
	while st["ok"]:
		args.append(_parse_add(st))
		var nxt = _peek(st)
		if nxt.is_empty() or nxt[0] != "op":
			st["ok"] = false
			break
		if nxt[1] == ",":
			_advance(st)
			continue
		if nxt[1] == ")":
			_advance(st)
			break
		st["ok"] = false
	return args


static func _call_func(name: String, args: Array, st: Dictionary) -> float:
	var f := name.to_lower()
	var a0: float = float(args[0]) if args.size() >= 1 else 0.0
	var a1: float = float(args[1]) if args.size() >= 2 else 0.0
	match f:
		"sqrt":
			return sqrt(a0)
		"sin":
			return sin(a0)
		"cos":
			return cos(a0)
		"tan":
			return tan(a0)
		"arcsin", "asin":
			return asin(a0)
		"arccos", "acos":
			return acos(a0)
		"arctan", "atan":
			return atan(a0)
		"abs":
			return absf(a0)
		"int":
			return float(int(a0))
		"frac":
			return a0 - float(int(a0))
		"round":
			return roundf(a0)
		"ceil":
			return ceilf(a0)
		"floor":
			return floorf(a0)
		"trunc":
			return float(int(a0))
		"sqr":
			return a0 * a0
		"exp":
			return exp(a0)
		"ln":
			return log(a0)
		"min":
			return minf(a0, a1)
		"max":
			return maxf(a0, a1)
		_:
			st["ok"] = false
			return NAN


static func _lookup_raw(name: String, vars: Dictionary):
	if vars.has(name):
		return vars[name]
	var low := name.to_lower()
	if vars.has(low):
		return vars[low]
	match low:
		"pi":
			return PI
		"e":
			return exp(1.0)
		"true":
			return 1.0
		"false":
			return 0.0
	return null


static func _lookup_num(name: String, st: Dictionary) -> float:
	var v = _lookup_raw(name, st["vars"])
	if v is float:
		return v
	if v is int:
		return float(v)
	st["ok"] = false
	return NAN


static func _peek(st: Dictionary):
	var pos: int = st["pos"]
	var tokens: Array = st["tokens"]
	if pos < 0 or pos >= tokens.size():
		return []
	return tokens[pos]


static func _advance(st: Dictionary) -> void:
	st["pos"] = int(st["pos"]) + 1


static func _expect_op(st: Dictionary, op: String) -> bool:
	var t = _peek(st)
	if t.is_empty() or t[0] != "op" or t[1] != op:
		st["ok"] = false
		return false
	_advance(st)
	return true


# ===========================================================================
# 小工具
# ===========================================================================

static func _has_tag(text: String, tag: String) -> bool:
	var re := RegEx.new()
	re.compile("<" + tag + "\\b")
	return re.search(text) != null


static func _section(text: String, tag: String) -> String:
	var re := RegEx.new()
	re.compile("(?s)<" + tag + "\\b[^>]*>(.*?)</" + tag + ">")
	var m := re.search(text)
	return m.get_string(1) if m != null else ""


static func _tag_text(section: String, tag: String) -> String:
	return _section(section, tag).strip_edges().xml_unescape()


# 同时匹配 <Tag ...>...</Tag> 和 <Tag ... />，返回 {attrs, body} 列表。
static func _sections_with_self(text: String, tag: String) -> Array:
	var out: Array = []
	var re := RegEx.new()
	re.compile("(?s)<" + tag + "\\b([^>]*)>(.*?)</" + tag + ">")
	for m in re.search_all(text):
		out.append({"attrs": m.get_string(1), "body": m.get_string(2)})
	var re_self := RegEx.new()
	re_self.compile("<" + tag + "\\b([^>]*?)/>")
	for m in re_self.search_all(text):
		out.append({"attrs": m.get_string(1), "body": ""})
	return out


# 匹配叶子标签(<Add .../>、<Face .../>、<Axis .../> 等)，返回属性字典列表。
static func _all_tag_attrs(text: String, tag: String) -> Array:
	var out: Array = []
	var re := RegEx.new()
	re.compile("<" + tag + "\\b([^>]*?)/?>")
	for m in re.search_all(text):
		out.append(_attrs(m.get_string(1)))
	return out


# 把 pCubes 会忽略、但本软件识别的 #... # 高级注释转成所属
# <Axes>/<Axis> 标签的隐藏属性。只改内存中的解析文本，不改源文件。
static func _apply_advanced_comments(text: String) -> String:
	var lines := text.split("\n")
	var re_tag := RegEx.new()
	re_tag.compile("<(?:Axes|Axis)\\b[^>]*>")
	for li in lines.size():
		var line := lines[li]
		var m := re_tag.search(line)
		if m == null:
			continue
		var tail := line.substr(m.get_end()).strip_edges()
		if not tail.begins_with("#"):
			continue
		var comment := tail
		while comment.begins_with("#"):
			comment = comment.substr(1)
		while comment.ends_with("#"):
			comment = comment.substr(0, comment.length() - 1)
		comment = comment.strip_edges()
		if comment.is_empty():
			continue
		var re_pair := RegEx.new()
		re_pair.compile("([A-Za-z_][A-Za-z0-9_]*)\\s*=\\s*(?:\"([^\"]*)\"|([^\\s#]+))")
		var ins := ""
		for pm in re_pair.search_all(comment):
			var key := pm.get_string(1)
			var val := pm.get_string(2)
			if val.is_empty():
				val = pm.get_string(3)
			if key.is_empty() or val.is_empty():
				continue
			ins += " %s=\"%s\"" % [key, val.replace("\"", "&quot;")]
		if ins.is_empty():
			continue
		var insert_at := m.get_end() - 1
		if insert_at > 0 and line[insert_at - 1] == "/":
			insert_at -= 1
		lines[li] = line.substr(0, insert_at) + ins + line.substr(insert_at)
	return "\n".join(lines)


static func _attrs(s: String) -> Dictionary:
	var re := RegEx.new()
	re.compile("([A-Za-z_][A-Za-z0-9_:.\\-]*)\\s*=\\s*(?:\"([^\"]*)\"|'([^']*)')")
	var out := {}
	for m in re.search_all(s):
		var v := m.get_string(2) if m.get_string(2) != "" else m.get_string(3)
		out[m.get_string(1)] = v.xml_unescape()
	return out


static func _numbers(s: String) -> Array:
	var out: Array = []
	for part in s.split(",", false):
		out.append(float(part.strip_edges()))
	return out


static func _parse_vec3(s: String, vars: Dictionary) -> Dictionary:
	var parts: Array = []
	if s.contains(";"):
		parts = s.split(";", false)
	else:
		parts = s.split(",", false)
	if parts.size() < 3:
		return {"ok": false, "value": Vector3.ZERO}
	var vals: Array = []
	for i in 3:
		var v := _eval_expr(str(parts[i]), vars)
		if is_nan(v):
			return {"ok": false, "value": Vector3.ZERO}
		vals.append(v)
	return {"ok": true, "value": Vector3(float(vals[0]), float(vals[1]), float(vals[2]))}


static func _parse_number_list(s: String, vars: Dictionary) -> Array:
	var out: Array = []
	for part in s.split(";", false):
		var p := part.strip_edges()
		if p.is_empty():
			continue
		var v := _eval_expr(p, vars)
		if not is_nan(v):
			out.append(v)
	return out


static func _vectors_from_arrays(s: String, vars: Dictionary) -> Array:
	var out: Array = []
	var names: Array = []
	for p in s.split(";", false):
		names.append(p.strip_edges())
	if names.size() < 3:
		return out
	var arrays: Array = []
	var count := -1
	for n in names:
		var v = vars.get(n)
		if not (v is Array):
			v = vars.get(n.to_lower())
		if not (v is Array):
			return []
		arrays.append(v)
		if count < 0:
			count = v.size()
		else:
			count = mini(count, v.size())
	for i in count:
		out.append(Vector3(float(arrays[0][i]), float(arrays[1][i]), float(arrays[2][i])))
	return out


static func _color_code_map() -> Dictionary:
	if not _color_codes.is_empty():
		return _color_codes
	if not FileAccess.file_exists(COLOR_CODES_PATH):
		return _color_codes
	var text := FileAccess.get_file_as_string(COLOR_CODES_PATH)
	var re := RegEx.new()
	re.compile("([A-Za-z][A-Za-z0-9_/\\-]*)\\s*=\\s*\"([0-9A-Fa-f]{6,8})\"")
	for m in re.search_all(text):
		_color_codes[m.get_string(1)] = m.get_string(2)
	return _color_codes


static func _parse_color(s: String, vars: Dictionary):
	var t := s.strip_edges()
	if t == "-1" or t == "-2":
		return null
	var codes := _color_code_map()
	if codes.has(t):
		return Color.html(str(codes[t]))
	if t.begins_with("'") and t.ends_with("'") and t.length() >= 3:
		t = t.substr(1, t.length() - 2)
	if t.begins_with("#"):
		t = t.substr(1)
	if (t.length() == 6 or t.length() == 8) and _is_hex(t):
		return Color.html(t)
	if vars.has(t) and vars[t] is String:
		return _parse_color(str(vars[t]), {})
	return Color(0.5, 0.5, 0.5)


static func _is_hex(s: String) -> bool:
	for i in s.length():
		var c := s[i]
		if not ((c >= "0" and c <= "9") or (c >= "a" and c <= "f") or (c >= "A" and c <= "F")):
			return false
	return true


static func _is_digit(c: String) -> bool:
	return c >= "0" and c <= "9"


static func _is_ident_start(c: String) -> bool:
	return (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or c == "_"


static func _is_ident_char(c: String) -> bool:
	return _is_ident_start(c) or _is_digit(c)


static func _pick_turn(list: Array) -> float:
	var best := 0.0
	for v in list:
		if v > EPS and (best <= EPS or v < best):
			best = v
	return best


static func _unique_sorted(values: Array) -> Array:
	var out: Array = []
	for v in values:
		var dup := false
		for o in out:
			if absf(float(v) - float(o)) <= 1e-8:
				dup = true
				break
		if not dup:
			out.append(float(v))
	out.sort()
	return out


# 规范轴方向：让最后一个非零分量为正。pCubes 的示例(0;1;1、1;1;1 等)都遵循
# 这个约定，这样层号从轴反方向到正方向的含义才稳定。
static func _canonical_axis(a: Vector3) -> Vector3:
	var v := a.normalized()
	if absf(v.z) > EPS:
		if v.z < 0.0:
			v = -v
	elif absf(v.y) > EPS:
		if v.y < 0.0:
			v = -v
	elif absf(v.x) > EPS:
		if v.x < 0.0:
			v = -v
	if absf(v.x) < 1e-9:
		v.x = 0.0
	if absf(v.y) < 1e-9:
		v.y = 0.0
	if absf(v.z) < 1e-9:
		v.z = 0.0
	return v.normalized()


# ===========================================================================
# pCubes 导出
# ===========================================================================

static func _stringify_pcubes(def: Dictionary) -> String:
	var parts: Array = def.get("parts", [])
	if parts.is_empty() and def.has("base"):
		parts = [def["base"]]
	if parts.is_empty():
		push_error("PuzzleXML: 没有几何体可导出")
		return ""

	var W := _compute_extent(parts)
	var groups := _build_groups(def)
	if groups.is_empty():
		push_error("PuzzleXML: 没有转动轴可导出")
		return ""

	# 收集所有非零切割距离，用 Script 变量统一表示。
	var dist_values: Array = []
	for grp in groups:
		for p in grp["planes"]:
			if absf(float(p)) > EPS:
				dist_values.append(absf(float(p)))
	dist_values = _unique_sorted(dist_values)

	var dist_names := {}
	var dist_exprs := {}
	for i in dist_values.size():
		var name := "D" if i == 0 else "D%d" % (i + 1)
		dist_names[_key_num(float(dist_values[i]))] = name
		dist_exprs[name] = _ratio_expr(float(dist_values[i]) / W)

	for grp in groups:
		var arr: Array = []
		for p in grp["planes"]:
			var pv := float(p)
			if absf(pv) <= EPS:
				arr.append("0")
			else:
				var name: String = str(dist_names.get(_key_num(absf(pv)), ""))
				if name.is_empty():
					arr.append(_num(pv))
				else:
					arr.append(("-" if pv < 0.0 else "") + name)
		grp["plane_expr"] = "; ".join(arr)
		var fixed_arr: Array = []
		for f in grp["fixed"]:
			fixed_arr.append(str(f))
		grp["fixed_expr"] = "; ".join(fixed_arr)
		var surface_type := str(grp.get("surface_type", ""))
		var adv_comment := ""
		if surface_type == "curved_cone":
			adv_comment = "Type = \"Cone\" SlopeAngle = \"%s\" Side = \"%s\"" % [
				_num(float(grp.get("surface_slope", PI / 4.0))),
				_num(float(grp.get("surface_side", 1.0)))]
		elif surface_type == "sphere":
			adv_comment = "Type = \"Sphere\" Radius = \"%s\" Side = \"%s\"" % [
				_num(float(grp.get("surface_radius", 0.5))),
				_num(float(grp.get("surface_side", 1.0)))]
		grp["advanced_comment"] = adv_comment
		# TurningAngles 可以按层写列表，例如 Pi/4; Pi/2; Pi/2; Pi/2; Pi/4。
		var nlayers: int = (grp["planes"] as Array).size() + 1
		var lt: Dictionary = grp.get("layer_turns", {})
		var lj: Dictionary = grp.get("layer_jumbles", {})
		var gt0 := float(grp.get("turn", def.get("turn", PI / 2.0)))
		var gj0 := float(grp.get("jumble", def.get("jumble", 0.0)))
		var turn_list: Array = []
		var jumble_list: Array = []
		var same_turn := true
		var same_jumble := true
		for li in nlayers:
			var gv := float(lt.get(li, gt0))
			var jv := float(lj.get(li, gj0))
			turn_list.append(gv)
			jumble_list.append(jv)
			if absf(gv - float(turn_list[0])) > 1e-9:
				same_turn = false
			if absf(jv - float(jumble_list[0])) > 1e-9:
				same_jumble = false
		if same_turn:
			grp["turn_expr"] = _num(float(turn_list[0]))
		else:
			var ts: Array = []
			for v in turn_list:
				ts.append(_num(float(v)))
			grp["turn_expr"] = "; ".join(ts)
		if same_jumble and float(jumble_list[0]) <= EPS:
			grp["jumble_expr"] = ""
		elif same_jumble:
			grp["jumble_expr"] = _num(float(jumble_list[0]))
		else:
			var js: Array = []
			for v in jumble_list:
				js.append(_num(float(v)))
			grp["jumble_expr"] = "; ".join(js)

	var turn: float = float(def.get("turn", PI / 2.0))
	var jumble: float = float(def.get("jumble", 0.0))
	var turn_expr := _angle_expr(turn)
	var turn_var := ""
	if turn_expr.is_empty():
		turn_var = "T"
		turn_expr = "T"
	var jumble_expr := _jumble_expr(jumble)
	var jumble_var := ""
	if jumble > EPS and jumble_expr.is_empty():
		jumble_var = "J"
		jumble_expr = "J"
	if jumble <= EPS:
		jumble_expr = ""

	var lines: Array = []
	lines.append("<?xml version = \"1.0\" encoding = \"UTF-8\"?>")
	lines.append("<xml Data_Version = \"2\" >")
	lines.append("")

	var nm := str(def.get("name", "Puzzle"))
	var inventor := str(def.get("inventor", "")).strip_edges()
	var menu := str(def.get("menu", "")).strip_edges()
	if menu.is_empty():
		menu = "Other cubes\\" + nm + "\\" + nm

	lines.append("    <Interface>")
	lines.append("        <Name>%s</Name>" % nm.xml_escape())
	lines.append("        <Menu>%s</Menu>" % menu.xml_escape())
	if not inventor.is_empty():
		lines.append("        <Inventor>%s</Inventor>" % inventor.xml_escape())
	var programmer := str(def.get("programmer", "")).strip_edges()
	if not programmer.is_empty():
		lines.append("        <Programmer>%s</Programmer>" % programmer.xml_escape())
	var added := str(def.get("added", "")).strip_edges()
	if not added.is_empty():
		lines.append("        <Added>%s</Added>" % added.xml_escape())
	var link := str(def.get("link", "")).strip_edges()
	if not link.is_empty():
		lines.append("        <Link>%s</Link>" % link.xml_escape())
	lines.append("    </Interface>")
	lines.append("")

	lines.append("    <Script>")
	lines.append("        W := %s;" % _num(W))
	for i in dist_values.size():
		var name := "D" if i == 0 else "D%d" % (i + 1)
		lines.append("        %s := %s;" % [name, dist_exprs[name]])
	if not turn_var.is_empty():
		lines.append("        T := %s;" % _num(turn))
	if not jumble_var.is_empty():
		lines.append("        J := %s;" % _num(jumble))
	lines.append("    </Script>")
	lines.append("")

	# 相同的 TurningAngles / JumbleAngle / PlaneDistances / FixedLayers 合并在
	# 一个 <Axes> 里；不同的组合拆成多个 <Axes>。
	var sig_order: Array = []
	var sig_map := {}
	for grp in groups:
		var sig := "%s|%s|%s|%s|%d|%d|%s|%s|%s" % [
			str(grp.get("turn_expr", turn_expr)),
			str(grp.get("jumble_expr", jumble_expr)),
			grp["plane_expr"], grp["fixed_expr"],
			int(grp.get("axes_group", -1)), int(grp.get("axes_with_layer", -1)),
			str(grp.get("base_vector", Vector3.ZERO)),
			str(grp.get("available_angles", [])),
			str(grp.get("advanced_comment", ""))]
		if not sig_map.has(sig):
			sig_map[sig] = []
			sig_order.append(sig)
		sig_map[sig].append(grp)

	for sig in sig_order:
		var grps: Array = sig_map[sig]
		var first: Dictionary = grps[0]
		var attr := "TurningAngles = \"%s\"" % str(first.get("turn_expr", turn_expr))
		var jexpr := str(first.get("jumble_expr", jumble_expr))
		if not jexpr.is_empty():
			attr += " JumbleAngle = \"%s\"" % jexpr
		attr += " PlaneDistances = \"%s\"" % first["plane_expr"]
		var av: Array = first.get("available_angles", [])
		if not av.is_empty():
			var avs: Array = []
			for v in av:
				avs.append(_num(float(v)))
			attr += " AvailableAngles = \"%s\"" % "; ".join(avs)
		var taw := int(first.get("axes_with_layer", -1))
		if taw >= 0 and str(first.get("surface_type", "")).is_empty():
			attr += " TurnAxesWithLayer = \"%d\"" % taw
		# 只有确实存在不可转层时才写 FixedLayers。
		# 3x3x3 的所有层都可转，fixed_expr 为空，不会凭空补 "1"。
		var fexpr := str(first.get("fixed_expr", ""))
		if not fexpr.is_empty():
			attr += " FixedLayers = \"%s\"" % fexpr
		var adv := str(first.get("advanced_comment", ""))
		if adv.is_empty():
			lines.append("    <Axes %s >" % attr)
		else:
			lines.append("    <Axes %s > #%s#" % [attr, adv])
		for grp in grps:
			var bvec: Vector3 = grp.get("base_vector", Vector3.ZERO)
			var base_attr := ""
			if bvec.length() > 1e-9:
				base_attr = " BaseVector = \"%s; %s; %s\"" % [
					_num(bvec.x), _num(bvec.y), _num(bvec.z)]
			lines.append("        <Axis NormVector = \"%s\"%s />" % [
				_axis_vector_expr(grp["axis"]), base_attr])
		lines.append("    </Axes>")
		lines.append("")

	lines.append("    <Figure>")
	var runtime_parts: Array = def.get("pieces", []) if bool(def.get("explicit", false)) else []
	var raw_bandage_ids: Array = []
	var bandage_counts: Dictionary = {}
	for bi in parts.size():
		var bp: Dictionary = parts[bi]
		var rp: Dictionary = runtime_parts[bi] if bi < runtime_parts.size() else {}
		var raw_bid := int(bp.get("bandage_id", rp.get("bandage_id", -1)))
		raw_bandage_ids.append(raw_bid)
		if raw_bid > 0:
			bandage_counts[raw_bid] = int(bandage_counts.get(raw_bid, 0)) + 1
	var bandage_remap: Dictionary = {}
	var bandage_write_ids: Array = []
	var next_bandage_group := 1
	for raw_v in raw_bandage_ids:
		var rb := int(raw_v)
		if rb >= 1 and int(bandage_counts.get(rb, 0)) >= 2:
			if not bandage_remap.has(rb):
				bandage_remap[rb] = next_bandage_group
				next_bandage_group += 1
			bandage_write_ids.append(int(bandage_remap[rb]))
		else:
			bandage_write_ids.append(-1)
	for part_index in parts.size():
		var part: Dictionary = parts[part_index]
		lines.append("")
		lines.append("        <Part>")
		lines.append("            <Vertices>")
		for v in part["vertices"]:
			lines.append("                <Add Vector=\"%s; %s; %s\"/>" % [
				_num(v.x), _num(v.y), _num(v.z)])
		lines.append("            </Vertices>")
		var pc: Vector3 = _centroid(part["vertices"])
		lines.append("            <Faces>")
		for f in part["faces"]:
			var idx: PackedInt32Array = f["indices"]
			if idx.size() >= 3:
				var a: Vector3 = part["vertices"][idx[0]]
				var b: Vector3 = part["vertices"][idx[1]]
				var c: Vector3 = part["vertices"][idx[2]]
				var fc := (a + b + c) / 3.0
				var n := (b - a).cross(c - a)
				# pCubes 默认背面剔除；导出时保证每个面的索引从外部看是逆时针。
				if n.dot(fc - pc) < 0.0:
					var rev := PackedInt32Array()
					for k in range(idx.size() - 1, -1, -1):
						rev.append(idx[k])
					idx = rev
			var idx_s: Array = []
			for i in idx:
				idx_s.append(str(i))
			var col = f.get("color", null)
			if col is Color:
				lines.append("                <Face Color=\"%s\" VertexIndexes=\"%s\"/>" % [
					_color_hex(col), "; ".join(idx_s)])
			else:
				# pCubes 的标准展开文件里内部面不写 Color，而不是 Color="-1"。
				lines.append("                <Face VertexIndexes=\"%s\"/>" % "; ".join(idx_s))
		lines.append("            </Faces>")
		var runtime_part: Dictionary = runtime_parts[part_index] if part_index < runtime_parts.size() else {}
		if part.has("sides") or runtime_part.has("sides"):
			var sides_src = part.get("sides", runtime_part.get("sides", []))
			var sides_txt: Array = []
			for sv in sides_src:
				sides_txt.append(str(int(round(float(sv)))))
			if not sides_txt.is_empty():
				lines.append("            <Sides Values=\"%s\"/>" % ";".join(sides_txt))
		if part.has("cut_edges") or runtime_part.has("cut_edges"):
			var ce_src = part.get("cut_edges", runtime_part.get("cut_edges", PackedVector3Array()))
			if ce_src.size() >= 2:
				lines.append("            <CutEdges>")
				for ev in ce_src:
					lines.append("                <Add Vector=\"%s; %s; %s\"/>" % [
						_num(ev.x), _num(ev.y), _num(ev.z)])
				lines.append("            </CutEdges>")
		if part_index < bandage_write_ids.size() and int(bandage_write_ids[part_index]) >= 1:
			lines.append("            <Bandage Group=\"%d\"/>" % int(bandage_write_ids[part_index]))
		lines.append("        </Part>")
	if bool(def.get("split_by_axes", true)):
		lines.append("")
		lines.append("        <SplitByAxes/>")
	if bool(def.get("remove_gray", false)):
		lines.append("        <RemoveGrayParts/>")
	for c in def.get("connects", []):
		var ls: Array = []
		for v in c.get("layers", []):
			ls.append(str(int(round(float(v)))))
		lines.append("        <Connect Axis=\"%d\" Layers=\"%s\"/>" % [
			int(c.get("axis_index", 0)), ";".join(ls)])
	lines.append("    </Figure>")
	lines.append("")
	var history: Array = def.get("move_history", [])
	if not history.is_empty():
		lines.append("    #History#")
		for move in history:
			var layers_txt: Array = []
			for lv in move.get("layers", []):
				layers_txt.append(str(int(round(float(lv)))))
			lines.append("        <Turn Axis=\"%d\" Layers=\"%s\" Angle=\"%s\"/>" % [
				int(move.get("axis", 0)), ";".join(layers_txt),
				_num(float(move.get("angle", 0.0)))])
		lines.append("    #/History#")
		lines.append("")
	lines.append("</xml>")
	return "\n".join(lines) + "\n"


static func _centroid(points: PackedVector3Array) -> Vector3:
	var c := Vector3.ZERO
	for p in points:
		c += p
	return c / maxf(1.0, float(points.size()))


# 把 grip 按“同一条直线”分组，并换算成 pCubes 的层定义。
static func _build_groups(def: Dictionary) -> Array:
	var by_key := {}
	var order: Array = []
	for g in def.get("grips", []):
		var axis: Vector3 = g["axis"]
		if axis.length() < EPS:
			continue
		var off := float(g.get("offset", 0.0))
		var min_d := float(g.get("min_offset", off))
		var max_d := float(g.get("max_offset", FAR))
		if max_d > FAR * 0.5:
			max_d = FAR
		if min_d < -FAR * 0.5:
			min_d = -FAR
		if min_d > max_d:
			var tmp := min_d
			min_d = max_d
			max_d = tmp
		var c := _canonical_axis(axis)
		var sgn := 1.0 if axis.normalized().dot(c) >= 0.0 else -1.0
		var lo: float
		var hi: float
		if sgn > 0.0:
			lo = min_d
			hi = max_d
		else:
			lo = -max_d if max_d < FAR * 0.5 else -FAR
			hi = -min_d if min_d > -FAR * 0.5 else FAR
		var group := int(g.get("axes_group", -1))
		var taw := int(g.get("axes_with_layer", -1))
		var surf_d: Dictionary = g.get("surface", {})
		var stype := str(surf_d.get("type", ""))
		if not stype.is_empty():
			taw = -1
		var base: Vector3 = g.get("base_vector", Vector3.ZERO)
		var avail: Array = g.get("available_angles", [])
		var key := "%s|%d|%d|%s|%s" % [_axis_key(c), group, taw,
				"%s,%s,%s" % [_key_num(base.x), _key_num(base.y), _key_num(base.z)],
				str(avail)]
		if not by_key.has(key):
			by_key[key] = {
				"axis": c, "planes": [], "regions": [],
				"axes_group": group, "axes_with_layer": taw,
				"base_vector": base, "available_angles": avail.duplicate(),
				"axis_index_hint": int(g.get("axis_index", -1)),
				"turn": float(g.get("turn", def.get("turn", PI / 2.0))),
				"jumble": float(g.get("jumble", def.get("jumble", 0.0))),
				"surface_type": stype,
				"surface_slope": atan(float(surf_d.get("slope", 0.0))) if stype == "curved_cone" else 0.0,
				"surface_radius": float(surf_d.get("radius", 0.0)) if stype == "sphere" else 0.0,
				"surface_side": float(g.get("side", 1.0)),
				"layer_turns": {}, "layer_jumbles": {},
			}
			order.append(key)
		var gkey: Dictionary = by_key[key]
		var gl := int(g.get("layer", -1))
		if gl >= 0:
			gkey["layer_turns"][gl] = float(g.get("turn", def.get("turn", PI / 2.0)))
			gkey["layer_jumbles"][gl] = float(g.get("jumble", def.get("jumble", 0.0)))
		var grp: Dictionary = by_key[key]
		if lo > -FAR * 0.5:
			grp["planes"].append(lo)
		if hi < FAR * 0.5:
			grp["planes"].append(hi)
		grp["regions"].append({"lo": lo, "hi": hi})

	var out: Array = []
	for key in order:
		var grp: Dictionary = by_key[key]
		var plane_hints: Array = def.get("axis_plane_distances", [])
		var axis_hint := int(grp.get("axis_index_hint", -1))
		if axis_hint >= 0 and axis_hint < plane_hints.size() \
				and plane_hints[axis_hint] is Array:
			# 保留原 PlaneDistances；相同切面按 pCubes 规则去重。
			grp["planes"] = _unique_sorted((plane_hints[axis_hint] as Array).duplicate())
		else:
			grp["planes"] = _unique_sorted(grp["planes"])
		var planes: Array = grp["planes"]
		var turnable := {}
		for layer_key in grp.get("layer_turns", {}).keys():
			var idx := int(layer_key)
			if idx >= 0 and idx < planes.size() + 1:
				turnable[idx] = true
		if turnable.is_empty():
			# 手工构造的 grip 可能没有 layer 字段，按区域回落推断。
			for r in grp["regions"]:
				var ridx := _region_layer(float(r["lo"]), planes)
				if ridx >= 0:
					turnable[ridx] = true
		var fixed: Array = []
		for i in planes.size() + 1:
			if not turnable.has(i):
				fixed.append(i)
		grp["fixed"] = fixed
		out.append(grp)

	# 如果 def 带有 axis_order(从 XML 读入)，按它排序；
	# 否则用稳定的字典序。
	var hint: Array = def.get("axis_order", [])
	if not hint.is_empty():
		var ordered: Array = []
		var remaining := out.duplicate()
		for h in hint:
			var hk := _axis_key(_canonical_axis(h))
			for i in range(remaining.size()):
				if _axis_key(remaining[i]["axis"]) == hk:
					ordered.append(remaining[i])
					remaining.remove_at(i)
					break
		for g in remaining:
			ordered.append(g)
		out = ordered
	else:
		for i in range(1, out.size()):
			var j := i
			while j > 0 and _axis_less(out[j]["axis"], out[j - 1]["axis"]):
				var tmp = out[j]
				out[j] = out[j - 1]
				out[j - 1] = tmp
				j -= 1
	return out


static func _region_layer(lo: float, planes: Array) -> int:
	if lo <= -FAR * 0.5:
		return 0
	var idx := 0
	for p in planes:
		if float(p) <= lo + 1e-8:
			idx += 1
	return idx


static func _compute_extent(parts: Array) -> float:
	var m := 0.0
	for part in parts:
		for v in part["vertices"]:
			m = maxf(m, maxf(absf(v.x), maxf(absf(v.y), absf(v.z))))
	if m < EPS:
		m = 1.0
	return m


static func _num(v: float) -> String:
	if absf(v) < 1e-12:
		return "0"
	var s := String.num(v, 12)
	if s.contains("."):
		while s.ends_with("0"):
			s = s.substr(0, s.length() - 1)
		if s.ends_with("."):
			s = s.substr(0, s.length() - 1)
	if s == "-0":
		return "0"
	return s


static func _key_num(v: float) -> String:
	return "%.9f" % v


static func _coord_expr(v: float, W: float) -> String:
	if absf(v) < 1e-12:
		return "0"
	var e := _ratio_expr(absf(v) / W)
	return ("-" + e) if v < 0.0 else e


# 把正比值表示成 W 的简单表达式；优先整数比，其次平方根比。
static func _ratio_expr(r: float) -> String:
	if r < 1e-12:
		return "0"
	if absf(r - 1.0) < 1e-9:
		return "W"
	for q in range(1, 65):
		var p := int(round(r * q))
		if p <= 0:
			continue
		if absf(r - float(p) / float(q)) <= 1e-9:
			var g := _gcd(p, q)
			p /= g
			q /= g
			if p == 1 and q == 1:
				return "W"
			if p == 1:
				return "W / %d" % q
			if q == 1:
				return "W * %d" % p
			return "W * %d / %d" % [p, q]
	var r2 := r * r
	for q in range(1, 65):
		var p := int(round(r2 * q))
		if p <= 0:
			continue
		if absf(r2 - float(p) / float(q)) <= 1e-9:
			var g2 := _gcd(p, q)
			p /= g2
			q /= g2
			if p == 1 and q == 1:
				return "W"
			if p == 1:
				return "W / sqrt(%d)" % q
			if q == 1:
				return "W * sqrt(%d)" % p
			return "W * sqrt(%d / %d)" % [p, q]
	return "W * " + _num(r)


static func _angle_expr(angle: float) -> String:
	if absf(angle) < EPS:
		return "0"
	var neg := angle < 0.0
	var r := absf(angle) / PI
	for q in range(1, 25):
		var p := int(round(r * q))
		if p <= 0:
			continue
		if absf(r - float(p) / float(q)) <= 1e-9:
			var g := _gcd(p, q)
			p /= g
			q /= g
			var e := ""
			if p == 1 and q == 1:
				e = "Pi"
			elif p == 1:
				e = "Pi / %d" % q
			elif q == 1:
				e = "Pi * %d" % p
			else:
				e = "Pi * %d / %d" % [p, q]
			return ("-" + e) if neg else e
	return ""


static func _jumble_expr(j: float) -> String:
	if j <= EPS:
		return ""
	var c := cos(j)
	for q in range(1, 65):
		var p := int(round(c * q))
		if p < -q or p > q:
			continue
		if absf(c - float(p) / float(q)) <= 1e-9:
			var g := _gcd(p, q)
			p /= g
			q /= g
			if p == 0 and q == 1:
				return "Pi / 2"
			if p == 1 and q == 1:
				return "0"
			if p == -1 and q == 1:
				return "Pi"
			if q == 1:
				return "Arccos(%d)" % p
			return "Arccos(%d/%d)" % [p, q]
	return _angle_expr(j)


static func _axis_vector_expr(c: Vector3) -> String:
	var comps := [c.x, c.y, c.z]
	var min_abs := 1e9
	for v in comps:
		if absf(v) > 1e-9:
			min_abs = minf(min_abs, absf(v))
	if min_abs < 1e8:
		var ints: Array = []
		var ok := true
		for v in comps:
			var q := float(v) / min_abs
			var r := roundf(q)
			if absf(q - r) > 1e-5 or absf(r) > 16.0:
				ok = false
				break
			ints.append(int(r))
		if ok:
			return "%d; %d; %d" % [ints[0], ints[1], ints[2]]
	return "%s; %s; %s" % [_num(c.x), _num(c.y), _num(c.z)]


static func _axis_key(c: Vector3) -> String:
	return "%.6f,%.6f,%.6f" % [c.x, c.y, c.z]


static func _axis_less(a: Vector3, b: Vector3) -> bool:
	if absf(a.x - b.x) > 1e-6:
		return a.x < b.x
	if absf(a.y - b.y) > 1e-6:
		return a.y < b.y
	return a.z < b.z - 1e-6


static func _color_hex(c: Color) -> String:
	var r := clampi(roundi(c.r * 255.0), 0, 255)
	var g := clampi(roundi(c.g * 255.0), 0, 255)
	var b := clampi(roundi(c.b * 255.0), 0, 255)
	return "%02X%02X%02X" % [r, g, b]


static func _gcd(a: int, b: int) -> int:
	a = abs(a)
	b = abs(b)
	while b != 0:
		var t := a % b
		a = b
		b = t
	return a
