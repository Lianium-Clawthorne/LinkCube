extends RefCounted

## 用 Godot CSG 做真正的三角面布尔切割。
## 纯应用内实现，不依赖 Python / .exe / 原生插件。

const PuzzleEngine = preload("res://scripts/puzzle_engine.gd")
const OUTER_COLORS := {
	Vector3(-1, 0, 0): Color("C80000"),
	Vector3(1, 0, 0): Color("FF800A"),
	Vector3(0, -1, 0): Color("0000C8"),
	Vector3(0, 1, 0): Color("009600"),
	Vector3(0, 0, -1): Color("FFFF00"),
	Vector3(0, 0, 1): Color("FFFFFF"),
}


static func generate(source: Dictionary, host: Node3D) -> Dictionary:
	var grips: Array = source.get("grips", [])
	if grips.is_empty():
		return {}
	var gen: Dictionary = source.get("generate", {})
	var raw_res := int(gen.get("resolution", 48))
	var sample_res := clampi(raw_res, 16, 48)
	var segments := clampi(raw_res, 16, 96)
	if OS.has_feature("mobile"):
		# 48 段仍能在手机上保持可接受的生成时间，同时让 jumble 对齐。
		sample_res = mini(sample_res, 48)
		segments = mini(segments, 48)

	var figure: Dictionary = source.get("figure", {})
	var parts: Array = figure.get("parts", []) if figure is Dictionary else []
	var min_v := Vector3(INF, INF, INF)
	var max_v := Vector3(-INF, -INF, -INF)
	if not parts.is_empty():
		for part in parts:
			for v in part["vertices"]:
				min_v = Vector3(minf(min_v.x, v.x), minf(min_v.y, v.y), minf(min_v.z, v.z))
				max_v = Vector3(maxf(max_v.x, v.x), maxf(max_v.y, v.y), maxf(max_v.z, v.z))
	else:
		var half := float(gen.get("size", 1.0)) * 0.5
		min_v = Vector3(-half, -half, -half)
		max_v = Vector3(half, half, half)
	var span := max_v - min_v
	var extent := maxf(span.x, maxf(span.y, span.z))
	if extent <= 1e-9:
		return {}
	var gap := float(gen.get("gap", 0.0))
	var H := extent * 6.0
	var outer_colors := _outer_color_map(parts, min_v, max_v)
	var figure_ops: Array = figure.get("ops", []) if figure is Dictionary else []
	if _has_ops(figure_ops):
		return await _generate_with_ops(source, host, parts, grips, figure_ops,
				min_v, max_v, extent, gap, H, segments, outer_colors)

	# 采样符号单元。
	var keys := {}
	var step := Vector3(span.x, span.y, span.z) / float(sample_res)
	for z in sample_res:
		for y in sample_res:
			for x in sample_res:
				var p := min_v + Vector3((x + 0.5) * step.x, (y + 0.5) * step.y, (z + 0.5) * step.z)
				var key := 0
				for gi in grips.size():
					var s: Dictionary = grips[gi].get("surface", {})
					var side := float(grips[gi].get("side", 1.0))
					if PuzzleEngine.surface_value(s, p) * side >= 0.0:
						key |= 1 << gi
				keys[key] = true

	var out_pieces: Array = []
	for key in keys.keys():
		var comb := CSGCombiner3D.new()
		_add_base(comb, parts, min_v, max_v)
		for gi in grips.size():
			var s: Dictionary = grips[gi].get("surface", {})
			var side := float(grips[gi].get("side", 1.0))
			var positive: bool = (key & (1 << gi)) != 0
			_add_cutter(comb, s, side, positive, H, segments)
		host.add_child(comb)
		await host.get_tree().process_frame
		var mesh: ArrayMesh = comb.bake_static_mesh()
		comb.queue_free()
		await host.get_tree().process_frame
		if mesh == null:
			continue
		var piece := _mesh_to_piece(mesh, key, grips.size(), min_v, max_v, gap, extent, outer_colors)
		if not piece.is_empty():
			out_pieces.append(piece)

	out_pieces = _remove_degenerate_pieces(out_pieces, extent)
	if bool(source.get("remove_gray", false)):
		out_pieces = _remove_gray_pieces(out_pieces)
	if out_pieces.is_empty():
		return {}
	var out: Dictionary = source.duplicate(true)
	out["pieces"] = out_pieces
	out["explicit"] = true
	out["source_only"] = false
	out["needs_generate"] = false
	out["split_by_axes"] = false
	out["triangle_generated"] = true
	out["csg_generated"] = true
	out["triangle_resolution"] = raw_res
	return out


