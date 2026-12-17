# Independent Progress Audit — Indian Driving Simulator Overhaul (Final)

**Final re-check:** 2026-12-17 23:45 IST (read-only inspection; only this file was modified)
**Repo state:** HEAD `835e556` (`main` == `origin/main`, working tree clean apart from this file).
Overhaul is in commits `f3bb3ff` + `dde17aa` (+ cleanup `835e556`), 1573 tracked files.
**Preliminary audit (23:32, pre-commit): 81%.** Revised after wrap-up below.

## Final status

| Phase | Percent | Evidence | Remaining honest gap |
|---|---:|---|---|
| 1. Vehicles & RHD interiors | 88% | 8 RHD Vinish.Dev CC BY 4.0 GLBs + manifests + HSRP plate atlases + interior textures; `vehicle_visual.gd` wheel detach/steer/spin, steering wheel, paint, glass, emissive lamps, spotlights, anchors; `fleet_test.gd` passes on fresh clone; full 8-car spec table + gallery links in README (interiors/exterior documented). | 5 unique body shells for 8 cars (3 share off-roader base, 2 share luxury SUV base, documented); no animated gear lever/pedals, dashboard dials are static artwork, no live mirrors, wipers modelled but static, no windscreen rain/dirt; full detail shots (rear/side/wheel/dashboard) only for 2 of 8 cars. |
| 2. Manual drivetrain & chassis physics | 93% | `drivetrain.gd` + `car.gd` + `haptics.gd` unchanged from preliminary audit (torque curve, friction, governor, launch assist, turbo, limiter, lug/stall, bump start, clutchless rev-match, clutch heat/fade/wear, over-rev; 4-wheel omega, combined-slip tyres, wet grip/water drag, Ackermann, 3-DOF sprung body, per-wheel ABS, 4WD 2H/4H/4L); README documents verified behaviours; `gears`, `fleet_test`, `handling` pass on fresh clone. | Open diffs only (locked centre in 4H/4L), no tyre thermal/wear, hydroplaning simplified, off-road traction simplified, some torque curves are estimates (all documented); open diff / no tyre temperatures remain roadmap items. |
| 3. Indian open world | 86% | Unchanged world code (`world*.gd`, `streets.gd`, `greenery.gd`, 8 shaders, 64 MB assets): city grid + landmarks, ring road + 4 highways, toll, pumps, roundabouts, bridges, railway, metro, lake/river, village, fields, ghat road, 3,600+ trees, speed breakers/potholes tied to physics, chunked/MultiMesh rendering. README's world section matches the code. | Still startup-built (~8.5–9.5 s) with chunk/LOD visibility culling rather than background streaming; puddle look is shader-driven (no discrete puddle meshes/water physics); building kits repeat; horizon clouds stylized (all in README Known limitations). |
| 4. Traffic, pedestrians, riders | 70% | 192 vehicles on 6 left-hand circuits with car-following, grid-junction signals, overtaking lane + order splice, yielding, collisions; lamps now merged (2 draws/vehicle); 18 riders wired on 3 inner loops; crowds with 8 rigged + 7 Mint models, ~296 nearby actors, gestures/queues/chai carts; `traffic_test` passes on fresh clone; README accurately scopes what AI does and does not do. | Traffic still fixed circuits — no arbitrary junction/roundabout router or U-turns; 7 extra traffic GLBs available but not spawned (dead premium code removed, feature not delivered); riders visual-only (no collision); pedestrians pavement/standing only — no crossing, avoidance or vehicle interaction; `traffic_test` still asserts only `min_gap > 0` (last log 0.27 m) and does not assert overtaking or signal stops. |
| 5. Graphics, lighting, weather, audio, feedback | 86% | Unchanged: AgX, SSAO/SSIL/SSR/volumetric fog (Ultra), TAA/FXAA, live cycle + 5 time presets, 6 weather states with transitions, wet shader with puddle ripples, rain/splash particles, lightning + thunder, quality presets; sky/terrain/water/building/foliage shaders; synthesized per-engine audio + city/country/rain ambience + haptics; skid marks/sparks/smoke; 32-shot gallery rendered from the game. | No animated wipers, windscreen rain droplets or glass clearing; mirrors static/non-functional; no dynamic vehicle dirt; audio is stylized synthesis, not per-model recordings (documented). |
| 6. Menus, garage, cameras, HUD, customization | 82% | Unchanged: `menu.gd` live 3D garage background, vehicle card, torque/power graph, paint chips, controller monitor, 21 persistent settings; 7 cameras + 4 seat presets + FOV; `hud.gd` cluster, minimap, compass, pedals/bite marker, telltales, 3 HUD modes; `input_test.gd` passes on fresh clone. | Customization is still paint-only (+ load, A/C, seat, FOV, HUD); no upgrades/tuning, wheel/interior options, photo mode, or standalone garage scene (documented as roadmap). |
| 7. Optimization, testing, screenshots, docs, GitHub | 90% | Benchmark sweep recorded and matched in README (Ultra day 91.3/57.9/1007; High 102.4/68.6/865; Perf 101.7/63.5/847; night 92.5; light rain 83.9; monsoon 99.3; fog 90.1; 120+ Perf target honestly marked missed); traffic lamp merge + dead code removal; README fully rewritten (features, controls, tests, benchmarks, architecture, known limitations, roadmap); CREDITS renumbered and rider note fixed; old tests removed; `bake_citizens.gd` in `tools/`; `.gitignore` covers `__pycache__`; clean tree pushed (`origin/main` == `835e556`); fresh clone imported headlessly and passed `gears`, `fleet_test`, `handling`, `traffic_test`, `input_test`; 32 gallery shots tracked. | Fresh-clone run did not include `lugging`, `drivetrain_test`, `sim_test` (pass results are local-tree claims); `traffic_test` assertions remain weak; docs gallery detail shots cover only 2 cars; Performance preset ~102 FPS vs 120+ target (documented); startup world build ~9 s is single-run tradeoff. |

