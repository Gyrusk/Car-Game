# Indian Driving Simulator

A free-roam, manual-transmission driving simulator set in a fictional South Indian city and its
countryside, built with **Godot 4.8 (Forward+, Vulkan)**. Learn clutch control in eight
Indian-market vehicles, keep left on a living Indian road network, and drive from a dense city of
apartments, shops and landmarks out past the ring road to villages, paddy fields, a lake and a
ghat road climbing to a hill viewpoint.

This is an original project. Vehicles carry fictional brands with engineering inspired by real
Indian-market cars; all third-party assets are CC0 or CC BY 4.0 (see [CREDITS.md](CREDITS.md)).

![City traffic](docs/gallery/city_traffic.jpg)

## Highlights

- **8 detailed Indian vehicles** — every car is a right-hand-drive, detailed GLB model with full
  interior, separate rotating wheels, steering wheel, glass, emissive lamps and an Indian HSRP
  registration plate. Imported models were mirrored to RHD and rescaled to real dimensions.
- **Serious manual drivetrain** — torque-curve engine with friction, idle governor, launch assist,
  turbo lag, rev limiter, lugging/stalling, bump starts, rev-matched clutchless shifts, clutch
  heat/fade/wear, over-rev damage.
- **4-wheel chassis physics** — independent wheel speeds, combined-slip tyres, Ackermann steering,
  spring/damper/anti-roll suspension with body heave/roll/pitch, load transfer, per-wheel ABS,
  handbrake, selectable 2H/4H/4L transfer case on the 4x4s, payload and A/C loads.
- **Living Indian open world** — procedural city with shop-houses, apartments, offices, parks,
  temple/mosque/church, hospital, school, police station, bus stand, mall, hotel and construction
  site; ring road, divided radial highways, toll plaza, petrol pumps, roundabouts, bridges,
  railway crossing, elevated metro, lake, river, paddy fields, village and a ghat hill road.
- **Weather and time** — live 24-minute day cycle plus Morning/Noon/Sunset/Night presets and six
  weather states (Clear, Cloudy, Light rain, Heavy monsoon, Fog, Thunderstorm) with wet roads,
  rain splashes, lightning, thunder and street/shop lighting at night.
- **Traffic, riders and crowds** — 192 vehicles on left-hand circuits with car-following, corner
  slowing, traffic-signal phases at grid junctions, overtaking, player-yielding and collisions;
  18 motorcycle riders; ~296 animated pedestrians near the player using 8 rigged skeletal citizens
  and 7 static CC0 models with walking, jogging, talking, phone, queueing, shopping and vendor
  behaviours.
- **Modern UI** — live 3D garage/menu background, vehicle cards with torque/power graphs, paint
  chips, controller monitor, 21 settings, 7 camera modes (chase, far chase, hood, cockpit, bumper,
  rear, cinematic), adjustable seat and cockpit FOV, and a modern HUD with tachometer, compass,
  minimap, fuel/temperature, odometer, telltales and optional pedal telemetry.
- **Audio & haptics** — fully synthesized engine voices that differ by cylinder count, petrol/diesel
  and turbo, plus starter, lugging, limiter, blow-off, foley and procedural city/country/rain
  ambience; Xbox controller vibration for clutch bite, slip, lugging, ABS, wheelspin, bumps and impacts.

## Screenshots

| | |
|---|---|
| ![Garage menu](docs/gallery/garage_menu.jpg) **Vehicle selection garage (live 3D preview)** | ![Pedestrians](docs/gallery/pedestrians.jpg) **Pavement crowds outside shopfronts** |
| ![Highway](docs/gallery/highway.jpg) **Divided highway through the countryside** | ![Village](docs/gallery/village.jpg) **Village, banyan square and paddy fields** |
| ![Mountain road](docs/gallery/mountain_road.jpg) **Ghat road climbing Nandi hill** | ![Night city](docs/gallery/night_city.jpg) **Night-time city street** |
| ![Monsoon](docs/gallery/monsoon_ring.jpg) **Heavy monsoon on the ring road** | ![Cockpit](docs/gallery/car_dune_220d_cockpit.jpg) **Right-hand-drive cockpit (Dune 2.2D)** |

The full gallery is rendered directly from the running game by `tests/gallery.gd` into
[`docs/gallery/`](docs/gallery) (1600×900 JPG). No AI-generated promotional images are used.

## The Fleet

