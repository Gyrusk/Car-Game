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
  turbo lag, rev limiter, realistic lugging and high-gear stalling, bump starts, rev-matched
  clutchless shifts, clutch heat/fade/wear, over-rev damage. Driving slowly in 3rd/4th lugs the
  engine and stalls it; gentle 15–25% throttle launches and reverse launches still work on all
  eight cars.
- **4-wheel chassis physics** — independent wheel speeds, combined-slip tyres, Ackermann steering,
  spring/damper/anti-roll suspension with body heave/roll/pitch, load transfer, per-wheel ABS,
  handbrake, selectable 2H/4H/4L transfer case on the 4x4s, payload and A/C loads. Bounded
  swept collision (buildings, trees, boundary, traffic) slides along walls with impulse/torque
  instead of sticking or teleporting.
- **Living Indian open world** — procedural city with shop-houses, apartments, offices, parks,
  temple/mosque/church, hospital, school, police station, bus stand, mall, hotel and construction
  site; ring road, divided radial highways, toll plaza, petrol pumps, roundabouts, bridges,
  railway crossing, elevated metro, lake, river, paddy fields, village and a ghat hill road.
- **Weather and time** — live 24-minute day cycle plus Morning/Noon/Sunset/Night presets and six
  weather states (Clear, Cloudy, Light rain, Heavy monsoon, Fog, Thunderstorm) with wet roads,
  rain splashes, lightning, thunder and street/shop lighting at night.
- **Crisp native-1080p rendering** — 1920×1080 fullscreen, native 1.0 3D scale, MSAA 4x + SMAA on
  Ultra / MSAA 2x + SMAA on High and FSR 2.2 Quality (0.67x) + sharpening on Performance; TAA and
  noisy SSR are off. ACES tonemapping, 2K VRAM-compressed world textures, a custom 5-octave sky
  with multi-layer billowy clouds, restrained night/wet emissive and specular response, and a
  final-screen post-process (adaptive sharpening, clarity, filmic grade, vignette) below the UI.
- **Traffic, riders and crowds** — 192 vehicles on left-hand circuits with car-following, corner
  slowing, traffic signals with queue stop margins at grid junctions, speed-gated overtaking,
  bend-safe player yielding and bounded collisions; all 24 traffic motorcycles carry posed
  riders (10 with pillions); ~296 animated pedestrians near the player using 8 rigged skeletal
  citizens and 7 static CC0 models with walking, jogging, talking, phone, queueing, shopping and
  vendor behaviours.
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
[`docs/gallery/`](docs/gallery) (1920×1080 JPG, 32 shots). No AI-generated promotional images are used.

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
- Torque-based idle governor with derivative damping and gear-dependent authority: full in neutral,
  ~0.85 in 1st and reverse, 0.25 in 2nd and **zero in 3rd+**, so high gears cannot idle themselves
  along at low speed. Stall cutoff is 0.86×idle rpm for petrol and 0.82×idle for diesel in 2nd+,
  deepening to 0.62×/0.58× in 1st/reverse; a 0.06 s stumble grace avoids single-tick flicker.
- Launch assistance only while the clutch is genuinely slipping in start-off gears (1st, 2nd,
  reverse — never 3rd+): active at low road speed (fades 4→12 m/s), proportional to throttle (full
  authority at 20% pedal, zero at closed throttle), budget 0.55×peak torque over 1.3–2.8×idle,
  0.45× in 2nd, and reverse gain scaled by gear ratio. This lets 15–25% gentle launches and reverse
  launches work while keeping closed-throttle and high-gear stalling intact.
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
- Fuel consumption, odometer and trip meters; world and traffic collision resolution:
  - `CarSim._collide()` runs every physics tick: a 5-circle capsule with four settling passes,
    rigid-body normal impulse (restitution 0.04), Coulomb friction (μ 0.35) and torque, so the
    car slides along walls instead of sticking dead, and a 100 km/h wall hit stops with 0.000 m
    penetration and ~0.03 rad max pitch. Building/tree/boundary overlap is resolved against the
    world obstacle grids; traffic collisions use swept sub-sampling for relative motion above
    0.22 m, bounded separation (≤ 0.075 m/call) and mass-based impulse plus angular impulse, with
    the NPC stunned/braked on impact.
