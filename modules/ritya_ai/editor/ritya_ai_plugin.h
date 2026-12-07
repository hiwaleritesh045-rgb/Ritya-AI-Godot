/**************************************************************************/
/*  ritya_ai_plugin.h                                                     */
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

#pragma once

// Part of Ritya AI Godot Studio, an unofficial Godot Engine fork.
// Copyright (c) 2026 Ritya AI Godot Studio contributors.
// MIT licensed; see LICENSE.txt and NOTICE.md.

#include "core/object/script_language.h"
#include "core/variant/variant.h"
#include "editor/plugins/editor_plugin.h"

class EditorDock;

class RityaAIPlugin : public EditorPlugin {
	GDCLASS(RityaAIPlugin, EditorPlugin);

	EditorDock *dock = nullptr;
	Ref<Script> bootstrap_script;
	Variant bootstrap_instance;
	String bundle_dir;

	Error _extract_bundle();
	void _create_dock();
	void _create_fallback_dock(const String &p_message);
	void _clear_dock();

protected:
	void _notification(int p_what) override;

public:
	RityaAIPlugin();
	~RityaAIPlugin();

	void clear() override;
};
