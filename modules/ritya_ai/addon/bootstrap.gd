extends RefCounted

## Runtime entry point embedded in the editor binary. The native RityaAIPlugin
## extracts this bundle to user://, instantiates this object, and asks it to
## build a Control that is placed in an EditorDock.

var dock: Control


func build_dock(plugin: Object) -> Control:
	var base := ""
	var script: Script = get_script()
	if script != null:
		base = script.resource_path.get_base_dir()

	var dock_script: Script = load(base.path_join("ui/ritya_dock.gd"))
	if dock_script == null:
		return _fallback("Ritya AI UI failed to load. Check the editor log for details.")

	dock = dock_script.new()
	if dock == null or not (dock is Control):
		return _fallback("Ritya AI UI could not be instantiated.")

	dock.setup(plugin, base)
	print("RITYA_AI: UI ready (phase 2)")
	return dock


func shutdown() -> void:
	dock = null


func _fallback(message: String) -> Control:
	var box := VBoxContainer.new()
	var title := Label.new()
	title.text = "Ritya AI"
	box.add_child(title)
	var label := Label.new()
	label.text = message
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 120
	box.add_child(label)
	return box