static func _has_ops(ops: Array) -> bool:
	for op in ops:
		var k := str(op.get("kind", ""))
		if k == "split_plane" or k == "turn" or k == "undo" \
				or k == "subtract_sphere":
			return true
	return false


static func _find_curved_grip(grips: Array, axis_idx: int, layer: int) -> int:
	for gi in grips.size():
		var g: Dictionary = grips[gi]
		if g.get("surface", {}).is_empty():
			continue
		if int(g.get("axis_index", -1)) == axis_idx and int(g.get("layer", -1)) == layer:
			return gi
	return -1


static func _find_curved_grip_for_plane(grips: Array, axis_idx: int, from_plane: int) -> int:
	# pCubes 的 From 是 1 基层号，取该层上边界的切面。
	# 对纯平面轴，该边界是 PlaneDistances[From - 1]；
	# 对曲面轴，应优先使用边界上方那一层(层号 From)的曲面 grip。
	var gi := _find_curved_grip(grips, axis_idx, from_plane)
	if gi >= 0:
		return gi
	return _find_curved_grip(grips, axis_idx, from_plane - 1)


static func _mesh_from_triangles(piece: Dictionary) -> ArrayMesh:
	return _part_mesh(piece)


static func _tri_piece_from_mesh(mesh: ArrayMesh) -> Dictionary:
	if mesh == null:
		return {}
	var tris := mesh.get_faces()
	if tris.is_empty():
		return {}
	var verts := PackedVector3Array()
	var faces: Array = []
	for i in range(0, tris.size(), 3):
		if i + 2 >= tris.size():
			break
		var base := verts.size()
		verts.append(tris[i])
		verts.append(tris[i + 1])
		verts.append(tris[i + 2])
		faces.append({"indices": PackedInt32Array([base, base + 1, base + 2]), "color": null})
	if verts.size() < 3:
		return {}
	return {"vertices": verts, "faces": faces}


static func _colored_face_entries(piece: Dictionary) -> Array:
	var entries: Array = []
	var verts: PackedVector3Array = piece.get("vertices", PackedVector3Array())
	for f in piece.get("faces", []):
		var col = f.get("color", null)
		if not (col is Color):
			continue
		var idx: PackedInt32Array = f.get("indices", PackedInt32Array())
		if idx.size() < 3:
			continue
		var pts := PackedVector3Array()
		for vi in idx:
			pts.append(verts[int(vi)])
		var nn := (pts[1] - pts[0]).cross(pts[2] - pts[0])
		if nn.length_squared() < 1e-18:
			continue
		var nrm := nn.normalized()
		entries.append({"pts": pts, "n": nrm, "d": nrm.dot(pts[0]), "color": col})
	return entries


static func _color_for_point(p: Vector3, entries: Array, eps: float):
	for e in entries:
		var nrm: Vector3 = e["n"]
		if absf(nrm.dot(p) - float(e["d"])) > eps:
			continue
		var pts: PackedVector3Array = e["pts"]
		var u := Vector3.ZERO
		for i in range(1, pts.size()):
			u = pts[i] - pts[0]
			if u.length_squared() > 1e-18:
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
			if side > 1e-9:
				pos_side += 1
			elif side < -1e-9:
				neg_side += 1
			if pos_side > 0 and neg_side > 0:
				break
		if pos_side > 0 and neg_side > 0:
			continue
		return e["color"]
	return null


static func _inherit_piece_colors(child: Dictionary, parent: Dictionary) -> void:
	if child.is_empty():
		return
	var entries := _colored_face_entries(parent)
	if entries.is_empty():
		return
	var pts_p: PackedVector3Array = parent.get("vertices", PackedVector3Array())
	var extent := 0.0
	for v in pts_p:
		extent = maxf(extent, maxf(absf(v.x), maxf(absf(v.y), absf(v.z))))
	var eps := maxf(extent * 0.002, 1e-4)
	var cverts: PackedVector3Array = child["vertices"]
	for f in child["faces"]:
		var idx: PackedInt32Array = f["indices"]
		if idx.size() < 3:
			continue
		var center := (cverts[idx[0]] + cverts[idx[1]] + cverts[idx[2]]) / 3.0
		var col = _color_for_point(center, entries, eps)
		if col != null:
			f["color"] = col


