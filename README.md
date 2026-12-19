# Indian Driving Simulator

[Project handoff and next steps](HANDOFF.md) · [Contributor instructions](AGENTS.md)

A free-roam, manual-transmission driving simulator set in a fictional South Indian city and its
countryside, built with **Godot 4.8 (Forward+, Vulkan)**. Learn clutch control in eight
Indian-market vehicles, keep left on a living Indian road network, and drive from a dense city of
apartments, shops and landmarks out past the ring road to villages, paddy fields, a lake and a
ghat road climbing to a hill viewpoint.

This is an original project. Vehicles carry fictional brands with engineering inspired by real
Indian-market cars; all third-party assets are CC0 or CC BY 4.0 (see [CREDITS.md](CREDITS.md)).

![The city driving test](docs/gallery/city_exam.jpg)

## City driving test

Choose **City driving test** just below Free roam. It starts you 262 metres from a
teal stop box on the market road. Manual starts and clutch shifts are enabled for
this exercise. Your free-roam settings stay saved.

1. Hold LT, press Y to start, then B for first on the default controller layout.
   Try 35% RT and pause near 55% LT until the car pulls. Ease LT out completely.
2. Keep left, shift into second above 20 km/h, then third above 30 km/h. Let the
   clutch lock in each gear. Stay under 45 km/h. Wait for traffic when needed.
3. Stop inside the teal box for 1.5 seconds with the engine running. Depress the
   clutch before RPM falls too low. Use Reset to retry, or select Free roam to leave.

You start with 100 points. A stall costs 15, a missed shift costs 5 and an impact
costs 20. Speeding or straying more than three metres from the lane centre costs
five points each second. Pass with 70 or more to record a personal best. Overshooting
the box, driving off course or missing a required gear ends the attempt. There is no
time bonus. The test does not grade traffic lights or indicators.

![Garage and vehicle setup](docs/gallery/garage_menu.jpg)

## Highlights

- **8 detailed Indian vehicles** — every car is a right-hand-drive, detailed GLB model with full
  interior, separate rotating wheels, steering wheel, glass, emissive lamps and an Indian HSRP
  registration plate. Imported models were mirrored to RHD and rescaled to real dimensions.
- **Serious manual drivetrain** — torque-curve engine with friction, idle governor, launch assist,
  turbo lag, rev limiter, realistic lugging and high-gear stalling, bump starts, rev-matched
  clutchless shifts, clutch heat/fade/wear, over-rev damage. Driving slowly in 3rd/4th lugs the
  engine and stalls it; assisted 15–25% throttle launches and reverse launches still work on all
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
- **Native 1080p** with temporal antialiasing on Ultra and High. Performance uses FSR 2.2
  Quality at 0.67x internal scale. ACES tonemapping, 2K VRAM-compressed world textures, photographic day and dusk skies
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
- Press **LB** in the default controller layout to cycle to the cockpit. The camera tracks
  the interpolated body, including suspension travel. All eight cabins have live instruments
  and wheel-mounted switch detailing. A single 1024 x 224 texture drives both physical
  displays at up to 24 Hz, only in cockpit view. The Vega has one central screen.
- Ultra and High sample a local street reflection on the body, glass and trim. Only the
  player car samples the capture. The game refreshes it at startup or in the garage.
  Free roam falls back to sky reflections outside the capture volume or after major
  lighting changes. A soft projected shadow connects the tyres and chassis to the road.
- Wet/road-dirt: the models use physically based materials and glass; dynamic dirt accumulation and
  window rain droplets are not simulated (see Known limitations).

## Manual Driving Physics

### Engine (`scripts/drivetrain.gd`)

- Full-load torque curve per vehicle with closed-throttle friction `f0 + f1·rpm` and accessory load
  (A/C on/off, electrical).
- Idle control has full authority in neutral, first and reverse. With the clutch locked it
  has 30% authority in second and none in taller gears. Extra launch torque requires positive
  throttle and clutch slip in first, second or reverse. It fades as the clutch locks.