## Overall: ~85%

**Weighting used:** P1 15% · P2 20% · P3 20% · P4 15% · P5 10% · P6 10% · P7 10% → weighted 85.3.
Final-state summary: engineering, content, docs and release hygiene are strong and verified on a fresh clone; the score stays below ~90% because Phase 4 still delivers constrained traffic/pedestrian intelligence (fixed circuits, scenery-only crowds) and several cockpit/world/performance items are explicitly deferred to the roadmap.

## Remaining honest gaps (after close-out)

1. Traffic AI is circuit-based, not a junction router; overtaking limited to adjacent lane on the same circuit; `traffic_test` doesn't assert overtaking/signals and allows near-contact gaps (0.27 m in the last seen log).
2. Pedestrians are decorative pavements crowds (no crossing/avoidance/vehicle reaction); riders have no collision.
3. 5 unique body shells for 8 vehicles; static interiors (no gear lever/pedals animation, static dash screens), static mirrors, static wipers, no glass rain.
4. 7 extra `assets/traffic_vehicles` GLBs are shipped but unused; world building GLBs unused; world is startup-built with visibility culling, not streamed.
5. Customization is paint-only; no tuning/parts/upgrades; Performance preset does not reach 120+ FPS (documented publicly).
6. Fresh-clone verification covered 5 of the 8 headless tests; `lugging`, `drivetrain_test`, `sim_test` rely on local-tree pass results. Gallery detail shots exist for 2 of 8 vehicles only.

## GITHUB checklist — final

- [x] README rewritten with final benchmarks, gallery links, controls, test results, architecture, honest known limitations and roadmap.
- [x] CREDITS cleaned (sections renumbered, rider wiring note corrected, `tools/bake_citizens.gd` referenced).
- [x] Old tests removed (`shots.gd`, `showcase.gd`, `pads.gd`, `street_view.gd`, `tests/shots/`); `tests/` tracks only the 10 current test/benchmark/gallery scripts + `support_flat_world.gd`.
- [x] `bake_citizens.gd` moved to `tools/`; stray root copy removed (`835e556`); `__pycache__` ignored; no `.godot/`, `.work/`, or `tools/*.exe` tracked.
- [x] `traffic.gd` dead premium spawning code removed; lamp meshes merged into two per vehicle.
- [x] All work committed, pushed, and `origin/main` verified equal to local HEAD (`835e556`); working tree clean (excluding this audit file).
- [x] Fresh checkout cloned to temp dir, imported headlessly, passed `gears`, `fleet_test`, `handling`, `traffic_test`, `input_test`.
- [x] Gallery complete at 32 tracked shots (`docs/gallery/`).
- [ ] Optional / deferred (documented in README Known limitations + Roadmap): arbitrary junction routing, crossing/avoiding pedestrians, live mirrors, animated wipers + glass rain, animated interior controls, unique bodies for all 8 cars, spawning extra traffic GLBs, full 8-test fresh-clone sweep, tuning/upgrade customization.
