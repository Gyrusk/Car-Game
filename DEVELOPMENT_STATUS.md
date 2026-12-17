# Development status — Indian Driving Simulator overhaul

Status: **complete / release-verified** (see `PROGRESS.md` for the phase-by-phase audit and
`README.md` for features, controls, tests and benchmarks).

## Milestones

| Commit | Contents |
|---|---|
| `f58d7b0` (tag `baseline-v0`) | Original "Clutch & Gears" prototype |
| `f3bb3ff` | Rebuilt manual drivetrain/clutch/4-wheel chassis, detailed RHD Indian fleet (8 cars), synthesized engine + ambience audio, drivetrain/fleet tests |
| final commit | World/atmosphere/streets overhaul, rigged crowds + riders, traffic features, new garage menu/HUD/cameras, optimization pass, gallery, README/CREDITS, final tests |

## Completed work

- **Fleet & visuals:** 8 CC BY 4.0 Vinish.Dev models mirrored to RHD offline
  (`tools/prepare_vehicles.py`), Indian HSRP plates, left/right wheel handedness, Dune/Breeze
  accessory trimming; `vehicle_visual.gd` rescales bodies to real dimensions, runs independent
  wheel steer/spin pivots, Ackermann, steering wheel, body heave/roll/pitch, wheel micro-bumps,
  emissive lamps, headlight spotlights, paint, glass, smoke, cockpit/hood/bumper/rear anchors.
- **Physics:** `drivetrain.gd` torque-curve engine, friction, idle governor, launch assist,
  turbo spool/lag/authority, limiter, lugging/stalling, bump start, clutchless rev-match, clutch
  heat/fade/wear, over-rev; `car.gd` 4-wheel omega, combined-slip tyres, Ackermann, 3-DOF sprung
  body + springs/dampers/ARBs, per-wheel ABS, handbrake, grade, drag, payload, A/C, fuel/trip,
  selectable 2H/4H/4L + low range.
- **World:** procedural South Indian city, landmarks, shops with English/Kannada/Hindi signs,
  4 parks, bus stands, temple/mosque/church, hospital, school, police, mall, hotel, construction;
  ring road, 4 divided highways, toll plaza, petrol pumps, roundabouts, bridges, lake/river,
  railway crossing, elevated metro, village, paddy fields, ghat spiral hill road, 3,600+ trees,
  speed breakers/potholes (physics), chunked/multimesh geometry.
- **Atmosphere/graphics:** 6 weather states (Clear, Cloudy, Light rain, Heavy monsoon, Fog,
  Thunderstorm), live/fixed times, wet shader, rain/splash particles, lightning/thunder, AgX,
  SSAO/SSIL/SSR/volumetric fog on Ultra, TAA/FXAA, 3 quality presets.
- **Traffic/crowds:** 192 vehicles on left-hand circuits with car-following, signals, overtaking,
  yielding, collisions; 18 motorcycle riders; ~296 nearby animated pedestrians (8 rigged skeletal
  citizens + 7 static Mint models, clips/overlays, chai carts, furniture-aware placement).
- **UI/audio:** live 3D garage menu with vehicle cards, torque/power graph, paint chips, controller
  monitor, 21 persistent settings; HUD cluster; 7 cameras + seat/FOV; fully synthesized per-engine
  audio + city/country/rain ambience; haptics.
- **Tests:** gears, lugging, drivetrain_test, fleet_test, handling, sim_test, traffic_test,
  input_test — all pass; benchmark + gallery scripts; 32 gallery screenshots in `docs/gallery/`.

## Final benchmarks (RTX 4060 Laptop, 1080p, final sweep)

| Run | Mean FPS | 1% low | Draws | Primitives |
|---|---:|---:|---:|---:|
| Ultra day | 91.3 | 57.9 | 1007 | 3.14M |
| High day | 102.4 | 68.6 | 865 | 2.45M |
| Performance day | 101.7 | 63.5 | 847 | 2.26M |
| Ultra night | 92.5 | 56.3 | 929 | 2.85M |
| Ultra light rain | 83.9 | 59.2 | 1014 | 3.12M |
| Ultra heavy monsoon | 99.3 | 66.0 | 691 | 1.57M |
| Ultra fog | 90.1 | 58.6 | 1009 | 3.14M |

Honest note: Ultra/High targets met; Performance 120+ target not reached (~102 mean) due to
CPU/draw-call bound frame; 60+ floor met in all tested scenarios.

## Known limitations (documented in README)

- 8 vehicles use 5 unique CC BY base body meshes (3 boxy SUVs / 2 full-size SUVs share bases).
- Static dashboard artwork, static mirrors, no animated wipers or windscreen rain; no animated
  gear lever/pedals.
- Traffic on fixed circuits (with signals/overtaking) rather than arbitrary junction routing;
  pedestrians are scenery only (no crossing/collision AI).
- World built at startup (~9 s) with visibility chunking rather than threaded streaming.
- Extra `assets/traffic_vehicles` GLBs are available but not spawned.
