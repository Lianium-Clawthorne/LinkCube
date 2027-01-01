extends RefCounted

## XML puzzle definition loader.
##   res://C/Program Files/   source XML
##   Puzzles/                unzipped XML
##   OrderCache.txt          list order

const PuzzleXML = preload("res://scripts/puzzle_xml.gd")

static var XML_DIR := "res://C/Program Files"
static var LOCAL_DIR := "res://C/User/Administrator/AppData/Local"
static var PUZZLE_DIR := "res://C/User/Administrator/AppData/Local/Puzzles"
static var ORDER_FILE := "res://C/User/Administrator/AppData/Local/OrderCache.txt"
static var SHARED_DIR := "res://C/User/Administrator/Downloads"
static var DESKTOP_DIR := "res://C/User/Administrator/Desktop"
const FAR := 1e30


static func configure_storage(data_root: String) -> void:
	XML_DIR = data_root + "/Program Files"
	LOCAL_DIR = data_root + "/User/Administrator/AppData/Local"
	PUZZLE_DIR = LOCAL_DIR + "/Puzzles"
	ORDER_FILE = LOCAL_DIR + "/OrderCache.txt"
	SHARED_DIR = data_root + "/User/Administrator/Downloads"
	DESKTOP_DIR = data_root + "/User/Administrator/Desktop"


static func all() -> Array:
	if not DirAccess.dir_exists_absolute(XML_DIR):
		DirAccess.make_dir_recursive_absolute(XML_DIR)
	DirAccess.make_dir_recursive_absolute(SHARED_DIR)

	var records: Array = []
	_scan_xml(XML_DIR, "", records)
	_scan_unzipped(PUZZLE_DIR, records)
	_sort_records(records)

	# stem -> unzipped standard XML record
	var unzipped := {}
	for rec in records:
		if rec.get("unzipped", false):
			var key := _stem(str(rec["base"])).to_lower()
			if not unzipped.has(key):
				unzipped[key] = {}
			unzipped[key]["xml"] = rec

	var out: Array = []
	var seen := {}
	var used_unzipped := {}
	var handled_sources := {}

	# 1. OrderCache order first. Prefer an unzipped file with the same stem.
	for file_name in _ordered_names():
		var rec := _resolve_record(file_name, records)
		if rec.is_empty() or seen.has(rec["path"]):
			continue
		var chosen := _chosen_record(rec, unzipped)
		handled_sources[rec["path"]] = true
		var def := _load_record(chosen)
		if def.get("source_only", false):
			push_warning("PuzzleDefinitions: source-only file, use Generic Import: " + str(chosen["path"]))
			seen[rec["path"]] = true
			continue
		if not def.is_empty():
			out.append(def)
			seen[rec["path"]] = true
			seen[chosen["path"]] = true
			if chosen["path"] != rec["path"]:
				used_unzipped[chosen["path"]] = true

	# 2. Append remaining unzipped files sorted by path.
	for rec in records:
		if seen.has(rec["path"]) or used_unzipped.has(rec["path"]):
			continue
		if rec.get("unzipped", false):
			var udef := _load_record(rec)
			if not udef.is_empty():
				out.append(udef)
				seen[rec["path"]] = true
			continue
		if handled_sources.has(rec["path"]):
			continue
		var chosen := _chosen_record(rec, unzipped)
		if seen.has(chosen["path"]):
			seen[rec["path"]] = true
			continue
		var def := _load_record(chosen)
		if def.get("source_only", false):
			push_warning("PuzzleDefinitions: source-only file, use Generic Import: " + str(chosen["path"]))
			seen[rec["path"]] = true
			continue
		if not def.is_empty():
			out.append(def)
			seen[rec["path"]] = true
			seen[chosen["path"]] = true
			if chosen["path"] != rec["path"]:
				used_unzipped[chosen["path"]] = true

	# 3. 拖入窗口加载的魔方单独保存在 Downloads 目录，追加在自带魔方之后。
	#    它们单独配对展开文件，不参与自带 Program Files / Puzzles 的匹配。
	var shared_records: Array = []
	_scan_xml(SHARED_DIR, "", shared_records)
	_scan_unzipped(SHARED_DIR, shared_records)
	_sort_records(shared_records)
	var shared_unzipped := {}
	for rec in shared_records:
		if rec.get("unzipped", false):
			shared_unzipped[_stem(str(rec["base"])).to_lower()] = {"xml": rec}
	var shared_seen := {}
	for rec in shared_records:
		if rec.get("unzipped", false):
			continue
		var schosen := _chosen_record(rec, shared_unzipped)
		var sdef := _load_record(schosen)
		if sdef.get("source_only", false):
			push_warning("PuzzleDefinitions: source-only dropped file: " + str(schosen["path"]))
			shared_seen[rec["path"]] = true
			continue
		if not sdef.is_empty():
			out.append(sdef)
			shared_seen[rec["path"]] = true
			shared_seen[schosen["path"]] = true
	for rec in shared_records:
		if not rec.get("unzipped", false) or shared_seen.has(rec["path"]):
			continue
		var sudef := _load_record(rec)
		if not sudef.is_empty():
			out.append(sudef)
			shared_seen[rec["path"]] = true

	if out.is_empty():
		push_warning("PuzzleDefinitions: no loadable XML in " + XML_DIR + " / " + PUZZLE_DIR)
	return out


