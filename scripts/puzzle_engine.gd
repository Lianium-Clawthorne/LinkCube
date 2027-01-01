extends RefCounted

const ConvexUtils = preload("res://scripts/convex_utils.gd")

## 通用魔方引擎：pCubes 转动 / Jumble 逻辑的等价实现。
##
## 每个 piece 是一个凸多面体(在解态局部坐标系下的顶点 + 面)，
## 每个 grip 是一个转动层(单位法向量 + 层的内外边界 min_offset / max_offset)。
## 转动 = 把完整落在该层内的所有 piece 绕轴旋转。max_offset 为 FAR 时就是
## 旧格式的“切割平面一侧”半空间。
##
## 注意：Godot 的 Basis / Vector3 内部是 32 位浮点。一次 jumble 动画会被拆成
## 很多帧、每次都对 basis 做一次矩阵乘法，32 位误差会随转动次数累积。累积误差
## 超过对齐判定的容差后，本来精确落在切割平面上的块会被判成“跨过切割面”，
## 于是所有轴同时变成灰色、再也转不动。为了从根源上避免这个问题：
##   1. piece/grip 的姿态在引擎内部用 64 位浮点矩阵保存，只在生成渲染
##      Transform 时转换成 Basis；
##   2. 每个 grip 记录当前层角，jumble 时吸附到 pCubes 的固定允许角集合
##      (k*TurningAngles ± JumbleAngle)，不再做“当前角 + ±J”的角度累加。

const IDENTITY_MAT := [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0]

# 判定"切割面是否切到块"的容差。pCubes 的层判定使用 1e-4，这里保持一致；
# 它远小于任何可见的块尺寸，但足以吸收顶点/轴在 32 位浮点下的表示误差。
const EPS := 1e-9
const ALIGN_EPS := 1e-4
# 曲面块是网格近似，切割面附近的顶点会有一两个像素的偏差；
# 判定曲面层时用稍大的容差，真正的“块跨过曲面”仍然会被拦住。
const CURVED_ALIGN_EPS := 0.006
const TAU := PI * 2.0
# 表示“无穷远”的层边界；用有限大数代替 INF，方便比较和序列化。
const FAR := 1e30

var curved_geometry: bool = false
var pieces: Array = []   # {rot: PackedFloat64Array, basis: Basis, base_vertices, base_faces, centroid_local}
var grips: Array = []    # {axis_local, axis_d, offset, min_offset, max_offset, rot, basis, radius, angle}
var cylinders: Array = []
var connect_groups: Array = []
var grip_connect: Dictionary = {}
var turn_angle: float = 0.0
var jumble_angle: float = 0.0
var split_by_axes: bool = true
# .lCube.xml 的块已经由生成工具切好，不再调用 SplitByAxes。
var explicit_mode: bool = false
# 体素导入的块是阶梯边界，不能用精确曲面判定 jumble 对齐；
# 该模式下按块质心选层，并跳过 is_grip_aligned 的逐顶点检查。
var voxel_mode: bool = false


# parts: [{vertices: PackedVector3Array, faces: Array}, ...]
# 每个 part 是一个凸多面体。pCubes 的 <Part> 可以出现多次，这里逐个处理。
func setup(parts: Array, grip_defs: Array, turn_ang: float, jumble_ang: float,
		extent: float, split_axes: bool = true, cylinder_defs: Array = [],
		connect_defs: Array = []) -> void:
	turn_angle = turn_ang
	cylinders = cylinder_defs.duplicate(true)
	jumble_angle = jumble_ang
	split_by_axes = split_axes
	voxel_mode = false
	grips.clear()
	for g in grip_defs:
		var ax: Vector3 = (g["axis"] as Vector3).normalized()
		var l := sqrt(ax.x * ax.x + ax.y * ax.y + ax.z * ax.z)
		if l < 1e-12:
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
		grips.append({
			"axis_local": ax,
			"axis_d": PackedFloat64Array([ax.x / l, ax.y / l, ax.z / l]),
			"offset": off,
			"min_offset": min_d,
			"max_offset": max_d,
			"turn": float(g.get("turn", turn_ang)),
			"jumble": float(g.get("jumble", jumble_ang)),
			"rot": PackedFloat64Array(IDENTITY_MAT),
			"basis": Basis.IDENTITY,
			"radius": grip_radius_for(ax, extent),
			"angle": 0.0,
			"layer": int(g.get("layer", -1)),
			"axis_index": int(g.get("axis_index", -1)),
			"axes_with_layer": int(g.get("axes_with_layer", -1)),
			"axes_group": int(g.get("axes_group", -1)),
			"base_vector": g.get("base_vector", Vector3.ZERO),
			"available_angles": (g.get("available_angles", []) as Array).duplicate(),
		})
	connect_groups.clear()
	grip_connect.clear()
	for c in connect_defs:
		var axis: Vector3 = (c.get("axis", Vector3.ZERO) as Vector3).normalized()
		if axis.length() < 1e-9:
			continue
		var layer_set := {}
		for lv in c.get("layers", []):
			layer_set[int(round(float(lv)))] = true
		var indices: Array = []
		for gi in grips.size():
			var gg: Dictionary = grips[gi]
			if str(gg.get("special", "")) != "":
				continue
			if absf((gg["axis_local"] as Vector3).normalized().dot(axis)) < 0.999:
				continue
			if layer_set.has(int(gg.get("layer", -1))):
				indices.append(gi)
		if indices.size() > 1:
			var gid := connect_groups.size()
			connect_groups.append(indices)
			for gi in indices:
				grip_connect[gi] = gid
	_generate(parts)
	_scan_curved_geometry()


