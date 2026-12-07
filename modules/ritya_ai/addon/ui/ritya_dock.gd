extends VBoxContainer

## Root of the Ritya AI dock. Built by bootstrap.gd and inserted into an
## EditorDock by the native module.

const VERSION := "0.1.0"
const PHASE := "Phase 2 - UI shell"

var plugin: Object
var addon_dir := ""
var ui: Script
var tabs: TabContainer


func setup(p_plugin: Object, p_addon_dir: String) -> void:
	plugin = p_plugin
	addon_dir = p_addon_dir
	name = "Ritya AI"
	custom_minimum_size = Vector2(340, 520)
	add_theme_constant_override("separation", 0)
	ui = load(addon_dir.path_join("ui/ui_kit.gd"))
	_build()


func _build() -> void:
	if ui == null:
		var error_label := Label.new()
		error_label.text = "Ritya AI: UI kit failed to load."
		add_child(error_label)
		return

	add_child(_build_header())

	tabs = TabContainer.new()
	tabs.name = "Workspace"
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(tabs)

	_add_tab("Assistant", "assistant_tab.gd")
	_add_tab("3D Studio", "model_studio_tab.gd")
	_add_tab("World", "world_builder_tab.gd")
	_add_tab("Game", "game_creator_tab.gd")
	_add_tab("Settings", "settings_tab.gd")

	add_child(_build_footer())


func _build_header() -> Control:
	var panel := PanelContainer.new()
	var sb: StyleBoxFlat = ui.stylebox(ui.BG, ui.BORDER, 0, 0, 10)
	sb.border_width_bottom = 1
	panel.add_theme_stylebox_override("panel", sb)

	var row: HBoxContainer = ui.hbox(10)
	panel.add_child(row)

	var mark := PanelContainer.new()
	mark.custom_minimum_size = Vector2(40, 40)
	mark.add_theme_stylebox_override("panel", ui.stylebox(ui.ACCENT, ui.ACCENT, 10, 0, 0))
	var mark_label: Label = ui.label("R", 22, ui.ACCENT_TEXT)
	mark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_child(mark_label)
	row.add_child(mark)

	var titles: VBoxContainer = ui.vbox(0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var product: Label = ui.label("RITYA AI", 17, ui.TEXT)
	product.clip_text = true
	titles.add_child(product)
	titles.add_child(ui.label("GODOT STUDIO", 9, ui.MUTED))
	row.add_child(titles)

	row.add_child(ui.pill("BETA UI", ui.ACCENT))
	return panel


func _add_tab(title_text: String, script_name: String) -> void:
	var script: Script = load(addon_dir.path_join("ui/tabs/" + script_name))
	if script == null:
		var fallback: Label = ui.muted("Missing tab script: " + script_name)
		tabs.add_child(fallback)
		tabs.set_tab_title(tabs.get_tab_count() - 1, title_text)
		return

	var tab = script.new()
	if tab == null:
		return
	tab.name = title_text.replace(" ", "")
	tab.setup(ui, addon_dir)
	tabs.add_child(tab)
	tabs.set_tab_title(tabs.get_tab_count() - 1, title_text)


func _build_footer() -> Control:
	var panel := PanelContainer.new()
	var sb: StyleBoxFlat = ui.stylebox(ui.BG, ui.BORDER, 0, 0, 8)
	sb.border_width_top = 1
	panel.add_theme_stylebox_override("panel", sb)

	var row: HBoxContainer = ui.hbox(6)
	panel.add_child(row)
	row.add_child(ui.label("v%s - %s" % [VERSION, PHASE], 10, ui.MUTED))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(ui.pill("NO PROVIDER", ui.WARN))
	return panel