static func _split_piece_by_surface(piece: Dictionary, surface: Dictionary, side: float,
		positive: bool, host: Node3D, H: float, segments: int) -> Dictionary:
	var side_class := _piece_surface_side(piece, surface, side, H)
	if side_class > 0:
		return piece if positive else {}
	if side_class < 0:
		return {} if positive else piece
	var comb := CSGCombiner3D.new()
	if piece.get("box", false):
		var bmin := Vector3(INF, INF, INF)
		var bmax := Vector3(-INF, -INF, -INF)
		for v in piece["vertices"]:
			bmin = Vector3(minf(bmin.x, v.x), minf(bmin.y, v.y), minf(bmin.z, v.z))
			bmax = Vector3(maxf(bmax.x, v.x), maxf(bmax.y, v.y), maxf(bmax.z, v.z))
		var box := CSGBox3D.new()
		box.size = bmax - bmin
		box.position = (bmin + bmax) * 0.5
		comb.add_child(box)
	else:
		var cm := CSGMesh3D.new()
		cm.mesh = _mesh_from_triangles(piece)
		comb.add_child(cm)
	_add_cutter(comb, surface, side, positive, H, segments)
	host.add_child(comb)
	await host.get_tree().process_frame
	var mesh: ArrayMesh = comb.bake_static_mesh()
	comb.queue_free()
	await host.get_tree().process_frame
	var child := _tri_piece_from_mesh(mesh)
	_inherit_piece_colors(child, piece)
	return child


static func _piece_surface_side(piece: Dictionary, surface: Dictionary, side: float, H: float) -> int:
	var typ := str(surface.get("type", "plane"))
	if typ != "plane" and typ != "curved_cone" and typ != "sphere":
		return 0
	var eps := maxf(H * 1e-4, 1e-5)
	var vmin := INF
	var vmax := -INF
	for v in piece["vertices"]:
		var sv := PuzzleEngine.surface_value(surface, v) * side
		vmin = minf(vmin, sv)
		vmax = maxf(vmax, sv)
	if vmin >= -eps:
		return 1
	if vmax <= eps:
		return -1
	return 0


static func _rotate_curved_piece(piece: Dictionary, axis: Vector3, pivot: Vector3,
		angle: float) -> void:
	var b := Basis(axis.normalized(), angle)
	var verts: PackedVector3Array = piece["vertices"]
	for i in verts.size():
		verts[i] = b * (verts[i] - pivot) + pivot
	piece["vertices"] = verts


static func _piece_member_sign(piece: Dictionary, surface: Dictionary, side: float) -> float:
	var verts: PackedVector3Array = piece["vertices"]
	if verts.is_empty():
		return -1.0
	var acc := 0.0
	for i in range(0, verts.size(), maxi(1, verts.size() / 64)):
		acc += PuzzleEngine.surface_value(surface, verts[i]) * side
	var n := 0
	for i in range(0, verts.size(), maxi(1, verts.size() / 64)):
		n += 1
	return acc / float(maxi(1, n))


