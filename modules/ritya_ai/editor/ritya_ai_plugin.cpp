/**************************************************************************/
/*  ritya_ai_plugin.cpp                                                   */
/**************************************************************************/
/*                         This file is part of:                          */
/*                             GODOT ENGINE                               */
/*                        https://godotengine.org                         */
/**************************************************************************/
/* Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md). */
/* Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.                  */
/*                                                                        */
/* Permission is hereby granted, free of charge, to any person obtaining  */
/* a copy of this software and associated documentation files (the        */
/* "Software"), to deal in the Software without restriction, including    */
/* without limitation the rights to use, copy, modify, merge, publish,    */
/* distribute, sublicense, and/or sell copies of the Software, and to     */
/* permit persons to whom the Software is furnished to do so, subject to  */
/* the following conditions:                                              */
/*                                                                        */
/* The above copyright notice and this permission notice shall be         */
/* included in all copies or substantial portions of the Software.        */
/*                                                                        */
/* THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,        */
/* EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF     */
/* MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. */
/* IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY   */
/* CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,   */
/* TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE      */
/* SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.                 */
/**************************************************************************/

// Part of Ritya AI Godot Studio, an unofficial Godot Engine fork.
// Copyright (c) 2026 Ritya AI Godot Studio contributors.
// MIT licensed; see LICENSE.txt and NOTICE.md.

#include "ritya_ai_plugin.h"

#include "ritya_ai_bundle.gen.h"

#include "core/config/project_settings.h"
#include "core/error/error_macros.h"
#include "core/io/dir_access.h"
#include "core/io/file_access.h"
#include "core/io/resource_loader.h"
#include "core/object/callable_mp.h"
#include "core/string/print_string.h"
#include "editor/docks/editor_dock.h"
#include "editor/docks/editor_dock_manager.h"
#include "scene/gui/box_container.h"
#include "scene/gui/control.h"
#include "scene/gui/label.h"
#include "servers/text/text_server.h"

RityaAIPlugin::RityaAIPlugin() {
	print_line("RITYA_AI: module loaded");
}

RityaAIPlugin::~RityaAIPlugin() {
	_clear_dock();
}

void RityaAIPlugin::_notification(int p_what) {
	EditorPlugin::_notification(p_what);

	switch (p_what) {
		case NOTIFICATION_ENTER_TREE: {
			if (!dock) {
				callable_mp(this, &RityaAIPlugin::_create_dock).call_deferred();
			}
		} break;
		case NOTIFICATION_EXIT_TREE: {
			_clear_dock();
		} break;
		default:
			break;
	}
}

Error RityaAIPlugin::_extract_bundle() {
	bundle_dir = "user://ritya_ai/bundle/" + String(ritya_bundle_hash).substr(0, 16);
	const String marker = bundle_dir.path_join(".ready");

	if (FileAccess::exists(marker)) {
		return OK;
	}

	for (int i = 0; i < ritya_bundle_file_count; i++) {
		const RityaBundleFile &file = ritya_bundle_files[i];
		const String rel = String(file.path);

		// The bundle is generated from our own sources, but validate anyway:
		// a corrupted or tampered build must not escape the cache directory.
		if (rel.is_empty() || rel.begins_with("/") || rel.contains("..") || rel.contains("\\") || rel.contains(":")) {
			ERR_PRINT("Ritya AI: rejected unsafe bundle path: " + rel);
			return ERR_INVALID_DATA;
		}

		const String dst = bundle_dir.path_join(rel);
		const String dir = dst.get_base_dir();
		Error err = DirAccess::make_dir_recursive_absolute(ProjectSettings::get_singleton()->globalize_path(dir));
		if (err != OK && err != ERR_ALREADY_EXISTS) {
			ERR_PRINT("Ritya AI: could not create bundle directory: " + dir);
			return err;
		}

		Ref<FileAccess> f = FileAccess::open(dst, FileAccess::WRITE);
		if (f.is_null()) {
			ERR_PRINT("Ritya AI: could not write bundle file: " + dst);
			return ERR_CANT_CREATE;
		}
		f->store_buffer(file.data, file.size);
		if (f->get_error() != OK) {
			ERR_PRINT("Ritya AI: write failed for bundle file: " + dst);
			return f->get_error();
		}
	}

	Ref<FileAccess> marker_file = FileAccess::open(marker, FileAccess::WRITE);
	if (marker_file.is_null()) {
		ERR_PRINT("Ritya AI: could not write bundle marker: " + marker);
		return ERR_CANT_CREATE;
	}
	marker_file->store_string(RITYA_BUNDLE_VERSION);

	print_line("RITYA_AI: extracted addon bundle to " + bundle_dir);
	return OK;
}

