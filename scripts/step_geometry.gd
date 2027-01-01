extends RefCounted

## Minimal standalone STEP/STP geometry reader for planar polygonal B-reps.
## It intentionally reads geometry only: product/style/colour entities are ignored.


static func parse_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"error": "文件不存在: " + path}
	return parse_text(FileAccess.get_file_as_string(path), path.get_file().get_basename())


static func parse_text(text: String, source_name: String = "") -> Dictionary:
	var clean := _strip_comments(text)
	var re := RegEx.new()
	re.compile("(?s)DATA\\s*;(.*?)ENDSEC\\s*;")
	var dm := re.search(clean)
	if dm == null:
		return {"error": "找不到 STEP DATA 段"}
	var entities := _parse_entities(dm.get_string(1))
	var solid_ids: Array = []
	for id in entities.keys():
		if str(entities[id].get("type", "")) == "MANIFOLD_SOLID_BREP":
			solid_ids.append(id)
	solid_ids.sort()
	if solid_ids.is_empty():
		return {"error": "没有找到 MANIFOLD_SOLID_BREP 实体"}
	var parts: Array = []
	var warnings: Array = []
	for si in solid_ids.size():
		var part := _solid_to_part(entities, int(solid_ids[si]), warnings)
		if not part.is_empty():
			part["name"] = "%s_%d" % [source_name, si + 1] if solid_ids.size() > 1 else source_name
			parts.append(part)
	if parts.is_empty():
		return {"error": "没有解析出可用的多边形 B-rep 面", "warnings": warnings}
	var unit := "mm" if clean.contains(".MILLI.") else "unit"
	return {
		"name": source_name,
		"units": unit,
		"parts": parts,
		"warnings": warnings,
	}


static func _strip_comments(text: String) -> String:
	var re := RegEx.new()
	re.compile("(?s)/\\*.*?\\*/")
	return re.sub(text, " ", true)


static func _split_statements(section: String) -> Array:
	var out: Array = []
	var cur := ""
	var in_string := false
	var i := 0
	while i < section.length():
		var ch := section[i]
		if in_string:
			cur += ch
			if ch == "'":
				if i + 1 < section.length() and section[i + 1] == "'":
					cur += "'"
					i += 1
				else:
					in_string = false
		else:
			if ch == "'":
				in_string = true
				cur += ch
			elif ch == ";":
				if not cur.strip_edges().is_empty():
					out.append(cur.strip_edges())
				cur = ""
			else:
				cur += ch
		i += 1
	if not cur.strip_edges().is_empty():
		out.append(cur.strip_edges())
	return out


static func _parse_entities(section: String) -> Dictionary:
	var entities: Dictionary = {}
	for stmt_v in _split_statements(section):
		var stmt: String = stmt_v
		var eq: int = stmt.find("=")
		if eq <= 0:
			continue
		var lhs: String = stmt.substr(0, eq).strip_edges()
		if not lhs.begins_with("#"):
			continue
		var body: String = stmt.substr(eq + 1).strip_edges()
		var lp: int = body.find("(")
		if lp <= 0 or not body.ends_with(")"):
			continue
		var typ: String = body.substr(0, lp).strip_edges().to_upper()
		var id: int = int(lhs.substr(1))
		var parsed_args := _parse_value("(" + body.substr(lp + 1, body.length() - lp - 2) + ")")
		entities[id] = {
			"type": typ,
			"args": parsed_args.get("value", []) if parsed_args.get("value") is Array else [],
		}
	return entities