- Suspension micro-relief from speed breakers and potholes also heaves the body by the mean of the
  four wheel offsets, so wheels travel into their arches properly over breakers.

### Verified low-speed behaviour

The drivetrain is tuned so each class behaves differently (`tests/gears.gd`, `tests/lugging.gd`,
`tests/drivetrain_test.gd`):

- **Gentle launches succeed for all 8 cars**: 15%, 25% and 35% throttle with a 2 s clutch release
  in 1st, and 15%, 25% and 35% in reverse (speed after 2 s follow-up, km/h):

  | Car | 1st 15% | 1st 25% | 1st 35% | Rev 15% | Rev 25% | Rev 35% |
  |---|---:|---:|---:|---:|---:|---:|
  | Aro K10 | 5.1 | 8.7 | 13.6 | 5.2 | 7.8 | 11.9 |
  | Tarus 1.2 | 5.1 | 6.0 | 10.3 | 4.8 | 5.6 | 7.7 |
  | Vega 1.2 | 4.9 | 5.5 | 8.6 | 4.8 | 5.5 | 8.8 |
  | Breeze 1.5 | 5.2 | 6.3 | 10.2 | 5.3 | 5.8 | 8.0 |
  | Terra 1.5D | 7.0 | 8.8 | 13.4 | 7.2 | 7.7 | 11.4 |
  | Dune 2.2D 4x4 | 8.5 | 15.6 | 18.5 | 8.5 | 16.0 | 18.7 |
  | Kalinga 2.2D | 9.5 | 15.7 | 19.5 | 7.4 | 15.3 | 19.2 |
  | Sahyadri 2.8D 4x4 | 7.0 | 16.7 | 19.8 | 7.0 | 16.7 | 19.6 |

- Clutch dumps at idle stall; starting in 3rd stalls for every car.
- **High gears lug and stall**: closed-throttle coast with the clutch locked on flat ground
  (remainder of the table — 5th/6th columns are `–` where a car has no such gear):

  | Car | 3rd @ 18 | 4th @ 30 | 4th @ 25 | 5th @ 40 | 6th @ 50 |
  |---|---|---|---|---|---|
  | Aro K10 | 3.7 s → 13.4 km/h | 10.0 s → 18.7 | 5.8 s → 18.7 | 15.9 s → 22.6 | – |
  | Tarus 1.2 | 2.1 s → 15.9 | 8.4 s → 22.3 | 3.1 s → 22.3 | 14.5 s → 26.9 | – |
  | Vega 1.2 | 1.9 s → 16.3 | 9.6 s → 21.6 | 4.0 s → 21.6 | 15.8 s → 26.2 | – |
  | Breeze 1.5 | 2.5 s → 15.5 | 10.1 s → 20.5 | 5.0 s → 20.5 | 15.3 s → 26.1 | – |
  | Terra 1.5D | 0.1 s → 17.9 | 4.8 s → 25.6 | 0.1 s → 24.9 | 9.5 s → 31.5 | 12.6 s → 38.7 |
  | Dune 2.2D 4x4 | 3.4 s → 14.5 | 11.3 s → 19.3 | 6.2 s → 19.3 | 18.7 s → 22.1 | 23.7 s → 28.0 |
  | Kalinga 2.2D | 3.9 s → 14.2 | 11.5 s → 19.8 | 6.1 s → 19.8 | 18.2 s → 24.4 | 24.0 s → 29.9 |
  | Sahyadri 2.8D 4x4 | 2.2 s → 16.1 | 8.8 s → 23.1 | 2.5 s → 23.1 | 16.0 s → 27.5 | 22.8 s → 32.2 |

  With a light 15% throttle, 3rd at 15 km/h still stalls; 3rd at 20 km/h and 4th at 25 km/h lose
  speed and either lug heavily or stall depending on the car (Tarus, Breeze and Sahyadri stall;
  Aro and Kalinga lug to ~15.4 and ~20.3 km/h), and 4th at 30 km/h sags to ~25–26 km/h.
