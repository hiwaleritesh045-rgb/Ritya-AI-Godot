extends ScrollContainer

var ui: Script
var body: VBoxContainer


func setup(p_ui: Script, _addon_dir: String) -> void:
	ui = p_ui
	body = ui.populate_page(self)
	_build()


func _build() -> void:
	body.add_child(ui.section_header(
		"AI WORLD BUILDER",
		"Describe a world. Get an editable scene.",
		"Natural language becomes a deterministic Godot scene: terrain, roads, buildings, vegetation, lighting, and a player spawn."
	))

	var prompt_card: Array = ui.titled_card("WORLD BRIEF", "What world should we generate?", "")
	body.add_child(prompt_card[0])
	var form: VBoxContainer = prompt_card[1]

	var prompt := TextEdit.new()
	prompt.text = "Create a low-poly open-world city with roads, houses, trees and a player spawn point."
	prompt.custom_minimum_size = Vector2(0, 100)
	prompt.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	form.add_child(prompt)

	var options_row: HBoxContainer = ui.hbox(10)
	options_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var seed_box: VBoxContainer = ui.vbox(4)
	seed_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_box.add_child(ui.label("SEED", 10, ui.MUTED))
	var seed_value := SpinBox.new()
	seed_value.value = 1337
	seed_value.min_value = 0
	seed_value.max_value = 999999
	seed_value.editable = false
	seed_box.add_child(seed_value)
	options_row.add_child(seed_box)

	var budget_box: VBoxContainer = ui.vbox(4)
	budget_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	budget_box.add_child(ui.label("BUDGET", 10, ui.MUTED))
	var budget := OptionButton.new()
	for option in ["Small prototype", "Medium", "Large"]:
		budget.add_item(option)
	budget.disabled = true
	budget_box.add_child(budget)
	options_row.add_child(budget_box)
	form.add_child(options_row)

	var layers := HBoxContainer.new()
	layers.add_theme_constant_override("separation", 12)
	for layer_name in ["Terrain", "Roads", "Buildings", "Trees"]:
		var check := CheckBox.new()
		check.text = layer_name
		check.button_pressed = true
		check.disabled = true
		layers.add_child(check)
	form.add_child(layers)

	var generate: Button = ui.button("Generate world", true)
	generate.disabled = true
	generate.tooltip_text = "World generation arrives in Phase 6."
	form.add_child(generate)

	body.add_child(ui.preview("WORLD PREVIEW\n\nNo world generated.\nThe plan preview will appear here before anything is added to the project.", 170))

	var plan: Array = ui.titled_card(
		"OUTPUT PLAN",
		"Deterministic and editable",
		"The AI proposes a JSON plan. A local builder validates budgets and creates real nodes with a fixed seed."
	)
	body.add_child(plan[0])
	var plan_body: VBoxContainer = plan[1]
	for line in [
		"Terrain - heightmap grid converted to ArrayMesh",
		"Roads - spline layout projected onto the terrain",
		"Buildings - modular low-poly blocks with collision",
		"Vegetation - MultiMesh instances within budget",
		"Lighting - sun, ambient, and fog preset",
		"Spawn - PlayerStart transform and camera preview",
	]:
		plan_body.add_child(ui.label("- " + line, 12, ui.TEXT))

	body.add_child(ui.muted("Node and triangle budgets are enforced. A malformed plan never writes a partial scene."))
