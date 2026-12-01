@tool
extends EditorPlugin

const ManagerWindow = preload("res://addons/projectx_tags/editor/tag_manager.gd")
const TagExport = preload("res://addons/projectx_tags/editor/export_plugin.gd")
const MENU_NAME := "Tag 管理"
var _window: Window
var _exporter: EditorExportPlugin


func _enter_tree() -> void:
	Engine.set_meta(&"projectx_tags_enabled", true)
	Engine.set_meta(&"projectx_tags_open_manager", Callable(self, "open_manager"))
	add_tool_menu_item(MENU_NAME, open_manager)
	_exporter = TagExport.new()
	add_export_plugin(_exporter)
	_notify_editors()


func _exit_tree() -> void:
	remove_tool_menu_item(MENU_NAME)
	if _exporter != null:
		remove_export_plugin(_exporter)
		_exporter = null
	if is_instance_valid(_window):
		_window.hide()
		_window.queue_free()
	Engine.remove_meta(&"projectx_tags_enabled")
	Engine.remove_meta(&"projectx_tags_open_manager")
	_notify_editors()


func open_manager() -> void:
	if not is_instance_valid(_window):
		_window = ManagerWindow.new()
		_window.catalog_changed.connect(_notify_editors)
		EditorInterface.get_base_control().add_child(_window)
	_window.refresh()
	_window.popup_centered(Vector2i(680, 540))


func _notify_editors() -> void:
	for editor in get_tree().get_nodes_in_group("projectx_fsm_editor"):
		if editor.has_method("refresh_tag_catalog"): editor.call_deferred("refresh_tag_catalog")
