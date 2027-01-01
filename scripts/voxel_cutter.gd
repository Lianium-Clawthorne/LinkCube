extends RefCounted

## 方案 B：纯 GDScript 体素切割。
##
## 在包围盒里按 cell 中心采样，把同一个“曲面符号组合”的连通体素
## 合成一块，再在块与空气/其它块之间生成边界四边形。
##
## 这是给 Android / 没有 manifold3d 的环境用的离线后备方案：
## - 不依赖 Python / 原生库；
## - 曲面是体素精度，近看会有台阶；
## - 预生成的 .lCube.unzipped.xml 仍然是高质量版本。

const PuzzleEngine = preload("res://scripts/puzzle_engine.gd")

const RAY_DIR := Vector3(1.0, 0.00013, 0.00027)
const MAX_RES := 64
const MIN_RES := 24

const DIRS := [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
	Vector3i(0, 1, 0), Vector3i(0, -1, 0),
	Vector3i(0, 0, 1), Vector3i(0, 0, -1),
]
const NORMS := [
	Vector3(1, 0, 0), Vector3(-1, 0, 0),
	Vector3(0, 1, 0), Vector3(0, -1, 0),
	Vector3(0, 0, 1), Vector3(0, 0, -1),
]
const OUTER_COLORS := {
	Vector3(-1, 0, 0): Color("C80000"),
	Vector3(1, 0, 0): Color("FF800A"),
	Vector3(0, -1, 0): Color("0000C8"),
	Vector3(0, 1, 0): Color("009600"),
	Vector3(0, 0, -1): Color("FFFF00"),
	Vector3(0, 0, 1): Color("FFFFFF"),
}


static func generate(source: Dictionary, resolution_override: int = 0) -> Dictionary:
	var grips: Array = source.get("grips", [])
	if grips.is_empty():
		push_warning("VoxelCutter: 没有轴")
		return {}

	var gen: Dictionary = source.get("generate", {})
	var size := float(gen.get("size", 1.0))
	if size <= 0.0:
		size = 1.0
	var desired := resolution_override
	if desired <= 0:
		desired = int(gen.get("resolution", 64))
	var res := clampi(desired, MIN_RES, MAX_RES)

	var figure: Dictionary = source.get("figure", {})
	var parts: Array = figure.get("parts", []) if figure is Dictionary else []
	var tris_by_part: Array = []
	var min_v := Vector3(INF, INF, INF)
	var max_v := Vector3(-INF, -INF, -INF)
	if not parts.is_empty():
		for part in parts:
			var tris: Array = []
			var verts: PackedVector3Array = part["vertices"]
			for f in part["faces"]:
				var ids: PackedInt32Array = f["indices"]
				if ids.size() < 3:
					continue
				var a: Vector3 = verts[ids[0]]
				for k in range(1, ids.size() - 1):
					var b: Vector3 = verts[ids[k]]
					var c: Vector3 = verts[ids[k + 1]]
					tris.append([a, b, c])
				for idx in ids:
					var v: Vector3 = verts[idx]
					min_v = Vector3(minf(min_v.x, v.x), minf(min_v.y, v.y), minf(min_v.z, v.z))
					max_v = Vector3(maxf(max_v.x, v.x), maxf(max_v.y, v.y), maxf(max_v.z, v.z))
			tris_by_part.append(tris)
	else:
		var half := size * 0.5
		min_v = Vector3(-half, -half, -half)
		max_v = Vector3(half, half, half)

	var extent := maxf(max_v.x - min_v.x, maxf(max_v.y - min_v.y, max_v.z - min_v.z))
	if extent <= 1e-9:
		push_warning("VoxelCutter: 基体尺寸为 0")
		return {}
	var cell := extent / float(res)
	var origin := min_v
	var nx := res
	var ny := res
	var nz := res
	var total := nx * ny * nz

	var inside := PackedByteArray()
	inside.resize(total)
	var keys := PackedInt64Array()
	keys.resize(total)

	for z in nz:
		var pz := origin.z + (float(z) + 0.5) * cell
		for y in ny:
			var py := origin.y + (float(y) + 0.5) * cell
			for x in nx:
				var px := origin.x + (float(x) + 0.5) * cell
				var p := Vector3(px, py, pz)
				if not _inside_base(p, tris_by_part, parts, min_v, max_v):
					continue
				var id := x + nx * (y + ny * z)
				inside[id] = 1
				var key := 0
				for gi in grips.size():
					var s: Dictionary = grips[gi].get("surface", {})
					var fv := PuzzleEngine.surface_value(s, p)
					if fv >= -1e-9:
						key |= 1 << gi
				keys[id] = key

	# 体素中心采样会在尖角处产生单格碎片；做两遍多数投票，
	# 把孤立的一格并到邻居的符号组里。
	keys = _cleanup_keys(inside, keys, nx, ny, nz, 2)

	var gap := float(gen.get("gap", 0.0))
	gap = clampf(gap, 0.0, cell * 0.35)

	var visited := PackedByteArray()
	visited.resize(total)
	var pieces: Array = []
	for id in total:
		if inside[id] == 0 or visited[id] == 1:
			continue
		var key := keys[id]
		var cells := PackedInt32Array()
		var stack := PackedInt32Array([id])
		visited[id] = 1
		while not stack.is_empty():
			var cid := stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			cells.append(cid)
			var cx := cid % nx
			var cy := (cid / nx) % ny
			var cz := cid / (nx * ny)
			for d in 6:
				var dd: Vector3i = DIRS[d]
				var nxp := cx + dd.x
				var nyp := cy + dd.y
				var nzp := cz + dd.z
				if nxp < 0 or nxp >= nx or nyp < 0 or nyp >= ny or nzp < 0 or nzp >= nz:
					continue
				var nid := nxp + nx * (nyp + ny * nzp)
				if inside[nid] == 0 or visited[nid] == 1 or keys[nid] != key:
					continue
				visited[nid] = 1
				stack.append(nid)
		var piece := _build_piece(cells, key, grips.size(), nx, ny, nz, origin, cell,
				inside, keys, gap, min_v, max_v)
		if not piece.is_empty():
			pieces.append(piece)

	if pieces.is_empty():
		push_warning("VoxelCutter: 没有生成任何块")
		return {}
	var out: Dictionary = source.duplicate(true)
	out["pieces"] = pieces
	out["explicit"] = true
	out["source_only"] = false
	out["needs_generate"] = false
	out["split_by_axes"] = false
	out["voxel_generated"] = true
	out["voxel_resolution"] = res
	# 体素阶梯边界不适合 jumble：第一下转到 jumble 角后，
	# 精确曲面判定会失配，表现成“同一轴只能转一次”。
	for g in out.get("grips", []):
		g["jumble"] = 0.0
	out["jumble"] = 0.0
	out["voxel_jumble_disabled"] = true
	return out


