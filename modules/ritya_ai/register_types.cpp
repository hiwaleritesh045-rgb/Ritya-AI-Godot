/**************************************************************************/
/*  register_types.cpp                                                    */
/*                                                                        */
/*  Part of Ritya AI Godot Studio, an unofficial Godot Engine fork.       */
/*  Copyright (c) 2026 Ritya AI Godot Studio contributors.                */
/*  MIT licensed; see LICENSE.txt and NOTICE.md.                          */
/**************************************************************************/

#include "register_types.h"

#ifdef TOOLS_ENABLED
#include "editor/plugins/editor_plugin.h"
#include "editor/ritya_ai_plugin.h"
#endif

void initialize_ritya_ai_module(ModuleInitializationLevel p_level) {
#ifdef TOOLS_ENABLED
	if (p_level == MODULE_INITIALIZATION_LEVEL_EDITOR) {
		EditorPlugins::add_by_type<RityaAIPlugin>();
	}
#else
	(void)p_level;
#endif
}

void uninitialize_ritya_ai_module(ModuleInitializationLevel p_level) {
	(void)p_level;
}