func _scan_curved_geometry() -> void:
	curved_geometry = false
	for p in pieces:
		if p.get("circle_axis", null) is Vector3 \
				or int(p.get("cylinder_id", -1)) >= 0:
			curved_geometry = true
			return


# .lCube.xml：pieces 是已经切好的块，每个 grip 带一个曲面描述。
func setup_explicit(piece_defs: Array, grip_defs: Array, turn_ang: float,
		jumble_ang: float, extent: float) -> void:
	explicit_mode = true
	split_by_axes = false
	turn_angle = turn_ang
	jumble_angle = jumble_ang
	voxel_mode = false
	for part in piece_defs:
		if bool(part.get("voxel_piece", false)):
			voxel_mode = true
			break
	pieces.clear()
	var bandage_counts: Dictionary = {}
	for part in piece_defs:
		var bid := int(part.get("bandage_id", -1))
		if bid >= 1:
			bandage_counts[bid] = int(bandage_counts.get(bid, 0)) + 1
	for part in piece_defs:
		var rot := PackedFloat64Array(IDENTITY_MAT)
		var signs := PackedInt32Array()
		var sign_hash := -1
		var saved = part.get("sides", null)
		if saved is PackedInt32Array and saved.size() == grip_defs.size():
			signs = saved
			sign_hash = hash(rot)
		var part_bandage := int(part.get("bandage_id", -1))
		if part_bandage < 1 or int(bandage_counts.get(part_bandage, 0)) < 2:
			part_bandage = -1
		pieces.append({
			"rot": rot,
			"pos": Vector3.ZERO,
			"basis": Basis.IDENTITY,
			"bandage_id": part_bandage,
			"base_vertices": part["vertices"],
			"base_faces": part["faces"],
			"centroid_local": ConvexUtils.centroid(part["vertices"]),
			"signs": signs,
			"sign_hash": sign_hash,
			"voxel_edges": part.get("voxel_edges", PackedVector3Array()),
			"cut_edges": part.get("cut_edges", PackedVector3Array()),
		})
	grips.clear()
	for g in grip_defs:
		var ax: Vector3 = (g["axis"] as Vector3).normalized()
		if ax.length() < 1e-12:
			continue
		var off := float(g.get("offset", 0.0))
		var min_d := float(g.get("min_offset", off))
		var max_d := float(g.get("max_offset", FAR))
		grips.append({
			"axis_local": ax,
			"axis_d": PackedFloat64Array([ax.x, ax.y, ax.z]),
			"offset": off,
			"min_offset": min_d,
			"max_offset": max_d,
			"surface": g.get("surface", {}),
			"side": float(g.get("side", 1.0)),
			"layer": int(g.get("layer", -1)),
			"axis_index": int(g.get("axis_index", -1)),
			"axes_with_layer": int(g.get("axes_with_layer", -1)),
			"axes_group": int(g.get("axes_group", -1)),
			"base_vector": g.get("base_vector", Vector3.ZERO),
			"turn": float(g.get("turn", turn_ang)),
			"jumble": float(g.get("jumble", jumble_ang)),
			"rot": PackedFloat64Array(IDENTITY_MAT),
			"basis": Basis.IDENTITY,
			"radius": grip_radius_for(ax, extent),
			"angle": 0.0,
		})
	_scan_curved_geometry()


# 显式曲面块的预计算侧别缓存：
# 每块对每个 grip 记录 +1 / -1 / 0。只有块自己转动后才需要重算，
# 避免每次 update_selection 都对 12 个 grip × 所有顶点重新求值。
func _explicit_signs(p: Dictionary) -> PackedInt32Array:
	var rot: PackedFloat64Array = p["rot"]
	var key := hash(rot) + hash(p.get("pos", Vector3.ZERO))
	if p.get("sign_hash", -1) == key and (p["signs"] as PackedInt32Array).size() == grips.size():
		return p["signs"]
	var signs := PackedInt32Array()
	signs.resize(grips.size())
	for gi in grips.size():
		var g: Dictionary = grips[gi]
		var surf: Dictionary = g.get("surface", {})
		if surf.is_empty():
			signs[gi] = 1
			continue
		var side := float(g.get("side", 1.0))
		var mn := FAR
		var mx := -FAR
		for v: Vector3 in p["base_vertices"]:
			var w := _piece_world_vertex(p, v)
			var s := surface_value(surf, w) * side
			if s < mn:
				mn = s
			if s > mx:
				mx = s
		if mn >= -CURVED_ALIGN_EPS:
			signs[gi] = 1
		elif mx <= CURVED_ALIGN_EPS:
			signs[gi] = -1
		else:
			signs[gi] = 0
	p["signs"] = signs
	p["sign_hash"] = key
	return signs


