# Development status — Indian Driving Simulator overhaul

Baseline: commit `f58d7b0` (tag `baseline-v0`). Baseline benchmark: 144.0 mean FPS, 654 draws,
5.19M primitives, 6.92 ms median / 8.64 ms p95 on RTX 4060 Laptop, 1920x1080, preset 0,
`tests/benchmark.gd` (120 frames after 40 warm-up, Vireo GT street run).

## Workstreams

| Area | Owner | Status | Notes |
|---|---|---|---|
| Vehicle assets (CC BY 4.0 Vinish models, RHD mirror, plates, manifest) | subagent | in progress | `assets/vehicles/`, `assets/traffic_vehicles/` |
| Indian vehicle spec research | subagent | in progress | `docs/vehicle_specs_research.md` |
| Engine / ambience audio rework | subagent | in progress | `scripts/engine_audio.gd`, `scripts/ambience_audio.gd` |
| World / streets / weather / graphics overhaul | subagent | in progress | `scripts/world.gd`, `streets.gd`, `greenery.gd`, `atmosphere.gd`, shaders |
| Pedestrians / citizens | subagent | in progress | `scripts/pedestrians.gd`, people assets |
| Vehicle catalog + drivetrain + 4-wheel chassis physics | parent | in progress | `scripts/car_data.gd`, `drivetrain.gd`, `car.gd` |
| Vehicle visual rig (RHD interior, wheels, lights, paint) | parent | pending | `scripts/vehicle_visual.gd` |
| Main integration, cameras, HUD, menus, garage | parent | pending | `main.gd`, `hud.gd`, `menu.gd` |
| Traffic AI overhaul | parent | pending | `scripts/traffic.gd` |
| Tests, benchmarks, screenshots, README/CREDITS | parent | pending | |

## Baseline facts

- Godot 4.8 stable, Vulkan Forward+, RTX 4060 Laptop.
- Existing tests all exit 0 (headless): gears, lugging, handling, traffic_test, sim_test (informational).
- Known baseline bugs: impact/haptics stuck for keyboard players, sim_test has no assertions and
  drives off the map, naming inconsistency (Clutch & Gears / Indian Driving Simulator).
- Engine executables and `.work/` are ignored; repo pushes to https://github.com/Gyrusk/Car-Game.git.
