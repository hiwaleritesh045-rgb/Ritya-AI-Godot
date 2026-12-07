extends SceneTree

## Headless validation for the Ritya AI GDScript bundle.
## Run after copying ../addon to addon_tests/addon:
##   godot --headless --path modules/ritya_ai/addon_tests --script res://run_tests.gd

var checks := 0
var failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var watchdog := Timer.new()
	watchdog.wait_time = 45.0
	watchdog.one_shot = true
	watchdog.timeout.connect(_on_watchdog_timeout)
	root.add_child(watchdog)
	watchdog.start()

	await process_frame
	_test_script_parsing("res://addon")

	var bootstrap_script: Script = load("res://addon/bootstrap.gd")
	check(bootstrap_script != null, "bootstrap.gd loads")

	var dock: Control = null
	if bootstrap_script != null:
		var bootstrap: Object = bootstrap_script.new()
		check(bootstrap != null, "bootstrap instantiates")
		if bootstrap != null:
			dock = bootstrap.build_dock(null)
			check(dock is Control, "build_dock returns a Control")
			if dock != null:
				root.add_child(dock)
				await process_frame
				var tabs := dock.find_child("Workspace", true, false) as TabContainer
				check(tabs != null, "workspace TabContainer exists")
				if tabs != null:
					check(tabs.get_tab_count() == 5, "five tabs are present")
					var titles: Array[String] = []
					for i in range(tabs.get_tab_count()):
						titles.append(tabs.get_tab_title(i))
					check(titles == ["Assistant", "3D Studio", "World", "Game", "Settings"], "tab titles are correct")

				var gen_button := _find_button(dock, "Generate with AI")
				check(gen_button != null, "Generate with AI button exists")
				if gen_button != null:
					check(gen_button.disabled, "Generate with AI is disabled until providers exist")

				var settings_test := _find_button(dock, "Test connection")
				check(settings_test != null, "Test connection button exists")
				if settings_test != null:
					check(settings_test.disabled, "Test connection is disabled in the UI shell")

				check(dock.get_combined_minimum_size().x <= 420, "dock fits a narrow panel (min width %.0f)" % dock.get_combined_minimum_size().x)
				dock.queue_free()
		if bootstrap != null:
			bootstrap.shutdown()

	await process_frame
	_report_and_quit()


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