All vehicles are original fictional brands offered in the spirit of Indian-market cars. Engine
output figures and dimensions are anchored to the real Indian-market equivalents listed in the
"Illustration reference" column; see [docs/vehicle_specs_research.md](docs/vehicle_specs_research.md)
for sources, confidence tags and engineering estimates. 3D bodies are original CC BY 4.0 designs
from Vinish.Dev, restyled/rescaled for this project; they are not licensed replicas.

| In-game vehicle | Inspired by | Engine | Peak power | Peak torque | Gearbox & drive | Tyres | Kerb | Price (fictional) |
|---|---|---|---|---|---|---|---|---|
| **Aro K10** | Maruti Suzuki Alto K10 | 998 cc 3-cyl petrol | 50 kW (68 hp) @ 5600 rpm | 90 Nm @ 3400 rpm | 5-speed manual, FWD | 155/70 R13 | 715 kg | Rs 4.2–6.0 lakh |
| **Tarus 1.2** | Maruti Suzuki Swift | 1197 cc 3-cyl petrol | 60 kW (81 hp) @ 5700 rpm | 112 Nm @ 4300 rpm | 5-speed manual, FWD | 185/65 R15 | 1015 kg | Rs 6.5–9.6 lakh |
| **Vega 1.2** | Hyundai i20 | 1197 cc 4-cyl petrol | 65 kW (87 hp) @ 6000 rpm | 115 Nm @ 4200 rpm | 5-speed manual, FWD | 195/55 R16 | 1050 kg | Rs 7.2–11.2 lakh |
| **Breeze 1.5** | Maruti Suzuki Brezza | 1462 cc 4-cyl petrol | 76 kW (102 hp) @ 6000 rpm | 137 Nm @ 4400 rpm | 5-speed manual, FWD | 215/60 R16 | 1160 kg | Rs 8.4–12.6 lakh |
| **Terra 1.5D** | Hyundai Creta 1.5 CRDi | 1493 cc 4-cyl turbo diesel | 85 kW (115 hp) @ 4000 rpm | 250 Nm @ 1500–2750 rpm | 6-speed manual, FWD | 215/60 R17 | 1420 kg | Rs 12.5–19.5 lakh |
| **Dune 2.2D 4x4** | Mahindra Thar 2.2 mHawk | 2184 cc 4-cyl turbo diesel | 96 kW (128 hp) @ 3750 rpm | 300 Nm @ 1600–2800 rpm | 6-speed manual, RWD 4x4 (2H/4H/4L, 2.48 low) | 255/65 R18 | 1830 kg | Rs 11.5–17.5 lakh |
| **Kalinga 2.2D** | Mahindra Scorpio-N 2.2 mHawk | 2184 cc 4-cyl turbo diesel | 129 kW (173 hp) @ 3500 rpm | 400 Nm @ 1750–3000 rpm | 6-speed manual, RWD 4x4 (2H/4H/4L, 2.72 low) | 255/60 R18 | 2040 kg | Rs 13.6–24.5 lakh |
| **Sahyadri 2.8D 4x4** | Toyota Fortuner 2.8 GD | 2755 cc 4-cyl turbo diesel | 150 kW (201 hp) @ 3400 rpm | 421 Nm @ 1600–2600 rpm | 6-speed manual, RWD 4x4 (2H/4H/4L, 2.56 low) | 265/60 R18 | 2280 kg | Rs 33.4–51.4 lakh |

Each car has 5 selectable paints, its own clutch bite point/width, gearing, suspension rates,
brakes, steering lock/ratio, drag area, tyre grip and accessory load. Note: to keep the download
reasonable, the 8 body shells are built from 5 unique CC BY 4.0 base meshes (the 3 boxy SUVs share
the off-roader base with different scaling/trim/accessory removal; the two full-size SUVs share
the luxury SUV base), while engines, chassis, interiors and characteristics differ per vehicle.

### Vehicle gallery

