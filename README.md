# Indian Driving Simulator

A free-roam manual driving game built in **Godot 4.8**. Drive through a fictional Indian city, practise hill starts, or take the ring road past the lake. The simulation runs at 120 physics ticks per second with four drivetrain steps per tick.

![Vireo GT on a city street in the morning](docs/city.png)

## Performance

A short city benchmark on an RTX 4060 Laptop GPU with Godot 4.8 Forward+, fullscreen 1920 × 1080, Ultra, clear weather and VSync disabled. The same camera path runs for 40 warm-up frames and 120 measured frames with live traffic. The updated run also includes pedestrians and foliage. These are single local runs. Frame rates vary with the scene, laptop power settings and weather.

| City run | Mean FPS | Median frame | 95th percentile frame | Final frame primitives |
|---|---:|---:|---:|---:|
| Before | 49.9 | 19.89 ms | 25.06 ms | 11.0 million |
| Updated | 78.1 | 12.58 ms | 16.40 ms | 5.2 million |

Ultra uses temporal antialiasing, ambient occlusion and screen-space reflections in wet conditions. Tiled terrain, distance-based mesh detail and shorter shadow ranges reduce work outside the immediate driving area. Performance mode uses FXAA and shorter shadows.

## Run the game

1. Clone this repository or download and extract the ZIP.
2. Install the standard [Godot 4.8 build](https://godotengine.org/download/archive/4.8-stable/). The project uses Forward+ and was tested on Windows with Vulkan.
3. Import `project.godot` in the editor. Allow several minutes for the first import of the GLB models and 2K materials. Press **F5**.
4. Select **Car**, browse with left/right and press Enter to drive the selected vehicle. The graphics menu includes High and Performance presets for slower hardware.

On Windows, [Play.bat](Play.bat) also supports `tools/Godot_v4.8-stable_win64.exe` or a `godot.exe` on PATH. The engine and generated cache are excluded from Git.

## First drive

Hold **Shift**, tap **I** and wait for the engine to start. With Shift held, tap **E** to select first. Add a little throttle with **W**, then release Shift. Keyboard clutch release is gradual. On a controller, ease the left trigger through the bite point. Press the clutch before coming to a stop in gear.

| Action | Keyboard | Default Xbox layout |
|---|---|---|
| Engine | I | Y |
| Clutch / throttle | Shift / W | LT / RT |
| Brake | S | Right stick down or A |
| Steering | A / D | Left stick |
| Shift up / down | E / Q | B / X |
| Neutral | N | D-pad down |
| Reverse | Q from neutral when stopped | X from neutral when stopped |
| Handbrake | Space | RB |
| Change camera | C | LB |
| Look left / right / back | Z / X / B | Right stick or D-pad left/right, click right stick for rear view |
| Headlights / horn | L / H | D-pad up / left stick click |
| Reset / menu | R / Esc | View / Menu |

## Three Indian-inspired manuals

The game uses fictional names and generic exterior meshes. Manufacturer data anchors the peak engine output. Intermediate torque samples, idle control, clutch, mass, tyre radius, final drive and gearbox ratios are simulation estimates. These are not licensed replicas or factory-calibrated models.

| In-game vehicle | Reference engine | Peak power | Peak torque | Gearbox |
|---|---|---:|---:|---|
| Aro K10 | [Alto K10 petrol](https://www.marutisuzuki.com/arena/alto-k10/price) | 50.4 kW at 5,600 rpm | 91.1 Nm at 3,400 rpm | 5-speed FWD |
| Breeze | [Brezza K15C petrol](https://www.marutisuzuki.com/corporate/technology/engine) | 75.8 kW at 6,000 rpm | 136.8 Nm at 4,400 rpm | 5-speed FWD |
| Dune | [Thar 2.2 mHawk diesel](https://mvault-cloudfront.mahindra.com/2025/08/26/Owners-Manuals/Thar-BS6/thar-BS6-owner-manual.html) | 97 kW at 3,750 rpm | 300 Nm at 1,600–2,800 rpm | 6-speed RWD |

Also available are the Kestrel hatch, Vireo GT coupe, Brute V8, Ox diesel pickup and Arc V10. Each has its own [vehicle data](scripts/car_data.gd).

| Aro K10 in town | Dune on the ring road |
|---|---|
| ![Silver Aro with tachometer and pedal display](docs/aro.png) | ![Dune on a hillside road](docs/dune.png) |

## What determines the usable speed in each gear?

The HUD shows the road speed corresponding to idle and redline in the selected gear. These are reference speeds with the clutch locked and the tyres rolling freely. They are neither hard speed limits nor recommended shift points.

```text
km/h = engine rpm × 2π × tyre radius in metres × 0.06 / (gear ratio × final drive)
```

The Vireo GT in third turns about **905 rpm at 21 km/h** and **1,293 rpm at 30 km/h**. On level ground, idle control can sustain a crawl. A gradient increases required torque. Under load, the engine can shudder, lose speed and stall. Downshifting increases wheel torque. Pressing the clutch fully lets the engine idle independently of road speed.

### Low-speed test

Each engine has a limited idle governor. Launch assistance fades as the clutch locks. The simulation estimates how much crankshaft torque the road and brakes require through the selected ratio. As speed drops under load, irregular firing reduces delivered torque and drives camera shake, sound and controller feedback.

In the [low-RPM scenario](tests/lugging.gd), the Kestrel starts at 18 km/h in third with the clutch fully released. With no throttle on level ground it shudders and stalls after 17.2 seconds at 10.2 km/h. On a 6% climb with 8% throttle it stalls after 1.9 seconds at 13.3 km/h. These results describe the simulated car and are not prescribed stall speeds. The Dune diesel retains enough idle torque to crawl in first on a 4.5% grade.

The [drivetrain](scripts/drivetrain.gd) solves clutch torque and tyre grip together. The [vehicle model](scripts/car.gd) adds load transfer, cornering, rolling resistance, drag and slope. ABS releases and reapplies service-brake pressure using wheel slip, with an indicator and controller feedback. It uses axle-level sensing and a shared driven-wheel speed for AWD. The handbrake bypasses ABS.

![Breeze at night with a bus, illuminated shopfronts and a junction](docs/night.png)

## World and current limits

- 192 vehicles follow six left-hand circuits, slow for bends, queue and respond to the player. Routes are fixed. Traffic does not yet negotiate arbitrary junctions or overtake.
- Seven pedestrian models walk along pavements or stand outside shops. Only nearby blocks update. They are visual scenery with no crossing or collision AI.
- Day/night, rain, wet-road grip, four cameras, controller vibration, synthesized engine sound and tyre effects are available.
- Imported vehicle exteriors use single-piece meshes with added rear lights and registration plates. Their wheels are visually fixed. Hood and cockpit cameras use the original procedural models. The city repeats modular shops, homes and apartment buildings.
- The map is fictional. See [asset credits and source links](CREDITS.md) for the models, tree and surface materials.

## Verification

After importing, run these commands from the repository root with Godot available as `godot`. Inspect output for script errors and failed assertions. The last two scripts open a render window for the benchmark and screenshots.

```sh
godot --headless --path . -s tests/gears.gd --quit-after 1
godot --headless --path . -s tests/lugging.gd --quit-after 1
godot --headless --path . -s tests/handling.gd --quit-after 1
godot --headless --path . -s tests/traffic_test.gd --quit-after 1
godot --headless --path . -s tests/sim_test.gd --quit-after 1
godot --path . --fullscreen --resolution 1920x1080 -s tests/benchmark.gd
godot --path . -s tests/showcase.gd
```

The gear test compares a gentle first-gear launch, a third-gear start, and level versus uphill driving at 21 km/h. Handling tests cover high-gear stalls and full braking from 90 km/h on dry and wet roads. The traffic test follows the fleet for 60 simulated seconds and checks road placement, spacing and player contact.