void RityaAIPlugin::_create_fallback_dock(const String &p_message) {
	VBoxContainer *box = memnew(VBoxContainer);
	box->set_name("Ritya AI");

	Label *title = memnew(Label);
	title->set_text("Ritya AI");
	box->add_child(title);

	Label *message = memnew(Label);
	message->set_text(p_message);
	message->set_autowrap_mode(TextServer::AUTOWRAP_WORD_SMART);
	box->add_child(message);

	dock = memnew(EditorDock);
	dock->set_title("Ritya AI");
	dock->set_layout_key("ritya_ai");
	dock->set_global(true);
	dock->set_closable(true);
	dock->set_default_slot(EditorDock::DOCK_SLOT_RIGHT_BL);
	dock->set_custom_minimum_size(Vector2(360, 0));
	dock->add_child(box);

	if (EditorDockManager::get_singleton()) {
		EditorDockManager::get_singleton()->add_dock(dock);
	}
}

void RityaAIPlugin::_create_dock() {
	if (dock || !is_inside_tree()) {
		return;
	}

	const Error err = _extract_bundle();
	if (err != OK) {
		_create_fallback_dock("The embedded UI bundle could not be extracted. Check editor logs for details.");
		return;
	}

	const String bootstrap_path = bundle_dir.path_join("bootstrap.gd");
	bootstrap_script = ResourceLoader::load(bootstrap_path);
	if (bootstrap_script.is_null()) {
		ERR_PRINT("Ritya AI: failed to load bootstrap script: " + bootstrap_path);
		_create_fallback_dock("The Ritya AI bootstrap script could not be loaded. Check editor logs for details.");
		return;
	}

	Variant instance = bootstrap_script->call("new");
	if (instance.get_type() != Variant::OBJECT) {
		ERR_PRINT("Ritya AI: bootstrap script did not return an object.");
		_create_fallback_dock("The Ritya AI bootstrap script is invalid.");
		return;
	}

	Object *bootstrap = instance.get_validated_object();
	if (!bootstrap || !bootstrap->has_method("build_dock")) {
		ERR_PRINT("Ritya AI: bootstrap object has no build_dock() method.");
		_create_fallback_dock("The Ritya AI bootstrap interface is invalid.");
		return;
	}

	bootstrap_instance = instance;
	Variant result = bootstrap->call("build_dock", Variant(this));
	Control *control = Object::cast_to<Control>(result.get_validated_object());
	if (!control) {
		ERR_PRINT("Ritya AI: build_dock() did not return a Control.");
		bootstrap_instance = Variant();
		bootstrap_script.unref();
		_create_fallback_dock("The Ritya AI interface failed to build.");
		return;
	}

	control->set_name("Ritya AI");
	dock = memnew(EditorDock);
	dock->set_title("Ritya AI");
	dock->set_layout_key("ritya_ai");
	dock->set_global(true);
	dock->set_closable(true);
	dock->set_default_slot(EditorDock::DOCK_SLOT_RIGHT_BL);
	dock->set_custom_minimum_size(Vector2(360, 0));
	dock->add_child(control);

	if (EditorDockManager::get_singleton()) {
		EditorDockManager::get_singleton()->add_dock(dock);
	}

	print_line("RITYA_AI: dock ready");
}

void RityaAIPlugin::_clear_dock() {
	if (bootstrap_instance.get_type() == Variant::OBJECT) {
		Object *bootstrap = bootstrap_instance.get_validated_object();
		if (bootstrap && bootstrap->has_method("shutdown")) {
			bootstrap->call("shutdown");
		}
	}
	bootstrap_instance = Variant();
	bootstrap_script.unref();

	if (dock) {
		if (EditorDockManager::get_singleton()) {
			EditorDockManager::get_singleton()->remove_dock(dock);
		}
		memdelete(dock);
		dock = nullptr;
	}
}

void RityaAIPlugin::clear() {
	_clear_dock();
}