static func output_dir_for_source(src: String) -> String:
	if src.begins_with(SHARED_DIR + "/"):
		return SHARED_DIR
	return PUZZLE_DIR


static func source_records() -> Array:
	var records: Array = []
	_scan_xml(XML_DIR, "", records)
	var out: Array = []
	for rec in records:
		var kind := str(rec.get("kind", ""))
		if kind == "xml_source":
			out.append(rec)
	_sort_records(out)
	return out


static func all_source_records() -> Array:
	var records: Array = []
	_scan_xml(XML_DIR, "", records)
	_scan_xml(SHARED_DIR, "", records)
	var out: Array = []
	for rec in records:
		if str(rec.get("kind", "")) == "xml_source":
			out.append(rec)
	_sort_records(out)
	return out


static func _ordered_names() -> Array:
	var names: Array = []
	if not FileAccess.file_exists(ORDER_FILE):
		return names
	var text := FileAccess.get_file_as_string(ORDER_FILE)
	for line in text.split("\n"):
		var n := line.strip_edges().replace("\\", "/")
		if n.is_empty() or n.begins_with("#"):
			continue
		names.append(n)
	return names


static func _scan_xml(dir: String, rel: String, out: Array) -> void:
	var da := DirAccess.open(dir)
	if da == null:
		return
	da.list_dir_begin()
	var name := da.get_next()
	while name != "":
		if name.begins_with("."):
			name = da.get_next()
			continue
		var full := dir + "/" + name
		var r := (rel + "/" + name) if not rel.is_empty() else name
		if da.current_is_dir():
			# Figures/ 是几何体资源目录，不是可加载的魔方。
			if name.to_lower() != "figures":
				_scan_xml(full, r, out)
		elif name.to_lower().ends_with(".xml"):
			var lower := name.to_lower()
			if lower.ends_with(".lcube.xml") or lower.ends_with(".lcube.unzipped.xml"):
				name = da.get_next()
				continue
			var unz := lower.ends_with(".unzipped.xml")
			out.append({
				"path": full,
				"rel": r.replace("\\", "/"),
				"base": name,
				"format": "xml",
				"kind": "xml_unzipped" if unz else "xml_source",
				"unzipped": unz,
			})
		name = da.get_next()
	da.list_dir_end()


static func _scan_unzipped(dir: String, out: Array) -> void:
	var xml_names := {}
	for name in DirAccess.get_files_at(dir):
		var lower := name.to_lower()
		if lower.ends_with(".unzipped.xml"):
			xml_names[lower] = true
			out.append({
				"path": dir + "/" + name,
				"rel": name,
				"base": name,
				"format": "xml",
				"kind": "xml_unzipped",
				"unzipped": true,
			})
	for name in DirAccess.get_files_at(dir):
		var lower := name.to_lower()
		if not lower.ends_with(".unzipped.xml.lcub"):
			continue
		var xml_name := name.substr(0, name.length() - 5)
		if xml_names.has(xml_name.to_lower()):
			continue
		out.append({
			"path": dir + "/" + xml_name,
			"rel": xml_name,
			"base": xml_name,
			"format": "xml",
			"kind": "xml_unzipped",
			"unzipped": true,
			"cache_only": true,
		})
	# Geometry-builder previews live in Puzzles only until the user confirms
	# import. They are normal source XML records, not generated .unzipped.xml.
	for name in DirAccess.get_files_at(dir):
		var lower := name.to_lower()
		if lower.begins_with("_geometry_preview_") and lower.ends_with(".xml") \
				and not lower.ends_with(".unzipped.xml"):
			out.append({
				"path": dir + "/" + name,
				"rel": name,
				"base": name,
				"format": "xml",
				"kind": "xml_source",
				"unzipped": false,
			})


