extends RefCounted

## Shared visual language for the Ritya AI dock.
## Built entirely in code so the UI survives engine upgrades without .tscn churn.

const ACCENT := Color(0.176, 0.831, 0.749)
const ACCENT_TEXT := Color(0.016, 0.137, 0.122)
const BG := Color(0.043, 0.067, 0.094)
const BG_CARD := Color(0.063, 0.102, 0.141)
const BG_CARD_ALT := Color(0.051, 0.086, 0.125)
const BORDER := Color(0.133, 0.196, 0.263)
const TEXT := Color(0.910, 0.945, 0.973)
const MUTED := Color(0.541, 0.627, 0.706)
const WARN := Color(0.984, 0.749, 0.141)
const OK := Color(0.204, 0.827, 0.600)

## Single-line labels never shrink below this width; long text is ellipsized.
const MIN_LABEL_WIDTH := 80.0
## Wrapped paragraphs keep at least this width so words are never broken per character.
const MIN_WRAP_WIDTH := 120.0


static func stylebox(bg: Color, border: Color, radius: int = 8, border_width: int = 1, margin: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin
	return sb


static func card(bg: Color = BG_CARD, border: Color = BORDER, radius: int = 10, margin: int = 12) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", stylebox(bg, border, radius, 1, margin))
	return panel


static func vbox(separation: int = 8) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


static func hbox(separation: int = 8) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


static func hflow(separation: int = 6) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", separation)
	flow.add_theme_constant_override("v_separation", separation)
	return flow


static func label(text: String, size: int = 13, color: Color = TEXT) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl.clip_text = true
	lbl.custom_minimum_size.x = MIN_LABEL_WIDTH
	return lbl


static func paragraph(text: String, size: int = 12, color: Color = MUTED) -> Label:
	var lbl := label(text, size, color)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	lbl.clip_text = false
	lbl.custom_minimum_size.x = MIN_WRAP_WIDTH
	return lbl


static func title(text: String, size: int = 16) -> Label:
	return label(text, size, TEXT)


static func muted(text: String, size: int = 12) -> Label:
	return paragraph(text, size, MUTED)


static func pill(text: String, color: Color = MUTED) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := stylebox(color.darkened(0.68), color.darkened(0.4), 9, 1, 6)
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	panel.add_theme_stylebox_override("panel", sb)
	var lbl := label(text, 10, color)
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	panel.add_child(lbl)
	return panel


static func button(text: String, primary: bool = false) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 44)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if primary:
		btn.add_theme_stylebox_override("normal", stylebox(ACCENT, ACCENT, 7, 0, 10))
		btn.add_theme_stylebox_override("hover", stylebox(ACCENT.lightened(0.08), ACCENT.lightened(0.08), 7, 0, 10))
		btn.add_theme_stylebox_override("pressed", stylebox(ACCENT.darkened(0.12), ACCENT.darkened(0.12), 7, 0, 10))
		btn.add_theme_stylebox_override("disabled", stylebox(BG_CARD_ALT, BORDER, 7, 1, 10))
		btn.add_theme_color_override("font_color", ACCENT_TEXT)
		btn.add_theme_color_override("font_hover_color", ACCENT_TEXT)
		btn.add_theme_color_override("font_pressed_color", ACCENT_TEXT)
		btn.add_theme_color_override("font_disabled_color", MUTED)
	return btn


static func titled_card(eyebrow: String, heading: String, description: String = "") -> Array:
	var panel := card()
	var body := vbox(6)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(body)
	if not eyebrow.is_empty():
		body.add_child(label(eyebrow.to_upper(), 10, ACCENT))
	if not heading.is_empty():
		body.add_child(title(heading, 15))
	if not description.is_empty():
		body.add_child(muted(description))
	return [panel, body]


static func divider() -> ColorRect:
	var line := ColorRect.new()
	line.color = BORDER
	line.custom_minimum_size = Vector2(0, 1)
	return line


static func preview(text: String, min_height: int = 160) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, min_height)
	panel.add_theme_stylebox_override("panel", stylebox(BG_CARD_ALT, BORDER, 8, 1, 12))
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(center)
	var lbl := muted(text, 11)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center.add_child(lbl)
	return panel


static func populate_page(scroll: ScrollContainer) -> VBoxContainer:
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	scroll.add_child(margin)
	var body := vbox(12)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(body)
	return body


static func section_header(eyebrow: String, heading: String, description: String) -> VBoxContainer:
	var box := vbox(4)
	box.add_child(label(eyebrow, 10, ACCENT))
	box.add_child(title(heading, 17))
	box.add_child(muted(description))
	return box