- On a 6% grade in 3rd at 18 km/h closed throttle every car stalls within 0.1–1.7 s while lugging
  (lug = 1.00, shake up to 0.95); Dune 4x4 still idles up a 4.5% grade in 1st at 5.1 km/h.
- Bump starts work for all 8 cars (stalled, 2nd gear, 25 km/h, clutch released → 726–830 rpm).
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
  shader with puddle ripples and tuned wet film roughness/specular (no blown sheen), rain streaks
  and splashes, lightning + thunder, fog, ACES tonemapping (white 6.0, exposure 0.90 day / 0.98
  night), SSAO/SSIL/volumetric fog (Ultra), restrained glow (`glow_hdr_luminance_cap` 1.55 day →
  0.95 night, bloom 0), and a precision-robust custom sky shader with sun, moon, round stars,
  Milky Way and five-octave multi-layer billowy clouds. TAA and SSR are deliberately off on every
  preset for crisp, noiseless 1080p.
- **Final post-process & material polish (`scripts/post_fx.gd`, `shaders/post_fx.gdshader`):**
  CanvasLayer 0 (below HUD/menu on layer 1, so UI stays pixel-sharp): 5-tap clamped sharpening,
  wide clarity, ACES-friendly filmic grade and vignette, with per-preset strength (0.42/0.55/0.74
  sharpen). At runtime it swaps world materials to the 2K Poly Haven maps, boosts normal depth
  ×1.22, hot-swaps night windows/shopfronts to `shaders/gfx_window.gdshader` and retints shop
  emissives so night lights read warm instead of clipping to white.
- **DLSS:** Godot 4.8 exposes no DLSS/NGX API (only FSR 1.0/FSR 2.2, MetalFX, MSAA/SMAA/FXAA/TAA).
  The supplied `ngx_dlss_demo_windows.zip` is NVIDIA's 2019 Donut/NVRHI C++ DLSS 2.0 sample, not a
  Godot plugin, and is not integrated. Instead the game renders native 1920×1080 with MSAA+SMAA
  and post-sharpening on Ultra/High, and FSR 2.2 Quality on Performance.

## Traffic, Riders and Pedestrians

- **Traffic (`scripts/traffic.gd`):** 192 vehicles on six paired left-hand square circuits (80 m,
  160 m and 240 m extents): state transport buses, auto-rickshaws, motorcycles, hatchbacks, modern
  cars, classic sedans, compact SUVs and decorated trucks. Vehicles follow their leader with
  speed-dependent gaps and per-move order repair, slow for corners, stop at grid-junction signals
  at `6.0 + half_length + 1.2 m` from the junction (so queues stay clear of the box), clear amber
  when stopping is not comfortable, yield to the player using a sampled lane-centre corridor up to
  44 m ahead so bend-parked players are safe, overtake only with ≥1.8 m/s speed advantage, front
  space and a clear passing lane (including oncoming/cross-route prediction), use merged emissive
  head/tail lamps raycast onto the fitted body surface (dim red by day, bright with brake/night;
  bike headlamp box omitted since the model has a chrome lamp), and resolve player collisions with
  swept sub-sampling. Traffic wheels are round: `fleet_mesh()` pre-compresses the wheel-zone
  Z scale so non-uniform body fits never stretch rims into ovals. AI runs at 60 Hz, collision
  checks at 120 Hz. 120 s audit: 0 pair overlaps, minimum physical gap 0.85 m, ~1.0 ms/tick.
- **Riders (`scripts/traffic_riders.gd`, `scripts/traffic.gd`):** every traffic motorcycle (24
  total) is built with a posed rider using two-bone IK to the fitted saddle, grips and pegs; 10
  also carry a pillion holding the rider's waist. Native PBR paint/chrome is kept. Spawn layout is
  phased: nearest vehicle 15.3 m away, nearest same-lane vehicle ahead 23.5 m, no bus on top of
  the player, 3 rider-carrying bikes visible near spawn (one two-up). `scripts/riders.gd` is an
  optional free-loop rider layer, disabled by default so near-miss bikes are not duplicated.