static func _cleanup_keys(inside: PackedByteArray, keys: PackedInt64Array,
		nx: int, ny: int, nz: int, passes: int) -> PackedInt64Array:
	for _pass in passes:
		var nk := keys.duplicate()
		for z in nz:
			for y in ny:
				for x in nx:
					var id := x + nx * (y + ny * z)
					if inside[id] == 0:
						continue
					var counts := {}
					var max_key: int = keys[id]
					var max_count := 1
					for d in 6:
						var dd: Vector3i = DIRS[d]
						var nxp := x + dd.x
						var nyp := y + dd.y
						var nzp := z + dd.z
						if nxp < 0 or nxp >= nx or nyp < 0 or nyp >= ny or nzp < 0 or nzp >= nz:
							continue
						var nid := nxp + nx * (nyp + ny * nzp)
						if inside[nid] == 0:
							continue
						var k: int = keys[nid]
						var c := int(counts.get(k, 0)) + 1
						counts[k] = c
						if c > max_count:
							max_count = c
							max_key = k
					if max_key != keys[id] and max_count >= 3:
						nk[id] = max_key
		keys = nk
	return keys


static func _inside_base(p: Vector3, tris_by_part: Array, parts: Array,
		min_v: Vector3, max_v: Vector3) -> bool:
	if parts.is_empty():
		return p.x >= min_v.x and p.x <= max_v.x \
				and p.y >= min_v.y and p.y <= max_v.y \
				and p.z >= min_v.z and p.z <= max_v.z
	for tris in tris_by_part:
		var hits := 0
		for tri in tris:
			if _ray_tri(p, RAY_DIR, tri[0], tri[1], tri[2]):
				hits += 1
		if hits % 2 == 1:
			return true
	return false


static func _ray_tri(o: Vector3, d: Vector3, a: Vector3, b: Vector3, c: Vector3) -> bool:
	var e1 := b - a
	var e2 := c - a
	var pv := d.cross(e2)
	var det := e1.dot(pv)
	if absf(det) < 1e-12:
		return false
	var inv := 1.0 / det
	var tv := o - a
	var u := tv.dot(pv) * inv
	if u < 0.0 or u > 1.0:
		return false
	var qv := tv.cross(e1)
	var v := d.dot(qv) * inv
	if v < 0.0 or u + v > 1.0:
		return false
	var t := e2.dot(qv) * inv
	return t > 1e-9