static func _generate_with_ops(source: Dictionary, host: Node3D, parts: Array,
		grips: Array, ops: Array, min_v: Vector3, max_v: Vector3, extent: float,
		gap: float, H: float, segments: int, outer_colors: Dictionary) -> Dictionary:
	var pieces: Array = []
	var base_is_box := parts.size() == 1 and (parts[0]["vertices"] as PackedVector3Array).size() == 8
	for part in parts:
		pieces.append({
			"vertices": (part["vertices"] as PackedVector3Array).duplicate(),
			"faces": (part["faces"] as Array).duplicate(true),
			"hist": [],
			"box": base_is_box,
		})
	var history: Array = []
	var axis_dirs: Array = source.get("axis_dirs", [])
	for op_index in ops.size():
		var op: Dictionary = ops[op_index]
		if OS.has_environment("DSH_CSG_DEBUG"):
			print("CSG_OP ", op_index, " pieces=", pieces.size(), " ", str(op))
		pieces = _remove_degenerate_pieces(pieces, extent)
		var kind := str(op.get("kind", ""))
		if kind == "split":
			# SplitByAxes on a curved puzzle: split by every grip surface.
			var seen_surfaces := {}
			for gi in grips.size():
				var g: Dictionary = grips[gi]
				var surf: Dictionary = g.get("surface", {})
				if surf.is_empty():
					continue
				var side := float(g.get("side", 1.0))
				var surf_key := "%s|%s|%s|%s|%s" % [
					str(surf.get("type", "")),
					str(surf.get("axis", surf.get("center", Vector3.ZERO))),
					str(surf.get("apex_point", Vector3.ZERO)),
					str(surf.get("slope", surf.get("radius", 0.0))),
					str(side),
				]
				if seen_surfaces.has(surf_key):
					continue
				seen_surfaces[surf_key] = true
				var next: Array = []
				for p in pieces:
					var pos := await _split_piece_by_surface(p, surf, side, true, host, H, segments)
					if not pos.is_empty():
						pos["hist"] = (p.get("hist", []) as Array).duplicate()
						next.append(pos)
					var neg := await _split_piece_by_surface(p, surf, side, false, host, H, segments)
					if not neg.is_empty():
						neg["hist"] = (p.get("hist", []) as Array).duplicate()
						next.append(neg)
				pieces = next
			continue
		if kind == "split_plane":
			var ai := int(op.get("axis", -1))
			var from := int(op.get("from", 1))
			var gi_s := _find_curved_grip_for_plane(grips, ai, from)
			if gi_s < 0:
				continue
			var gs: Dictionary = grips[gi_s]
			var surf_s: Dictionary = gs.get("surface", {})
			var side_s := float(gs.get("side", 1.0))
			var next_s: Array = []
			for p in pieces:
				var pos_s := await _split_piece_by_surface(p, surf_s, side_s, true, host, H, segments)
				if not pos_s.is_empty():
					pos_s["hist"] = (p.get("hist", []) as Array).duplicate()
					next_s.append(pos_s)
				var neg_s := await _split_piece_by_surface(p, surf_s, side_s, false, host, H, segments)
				if not neg_s.is_empty():
					neg_s["hist"] = (p.get("hist", []) as Array).duplicate()
					next_s.append(neg_s)
			pieces = next_s
			continue
		if kind == "turn":
			var ai_t := int(op.get("axis", -1))
			var layer_values: Array = op.get("layers", [op.get("layer", -1)])
			if layer_values.is_empty():
				continue
			var angle_t := float(op.get("angle", 0.0))
			for lv in layer_values:
				var li_t := int(lv)
				var gi_t := _find_curved_grip(grips, ai_t, li_t)
				if gi_t < 0:
					continue
				var gt: Dictionary = grips[gi_t]
				var surf_t: Dictionary = gt.get("surface", {})
				var side_t := float(gt.get("side", 1.0))
				var axis_t: Vector3 = axis_dirs[ai_t] if ai_t < axis_dirs.size() else gt["axis"]
				var pivot_t: Vector3 = gt.get("base_vector", Vector3.ZERO)
				var rec := {"axis": axis_t, "pivot": pivot_t, "angle": angle_t}
				var rid := history.size()
				history.append(rec)
				for p in pieces:
					if _piece_member_sign(p, surf_t, side_t) >= 0.0:
						_rotate_curved_piece(p, axis_t, pivot_t, angle_t)
						var h_arr: Array = p.get("hist", [])
						h_arr.append(rid)
						p["hist"] = h_arr
			continue
		if kind == "undo":
			var repeat := int(op.get("repeat", 1))
			var start := maxi(0, history.size() - repeat)
			for p in pieces:
				var h_arr: Array = p.get("hist", [])
				var undo_list: Array = []
				for h in h_arr:
					if int(h) >= start:
						undo_list.append(int(h))
				undo_list.sort()
				undo_list.reverse()
				for h in undo_list:
					var rec_u: Dictionary = history[h]
					_rotate_curved_piece(p, rec_u["axis"], rec_u["pivot"], -float(rec_u["angle"]))
					h_arr.erase(h)
				p["hist"] = h_arr
			history.resize(start)
			continue
		if kind == "subtract_sphere":
			var radius := float(op.get("radius", 0.0))
			if radius <= 0.0:
				continue
			var sphere_surface := {
				"type": "sphere",
				"center": Vector3.ZERO,
				"radius": radius,
			}
			var cut_list: Array = []
			for p in pieces:
				var outside := await _split_piece_by_surface(p, sphere_surface, 1.0, true,
						host, H, segments)
				if not outside.is_empty():
					outside["hist"] = (p.get("hist", []) as Array).duplicate()
					cut_list.append(outside)
			pieces = cut_list
			continue

	var out_pieces: Array = []
	for p in pieces:
		if (p["vertices"] as PackedVector3Array).is_empty():
			continue
		var key := 0
		var final_signs := PackedInt32Array()
		for gi in grips.size():
			var g2: Dictionary = grips[gi]
			var surf2: Dictionary = g2.get("surface", {})
			if surf2.is_empty():
				final_signs.append(0)
				continue
			var side2 := float(g2.get("side", 1.0))
			var smin := INF
			var smax := -INF
			for v in p["vertices"]:
				var sv := PuzzleEngine.surface_value(surf2, v) * side2
				smin = minf(smin, sv)
				smax = maxf(smax, sv)
			var sg := 0
			if smin >= -PuzzleEngine.CURVED_ALIGN_EPS:
				sg = 1
			elif smax <= PuzzleEngine.CURVED_ALIGN_EPS:
				sg = -1
			final_signs.append(sg)
			if sg > 0:
				key |= 1 << gi
		var mesh := _mesh_from_triangles(p)
		var final_piece := _mesh_to_piece(mesh, key, grips.size(), min_v, max_v,
				gap, extent, outer_colors, p)
		if not final_piece.is_empty():
			# 保存按顶点真实计算的侧别(包含 0 = 跨越曲面)。
			# 只用质心符号会把这些跨越曲面的块误判成可转层，转层时就会穿模。
			final_piece["sides"] = final_signs
			out_pieces.append(final_piece)
	out_pieces = _remove_degenerate_pieces(out_pieces, extent)
	if bool(source.get("remove_gray", false)):
		out_pieces = _remove_gray_pieces(out_pieces)
	if out_pieces.is_empty():
		return {}
	var out: Dictionary = source.duplicate(true)
	out["pieces"] = out_pieces
	out["explicit"] = true
	out["source_only"] = false
	out["needs_generate"] = false
	out["split_by_axes"] = false
	out["triangle_generated"] = true
	out["csg_generated"] = true
	return out


