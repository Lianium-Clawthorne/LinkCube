extends RefCounted

## 方案 B 的三角面版本：在规则网格上用 marching tetrahedra 提取
## 每个符号单元的等值面，输出真正的三角面块，而不是方块体素。
##
## - 不依赖 Python / manifold3d；
## - Resolution 直接来自源文件 <Generate Resolution="...">；
## - 曲面是线性三角面，jumble 的精确对齐比体素块好得多；
## - 仍然不如预生成的 manifold3d 网格平滑。

const PuzzleEngine = preload("res://scripts/puzzle_engine.gd")

const TET_EDGES := [
	[0, 1], [0, 2], [0, 3], [1, 2], [1, 3], [2, 3],
]
const TETS := [
	[0, 1, 2, 6], [0, 2, 3, 6], [0, 3, 7, 6],
	[0, 7, 4, 6], [0, 4, 5, 6], [0, 5, 1, 6],
]
const OUTER_COLORS := {
	Vector3(-1, 0, 0): Color("C80000"),
	Vector3(1, 0, 0): Color("FF800A"),
	Vector3(0, -1, 0): Color("0000C8"),
	Vector3(0, 1, 0): Color("009600"),
	Vector3(0, 0, -1): Color("FFFF00"),
	Vector3(0, 0, 1): Color("FFFFFF"),
}


static func generate(source: Dictionary) -> Dictionary:
	var grips: Array = source.get("grips", [])
	if grips.is_empty():
		push_warning("TriangleCutter: 没有轴")
		return {}
	var gen: Dictionary = source.get("generate", {})
	var res := int(gen.get("resolution", 48))
	if res <= 0:
		res = 48
	# 源文件 Resolution 直接驱动这里；为保证 GDScript 可交互，
	# 桌面最多 48³，移动端最多 32³。
	res = clampi(res, 16, 48)
	if OS.has_feature("mobile"):
		res = mini(res, 32)
	var cn := res + 1
	var min_v := Vector3(INF, INF, INF)
	var max_v := Vector3(-INF, -INF, -INF)
	var figure: Dictionary = source.get("figure", {})
	var parts: Array = figure.get("parts", []) if figure is Dictionary else []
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
	if span.x <= 1e-9 or span.y <= 1e-9 or span.z <= 1e-9:
		push_warning("TriangleCutter: 基体尺寸为 0")
		return {}
	var cell := maxf(span.x, maxf(span.y, span.z)) / float(res)
	var total := cn * cn * cn

	# 角点上的基体 SDF 与每个曲面的场值。
	var base_sdf := PackedFloat32Array()
	base_sdf.resize(total)
	var surf_vals: Array = []
	for gi in grips.size():
		var arr := PackedFloat32Array()
		arr.resize(total)
		surf_vals.append(arr)

	for z in cn:
		var pz := min_v.z + z * cell
		for y in cn:
			var py := min_v.y + y * cell
			for x in cn:
				var px := min_v.x + x * cell
				var id := x + cn * (y + cn * z)
				var p := Vector3(px, py, pz)
				base_sdf[id] = _base_sdf(p, min_v, max_v)
				for gi in grips.size():
					var s: Dictionary = grips[gi].get("surface", {})
					surf_vals[gi][id] = PuzzleEngine.surface_value(s, p)

	var pieces := {}
	var vcache := {}
	var base_total := cn * cn * cn
	for z in res:
		for y in res:
			for x in res:
				var ids: Array = []
				var pos: Array = []
				var bval: Array = []
				var keyset := {}
				var any_in := false
				for lc in 8:
					var dx := lc & 1
					var dy := (lc >> 1) & 1
					var dz := (lc >> 2) & 1
					var gx := x + dx
					var gy := y + dy
					var gz := z + dz
					var gid := gx + cn * (gy + cn * gz)
					ids.append(gid)
					pos.append(Vector3(min_v.x + gx * cell, min_v.y + gy * cell, min_v.z + gz * cell))
					var b := base_sdf[gid]
					bval.append(b)
					if b > 0.0:
						any_in = true
						var k := 0
						for gi in grips.size():
							if surf_vals[gi][gid] >= 0.0:
								k |= 1 << gi
						keyset[k] = true
				if not any_in:
					continue
				for key in keyset.keys():
					var f: Array = []
					for lc in 8:
						var gid: int = ids[lc]
						var fv: float = bval[lc]
						for gi in grips.size():
							var sv: float = surf_vals[gi][gid]
							if (key & (1 << gi)) != 0:
								if sv < fv:
									fv = sv
							elif -sv < fv:
								fv = -sv
						f.append(fv)
					var all_in := true
					var all_out := true
					for v in f:
						if v >= 0.0:
							all_out = false
						else:
							all_in = false
					if all_in or all_out:
						continue
					if not pieces.has(key):
						pieces[key] = {"verts": PackedVector3Array(), "faces": []}
					for tet in TETS:
						_march_tet(tet, f, ids, pos, key, pieces, vcache, base_total)

	var out_pieces: Array = []
	for key in pieces.keys():
		var data: Dictionary = pieces[key]
		var verts: PackedVector3Array = data["verts"]
		var faces: Array = data["faces"]
		if verts.is_empty() or faces.is_empty():
			continue
		var cut_edges := PackedVector3Array()
		var colored: Array = []
		for face in faces:
			var idx: PackedInt32Array = face["indices"]
			var a := verts[idx[0]]
			var b := verts[idx[1]]
			var c := verts[idx[2]]
			var center := (a + b + c) / 3.0
			var normal := (b - a).cross(c - a)
			if normal.length() < 1e-12:
				continue
			normal = normal.normalized()
			var bd := _base_sdf(center, min_v, max_v)
			var cut := 1e30
			for gi in grips.size():
				var sv := PuzzleEngine.surface_value(grips[gi].get("surface", {}), center)
				if (key & (1 << gi)) == 0:
					sv = -sv
				if sv < cut:
					cut = sv
			var outer := bd <= cut + 1e-4
			var col = _outer_color(normal) if outer else null
			colored.append({"indices": idx, "color": col})
			# 三角面切割的切缝线先不画：三角形数量大，逐边画线会
			# 变成黑色网格；颜色和块间缝隙已经能区分。
		if colored.is_empty():
			continue
		var sides := PackedInt32Array()
		for gi in grips.size():
			sides.append(1 if (key & (1 << gi)) != 0 else -1)
		out_pieces.append({
			"vertices": verts,
			"faces": colored,
			"sides": sides,
			"cut_edges": cut_edges,
			"triangle_piece": true,
		})
	if out_pieces.is_empty():
		push_warning("TriangleCutter: 没有生成任何块")
		return {}
	var out: Dictionary = source.duplicate(true)
	out["pieces"] = out_pieces
	out["explicit"] = true
	out["source_only"] = false
	out["needs_generate"] = false
	out["split_by_axes"] = false
	out["triangle_generated"] = true
	out["triangle_resolution"] = res
	return out


