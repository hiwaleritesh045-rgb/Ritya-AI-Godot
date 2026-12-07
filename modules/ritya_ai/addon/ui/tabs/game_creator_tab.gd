extends ScrollContainer

var ui: Script
var body: VBoxContainer


func setup(p_ui: Script, _addon_dir: String) -> void:
	ui = p_ui
	body = ui.populate_page(self)
	_build()


func _build() -> void:
	body.add_child(ui.section_header(
		"CREATE GAME WITH AI",
		"From a sentence to a playable prototype.",
		"Describe the game, review the plan, and generate a project scaffold with scenes, controllers, UI, lighting, and collision."
	))

	var form_card: Array = ui.titled_card("GAME BRIEF", "What are we making?", "")
	body.add_child(form_card[0])
	var form: VBoxContainer = form_card[1]

	form.add_child(ui.label("TEMPLATE", 10, ui.MUTED))
	var template := OptionButton.new()
	for option in ["3D third-person adventure", "3D first-person", "2D top-down"]:
		template.add_item(option)
	template.disabled = true
	form.add_child(template)

	form.add_child(ui.label("DESCRIPTION", 10, ui.MUTED))
	var prompt := TextEdit.new()
	prompt.text = "Create a 3D third-person adventure game with a small island, a lighthouse, a collectible quest, and a follow camera."
	prompt.custom_minimum_size = Vector2(0, 96)
	prompt.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	form.add_child(prompt)

	var feature_card: Array = ui.titled_card("PROTOTYPE INCLUDES", "", "Generated into a new project or a dedicated folder after approval.")
	body.add_child(feature_card[0])
	var features: VBoxContainer = feature_card[1]
	for feature in [
		"Project structure and input map",
		"Player controller with movement and collision",
		"Follow camera with mouse/touch orbit",
		"Lighting, environment, and spawn point",
		"Minimal HUD and pause menu",
		"Playable main scene",
	]:
		features.add_child(ui.label("+ " + feature, 12, ui.TEXT))

	var preview: PanelContainer = ui.preview("GAME PREVIEW\n\nNo prototype generated.\nUse Preview to run the generated game inside the editor.", 150)
	body.add_child(preview)

	var buttons: HBoxContainer = ui.hbox(8)
	var preview_btn: Button = ui.button("Preview")
	preview_btn.disabled = true
	preview_btn.tooltip_text = "Available in Phase 7."
	var create_btn: Button = ui.button("Create game", true)
	create_btn.disabled = true
	create_btn.tooltip_text = "Available in Phase 7."
	buttons.add_child(preview_btn)
	buttons.add_child(create_btn)
	body.add_child(buttons)

	body.add_child(ui.card())
	var note: VBoxContainer = ui.vbox(6)
	body.get_child(body.get_child_count() - 1).add_child(note)
	note.add_child(ui.label("APPROVAL REQUIRED", 10, ui.WARN))
	note.add_child(ui.muted("Nothing is written until you review the plan and approve it. Generated projects can be removed from a manifest if you change your mind."))
