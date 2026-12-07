extends ScrollContainer

## Root of the Ritya AI dock. Built by bootstrap.gd and inserted into an
## EditorDock by the native module. The whole dock scrolls so it remains
## usable on phone screens and very narrow editor layouts.

signal close_requested

const VERSION := "0.1.0"
const PHASE := "Phase 2 - UI shell"
const MIN_DOCK_WIDTH := 360.0
const MIN_DOCK_HEIGHT := 480.0
const TOUCH_HEIGHT := 44.0

var plugin: Object
var addon_dir := ""
var ui: Script
var tabs: TabContainer
var tab_row: HBoxContainer
var tab_group := ButtonGroup.new()
var expanded_mode := false


func setup(p_plugin: Object, p_addon_dir: String, p_expanded: bool = false) -> void:
	plugin = p_plugin
	addon_dir = p_addon_dir
	expanded_mode = p_expanded
	name = "Ritya AI"
	custom_minimum_size = Vector2(MIN_DOCK_WIDTH, MIN_DOCK_HEIGHT)
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_theme_constant_override("separation", 0)
	ui = load(addon_dir.path_join("ui/ui_kit.gd"))
	_build()


func _build() -> void:
	if ui == null:
		var error_label := Label.new()
		error_label.text = "Ritya AI: UI kit failed to load."
		error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		error_label.custom_minimum_size.x = 120
		add_child(error_label)
		return

	var body: VBoxContainer = ui.vbox(0)
	body.name = "DockBody"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(body)

	body.add_child(_build_header())
	body.add_child(_build_tab_strip())

	tabs = TabContainer.new()
	tabs.name = "Workspace"
	tabs.set_tabs_visible(false)
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.tab_changed.connect(_on_tab_changed)
	body.add_child(tabs)

	_add_tab("Assistant", "assistant_tab.gd")
	_add_tab("3D Studio", "model_studio_tab.gd")
	_add_tab("World", "world_builder_tab.gd")
	_add_tab("Game", "game_creator_tab.gd")
	_add_tab("Settings", "settings_tab.gd")

	body.add_child(_build_footer())


func _build_header() -> Control:
	var panel := PanelContainer.new()
	var sb: StyleBoxFlat = ui.stylebox(ui.BG, ui.BORDER, 0, 0, 10)
	sb.border_width_bottom = 1
	panel.add_theme_stylebox_override("panel", sb)

	var row: HBoxContainer = ui.hbox(8)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(row)

	var mark := PanelContainer.new()
	mark.custom_minimum_size = Vector2(80, 40)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.add_theme_stylebox_override("panel", ui.stylebox(ui.ACCENT, ui.ACCENT, 10, 0, 0))
	var mark_label: Label = ui.label("R", 20, ui.ACCENT_TEXT)
	mark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_child(mark_label)
	row.add_child(mark)

	var titles: VBoxContainer = ui.vbox(0)
	titles.name = "Titles"
	titles.custom_minimum_size = Vector2(120, 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var product: Label = ui.label("Ritya AI Godot Studio", 14, ui.TEXT)
	product.name = "ProductTitle"
	product.tooltip_text = "Ritya AI Godot Studio"
	titles.add_child(product)
	var phase_label: Label = ui.label(PHASE.to_upper(), 9, ui.MUTED)
	phase_label.name = "PhaseLabel"
	titles.add_child(phase_label)
	row.add_child(titles)

	if expanded_mode:
		var close_button: Button = _header_button("Close")
		close_button.name = "CloseExpanded"
		close_button.tooltip_text = "Close the full-screen Ritya AI panel"
		close_button.pressed.connect(_on_close_pressed)
		row.add_child(close_button)
	else:
		var expand_button: Button = _header_button("Expand")
		expand_button.name = "ExpandButton"
		expand_button.tooltip_text = "Open Ritya AI full-screen"
		expand_button.pressed.connect(_on_expand_pressed)
		row.add_child(expand_button)

	return panel


func _header_button(text: String) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(80, TOUCH_HEIGHT)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return btn


func _build_tab_strip() -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = "TabBarScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 64)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	tab_row = ui.hbox(6)
	tab_row.name = "TabButtons"
	tab_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(tab_row)
	return scroll


func _add_tab(title_text: String, script_name: String) -> void:
	var index := tabs.get_tab_count()
	var script: Script = load(addon_dir.path_join("ui/tabs/" + script_name))
	if script == null:
		var fallback: Label = ui.muted("Missing tab script: " + script_name)
		tabs.add_child(fallback)
		tabs.set_tab_title(index, title_text)
	else:
		var tab = script.new()
		if tab == null:
			return
		tab.name = title_text.replace(" ", "")
		tab.setup(ui, addon_dir)
		tabs.add_child(tab)
		tabs.set_tab_title(index, title_text)

	var button := Button.new()
	button.name = "Tab" + title_text.replace(" ", "")
	button.text = title_text
	button.toggle_mode = true
	button.button_group = tab_group
	button.custom_minimum_size = Vector2(80, TOUCH_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(_select_tab.bind(index))
	tab_row.add_child(button)
	if index == 0:
		button.button_pressed = true


func _select_tab(index: int) -> void:
	if tabs == null:
		return
	tabs.current_tab = clampi(index, 0, tabs.get_tab_count() - 1)


func _on_tab_changed(index: int) -> void:
	if tab_row == null:
		return
	for i in range(tab_row.get_child_count()):
		var button := tab_row.get_child(i) as Button
		if button != null:
			button.button_pressed = i == index


func _build_footer() -> Control:
	var panel := PanelContainer.new()
	var sb: StyleBoxFlat = ui.stylebox(ui.BG, ui.BORDER, 0, 0, 8)
	sb.border_width_top = 1
	panel.add_theme_stylebox_override("panel", sb)

	var row: HBoxContainer = ui.hbox(6)
	panel.add_child(row)
	var version_label: Label = ui.label("v%s - %s" % [VERSION, PHASE], 10, ui.MUTED)
	version_label.name = "VersionLabel"
	version_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(version_label)
	row.add_child(ui.pill("NO PROVIDER", ui.WARN))
	return panel


func _on_expand_pressed() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null:
		return
	var root_window := tree.root
	if root_window.has_node("RityaAIExpanded"):
		return
	var script: Script = get_script()
	if script == null:
		return

	var overlay := Control.new()
	overlay.name = "RityaAIExpanded"
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 4096
	root_window.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	overlay.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", ui.stylebox(ui.BG, ui.ACCENT, 10, 1, 0))
	margin.add_child(frame)

	var expanded = script.new()
	expanded.setup(plugin, addon_dir, true)
	expanded.close_requested.connect(overlay.queue_free)
	frame.add_child(expanded)


func _on_close_pressed() -> void:
	close_requested.emit()