- Each gear has a calibrated stall RPM. The calibration combines the requested driving ranges,
  gearing, tyre size, idle speed, low-speed torque per tonne and fuel type. Engine speed and
  clutch coupling determine when the engine cuts out. A brief dip can recover, and deeper dips
  stall sooner. These thresholds are gameplay settings, not manufacturer measurements.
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
- Releasing the pedal from 70% to 30% brings the clutch through its bite zone. Clamp force
  follows a squared smoothstep curve. The solver measures slip after applying the clutch
  impulse to both sides. Sustained slip generates heat, fade and wear.
- Each car has its own ratios, final drive and reverse. With manual clutch enabled, a
  clutchless shift needs a rev match within 140 rpm. The dashboard shows the matching RPM
  with the clutch open. Reverse is blocked above 1 m/s forward.
- Dune, Kalinga and Sahyadri can cycle between 2H, 4H and 4L while stopped. Low range
  scales the suggested speeds and stall thresholds by the transfer case ratio.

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

### Try the manual gearbox

With the default controller layout, select **Drive**, hold **LT**, start with **Y** and
press **B** for first. **Launch assist** defaults to **Manual**. Try 35% **RT**, ease **LT** to about
55%, pause there until you feel the car pull, then ease it out completely.
In Manual, the pedal directly controls clamp force without extra launch torque or
a timed clutch hold. The HUD reports slip RPM and transmitted torque. Dumping the
clutch at idle stalls all eight cars. A stalled car can still coast. Press the clutch
before attempting a rolling bump start. Select **Assisted** for easier launches.
The bottom bar shows clutch bite and the recommended shift range. For a slow stop,
press LT as the engine begins to shudder. After a stall, hold LT and press Y.

![Tarus in fourth approaching the downshift point](docs/gallery/gear-coach.jpg)

Try coasting in fourth with both triggers released on a level road. Repeat with LT fully
pressed to feel the difference. The Tarus below stalled near 28 km/h with LT released.

![Tarus after the engine stalled in fourth](docs/gallery/gear-stall.jpg)

**Suggested speeds in km/h** are 0-20 in first, 20-30 in second, 30-50 in third, 50-70
in fourth, 70-90 in fifth and 90+ in sixth where fitted. You can rev beyond these guides.

**Measured stall speeds in km/h** with a locked clutch, closed throttle and normal range
on a level road in the single-axle test (`tests/lugging.gd`). Braking, gradients, clutch
slip and load affect the result in the full vehicle simulation.

| Vehicle | 2nd | 3rd | 4th | 5th | 6th |
|---|---:|---:|---:|---:|---:|
| Aro K10 | 11.2 | 19.5 | 27.0 | 36.2 | - |
| Tarus 1.2 | 11.7 | 20.1 | 28.0 | 36.6 | - |
| Vega 1.2 | 11.7 | 20.3 | 27.9 | 36.5 | - |
| Breeze 1.5 | 11.7 | 20.1 | 27.6 | 36.5 | - |
| Terra 1.5D | 11.7 | 20.3 | 28.3 | 37.1 | 45.8 |
| Dune 2.2D 4x4 | 11.3 | 19.5 | 27.1 | 34.8 | 43.2 |
| Kalinga 2.2D | 11.3 | 19.4 | 27.1 | 35.3 | 43.6 |
| Sahyadri 2.8D 4x4 | 11.7 | 19.8 | 27.8 | 36.1 | 44.1 |

The full chassis tests cover 24 manual launch and stall cases at 15% payload, plus 64 assisted launches across the fleet using simulated controller
triggers at 10%, 15%, 25% and 35% RT in first and reverse. They check for stalls, forward
or reverse motion, acceleration spikes and clutch lockup. The braking test uses 30% brake
on the game map and records fourth-gear stalls between 25.8 and 27.3 km/h.

## Controls

### Xbox-compatible controller (default "Thumb shift" layout)

| Action | Input |
|---|---|
| Clutch / Throttle | LT / RT (analog) |
| Brake | Right stick down or A |
| Steer | Left stick |
| Shift up / down | B / X |
| Neutral / hazards | Tap / hold D-pad down |
| Engine start/stop | Y |
| Handbrake | RB |
| Camera | LB |
| Indicators | D-pad left / right |
| Headlights / high beam | Tap / hold D-pad up |
| Look around / look back | Right stick L/R / R3 |
| Horn | L3 |
| Reset / cycle 4WD | Tap / hold Back |
| Menu | Start |