static func _parse_value(text: String, start_pos: int = 0) -> Dictionary:
	var pos := start_pos
	while pos < text.length() and text[pos] in [" ", "\t", "\r", "\n"]:
		pos += 1
	if pos >= text.length():
		return {"value": null, "pos": pos}
	var ch := text[pos]
	if ch == "(":
		var arr: Array = []
		pos += 1
		while pos < text.length():
			while pos < text.length() and text[pos] in [" ", "\t", "\r", "\n"]:
				pos += 1
			if pos >= text.length() or text[pos] == ")":
				pos += 1
				break
			var child := _parse_value(text, pos)
			arr.append(child["value"])
			pos = int(child["pos"])
			while pos < text.length() and text[pos] in [" ", "\t", "\r", "\n"]:
				pos += 1
			if pos < text.length() and text[pos] == ",":
				pos += 1
		return {"value": arr, "pos": pos}
	if ch == "'":
		var out := ""
		pos += 1
		while pos < text.length():
			var c := text[pos]
			if c == "'":
				if pos + 1 < text.length() and text[pos + 1] == "'":
					out += "'"
					pos += 2
					continue
				pos += 1
				break
			out += c
			pos += 1
		return {"value": out, "pos": pos}
	if ch == "#":
		pos += 1
		var ns := ""
		while pos < text.length() and text[pos].is_valid_int():
			ns += text[pos]
			pos += 1
		return {"value": {"ref": int(ns)}, "pos": pos}
	if ch == "$":
		return {"value": null, "pos": pos + 1}
	if ch == "*":
		return {"value": "*", "pos": pos + 1}
	if ch == ".":
		var end := text.find(".", pos + 1)
		if end < 0:
			return {"value": null, "pos": text.length()}
		var et := text.substr(pos + 1, end - pos - 1).to_upper()
		return {"value": true if et == "T" else false if et == "F" else et, "pos": end + 1}
	var p2 := pos
	while p2 < text.length() and not (text[p2] in [",", ")", " ", "\t", "\r", "\n"]):
		p2 += 1
	var tok := text.substr(pos, p2 - pos)
	if tok.is_valid_int():
		return {"value": int(tok), "pos": p2}
	if tok.is_valid_float():
		return {"value": float(tok), "pos": p2}
	return {"value": tok, "pos": p2}


static func _ref(v) -> int:
	if v is Dictionary and v.has("ref"):
		return int(v["ref"])
	return -1


static func _point(entities: Dictionary, point_id: int) -> Vector3:
	var e: Dictionary = entities.get(point_id, {})
	if str(e.get("type", "")) != "CARTESIAN_POINT":
		return Vector3.ZERO
	var args: Array = e.get("args", [])
	if args.size() < 2 or not (args[1] is Array) or (args[1] as Array).size() < 3:
		return Vector3.ZERO
	var c: Array = args[1]
	return Vector3(float(c[0]), float(c[1]), float(c[2]))


static func _vertex_point(entities: Dictionary, vertex_id: int) -> Vector3:
	var e: Dictionary = entities.get(vertex_id, {})
	if str(e.get("type", "")) == "VERTEX_POINT":
		var args: Array = e.get("args", [])
		if args.size() > 1:
			return _point(entities, _ref(args[1]))
	return Vector3.ZERO