- **Pedestrians (`scripts/pedestrians.gd`, `scripts/citizens_*.gd`):** 1,890 actors across 144
  frontages. 8 rigged CC BY 4.0 citizen models (baked to one skinned surface each, 1024px atlas,
  per-instance garment tints, walk/run/idle clips and procedural phone/talk/browse/vendor/stretch
  overlays) plus 7 CC0 Mint models animated by an upgraded vertex shader. Walkers use pavement
  loops with U-turns at furniture, standers avoid overlaps, some frontages get a chai cart with
  vendor and customers, bus stops have waiting passengers. Only blocks near the player are shown;
  animation updates are distance-decimated and staggered.

## Graphics presets

The project renders at native **1920×1080 fullscreen** (`window/size/mode=3`, viewport 1920×1080,
stretch disabled, `scaling_3d/scale=1.0`, anisotropy 16×, debanding on; windowed F11 override
1536×864 for 125% Windows scaling). TAA and SSR are off on all presets.

| Preset | 3D resolution & AA | SSAO / SSIL / volumetric fog | Sun shadow | Shadow atlas | Mesh LOD threshold | Post FX sharpening | Rain particles |
|---|---|---|---|---|---|---|---|
| Ultra | Native 1.0, MSAA 4x + SMAA | On / On / On | 4 splits, 180 m | 4096 | 0.65 | 0.42 | 7000 |
| High | Native 1.0, MSAA 2x + SMAA | On / Off / Off | 2 splits, 130 m | 2048 | 1.0 | 0.55 | 5000 |
| Performance | FSR 2.2 Quality (0.67×) + post sharpen | On / Off / Off | 1 split, 88 m, moon shadows off | 1024 | 1.45 | 0.74 | 3200 |

World textures are swapped at runtime to 2K Poly Haven maps (VRAM-compressed with mipmaps), and
the final-screen pass adds 5-tap clamped sharpening + clarity + filmic grade + vignette on
CanvasLayer 0 beneath the HUD/menu. The HUD redraws at 30 Hz, traffic lamps are merged into two
meshes per vehicle, wheel/steering meshes skip shadow passes, power-line strips are widened to
stay resolved at 1080p without TAA, and all path/ground geometry is MultiMesh- or chunk-batched.

## Performance Benchmarks

Measured on **NVIDIA GeForce RTX 4060 Laptop GPU**, Godot 4.8 stable, Vulkan Forward+, fullscreen
1920×1080, VSync disabled, preset car Aro K10, scripted drive along the main city street with live
traffic, riders and pedestrians. 90 warm-up frames discarded, 540 frames measured
(`tests/benchmark.gd -- <preset 0|1|2> <day|night|rain|monsoon|fog>`). Single local runs on the
final revamp tree (with post-FX, MSAA/SMAA, 2K textures and 4-split shadows); laptop power
settings and background processes affect results.

| Run | Mean FPS | 1% low FPS | Median ms | p95 ms | p99 ms | Draw calls | Primitives | VRAM MB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Ultra · day | 90.0 | 62.2 | 11.47 | 13.70 | 14.62 | 1243 | 5.25 M | 2222 |
| Ultra · night | 92.5 | 64.4 | 11.11 | 13.16 | 13.75 | 900 | 3.17 M | 2222 |
| Ultra · light rain | 84.9 | 59.7 | 11.94 | 14.79 | 15.46 | 1246 | 5.22 M | 2222 |
| Ultra · heavy monsoon | 99.4 | 61.4 | 10.19 | 12.35 | 13.02 | 687 | 1.85 M | 2222 |
| Ultra · fog | 85.8 | 60.8 | 12.01 | 14.49 | 15.12 | 1244 | 5.21 M | 2222 |
| High · day | 99.7 | 64.2 | 10.16 | 12.31 | 14.15 | 1026 | 3.74 M | 2059 |
| High · night | 99.4 | 67.5 | 10.27 | 12.27 | 13.10 | 863 | 2.89 M | 2059 |
| Performance · day | 101.1 | 78.7 | 10.09 | 12.11 | 12.46 | 1037 | 2.98 M | 2047 |
| Performance · night | 97.3 | 75.6 | 10.39 | 12.67 | 13.09 | 841 | 1.76 M | 2047 |