A second layout ("Shoulder / paddles": R1 up, L1 down, X ignition, Y camera, B handbrake) is
selectable in the menu. All settings (car, paint, load, A/C, time, weather, graphics, layout,
clutch realism, bite marker, vibration, steering sensitivity, units, camera, seat, FOV, HUD mode,
odometer) persist in `user://settings.cfg`. With controller layouts, the help screen lists every
binding.

### Keyboard fallback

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
  night), SSAO and volumetric fog (Ultra), restrained glow (`glow_hdr_luminance_cap` 1.55 day →
  0.95 night, bloom 0), and a precision-robust custom sky shader with sun, moon, round stars,
  Milky Way and five-octave multi-layer billowy clouds. Ultra adds screen-space reflections alongside the local probe.
- **Final post-process & material polish (`scripts/post_fx.gd`, `shaders/post_fx.gdshader`):**
  CanvasLayer 0 (below HUD/menu on layer 1, so UI stays pixel-sharp): 5-tap clamped sharpening,
  wide clarity, ACES-friendly filmic grade and vignette, with per-preset strength (0.28/0.28/0.40
  sharpen). At runtime it swaps world materials to the 2K Poly Haven maps, boosts normal depth
  ×1.22, hot-swaps night windows/shopfronts to `shaders/gfx_window.gdshader` and retints shop
  emissives so night lights read warm instead of clipping to white.
- **DLSS:** Godot 4.8 exposes no DLSS/NGX API (only FSR 1.0/FSR 2.2, MetalFX, MSAA/SMAA/FXAA/TAA).
  The supplied `ngx_dlss_demo_windows.zip` is NVIDIA's 2019 Donut/NVRHI C++ DLSS 2.0 sample, not a
  Godot plugin, and is not integrated. Instead the game renders native 1920×1080 with temporal AA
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

Ultra uses 4K asphalt diffuse, normal and roughness maps plus 28-step screen-space
reflections. High keeps native resolution with 2K asphalt and uses the sky and car
probe for reflections. Performance uses 2K asphalt with upscaling. Moving the camera
can reveal missing offscreen detail in reflections. Try High if Ultra dips in rain.

Tall offices use two tiled façades with illuminated windows. Smaller blocks use
recessed glazing and blinds. Near and distant trees share culling bounds.
The eight existing right-hand-drive models have revised paint, lenses and glass,
a fitted centre panel and a heading-up map of local roads. The rotary knobs
are decorative. Vega shows speed and RPM on the centre display.


The project renders at native **1920×1080 fullscreen** (`window/size/mode=3`, viewport 1920×1080,
stretch disabled, `scaling_3d/scale=1.0`, anisotropy 16×, debanding on; windowed F11 override
1536×864 for 125% Windows scaling). FSR handles its own temporal resolve on Performance.

| Preset | 3D resolution & AA | SSAO / SSIL / volumetric fog | Sun shadow | Shadow atlas | Mesh LOD threshold | Post FX sharpening | Rain particles |
|---|---|---|---|---|---|---|---|
| Ultra | Native 1.0, TAA | On / Off / On | 4 splits, 142 m | 4096 | 0.9 | 0.28 | 7000 |
| High | Native 1.0, TAA | On / Off / Off | 2 splits, 112 m | 2048 | 1.15 | 0.28 | 5000 |
| Performance | FSR 2.2 Quality (0.67×) + post sharpen | On / Off / Off | 1 split, 88 m, moon shadows off | 1024 | 1.45 | 0.40 | 3200 |

World textures are swapped at runtime to 2K Poly Haven maps (VRAM-compressed with mipmaps), and
the final-screen pass adds 5-tap clamped sharpening + clarity + filmic grade + vignette on
CanvasLayer 0 beneath the HUD/menu. The HUD redraws at 30 Hz, traffic lamps are merged into two
meshes per vehicle, wheel/steering meshes skip shadow passes, power-line strips are widened to
stay resolved at 1080p, and all path/ground geometry is MultiMesh- or chunk-batched.