static func _solid_to_part(entities: Dictionary, solid_id: int, warnings: Array) -> Dictionary:
	var solid: Dictionary = entities.get(solid_id, {})
	var sargs: Array = solid.get("args", [])
	if sargs.size() < 2:
		return {}
	var solid_color := _styled_color_hex(entities, solid_id)
	var shell: Dictionary = entities.get(_ref(sargs[1]), {})
	var sh_args: Array = shell.get("args", [])
	if sh_args.size() < 2 or not (sh_args[1] is Array):
		warnings.append("不支持的壳体类型")
		return {}
	var verts := PackedVector3Array()
	var vertex_map: Dictionary = {}
	var faces: Array = []
	for fref_v in sh_args[1]:
		var face: Dictionary = entities.get(_ref(fref_v), {})
		if str(face.get("type", "")) != "ADVANCED_FACE":
			continue
		var fargs: Array = face.get("args", [])
		if fargs.size() < 3:
			continue
		var surf_id := _ref(fargs[2])
		var surf: Dictionary = entities.get(surf_id, {})
		if str(surf.get("type", "")) != "PLANE":
			warnings.append("跳过非平面面: " + str(surf.get("type", "未知")))
			continue
		var bounds: Array = fargs[1] if fargs[1] is Array else []
		var outer_refs: Array = []
		for bref_v in bounds:
			var b: Dictionary = entities.get(_ref(bref_v), {})
			if str(b.get("type", "")) == "FACE_OUTER_BOUND":
				outer_refs.append(bref_v)
		if outer_refs.is_empty():
			outer_refs = bounds.duplicate()
		for bref_v in outer_refs:
			var face_color := _styled_color_hex(entities, _ref(fref_v))
			if face_color.is_empty():
				face_color = solid_color
			var bound: Dictionary = entities.get(_ref(bref_v), {})
			var ba: Array = bound.get("args", [])
			if ba.size() < 2:
				continue
			var loop: Dictionary = entities.get(_ref(ba[1]), {})
			if str(loop.get("type", "")) != "EDGE_LOOP":
				continue
			var la: Array = loop.get("args", [])
			if la.size() < 2 or not (la[1] is Array):
				continue
			var loop_ids: Array = []
			for oe_ref_v in la[1]:
				var oe: Dictionary = entities.get(_ref(oe_ref_v), {})
				var oa: Array = oe.get("args", [])
				if str(oe.get("type", "")) != "ORIENTED_EDGE" or oa.size() < 5:
					continue
				var edge: Dictionary = entities.get(_ref(oa[3]), {})
				var ea: Array = edge.get("args", [])
				if str(edge.get("type", "")) != "EDGE_CURVE" or ea.size() < 3:
					continue
				var forward := bool(oa[4])
				var vid := _ref(ea[1]) if forward else _ref(ea[2])
				loop_ids.append(vid)
			if loop_ids.size() < 3:
				continue
			# 除去相邻重复或闭合重复点。
			var cleaned: Array = []
			for vid_v in loop_ids:
				if cleaned.is_empty() or int(cleaned[cleaned.size() - 1]) != int(vid_v):
					cleaned.append(int(vid_v))
			if cleaned.size() > 1 and int(cleaned[0]) == int(cleaned[cleaned.size() - 1]):
				cleaned.pop_back()
			if cleaned.size() < 3:
				continue
			var idx := PackedInt32Array()
			for vid_v in cleaned:
				var vid := int(vid_v)
				if not vertex_map.has(vid):
					vertex_map[vid] = verts.size()
					verts.append(_vertex_point(entities, vid))
				idx.append(int(vertex_map[vid]))
			# 保留 STEP 的原始多边形面(例如四边形)，不要拆成三角面。
			# Link Cube 会在生成网格时自行三角化；这里提前拆分会让内部对角线
			# 被当成真实切割线画出来。
			faces.append({"indices": idx,
				"color": face_color if not face_color.is_empty() else null})
	if verts.is_empty() or faces.is_empty():
		return {}
	# Make face winding point outwards (planar convex solid convention).
	var center := Vector3.ZERO
	for v in verts:
		center += v
	center /= float(verts.size())
	for face in faces:
		var idx: PackedInt32Array = face["indices"]
		var normal := Vector3.ZERO
		var fc := Vector3.ZERO
		for j in idx.size():
			fc += verts[idx[j]]
		fc /= float(idx.size())
		var a := verts[idx[0]]
		for j in range(1, idx.size() - 1):
			normal += (verts[idx[j]] - a).cross(verts[idx[j + 1]] - a)
		if normal.dot(fc - center) < 0.0:
			var rev := PackedInt32Array()
			for j in range(idx.size() - 1, -1, -1):
				rev.append(idx[j])
			face["indices"] = rev
	return {"vertices": verts, "faces": faces}


