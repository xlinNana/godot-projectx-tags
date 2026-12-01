@tool
extends Window
## The catalog saves each change immediately. Undo history belongs to this window.

signal catalog_changed
const Catalog = preload("res://addons/projectx_tags/catalog.gd")
var _search: LineEdit
var _list: ItemList
var _name: LineEdit
var _id_label: Label
var _status: Label
var _rename: Button
var _delete: Button
var _undo_button: Button
var _redo_button: Button
var _confirmation: ConfirmationDialog
var _selected_id: String = ""
var _pending_delete: String = ""
var _visible_tags: Array[Dictionary] = []
var _undo_stack: Array[Dictionary] = []
var _redo_stack: Array[Dictionary] = []


func _ready() -> void:
	title = "Tag 管理"
	min_size = Vector2i(520, 420)
	close_requested.connect(hide)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		margin.add_theme_constant_override(edge, 14)
	add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	margin.add_child(body)
	var hint := Label.new()
	hint.text = "管理全游戏的 Tag；修改后自动保存，重命名保留原有引用。"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(hint)
	var toolbar := HBoxContainer.new()
	body.add_child(toolbar)
	_search = LineEdit.new()
	_search.name = "TagSearch"
	_search.placeholder_text = "搜索 Tag 名称"
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.text_changed.connect(func(_text: String): _refresh_list())
	toolbar.add_child(_search)
	var reload_button := Button.new()
	reload_button.text = "刷新"
	reload_button.pressed.connect(refresh)
	toolbar.add_child(reload_button)
	_list = ItemList.new()
	_list.name = "TagList"
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.custom_minimum_size.y = 150
	_list.item_selected.connect(_select_tag)
	_list.item_activated.connect(func(_index: int): _name.grab_focus(); _name.select_all())
	body.add_child(_list)
	_id_label = Label.new()
	_id_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_id_label.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(_id_label)
	var edit_row := HBoxContainer.new()
	body.add_child(edit_row)
	_name = LineEdit.new()
	_name.name = "TagName"
	_name.placeholder_text = "输入 Tag 名称"
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.text_submitted.connect(func(_text: String): _rename_selected() if not _selected_id.is_empty() else _add_tag())
	edit_row.add_child(_name)
	var add_button := Button.new()
	add_button.name = "AddTag"
	add_button.text = "新增"
	add_button.pressed.connect(_add_tag)
	edit_row.add_child(add_button)
	_rename = Button.new()
	_rename.name = "RenameTag"
	_rename.text = "重命名"
	_rename.pressed.connect(_rename_selected)
	edit_row.add_child(_rename)
	_delete = Button.new()
	_delete.name = "DeleteTag"
	_delete.text = "删除"
	_delete.pressed.connect(_ask_delete)
	edit_row.add_child(_delete)
	var history_row := HBoxContainer.new()
	body.add_child(history_row)
	_undo_button = Button.new()
	_undo_button.name = "UndoTag"
	_undo_button.text = "撤销"
	_undo_button.tooltip_text = "Ctrl+Z（文本输入框内优先撤销文字）"
	_undo_button.pressed.connect(_undo)
	history_row.add_child(_undo_button)
	_redo_button = Button.new()
	_redo_button.name = "RedoTag"
	_redo_button.text = "重做"
	_redo_button.tooltip_text = "Ctrl+Shift+Z / Ctrl+Y"
	_redo_button.pressed.connect(_redo)
	history_row.add_child(_redo_button)
	_status = Label.new()
	_status.name = "TagStatus"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history_row.add_child(_status)
	_confirmation = ConfirmationDialog.new()
	_confirmation.name = "DeleteTagConfirmation"
	_confirmation.title = "删除 Tag"
	_confirmation.confirmed.connect(_delete_selected)
	add_child(_confirmation)
	refresh()


func refresh() -> void:
	if _list == null: return
	Catalog.reload_catalog()
	_refresh_list()
	_status.text = Catalog.get_last_error()
	catalog_changed.emit()