| Vehicle | Front 3/4 | Cockpit |
|---|---|---|
| Aro K10 | ![Aro K10](docs/gallery/car_aro_k10_front34.jpg) | ![Aro K10 cockpit](docs/gallery/car_aro_k10_cockpit.jpg) |
| Tarus 1.2 | ![Tarus 1.2](docs/gallery/car_saffron_120_front34.jpg) | ![Tarus 1.2 cockpit](docs/gallery/car_saffron_120_cockpit.jpg) |
| Vega 1.2 | ![Vega 1.2](docs/gallery/car_vega_120_front34.jpg) | ![Vega 1.2 cockpit](docs/gallery/car_vega_120_cockpit.jpg) |
| Breeze 1.5 | ![Breeze 1.5](docs/gallery/car_breeze_150_front34.jpg) | ![Breeze 1.5 cockpit](docs/gallery/car_breeze_150_cockpit.jpg) |
| Terra 1.5D | ![Terra 1.5D](docs/gallery/car_terra_150d_front34.jpg) | ![Terra 1.5D cockpit](docs/gallery/car_terra_150d_cockpit.jpg) |
| Dune 2.2D 4x4 | ![Dune 2.2D](docs/gallery/car_dune_220d_front34.jpg) | ![Dune 2.2D cockpit](docs/gallery/car_dune_220d_cockpit.jpg) |
| Kalinga 2.2D | ![Kalinga 2.2D](docs/gallery/car_scorpio_220d_front34.jpg) | ![Kalinga 2.2D cockpit](docs/gallery/car_scorpio_220d_cockpit.jpg) |
| Sahyadri 2.8D 4x4 | ![Sahyadri 2.8D](docs/gallery/car_fortuner_280d_front34.jpg) | ![Sahyadri 2.8D cockpit](docs/gallery/car_fortuner_280d_cockpit.jpg) |

Detail shots: [rear 3/4](docs/gallery/car_saffron_120_rear34.jpg),
[side](docs/gallery/car_saffron_120_side.jpg),
[wheel & brake](docs/gallery/car_saffron_120_wheel.jpg),
[dashboard + HUD](docs/gallery/car_saffron_120_dashboard.jpg),
[Dune rear 3/4](docs/gallery/car_dune_220d_rear34.jpg),
[Dune side](docs/gallery/car_dune_220d_side.jpg),
[Dune wheel](docs/gallery/car_dune_220d_wheel.jpg),
[Dune dashboard](docs/gallery/car_dune_220d_dashboard.jpg).

### Vehicle models & interiors

- RHD conversion is baked offline (`tools/prepare_vehicles.py`): geometry mirror, corrected winding
  and tangents, swapped left/right wheel names, handedness-corrected wheel meshes, Indian plate
  atlases (`KA 03 MG 2417`, `KA 01 AB 1234`, …) and readable dashboard screens.
- `scripts/vehicle_visual.gd` loads the GLB, finds `Body`, the four `Wheel_*` nodes and
  `Steering_Wheel`, rescales the body to real dimensions, detaches wheels into independent
  steer (Ackermann per wheel) and spin pivots, and animates the steering wheel with the steering
  ratio. Wheel spin follows each wheel's physical angular velocity (reverse, lock, ABS and wheelspin
  included).
- Exterior: clearcoat paint, metallic/roughness materials, glass, chrome, rubber, detailed
  lights/grille/bumpers, wipers, mirrors, exhaust and underbody as modelled. Brake/tail lamps,
  headlamps, DRLs and indicator lamps are emissive materials driven by the electrical state;
  headlights use two spotlights (low/high beam).
- Interior: full right-hand-drive cabin from the source model — dashboard with instrument screens,
  steering wheel, seats, console, door cards, pillars, headliner, rear-view mirror and glass.
  Cockpit camera sits at the driver's eye with adjustable seat position (4 presets) and FOV (62–86°).
  `Main` also exposes hood, bumper and rear cameras plus free-look and look-back.
- Wet/road-dirt: the models use physically based materials and glass; dynamic dirt accumulation and
  window rain droplets are not simulated (see Known limitations).

## Manual Driving Physics

### Engine (`scripts/drivetrain.gd`)

- Full-load torque curve per vehicle with closed-throttle friction `f0 + f1·rpm` and accessory load
  (A/C on/off, electrical).
- Torque-based idle governor with derivative damping; limited authority so heavy loads stall it.
- Launch assistance while the clutch slips; fades as the clutch locks.
- Turbocharger model: boost target from throttle and rpm, spool-up/down time constants, torque
  authority multiplier (so turbo diesels are weak below ~1400–1800 rpm and strong in the midrange).
- Rev limiter with fuel cut and hysteresis; over-rev protection / damage timer.
- Combustion stability and lugging: below idle under load the torque ripple is synchronized to the
  four-stroke cycle (`sin(phase·cyl)`), throttle response weakens, drivetrain judders and the engine
  stalls when it can no longer sustain load. Lugging severity falls as the driver opens the throttle.
- Starter cranking (~0.65 s, needs clutch in or neutral), restart, and bump starts by releasing the
  clutch while rolling in gear.

### Clutch & gearbox

- Clutch is a limited-torque coupling solved implicitly against the driven axle (stiffness
  `K = 4500 Nm/(rad/s)`), so it locks, slips, heats, fades and wears without instability.