static func _styled_color_hex(entities: Dictionary, target_id: int) -> String:
	for id in entities.keys():
		var e: Dictionary = entities[id]
		if str(e.get("type", "")) != "OVER_RIDING_STYLED_ITEM":
			continue
		var a: Array = e.get("args", [])
		if a.size() < 3 or _ref(a[2]) != target_id:
			continue
		var col := _style_assignments_color(entities, a[1])
		if not col.is_empty():
			return col
		if a.size() > 3:
			var base_id := _ref(a[3])
			for bid in entities.keys():
				var be: Dictionary = entities[bid]
				if str(be.get("type", "")) == "STYLED_ITEM" and int(bid) == base_id:
					col = _style_assignments_color(entities, be.get("args", [])[1])
					if not col.is_empty():
						return col
	for id in entities.keys():
		var e: Dictionary = entities[id]
		if str(e.get("type", "")) != "STYLED_ITEM":
			continue
		var a: Array = e.get("args", [])
		if a.size() < 3 or _ref(a[2]) != target_id:
			continue
		var col := _style_assignments_color(entities, a[1])
		if not col.is_empty():
			return col
	return ""


static func _style_assignments_color(entities: Dictionary, assignments) -> String:
	if not (assignments is Array):
		return ""
	for aref_v in assignments:
		var ae: Dictionary = entities.get(_ref(aref_v), {})
		if str(ae.get("type", "")) != "PRESENTATION_STYLE_ASSIGNMENT":
			continue
		var usage_refs = ae.get("args", [])[0] if ae.get("args", []).size() > 0 else []
		if not (usage_refs is Array):
			continue
		for uref_v in usage_refs:
			var usage: Dictionary = entities.get(_ref(uref_v), {})
			var ua: Array = usage.get("args", [])
			if str(usage.get("type", "")) != "SURFACE_STYLE_USAGE" or ua.size() < 2:
				continue
			var side: Dictionary = entities.get(_ref(ua[1]), {})
			var sa: Array = side.get("args", [])
			if str(side.get("type", "")) != "SURFACE_SIDE_STYLE" or sa.size() < 2 or not (sa[1] is Array):
				continue
			for eref_v in sa[1]:
				var color := _fill_style_element_color(entities, _ref(eref_v))
				if not color.is_empty():
					return color
	return ""


static func _fill_style_element_color(entities: Dictionary, style_id: int, depth: int = 0) -> String:
	if depth > 8:
		return ""
	var e: Dictionary = entities.get(style_id, {})
	var typ := str(e.get("type", ""))
	var a: Array = e.get("args", [])
	if typ == "SURFACE_STYLE_FILL_AREA" and a.size() > 0:
		return _fill_style_element_color(entities, _ref(a[0]), depth + 1)
	if typ == "FILL_AREA_STYLE" and a.size() > 1 and a[1] is Array:
		for cref_v in a[1]:
			var c := _fill_style_element_color(entities, _ref(cref_v), depth + 1)
			if not c.is_empty():
				return c
		return ""
	if typ == "FILL_AREA_STYLE_COLOUR" and a.size() > 1:
		return _colour_hex(entities, _ref(a[1]))
	if typ == "SURFACE_STYLE_USAGE" and a.size() > 1:
		return _fill_style_element_color(entities, _ref(a[1]), depth + 1)
	return ""


static func _colour_hex(entities: Dictionary, colour_id: int) -> String:
	var e: Dictionary = entities.get(colour_id, {})
	var typ := str(e.get("type", ""))
	var a: Array = e.get("args", [])
	if typ == "COLOUR_RGB" and a.size() >= 4:
		return _rgb_to_hex(float(a[1]), float(a[2]), float(a[3]))
	if typ == "DRAUGHTING_PRE_DEFINED_COLOUR" and a.size() >= 1:
		var preset := {
			"black": [0.0, 0.0, 0.0], "white": [1.0, 1.0, 1.0],
			"red": [1.0, 0.0, 0.0], "green": [0.0, 1.0, 0.0],
			"blue": [0.0, 0.0, 1.0], "yellow": [1.0, 1.0, 0.0],
			"magenta": [1.0, 0.0, 1.0], "cyan": [0.0, 1.0, 1.0],
		}
		var rgb = preset.get(str(a[0]).to_lower(), [])
		if rgb is Array and rgb.size() == 3:
			return _rgb_to_hex(float(rgb[0]), float(rgb[1]), float(rgb[2]))
	return ""