static func _build_piece(cells: PackedInt32Array, key: int, grip_count: int,
		nx: int, ny: int, nz: int, origin: Vector3, cell: float,
		inside: PackedByteArray, keys: PackedInt64Array, gap: float,
		min_v: Vector3, max_v: Vector3) -> Dictionary:
	var verts := PackedVector3Array()
	var vmap := {}
	var faces: Array = []
	var edges := PackedVector3Array()
	for cid in cells:
		var cx := cid % nx
		var cy := (cid / nx) % ny
		var cz := cid / (nx * ny)
		var x0 := origin.x + cx * cell
		var y0 := origin.y + cy * cell
		var z0 := origin.z + cz * cell
		var x1 := x0 + cell
		var y1 := y0 + cell
		var z1 := z0 + cell
		for d in 6:
			var dd: Vector3i = DIRS[d]
			var nxp := cx + dd.x
			var nyp := cy + dd.y
			var nzp := cz + dd.z
			var outside := nxp < 0 or nxp >= nx or nyp < 0 or nyp >= ny or nzp < 0 or nzp >= nz
			var cut := false
			if not outside:
				var nid := nxp + nx * (nyp + ny * nzp)
				if inside[nid] == 0:
					outside = true
				elif keys[nid] != key:
					cut = true
				else:
					continue
			elif outside:
				pass
			var normal: Vector3 = NORMS[d]
			var q := _face_quad(normal, x0, y0, z0, x1, y1, z1)
			if cut and gap > 0.0:
				for i in q.size():
					q[i] = q[i] - normal * gap
			if cut:
				# 只画切面与基体外表面相接的边，避免把体素内部的
				# 阶梯边也画成一片黑色乱线。
				var eps := cell * 0.06
				for i in 4:
					var a := q[i]
					var b := q[(i + 1) % 4]
					if _on_box_bound(a, min_v, max_v, eps) \
							and _on_box_bound(b, min_v, max_v, eps):
						edges.append(a)
						edges.append(b)
			var ids := PackedInt32Array()
			for v in q:
				var vk := Vector3i(
					int(round(v.x * 100000.0)),
					int(round(v.y * 100000.0)),
					int(round(v.z * 100000.0)))
				if vmap.has(vk):
					ids.append(int(vmap[vk]))
				else:
					vmap[vk] = verts.size()
					ids.append(verts.size())
					verts.append(v)
			var col = OUTER_COLORS.get(normal) if outside else null
			faces.append({"indices": ids, "color": col})
	if faces.is_empty():
		return {}
	var sides := PackedInt32Array()
	for i in grip_count:
		sides.append(1 if (key & (1 << i)) != 0 else -1)
	return {
		"vertices": verts, "faces": faces, "sides": sides,
		"voxel_edges": edges, "voxel_piece": true,
	}


static func _on_box_bound(v: Vector3, min_v: Vector3, max_v: Vector3, eps: float) -> bool:
	return absf(v.x - min_v.x) < eps or absf(v.x - max_v.x) < eps \
			or absf(v.y - min_v.y) < eps or absf(v.y - max_v.y) < eps \
			or absf(v.z - min_v.z) < eps or absf(v.z - max_v.z) < eps


static func _face_quad(n: Vector3, x0: float, y0: float, z0: float,
		x1: float, y1: float, z1: float) -> PackedVector3Array:
	if n.x > 0.5:
		return PackedVector3Array([
			Vector3(x1, y0, z0), Vector3(x1, y1, z0),
			Vector3(x1, y1, z1), Vector3(x1, y0, z1)])
	if n.x < -0.5:
		return PackedVector3Array([
			Vector3(x0, y0, z0), Vector3(x0, y0, z1),
			Vector3(x0, y1, z1), Vector3(x0, y1, z0)])
	if n.y > 0.5:
		return PackedVector3Array([
			Vector3(x0, y1, z0), Vector3(x0, y1, z1),
			Vector3(x1, y1, z1), Vector3(x1, y1, z0)])
	if n.y < -0.5:
		return PackedVector3Array([
			Vector3(x0, y0, z0), Vector3(x1, y0, z0),
			Vector3(x1, y0, z1), Vector3(x0, y0, z1)])
	if n.z > 0.5:
		return PackedVector3Array([
			Vector3(x0, y0, z1), Vector3(x1, y0, z1),
			Vector3(x1, y1, z1), Vector3(x0, y1, z1)])
	return PackedVector3Array([
		Vector3(x0, y0, z0), Vector3(x0, y1, z0),
		Vector3(x1, y1, z0), Vector3(x1, y0, z0)])
