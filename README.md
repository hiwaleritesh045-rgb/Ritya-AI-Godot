# Ritya AI Godot Studio

An unofficial, AI-augmented fork of the [Godot Engine](https://godotengine.org), built for 2D and 3D game development with AI assistance integrated into the editor.

> **Status: Phase 1 complete.** The engine source is forked and audited; branding, AI features, and Android builds are being implemented in staged milestones. This repository does not yet ship a working AI editor build. See [Roadmap](#roadmap) and [docs/PHASE_1_REPORT.md](docs/PHASE_1_REPORT.md).

- **Upstream:** [godotengine/godot](https://github.com/godotengine/godot), tag `4.7.2-stable` (commit `ed1daf0f`)
- **This fork:** [hiwaleritesh045-rgb/Ritya-AI-Godot](https://github.com/hiwaleritesh045-rgb/Ritya-AI-Godot)
- **License:** MIT, inherited from Godot. Original copyright notices are preserved. See [LICENSE.txt](LICENSE.txt) and [NOTICE.md](NOTICE.md).
- **Not affiliated with the Godot Foundation.** "Godot" is used descriptively to identify the upstream engine.

---

## Vision

Ritya AI Godot Studio adds a native **Ritya AI** workspace to Godot:

| Area | Planned capability |
|---|---|
| AI Assistant | Chat, GDScript/C++ generation, code explanation, project-aware analysis, error detection, diff-based fixes, optimization |
| AI Settings | Provider selection, custom endpoints, models, temperature, connection tests, token usage, key management |
| AI 3D Model Studio | Text-to-3D jobs through configurable external providers, preview, import, save into the project |
| AI World Builder | Natural-language terrain, roads, buildings, vegetation, lighting, levels |
| Create Game with AI | Project scaffolding, scenes, controllers, UI, camera, collision, lighting, playable prototype |
| AI NPC System | Personalities, dialogue generation, pathfinding, offline fallback |
| Code Editor | AI actions alongside Godot's existing script editor, diff approval, error highlighting |
| Android | ARM64 editor APK with Ritya branding, dark UI, AI settings, project management, export support |

Generated code, scenes, and assets are **previewed and applied only after explicit approval**. AI providers never receive project files without user consent.

---

## Current status

| Phase | Description | Status |
|---|---|---|
| 1 | Clone, audit, architecture, roadmap, fork setup | ✅ Complete |
| 2 | Ritya branding and editor UI shell | 🔄 In progress (code + CI validation) |
| 3 | AI provider and settings system | ⬜ Planned |
| 4 | AI coding assistant + script editor actions | ⬜ Planned |
| 5 | AI 3D Model Studio | ⬜ Planned |
| 6 | AI World Builder | ⬜ Planned |
| 7 | Create Game with AI + NPC system | ⬜ Planned |
| 8 | Android ARM64 validation | ⬜ Planned |
| 9 | APK build (local or GitHub Actions) | ⬜ Planned |
| 10 | Source + verified APK release on GitHub | ⬜ Planned |

Detailed acceptance criteria and test plans: [docs/ROADMAP.md](docs/ROADMAP.md).

---

## Repository layout

Upstream Godot is kept intact. Ritya additions are isolated and easy to rebase:

```
modules/ritya_ai/        Ritya AI engine module (C++ bootstrap + embedded UI)
  addon/                 GDScript UI and feature code (also runnable standalone for tests)
  editor/                Native EditorPlugin bootstrap
docs/                    Architecture, roadmap, build, provider, security docs
.github/workflows/       CI builds and release automation (added in later phases)
LICENSE.txt              Original Godot MIT license (unmodified)
NOTICE.md                Attribution for upstream and Ritya changes
```

No upstream files are deleted or replaced. Branding touches the smallest practical set of engine files and every change is recorded in [docs/MODIFICATIONS.md](docs/MODIFICATIONS.md).

---

## Building

> The current development device (Android/Pocket Linux, Cortex-A55, 7.2 GB RAM, no C++ toolchain or NDK) is not suitable for compiling the engine locally. Builds are validated on GitHub Actions Linux runners.

See [docs/BUILDING.md](docs/BUILDING.md) for:

- Linux editor build (`scons platform=linuxbsd target=editor`)
- Android ARM64 editor APK build (SDK 36, NDK 29.0.14206865, JDK 17)
- Running engine and GDScript tests
- CI workflow usage

---

## AI provider configuration

Planned settings live under **Editor → Editor Settings → Ritya AI** and `user://ritya_ai/settings.cfg`.

- OpenAI-compatible APIs
- OpenRouter-compatible APIs
- Local endpoints (Ollama, LM Studio, llama.cpp server)
- Custom adapters for additional providers

Supported credential sources: settings UI or environment variables (for CI). API keys are never hardcoded, logged, or committed. Details: [docs/AI_PROVIDERS.md](docs/AI_PROVIDERS.md).

---

## Security and privacy

- API keys stored in app-private storage with restricted permissions.
- No project uploads without explicit user confirmation.
- Redacted logs and error messages.
- AI changes applied through preview + approval, with undo support.
- External 3D generation only when a provider is configured; the editor never fakes generated assets.

See [docs/SECURITY.md](docs/SECURITY.md).

---

## Roadmap

The full staged plan, including risks and verification gates, is in [docs/ROADMAP.md](docs/ROADMAP.md). The short version:

1. **Phase 1** — audit, fork, documentation, architecture ✅
2. **Phase 2** — branding, dark Ritya theme, AI dock shell, splash/icon
3. **Phase 3** — provider abstraction, secure settings, model discovery, connection test
4. **Phase 4** — assistant chat, code generation/explanation, project context, diff approval
5. **Phase 5** — job-based 3D generation providers, preview/import pipeline
6. **Phase 6** — deterministic world generation with LLM planning
7. **Phase 7** — game scaffolding, NPC tools, offline dialogue fallback
8. **Phase 8** — Android ARM64 build and device validation
9. **Phase 9** — signed APK via GitHub Actions
10. **Phase 10** — verified release, docs, changelog

Each phase is built and tested before the next begins. Features are not announced as working until they have been exercised.

---

## Contributing / syncing upstream

This fork tracks Godot `4.7.2-stable` on branch `ritya-ai-studio`.

```bash
git remote add upstream https://github.com/godotengine/godot.git
git fetch upstream --tags
git rebase 4.7.2-stable   # keep Ritya commits on top of the stable baseline
```

Ritya code is MIT-licensed. By contributing you agree to license your changes under the same terms.

---

## Acknowledgements

Godot Engine is created by Juan Linietsky, Ariel Manzur, and the Godot community. This project would not exist without their work. All upstream copyright notices and the MIT license remain in effect.

The original upstream README is preserved at [docs/UPSTREAM_README.md](docs/UPSTREAM_README.md).
