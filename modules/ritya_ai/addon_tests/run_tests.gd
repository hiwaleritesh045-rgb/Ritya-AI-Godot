extends SceneTree

## Headless validation for the Ritya AI GDScript bundle.
## Run after copying ../addon to addon_tests/addon:
##   godot --headless --path modules/ritya_ai/addon_tests --script res://run_tests.gd

const MIN_LABEL_WIDTH := 80.0
const MIN_WRAP_WIDTH := 120.0
const MIN_DOCK_WIDTH := 360.0
const TOUCH_HEIGHT := 44.0
const WIDTHS := [280, 360, 480]

var checks := 0
var failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var watchdog := Timer.new()
	watchdog.wait_time = 60.0
	watchdog.one_shot = true
	watchdog.timeout.connect(_on_watchdog_timeout)
	root.add_child(watchdog)
	watchdog.start()

	await process_frame
	_test_script_parsing("res://addon")

	var bootstrap_script: Script = load("res://addon/bootstrap.gd")
	check(bootstrap_script != null, "bootstrap.gd loads")

	if bootstrap_script != null:
		var bootstrap: Object = bootstrap_script.new()
		check(bootstrap != null, "bootstrap instantiates")
		if bootstrap != null:
			var dock: Control = bootstrap.build_dock(null)
			check(dock is Control, "build_dock returns a Control")
			if dock != null:
				root.add_child(dock)
				await process_frame
				await process_frame
				_test_structure(dock)
				await _test_expand(dock)
				dock.queue_free()
				await process_frame
			bootstrap.shutdown()

		for width in WIDTHS:
			await _test_width(bootstrap_script, width)

	await process_frame
	_report_and_quit()


func _test_structure(dock: Control) -> void:
	check(dock is ScrollContainer, "dock root is a ScrollContainer")
	var scroll := dock as ScrollContainer
	check(scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "dock does not scroll horizontally")
	check(scroll.custom_minimum_size.x >= MIN_DOCK_WIDTH, "dock minimum width is at least 360 px")
	check(dock.get_combined_minimum_size().x >= MIN_DOCK_WIDTH, "dock combined minimum width is at least 360 px")

	var tabs := dock.find_child("Workspace", true, false) as TabContainer
	check(tabs != null, "workspace TabContainer exists")
	if tabs != null:
		check(tabs.get_tab_count() == 5, "five tabs are present")
		check(not tabs.are_tabs_visible(), "built-in tab bar is hidden in favour of the touch strip")
		var titles: Array[String] = []
		for i in range(tabs.get_tab_count()):
			titles.append(tabs.get_tab_title(i))
		check(titles == ["Assistant", "3D Studio", "World", "Game", "Settings"], "tab titles are correct")

	var tab_scroll := dock.find_child("TabBarScroll", true, false) as ScrollContainer
	check(tab_scroll != null, "tab strip is scrollable")
	if tab_scroll != null:
		check(tab_scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED, "tab strip allows horizontal scrolling")
		var tab_buttons := tab_scroll.find_children("*", "Button", true, false)
		check(tab_buttons.size() == 5, "five touch tab buttons exist")
		for node in tab_buttons:
			var button := node as Button
			check(button.custom_minimum_size.y >= TOUCH_HEIGHT, "tab button '%s' is at least 44 px tall" % button.text)

	var title := _find_label(dock, "Ritya AI Godot Studio")
	check(title != null, "full product title is present")
	if title != null:
		check(title.autowrap_mode == TextServer.AUTOWRAP_OFF, "product title is single-line")
		check(title.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS, "product title uses ellipsis")

	var version := dock.find_child("VersionLabel", true, false) as Label
	check(version != null, "version label exists")
	if version != null:
		check(version.autowrap_mode == TextServer.AUTOWRAP_OFF, "version label is single-line")
		check(version.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS, "version label uses ellipsis")

	var expand := _find_button(dock, "Expand")
	check(expand != null, "Expand button exists")
	if expand != null:
		check(expand.custom_minimum_size.y >= TOUCH_HEIGHT, "Expand button is at least 44 px tall")

	var gen_button := _find_button(dock, "Generate with AI")
	check(gen_button != null, "Generate with AI button exists")
	if gen_button != null:
		check(gen_button.disabled, "Generate with AI is disabled until providers exist")

	var settings_test := _find_button(dock, "Test connection")
	check(settings_test != null, "Test connection button exists")
	if settings_test != null:
		check(settings_test.disabled, "Test connection is disabled in the UI shell")


