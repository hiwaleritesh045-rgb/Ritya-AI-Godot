extends ScrollContainer

var ui: Script
var body: VBoxContainer


func setup(p_ui: Script, _addon_dir: String) -> void:
	ui = p_ui
	body = ui.populate_page(self)
	_build()


func _build() -> void:
	body.add_child(ui.section_header(
		"AI 3D MODEL STUDIO",
		"Describe an asset. Import a real model.",
		"Text-to-3D runs through a provider you configure. If no provider is available, the studio stays disabled - it never fakes generated assets."
	))

	var provider: Array = ui.titled_card(
		"PROVIDER",
		"No 3D provider configured",
		"Phase 5 adds job-based adapters for services with a REST API (submit, poll, download). Presets are marked supported only after testing."
	)
	body.add_child(provider[0])
	var status_row: HBoxContainer = ui.hbox(6)
	status_row.add_child(ui.pill("UNAVAILABLE", ui.WARN))
	status_row.add_child(ui.pill("GLB - GLTF - OBJ", ui.MUTED))
	provider[1].add_child(status_row)

	var generate_card: Array = ui.titled_card("GENERATE", "New model", "")
	body.add_child(generate_card[0])
	var form: VBoxContainer = generate_card[1]

	var category := OptionButton.new()
	for option in ["Character", "Building", "Vehicle", "Prop", "Environment asset"]:
		category.add_item(option)
	category.disabled = true
	category.tooltip_text = "Enabled with a 3D provider."
	form.add_child(_field_label("CATEGORY"))
	form.add_child(category)

	var prompt := TextEdit.new()
	prompt.placeholder_text = "Example: A low-poly medieval watchtower with a wooden roof, game-ready, 2k triangles."
	prompt.custom_minimum_size = Vector2(0, 84)
	prompt.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	form.add_child(_field_label("PROMPT"))
	form.add_child(prompt)

	var formats: HFlowContainer = ui.hflow(6)
	formats.add_child(ui.pill("GLB", ui.ACCENT))
	formats.add_child(ui.pill("GLTF", ui.MUTED))
	formats.add_child(ui.pill("OBJ", ui.MUTED))
	formats.add_child(ui.pill("FBX*", ui.MUTED))
	form.add_child(formats)
	form.add_child(ui.label("* Only where an FBX importer/converter is available.", 10, ui.MUTED))

	var generate: Button = ui.button("Generate model", true)
	generate.disabled = true
	generate.tooltip_text = "Configure a 3D provider first."
	form.add_child(generate)

	body.add_child(ui.preview("3D PREVIEW AREA\n\nNo model generated.\nProvider responses will be previewed here before import.", 170))

	var save_card: Array = ui.titled_card("SAVE", "Import into the project", "Validated files are copied under res://ritya_assets/models/<slug>/ and imported by Godot.")
	body.add_child(save_card[0])
	var save_form: VBoxContainer = save_card[1]

	var folder := LineEdit.new()
	folder.text = "res://ritya_assets/models"
	folder.editable = false
	save_form.add_child(_field_label("TARGET FOLDER"))
	save_form.add_child(folder)

	var collider := CheckBox.new()
	collider.text = "Generate a matching collision shape"
	collider.disabled = true
	save_form.add_child(collider)

	var import_btn: Button = ui.button("Import to project")
	import_btn.disabled = true
	save_form.add_child(import_btn)


func _field_label(text: String) -> Label:
	return ui.label(text, 10, ui.MUTED)
