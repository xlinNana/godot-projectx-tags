@tool
extends EditorPlugin

const ManagerWindow = preload("res://addons/projectx_tags/editor/tag_manager.gd")
const TagExport = preload("res://addons/projectx_tags/editor/export_plugin.gd")
const MENU_NAME := "Tag 管理"
const DOCK_TAB_ID := "tool:tag_manager"
const DOCK_LAYOUT_ROLE := "tag_manager"
const DEFAULT_SIZE := Vector2i(680, 540)
const MIN_SIZE := Vector2i(520, 420)


class ManagerController extends RefCounted:
	var _window: Window
	var _dock_panel: Control
	var _dock_registered: bool = false
	var _on_catalog_changed: Callable
	var _host_provider: Callable


	func _init(on_catalog_changed: Callable = Callable(), host_provider: Callable = Callable()) -> void:
		_on_catalog_changed = on_catalog_changed
		_host_provider = host_provider


	func open_manager() -> void:
		var dock_manager: Object = _get_dock_manager()
		if dock_manager != null:
			teardown_standalone_window()
			if not is_instance_valid(_dock_panel):
				_dock_panel = ManagerWindow.create_panel()
				if _on_catalog_changed.is_valid():
					_dock_panel.catalog_changed.connect(_on_catalog_changed)
			var opened: Variant = dock_manager.open_external_panel({
				"tab_id": DOCK_TAB_ID,
				"layout_role": DOCK_LAYOUT_ROLE,
				"title": MENU_NAME,
				"tooltip": "ProjectX Tag 管理",
				"content": _dock_panel,
				"default_size": DEFAULT_SIZE,
				"min_size": MIN_SIZE,
				"closable": true,
				"apply_workspace_theme": true,
				"on_shortcut": Callable(_dock_panel, "handle_shortcut"),
				"on_before_reparent": Callable(_dock_panel, "prepare_for_reparent"),
				"on_after_reparent": Callable(_dock_panel, "after_reparent"),
				"on_closed": Callable(self, "_on_dock_panel_closed"),
			})
			if not (opened is bool and not opened):
				_dock_registered = true
				if is_instance_valid(_dock_panel):
					_dock_panel.refresh()
				return
		teardown_dock_panel()
		_open_standalone_window()


	func teardown() -> void:
		teardown_dock_panel()
		teardown_standalone_window()


	func teardown_dock_panel() -> void:
		var dock_manager: Variant = Engine.get_meta(&"projectx_dock_manager") if Engine.has_meta(&"projectx_dock_manager") else null
		if dock_manager != null and dock_manager is Object and is_instance_valid(dock_manager) and dock_manager.has_method("unregister_external_panel"):
			dock_manager.unregister_external_panel(DOCK_TAB_ID)
		_dock_registered = false
		if is_instance_valid(_dock_panel):
			if _dock_panel.has_method("dispose"):
				_dock_panel.dispose()
			var parent := _dock_panel.get_parent()
			if parent != null:
				parent.remove_child(_dock_panel)
			_dock_panel.free()
		_dock_panel = null


	func teardown_standalone_window() -> void:
		if is_instance_valid(_window):
			_window.hide()
			if _window.is_inside_tree():
				_window.queue_free()
			else:
				_window.free()
		_window = null


	func _get_dock_manager() -> Object:
		if not Engine.has_meta(&"projectx_dock_manager"):
			return null
		var dock_manager: Variant = Engine.get_meta(&"projectx_dock_manager")
		if dock_manager != null and dock_manager is Object and is_instance_valid(dock_manager) and dock_manager.has_method("open_external_panel"):
			return dock_manager
		return null


	func _open_standalone_window() -> void:
		if not is_instance_valid(_window):
			_window = ManagerWindow.new()
			if _on_catalog_changed.is_valid():
				_window.catalog_changed.connect(_on_catalog_changed)
			var host: Node = _host_provider.call() if _host_provider.is_valid() else null
			if host != null:
				host.add_child(_window)
		_window.refresh()
		_window.popup_centered(DEFAULT_SIZE)


	func _on_dock_panel_closed(_tab_id: String = "") -> void:
		_dock_registered = false


var _controller: ManagerController
var _exporter: EditorExportPlugin


func _enter_tree() -> void:
	_controller = ManagerController.new(Callable(self, "_notify_editors"), Callable(self, "_standalone_host_parent"))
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
	if _controller != null:
		_controller.teardown()
		_controller = null
	Engine.remove_meta(&"projectx_tags_enabled")
	Engine.remove_meta(&"projectx_tags_open_manager")
	_notify_editors()


func open_manager() -> void:
	if _controller == null:
		_controller = ManagerController.new(Callable(self, "_notify_editors"), Callable(self, "_standalone_host_parent"))
	_controller.open_manager()


func _on_dock_panel_closed(tab_id: String = "") -> void:
	if _controller != null:
		_controller._on_dock_panel_closed(tab_id)


func _standalone_host_parent() -> Node:
	if Engine.is_editor_hint():
		var base := EditorInterface.get_base_control()
		if base != null:
			return base
	return get_parent()


func _notify_editors() -> void:
	var tree := get_tree()
	if tree == null: return
	for editor in tree.get_nodes_in_group("projectx_fsm_editor"):
		if editor.has_method("refresh_tag_catalog"): editor.call_deferred("refresh_tag_catalog")