func _test_expand(dock: Control) -> void:
	var expand := _find_button(dock, "Expand")
	if expand == null:
		return
	expand.emit_signal("pressed")
	await process_frame
	await process_frame

	var overlay := root.get_node_or_null("RityaAIExpanded") as Control
	check(overlay != null, "Expand opens a full-screen overlay")
	if overlay != null:
		check(overlay.size.x > 0 and overlay.size.y > 0, "full-screen overlay has a usable size")
		var close := _find_button(overlay, "Close")
		check(close != null, "full-screen overlay has a Close button")
		if close != null:
			close.emit_signal("pressed")
			await process_frame
			await process_frame
			check(root.get_node_or_null("RityaAIExpanded") == null, "Close removes the full-screen overlay")


func _test_width(bootstrap_script: Script, width: int) -> void:
	var bootstrap: Object = bootstrap_script.new()
	if bootstrap == null:
		check(false, "bootstrap instantiates at %d px" % width)
		return
	var dock: Control = bootstrap.build_dock(null)
	if dock == null:
		check(false, "dock builds at %d px" % width)
		bootstrap.shutdown()
		return

	root.add_child(dock)
	dock.size = Vector2(width, 720)
	await process_frame
	await process_frame

	var expected := maxf(float(width), MIN_DOCK_WIDTH)
	check(dock.size.x >= expected - 1.0, "dock keeps at least %.0f px at a %d px request (actual %.0f)" % [expected, width, dock.size.x])

	var tabs := dock.find_child("Workspace", true, false) as TabContainer
	if tabs == null:
		check(false, "workspace exists at %d px" % width)
	else:
		for i in range(tabs.get_tab_count()):
			tabs.current_tab = i
			await process_frame
			await process_frame
			var problems: Array[String] = []
			_collect_label_problems(dock, problems)
			check(problems.is_empty(), "%d px / %s: labels readable and >= 80 px" % [width, tabs.get_tab_title(i)])
			for problem in problems:
				printerr("  " + problem)

	dock.queue_free()
	await process_frame
	bootstrap.shutdown()


func _collect_label_problems(node: Node, problems: Array[String]) -> void:
	if node is Label:
		var label := node as Label
		if label.is_visible_in_tree():
			var snippet := label.text.replace("\n", " ").strip_edges()
			if snippet.length() > 36:
				snippet = snippet.substr(0, 33) + "..."
			if label.size.x < MIN_LABEL_WIDTH - 0.5:
				problems.append("label '%s' width %.1f < %.0f" % [snippet, label.size.x, MIN_LABEL_WIDTH])
			if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
				if label.text_overrun_behavior != TextServer.OVERRUN_TRIM_ELLIPSIS:
					problems.append("single-line label '%s' does not use ellipsis" % snippet)
			else:
				if label.size.x < MIN_WRAP_WIDTH - 0.5:
					problems.append("wrapped label '%s' width %.1f < %.0f" % [snippet, label.size.x, MIN_WRAP_WIDTH])
				var longest := _longest_word_width(label)
				if label.size.x < longest - 0.5:
					problems.append("label '%s' width %.1f < longest word %.1f (per-character wrap)" % [snippet, label.size.x, longest])
	for child in node.get_children():
		_collect_label_problems(child, problems)


func _longest_word_width(label: Label) -> float:
	var font: Font = label.get_theme_font("font")
	if font == null:
		return 0.0
	var font_size: int = label.get_theme_font_size("font_size")
	var longest := 0.0
	var text := label.text.replace("\n", " ")
	for word in text.split(" ", false):
		var word_width: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if word_width > longest:
			longest = word_width
	return longest


func _test_script_parsing(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	check(dir != null, "open " + dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if file_name.begins_with("."):
			file_name = dir.get_next()
			continue
		var full_path := dir_path.path_join(file_name)
		if dir.current_is_dir():
			_test_script_parsing(full_path)
		elif file_name.ends_with(".gd"):
			var script: Script = load(full_path)
			var parsed := script != null
			if parsed:
				parsed = script.reload() == OK
			check(parsed, "parses " + full_path)
		file_name = dir.get_next()
	dir.list_dir_end()


func _on_watchdog_timeout() -> void:
	printerr("RITYA_AI_TESTS: timed out")
	quit(2)


func _find_button(node: Node, text: String) -> Button:
	if node is Button and node.text == text:
		return node
	for child in node.get_children():
		var found := _find_button(child, text)
		if found != null:
			return found
	return null


func _find_label(node: Node, text: String) -> Label:
	if node is Label and node.text == text:
		return node
	for child in node.get_children():
		var found := _find_label(child, text)
		if found != null:
			return found
	return null


func check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("PASS: " + message)
	else:
		failures.append(message)
		printerr("FAIL: " + message)


func _report_and_quit() -> void:
	print("")
	if failures.is_empty():
		print("RITYA_AI_TESTS: %d checks passed" % checks)
		quit(0)
	else:
		printerr("RITYA_AI_TESTS: %d/%d checks failed" % [failures.size(), checks])
		for failure in failures:
			printerr("  - " + failure)
		quit(1)