# 只计算当前这一个 grip 的侧别。关闭“青色圆点对齐检查”时，
# 转动层选择不需要为一块计算其余 15 个 grip 的符号，可省掉大量
# 曲面求值；完整 _explicit_signs 仅在真正做对齐检查时重建。
func _explicit_sign_one(p: Dictionary, grip_index: int) -> int:
	var rot: PackedFloat64Array = p["rot"]
	var key := hash(rot) + hash(p.get("pos", Vector3.ZERO))
	if p.get("sign_hash", -1) == key \
			and (p["signs"] as PackedInt32Array).size() == grips.size():
		return int((p["signs"] as PackedInt32Array)[grip_index])
	var cache: Dictionary = p.get("sign_one_cache", {})
	if int(cache.get("hash", -1)) != key:
		cache = {"hash": key, "signs": {}}
	var one_signs: Dictionary = cache["signs"]
	if one_signs.has(grip_index):
		return int(one_signs[grip_index])
	var g: Dictionary = grips[grip_index]
	var surf: Dictionary = g.get("surface", {})
	var sign_out := 1
	if not surf.is_empty():
		var side := float(g.get("side", 1.0))
		var mn := FAR
		var mx := -FAR
		for v: Vector3 in p["base_vertices"]:
			var w := _piece_world_vertex(p, v)
			var s := surface_value(surf, w) * side
			mn = minf(mn, s)
			mx = maxf(mx, s)
		if mn >= -CURVED_ALIGN_EPS:
			sign_out = 1
		elif mx <= CURVED_ALIGN_EPS:
			sign_out = -1
		else:
			sign_out = 0
	one_signs[grip_index] = sign_out
	cache["signs"] = one_signs
	p["sign_one_cache"] = cache
	return sign_out


# 曲面隐式值：正数表示外侧。Composite 可组合多个曲面。
static func surface_value(surface: Dictionary, p: Vector3) -> float:
	match str(surface.get("type", "plane")):
		"plane":
			var n: Vector3 = surface.get("axis", Vector3.UP)
			return n.dot(p) - float(surface.get("distance", 0.0))
		"sphere":
			var c: Vector3 = surface.get("center", Vector3.ZERO)
			return p.distance_to(c) - float(surface.get("radius", 0.5))
		"cylinder":
			var a: Vector3 = surface.get("axis", Vector3.UP)
			var c2: Vector3 = surface.get("center", Vector3.ZERO)
			var rel := p - c2
			var t := rel.dot(a)
			var perp := rel - a * t
			return perp.length() - float(surface.get("radius", 0.5))
		"cone":
			var a2: Vector3 = surface.get("axis", Vector3.UP)
			var c3: Vector3 = surface.get("center", Vector3.ZERO)
			var rel2 := p - c3
			var t2 := rel2.dot(a2)
			var perp2 := rel2 - a2 * t2
			var h := float(surface.get("height", 0.0))
			var r := float(surface.get("radius", 0.5))
			if absf(h) > 1e-9:
				r *= 1.0 - t2 / h
			return perp2.length() - r
		"bump":
			var n2: Vector3 = surface.get("axis", Vector3.UP)
			var d := float(surface.get("base_distance", 0.0))
			var h2 := float(surface.get("height", 0.0))
			var sig := float(surface.get("radius", 0.25))
			var along := n2.dot(p)
			var center := n2 * d
			var rel3 := p - center
			var perp3 := rel3 - n2 * rel3.dot(n2)
			return along - (d + h2 * exp(-pow(perp3.length() / sig, 2.0)))
		"curved_cone":
			# lCube 的圆锥切割：z 为沿轴坐标，r 为到轴距离。
			var n4: Vector3 = surface.get("axis", Vector3.UP)
			var s4 := float(surface.get("slope", 0.0))
			var br := int(surface.get("branch", 1))
			if surface.has("apex_point"):
				# 标准 XML 的高级注释圆锥：圆锥轴可绕过原点的 BaseVector。
				var rel := p - (surface["apex_point"] as Vector3)
				var z_ap := rel.dot(n4)
				var r_ap := sqrt(maxf(0.0, rel.length_squared() - z_ap * z_ap))
				var t_ap := z_ap if br >= 0 else -z_ap
				var lateral_ap := (absf(s4) * t_ap - r_ap) / sqrt(1.0 + s4 * s4)
				return minf(t_ap, lateral_ap)
			var z4 := n4.dot(p)
			var r4 := sqrt(maxf(0.0, p.length_squared() - z4 * z4))
			var a4 := float(surface.get("apex", 0.0))
			var cap := z4 - maxf(0.0, a4) if br == 1 else float(surface.get("depth", 0.0)) - z4
			var lateral := (s4 * br * (z4 - a4) - r4) / sqrt(1.0 + s4 * s4)
			return minf(cap, lateral)
		"saddle":
			var n3: Vector3 = surface.get("axis", Vector3.UP)
			var u3: Vector3 = surface.get("u", Vector3.RIGHT)
			var v3: Vector3 = surface.get("v", Vector3.UP)
			var d3 := float(surface.get("distance", 0.0))
			var k3 := float(surface.get("k", 0.0))
			var uu := u3.dot(p)
			var vv := v3.dot(p)
			return n3.dot(p) - (d3 + k3 * (uu * uu - vv * vv))
		"composite":
			var vals: Array = []
			for s in surface.get("surfaces", []):
				vals.append(surface_value(s, p))
			if vals.is_empty():
				return 1e30
			var out: float = vals[0]
			var is_max := str(surface.get("op", "min")) == "max"
			for i in range(1, vals.size()):
				out = maxf(out, vals[i]) if is_max else minf(out, vals[i])
			return out
	return 1e30


