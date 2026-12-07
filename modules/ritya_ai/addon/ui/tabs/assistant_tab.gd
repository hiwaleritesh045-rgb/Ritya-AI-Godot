extends ScrollContainer

var ui: Script
var body: VBoxContainer


func setup(p_ui: Script, _addon_dir: String) -> void:
	ui = p_ui
	body = ui.populate_page(self)
	_build()


func _build() -> void:
	body.add_child(ui.section_header(
		"AI ASSISTANT",
		"Build with a copilot inside Godot.",
		"Chat, generate code, explain scripts, and fix errors. Every change is shown as a diff and applied only after you approve it."
	))

	var provider: Array = ui.titled_card(
		"PROVIDER",
		"Not connected",
		"Add an OpenAI-compatible, OpenRouter, or local endpoint in Settings. Provider support is implemented in Phase 3."
	)
	body.add_child(provider[0])
	var status_row: HBoxContainer = ui.hbox(6)
	status_row.add_child(ui.pill("OFFLINE", ui.WARN))
	status_row.add_child(ui.pill("NO API KEY", ui.MUTED))
	provider[1].add_child(status_row)

	var prompt_card: Array = ui.titled_card("PROMPT", "What should we build?", "")
	body.add_child(prompt_card[0])
	var prompt_box: VBoxContainer = prompt_card[1]

	var prompt := TextEdit.new()
	prompt.placeholder_text = "Example: Create a third-person controller with sprint and a follow camera."
	prompt.custom_minimum_size = Vector2(0, 92)
	prompt.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	prompt_box.add_child(prompt)

	var generate: Button = ui.button("Generate with AI", true)
	generate.disabled = true
	generate.tooltip_text = "Available once an AI provider is configured (Phase 3)."
	prompt_box.add_child(generate)

	var actions: HBoxContainer = ui.hbox(6)
	for action_name in ["Explain", "Fix", "Optimize"]:
		var action: Button = ui.button(action_name)
		action.disabled = true
		action.tooltip_text = "Available in the AI assistant phase."
		actions.add_child(action)
	prompt_box.add_child(actions)

	var output_card: Array = ui.titled_card(
		"OUTPUT",
		"Review before apply",
		"Generated code, explanations, and diffs appear here. Nothing is written to the project automatically."
	)
	body.add_child(output_card[0])
	var output := TextEdit.new()
	output.editable = false
	output.custom_minimum_size = Vector2(0, 120)
	output.placeholder_text = "Generated output preview.\n\nA diff and an explicit Apply button are required before files change."
	output_card[1].add_child(output)

	var privacy: PanelContainer = ui.card()
	var privacy_body: VBoxContainer = ui.vbox(6)
	privacy.add_child(privacy_body)
	privacy_body.add_child(ui.label("PRIVACY", 10, ui.ACCENT))
	privacy_body.add_child(ui.muted("Project context is opt-in. Files are attached explicitly and summarized before any request. API keys are never sent to the model."))
	body.add_child(privacy)
