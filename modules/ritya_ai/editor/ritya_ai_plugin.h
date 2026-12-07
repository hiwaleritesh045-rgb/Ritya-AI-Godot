/**************************************************************************/
/*  ritya_ai_plugin.h                                                     */
/*                                                                        */
/*  Part of Ritya AI Godot Studio, an unofficial Godot Engine fork.       */
/*  Copyright (c) 2026 Ritya AI Godot Studio contributors.                */
/*  MIT licensed; see LICENSE.txt and NOTICE.md.                          */
/**************************************************************************/

#pragma once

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