# 轴与基体表面的交点半径(grip 的物理位置，也是 jumble 移动判定的参考点)。
static func grip_radius_for(axis: Vector3, extent: float) -> float:
	var m := maxf(absf(axis.x), maxf(absf(axis.y), absf(axis.z)))
	if m < 1e-6:
		m = 1.0
	return extent / m


func _generate(parts: Array) -> void:
	# 收集所有需要切割的平面(每个 grip 的上下边界)。同一条直线的两个 grip
	# 会给出重复平面，这里先规范化去重，避免重复切割。
	var planes: Array = []
	if split_by_axes:
		for g in grips:
			if str(g.get("special", "")) == "wheel":
				continue
			var ax: Vector3 = g["axis_local"]
			var bv: Vector3 = g.get("base_vector", Vector3.ZERO)
			var bd := ax.dot(bv)
			_add_split_plane(planes, ax, float(g["min_offset"]) + bd)
			_add_split_plane(planes, ax, float(g["max_offset"]) + bd)

	pieces.clear()
	for part in parts:
		var current: Array = [part]
		for plane in planes:
			var n: Vector3 = plane["n"]
			var d: float = plane["d"]
			var next: Array = []
			for poly in current:
				var res: Array = ConvexUtils.split_polyhedron(poly["vertices"], poly["faces"], n, d)
				var pos: Dictionary = res[0]
				var neg: Dictionary = res[1]
				var cid := int(poly.get("cylinder_id", -1))
				pos["cylinder_id"] = cid
				neg["cylinder_id"] = cid
				pos["circle_axis"] = poly.get("circle_axis", null)
				neg["circle_axis"] = poly.get("circle_axis", null)
				pos["circle_face"] = int(poly.get("circle_face", 0))
				neg["circle_face"] = int(poly.get("circle_face", 0))
				var th: Array = (poly.get("turn_history", []) as Array).duplicate()
				pos["turn_history"] = th.duplicate()
				neg["turn_history"] = th.duplicate()
				if pos["faces"].size() > 0:
					next.append(pos)
				if neg["faces"].size() > 0:
					next.append(neg)
			current = next
		for poly in current:
			pieces.append({
				"rot": PackedFloat64Array(IDENTITY_MAT),
				"pos": Vector3.ZERO,
				"basis": Basis.IDENTITY,
				"bandage_id": int(poly.get("bandage_id", -1)),
				"base_vertices": poly["vertices"],
				"base_faces": poly["faces"],
				"centroid_local": ConvexUtils.centroid(poly["vertices"]),
				"cylinder_id": int(poly.get("cylinder_id", -1)),
				"circle_axis": poly.get("circle_axis", null),
				"circle_face": int(poly.get("circle_face", 0)),
				"turn_history": (poly.get("turn_history", []) as Array).duplicate(),
			})


# 把平面 n·x = d 规范化后加入列表；d 为 ±FAR 表示没有这个边界。
static func _add_split_plane(planes: Array, n: Vector3, d: float) -> void:
	if d <= -FAR * 0.5 or d >= FAR * 0.5:
		return
	var nn := n.normalized()
	var dd := d
	# 规范方向，使 (n, d) 和 (-n, -d) 得到同一个 key。
	var c := _canonical_axis(nn)
	if c.dot(nn) < 0.0:
		dd = -dd
	var key := "%.9f,%.9f,%.9f,%.9f" % [c.x, c.y, c.z, dd]
	for p in planes:
		if p["key"] == key:
			return
	planes.append({"key": key, "n": c, "d": dd})


static func _canonical_axis(a: Vector3) -> Vector3:
	var v := a.normalized()
	if absf(v.z) > 1e-9:
		if v.z < 0.0:
			v = -v
	elif absf(v.y) > 1e-9:
		if v.y < 0.0:
			v = -v
	elif absf(v.x) > 1e-9:
		if v.x < 0.0:
			v = -v
	return v.normalized()


# --- 64 位矩阵工具(行主序，列向量左乘) -------------------------------------

static func _mat_mul(a: PackedFloat64Array, b: PackedFloat64Array) -> PackedFloat64Array:
	var o := PackedFloat64Array()
	o.resize(9)
	for r in 3:
		var r0 := r * 3
		for c in 3:
			o[r0 + c] = a[r0] * b[c] + a[r0 + 1] * b[3 + c] + a[r0 + 2] * b[6 + c]
	return o


static func _rot_matrix(axis: Vector3, angle: float) -> PackedFloat64Array:
	var x := axis.x
	var y := axis.y
	var z := axis.z
	var l := sqrt(x * x + y * y + z * z)
	if l < 1e-12:
		return PackedFloat64Array(IDENTITY_MAT)
	x /= l
	y /= l
	z /= l
	var c := cos(angle)
	var s := sin(angle)
	var t := 1.0 - c
	return PackedFloat64Array([
		t * x * x + c,     t * x * y - s * z, t * x * z + s * y,
		t * x * y + s * z, t * y * y + c,     t * y * z - s * x,
		t * x * z - s * y, t * y * z + s * x, t * z * z + c,
	])


static func _to_basis(m: PackedFloat64Array) -> Basis:
	# Basis 的 x/y/z 是矩阵的列(局部坐标轴变换后的世界方向)。
	return Basis(
		Vector3(m[0], m[3], m[6]),
		Vector3(m[1], m[4], m[7]),
		Vector3(m[2], m[5], m[8]))