- Capacity = `peak torque × clutch_mult × (0.14·e + 0.86·e⁸)` where `e` is engagement derived from
  pedal position, bite point and bite width. Heat builds from slip power, fades capacity above
  70% and wears above 100%; cooling depends on airflow.
- Sequential manual gearbox with per-car ratios, final drive and reverse. Shifting with the clutch
  disengaged is clean; shifting without the clutch is only accepted when engine rpm is within
  ~140 rpm of the target gear (clutchless rev-matched shift), otherwise it grinds. Reverse is
  blocked above 1 m/s; reversing from rest requires the clutch.
- Selectable transfer case on Dune, Kalinga and Sahyadri: 2H → 4H (locked 50/50 centre) → 4L
  (low range ratio), shiftable with **G** while stationary.

### Chassis (`scripts/car.gd`)

- 4 wheels with independent angular velocity, slip ratio and slip angle; Pacejka-style pure force
  curves combined through a friction ellipse; per-wheel surface grip (asphalt/gravel/mud/grass),
  wet grip (`1 − 0.22·wet`, water drag and hydrolock) and load-sensitive μ.
- 3-DOF sprung body (heave, roll, pitch) on four spring/damper corners with anti-roll bars,
  producing load transfer under braking/acceleration/cornering and suspension response to speed
  breakers and potholes (`world.road_micro_height`).
- Ackermann front steering, speed-sensitive steering lock and rate; self-centering via input.
- Per-wheel ABS with independent pressure release/hold/reapply using slip thresholds; handbrake
  bypasses ABS and locks the rear wheels; brake bias front/rear.
- FWD, RWD, selectable 4WD, open differentials (locked centre in 4H/4L), grade force from terrain,
  rolling resistance, aerodynamic drag, payload (0–100% of capacity) and A/C load.
- Fuel consumption, odometer and trip meters; collision with buildings, trees, poles and traffic.

### Verified low-speed behaviour

The drivetrain is tuned so each class behaves differently:

- All 8 cars launch cleanly with a 35% throttle, 2 s clutch release; clutch dumps at idle stall.
- Starting in 3rd stalls for every car.
- Small petrols (Aro, Tarus, Vega, Breeze) stall in 3rd at 18 km/h closed throttle (after prolonged
  lugging, ~21–24 s) and on a 6% grade in 3rd while lugging; diesels resist stalling in 3rd at
  18 km/h; Dune 4x4 idles up a 4.5% grade in 1st at ~4.3 km/h.
- Dune, Kalinga and Sahyadri survive 2nd-gear launches with 55% throttle; petrols require more care.
- Bump starts work for all 8 cars (stalled, 2nd gear, 25 km/h, clutch released).
- ABS limits wheel slip to ~0.12–0.17 in 90–0 km/h stops; wet stops are 9–11 m longer than dry.

## Controls

### Keyboard

| Action | Key |
|---|---|
| Throttle / Brake | W or ↑ / S or ↓ |
| Steer | A / D or ← / → |
| Clutch | Shift (hold) |
| Shift up / down | E / Q |
| Neutral | N |
| Engine start / stop | I |
| Handbrake | Space |
| 4WD mode (2H/4H/4L) | G |
| Headlights / high beam | L / V |
| Indicators / hazards | J (left) / K (right) / M (hazards) |
| Camera | C |
| Look left / right / back | Z / X / B |
| Horn | H |
| Reset to nearest road | R |
| Pause menu | Esc |
| Fullscreen | F11 |
| Menu navigation | WASD / arrow keys, Enter / Space, Backspace |

### Xbox-compatible controller (default "Thumb shift" layout)

| Action | Input |
|---|---|
| Clutch / Throttle | LT / RT (analog) |
| Brake | Right stick down or A |
| Steer | Left stick |
| Shift up / down | B / X |
| Neutral | D-pad down |
| Engine start/stop | Y |
| Handbrake | RB |
| Camera | LB |
| Indicators | D-pad left / right |
| Headlights | D-pad up |
| Look around / look back | Right stick L/R / R3 |
| Horn | L3 |
| Reset / menu | Back / Start |

A second layout ("Shoulder / paddles": R1 up, L1 down, X ignition, Y camera, B handbrake) is
selectable in the menu. All settings (car, paint, load, A/C, time, weather, graphics, layout,
clutch realism, bite marker, vibration, steering sensitivity, units, camera, seat, FOV, HUD mode,
odometer) persist in `user://settings.cfg`. With controller layouts, the help screen lists every
binding.