static func _piece_abs_volume(piece: Dictionary) -> float:
	var verts: PackedVector3Array = piece["vertices"]
	var volume := 0.0
	for face in piece["faces"]:
		var idx: PackedInt32Array = face["indices"]
		if idx.size() < 3:
			continue
		var a: Vector3 = verts[idx[0]]
		for j in range(1, idx.size() - 1):
			volume += a.dot(verts[idx[j]].cross(verts[idx[j + 1]])) / 6.0
	return absf(volume)


static func _remove_degenerate_pieces(pieces: Array, extent: float) -> Array:
	# CSG 对已经贴着切面的块重切时，数值误差会产生近乎零体积的薄壳碎片。
	# 它们不是可转动的块，渲染出来就是突出来的黑色/彩色破面。
	var min_volume := maxf(1e-9, extent * extent * extent * 1e-4)
	var kept: Array = []
	for piece in pieces:
		if _piece_abs_volume(piece) >= min_volume:
			kept.append(piece)
	return kept


static func _remove_gray_pieces(pieces: Array) -> Array:
	var kept: Array = []
	for p in pieces:
		var colored := false
		for f in p.get("faces", []):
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


static func _add_base(comb: CSGCombiner3D, parts: Array, min_v: Vector3, max_v: Vector3) -> void:
	if parts.is_empty():
		var box := CSGBox3D.new()
		box.size = max_v - min_v
		box.position = (min_v + max_v) * 0.5
		comb.add_child(box)
		return
	# 立方体 Figure 用 CSGBox3D，避免三角面绕序问题导致 CSG 空洞。
	var is_box := parts.size() == 1 and (parts[0]["vertices"] as PackedVector3Array).size() == 8
	if is_box:
		var box2 := CSGBox3D.new()
		box2.size = max_v - min_v
		box2.position = (min_v + max_v) * 0.5
		comb.add_child(box2)
		return
	for part in parts:
		var mesh := _part_mesh(part)
		if mesh == null:
			continue
		var cm := CSGMesh3D.new()
		cm.mesh = mesh
		comb.add_child(cm)