static func _piece_world_vertex(p: Dictionary, v: Vector3) -> Vector3:
	var m: PackedFloat64Array = p["rot"]
	var out := Vector3(
		m[0] * v.x + m[1] * v.y + m[2] * v.z,
		m[3] * v.x + m[4] * v.y + m[5] * v.z,
		m[6] * v.x + m[7] * v.y + m[8] * v.z)
	return out + (p.get("pos", Vector3.ZERO) as Vector3)


static func _transform_point(m: PackedFloat64Array, v: Vector3) -> Vector3:
	return Vector3(
		m[0] * v.x + m[1] * v.y + m[2] * v.z,
		m[3] * v.x + m[4] * v.y + m[5] * v.z,
		m[6] * v.x + m[7] * v.y + m[8] * v.z)


func piece_basis(index: int) -> Basis:
	return pieces[index]["basis"]


func piece_position(index: int) -> Vector3:
	return pieces[index].get("pos", Vector3.ZERO)


func grip_basis(index: int) -> Basis:
	return grips[index]["basis"]


func grip_world_axis(index: int) -> Vector3:
	var g: Dictionary = grips[index]
	var a: PackedFloat64Array = g["axis_d"]
	var w := _transform_point(g["rot"], Vector3(a[0], a[1], a[2]))
	return w.normalized()


# 圆点所在的轴端方向。合并轴以后，层 0 和层 2 共用同一个旋转轴方向，
# 但它们的圆点分别在轴的两端，所以需要单独区分。
func grip_dot_axis(index: int) -> Vector3:
	var g: Dictionary = grips[index]
	var a: Vector3 = g["axis_local"]
	if float(g["min_offset"]) <= -FAR * 0.5:
		a = -a
	return a.normalized()


func grip_dot_local(index: int) -> Vector3:
	var g: Dictionary = grips[index]
	if str(g.get("special", "")) == "wheel":
		return g.get("dot_point", Vector3.ZERO)
	return grip_dot_axis(index) * float(g["radius"]) \
			+ (g.get("base_vector", Vector3.ZERO) as Vector3)


func grip_world_point(index: int) -> Vector3:
	var g: Dictionary = grips[index]
	return _transform_point(g["rot"], grip_dot_local(index))


func world_axis(g: Dictionary) -> Vector3:
	var a: PackedFloat64Array = g["axis_d"]
	var w := _transform_point(g["rot"], Vector3(a[0], a[1], a[2]))
	return w.normalized()


# --- 层角吸附 ---------------------------------------------------------------
# 每个 grip 记录当前层角(绕该轴累计转过的角度)。jumble 时不再做
# “当前角 + ±J”，而是跳到允许角度集合中的下一个固定值，这样层角永远
# 是精确的离散值，不会随按键次数累积误差。

static func _wrap_2pi(a: float) -> float:
	return fposmod(a, TAU)


static func _angle_diff(a: float, b: float) -> float:
	# 返回 a-b 的最短有符号角差，范围 [-Pi, Pi)
	return fposmod(a - b + PI, TAU) - PI


# 该轴外层的所有允许角度：k*TurningAngles 以及 k*TurningAngles ± JumbleAngle。
func _allowed_angles(grip_index: int) -> PackedFloat64Array:
	var t: float = turn_angle
	var j: float = jumble_angle
	var g: Dictionary = {}
	if grip_index >= 0 and grip_index < grips.size():
		g = grips[grip_index]
		t = float(g.get("turn", turn_angle))
		if t <= 1e-9:
			t = turn_angle
		j = float(g.get("jumble", jumble_angle))
	var avail: Array = g.get("available_angles", []) if not g.is_empty() else []
	if not avail.is_empty():
		var explicit := PackedFloat64Array()
		for av in avail:
			explicit.append(_wrap_2pi(float(av)))
		explicit.sort()
		return explicit
	var out: Array = []
	if t <= 1e-9:
		return PackedFloat64Array([0.0])
	var n := int(round(TAU / t))
	for k in n:
		var base := _wrap_2pi(float(k) * t)
		out.append(base)
		if j > 1e-9:
			out.append(_wrap_2pi(base + j))
			out.append(_wrap_2pi(base - j))
	out.sort()
	var res := PackedFloat64Array()
	for v in out:
		if res.is_empty() or absf(_angle_diff(v, res[res.size() - 1])) > 1e-9:
			res.append(v)
	return res


func allowed_angles(grip_index: int = -1) -> PackedFloat64Array:
	if grip_index >= 0 and grip_index < grips.size():
		return _allowed_angles(grip_index)
	return _allowed_angles(0)


static func _snap_to_allowed(angle: float, allowed: PackedFloat64Array) -> float:
	if allowed.is_empty():
		return _wrap_2pi(angle)
	var a := _wrap_2pi(angle)
	var best := a
	var best_d := 1e9
	for v in allowed:
		var d := absf(_angle_diff(a, v))
		if d < best_d:
			best_d = d
			best = v
	# 只能停在 Axis 定义的允许角度上；找不到接近值时也取最近的
	# 允许角，不能保留一个 Axis 里没有的角度。
	if best_d <= 1e-9:
		return best
	return best


