extends ScrollContainer

var ui: Script
var body: VBoxContainer


func setup(p_ui: Script, _addon_dir: String) -> void:
	ui = p_ui
	body = ui.populate_page(self)
	_build()


func _build() -> void:
	body.add_child(ui.section_header(
		"AI SETTINGS",
		"Connect your provider.",
		"Bring your own API key or point Ritya at a local model. Nothing is sent anywhere until you test a connection or send a prompt."
	))

	body.add_child(ui.pill("PHASE 3 - CONTROLS PREVIEW ONLY", ui.WARN))

	var provider_card: Array = ui.titled_card("PROVIDER", "Endpoint and model", "")
	body.add_child(provider_card[0])
	var form: VBoxContainer = provider_card[1]

	form.add_child(_field_label("PROVIDER"))
	var provider := OptionButton.new()
	for option in ["OpenAI-compatible", "OpenRouter", "Ollama (local)", "LM Studio (local)", "llama.cpp server", "Custom endpoint"]:
		provider.add_item(option)
	provider.disabled = true
	form.add_child(provider)

	form.add_child(_field_label("BASE URL"))
	var endpoint := LineEdit.new()
	endpoint.placeholder_text = "https://api.openai.com/v1"
	endpoint.editable = false
	form.add_child(endpoint)

	form.add_child(_field_label("API KEY"))
	var key := LineEdit.new()
	key.placeholder_text = "Stored locally, never logged"
	key.secret = true
	key.editable = false
	form.add_child(key)

	form.add_child(_field_label("MODEL"))
	var model := LineEdit.new()
	model.placeholder_text = "e.g. gpt-4.1-mini"
	model.editable = false
	form.add_child(model)

	var temp_row: HBoxContainer = ui.hbox(10)
	var temp_label: Label = ui.label("TEMPERATURE  0.20", 11, ui.MUTED)
	temp_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	temp_row.add_child(temp_label)
	var temp := HSlider.new()
	temp.min_value = 0.0
	temp.max_value = 2.0
	temp.step = 0.05
	temp.value = 0.2
	temp.custom_minimum_size = Vector2(120, 0)
	temp.editable = false
	temp_row.add_child(temp)
	form.add_child(temp_row)

	var test_btn: Button = ui.button("Test connection", true)
	test_btn.disabled = true
	test_btn.tooltip_text = "Live provider testing arrives in Phase 3."
	form.add_child(test_btn)
	form.add_child(ui.muted("Connection tests report latency and a redacted error. They never send project files."))

	var usage_card: Array = ui.titled_card("TOKEN USAGE", "This session", "Counts come from provider responses; estimates are labeled as such.")
	body.add_child(usage_card[0])
	var usage: VBoxContainer = usage_card[1]
	for row in [["Prompt", "0"], ["Completion", "0"], ["Total", "0"], ["Requests", "0"]]:
		var line: HBoxContainer = ui.hbox(6)
		var name_label: Label = ui.label(row[0], 12, ui.MUTED)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(name_label)
		line.add_child(ui.label(row[1], 12, ui.TEXT))
		usage.add_child(line)

	var storage: Array = ui.titled_card(
		"STORAGE AND PRIVACY",
		"Local-first by default",
		"Keys go to user://ritya_ai/secrets.cfg with owner-only permissions on Unix and app-private storage on Android. Environment overrides are supported for CI."
	)
	body.add_child(storage[0])
	var storage_body: VBoxContainer = storage[1]
	storage_body.add_child(ui.label("- API keys are never committed or sent in prompts.", 12, ui.TEXT))
	storage_body.add_child(ui.label("- Project files require explicit consent.", 12, ui.TEXT))
	storage_body.add_child(ui.label("- Remote endpoints use HTTPS; local HTTP is flagged.", 12, ui.TEXT))
	storage_body.add_child(ui.label("- Redirects to other hosts are blocked for authed calls.", 12, ui.TEXT))


func _field_label(text: String) -> Label:
	return ui.label(text, 10, ui.MUTED)