static func _part_mesh(part: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts: PackedVector3Array = part["vertices"]
	for f in part["faces"]:
		var idx: PackedInt32Array = f["indices"]
		for i in range(1, idx.size() - 1):
			st.add_vertex(verts[idx[0]])
			st.add_vertex(verts[idx[i]])
			st.add_vertex(verts[idx[i + 1]])
	return st.commit()


static func _add_cutter(comb: CSGCombiner3D, s: Dictionary, side: float,
		positive: bool, H: float, segments: int) -> void:
	var typ := str(s.get("type", "plane"))
	var op := CSGShape3D.OPERATION_INTERSECTION if positive else CSGShape3D.OPERATION_SUBTRACTION
	if typ == "plane":
		var n: Vector3 = s.get("axis", Vector3.UP)
		var d := float(s.get("distance", 0.0))
		var ne := n * side
		var de := d * side
		var box := CSGBox3D.new()
		box.size = Vector3(H, H, H)
		box.basis = Basis(Quaternion(Vector3.UP, ne.normalized()))
		box.position = ne * (de + H * 0.5)
		box.operation = op
		comb.add_child(box)
	elif typ == "curved_cone":
		var n2: Vector3 = s.get("axis", Vector3.UP)
		var a := float(s.get("apex", 0.0))
		var slope := float(s.get("slope", 1.0))
		var cone := CSGCylinder3D.new()
		cone.cone = true
		cone.height = H
		cone.radius = slope * H
		cone.sides = segments
		if s.has("apex_point"):
			cone.position = (s["apex_point"] as Vector3) + n2 * (H * 0.5)
		else:
			cone.position = n2 * (a + H * 0.5)
		# CSGCylinder3D 的圆锥顶点在本地 +Y；这里要让顶点落在 apex，
		# 开口朝 +n，所以把本地 +Y 映射到 -n。
		cone.basis = Basis(Quaternion(Vector3.UP, -n2))
		if side < 0.0:
			# Side=-1 时层位于圆锥外侧，CSG 需要反过来做减法/交集。
			cone.operation = CSGShape3D.OPERATION_INTERSECTION if not positive \
					else CSGShape3D.OPERATION_SUBTRACTION
		else:
			cone.operation = op
		comb.add_child(cone)
	elif typ == "sphere":
		var sp := CSGSphere3D.new()
		sp.radius = float(s.get("radius", 0.5))
		sp.position = s.get("center", Vector3.ZERO)
		sp.radial_segments = segments
		sp.rings = maxi(8, segments / 2)
		# sphere 的 surface_value 是“球外为正”，与平面/圆锥方向相反。
		var sphere_inside := positive if side < 0.0 else not positive
		sp.operation = CSGShape3D.OPERATION_INTERSECTION if sphere_inside \
				else CSGShape3D.OPERATION_SUBTRACTION
		comb.add_child(sp)


static func _mesh_to_piece(mesh: ArrayMesh, key: int, grip_count: int,
		min_v: Vector3, max_v: Vector3, gap: float, extent: float,
		outer_colors: Dictionary = OUTER_COLORS, color_source: Dictionary = {}) -> Dictionary:
	var verts := PackedVector3Array()
	var faces: Array = []
	var cut_edges := PackedVector3Array()
	var eps := maxf(extent * 0.004, 1e-4)
	var color_entries: Array = []
	if not color_source.is_empty():
		color_entries = _colored_face_entries(color_source)
	for si in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx = arr[Mesh.ARRAY_INDEX]
		var off := verts.size()
		verts.append_array(v)
		if idx == null or (idx as PackedInt32Array).is_empty():
			for i in range(0, v.size(), 3):
				if i + 2 >= v.size():
					break
				_add_tri_idx(verts, faces, cut_edges, off + i, off + i + 1, off + i + 2,
						min_v, max_v, eps, outer_colors, color_entries)
		else:
			var ids: PackedInt32Array = idx
			for i in range(0, ids.size(), 3):
				if i + 2 >= ids.size():
					break
				_add_tri_idx(verts, faces, cut_edges,
						off + ids[i], off + ids[i + 1], off + ids[i + 2],
						min_v, max_v, eps, outer_colors, color_entries)
	if faces.is_empty():
		return {}
	if not color_entries.is_empty():
		cut_edges = _color_boundary_cut_edges(verts, faces)
	if gap > 0.0 and verts.size() > 0:
		var c := Vector3.ZERO
		for p in verts:
			c += p
		c /= float(verts.size())
		var f := 1.0 - clampf(gap / extent, 0.0, 0.05)
		for i in verts.size():
			verts[i] = c + (verts[i] - c) * f
		for i in cut_edges.size():
			cut_edges[i] = c + (cut_edges[i] - c) * f
	var sides := PackedInt32Array()
	for gi in grip_count:
		sides.append(1 if (key & (1 << gi)) != 0 else -1)
	return {
		"vertices": verts, "faces": faces, "sides": sides,
		"triangle_piece": true, "csg_piece": true, "cut_edges": cut_edges,
	}


static func _color_boundary_cut_edges(verts: PackedVector3Array, faces: Array) -> PackedVector3Array:
	var edge_map: Dictionary = {}
	for f in faces:
		var idx: PackedInt32Array = f["indices"]
		if idx.size() < 3:
			continue
		var colored: bool = f["color"] != null
		for k in 3:
			var a := verts[idx[k]]
			var b := verts[idx[(k + 1) % 3]]
			var key := _edge_quant_key(a, b)
			if not edge_map.has(key):
				edge_map[key] = {"a": a, "b": b, "colored": 0, "uncolored": 0}
			var ent: Dictionary = edge_map[key]
			if colored:
				ent["colored"] = int(ent["colored"]) + 1
			else:
				ent["uncolored"] = int(ent["uncolored"]) + 1
	var out := PackedVector3Array()
	for key in edge_map.keys():
		var ent: Dictionary = edge_map[key]
		if int(ent["colored"]) > 0 and int(ent["uncolored"]) > 0:
			out.append(ent["a"])
			out.append(ent["b"])
	return out


static func _edge_quant_key(a: Vector3, b: Vector3) -> String:
	var sa := "%d,%d,%d" % [roundi(a.x * 10000.0), roundi(a.y * 10000.0), roundi(a.z * 10000.0)]
	var sb := "%d,%d,%d" % [roundi(b.x * 10000.0), roundi(b.y * 10000.0), roundi(b.z * 10000.0)]
	return sa + "|" + sb if sa <= sb else sb + "|" + sa


static func _outer_color_map(parts: Array, min_v: Vector3, max_v: Vector3) -> Dictionary:
	var out: Dictionary = OUTER_COLORS.duplicate()
	var span := max_v - min_v
	var eps := maxf(maxf(span.x, maxf(span.y, span.z)) * 0.004, 1e-4)
	for part in parts:
		var verts: PackedVector3Array = part.get("vertices", PackedVector3Array())
		for f in part.get("faces", []):
			var fc = f.get("color", null)
			if not (fc is Color):
				continue
			var idx: PackedInt32Array = f.get("indices", PackedInt32Array())
			if idx.is_empty():
				continue
			# 找到这个原始面位于包围盒的哪一面；用顶点而不是绕序判断，
			# 避免源 XML 的面绕序不同导致红蓝/左右面颜色互换。
			var all_min_x := true
			var all_max_x := true
			var all_min_y := true
			var all_max_y := true
			var all_min_z := true
			var all_max_z := true
			for vi in idx:
				var v: Vector3 = verts[vi]
				all_min_x = all_min_x and absf(v.x - min_v.x) < eps
				all_max_x = all_max_x and absf(v.x - max_v.x) < eps
				all_min_y = all_min_y and absf(v.y - min_v.y) < eps
				all_max_y = all_max_y and absf(v.y - max_v.y) < eps
				all_min_z = all_min_z and absf(v.z - min_v.z) < eps
				all_max_z = all_max_z and absf(v.z - max_v.z) < eps
			if all_min_x:
				out[Vector3(-1, 0, 0)] = fc
			elif all_max_x:
				out[Vector3(1, 0, 0)] = fc
			elif all_min_y:
				out[Vector3(0, -1, 0)] = fc
			elif all_max_y:
				out[Vector3(0, 1, 0)] = fc
			elif all_min_z:
				out[Vector3(0, 0, -1)] = fc
			elif all_max_z:
				out[Vector3(0, 0, 1)] = fc
	return out


static func _add_tri_idx(verts: PackedVector3Array, faces: Array, cut_edges: PackedVector3Array,
		ia: int, ib: int, ic: int,
		min_v: Vector3, max_v: Vector3, eps: float,
		outer_colors: Dictionary = OUTER_COLORS,
		color_entries: Array = []) -> void:
	var a := verts[ia]
	var b := verts[ib]
	var c := verts[ic]
	var n := (b - a).cross(c - a)
	if n.length() < 1e-12:
		return
	n = n.normalized()
	var center := (a + b + c) / 3.0
	var col = null
	var flat_face := false
	if not color_entries.is_empty():
		# 曲面切割 + 转动后，外表面颜色来自父块面颜色的继承，不能再用原始包围盒判断。
		col = _color_for_point(center, color_entries, minf(eps, 0.001))
		if col != null:
			flat_face = true
		else:
			var outer_col = _outer_face_color(a, b, c, min_v, max_v, eps, outer_colors)
			if outer_col != null:
				col = outer_col
				flat_face = true
	else:
		# 无颜色继承的旧采样路径：用“离哪个包围盒平面最近”决定外表面颜色。
		var dmin := absf(center.x - min_v.x)
		var d: float = absf(center.x - max_v.x)
		var side := Vector3(-1, 0, 0)
		if d < dmin:
			dmin = d
			side = Vector3(1, 0, 0)
		d = absf(center.y - min_v.y)
		if d < dmin:
			dmin = d
			side = Vector3(0, -1, 0)
		d = absf(center.y - max_v.y)
		if d < dmin:
			dmin = d
			side = Vector3(0, 1, 0)
		d = absf(center.z - min_v.z)
		if d < dmin:
			dmin = d
			side = Vector3(0, 0, -1)
		d = absf(center.z - max_v.z)
		if d < dmin:
			dmin = d
			side = Vector3(0, 0, 1)
		flat_face = _on_same_box_face(a, b, c, min_v, max_v, eps)
		if flat_face:
			col = outer_colors.get(side, OUTER_COLORS[side])
	if not flat_face:
		for e in [[a, b], [b, c], [c, a]]:
			if _on_box_bound(e[0], min_v, max_v, eps) \
					and _on_box_bound(e[1], min_v, max_v, eps):
				cut_edges.append(e[0])
				cut_edges.append(e[1])
	faces.append({"indices": PackedInt32Array([ia, ib, ic]), "color": col})


static func _outer_face_color(a: Vector3, b: Vector3, c: Vector3,
		min_v: Vector3, max_v: Vector3, eps: float, outer_colors: Dictionary) -> Variant:
	var faces := [
		[Vector3(-1, 0, 0), min_v.x, a.x, b.x, c.x],
		[Vector3(1, 0, 0), max_v.x, a.x, b.x, c.x],
		[Vector3(0, -1, 0), min_v.y, a.y, b.y, c.y],
		[Vector3(0, 1, 0), max_v.y, a.y, b.y, c.y],
		[Vector3(0, 0, -1), min_v.z, a.z, b.z, c.z],
		[Vector3(0, 0, 1), max_v.z, a.z, b.z, c.z],
	]
	for item in faces:
		var plane_value = float(item[1])
		if absf(float(item[2]) - plane_value) < eps \
				and absf(float(item[3]) - plane_value) < eps \
				and absf(float(item[4]) - plane_value) < eps:
			var side: Vector3 = item[0]
			return outer_colors.get(side, OUTER_COLORS.get(side, null))
	return null


static func _on_same_box_face(a: Vector3, b: Vector3, c: Vector3,
		min_v: Vector3, max_v: Vector3, eps: float) -> bool:
	return (absf(a.x - min_v.x) < eps and absf(b.x - min_v.x) < eps and absf(c.x - min_v.x) < eps) \
			or (absf(a.x - max_v.x) < eps and absf(b.x - max_v.x) < eps and absf(c.x - max_v.x) < eps) \
			or (absf(a.y - min_v.y) < eps and absf(b.y - min_v.y) < eps and absf(c.y - min_v.y) < eps) \
			or (absf(a.y - max_v.y) < eps and absf(b.y - max_v.y) < eps and absf(c.y - max_v.y) < eps) \
			or (absf(a.z - min_v.z) < eps and absf(b.z - min_v.z) < eps and absf(c.z - min_v.z) < eps) \
			or (absf(a.z - max_v.z) < eps and absf(b.z - max_v.z) < eps and absf(c.z - max_v.z) < eps)


static func _on_box_bound(p: Vector3, min_v: Vector3, max_v: Vector3, eps: float) -> bool:
	return absf(p.x - min_v.x) < eps or absf(p.x - max_v.x) < eps \
			or absf(p.y - min_v.y) < eps or absf(p.y - max_v.y) < eps \
			or absf(p.z - min_v.z) < eps or absf(p.z - max_v.z) < eps