# 请求一次转动。direction > 0 表示绕 grip 轴按右手定则的正方向，< 0 为反方向
# (UI 的“顺时针/逆时针”会根据轴朝向相机与否换算成这里的正负号)。
# 层角总是从当前吸附角跳到该方向上相邻的下一个允许角，返回 {delta, target_angle}。
func plan_step(grip_index: int, direction: float) -> Dictionary:
	var current: float = grips[grip_index]["angle"]
	var allowed := _allowed_angles(grip_index)
	var positive := direction >= 0.0
	var best := TAU
	for v in allowed:
		var d := _wrap_2pi(v - current) if positive else _wrap_2pi(current - v)
		if d > 1e-9 and d < best:
			best = d
	if best >= TAU - 1e-9:
		best = 0.0
	var delta := best if positive else -best
	return {"delta": delta, "target_angle": _wrap_2pi(current + delta)}


func commit_grip_angle(grip_index: int, target_angle: float) -> void:
	var target := _snap_to_allowed(target_angle, _allowed_angles(grip_index))
	grips[grip_index]["angle"] = target
	var gid := int(grip_connect.get(grip_index, -1))
	if gid >= 0 and gid < connect_groups.size():
		for gi in connect_groups[gid]:
			grips[gi]["angle"] = target


# 计算一次转动的参与集合：{axis, pieces(索引), grips(索引)}
func compute_move(grip_index: int) -> Dictionary:
	var result: Dictionary
	var gid := int(grip_connect.get(grip_index, -1))
	if gid >= 0 and gid < connect_groups.size():
		var merged: Array = []
		var seen := {}
		for gi in connect_groups[gid]:
			var part := _compute_single_move(int(gi))
			for pi in part["pieces"]:
				if not seen.has(pi):
					seen[pi] = true
					merged.append(pi)
		result = {
			"axis": grip_world_axis(grip_index),
			"pivot": grips[grip_index].get("base_vector", Vector3.ZERO),
			"pieces": merged,
			"grips": [],
		}
	else:
		result = _compute_single_move(grip_index)
	result["pieces"] = _expand_bandage(result["pieces"])
	return result


func _expand_bandage(indices: Array) -> Array:
	var groups: Dictionary = {}
	var selected: Dictionary = {}
	for pi in indices:
		selected[int(pi)] = true
		var bid := int(pieces[int(pi)].get("bandage_id", -1))
		if bid >= 0:
			groups[bid] = true
	if groups.is_empty():
		return indices
	var out: Array = []
	for i in pieces.size():
		if selected.has(i) or groups.has(int(pieces[i].get("bandage_id", -1))):
			out.append(i)
	return out


func _compute_single_move(grip_index: int) -> Dictionary:
	var g: Dictionary = grips[grip_index]
	if str(g.get("special", "")) == "wheel":
		var id := int(g.get("cylinder_id", -1))
		var mp: Array = []
		for i in pieces.size():
			if int(pieces[i].get("cylinder_id", -2)) == id:
				mp.append(i)
		return {"axis": grip_world_axis(grip_index),
			"pivot": g.get("base_vector", Vector3.ZERO),
			"pieces": mp, "grips": []}
	# 法向量取 grip 当前世界方向；TurnAxesWithLayer 会让整个轴系随层转动。
	var nv := grip_world_axis(grip_index)
	var n := PackedFloat64Array([nv.x, nv.y, nv.z])
	var base_vec: Vector3 = g.get("base_vector", Vector3.ZERO)
	var lo: float = g["min_offset"]
	var hi: float = g["max_offset"]
	var surf: Dictionary = g.get("surface", {})
	var use_surface: bool = explicit_mode and not surf.is_empty()
	var mp: Array = []
	for i in pieces.size():
		var p: Dictionary = pieces[i]
		var m: PackedFloat64Array = p["rot"]
		if use_surface:
			if voxel_mode:
				# 体素块的顶点经常跨在精确曲面两侧；用质心判断它属于哪层。
				var c: Vector3 = p["centroid_local"]
				var w := _piece_world_vertex(p, c)
				if surface_value(surf, w) * float(g.get("side", 1.0)) > 0.0:
					mp.append(i)
				continue
			if _explicit_sign_one(p, grip_index) > 0:
				mp.append(i)
			continue
		# 用顶点在轴上的投影区间与层区间 [lo, hi] 的重叠量判断层级。
		# 非 jumble 魔方允许跨平面的块；块的大部分落在哪一层，就归哪一层。
		# 不依赖质心。
		var min_s := FAR
		var max_s := -FAR
		for v: Vector3 in p["base_vertices"]:
			var w := _piece_world_vertex(p, v)
			var d := w - base_vec
			var s := n[0] * d.x + n[1] * d.y + n[2] * d.z
			if s < min_s:
				min_s = s
			if s > max_s:
				max_s = s
		var length := max_s - min_s
		if jumble_angle <= EPS:
			if length <= 1e-6:
				# Circle 是零厚度圆盘：投影区间是一个点，必须按这个点
				# 落在哪两个切割平面之间来判断，不能用区间重叠。
				if min_s >= lo - ALIGN_EPS and min_s <= hi + ALIGN_EPS:
					mp.append(i)
			else:
				var ov_lo := maxf(min_s, lo)
				var ov_hi := minf(max_s, hi)
				var overlap := maxf(0.0, ov_hi - ov_lo)
				# 该层覆盖了块投影长度的一半以上。
				if overlap >= length * 0.5 - ALIGN_EPS:
					mp.append(i)
		elif min_s >= lo - ALIGN_EPS and max_s <= hi + ALIGN_EPS:
			mp.append(i)
	return {"axis": nv, "pivot": g.get("base_vector", Vector3.ZERO),
		"pieces": mp, "grips": []}