These are measured with the real shipping presets (post-FX active, TAA/SSR off). MSAA 4x + SMAA
and 4-split 4096 shadows add draws/primitives over the pre-revamp sweep (1007 draws / 3.14 M on
Ultra day) yet Ultra day mean stayed at 90.0 FPS with **better** 1% lows (62.2 vs 57.9 FPS) and
Performance 1% lows rose to 78.7 FPS (was 63.5). Run-to-run variation is ~5–10%. VRAM is the
engine's video memory monitor (includes shadow atlas, texture memory and buffers), not total
system usage.

Honest result: all Ultra scenarios run at 85–99 FPS mean with 60+ FPS 1% lows; High is ~100 FPS;
Performance is ~101 FPS mean (FSR 2.2 Quality at 0.67× internal resolution with sharpening), still
short of a 120 FPS target because the main thread/script and per-draw cost floor is ~10 ms on this
laptop. The 60+ FPS floor is met across day, night, rain, monsoon and fog on Ultra.

Optimization steps carried in this build: merged traffic lamp meshes (2 draws/vehicle), removed
unused premium traffic GLB scenes, shadow-split/atlas scaling per preset, disabled wheel/steering
shadow passes, cached HUD styleboxes, batched minimap drawing and 30 Hz HUD redraws, cached trail
route lengths, 4-candidate traffic signal checks, removed old procedural car mesh generation, and
vehicle wheel-zone pre-compression instead of stretched wheel meshes. World build time is ~8.5–9.5 s
at startup.

## System requirements

- Windows 10/11 (tested on Windows, Vulkan), Linux/macOS should work with Godot 4.8.
- GPU: Vulkan-capable; RTX 4060 Laptop or similar for native 1080p Ultra at ~85–99 FPS. Slower
  GPUs can use High/Performance (FSR 2.2) or press F11 to play windowed.