static func _stem(name: String) -> String:
	var lower := name.to_lower()
	for suffix in [".unzipped.xml", ".xml"]:
		if lower.ends_with(suffix):
			return name.substr(0, name.length() - suffix.length())
	return name.get_basename()


static func _record_mtime(rec: Dictionary) -> int:
	var p := str(rec.get("path", ""))
	var m := FileAccess.get_modified_time(p) if FileAccess.file_exists(p) else 0
	if rec.get("unzipped", false) and FileAccess.file_exists(p + ".Lcub"):
		m = maxi(m, FileAccess.get_modified_time(p + ".Lcub"))
	return m


static func _chosen_record(rec: Dictionary, unzipped: Dictionary) -> Dictionary:
	if rec.get("unzipped", false):
		return rec
	var fmt := str(rec.get("format", ""))
	if fmt != "xml":
		return rec
	var key := _stem(str(rec["base"])).to_lower()
	var bucket = unzipped.get(key, {})
	var u = bucket.get(fmt, {})
	if u.is_empty():
		return rec
	# Use the source if it is newer than the unzipped XML or its .Lcub cache.
	if _record_mtime(rec) > _record_mtime(u):
		return rec
	return u


static func _sort_records(records: Array) -> void:
	for i in range(1, records.size()):
		var j := i
		while j > 0 and str(records[j]["path"]).to_lower() < str(records[j - 1]["path"]).to_lower():
			var tmp = records[j]
			records[j] = records[j - 1]
			records[j - 1] = tmp
			j -= 1


static func _resolve_record(name: String, records: Array) -> Dictionary:
	var want := name.replace("\\", "/").strip_edges()
	var base := want.get_file()
	var candidates: Array = [want]
	if not want.to_lower().ends_with(".xml"):
		candidates.append(want + ".xml")
	for c in candidates:
		for rec in records:
			if str(rec["rel"]).to_lower() == str(c).to_lower():
				return rec
	for c in candidates:
		for rec in records:
			if str(rec["base"]).to_lower() == str(c).get_file().to_lower():
				return rec
	for rec in records:
		if str(rec["base"]).to_lower() == base.to_lower():
			return rec
	return {}


static func _load_record(rec: Dictionary) -> Dictionary:
	var path := str(rec["path"])
	var lower := path.to_lower()
	if lower.ends_with(".lcube.xml") or lower.ends_with(".lcube.unzipped.xml"):
		return {}
	var is_xml_unzipped := lower.ends_with(".unzipped.xml")
	var is_xml_source := lower.ends_with(".xml") and not is_xml_unzipped
	var cache_path := path + ".Lcub"
	var xml_exists := FileAccess.file_exists(path)
	var cache_exists := FileAccess.file_exists(cache_path)
	if not xml_exists and not (is_xml_unzipped and cache_exists):
		push_warning("PuzzleDefinitions: file not found: " + path)
		return {}

	# Generated unzipped models live only in the .Lcub cache. Legacy unzipped
	# XML files are still readable, especially files imported or exported by
	# the user.
	if is_xml_unzipped and cache_exists and (not xml_exists \
			or FileAccess.get_modified_time(cache_path) >= FileAccess.get_modified_time(path)):
		var cf := FileAccess.open(cache_path, FileAccess.READ)
		if cf != null:
			var cached = cf.get_var(true)
			if cached is Dictionary and not cached.is_empty():
				cached["source"] = path
				cached["unzipped"] = true
				return cached

	if not xml_exists:
		push_warning("PuzzleDefinitions: file not found: " + path)
		return {}
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("PuzzleDefinitions: cannot read " + path)
		return {}

	var def := {}
	if is_xml_unzipped or is_xml_source:
		def = PuzzleXML.parse(text)
		if is_xml_unzipped and not def.is_empty():
			var cf2 := FileAccess.open(cache_path, FileAccess.WRITE)
			if cf2 != null:
				cf2.store_var(def, true)
				cf2.close()
	if def.is_empty():
		return {}
	def["source"] = path
	def["unzipped"] = is_xml_unzipped
	return def