# 判断 grip 是否"对齐"(可转动)：其切割面不穿过任何块的内部。
# jumble 态下，只有切割面仍与块界面重合的边可以继续转动。
func is_grip_aligned(grip_index: int) -> bool:
	if str(grips[grip_index].get("special", "")) == "wheel":
		return true
	if voxel_mode:
		# 体素块的边界是阶梯，用精确曲面判定会把所有轴都判成“未对齐”。
		return true
	if _bandage_crosses_grip(grip_index):
		return false
	# 只有带圆柱/圆盘的曲面谜题继续使用宽松处理。
	# 标准多面体(包括由标准 XML 高级注释生成的 CSG 显式块)即使在
	# 非 jumble 下也必须在切割面真正对齐时才允许转层；
	# 跨越球面/圆锥面的块保存了侧别 0，会在这里被锁住，不能整块强转。
	if jumble_angle <= EPS and curved_geometry:
		return true
	var g: Dictionary = grips[grip_index]
	var nv := grip_world_axis(grip_index)
	var n := PackedFloat64Array([nv.x, nv.y, nv.z])
	var base_vec: Vector3 = g.get("base_vector", Vector3.ZERO)
	var lo: float = g["min_offset"]
	var hi: float = g["max_offset"]
	var surf: Dictionary = g.get("surface", {})
	var use_surface: bool = explicit_mode and not surf.is_empty()
	if use_surface:
		for p in pieces:
			var signs := _explicit_signs(p)
			if signs[grip_index] == 0:
				return false
		return true
	var check_lo := lo > -FAR * 0.5
	var check_hi := hi < FAR * 0.5
	for p in pieces:
		var m: PackedFloat64Array = p["rot"]
		var lo_pos := false
		var lo_neg := false
		var hi_pos := false
		var hi_neg := false
		for v: Vector3 in p["base_vertices"]:
			var w := _piece_world_vertex(p, v)
			var d := w - base_vec
			var s := n[0] * d.x + n[1] * d.y + n[2] * d.z
			if check_lo:
				if s > lo + ALIGN_EPS:
					lo_pos = true
				elif s < lo - ALIGN_EPS:
					lo_neg = true
			if check_hi:
				if s > hi + ALIGN_EPS:
					hi_pos = true
				elif s < hi - ALIGN_EPS:
					hi_neg = true
			if (lo_pos and lo_neg) or (hi_pos and hi_neg):
				return false
	return true


func _bandage_crosses_grip(grip_index: int) -> bool:
	var has_bandage := false
	var group_sizes: Dictionary = {}
	for p in pieces:
		var bid := int(p.get("bandage_id", -1))
		if bid >= 0:
			has_bandage = true
			group_sizes[bid] = int(group_sizes.get(bid, 0)) + 1
	if not has_bandage:
		return false
	var raw_set: Dictionary = {}
	var gid := int(grip_connect.get(grip_index, -1))
	if gid >= 0 and gid < connect_groups.size():
		for gi in connect_groups[gid]:
			for pi in _compute_single_move(int(gi))["pieces"]:
				raw_set[int(pi)] = true
	else:
		for pi in _compute_single_move(grip_index)["pieces"]:
			raw_set[int(pi)] = true
	var in_group: Dictionary = {}
	for i in raw_set.keys():
		var bid := int(pieces[i].get("bandage_id", -1))
		if bid >= 0:
			in_group[bid] = int(in_group.get(bid, 0)) + 1
	for bid in in_group.keys():
		if int(in_group[bid]) > 0 and int(in_group[bid]) < int(group_sizes[bid]):
			return true
	return false


func apply_rotation(axis: Vector3, angle: float, piece_indices: Array,
		grip_indices: Array, pivot: Vector3 = Vector3.ZERO) -> void:
	if angle == 0.0:
		return
	var r := _rot_matrix(axis, angle)
	for i in piece_indices:
		var p: Dictionary = pieces[i]
		var old_pos: Vector3 = p.get("pos", Vector3.ZERO)
		p["pos"] = _transform_point(r, old_pos - pivot) + pivot
		p["rot"] = _mat_mul(r, p["rot"])
		p["basis"] = _to_basis(p["rot"])
	for i in grip_indices:
		var g: Dictionary = grips[i]
		g["rot"] = _mat_mul(r, g["rot"])
		g["basis"] = _to_basis(g["rot"])


func do_move(grip_index: int, direction: float) -> void:
	var plan := plan_step(grip_index, direction)
	var mv := compute_move(grip_index)
	apply_rotation(mv["axis"], plan["delta"], mv["pieces"], mv["grips"],
			mv.get("pivot", Vector3.ZERO))
	var before := float(grips[grip_index]["angle"])
	commit_grip_angle(grip_index, plan["target_angle"])
	rotate_axes_with_layer(grip_index, float(grips[grip_index]["angle"]) - before)
	orthonormalize()