## The World

- **City (6×6 grid, 80 m blocks):** dense shop-houses and apartments with balconies, sunshades,
  AC units, rooftop tanks, solar heaters and compound walls; glass office towers; 4 parks; landmark
  blocks — gopuram temple, mosque, church, hospital, school with tricolour flag, police station,
  KSRTC-style bus stand, mall, hotel and a construction site with tower crane. Shop signboards mix
  English, Kannada and Hindi.
- **Street furniture and details:** paver footpaths, yellow/black kerbs, speed breakers, potholes
  and repair patches (coupled to physics), zebra crossings, stop lines, yellow box junctions,
  concrete utility poles with sagging wires, street lamps (emissive by day, pooled OmniLights at
  night), tree pits, bus shelters, direction boards, food carts, parked bicycles, bins, hydrants,
  bollards, traffic signals and benches.
- **Countryside:** 17 m divided ring road and four radial highways with medians, shrubs, crash
  barriers, lamps, avenue trees, hoardings and direction boards; toll plaza with canopy, booths and
  booms; petrol pumps; dhaba, garage, dealership; roundabouts; lake with stepped ghats, jetty and
  boats; river with two guarded bridges; railway level crossing and platform; elevated metro
  viaduct with two stations along x = 0; village with huts, farmhouses, tea stalls, shrine,
  overhead tank, banyan square, tractor, windpump and milk churns; paddy fields with bunds and
  scarecrows; gated communities; 3,600+ trees; a ghat spiral road with hairpins, kerb stones,
  boulders and a hilltop viewpoint.
- **Weather/time (`scripts/atmosphere.gd`):** six weather states with smooth transitions, wet-road
  shader with puddle ripples, rain streaks and splashes, lightning + thunder, fog, volumetric fog
  (Ultra), AgX tonemap, SSAO/SSIL/SSR (Ultra), glow, TAA (Ultra/High) or FXAA (Performance), and
  a custom sky shader with sun, moon, stars, Milky Way and layered clouds.

## Traffic, Riders and Pedestrians

- **Traffic (`scripts/traffic.gd`):** 192 vehicles on six paired left-hand square circuits (80 m,
  160 m and 240 m extents): state transport buses, auto-rickshaws, motorcycles, hatchbacks, modern
  cars, classic sedans, compact SUVs and decorated trucks. Vehicles follow their leader with
  speed-dependent gaps, slow for corners, stop for red signals at grid junctions, yield to the
  player in their lane, use merged emissive head/tail lamps, can overtake
  slower vehicles by pulling into an adjacent lane and are spliced into the correct order, and
  collide/resolve with the player. AI runs at 60 Hz, collision checks at 120 Hz.
- **Riders (`scripts/riders.gd`):** 18 helmeted/procedurally posed riders on cruiser motorcycles
  follow three inner circuits on the kerb side with lean into bends.
- **Pedestrians (`scripts/pedestrians.gd`, `scripts/citizens_*.gd`):** 1,890 actors across 144
  frontages. 8 rigged CC BY 4.0 citizen models (baked to one skinned surface each, 1024px atlas,
  per-instance garment tints, walk/run/idle clips and procedural phone/talk/browse/vendor/stretch
  overlays) plus 7 CC0 Mint models animated by an upgraded vertex shader. Walkers use pavement
  loops with U-turns at furniture, standers avoid overlaps, some frontages get a chai cart with
  vendor and customers, bus stops have waiting passengers. Only blocks near the player are shown;
  animation updates are distance-decimated and staggered.

## Graphics presets

| Preset | AA | SSAO | SSIL / SSR / volumetric fog | Sun shadow | Shadow atlas | Mesh LOD threshold | Rain particles |
|---|---|---|---|---|---|---|---|
| Ultra | TAA | On | On (SSR only while wet) | 2 splits, 105 m | 4096 | 1.6 | 7000 |
| High | TAA | On | Off | 1 split, 70 m | 2048 | 2.6 | 5000 |
| Performance | FXAA | Off | Off | 1 split, 45 m, moon shadows off | 1024 | 4.2 | 3200 |

The HUD redraws at 30 Hz, traffic lamps are merged into two meshes per vehicle, wheel/steering
meshes skip shadow passes, and all path/ground geometry is MultiMesh- or chunk-batched.

## Performance Benchmarks

