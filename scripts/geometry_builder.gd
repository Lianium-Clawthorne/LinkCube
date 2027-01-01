extends RefCounted

## Turns a plain geometry Figure (a polyhedron) into a standard puzzle XML
## using face, edge-midpoint and corner axes. Generated models use the same
## .xml / .Lcub / main.gd puzzle pipeline as every other puzzle.

const PuzzleXML = preload("res://scripts/puzzle_xml.gd")


static func load_features(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return {"error": "无法读取几何文件"}
	# Bare Figures often reference pCubes' conventional size variables
	# (Cube uses W, Cuboid uses WX/WY/WZ and DWX/DWY/DWZ).  Use the same
	# fallback bindings as the pCubes parser when no <Script> is present.
	var vars := {"W": 0.5, "WX": 0.5, "WY": 0.5, "WZ": 0.5,
		"DWX": 0.0, "DWY": 0.0, "DWZ": 0.0}
	var script_vars: Dictionary = PuzzleXML._eval_script(PuzzleXML._section(text, "Script"))
	for k in script_vars:
		vars[k] = script_vars[k]
	var fig: Dictionary = PuzzleXML._parse_figure(text, vars)
	var parts: Array = fig.get("parts", [])
	if parts.is_empty():
		return {"error": "几何文件中没有可用的 Part"}
	var vertices: Array = []
	var vertex_seen := {}
	var face_axes: Array = []
	var face_seen := {}
	var edge_axes: Array = []
	var edge_seen := {}
	var corner_axes: Array = []
	var corner_seen := {}
	for part in parts:
		var pv: PackedVector3Array = part.get("vertices", PackedVector3Array())
		for v in pv:
			var vkey := _vec_key(v)
			if not vertex_seen.has(vkey):
				vertex_seen[vkey] = true
				vertices.append(v)
		for f in part.get("faces", []):
			var idx: PackedInt32Array = f.get("indices", PackedInt32Array())
			if idx.size() < 3:
				continue
			var normal := Vector3.ZERO
			var center := Vector3.ZERO
			for i in idx.size():
				var a: Vector3 = pv[idx[i]]
				var b: Vector3 = pv[idx[(i + 1) % idx.size()]]
				center += a
				normal += a.cross(b)
			center /= float(idx.size())
			if normal.length_squared() < 1e-12:
				continue
			normal = normal.normalized()
			if normal.dot(center) < 0.0:
				normal = -normal
			var face_dir := _canonical_dir(normal)
			var fkey := _vec_key(face_dir)
			if not face_seen.has(fkey):
				face_seen[fkey] = true
				face_axes.append(face_dir)
			for i in idx.size():
				var i0 := int(idx[i])
				var i1 := int(idx[(i + 1) % idx.size()])
				var ka := _vec_key(pv[i0])
				var kb := _vec_key(pv[i1])
				if ka == kb:
					continue
				var ekey := ka + "|" + kb if ka < kb else kb + "|" + ka
				if not edge_seen.has(ekey):
					edge_seen[ekey] = true
					var mid := (pv[i0] + pv[i1]) * 0.5
					if mid.length_squared() > 1e-12:
						var edir := _canonical_dir(mid)
						if not edge_seen.has("axis:" + _vec_key(edir)):
							edge_seen["axis:" + _vec_key(edir)] = true
							edge_axes.append(edir)
		for v in pv:
			if v.length_squared() <= 1e-12:
				continue
			var ckey := _vec_key(_canonical_dir(v))
			if not corner_seen.has(ckey):
				corner_seen[ckey] = true
				corner_axes.append(_canonical_dir(v))
	var extent := 0.0
	for v in vertices:
		extent = maxf(extent, maxf(absf(v.x), maxf(absf(v.y), absf(v.z))))
	if extent <= 1e-9:
		return {"error": "几何体没有有效尺寸"}
	var features := {
		"face": _finish_axes(face_axes, vertices),
		"edge": _finish_axes(edge_axes, vertices),
		"corner": _finish_axes(corner_axes, vertices),
	}
	if features.face.is_empty() and features.edge.is_empty() and features.corner.is_empty():
		return {"error": "无法从几何体提取面、棱或角的方向"}
	features["parts"] = parts
	return {"parts": parts, "vertices": vertices, "features": features, "extent": extent}


static func _finish_axes(dirs: Array, vertices: Array) -> Array:
	var out: Array = []
	for d in dirs:
		var dir: Vector3 = d
		var support := 0.0
		for v in vertices:
			support = maxf(support, absf((v as Vector3).dot(dir)))
		if support <= 1e-9:
			continue
		var order := _rotation_order(dir, vertices)
		if order < 2:
			order = 2
		out.append({"dir": dir, "support": support, "order": order,
			"turn": TAU / float(order)})
	out.sort_custom(func(a, b): return _dir_less(a.dir, b.dir))
	for i in out.size():
		var jumble := _jumble_angle(out, i)
		out[i]["jumble"] = jumble
	return out


static func _jumble_angle(axes: Array, idx: int) -> float:
	if idx < 0 or idx >= axes.size() or axes.size() < 3:
		return 0.0
	var u: Vector3 = axes[idx]["dir"]
	var best_angle := 1e30
	var nearest: Array = []
	for j in axes.size():
		if j == idx:
			continue
		var v: Vector3 = axes[j]["dir"]
		var angle := acos(clampf(absf(u.dot(v)), -1.0, 1.0))
		if angle < best_angle - 1e-4:
			best_angle = angle
			nearest = [v]
		elif absf(angle - best_angle) <= 1e-4:
			nearest.append(v)
	if nearest.size() < 2:
		return 0.0
	# The jumble angle is the largest dihedral angle between the planes
	# (u, nearestA) and (u, nearestB).  For cube edge axes this is the
	# classic Arccos(1/3) = 70.5288 degrees.
	var best_dihedral := 0.0
	for a in nearest.size():
		for b in range(a + 1, nearest.size()):
			var n1 := u.cross(nearest[a] as Vector3)
			var n2 := u.cross(nearest[b] as Vector3)
			if n1.length_squared() < 1e-12 or n2.length_squared() < 1e-12:
				continue
			var c := absf(n1.normalized().dot(n2.normalized()))
			var dihedral := acos(clampf(c, -1.0, 1.0))
			best_dihedral = maxf(best_dihedral, dihedral)
	return best_dihedral


static func _dir_less(a: Vector3, b: Vector3) -> bool:
	if absf(a.x - b.x) > 1e-5:
		return a.x < b.x
	if absf(a.y - b.y) > 1e-5:
		return a.y < b.y
	return a.z < b.z


static func _rotation_order(axis: Vector3, vertices: Array) -> int:
	var tol := 1e-4
	var extent := 0.5
	for v in vertices:
		extent = maxf(extent, (v as Vector3).length())
	tol = maxf(tol, extent * 0.002)
	for k in [12, 10, 8, 6, 5, 4, 3, 2]:
		var rot := Basis(axis, TAU / float(k))
		var ok := true
		for v in vertices:
			var rv: Vector3 = rot * (v as Vector3)
			var found := false
			for w in vertices:
				if rv.distance_squared_to(w) <= tol * tol:
					found = true
					break
			if not found:
				ok = false
				break
		if ok:
			return k
	return 0


static func _canonical_dir(v: Vector3) -> Vector3:
	var n := v.normalized()
	if absf(n.x) > 1e-7:
		if n.x < 0.0:
			n = -n
	elif absf(n.y) > 1e-7:
		if n.y < 0.0:
			n = -n
	elif n.z < 0.0:
		n = -n
	return n


static func _vec_key(v: Vector3) -> String:
	return "%d|%d|%d" % [roundi(v.x * 10000.0), roundi(v.y * 10000.0), roundi(v.z * 10000.0)]


static func _num(v: float) -> String:
	var s := "%.8f" % v
	while s.ends_with("0"):
		s = s.substr(0, s.length() - 1)
	if s.ends_with("."):
		s = s.substr(0, s.length() - 1)
	if s == "-0" or s.is_empty():
		s = "0"
	return s


static func _selection_has(selected, angle: float) -> bool:
	if selected is Array:
		for value in selected:
			if absf(float(value) - angle) <= 1e-4:
				return true
		return false
	return bool(selected)


static func _fixed_layers_for_cuts(cut_values: Array, middle_turn: Array) -> Array:
	var ratio_vals: Array = []
	for depth_v in cut_values:
		var r := clampf(float(depth_v) / 100.0, 0.0, 1.0)
		if not _selection_has(ratio_vals, r):
			ratio_vals.append(r)
	ratio_vals.sort()
	var plane_ratios: Array = []
	for r in ratio_vals:
		plane_ratios.append(-float(r))
		plane_ratios.append(float(r))
	plane_ratios.sort()
	var uniq: Array = []
	for r in plane_ratios:
		if uniq.is_empty() or absf(float(r) - float(uniq[uniq.size() - 1])) > 1e-7:
			uniq.append(float(r))
	var fixed := {}
	for ci in cut_values.size():
		if ci < middle_turn.size() and bool(middle_turn[ci]):
			continue
		var ratio := clampf(float(cut_values[ci]) / 100.0, 0.0, 1.0)
		if ratio <= 1e-7:
			continue
		var lo_idx := -1
		var hi_idx := -1
		for pi in uniq.size():
			if absf(float(uniq[pi]) + ratio) <= 1e-7:
				lo_idx = pi
			if absf(float(uniq[pi]) - ratio) <= 1e-7:
				hi_idx = pi
		if lo_idx >= 0 and hi_idx > lo_idx:
			# Layers strictly between the cut pair -d and +d are the
			# "middle" layers of this cut group. For a single cut pair the
			# only such layer is layer 1, i.e. FixedLayers = "1".
			for li in range(lo_idx + 1, hi_idx + 1):
				fixed[li] = true
	var out: Array = fixed.keys()
	out.sort()
	return out


static func build_xml(features: Dictionary, active: Dictionary,
		cuts: Dictionary, title: String = "Geometry Builder",
		include_jumble: Dictionary = {}, include_turn: Dictionary = {},
		middle_turn: Dictionary = {}) -> String:
	var axes: Array = []
	for kind in ["face", "edge", "corner"]:
		if not bool(active.get(kind, false)):
			continue
		var raw_cuts = cuts.get(kind, [34.0])
		var cut_values: Array = raw_cuts if raw_cuts is Array else [raw_cuts]
		if cut_values.is_empty():
			continue
		var included = include_jumble.get(kind, [])
		var fixed_layers: Array = []
		if middle_turn.has(kind):
			fixed_layers = _fixed_layers_for_cuts(cut_values, middle_turn.get(kind, []))
		for feature in features.get(kind, []):
			var dir: Vector3 = feature["dir"]
			var support := float(feature["support"])
			var plane_vals: Array = []
			for depth_v in cut_values:
				var ratio := clampf(float(depth_v) / 100.0, 0.0, 1.0)
				var dist := maxf(ratio * support, 1e-6)
				plane_vals.append(-dist)
				plane_vals.append(dist)
			plane_vals.sort()
			var unique_planes: Array = []
			for pv in plane_vals:
				if unique_planes.is_empty() or absf(float(pv) - float(unique_planes[unique_planes.size() - 1])) > 1e-7:
					unique_planes.append(float(pv))
			var jumble_value := float(feature.get("jumble", 0.0))
			var use_jumble := false
			if included is Array:
				for selected_angle in included:
					if absf(float(selected_angle) - jumble_value) <= 1e-4:
						use_jumble = true
						break
			elif bool(included):
				use_jumble = jumble_value > 1e-6
			var turn_value := float(feature["turn"])
			var use_turn := true
			if include_turn.has(kind):
				use_turn = _selection_has(include_turn.get(kind), turn_value)
			axes.append({"dir": dir, "planes": unique_planes,
				"turn": turn_value, "has_turn": use_turn,
				"fixed": fixed_layers,
				"jumble": jumble_value if use_jumble else 0.0})
	var lines: Array = []
	lines.append("<?xml version = \"1.0\" encoding = \"UTF-8\"?>")
	lines.append("<xml Data_Version = \"2\" >")
	lines.append("")
	lines.append("    <Interface>")
	lines.append("        <Name>%s</Name>" % title.xml_escape())
	lines.append("        <Menu>Other cubes\\Geometry Builder\\%s</Menu>" % title.xml_escape())
	lines.append("    </Interface>")
	lines.append("")
	lines.append("    <Script>")
	lines.append("        W := 1;")
	lines.append("    </Script>")
	lines.append("")
	lines.append("    <Axes>")
	for axis in axes:
		var plane_str: Array = []
		for pv in axis["planes"]:
			plane_str.append(_num(float(pv)))
		var attr := "        <Axis NormVector = \"%s; %s; %s\" PlaneDistances = \"%s\"" % [
			_num(axis.dir.x), _num(axis.dir.y), _num(axis.dir.z), "; ".join(plane_str)]
		if bool(axis.get("has_turn", true)):
			attr += " TurningAngles = \"%s\"" % _num(float(axis.turn))
		else:
			# pCubes requires TurningAngles on every axis.  When the user
			# unchecks the generated angle, fall back to pCubes' default
			# right-angle turning instead of omitting the attribute and
			# crashing pCubes' parser.
			attr += " TurningAngles = \"Pi\""
		if float(axis["jumble"]) > 1e-6:
			attr += " JumbleAngle = \"%s\"" % _num(float(axis["jumble"]))
		var fixed_layers: Array = axis.get("fixed", [])
		if not fixed_layers.is_empty():
			var fixed_text: Array = []
			for layer_idx in fixed_layers:
				fixed_text.append(str(int(layer_idx)))
			attr += " FixedLayers = \"%s\"" % "; ".join(fixed_text)
		lines.append(attr + " />")
	lines.append("    </Axes>")
	lines.append("")
	lines.append("    <Figure>")
	lines.append(_parts_xml(features.get("parts", [])))
	lines.append("        <SplitByAxes/>")
	lines.append("        <RemoveGrayParts/>")
	lines.append("    </Figure>")
	lines.append("")
	lines.append("</xml>")
	return "\n".join(lines) + "\n"


static func _parts_xml(parts: Array) -> String:
	var out: Array = []
	for part in parts:
		var verts: PackedVector3Array = part.get("vertices", PackedVector3Array())
		if verts.size() < 3:
			continue
		var center := Vector3.ZERO
		for v in verts:
			center += v
		center /= float(verts.size())
		out.append("        <Part>")
		out.append("            <Vertices>")
		for v in verts:
			out.append("                <Add Vector=\"%s; %s; %s\"/>" % [_num(v.x), _num(v.y), _num(v.z)])
		out.append("            </Vertices>")
		out.append("            <Faces>")
		for f in part.get("faces", []):
			var idx: PackedInt32Array = f.get("indices", PackedInt32Array())
			if idx.size() < 3:
				continue
			var a: Vector3 = verts[idx[0]]
			var b: Vector3 = verts[idx[1]]
			var c: Vector3 = verts[idx[2]]
			var n := (b - a).cross(c - a)
			if n.dot((a + b + c) / 3.0 - center) < 0.0:
				var rev := PackedInt32Array()
				for k in range(idx.size() - 1, -1, -1):
					rev.append(idx[k])
				idx = rev
			var idx_s: Array = []
			for i in idx:
				idx_s.append(str(int(i)))
			var col = f.get("color", null)
			if col is Color:
				out.append("                <Face Color=\"%s\" VertexIndexes=\"%s\"/>" % [
					(col as Color).to_html(false).to_upper(), "; ".join(idx_s)])
			else:
				out.append("                <Face VertexIndexes=\"%s\"/>" % "; ".join(idx_s))
		out.append("            </Faces>")
		out.append("        </Part>")
	return "\n".join(out)
