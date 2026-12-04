@tool
extends RefCounted
## Optional, project-wide tag definitions. References store IDs, never display names.

const DATA_PATH := "res://data/projectx_tags.json"
const FORMAT_VERSION := 1
const LogBridge = preload("res://addons/projectx_tags/px_log_bridge.gd")
static var storage_path: String = DATA_PATH
static var _loaded_path: String = ""
static var _tags: Array[Dictionary] = []
static var _loaded: bool = false
static var _valid: bool = true
static var _modified: int = -1
static var _last_error: String = ""


static func get_tags() -> Array[Dictionary]:
	if not _load_catalog(): return []
	return _tags.duplicate(true)


static func get_tag_name(id: StringName) -> StringName:
	if not _load_catalog(): return &""
	for tag in _tags:
		if tag.id == String(id): return StringName(tag.name)
	return &""


static func has_tag(id: StringName) -> bool:
	return not get_tag_name(id).is_empty()


static func get_last_error() -> String:
	return _last_error


static func reload_catalog() -> bool:
	_loaded = false
	return _load_catalog()


static func add_tag(name: String) -> String:
	if not _load_catalog(): return ""
	name = name.strip_edges()
	if not _check_name(name): return ""
	var id := _new_id(name)
	if id.is_empty(): return ""
	var proposed := _tags.duplicate(true)
	proposed.append({"id": id, "name": name})
	return id if _save(proposed) else ""


static func rename_tag(id: StringName, name: String) -> bool:
	if not _load_catalog(): return false
	name = name.strip_edges()
	if not _check_name(name, id): return false
	var proposed := _tags.duplicate(true)
	for tag in proposed:
		if tag.id != String(id): continue
		tag.name = name
		return _save(proposed)
	_last_error = "Tag 已不存在，请刷新列表。"
	return false


static func remove_tag(id: StringName) -> bool:
	if not _load_catalog(): return false
	var proposed := _tags.duplicate(true)
	for index in range(proposed.size()):
		if proposed[index].id != String(id): continue
		proposed.remove_at(index)
		return _save(proposed)
	_last_error = "Tag 已不存在，请刷新列表。"
	return false


## Used by the manager's undo/redo. IDs are restored with their definitions.
static func restore(tags: Array) -> bool:
	if not _load_catalog(): return false
	var proposed: Array[Dictionary] = []
	for tag in tags:
		if not tag is Dictionary:
			_last_error = "Tag 数据无效。"
			return false
		proposed.append(tag.duplicate(true))
	if not _validate(proposed): return false
	return _save(proposed)


static func _check_name(name: String, ignored_id: StringName = &"") -> bool:
	if name.is_empty():
		_last_error = "请输入 Tag 名称。"
		return false
	if name.contains("\n") or name.contains("\r") or name.contains("\t"):
		_last_error = "Tag 名称不能包含换行或制表符。"
		return false
	for tag in _tags:
		if tag.id == name:
			_last_error = "Tag 名称不能使用已有的 Tag ID。"
			return false
		if tag.id != String(ignored_id) and tag.name == name:
			_last_error = "已存在同名 Tag：%s" % name
			return false
	return true


static func _new_id(name: String) -> String:
	var reserved := {}
	reserved[name] = true
	for tag in _tags:
		reserved[tag.id] = true
		reserved[tag.name] = true
	for _attempt in range(32):
		var random := Crypto.new().generate_random_bytes(16)
		if random.size() != 16: break
		var id := "tag_" + random.hex_encode()
		if not reserved.has(id): return id
	_last_error = "无法生成唯一的 Tag ID，请重试。"
	return ""


static func _load_catalog() -> bool:
	var exists := FileAccess.file_exists(storage_path)
	var modified := int(FileAccess.get_modified_time(storage_path)) if exists else 0
	if _loaded and _loaded_path == storage_path and _modified == modified: return _valid
	_loaded = true
	_loaded_path = storage_path
	_modified = modified
	_last_error = ""
	_valid = true
	_tags.clear()
	if not exists: return true
	var file := FileAccess.open(storage_path, FileAccess.READ)
	if file == null:
		_last_error = "无法读取 Tag 数据：%s" % error_string(FileAccess.get_open_error())
		_valid = false
		return false
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		_last_error = "Tag 数据解析失败（第 %d 行）：%s" % [json.get_error_line(), json.get_error_message()]
		_valid = false
		return false
	var data: Variant = json.data
	if not data is Dictionary:
		_last_error = "Tag 数据格式或版本不受支持。"
		_valid = false
		return false
	var version: Variant = data.get("version")
	if typeof(version) not in [TYPE_INT, TYPE_FLOAT] or float(version) != float(FORMAT_VERSION) or not data.get("tags") is Array:
		_last_error = "Tag 数据格式或版本不受支持。"
		_valid = false
		return false
	var proposed: Array[Dictionary] = []
	for tag in data.tags:
		if not tag is Dictionary:
			_last_error = "Tag 数据包含无效条目。"
			_valid = false
			return false
		proposed.append(tag)
	_valid = _validate(proposed)
	if _valid: _tags = proposed
	return _valid


static func _validate(tags: Array[Dictionary]) -> bool:
	var ids := {}
	var names := {}
	for tag in tags:
		if not tag.get("id") is String or not tag.get("name") is String:
			_last_error = "Tag ID 和名称必须是文本。"
			return false
		var id: String = tag.id
		var name: String = tag.name
		if id.is_empty() or name.strip_edges().is_empty() or name != name.strip_edges() or name.contains("\n") or name.contains("\r") or name.contains("\t"):
			_last_error = "Tag ID 或名称无效。"
			return false
		if ids.has(id) or names.has(name):
			_last_error = "Tag 数据包含重复的 ID 或名称。"
			return false
		ids[id] = true
		names[name] = true
	for id in ids:
		if names.has(id):
			_last_error = "Tag 名称不能与 Tag ID 相同。"
			return false
	return true


static func _save(tags: Array[Dictionary]) -> bool:
	_last_error = ""
	if not _validate(tags): return false
	var directory := ProjectSettings.globalize_path(storage_path.get_base_dir())
	var err := DirAccess.make_dir_recursive_absolute(directory)
	if err != OK:
		_last_error = "无法创建 Tag 数据目录：%s" % error_string(err)
		LogBridge.error("Catalog", "TAG_DIR_CREATE_FAILED", _last_error, {"storage_path": storage_path})
		return false
	var temporary := storage_path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		_last_error = "无法保存 Tag 数据：%s" % error_string(FileAccess.get_open_error())
		LogBridge.error("Catalog", "TAG_FILE_OPEN_FAILED", _last_error, {"storage_path": storage_path})
		return false
	file.store_string(JSON.stringify({"version": FORMAT_VERSION, "tags": tags}, "\t") + "\n")
	file.flush()
	err = file.get_error()
	file.close()
	if err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
		_last_error = "Tag 数据写入失败：%s" % error_string(err)
		LogBridge.error("Catalog", "TAG_FILE_WRITE_FAILED", _last_error, {"storage_path": storage_path})
		return false
	err = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(storage_path))
	if err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
		_last_error = "Tag 数据替换失败：%s" % error_string(err)
		LogBridge.error("Catalog", "TAG_FILE_REPLACE_FAILED", _last_error, {"storage_path": storage_path})
		return false
	_tags = tags.duplicate(true)
	_loaded = true
	_loaded_path = storage_path
	_valid = true
	_modified = int(FileAccess.get_modified_time(storage_path))
	return true