## Frame pacing and G-SYNC

In **Drive → Frame pacing**, **VRR Auto** keeps V-Sync enabled and caps FPS
below the active screen's refresh ceiling. The cap follows the
[Godot frame limit recommendation](https://docs.godotengine.org/en/stable/classes/class_engine.html#class-engine-property-max-fps)
with at least 2 Hz of margin. Moving the window to another refresh rate
updates the cap within about a second. VRR 60, 72 and 90 add lower limits.
V-Sync removes the game cap. Uncapped disables game V-Sync as well.

Enable Adaptive-Sync on the monitor if required. In NVIDIA Control Panel,
open **Display → Set up G-SYNC**, enable G-SYNC for windowed and full screen,
select the gaming display and apply. See [NVIDIA setup instructions](https://www.nvidia.com/content/Control-Panel-Help/vLatest/en-us/mergedProjects/nvdsp/To_use_variable_refresh_rates.htm).
The game cannot enable or verify hardware VRR. Use the driver's G-SYNC
indicator to check it during play.

For a repeatable comparison, run the fullscreen benchmark with
`-s tests/benchmark.gd -- 0 day chase 720 3` for Auto or replace the last
argument with `0` for VRR 72. Omitting the last argument runs uncapped.
These are game frame intervals on a scripted route, not display scanout times.

| RTX 4060 Laptop, 1080p Ultra, 200 Hz | Average FPS | 1% low FPS | p99 ms |
|---|---:|---:|---:|
| VRR Auto (188 cap) | 88.4 | 62.7 | 14.61 |
| VRR 72 | 71.9 | 52.7 | 17.46 |

## Performance Benchmarks

### Current graphics pass

RTX 4060 Laptop, Vulkan Forward+, 1920×1080 Ultra, VRR Auto, daytime city,
720 measured frames per scripted run. Frame intervals include live traffic.

| View | Average FPS | 1% low FPS | Median ms | p99 ms | VRAM MiB |
|---|---:|---:|---:|---:|---:|
| Chase | 86.0 | 61.9 | 11.69 | 14.97 | 2186 |
| Cockpit | 83.1 | 61.4 | 12.02 | 15.49 | 2201 |

The previous VRR Auto chase run averaged 88.4 FPS. The difference of 2.4 FPS
is from single runs. The figures below describe earlier builds.


### City driving test release

Godot 4.8, RTX 4060 Laptop GPU, 1920 x 1080 Ultra, VSync disabled. The two final
daytime runs used the same scripted city path, live traffic and 1,080 measured frames.

| Camera | Average FPS | 1% low FPS | Median ms | p95 ms | p99 ms | VRAM MiB |
|---|---:|---:|---:|---:|---:|---:|
| Chase | 93.8 | 69.4 | 10.67 | 13.22 | 13.82 | 2009 |
| Cockpit | 85.5 | 58.9 | 11.74 | 14.85 | 15.53 | 2026 |

Results vary. A separate development run before traffic smoothing recorded 75.8 FPS
and a 22.1 FPS 1% low. The route does not cover all weather or first-use shader stalls.

### Previous vehicle rendering build

Godot 4.8 stable, Vulkan Forward+, NVIDIA GeForce RTX 4060 Laptop GPU. The car rendering pass before the clear-day fog optimisation was tested in fullscreen 1920 x 1080, Ultra, daylight, VSync off. Each
run follows the Aro K10 on a scripted city route with active traffic and pedestrians.
The benchmark skips 90 warm-up frames and records 1,080 frames. Memory and draw counts
are end-of-run samples. These figures cover the daytime route only.

| Camera | Average FPS | 1% low FPS | Median ms | p95 ms | p99 ms | Draws | VRAM MiB |
|---|---:|---:|---:|---:|---:|---:|---:|
| Chase | 90.5 | 60.3 | 11.07 | 13.48 | 14.99 | 1,125 | 2,096 |
| Cockpit | 84.1 | 60.7 | 11.89 | 14.71 | 15.54 | 1,179 | 2,111 |

To reproduce, run these commands from the project directory with Godot 4.8 on PATH.

```powershell
godot --path . --fullscreen --resolution 1920x1080 -s tests/benchmark.gd -- 0 day chase 1080
godot --path . --fullscreen --resolution 1920x1080 -s tests/benchmark.gd -- 0 day cockpit 1080
```

Moving the reflection probe during development caused a 96.6 ms spike on this route.
The shipped setup keeps the probe fixed during driving and reserves two reflection
slots instead of the engine default of 64. An earlier build's weather benchmarks are
available in the [previous driving release](https://github.com/Gyrusk/Car-Game/tree/a3c145a#performance-benchmarks).

Optimization steps carried in this build: merged traffic lamp meshes (2 draws/vehicle), removed
unused premium traffic GLB scenes, shadow-split/atlas scaling per preset, disabled wheel/steering
shadow passes, cached HUD styleboxes, batched minimap drawing and 30 Hz HUD redraws, cached trail
route lengths, 4-candidate traffic signal checks, removed old procedural car mesh generation, and
vehicle wheel-zone pre-compression instead of stretched wheel meshes. World build time is ~8.5–9.5 s
at startup.

## System requirements

- Windows 10/11 (tested on Windows, Vulkan), Linux/macOS should work with Godot 4.8.
- GPU: Vulkan-capable; RTX 4060 Laptop or similar for native 1080p Ultra on the measured city route. Slower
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
| `lugging.gd` | Closed-throttle stall table for 2nd–6th, band cruising, low range, 6% grade lugging, clutch-disengaged safety, bump starts | Pass |
| `pacing_test.gd` | Quality switching, façade textures, VRR caps, frame pacing menu and seven camera modes | Pass |
| `city_test.gd` | Manual launch through third gear to a controlled stop, missed gear and overshoot | Pass |
| `drivetrain_test.gd` | Idle stability, A/C idle load, 10%/15%/25%/35% RT first and reverse launches for all 8 cars, clutch dump, third-gear starts, engine braking, limiter, clutchless rev-match, money shift over-rev, clutch heat/fade, restart, 4WD modes, payload effect | Pass |
| `fleet_test.gd` | All 8 GLBs loaded, RHD steering position, 4 wheel assemblies, steering/spin animation, paint/glass/lamp materials, spotlights, cockpit/hood/rear anchors, Ackermann | Pass |
| `sim_test.gd` | End-to-end CarSim scenarios + 0–60/0–100/top-speed metrics (11.2–14.0 s to 100 km/h, 139–176 km/h), reverse, bump start, 4WD | Pass |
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
- **Cockpit** displays use metric units. Some cabins share the same geometry. Wheel switches
  are decorative. Mirrors show environmental reflections and cannot be used to judge traffic.
  Wipers, gear levers and pedals are static. The glass has no individual rain droplets.
- **Motion quality** can vary by driver and scene. Temporal AA can leave trails around moving
  traffic. The first encounter with a new material or a camera change can still cause a hitch.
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
- **Graphics** use temporal AA on Ultra and High. SSR runs on Ultra. DLSS is unavailable. FSR 2.2
  Performance mode can soften fine details. Live rear-view video is not implemented.
- **Performance** varies with weather, traffic, camera and power limits. The current
  benchmarks cover Ultra in daylight and do not establish a sustained 120 FPS.
- **Audio:** fully synthesized, not recorded samples; vehicle sounds are stylized by cylinder count
  and fuel type rather than per-model recordings.

## Changelog

- **City driving test** adds a scored manual exercise, live stop distance, saved best,
  torque-dependent vibration and a revised garage. The sky now uses two HDR panoramas.
  Nearby traffic moves between AI ticks and trees use smaller visibility groups.

- **Vehicle rendering update** added live dashboard screens, steering wheel trim, body-mounted
  cockpit view, clearcoat reflections and contact shadows. Switched the native presets to
  temporal AA and kept reflection capture out of active driving.

- **Manual driving update** added calibrated stall speeds for each gear, smoother LT take-up,
  low-range shift guidance, rev-match targets and controller launch regression tests.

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
