@tool
extends Window
## Standalone fallback window wrapper and reusable dockable panel for ProjectX Tag management.
## The catalog saves each change immediately. Undo history belongs to the panel instance.
## Zero static dependencies on other ProjectX plugins; inherits WorkspaceTheme when docked
## and provides a self-contained Obsidian Studio dark theme when running standalone.

signal catalog_changed
const Catalog = preload("res://addons/projectx_tags/catalog.gd")

# Self-contained Obsidian Studio fallback tokens (used for standalone mode & subtle local badges).
const _COL_BG_DEEP := Color("11141a")
const _COL_BG := Color("181c24")
const _COL_SURFACE := Color("1f242f")
const _COL_SURFACE_ELEVATED := Color("262c3a")
const _COL_SURFACE_HOVER := Color("2e3647")
const _COL_INPUT_BG := Color("13171f")
const _COL_BORDER_SUBTLE := Color("262d3b")
const _COL_LINE := Color("303849")
const _COL_BORDER_STRONG := Color("434f66")
const _COL_TEXT := Color("e6ebf5")
const _COL_TEXT_SECONDARY := Color("b4bfd2")
const _COL_MUTED := Color("7c889e")
const _COL_ACCENT := Color("4ea1ff")
const _COL_ACCENT_GLOW := Color("70b8ff")
const _COL_SUCCESS := Color("3fd9a0")
const _COL_DANGER := Color("e0535f")
const _RADIUS_SM := 5
const _RADIUS_MD := 8


static func _make_box(bg: Color, border: Color = Color.TRANSPARENT, radius: int = _RADIUS_SM, pad: Vector2 = Vector2(8, 5), border_width: int = 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_width if border.a > 0.0 else 0)
	box.set_corner_radius_all(radius)
	box.content_margin_left = pad.x
	box.content_margin_right = pad.x
	box.content_margin_top = pad.y
	box.content_margin_bottom = pad.y
	return box