static func _march_tet(tet: Array, f: Array, ids: Array, pos: Array,
		key: int, pieces: Dictionary, vcache: Dictionary, base_total: int) -> void:
	var cross: Array = []
	for edge in TET_EDGES:
		var ia: int = edge[0]
		var ib: int = edge[1]
		var fa: float = f[tet[ia]]
		var fb: float = f[tet[ib]]
		if (fa >= 0.0) == (fb >= 0.0):
			continue
		var ga: int = ids[tet[ia]]
		var gb: int = ids[tet[ib]]
		var eid: int = mini(ga, gb) * base_total + maxi(ga, gb)
		var ck: int = key * 1000000000000 + eid
		if vcache.has(ck):
			cross.append(int(vcache[ck]))
			continue
		var t: float = fa / (fa - fb)
		var p: Vector3 = (pos[tet[ia]] as Vector3).lerp(pos[tet[ib]], t)
		var data: Dictionary = pieces[key]
		var verts: PackedVector3Array = data["verts"]
		var idx := verts.size()
		verts.append(p)
		data["verts"] = verts
		vcache[ck] = idx
		cross.append(idx)
	if cross.size() < 3:
		return
	var data2: Dictionary = pieces[key]
	var faces: Array = data2["faces"]
	if cross.size() == 3:
		faces.append({"indices": PackedInt32Array([cross[0], cross[1], cross[2]]), "color": null})
	elif cross.size() == 4:
		faces.append({"indices": PackedInt32Array([cross[0], cross[1], cross[2]]), "color": null})
		faces.append({"indices": PackedInt32Array([cross[0], cross[2], cross[3]]), "color": null})
	data2["faces"] = faces


static func _base_sdf(p: Vector3, min_v: Vector3, max_v: Vector3) -> float:
	var c := (min_v + max_v) * 0.5
	var h := (max_v - min_v) * 0.5
	var q := Vector3(absf(p.x - c.x) - h.x, absf(p.y - c.y) - h.y, absf(p.z - c.z) - h.z)
	var outside := Vector3(maxf(q.x, 0.0), maxf(q.y, 0.0), maxf(q.z, 0.0)).length()
	var inside := minf(maxf(q.x, maxf(q.y, q.z)), 0.0)
	return -(outside + inside)


static func _outer_color(n: Vector3) -> Color:
	var ax := 0
	var av := absf(n.x)
	if absf(n.y) > av:
		ax = 1
		av = absf(n.y)
	if absf(n.z) > av:
		ax = 2
	if ax == 0:
		return OUTER_COLORS[Vector3(1 if n.x > 0.0 else -1, 0, 0)]
	if ax == 1:
		return OUTER_COLORS[Vector3(0, 1 if n.y > 0.0 else -1, 0)]
	return OUTER_COLORS[Vector3(0, 0, 1 if n.z > 0.0 else -1)]