Measured on **NVIDIA GeForce RTX 4060 Laptop GPU**, Godot 4.8 stable, Vulkan Forward+, fullscreen
1920×1080, VSync disabled, preset car Aro K10, scripted drive along the main city street with live
traffic, riders and pedestrians. 90 warm-up frames discarded, 540 frames measured
(`tests/benchmark.gd -- <preset 0|1|2> <day|night|rain|monsoon|fog>`). Single local runs; laptop
power settings and background processes affect results.

| Run | Mean FPS | 1% low FPS | Median ms | p95 ms | p99 ms | Draw calls | Primitives | VRAM MB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| **Baseline (old build, simple world)** | 144.0* | — | 6.92 | 8.64 | — | 654 | 5.19 M | — |
| Ultra · day | 91.3 | 57.9 | 10.91 | 13.26 | 15.44 | 1007 | 3.14 M | 2118 |
| High · day | 102.4 | 68.6 | 9.68 | 12.01 | 13.47 | 865 | 2.45 M | 2082 |
| Performance · day | 101.7 | 63.5 | 9.67 | 12.18 | 14.05 | 847 | 2.26 M | 1938 |
| Ultra · night | 92.5 | 56.3 | 10.88 | 12.56 | 14.47 | 929 | 2.85 M | 2119 |
| Ultra · light rain | 83.9 | 59.2 | 11.94 | 14.26 | 15.40 | 1014 | 3.12 M | 2149 |
| Ultra · heavy monsoon | 99.3 | 66.0 | 9.93 | 12.38 | 13.88 | 691 | 1.57 M | 2148 |
| Ultra · fog | 90.1 | 58.6 | 11.17 | 12.98 | 15.56 | 1009 | 3.14 M | 2150 |

Run-to-run variation across repeated Ultra/day runs was ~91–99 mean FPS (GPU clock/background
load). Values above are the final recorded sweep on the frozen tree. VRAM is the engine's video
memory monitor (includes the 4096 shadow atlas, textures, buffers), not total system usage.

\* Old baseline benchmark used a 120-frame measurement on a much simpler world (flat grid, no
pedestrians, old low-detail car); it is not directly comparable, but is included for reference.
The overhauled build is **draw-call/CPU-bound**: all three presets land around 90–102 FPS because
main-thread script cost (~2–3 ms physics, ~1.2 ms main process, 30 Hz HUD) plus per-draw engine
overhead dominate once draw calls fall below ~1000. The 1% lows (~56–69 FPS) reflect scene and
garbage-collection spikes. Honest result: Ultra/High targets (75–100+ FPS) are met; the
Performance target of 120+ FPS was **not** reached (~102 mean), although the 60+ FPS floor is met
comfortably across day, night and weather scenarios (worst mean: light rain at 83.9 FPS).

Notable optimization steps that took Ultra from 65.6 → ~91–99 FPS and draws from 1641 → ~1007:
merged traffic lamp meshes (2 instead of 8 draws/vehicle), removed unused premium traffic GLB
scenes, reduced shadow splits/distances/atlas for High/Performance, disabled wheel/steering shadow
passes, cached HUD styleboxes, batched minimap multiline drawing and cut HUD redraws to 30 Hz,
cached trail route lengths, reduced traffic signal check from 49 to 4 candidate junctions, and
removed the old procedural car mesh generation. World build time is ~8.5–9.5 s at startup.

## System requirements

- Windows 10/11 (tested on Windows, Vulkan), Linux/macOS should work with Godot 4.8.
- GPU: Vulkan-capable; RTX 4060 Laptop or similar for 1080p Ultra at ~100 FPS. Slower GPUs can use
  High/Performance or a lower window resolution.
- 8 GB RAM recommended, ~3 GB VRAM at Ultra, ~600 MB disk for project + imported cache.
- Xbox-compatible controller recommended; keyboard fully supported.

## Installation & running

1. Clone the repository (assets are included; no Git LFS required).
2. Install **Godot 4.8 stable** (Forward+ build) from https://godotengine.org/download/archive/4.8-stable/.
3. Run `Play.bat` on Windows (it uses `tools/Godot_v4.8-stable_win64.exe` if present, or `godot.exe`
   on PATH). On first launch it runs `--headless --import` to import assets; this takes ~1–3 minutes.
   Alternatively open `project.godot` in Godot 4.8 and press **F5**.
4. The game opens on the garage menu. Press **Enter/A** on **DRIVE!**, then: hold **Shift** (clutch),
   tap **I** (ignition), wait for the engine to catch, hold Shift again and tap **E** for first,
   press **W** for a little throttle, and release **Shift** slowly.

## Testing & verification