func _refresh_list() -> void:
	_list.clear()
	_visible_tags.clear()
	var query := _search.text.strip_edges()
	for tag in Catalog.get_tags():
		if not query.is_empty() and not String(tag.name).containsn(query): continue
		_visible_tags.append(tag)
	_visible_tags.sort_custom(func(first: Dictionary, second: Dictionary): return String(first.name).naturalnocasecmp_to(second.name) < 0)
	var selected_index := -1
	for tag in _visible_tags:
		var index := _list.add_item(tag.name)
		_list.set_item_tooltip(index, "ID: " + tag.id)
		if tag.id == _selected_id: selected_index = index
	if selected_index >= 0:
		_list.select(selected_index)
		_select_tag(selected_index)
	else:
		_selected_id = ""
		_id_label.text = "暂无 Tag，请输入名称后点击新增。" if Catalog.get_tags().is_empty() else "选择一个 Tag 以重命名或删除。"
		_id_label.tooltip_text = ""
	_rename.disabled = _selected_id.is_empty()
	_delete.disabled = _selected_id.is_empty()
	_undo_button.disabled = _undo_stack.is_empty()
	_redo_button.disabled = _redo_stack.is_empty()


func _select_tag(index: int) -> void:
	if index < 0 or index >= _visible_tags.size(): return
	var tag := _visible_tags[index]
	_selected_id = tag.id
	_name.text = tag.name
	_id_label.text = "ID: " + tag.id
	_id_label.tooltip_text = _id_label.text
	_rename.disabled = false
	_delete.disabled = false


func _add_tag() -> void:
	var before := Catalog.get_tags()
	var id := Catalog.add_tag(_name.text)
	if id.is_empty():
		_status.text = Catalog.get_last_error()
		return
	_selected_id = id
	_search.clear()
	_record_change(before, "已新增 Tag。")


func _rename_selected() -> void:
	if _selected_id.is_empty(): return
	if _name.text.strip_edges() == String(Catalog.get_tag_name(StringName(_selected_id))): return
	var before := Catalog.get_tags()
	if not Catalog.rename_tag(StringName(_selected_id), _name.text):
		_status.text = Catalog.get_last_error()
		return
	_record_change(before, "已重命名，现有引用保持有效。")


func _ask_delete() -> void:
	if _selected_id.is_empty(): return
	_pending_delete = _selected_id
	_confirmation.dialog_text = "删除「%s」？\n已有 Tag 轨道中的该引用将显示失效，需要重新选择。\n可以在此窗口撤销删除。" % Catalog.get_tag_name(StringName(_pending_delete))
	_confirmation.popup_centered()


func _delete_selected() -> void:
	if _pending_delete.is_empty(): return
	var before := Catalog.get_tags()
	if not Catalog.remove_tag(StringName(_pending_delete)):
		_status.text = Catalog.get_last_error()
		return
	_pending_delete = ""
	_selected_id = ""
	_name.clear()
	_record_change(before, "已删除 Tag；现有引用需要重新选择。")


func _record_change(before: Array[Dictionary], message: String) -> void:
	_undo_stack.append({"before": before, "after": Catalog.get_tags()})
	_redo_stack.clear()
	_refresh_list()
	_status.text = message
	catalog_changed.emit()


func _undo() -> void:
	if _undo_stack.is_empty(): return
	var change := _undo_stack.back()
	if not _restore(change.before, change.after): return
	_undo_stack.pop_back()
	_redo_stack.append(change)
	_refresh_list()
	_status.text = "已撤销并保存。"
	catalog_changed.emit()


func _redo() -> void:
	if _redo_stack.is_empty(): return
	var change := _redo_stack.back()
	if not _restore(change.after, change.before): return
	_redo_stack.pop_back()
	_undo_stack.append(change)
	_refresh_list()
	_status.text = "已重做并保存。"
	catalog_changed.emit()


func _restore(target: Array, expected: Array) -> bool:
	Catalog.reload_catalog()
	if Catalog.get_tags() != expected:
		_status.text = "Tag 数据已在其他位置修改，请刷新后继续；撤销未覆盖外部修改。"
		return false
	if not Catalog.restore(target):
		_status.text = Catalog.get_last_error()
		return false
	return true


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or not event.is_command_or_control_pressed(): return
	# Native text undo must remain local to the input field.
	if gui_get_focus_owner() is LineEdit: return
	if event.keycode == KEY_Z:
		if event.shift_pressed: _redo()
		else: _undo()
		set_input_as_handled()
	elif event.keycode == KEY_Y:
		_redo()
		set_input_as_handled()