- 8 GB RAM recommended, ~2.2 GB VRAM at Ultra, ~700 MB disk for project + imported cache.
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
godot --path . --resolution 1920x1080 -s tests/gallery.gd
```

| Test | What it verifies | Result |
|---|---|---|
| `gears.gd` | Gentle launches, high-gear stalls, gearing, speed/RPM formula, tractive force, 21 km/h uphill load, idle crawl | Pass |
| `lugging.gd` | Closed-throttle stall table for 3rd–6th, low-RPM stalling per fuel type, 6% grade lugging, clutch-disengaged safety, bump starts | Pass |
| `drivetrain_test.gd` | Idle stability, A/C idle load, 15%/25%/35% 1st and reverse launches for all 8 cars, clutch dump, 3rd/2nd starts, engine braking, limiter, clutchless rev-match, money shift over-rev, clutch heat/fade, restart, 4WD modes, payload effect | Pass |
| `fleet_test.gd` | All 8 GLBs loaded, RHD steering position, 4 wheel assemblies, steering/spin animation, paint/glass/lamp materials, spotlights, cockpit/hood/rear anchors, Ackermann | Pass |
| `sim_test.gd` | End-to-end CarSim scenarios + 0–60/0–100/top-speed metrics (11.4–14.4 s to 100 km/h, 139–175 km/h), reverse, bump start, 4WD | Pass |
| `handling.gd` | Real-map high-gear braking stalls, ABS stop distances dry/wet, slip, load transfer, cornering roll, suspension bumps, map micro-height | Pass |
| `traffic_test.gd` | World build, 24 motorcycles all with riders (10 pillions), spawn clearance, 192-vehicle spacing/overlaps over 60 s, signal queue margins, overtaking, player/vehicle separation with mass impulse + NPC stun, building/tree/boundary collision, bend-parked yield | Pass |
| `input_test.gd` | Real `main.tscn` keyboard flow: menu → DRIVE → start → clutch → first → drive (~35 km/h) | Pass |
| `gallery.gd` | Renders 32 documentation screenshots from the running game at 1920×1080 | Pass |
| `benchmark.gd` | Fixed-path live-traffic performance metrics (table above) | Measured |

`tests/gears.gd`, `lugging.gd`, `drivetrain_test.gd`, `fleet_test.gd`, `handling.gd`, `sim_test.gd`,
`traffic_test.gd`, `input_test.gd` are tracked; `.work/` holds temporary development probes.

**Fresh-checkout verification (revamp pass 3):** a fresh `git clone` of this repository was
imported headlessly (`--import`, exit 0) and passed all eight headless tests — `gears.gd`,
`lugging.gd`, `drivetrain_test.gd`, `fleet_test.gd`, `sim_test.gd`, `handling.gd`,
`traffic_test.gd` and `input_test.gd` — without relying on local untracked files or an existing
`.godot` cache.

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
  traffic_riders.gd    shared motorcycle + IK rider/pillion builder used by traffic and riders
  riders.gd            optional free-loop rider layer (disabled by default)
  pedestrians.gd       crowds per frontage (rigged citizens + Mint static models)
  citizens_lib.gd / citizens_anim.gd / citizens_props.gd   citizen assets, clips, chai cart
  world.gd             world API: roads, terrain height, surface/grip, bumps, collisions, lamps
  world_city.gd / world_landmarks.gd / world_country.gd / world_chunks.gd / world_assets.gd
  streets.gd / greenery.gd   street furniture, signs, trees, grass, foliage batches
  atmosphere.gd        time, weather, rain, lightning/thunder, environment, quality presets
  post_fx.gd           final-screen sharpen/clarity/grade/vignette + 2K/gfx_window material polish
  engine_audio.gd      synthesized per-engine voices + foley
  ambience_audio.gd    procedural city/country/rain ambience
  haptics.gd           controller vibration from physics state
  hud.gd               driving cluster HUD
  menu.gd              garage/menu overlay
shaders/               sky, asphalt, terrain, building, windows (env_window, gfx_window), water,
                       foliage, rain, citizens, walk, post_fx
assets/
  vehicles/            8 playable RHD GLBs + manifest
  traffic_vehicles/    extra CC BY traffic GLBs (available; not spawned)
  plates/              20 Indian plate PNGs
  people/, world/      packed citizens, 1K textures, props, trees, signage atlases
  world/tex2k/         36 Poly Haven CC0 2K maps (VRAM-compressed + mipmaps) for runtime polish
docs/                  vehicle_specs_research.md, gallery/
tests/                 test scripts, benchmark, gallery
tools/                 prepare_vehicles.py, bake_citizens.gd, gen_signs.py, gen_foliage.py, world_merge.py, world_opt.mjs
CREDITS.md, README.md, DEVELOPMENT_STATUS.md, PROGRESS.md
```

## Assets & licensing

Full attributions are in [CREDITS.md](CREDITS.md). Summary:

- **Vinish.Dev (CC BY 4.0):** 8 playable vehicle models, 7 extra traffic vehicles, street props,
  trees and 8 rigged citizen models — modified for RHD, plates, decimation, atlasing and tinting.
- **Poly Haven (CC0):** PBR textures at 1K (`assets/world/tex/`) and 2K runtime replacements
  (`assets/world/tex2k/`: 12 materials × diffuse/normal/ARM, 36 maps — asphalt, grass, mud, rock,
  plaster, concrete, roof tiles, corrugated iron, pavers, brick, laterite soil) and the jacaranda
  tree model.
- **Mint (CC0):** pre-existing city/traffic GLBs and static people models.
- **Generated in-project:** signboards/road boards/hoardings/foliage atlases, Indian registration
  plates, procedural geometry, all audio.
- **Godot Engine 4.8 (MIT).**

No engine executables, caches or temporary downloads are tracked in Git (the local
`tools/Godot_v4.8-stable_win64*.exe` is ignored).