```sh
# Pure drivetrain and physics regression (fast, no world needed)
godot --headless --path . -s tests/gears.gd
godot --headless --path . -s tests/lugging.gd
godot --headless --path . -s tests/drivetrain_test.gd
godot --headless --path . -s tests/fleet_test.gd
godot --headless --path . -s tests/sim_test.gd

# Full-map / integration tests
godot --headless --path . -s tests/handling.gd
godot --headless --path . -s tests/traffic_test.gd
godot --headless --fixed-fps 60 --path . -s tests/input_test.gd

# Benchmarks and documentation gallery (need a render window / GPU)
godot --path . --fullscreen --resolution 1920x1080 -s tests/benchmark.gd -- 0 day
godot --path . --resolution 1600x900 -s tests/gallery.gd
```

| Test | What it verifies | Result |
|---|---|---|
| `gears.gd` | Gentle launches, gearing, speed/RPM formula, tractive force, 21 km/h uphill load, idle crawl | Pass |
| `lugging.gd` | 3rd-gear low-RPM stalling per fuel type, 6% grade lugging, clutch-disengaged safety, bump starts | Pass |
| `drivetrain_test.gd` | Idle stability, A/C idle load, launches, clutch dump, 3rd/2nd starts, engine braking, limiter, clutchless rev-match, reverse, money shift over-rev, clutch heat/fade, restart, 4WD modes, payload effect | Pass |
| `fleet_test.gd` | All 8 GLBs loaded, RHD steering position, 4 wheel assemblies, steering/spin animation, paint/glass/lamp materials, spotlights, cockpit/hood/rear anchors, Ackermann | Pass |
| `sim_test.gd` | End-to-end CarSim scenarios + 0–60/0–100/top-speed metrics, reverse, bump start, 4WD | Pass |
| `handling.gd` | Real-map high-gear braking stalls, ABS stop distances dry/wet, slip, load transfer, cornering roll, suspension bumps, map micro-height | Pass |
| `traffic_test.gd` | World build, pedestrian culling/movement/pause/variety, 192-vehicle spacing over 60 s, road placement, collisions | Pass |
| `input_test.gd` | Real `main.tscn` keyboard flow: menu → DRIVE → start → clutch → first → drive (38.5 km/h) | Pass |
| `gallery.gd` | Renders 32 documentation screenshots from the running game | Pass |
| `benchmark.gd` | Fixed-path live-traffic performance metrics (table above) | Measured |

`tests/gears.gd`, `lugging.gd`, `drivetrain_test.gd`, `fleet_test.gd`, `handling.gd`, `sim_test.gd`,
`traffic_test.gd`, `input_test.gd` are tracked; `.work/` holds temporary development probes.

**Fresh-checkout verification:** a fresh `git clone` of this repository was imported headlessly
(`--import`, exit 0) and passed `gears.gd`, `fleet_test.gd`, `handling.gd`, `traffic_test.gd` and
`input_test.gd` without relying on any local untracked files or existing `.godot` cache.

## Project architecture

```
project.godot, main.tscn, Play.bat
scripts/
  main.gd              orchestration, 7 cameras, events, settings, audio/haptics bridge
  car_data.gd          8 Indian vehicle specifications (curves, ratios, suspension, paints)
  drivetrain.gd        engine, turbo, governor, clutch, gearbox, stall/lug/bump-start, 4WD ratios
  car.gd               4-wheel chassis, tyres, suspension, ABS, 4WD, fuel/trip, inputs
  vehicle_visual.gd    GLB rig: wheels, steering wheel, body motion, lights, paint, anchors, smoke
  input_mgr.gd         controller + keyboard polling, rising-edge actions
  traffic.gd           192-vehicle circuits, signals, car-following, overtaking, collisions, lamps
  riders.gd            motorcycle riders on inner circuits
  pedestrians.gd       crowds per frontage (rigged citizens + Mint static models)
  citizens_lib.gd / citizens_anim.gd / citizens_props.gd   citizen assets, clips, chai cart
  world.gd             world API: roads, terrain height, surface/grip, bumps, collisions, lamps
  world_city.gd / world_landmarks.gd / world_country.gd / world_chunks.gd / world_assets.gd
  streets.gd / greenery.gd   street furniture, signs, trees, grass, foliage batches
  atmosphere.gd        time, weather, rain, lightning/thunder, environment, quality presets
  engine_audio.gd      synthesized per-engine voices + foley
  ambience_audio.gd    procedural city/country/rain ambience
  haptics.gd           controller vibration from physics state
  hud.gd               driving cluster HUD
  menu.gd              garage/menu overlay
shaders/               sky, asphalt, terrain, building, window, water, foliage, rain, citizens, walk
assets/
  vehicles/            8 playable RHD GLBs + manifest
  traffic_vehicles/    extra CC BY traffic GLBs (available; not spawned)
  plates/              20 Indian plate PNGs
  people/, world/      packed citizens, textures, props, trees, signage atlases
docs/                  vehicle_specs_research.md, gallery/
tests/                 test scripts, benchmark, gallery
tools/                 prepare_vehicles.py, bake_citizens.gd, gen_signs.py, gen_foliage.py, world_merge.py, world_opt.mjs
CREDITS.md, README.md, DEVELOPMENT_STATUS.md, PROGRESS.md
```

