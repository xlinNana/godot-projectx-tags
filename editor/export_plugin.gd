@tool
extends EditorExportPlugin
## Godot excludes JSON by default; include the catalog without manual filters.

const Catalog = preload("res://addons/projectx_tags/catalog.gd")


func _get_name() -> String:
	return "ProjectXTagCatalog"


func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	# Runtime integration loads this optional script dynamically, so an export
	# limited to selected scene dependencies must include its source explicitly.
	const catalog_script := "res://addons/projectx_tags/catalog.gd"
	add_file(catalog_script, FileAccess.get_file_as_bytes(catalog_script), false)
	if FileAccess.file_exists(Catalog.DATA_PATH):
		add_file(Catalog.DATA_PATH, FileAccess.get_file_as_bytes(Catalog.DATA_PATH), false)