## Known limitations

- **Vehicle shells:** 5 unique CC BY body meshes are restyled/rescaled into 8 vehicles (see Fleet
  note); interiors are shared within a base body. No licensed real-brand replicas.
- **Cockpit:** the 3D model's instrument dials are static artwork and sit slightly left of the
  steering wheel in some shared shells, so the live HUD cluster remains the primary gauge (both are
  visible in cockpit view; no animated gear lever/pedals). No live/functional rear-view or side
  mirrors (model mirrors are static). No animated wipers or windscreen rain droplets; wipers are
  modelled but static.
- **Physics:** open differentials only (locked centre in 4H/4L), no tyre thermal/wear model or
  hydroplaning, simplified off-road traction; engine torque curves are partly engineering estimates.
- **Traffic:** follows fixed left-hand circuits rather than a full arbitrary junction router;
  signals work at grid intersections on those circuits; no U-turns from arbitrary roads, and
  overtaking uses an adjacent lane within the same circuit. Traffic riders/pillions are visual only
  (no collision). One transient turning/overtaking vehicle can clip a junction corner by <0.5 m
  without blocking it. The 7 extra `assets/traffic_vehicles` GLBs are available but not spawned.
- **Pedestrians:** pavement/standing crowds only — no street crossing, collision avoidance with the
  player or vehicle interaction; animations are procedurally blended clips.
- **World:** built at startup (~9 s) with chunk/LOD visibility culling rather than background
  thread streaming; some building kits repeat; close-up tree leaf cards can read as sparse shards
  under a canopy; some median/pillar colliders intentionally intrude ~0.4–0.6 m at road edges;
  distant horizon clouds remain stylized.
- **Graphics:** DLSS/NGX is not available in Godot 4.8 and is not integrated; TAA and SSR are off
  by design for crisp native 1080p. Performance mode's FSR 2.2 0.67× upscale is softer than native
  Ultra/High on fine text/foliage. Some 1K `assets/world/tex/` sources still lack mipmaps, though
  the shipping post-FX swaps the world onto 2K mipmapped maps at runtime.
- **Performance:** 120+ FPS at 1080p Performance was not reached (~101 FPS mean); see benchmark notes.
- **Audio:** fully synthesized, not recorded samples; vehicle sounds are stylized by cylinder count
  and fuel type rather than per-model recordings.

## Changelog

- **2026-12-18 — Revamp pass 3 (this branch):**
  - Physics: realistic high-gear lugging/stalling cutoffs and zero governor authority in 3rd+;
    restored 15–25% throttle 1st/reverse launches for all 8 cars; added launch and reverse test
    coverage; collision resolution now actually runs every tick (5-circle capsule, impulse/friction,
    wall slide, swept traffic separation) with building/tree/boundary and bend-yield regressions.
  - Graphics: native 1920×1080 fullscreen, MSAA 4x/2x + SMAA (no TAA), ACES tonemapping, 2K
    VRAM-compressed world textures with mipmaps, rewritten sky with multi-layer clouds and
    precision-robust hashing, restrained glow/night windows/shopfronts, tuned wet sheen (SSR off),
    new final-screen post-FX (adaptive sharpen, clarity, grade, vignette) and `gfx_window` shader.
  - Traffic & riders: all 24 motorcycles carry IK riders (10 pillions), phased spawn clearance,
    signal queue stop margins, bend-safe yielding, speed-gated overtaking, round wheels on fitted
    meshes, corrected traffic lamps; free-loop `riders.gd` disabled by default.
  - World/QA: village spur asphalt no longer covered by mud lanes, speed-breaker body heave,
    power-line aliasing mitigated, parked bicycles moved onto the footpath, terrain puddles toned
    down, gallery studio moved to an unobstructed mid-block, all 32 gallery shots re-rendered at
    1920×1080, benchmarks re-measured, README/CREDITS updated (DLSS not available in Godot 4.8).
- **2026-12-17 — Overhaul 2:** replaced the 8-car fleet with detailed RHD Indian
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