static func _build_standalone_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 13
	t.set_color("font_color", "Label", _COL_TEXT)
	t.set_font_size("font_size", "Label", 13)

	# TimelineTitle / TimelineMutedLabel variations matching Obsidian Studio
	t.set_type_variation(&"TimelineTitle", &"Label")
	t.set_color("font_color", &"TimelineTitle", _COL_TEXT)
	t.set_font_size("font_size", &"TimelineTitle", 15)

	t.set_type_variation(&"TimelineMutedLabel", &"Label")
	t.set_color("font_color", &"TimelineMutedLabel", _COL_MUTED)
	t.set_font_size("font_size", &"TimelineMutedLabel", 12)

	# Buttons (default, Primary, Quiet, Danger)
	var btn_normal := _make_box(_COL_SURFACE_ELEVATED, _COL_LINE, _RADIUS_SM, Vector2(10, 5))
	var btn_hover := _make_box(_COL_SURFACE_HOVER, _COL_BORDER_STRONG, _RADIUS_SM, Vector2(10, 5))
	var btn_pressed := _make_box(_COL_SURFACE, _COL_ACCENT, _RADIUS_SM, Vector2(10, 5))
	var btn_disabled := _make_box(Color(_COL_SURFACE, 0.55), Color(_COL_BORDER_SUBTLE, 0.7), _RADIUS_SM, Vector2(10, 5))
	var btn_focus := _make_box(Color.TRANSPARENT, _COL_ACCENT, _RADIUS_SM, Vector2(10, 5))
	t.set_stylebox("normal", "Button", btn_normal)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_pressed)
	t.set_stylebox("disabled", "Button", btn_disabled)
	t.set_stylebox("focus", "Button", btn_focus)
	t.set_color("font_color", "Button", _COL_TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(_COL_MUTED, 0.65))

	t.set_type_variation(&"TimelinePrimaryButton", &"Button")
	t.set_stylebox("normal", &"TimelinePrimaryButton", _make_box(_COL_ACCENT.darkened(0.18), _COL_ACCENT, _RADIUS_SM, Vector2(12, 5)))
	t.set_stylebox("hover", &"TimelinePrimaryButton", _make_box(_COL_ACCENT.darkened(0.05), _COL_ACCENT_GLOW, _RADIUS_SM, Vector2(12, 5)))
	t.set_stylebox("pressed", &"TimelinePrimaryButton", _make_box(_COL_ACCENT.darkened(0.28), _COL_ACCENT, _RADIUS_SM, Vector2(12, 5)))
	t.set_stylebox("disabled", &"TimelinePrimaryButton", btn_disabled)
	t.set_color("font_color", &"TimelinePrimaryButton", Color.WHITE)
	t.set_color("font_hover_color", &"TimelinePrimaryButton", Color.WHITE)

	t.set_type_variation(&"TimelineQuietButton", &"Button")
	t.set_stylebox("normal", &"TimelineQuietButton", _make_box(Color.TRANSPARENT, Color.TRANSPARENT, _RADIUS_SM, Vector2(8, 4)))
	t.set_stylebox("hover", &"TimelineQuietButton", _make_box(_COL_SURFACE_ELEVATED, _COL_BORDER_SUBTLE, _RADIUS_SM, Vector2(8, 4)))
	t.set_stylebox("pressed", &"TimelineQuietButton", _make_box(_COL_SURFACE_HOVER, _COL_LINE, _RADIUS_SM, Vector2(8, 4)))
	t.set_stylebox("disabled", &"TimelineQuietButton", _make_box(Color.TRANSPARENT, Color.TRANSPARENT, _RADIUS_SM, Vector2(8, 4)))
	t.set_color("font_color", &"TimelineQuietButton", _COL_TEXT_SECONDARY)
	t.set_color("font_hover_color", &"TimelineQuietButton", _COL_TEXT)
	t.set_color("font_disabled_color", &"TimelineQuietButton", Color(_COL_MUTED, 0.45))

	t.set_type_variation(&"DangerButton", &"Button")
	t.set_stylebox("normal", &"DangerButton", _make_box(Color(_COL_DANGER, 0.12), Color(_COL_DANGER, 0.35), _RADIUS_SM, Vector2(10, 5)))
	t.set_stylebox("hover", &"DangerButton", _make_box(Color(_COL_DANGER, 0.26), _COL_DANGER, _RADIUS_SM, Vector2(10, 5)))
	t.set_stylebox("pressed", &"DangerButton", _make_box(Color(_COL_DANGER, 0.36), _COL_DANGER, _RADIUS_SM, Vector2(10, 5)))
	t.set_stylebox("disabled", &"DangerButton", btn_disabled)
	t.set_color("font_color", &"DangerButton", Color("f28b94"))
	t.set_color("font_hover_color", &"DangerButton", Color.WHITE)
	t.set_color("font_disabled_color", &"DangerButton", Color(_COL_MUTED, 0.5))

	# LineEdit
	t.set_stylebox("normal", "LineEdit", _make_box(_COL_INPUT_BG, _COL_LINE, _RADIUS_SM, Vector2(10, 5)))
	t.set_stylebox("focus", "LineEdit", _make_box(_COL_INPUT_BG, _COL_ACCENT, _RADIUS_SM, Vector2(10, 5)))
	t.set_stylebox("read_only", "LineEdit", _make_box(_COL_BG_DEEP, _COL_BORDER_SUBTLE, _RADIUS_SM, Vector2(10, 5)))
	t.set_color("font_color", "LineEdit", _COL_TEXT)
	t.set_color("font_placeholder_color", "LineEdit", _COL_MUTED)
	t.set_color("caret_color", "LineEdit", _COL_ACCENT_GLOW)
	t.set_color("selection_color", "LineEdit", Color(_COL_ACCENT, 0.32))

	# ItemList
	t.set_stylebox("panel", "ItemList", _make_box(Color("161a22"), _COL_BORDER_SUBTLE, _RADIUS_MD, Vector2(6, 6)))
	t.set_stylebox("focus", "ItemList", _make_box(Color.TRANSPARENT, Color(_COL_ACCENT, 0.45), _RADIUS_MD, Vector2.ZERO))
	t.set_stylebox("selected", "ItemList", _make_box(Color(_COL_ACCENT, 0.20), Color(_COL_ACCENT, 0.50), _RADIUS_SM, Vector2(8, 5)))
	t.set_stylebox("selected_focus", "ItemList", _make_box(Color(_COL_ACCENT, 0.26), _COL_ACCENT, _RADIUS_SM, Vector2(8, 5)))
	t.set_stylebox("hovered", "ItemList", _make_box(_COL_SURFACE_ELEVATED, Color.TRANSPARENT, _RADIUS_SM, Vector2(8, 5)))
	t.set_stylebox("hovered_selected", "ItemList", _make_box(Color(_COL_ACCENT, 0.28), _COL_ACCENT, _RADIUS_SM, Vector2(8, 5)))
	t.set_stylebox("hovered_selected_focus", "ItemList", _make_box(Color(_COL_ACCENT, 0.30), _COL_ACCENT_GLOW, _RADIUS_SM, Vector2(8, 5)))
	t.set_color("font_color", "ItemList", _COL_TEXT)
	t.set_color("font_hovered_color", "ItemList", Color.WHITE)
	t.set_color("font_selected_color", "ItemList", Color.WHITE)
	t.set_constant("v_separation", "ItemList", 6)
	t.set_constant("h_separation", "ItemList", 8)

	# PanelContainer & SurfaceCard
	t.set_stylebox("panel", "PanelContainer", _make_box(Color.TRANSPARENT, Color.TRANSPARENT, 0, Vector2.ZERO, 0))
	t.set_type_variation(&"SurfaceCard", &"PanelContainer")
	t.set_stylebox("panel", &"SurfaceCard", _make_box(_COL_SURFACE, _COL_BORDER_SUBTLE, _RADIUS_MD, Vector2(10, 9)))

	# Separators
	var vsep := StyleBoxLine.new()
	vsep.color = _COL_BORDER_SUBTLE
	vsep.vertical = true
	vsep.thickness = 1
	t.set_stylebox("separator", "VSeparator", vsep)

	# Slim scrollbars
	var scroll_bg := _make_box(Color.TRANSPARENT, Color.TRANSPARENT, 4, Vector2.ZERO, 0)
	var grabber := _make_box(Color(_COL_MUTED, 0.35), Color.TRANSPARENT, 4, Vector2.ZERO, 0)
	var grabber_hl := _make_box(Color(_COL_TEXT_SECONDARY, 0.55), Color.TRANSPARENT, 4, Vector2.ZERO, 0)
	for sb_type in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", sb_type, scroll_bg)
		t.set_stylebox("grabber", sb_type, grabber)
		t.set_stylebox("grabber_highlight", sb_type, grabber_hl)
		t.set_stylebox("grabber_pressed", sb_type, grabber_hl)
	return t


