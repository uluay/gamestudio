# Technical Preferences

<!-- Populated by /setup-engine. Updated as the user makes decisions throughout development. -->
<!-- All agents reference this file for project-specific standards and conventions. -->

## Engine & Language

- **Engine**: Godot 4.6
- **Language**: GDScript (statically typed)
- **Rendering**: Mobile renderer (Vulkan, Forward Mobile), Android target
- **Physics**: Jolt (4.6 default). Hit detection with Area3D / ray queries; no heavy physics simulation for combat.

## Naming Conventions

- **Classes**: PascalCase (e.g., `PlayerController`)
- **Variables**: snake_case (e.g., `move_speed`)
- **Signals/Events**: snake_case, past tense (e.g., `health_changed`)
- **Files**: snake_case matching class (e.g., `player_controller.gd`)
- **Scenes/Prefabs**: PascalCase matching root node (e.g., `PlayerController.tscn`)
- **Constants**: UPPER_SNAKE_CASE (e.g., `MAX_HEALTH`)

## Performance Budgets

- **Target Framerate**: 60 fps (30 fps floor)
- **Frame Budget**: 16.6 ms
- **Draw Calls**: [TO BE CONFIGURED after first profiling on device]
- **Memory Ceiling**: ~1.5 GB
- **Lowest Device Class**: Mid-range Android (post-2020, 4 GB RAM)

## Testing

- **Framework**: GUT (Godot Unit Test)
- **Minimum Coverage**: [TO BE CONFIGURED]
- **Required Tests**: Balance formulas, gameplay systems, joystick/dash calculations, bot rules, networking (when added)

## Forbidden Patterns

- Hardcoded player count or player ID (online co-op must be addable later)
- Input coupled to simulation: hero actions are driven by an input stream; player and bots use the same interface
- Hardcoded gameplay values: keep them in external data (Resource/JSON), not in code

## Allowed Libraries / Addons

- GUT 9.6.1 (testing, `addons/gut/`). 9.7.x is incompatible with Godot 4.6.
- [Others: add as dependencies are approved]

## Architecture Decisions Log

- ADR-0001 (Proposed): Intent-based input and hero action interface — `docs/architecture/adr-0001-intent-based-input-and-hero-action-interface.md`
- ADR-0002 (Proposed): Godot project layout, fixed-step loop, placeholder 3D view — `docs/architecture/adr-0002-godot-project-layout-and-fixed-step-loop.md`