static func _rgb_to_hex(r: float, g: float, b: float) -> String:
	var rb := clampi(int(round(clampf(r, 0.0, 1.0) * 255.0)), 0, 255)
	var gb := clampi(int(round(clampf(g, 0.0, 1.0) * 255.0)), 0, 255)
	var bb := clampi(int(round(clampf(b, 0.0, 1.0) * 255.0)), 0, 255)
	return "%02X%02X%02X" % [rb, gb, bb]


static func geometry_stats(parsed: Dictionary) -> Dictionary:
	var verts := 0
	var tris := 0
	var edges: Dictionary = {}
	for part in parsed.get("parts", []):
		verts += part["vertices"].size()
		for face in part["faces"]:
			tris += maxi(1, int((face["indices"] as PackedInt32Array).size()) - 2)
			var idx: PackedInt32Array = face["indices"]
			for i in idx.size():
				var a := int(idx[i])
				var b := int(idx[(i + 1) % idx.size()])
				var key := "%d:%d" % [mini(a, b), maxi(a, b)]
				edges[key] = int(edges.get(key, 0)) + 1
	var boundary := 0
	for k in edges.keys():
		if int(edges[k]) == 1:
			boundary += 1
	return {"vertices": verts, "triangles": tris, "edges": edges.size(), "boundary_edges": boundary}


static func to_figure_xml(parsed: Dictionary, normalize_to: float = 0.5) -> String:
	var parts: Array = parsed.get("parts", [])
	if parts.is_empty():
		return ""
	var max_abs := 0.0
	for part in parts:
		for v in part["vertices"]:
			max_abs = maxf(max_abs, maxf(absf(v.x), maxf(absf(v.y), absf(v.z))))
	var scale := 1.0
	if normalize_to > 0.0 and max_abs > 1e-9:
		scale = normalize_to / max_abs
	var lines: Array = []
	lines.append("<?xml version = \"1.0\" encoding = \"UTF-8\"?>")
	lines.append("<xml Data_Version = \"2\" >")
	lines.append("")
	lines.append("    <Interface>")
	lines.append("        <Name>%s</Name>" % str(parsed.get("name", "STEP Geometry")).xml_escape())
	lines.append("    </Interface>")
	lines.append("")
	lines.append("    <Figure>")
	for part in parts:
		lines.append("")
		lines.append("        <Part>")
		lines.append("            <Vertices>")
		for v in part["vertices"]:
			lines.append("                <Add Vector=\"%s; %s; %s\"/>" % [
				_num(v.x * scale), _num(v.y * scale), _num(v.z * scale)])
		lines.append("            </Vertices>")
		lines.append("            <Faces>")
		for face in part["faces"]:
			var idx: PackedInt32Array = face["indices"]
			var vals: Array = []
			for i in idx:
				vals.append(str(int(i)))
			var color_attr := ""
			if face.get("color") != null and not str(face.get("color")).is_empty():
				color_attr = " Color=\"%s\"" % str(face["color"])
			lines.append("                <Face%s VertexIndexes=\"%s\"/>" % [color_attr, "; ".join(vals)])
		lines.append("            </Faces>")
		lines.append("        </Part>")
	lines.append("    </Figure>")
	lines.append("</xml>")
	return "\n".join(lines) + "\n"


static func _num(v: float) -> String:
	var s := String.num(float(v), 12)
	if s.contains("."):
		while s.ends_with("0"):
			s = s.substr(0, s.length() - 1)
		if s.ends_with("."):
			s = s.substr(0, s.length() - 1)
	return "0" if s == "-0" else s