## Assets & licensing

Full attributions are in [CREDITS.md](CREDITS.md). Summary:

- **Vinish.Dev (CC BY 4.0):** 8 playable vehicle models, 7 extra traffic vehicles, street props,
  trees and 8 rigged citizen models — modified for RHD, plates, decimation, atlasing and tinting.
- **Poly Haven (CC0):** PBR textures (asphalt, grass, mud, rock, plaster, concrete, roof tiles,
  corrugated iron, pavers) and the jacaranda tree model.
- **Mint (CC0):** pre-existing city/traffic GLBs and static people models.
- **Generated in-project:** signboards/road boards/hoardings/foliage atlases, Indian registration
  plates, procedural geometry, all audio.
- **Godot Engine 4.8 (MIT).**

No engine executables, caches or temporary downloads are tracked in Git (the local
`tools/Godot_v4.8-stable_win64*.exe` is ignored).

## Known limitations

- **Vehicle shells:** 5 unique CC BY body meshes are restyled/rescaled into 8 vehicles (see Fleet
  note); interiors are shared within a base body. No licensed real-brand replicas.
- **Cockpit:** no animated gear lever/pedals; dashboard dials/screens in the 3D model are static
  artwork (live values are on the HUD). No live/functional rear-view or side mirrors (model mirrors
  are static). No animated wipers or windscreen rain droplets; wipers are modelled but static.
- **Physics:** open differentials only (locked centre in 4H/4L), no tyre thermal/wear model or
  hydroplaning, simplified off-road traction; engine torque curves are partly engineering estimates.
- **Traffic:** follows fixed left-hand circuits rather than a full arbitrary junction router;
  signals work at grid intersections on those circuits; no U-turns from arbitrary roads, and
  overtaking uses an adjacent lane within the same circuit. Riders are visual only (no collision).
  The 7 extra `assets/traffic_vehicles` GLBs are available but not currently spawned.
- **Pedestrians:** pavement/standing crowds only — no street crossing, collision avoidance with the
  player or vehicle interaction; animations are procedurally blended clips.
- **World:** built at startup (~9 s) with chunk/LOD visibility culling rather than background
  thread streaming; some building kits repeat; distant horizon clouds remain stylized.
- **Performance:** 120+ FPS at 1080p Performance was not reached (~100 FPS mean); see benchmark notes.
- **Audio:** fully synthesized, not recorded samples; vehicle sounds are stylized by cylinder count
  and fuel type rather than per-model recordings.

## Changelog

- **2026-12-17 — Overhaul 2 (this branch):** replaced the 8-car fleet with detailed RHD Indian
  vehicle models and interiors; rebuilt drivetrain/chassis physics; new Indian open world,
  weather and lighting; intelligent traffic features, riders and rigged crowds; new garage menu,
  HUD, cameras, audio and ambience; optimization pass; new regression suite, benchmarks and gallery.
- **Baseline (`f58d7b0`, tag `baseline-v0`):** original "Clutch & Gears" prototype with 8 fictional
  cars (single-mesh exteriors), flat procedural grid city, 8 pedestrians models, fixed circuit
  traffic and basic HUD/menu.

## Roadmap

- Arbitrary route navigation around the road network (junction graph, roundabouts, U-turns) and
  more Indian traffic vehicles (e-tricksters, scooters with riders, tractors, ambulances/police).
- Live mirrors via low-res SubViewports, animated wipers clearing shader rain on the glass, cockpit
  gear lever/pedals animation.
- More vehicle body variety (unique shells for each of the 8 vehicles, optional wheel/interior
  variants), component wear and tyre temperatures, dynamic/chunked world streaming.
- Physics-driven traffic and pedestrian avoidance, crossing AI, and traffic-aware engines/brakes.
- Additional tuning options (suspension, tyre pressure, paint patterns) and photo mode.