# TurnAxesWithLayer：如果本次转动的层等于绑定层，整个轴系一起转。
func rotate_axes_with_layer(grip_index: int, angle: float) -> void:
	if absf(angle) < 1e-9:
		return
	var g: Dictionary = grips[grip_index]
	var surf = g.get("surface", {})
	if surf is Dictionary and not surf.is_empty():
		# 曲面轴由 Side 决定转动侧，TurnAxesWithLayer 对它无效。
		return
	var locked_layer := int(g.get("axes_with_layer", -1))
	if locked_layer < 0 or int(g.get("layer", -1)) != locked_layer:
		return
	var group := int(g.get("axes_group", -1))
	var axis := grip_world_axis(grip_index)
	var r := _rot_matrix(axis, angle)
	for h in grips:
		if int(h.get("axes_group", -1)) != group:
			continue
		h["rot"] = _mat_mul(r, h["rot"])
		h["basis"] = _to_basis(h["rot"])


func orthonormalize() -> void:
	for p in pieces:
		p["rot"] = _orthonormalize(p["rot"])
		p["basis"] = _to_basis(p["rot"])
	for g in grips:
		g["rot"] = _orthonormalize(g["rot"])
		g["basis"] = _to_basis(g["rot"])


# Gram-Schmidt(64 位)，保证姿态矩阵是纯旋转，防止长序列转动后出现缩放/剪切。
static func _orthonormalize(m: PackedFloat64Array) -> PackedFloat64Array:
	var r0x := m[0]
	var r0y := m[1]
	var r0z := m[2]
	var l0 := sqrt(r0x * r0x + r0y * r0y + r0z * r0z)
	if l0 < 1e-12:
		return PackedFloat64Array(IDENTITY_MAT)
	r0x /= l0
	r0y /= l0
	r0z /= l0

	var r1x := m[3]
	var r1y := m[4]
	var r1z := m[5]
	var dot := r1x * r0x + r1y * r0y + r1z * r0z
	r1x -= dot * r0x
	r1y -= dot * r0y
	r1z -= dot * r0z
	var l1 := sqrt(r1x * r1x + r1y * r1y + r1z * r1z)
	if l1 < 1e-12:
		return PackedFloat64Array(IDENTITY_MAT)
	r1x /= l1
	r1y /= l1
	r1z /= l1

	# 第三行用叉积生成，保证右手系
	var r2x := r0y * r1z - r0z * r1y
	var r2y := r0z * r1x - r0x * r1z
	var r2z := r0x * r1y - r0y * r1x
	return PackedFloat64Array([
		r0x, r0y, r0z,
		r1x, r1y, r1z,
		r2x, r2y, r2z,
	])


func reset() -> void:
	for p in pieces:
		p["rot"] = PackedFloat64Array(IDENTITY_MAT)
		p["pos"] = Vector3.ZERO
		p["basis"] = Basis.IDENTITY
	for g in grips:
		g["rot"] = PackedFloat64Array(IDENTITY_MAT)
		g["basis"] = Basis.IDENTITY
		g["angle"] = 0.0


# <RemoveGrayParts/>：删除没有任何彩色面的块(例如内部全灰芯块)。
func filter_gray_pieces() -> void:
	var kept: Array = []
	for p in pieces:
		var colored := false
		for f in p["base_faces"]:
			var col = f.get("color", null)
			if col is Color:
				var c: Color = col
				if not (absf(c.r - 0.5) < 0.01 and absf(c.g - 0.5) < 0.01 \
						and absf(c.b - 0.5) < 0.01):
					colored = true
					break
		if colored:
			kept.append(p)
	pieces = kept


# 撤销/重做用：只保存会随转动改变的动态状态，几何/切割不复制。
func snapshot_state() -> Dictionary:
	var ps: Array = []
	for p in pieces:
		ps.append({
			"rot": (p["rot"] as PackedFloat64Array).duplicate(),
			"pos": p.get("pos", Vector3.ZERO),
		})
	var gs: Array = []
	for g in grips:
		gs.append({
			"rot": (g["rot"] as PackedFloat64Array).duplicate(),
			"angle": float(g.get("angle", 0.0)),
		})
	return {"pieces": ps, "grips": gs}


func restore_state(state: Dictionary) -> void:
	var ps: Array = state.get("pieces", [])
	for i in mini(ps.size(), pieces.size()):
		var p: Dictionary = pieces[i]
		var s: Dictionary = ps[i]
		p["rot"] = (s["rot"] as PackedFloat64Array).duplicate()
		p["pos"] = s.get("pos", Vector3.ZERO)
		p["basis"] = _to_basis(p["rot"])
		# 位置/角度已恢复，旧的曲面侧别缓存必须失效。
		p["sign_hash"] = -1
		p["sign_one_cache"] = {}
	var gs: Array = state.get("grips", [])
	for i in mini(gs.size(), grips.size()):
		var g: Dictionary = grips[i]
		var sg: Dictionary = gs[i]
		g["rot"] = (sg["rot"] as PackedFloat64Array).duplicate()
		g["basis"] = _to_basis(g["rot"])
		g["angle"] = float(sg.get("angle", 0.0))


func scramble(count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var done := 0
	var guard := 0
	while done < count and guard < count * 30:
		guard += 1
		var gi := rng.randi_range(0, grips.size() - 1)
		# 只转动"对齐"(可转)的轴，避免非法切割
		if not is_grip_aligned(gi):
			continue
		# 每次随机顺时针/逆时针转到下一个吸附角
		var direction := 1.0 if rng.randf() < 0.5 else -1.0
		do_move(gi, direction)
		done += 1