class TagManagerPanel extends MarginContainer:
	signal catalog_changed

	var _search: LineEdit
	var _list: ItemList
	var _empty_state: Label
	var _count_badge: Label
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
	var _last_handled_event_id: int = -1


	func _init() -> void:
		name = "TagManagerPanel"
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(360, 300)


	func _ready() -> void:
		_build_ui()
		refresh()


	func _enter_tree() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL


	func _exit_tree() -> void:
		# Transient reparenting fires EXIT_TREE -> ENTER_TREE; preserve state and
		# undo/redo history, only closing any open confirmation dialog.
		if is_instance_valid(_confirmation):
			_confirmation.hide()


	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			if is_instance_valid(_confirmation) and _confirmation.get_parent() != self:
				_confirmation.queue_free()


	func dispose() -> void:
		if is_instance_valid(_confirmation):
			_confirmation.hide()
			if _confirmation.get_parent() != self:
				if _confirmation.get_parent() != null:
					_confirmation.get_parent().remove_child(_confirmation)
				_confirmation.free()
			_confirmation = null


	func prepare_for_reparent() -> void:
		_park_confirmation()


	func after_reparent() -> void:
		owner = null
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL


	func _build_ui() -> void:
		if is_instance_valid(_list): return
		for edge in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
			add_theme_constant_override(edge, 12)

		var body := VBoxContainer.new()
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.add_theme_constant_override("separation", 10)
		add_child(body)

		# Header block: Title + count pill + compact history/refresh actions
		var header_block := VBoxContainer.new()
		header_block.add_theme_constant_override("separation", 4)
		body.add_child(header_block)

		var header_row := HBoxContainer.new()
		header_row.add_theme_constant_override("separation", 6)
		header_block.add_child(header_row)

		var heading := Label.new()
		heading.text = "Tag 管理"
		heading.theme_type_variation = &"TimelineTitle"
		header_row.add_child(heading)

		var count_pill := PanelContainer.new()
		var pill_box := StyleBoxFlat.new()
		pill_box.bg_color = _COL_SURFACE
		pill_box.border_color = _COL_BORDER_SUBTLE
		pill_box.set_border_width_all(1)
		pill_box.set_corner_radius_all(_RADIUS_SM)
		pill_box.content_margin_left = 8
		pill_box.content_margin_right = 8
		pill_box.content_margin_top = 2
		pill_box.content_margin_bottom = 2
		count_pill.add_theme_stylebox_override("panel", pill_box)
		count_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		header_row.add_child(count_pill)

		_count_badge = Label.new()
		_count_badge.text = "0 个 Tag"
		_count_badge.add_theme_font_size_override("font_size", 11)
		_count_badge.add_theme_color_override("font_color", _COL_TEXT_SECONDARY)
		count_pill.add_child(_count_badge)

		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header_row.add_child(spacer)

		_undo_button = Button.new()
		_undo_button.name = "UndoTag"
		_undo_button.text = "撤销"
		_undo_button.theme_type_variation = &"TimelineQuietButton"
		_undo_button.tooltip_text = "Ctrl+Z（文本输入框内优先撤销文字）"
		_undo_button.pressed.connect(_undo)
		header_row.add_child(_undo_button)

		_redo_button = Button.new()
		_redo_button.name = "RedoTag"
		_redo_button.text = "重做"
		_redo_button.theme_type_variation = &"TimelineQuietButton"
		_redo_button.tooltip_text = "Ctrl+Shift+Z / Ctrl+Y"
		_redo_button.pressed.connect(_redo)
		header_row.add_child(_redo_button)

		var sep := VSeparator.new()
		header_row.add_child(sep)

		var reload_button := Button.new()
		reload_button.text = "刷新"
		reload_button.theme_type_variation = &"TimelineQuietButton"
		reload_button.tooltip_text = "重新加载磁盘上的 Tag 数据"
		reload_button.pressed.connect(refresh)
		header_row.add_child(reload_button)

		var hint := Label.new()
		hint.text = "管理全游戏的 Tag；修改后自动保存，重命名保留原有引用。"
		hint.theme_type_variation = &"TimelineMutedLabel"
		hint.add_theme_font_size_override("font_size", 11)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		header_block.add_child(hint)

		# Search bar
		var search_row := HBoxContainer.new()
		search_row.add_theme_constant_override("separation", 6)
		body.add_child(search_row)

		_search = LineEdit.new()
		_search.name = "TagSearch"
		_search.placeholder_text = "搜索 Tag 名称..."
		_search.clear_button_enabled = true
		_search.custom_minimum_size.y = 30
		_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_search.text_changed.connect(func(_text: String): _refresh_list())
		search_row.add_child(_search)

		# Tag list container with graceful empty-state overlay
		var list_host := Control.new()
		list_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
		list_host.custom_minimum_size.y = 150
		body.add_child(list_host)

		_list = ItemList.new()
		_list.name = "TagList"
		_list.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_list.allow_reselect = true
		_list.add_theme_constant_override("v_separation", 6)
		_list.add_theme_constant_override("h_separation", 8)
		_list.item_selected.connect(_select_tag)
		_list.item_activated.connect(func(_index: int): _name.grab_focus(); _name.select_all())
		list_host.add_child(_list)

		_empty_state = Label.new()
		_empty_state.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_empty_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_empty_state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_empty_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_empty_state.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_empty_state.theme_type_variation = &"TimelineMutedLabel"
		_empty_state.hide()
		list_host.add_child(_empty_state)

		# Action & selection card
		var edit_card := PanelContainer.new()
		edit_card.theme_type_variation = &"SurfaceCard"
		body.add_child(edit_card)

		var edit_box := VBoxContainer.new()
		edit_box.add_theme_constant_override("separation", 8)
		edit_card.add_child(edit_box)

		_id_label = Label.new()
		_id_label.theme_type_variation = &"TimelineMutedLabel"
		_id_label.add_theme_font_size_override("font_size", 11)
		_id_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_id_label.mouse_filter = Control.MOUSE_FILTER_PASS
		edit_box.add_child(_id_label)

		var edit_row := HBoxContainer.new()
		edit_row.add_theme_constant_override("separation", 6)
		edit_box.add_child(edit_row)

		_name = LineEdit.new()
		_name.name = "TagName"
		_name.placeholder_text = "输入 Tag 名称..."
		_name.clear_button_enabled = true
		_name.custom_minimum_size.y = 30
		_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_name.text_submitted.connect(func(_text: String): _rename_selected() if not _selected_id.is_empty() else _add_tag())
		edit_row.add_child(_name)

		var add_button := Button.new()
		add_button.name = "AddTag"
		add_button.text = "新增"
		add_button.theme_type_variation = &"TimelinePrimaryButton"
		add_button.pressed.connect(_add_tag)
		edit_row.add_child(add_button)

		_rename = Button.new()
		_rename.name = "RenameTag"
		_rename.text = "重命名"
		_rename.theme_type_variation = &"TimelineQuietButton"
		_rename.pressed.connect(_rename_selected)
		edit_row.add_child(_rename)

		_delete = Button.new()
		_delete.name = "DeleteTag"
		_delete.text = "删除"
		_delete.theme_type_variation = &"DangerButton"
		_delete.pressed.connect(_ask_delete)
		edit_row.add_child(_delete)

		# Footer status feedback
		_status = Label.new()
		_status.name = "TagStatus"
		_status.theme_type_variation = &"TimelineMutedLabel"
		_status.add_theme_font_size_override("font_size", 12)
		_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_status.hide()
		body.add_child(_status)

		_confirmation = ConfirmationDialog.new()
		_confirmation.name = "DeleteTagConfirmation"
		_confirmation.title = "删除 Tag"
		_confirmation.confirmed.connect(_on_delete_confirmed)
		_confirmation.canceled.connect(_park_confirmation)
		add_child(_confirmation)


	func _set_status(message: String, is_error: bool = false, is_success: bool = false) -> void:
		if not is_instance_valid(_status): return
		_status.text = message
		_status.visible = not message.is_empty()
		if is_error:
			_status.add_theme_color_override("font_color", _COL_DANGER)
		elif is_success:
			_status.add_theme_color_override("font_color", _COL_SUCCESS)
		else:
			_status.remove_theme_color_override("font_color")


	func refresh() -> void:
		if not is_instance_valid(_list): return
		Catalog.reload_catalog()
		_refresh_list()
		var err := Catalog.get_last_error()
		_set_status(err, not err.is_empty(), false)
		catalog_changed.emit()


	func _refresh_list() -> void:
		_list.clear()
		_visible_tags.clear()
		var all_tags := Catalog.get_tags()
		var query := _search.text.strip_edges()
		for tag in all_tags:
			if not query.is_empty() and not String(tag.name).containsn(query): continue
			_visible_tags.append(tag)
		_visible_tags.sort_custom(func(first: Dictionary, second: Dictionary): return String(first.name).naturalnocasecmp_to(second.name) < 0)
		var selected_index := -1
		for tag in _visible_tags:
			var index := _list.add_item(tag.name)
			_list.set_item_tooltip(index, "ID: " + tag.id)
			if tag.id == _selected_id: selected_index = index
		if is_instance_valid(_count_badge):
			if query.is_empty():
				_count_badge.text = "%d 个 Tag" % all_tags.size()
			else:
				_count_badge.text = "%d / %d 个 Tag" % [_visible_tags.size(), all_tags.size()]
		if is_instance_valid(_empty_state):
			if _visible_tags.is_empty():
				_empty_state.text = "暂无 Tag\n在下方输入名称并点击「新增」即可创建。" if all_tags.is_empty() else "没有匹配「%s」的 Tag。" % query
				_empty_state.show()
			else:
				_empty_state.hide()
		if selected_index >= 0:
			_list.select(selected_index)
			_select_tag(selected_index)
		else:
			_selected_id = ""
			_id_label.text = "暂无 Tag，请输入名称后点击新增。" if all_tags.is_empty() else "选择一个 Tag 以重命名或删除，或直接输入新名称新增。"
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
		_id_label.text = "稳定 ID: " + tag.id
		_id_label.tooltip_text = "ID: " + tag.id
		_rename.disabled = false
		_delete.disabled = false


	func _add_tag() -> void:
		var before := Catalog.get_tags()
		var id := Catalog.add_tag(_name.text)
		if id.is_empty():
			_set_status(Catalog.get_last_error(), true, false)
			return
		_selected_id = id
		_search.clear()
		_record_change(before, "已新增 Tag 并保存。")


	func _rename_selected() -> void:
		if _selected_id.is_empty(): return
		if _name.text.strip_edges() == String(Catalog.get_tag_name(StringName(_selected_id))): return
		var before := Catalog.get_tags()
		if not Catalog.rename_tag(StringName(_selected_id), _name.text):
			_set_status(Catalog.get_last_error(), true, false)
			return
		_record_change(before, "已重命名，现有引用保持有效。")


	func _ensure_confirmation_parent() -> void:
		if not is_instance_valid(_confirmation): return
		var host := get_window()
		if host == null: return
		if _confirmation.get_parent() != host:
			if _confirmation.get_parent() != null:
				_confirmation.reparent(host, false)
			else:
				host.add_child(_confirmation)


	func _park_confirmation() -> void:
		if not is_instance_valid(_confirmation): return
		_confirmation.hide()
		if _confirmation.get_parent() != self:
			if _confirmation.get_parent() != null:
				_confirmation.reparent(self, false)
			else:
				add_child(_confirmation)


	func _ask_delete() -> void:
		if _selected_id.is_empty() or not is_instance_valid(_confirmation): return
		_pending_delete = _selected_id
		_confirmation.dialog_text = "删除「%s」？\n已有 Tag 轨道中的该引用将显示失效，需要重新选择。\n可以在此窗口撤销删除。" % Catalog.get_tag_name(StringName(_pending_delete))
		_ensure_confirmation_parent()
		_confirmation.popup_centered()


	func _on_delete_confirmed() -> void:
		_park_confirmation()
		_delete_selected()


	func _delete_selected() -> void:
		if _pending_delete.is_empty(): return
		var before := Catalog.get_tags()
		if not Catalog.remove_tag(StringName(_pending_delete)):
			_set_status(Catalog.get_last_error(), true, false)
			return
		_pending_delete = ""
		_selected_id = ""
		_name.clear()
		_record_change(before, "已删除 Tag；现有引用需要重新选择。")


	func _record_change(before: Array[Dictionary], message: String) -> void:
		_undo_stack.append({"before": before, "after": Catalog.get_tags()})
		_redo_stack.clear()
		_refresh_list()
		_set_status(message, false, true)
		catalog_changed.emit()


	func _undo() -> void:
		if _undo_stack.is_empty(): return
		var change := _undo_stack.back()
		if not _restore(change.before, change.after): return
		_undo_stack.pop_back()
		_redo_stack.append(change)
		_refresh_list()
		_set_status("已撤销并保存。", false, true)
		catalog_changed.emit()


	func _redo() -> void:
		if _redo_stack.is_empty(): return
		var change := _redo_stack.back()
		if not _restore(change.after, change.before): return
		_redo_stack.pop_back()
		_undo_stack.append(change)
		_refresh_list()
		_set_status("已重做并保存。", false, true)
		catalog_changed.emit()


	func _restore(target: Array, expected: Array) -> bool:
		Catalog.reload_catalog()
		if Catalog.get_tags() != expected:
			_set_status("Tag 数据已在其他位置修改，请刷新后继续；撤销未覆盖外部修改。", true, false)
			return false
		if not Catalog.restore(target):
			_set_status(Catalog.get_last_error(), true, false)
			return false
		return true


	func handle_shortcut(event: InputEventKey) -> bool:
		if event == null or not event.pressed or event.echo or not event.is_command_or_control_pressed():
			return false
		# Native text undo must remain local to the input field.
		var vp := get_viewport()
		var focus_owner := vp.gui_get_focus_owner() if vp != null else null
		if focus_owner is LineEdit or focus_owner is TextEdit:
			return false
		if event.keycode == KEY_Z:
			_last_handled_event_id = event.get_instance_id()
			if event.shift_pressed: _redo()
			else: _undo()
			return true
		if event.keycode == KEY_Y:
			_last_handled_event_id = event.get_instance_id()
			_redo()
			return true
		return false


	func _unhandled_key_input(event: InputEvent) -> void:
		if not is_visible_in_tree(): return
		if not event is InputEventKey: return
		if event.get_instance_id() == _last_handled_event_id: return
		if handle_shortcut(event):
			var vp := get_viewport()
			if vp != null: vp.set_input_as_handled()


var _panel: TagManagerPanel


static func create_panel() -> TagManagerPanel:
	return TagManagerPanel.new()


func _ready() -> void:
	title = "Tag 管理"
	min_size = Vector2i(520, 420)
	theme = _build_standalone_theme()
	close_requested.connect(hide)
	var bg := ColorRect.new()
	bg.color = _COL_BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := get_or_create_panel()
	if panel.get_parent() == null:
		add_child(panel)
		panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func get_or_create_panel() -> TagManagerPanel:
	if not is_instance_valid(_panel):
		_panel = create_panel()
		_panel.catalog_changed.connect(func() -> void: catalog_changed.emit())
	return _panel


func refresh() -> void:
	get_or_create_panel().refresh()


func handle_shortcut(event: InputEventKey) -> bool:
	return is_instance_valid(_panel) and _panel.handle_shortcut(event)
