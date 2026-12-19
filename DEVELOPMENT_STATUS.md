# City driving test release

The [exercise](README.md#city-driving-test) checks launch, three gears, lane position
and a controlled stop. Manual mode now uses the actual clamp curve with no take-up
damper. Use [the latest measurements](README.md#city-driving-test-release) for camera
performance. Earlier audit entries below apply to previous builds.

# Car and cockpit rendering

The [vehicle gallery](README.md#vehicle-gallery) shows the updated lighting, coatings,
dashboard screens and steering controls for all eight cars. See the [daytime camera
benchmarks](README.md#performance-benchmarks) for the two 1,080-frame runs and limitations.
The captured reflection stays fixed while driving. Mirrors are decorative. The driving
physics are unchanged in this pass.

---

# Manual driving update

The current [driving guide and test measurements](README.md#try-the-manual-gearbox)
cover clutch take-up, per-car stall speeds and controller controls. The new tests
check 64 automated trigger launches, coasting, braking and 4L gearing. The manual driving update preceded the vehicle rendering changes. The earlier audit below describes the previous build.

---

# Development status — Indian Driving Simulator overhaul

Status: **complete / release-verified** (see `PROGRESS.md` for the audit and `README.md` for
features, controls, tests and benchmarks).

## Milestones

| Commit | Contents |
|---|---|
| `f58d7b0` (tag `baseline-v0`) | Original "Clutch & Gears" prototype |
| `f3bb3ff` | Rebuilt manual drivetrain/clutch/4-wheel chassis, detailed RHD Indian fleet (8 cars), synthesized engine + ambience audio, drivetrain/fleet tests |
| `bc5ae16` | World/atmosphere/streets overhaul, rigged crowds + riders, traffic features, new garage menu/HUD/cameras, optimization pass, gallery, README/CREDITS, final tests |
| revamp pass 3 (this branch) | Realistic high-gear stalling + gentle/reverse launches, native-1080p crisp rendering (MSAA/SMAA, ACES, 2K maps, sky/post-FX), traffic riders/pillions, working world/traffic collisions, bend-safe yield, signal queue margins, round traffic wheels, lamps, village road and QA fixes, re-rendered 1080p gallery, re-benchmarked |

## Completed work

- **Fleet & visuals:** 8 CC BY 4.0 Vinish.Dev models mirrored to RHD offline
  (`tools/prepare_vehicles.py`), Indian HSRP plates, left/right wheel handedness, Dune/Breeze
  accessory trimming; `vehicle_visual.gd` rescales bodies to real dimensions, runs independent
  wheel steer/spin pivots, Ackermann, steering wheel, body heave/roll/pitch (including mean
  micro-relief heave over speed breakers), wheel micro-bumps, emissive lamps, headlight
  spotlights, paint, glass, smoke, cockpit/hood/bumper/rear anchors.
- **Physics:** `drivetrain.gd` torque-curve engine, friction, gear-dependent idle governor
  (zero authority in 3rd+), slipping start-off launch assist (1st/2nd/reverse only), turbo
  spool/lag/authority, limiter, realistic lugging and stall cutoffs (petrol 0.86×idle, diesel
  0.82×idle; deeper in 1st/reverse), bump start, clutchless rev-match, clutch heat/fade/wear,
  over-rev; `car.gd` 4-wheel omega, combined-slip tyres, Ackermann, 3-DOF sprung body +
  springs/dampers/ARBs, per-wheel ABS, handbrake, grade, drag, payload, A/C, fuel/trip,
  selectable 2H/4H/4L + low range, and a working 5-circle capsule world/traffic collision
  resolver (impulse + friction + torque, wall sliding, swept traffic separation).
- **World:** procedural South Indian city, landmarks, shops with English/Kannada/Hindi signs,
  4 parks, bus stands, temple/mosque/church, hospital, school, police, mall, hotel, construction;
  ring road, 4 divided highways, toll plaza, petrol pumps, roundabouts, bridges, lake/river,
  railway crossing, elevated metro, village, paddy fields, ghat spiral hill road, 3,600+ trees,
  speed breakers/potholes (physics), chunked/multimesh geometry. Village spur asphalt is clear of
  mud lanes; parked bicycles sit on the pavement; wires thickened for 1080p.
- **Atmosphere/graphics:** 6 weather states (Clear, Cloudy, Light rain, Heavy monsoon, Fog,
  Thunderstorm), live/fixed times, tuned wet shader (no SSR/TAA), rain/splash particles,
  lightning/thunder, ACES tonemapping with restrained glow, SSAO/SSIL/volumetric fog on Ultra,
  MSAA 4x + SMAA (Ultra), MSAA 2x + SMAA (High), FSR 2.2 Quality (Performance), rewritten
  precision-robust sky with 5-octave multi-layer clouds, 2K VRAM-compressed Poly Haven maps with
  mipmaps, `gfx_window` night windows, `post_fx` final pass (sharpen/clarity/grade/vignette).
  DLSS is not available in Godot 4.8 and is not integrated (documented honestly).
- **Traffic/crowds:** 192 vehicles on left-hand circuits with car-following, signals with queue
  margins, speed-gated overtaking, bend-safe player yielding, bounded swept collision resolution,
  round wheels on fitted meshes, surface-raycast lamps; all 24 motorcycles carry IK riders
  (10 with pillions); ~296 nearby animated pedestrians (8 rigged skeletal citizens + 7 static
  Mint models, clips/overlays, chai carts, furniture-aware placement).
- **UI/audio:** live 3D garage menu with vehicle cards, torque/power graph, paint chips, controller
  monitor, 21 persistent settings; HUD cluster; 7 cameras + seat/FOV; fully synthesized per-engine
  audio + city/country/rain ambience; haptics.
- **Tests:** gears, lugging, drivetrain_test, fleet_test, handling, sim_test, traffic_test,
  input_test — all pass (0 script errors); benchmark + gallery scripts; 32 gallery screenshots in
  `docs/gallery/` re-rendered at 1920×1080.

## Revamp benchmarks (RTX 4060 Laptop, native 1080p fullscreen, final tree)

| Run | Mean FPS | 1% low | Draws | Primitives |
|---|---:|---:|---:|---:|
| Ultra day | 90.0 | 62.2 | 1243 | 5.25M |
| Ultra night | 92.5 | 64.4 | 900 | 3.17M |
| Ultra light rain | 84.9 | 59.7 | 1246 | 5.22M |
| Ultra heavy monsoon | 99.4 | 61.4 | 687 | 1.85M |
| Ultra fog | 85.8 | 60.8 | 1244 | 5.21M |
| High day | 99.7 | 64.2 | 1026 | 3.74M |
| High night | 99.4 | 67.5 | 863 | 2.89M |
| Performance day (FSR 2.2) | 101.1 | 78.7 | 1037 | 2.98M |
| Performance night | 97.3 | 75.6 | 841 | 1.76M |

Honest note: Ultra/High targets met with 60+ FPS 1% lows; Performance 120+ target not reached
(~101 mean) due to the main-thread/draw floor; 60+ FPS floor met in all tested scenarios.

## Known limitations (documented in README)

- 8 vehicles use 5 unique CC BY base body meshes (3 boxy SUVs / 2 full-size SUVs share bases);
  model instrument dials are static and sit slightly left of the steering wheel in some shells
  (the live HUD cluster is the primary gauge; both show in cockpit view).
- Static mirrors, no animated wipers or windscreen rain, no animated gear lever/pedals.
- Traffic on fixed circuits (with signals/overtaking/bend yield) rather than arbitrary junction
  routing; riders are visual only; pedestrians are scenery only.
- World built at startup (~9 s) with visibility chunking rather than threaded streaming; some
  close-up tree leaf cards look sparse; distant horizon clouds stylized.
- DLSS/NGX not available in Godot 4.8 (not integrated); TAA/SSR off by design; Performance FSR
  2.2 0.67× is softer than native Ultra/High.
- Extra `assets/traffic_vehicles` GLBs are available but not spawned.
