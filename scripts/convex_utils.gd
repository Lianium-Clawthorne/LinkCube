extends RefCounted

## 几何工具：把凸多面体沿平面切分成两个凸多面体，并生成渲染网格。
## 这是 pCubes `SplitByAxes` 的核心等价实现。

const EPS := 1e-5


# 把一个平面多边形裁剪到半空间 n·x >= d，返回裁剪后的多边形点序列。
static func clip_polygon(points: PackedVector3Array, n: Vector3, d: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var m := points.size()
	if m < 3:
		return out
	for i in m:
		var a: Vector3 = points[i]
		var b: Vector3 = points[(i + 1) % m]
		var da: float = n.dot(a) - d
		var db: float = n.dot(b) - d
		var a_in: bool = da >= -EPS
		var b_in: bool = db >= -EPS
		if a_in:
			out.append(a)
		if a_in != b_in:
			var t: float = da / (da - db)
			out.append(a + (b - a) * t)
	return clean_polygon(out)


static func clean_polygon(points: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in points:
		if out.size() == 0 or out[out.size() - 1].distance_to(p) > EPS:
			out.append(p)
	if out.size() >= 2 and out[0].distance_to(out[out.size() - 1]) <= EPS:
		out.remove_at(out.size() - 1)
	return out


static func dedup_points(points: PackedVector3Array, eps: float = EPS) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in points:
		var dup := false
		for q in out:
			if p.distance_to(q) < eps:
				dup = true
				break
		if not dup:
			out.append(p)
	return out


static func centroid(points: PackedVector3Array) -> Vector3:
	var c := Vector3.ZERO
	for p in points:
		c += p
	if points.size() > 0:
		c /= float(points.size())
	return c


# 把共面的凸多边形点绕其质心按角度排序(用于切割后的“截面”面)。
static func order_planar(points: PackedVector3Array, n: Vector3) -> PackedVector3Array:
	if points.size() < 3:
		return points
	var c := centroid(points)
	var u := points[0] - c
	if u.length() < EPS:
		u = Vector3(1, 0, 0)
	u = u.normalized()
	var v := n.normalized().cross(u).normalized()
	var with_angle: Array = []
	for p in points:
		var rel := p - c
		with_angle.append([atan2(v.dot(rel), u.dot(rel)), p])
	with_angle.sort_custom(func(a, b): return a[0] < b[0])
	var out := PackedVector3Array()
	for e in with_angle:
		out.append(e[1])
	return out


# 收集截面多边形：恰好在平面上的顶点 + 所有棱与平面 n·x = d 的交点(去重)。
static func collect_cap(vertices: PackedVector3Array, faces: Array, n: Vector3, d: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for v in vertices:
		if absf(n.dot(v) - d) <= EPS:
			pts.append(v)
	for f in faces:
		var idx: PackedInt32Array = f["indices"]
		for i in idx.size():
			var a: Vector3 = vertices[idx[i]]
			var b: Vector3 = vertices[idx[(i + 1) % idx.size()]]
			var da: float = n.dot(a) - d
			var db: float = n.dot(b) - d
			if (da > EPS and db < -EPS) or (da < -EPS and db > EPS):
				var t: float = da / (da - db)
				pts.append(a + (b - a) * t)
	return dedup_points(pts)


# 用一列 {points, color} 面重建多面体(顶点去重 + 重新索引)。
static func build_polyhedron(faces: Array) -> Dictionary:
	var all_pts := PackedVector3Array()
	var new_faces: Array = []
	for f in faces:
		var pts: PackedVector3Array = f["points"]
		var idx := PackedInt32Array()
		for p in pts:
			var found := -1
			for k in all_pts.size():
				if all_pts[k].distance_to(p) < EPS:
					found = k
					break
			if found == -1:
				found = all_pts.size()
				all_pts.append(p)
			idx.append(found)
		if idx.size() >= 3:
			new_faces.append({"indices": idx, "color": f["color"]})
	return {"vertices": all_pts, "faces": new_faces}


# 沿平面 n·x = d 把凸多面体切成正、负两个多面体。
# faces: Array of {indices: PackedInt32Array, color: Color|null}
# 返回 [pos_poly, neg_poly]，每个为 {vertices, faces}。
static func split_polyhedron(vertices: PackedVector3Array, faces: Array, n: Vector3, d: float) -> Array:
	# 快速路径：整个多面体只在一侧(仅与平面相切也算)，避免产生退化碎块。
	var has_pos := false
	var has_neg := false
	for v in vertices:
		var da := n.dot(v) - d
		if da > EPS:
			has_pos = true
		if da < -EPS:
			has_neg = true
	var original := {"vertices": vertices, "faces": faces}
	var empty := {"vertices": PackedVector3Array(), "faces": []}
	if not has_pos:
		return [empty, original]
	if not has_neg:
		return [original, empty]

	var pos_faces: Array = []
	var neg_faces: Array = []
	for f in faces:
		var idx: PackedInt32Array = f["indices"]
		var col = f["color"]
		var poly := PackedVector3Array()
		for i in idx:
			poly.append(vertices[i])
		var pp := clip_polygon(poly, n, d)
		var np := clip_polygon(poly, -n, -d)
		if pp.size() >= 3:
			pos_faces.append({"points": pp, "color": col})
		if np.size() >= 3:
			neg_faces.append({"points": np, "color": col})

	var cap_pts := collect_cap(vertices, faces, n, d)
	if cap_pts.size() >= 3:
		var ordered := order_planar(cap_pts, n)
		if ordered.size() >= 3:
			# 同一截面加到两侧，颜色为内部色(null)。
			pos_faces.append({"points": ordered, "color": null})
			neg_faces.append({"points": ordered, "color": null})

	return [build_polyhedron(pos_faces), build_polyhedron(neg_faces)]


# 由多面体 faces 生成 ArrayMesh(面颜色用顶点色，法线统一朝外)。
# 彩色面和内部灰色面都完整填充；黑色描边由 build_edge_mesh 单独生成，
# 这样色块能精确对齐切割线，不会因为逐面向内缩进而产生不均匀的缝隙。
static func build_mesh(vertices: PackedVector3Array, faces: Array,
		internal_color: Color, with_normals: bool = true) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var varr := PackedVector3Array()
	var narr := PackedVector3Array()
	var carr := PackedColorArray()
	var cent := centroid(vertices)
	for f in faces:
		var idx: PackedInt32Array = f["indices"]
		var col: Color = f["color"] if f["color"] != null else internal_color
		# 面颜色按 sRGB 理解(和 pCubes 的 RRGGBB 一致)，转成线性空间后
		# 再由 Godot 输出，屏幕上看到的颜色才和十六进制颜色一致。
		col = col.srgb_to_linear()
		var pts := PackedVector3Array()
		for i in idx:
			pts.append(vertices[i])
		if pts.size() < 3:
			continue
		var normal := Vector3.UP
		if with_normals:
			normal = (pts[1] - pts[0]).cross(pts[2] - pts[0])
			if normal.length() < EPS:
				normal = Vector3(0, 1, 0)
			normal = normal.normalized()
			var fc := centroid(pts)
			if normal.dot(fc - cent) < 0.0:
				normal = -normal
		# 扇形三角化(面都是凸多边形)
		for t in range(1, pts.size() - 1):
			_add_tri(pts[0], pts[t], pts[t + 1], normal, col, varr, carr, narr, with_normals)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = varr
	if with_normals:
		arrays[Mesh.ARRAY_NORMAL] = narr
	arrays[Mesh.ARRAY_COLOR] = carr
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# 生成所有面边界的黑色线框。线宽由 GPU 的线宽决定(通常 1 像素)，
# 所以放大时不会像世界空间描边那样越来越粗。
# 顶点必须精确落在面的边界上：相邻两个面共享的边会完全重合，只显示成一条线。
# 与面共面导致的 z-fighting 交给线框材质的 depth_bias 处理，这里不做几何偏移。
static func collect_face_edges(vertices: PackedVector3Array, faces: Array) -> PackedVector3Array:
	var edges := PackedVector3Array()
	for f in faces:
		var idx: PackedInt32Array = f["indices"]
		var pts := PackedVector3Array()
		for i in idx:
			pts.append(vertices[i])
		if pts.size() < 3:
			continue
		for i in pts.size():
			edges.append(pts[i])
			edges.append(pts[(i + 1) % pts.size()])
	return edges


static func build_edge_mesh(vertices: PackedVector3Array, faces: Array) -> ArrayMesh:
	return build_thick_edge_from_segments(collect_face_edges(vertices, faces))


# 每条线段生成一条屏幕空间可扩宽的三角形带。
# UV 保存另一端点 xy，UV2 保存另一端点 z 与方向符号；
# 顶点着色器据此在屏幕空间把线段扩展成指定像素宽度的描边。
static func build_thick_edge_from_segments(edges: PackedVector3Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var varr := PackedVector3Array()
	var uvarr := PackedVector2Array()
	var uv2arr := PackedVector2Array()
	var indices := PackedInt32Array()
	for k in range(0, edges.size() - 1, 2):
		var a := edges[k]
		var b := edges[k + 1]
		if a.distance_squared_to(b) < 1e-18:
			continue
		var base := varr.size()
		varr.append(a)
		varr.append(a)
		varr.append(b)
		varr.append(b)
		uvarr.append(Vector2(b.x, b.y))
		uvarr.append(Vector2(b.x, b.y))
		uvarr.append(Vector2(a.x, a.y))
		uvarr.append(Vector2(a.x, a.y))
		uv2arr.append(Vector2(b.z, 1.0))
		uv2arr.append(Vector2(b.z, -1.0))
		# b 端的屏幕方向与 a 端相反，因此侧别符号要对调，
		# 否则两端会连成交叉的蝴蝶结而不是一条带。
		uv2arr.append(Vector2(a.z, -1.0))
		uv2arr.append(Vector2(a.z, 1.0))
		indices.append_array(PackedInt32Array([
			base, base + 1, base + 2, base + 1, base + 3, base + 2]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = varr
	arrays[Mesh.ARRAY_TEX_UV] = uvarr
	arrays[Mesh.ARRAY_TEX_UV2] = uv2arr
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _add_tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color,
		varr: PackedVector3Array, carr: PackedColorArray, narr: PackedVector3Array,
		with_normal: bool = true) -> void:
	varr.append(a); carr.append(col)
	varr.append(b); carr.append(col)
	varr.append(c); carr.append(col)
	if with_normal:
		narr.append(n); narr.append(n); narr.append(n)
