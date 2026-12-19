# Credits & asset licenses

This project is an original simulator built on open, appropriately licensed assets. Every third-party asset, author, source URL, license and modification is listed below.

**Attribution summary (CC BY 4.0):** 3D vehicle, prop, tree and rigged crowd models by **Vinish.Dev** (https://vinish.dev), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), modified for this project (right-hand-drive mirroring, Indian plates, decimation, atlas packing, garment tinting, re-scaling, accessory removal).

---

# 1. Vehicles, traffic cars and registration plates

The 3D car models below are by **Vinish.Dev** - "Free Realistic Car 3D Models" -
licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) (attribution: `CC BY 4.0, Vinish.Dev`).

- Source page: https://vinish.dev/free-3d-models/realistic-cars
- License: https://creativecommons.org/licenses/by/4.0/

## Modifications applied to every vehicle model

Done by `tools/prepare_vehicles.py` (this project), not by the original author:

1. Mirrored across the YZ plane to convert left-hand drive to right-hand drive (positions/normals x negated, tangents (-x,y,z,-w), triangle winding reversed, node translation.x negated, node rotation (x,y,z,w) -> (x,-y,-z,w)); the steering wheel and driver sit on the right (-X) with the nose facing +Z.
2. Renamed `Wheel_FL`/`Wheel_FR` and `Wheel_RL`/`Wheel_RR` nodes to keep left = +X after mirroring, and baked the left-wheel 180-degree flip into separate mirrored left-wheel meshes so every wheel node has identity rotation.
3. Replaced the license-plate texture with a rendered Indian HSRP-style front/rear atlas and rebuilt the `Plate` primitive UVs so the registration mark reads correctly on both plates.
4. Mirrored the `Screens` primitive UVs so dashboard text stays readable.
5. Renamed the glTF scene to the game id, added metadata (copyright/extras) and, where noted, removed accessory geometry.

## Playable cars (`assets/vehicles/`)

| Game id | Source model (title) | Author | Source URL | License | Registration plate | Extra modifications |
| --- | --- | --- | --- | --- | --- | --- |
| `aro_k10` | Retro City Car (retro-city-car) | Vinish.Dev | https://models.vinish.dev/realistic-cars/retro-city-car.glb | CC BY 4.0, Vinish.Dev (https://creativecommons.org/licenses/by/4.0/) | KA 03 MG 2417 (private) | RHD mirror, wheel-name swap, Indian plate atlas, Screens UV mirror |
| `saffron_120` | Hot Hatchback (hot-hatchback) | Vinish.Dev | https://models.vinish.dev/realistic-cars/hot-hatchback.glb | CC BY 4.0, Vinish.Dev (https://creativecommons.org/licenses/by/4.0/) | KA 01 AB 1234 (private) | RHD mirror, wheel-name swap, Indian plate atlas, Screens UV mirror |
| `vega_120` | Electric Fastback (electric-fastback) | Vinish.Dev | https://models.vinish.dev/realistic-cars/electric-fastback.glb | CC BY 4.0, Vinish.Dev (https://creativecommons.org/licenses/by/4.0/) | KA 05 Z 9876 (private) | RHD mirror, wheel-name swap, Indian plate atlas, Screens UV mirror |
| `breeze_150` | Boxy Off-Roader (boxy-off-roader) | Vinish.Dev | https://models.vinish.dev/realistic-cars/boxy-off-roader.glb | CC BY 4.0, Vinish.Dev (https://creativecommons.org/licenses/by/4.0/) | KA 51 MM 4421 (private) | RHD mirror, wheel-name swap, Indian plate atlas, Screens UV mirror; removed rear ladder (652 triangles) |
| `terra_150d` | Luxury SUV (luxury-suv) | Vinish.Dev | https://models.vinish.dev/realistic-cars/luxury-suv.glb | CC BY 4.0, Vinish.Dev (https://creativecommons.org/licenses/by/4.0/) | KA 09 E 7788 (private) | RHD mirror, wheel-name swap, Indian plate atlas, Screens UV mirror |
| `dune_220d` | Boxy Off-Roader (boxy-off-roader) | Vinish.Dev | https://models.vinish.dev/realistic-cars/boxy-off-roader.glb | CC BY 4.0, Vinish.Dev (https://creativecommons.org/licenses/by/4.0/) | KA 02 N 1200 (private) | RHD mirror, wheel-name swap, Indian plate atlas, Screens UV mirror; removed roof rack, rooftop cargo box and LED light bar, rear ladder (4372 triangles) |
| `scorpio_220d` | Boxy Off-Roader (boxy-off-roader) | Vinish.Dev | https://models.vinish.dev/realistic-cars/boxy-off-roader.glb | CC BY 4.0, Vinish.Dev (https://creativecommons.org/licenses/by/4.0/) | KA 41 6620 (private) | RHD mirror, wheel-name swap, Indian plate atlas, Screens UV mirror |
| `fortuner_280d` | Luxury SUV (luxury-suv) | Vinish.Dev | https://models.vinish.dev/realistic-cars/luxury-suv.glb | CC BY 4.0, Vinish.Dev (https://creativecommons.org/licenses/by/4.0/) | KA 19 CC 1900 (private) | RHD mirror, wheel-name swap, Indian plate atlas, Screens UV mirror |

## Traffic cars (`assets/traffic_vehicles/`)

| Game id | Source model (title) | Author | Source URL | License | Registration plate | Extra modifications |
| --- | --- | --- | --- | --- | --- | --- |
| `exec_sedan` | Executive Sedan (executive-sedan) | Vinish.Dev | https://models.vinish.dev/realistic-cars/executive-sedan.glb | CC BY 4.0, Vinish.Dev (https://creativecommons.org/licenses/by/4.0/) | KA 01 MN 5520 (private) | RHD mirror, wheel-name swap, Indian plate atlas, Screens UV mirror |
| `sport_sedan` | Sport Sedan (sport-sedan) | Vinish.Dev | https://models.vinish.dev/realistic-cars/sport-sedan.glb | CC BY 4.0, Vinish.Dev (https://creativecommons.org/licenses/by/4.0/) | KA 53 AC 4521 (commercial) | RHD mirror, wheel-name swap, Indian plate atlas, Screens UV mirror |
| `grand_tourer` | Grand Tourer (grand-tourer) | Vinish.Dev | https://models.vinish.dev/realistic-cars/grand-tourer.glb | CC BY 4.0, Vinish.Dev (https://creativecommons.org/licenses/by/4.0/) | KA 01 GT 7788 (private) | RHD mirror, wheel-name swap, Indian plate atlas, Screens UV mirror |
| `limo` | Luxury Limousine (luxury-limousine) | Vinish.Dev | https://models.vinish.dev/realistic-cars/luxury-limousine.glb | CC BY 4.0, Vinish.Dev (https://creativecommons.org/licenses/by/4.0/) | KA 01 LM 0007 (private) | RHD mirror, wheel-name swap, Indian plate atlas, Screens UV mirror |
| `muscle` | Muscle Coupe (muscle-coupe) | Vinish.Dev | https://models.vinish.dev/realistic-cars/muscle-coupe.glb | CC BY 4.0, Vinish.Dev (https://creativecommons.org/licenses/by/4.0/) | KA 03 MX 1969 (private) | RHD mirror, wheel-name swap, Indian plate atlas, Screens UV mirror |
| `supercar` | Mid-Engine Supercar (mid-engine-supercar) | Vinish.Dev | https://models.vinish.dev/realistic-cars/mid-engine-supercar.glb | CC BY 4.0, Vinish.Dev (https://creativecommons.org/licenses/by/4.0/) | KA 02 SP 0088 (private) | RHD mirror, wheel-name swap, Indian plate atlas, Screens UV mirror |
| `classic_coupe` | Rear-Engine Sports Coupe (rear-engine-sports-coupe) | Vinish.Dev | https://models.vinish.dev/realistic-cars/rear-engine-sports-coupe.glb | CC BY 4.0, Vinish.Dev (https://creativecommons.org/licenses/by/4.0/) | KA 04 CL 1965 (private) | RHD mirror, wheel-name swap, Indian plate atlas, Screens UV mirror |

## Indian registration plates (`assets/plates/`)

Original artwork generated procedurally by this project (`tools/prepare_vehicles.py`, PIL renderer): HSRP-inspired white private / yellow commercial / green electric plates with blue `IND` strip and Ashoka Chakra, embossed lettering, snap-lock rivets and a fictional laser PIN. All registration marks are fictional Karnataka (`KA`) numbers for the simulator.

| File | Text | Kind | Used by |
| --- | --- | --- | --- |
| `assets/plates/ka_03_mg_2417.png` | KA 03 MG 2417 | private | aro_k10 |
| `assets/plates/ka_01_ab_1234.png` | KA 01 AB 1234 | private | saffron_120 |
| `assets/plates/ka_05_z_9876.png` | KA 05 Z 9876 | private | vega_120 |
| `assets/plates/ka_51_mm_4421.png` | KA 51 MM 4421 | private | breeze_150 |
| `assets/plates/ka_09_e_7788.png` | KA 09 E 7788 | private | terra_150d |
| `assets/plates/ka_02_n_1200.png` | KA 02 N 1200 | private | dune_220d |
| `assets/plates/ka_41_6620.png` | KA 41 6620 | private | scorpio_220d |
| `assets/plates/ka_19_cc_1900.png` | KA 19 CC 1900 | private | fortuner_280d |
| `assets/plates/ka_01_mn_5520.png` | KA 01 MN 5520 | private | exec_sedan |
| `assets/plates/ka_53_ac_4521.png` | KA 53 AC 4521 | commercial | sport_sedan |
| `assets/plates/ka_01_gt_7788.png` | KA 01 GT 7788 | private | grand_tourer |
| `assets/plates/ka_01_lm_0007.png` | KA 01 LM 0007 | private | limo |
| `assets/plates/ka_03_mx_1969.png` | KA 03 MX 1969 | private | muscle |
| `assets/plates/ka_02_sp_0088.png` | KA 02 SP 0088 | private | supercar |
| `assets/plates/ka_04_cl_1965.png` | KA 04 CL 1965 | private | classic_coupe |
| `assets/plates/ka_01_ac_4521.png` | KA 01 AC 4521 | commercial | catalog variant |
| `assets/plates/ka_57_b_8890.png` | KA 57 B 8890 | commercial | catalog variant |
| `assets/plates/ka_25_c_1200.png` | KA 25 C 1200 | commercial | catalog variant |
| `assets/plates/ka_05_ev_9876.png` | KA 05 EV 9876 | ev | catalog variant |
| `assets/plates/ka_01_ev_4500.png` | KA 01 EV 4500 | ev | catalog variant |

---

# 2. World assets (textures, props, trees, signage)

Assets added under `assets/world/` for the open-world overhaul (world.gd / streets.gd / greenery.gd / atmosphere.gd).
Existing credits in `CREDITS.md` still apply (asphalt_02, grass_ground, grey_plaster, palm-tree.glb, island_tree_02.glb are reused).

## Graphics update

- [Facade 017](https://ambientcg.com/view?id=Facade017) and [Facade 018 A](https://ambientcg.com/view?id=Facade018A) by ambientCG, CC0. Colour, emission and roughness maps are used on office towers.
- [Asphalt 02](https://polyhaven.com/a/asphalt_02) by Poly Haven, CC0. Ultra uses the 4K diffuse, OpenGL normal and roughness maps.

## Poly Haven (CC0 1.0)

https://polyhaven.com/license

Textures (1K JPG: diffuse, OpenGL normal, ARM) downloaded to `assets/world/tex/`:

- [Leafy Grass](https://polyhaven.com/a/leafy_grass) - `leafy_grass_*.jpg`
- [Red Laterite Soil Stones](https://polyhaven.com/a/red_laterite_soil_stones) - `red_laterite_soil_stones_*.jpg`
- [Rock Face 03](https://polyhaven.com/a/rock_face_03) - `rock_face_03_*.jpg`
- [Brown Mud Dry](https://polyhaven.com/a/brown_mud_dry) - `brown_mud_dry_*.jpg`
- [Painted Plaster Wall](https://polyhaven.com/a/painted_plaster_wall) - `painted_plaster_wall_*.jpg`
- [Concrete Wall 003](https://polyhaven.com/a/concrete_wall_003) - `concrete_wall_003_*.jpg`
- [Clay Roof Tiles 02](https://polyhaven.com/a/clay_roof_tiles_02) - `clay_roof_tiles_02_*.jpg`
- [Corrugated Iron](https://polyhaven.com/a/corrugated_iron) - `corrugated_iron_*.jpg`
- [Pavement 02](https://polyhaven.com/a/pavement_02) - `pavement_02_*.jpg`
- [Brick Pavement 02](https://polyhaven.com/a/brick_pavement_02) - `brick_pavement_02_*.jpg`
- [Asphalt 04](https://polyhaven.com/a/asphalt_04) - `asphalt_04_*.jpg` (worn repair patches in the road shader)
- [Asphalt 02](https://polyhaven.com/a/asphalt_02) - 2K set (see below)

2K runtime replacement maps (36 JPGs, VRAM-compressed with mipmaps) downloaded to
`assets/world/tex2k/`, swapped onto the world shaders at runtime by `scripts/post_fx.gd`:
`leafy_grass`, `red_laterite_soil_stones`, `rock_face_03`, `brown_mud_dry`, `painted_plaster_wall`,
`concrete_wall_003`, `clay_roof_tiles_02`, `corrugated_iron`, `pavement_02`, `brick_pavement_02`,
`asphalt_02`, `asphalt_04` — each as diffuse (`_diff`), OpenGL normal (`_nor`) and ARM
(`_arm`/`_rough`) maps.

Model (CC0):

- [Jacaranda Tree](https://polyhaven.com/a/jacaranda_tree) - 1K glTF source merged to a single mesh and decimated with glTF Transform + meshoptimizer (`@gltf-transform/core`, `@gltf-transform/functions`, `meshoptimizer`) -> `assets/world/trees/jacaranda_tree.glb` (~30k tris).

## Vinish.Dev (CC BY 4.0)

https://vinish.dev - free 3D models, license CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/).
Source files from `https://models.vinish.dev/<category>/<name>.glb`; merged into single-mesh GLBs and decimated where noted (via `tools/world_merge.py` + `tools/world_opt.mjs`).

Props in `assets/world/props/` (used in world):
bus_stop, bicycle (decimated), litter_bin, food_cart, traffic_signal, dumpster, fire_hydrant, street_bollard, street_light, road_barrier, speed_limit_sign, stop_sign, yield_sign, street_name_sign, road_works_sign, tower_crane, cement_mixer, skip, road_roller, tractor, trailer, windpump, fence, gate, milk_churn, utility_pole, manhole_cover, scaffold, site_fence, steel_beams, vending_machine, parking_meter, bike_rack, wheelie_bin, billboard, mixer_truck, dump_truck (decimated), excavator (decimated).

Trees in `assets/world/trees/` (used in world):
oak_tree (decimated) - used for neem/mango/oak; acacia_tree - used for gulmohar/acacia; italian_cypress - ashoka; fan_palm (decimated), weeping_willow (decimated), box_hedge, dead_tree, fern, flowering_shrub, grass_tuft, round_bush, wildflower_patch, young_staked_tree (available / partially used by distant proxies).

Buildings in `assets/world/buildings/` (prepared, available for future use; not placed by the current procedural city):
apartment_block_01, apartment_block_02, bungalow, family_house, mediterranean_villa (decimated), modern_house, townhouses.

## Generated in-project (no third-party license)

- `assets/world/signs_atlas.png` - shop signboards (English + Kannada/Hindi) generated by `tools/gen_signs.py` using PIL + HarfBuzz (`uharfbuzz`) + FreeType (`freetype-py`) shaping with the locally installed Windows Nirmala UI font. Text is rasterized into the atlas; the font file is not redistributed.
- `assets/world/road_signs.png` - direction boards, bus/metro/toll/petrol signs and safety slogans, same generator.
- `assets/world/hoardings.png` - four roadside hoarding artworks, same generator.
- `assets/world/foliage_atlas.png` - grayscale alpha foliage cards (broadleaf, blossom, acacia, palm frond, fan frond, cypress, banana, grass, paddy, wildflower, bush) generated procedurally by `tools/gen_foliage.py` with PIL.
- All procedural geometry (buildings, ghats, village, metro viaduct, toll plaza, bridges, railway, parks, landmarks) is built at runtime by `scripts/world*.gd`.

---

# 3. Crowds, riders and pedestrian models

All assets used by the pedestrian and rider systems (`scripts/pedestrians.gd`,
`scripts/citizens_lib.gd`, `scripts/citizens_props.gd`, `scripts/riders.gd`,
`shaders/citizen.gdshader`, `shaders/walk.gdshader`).

## 3.1 Rigged citizens — Vinish.Dev "Free Rigged People" (CC BY 4.0)

- **Author:** Vinish.Dev (https://vinish.dev)
- **Source:** https://vinish.dev/free-3d-models/people
- **License:** Creative Commons Attribution 4.0 International (CC BY 4.0)
  https://creativecommons.org/licenses/by/4.0/ — **attribution required**.
- **Suggested credit line (for CREDITS.md / README):**
  > Rigged 3D people models by Vinish.Dev (https://vinish.dev/free-3d-models/people),
  > licensed under CC BY 4.0. Models were re-packed for real-time crowds (merged materials,
  > tintable garments, resampled animations).
- **Files downloaded (originals, kept unmodified in `assets/people/vinish/`):**
  - `business-man.glb` — https://models.vinish.dev/people/business-man.glb
  - `business-woman.glb` — https://models.vinish.dev/people/business-woman.glb
  - `casual-man.glb` — https://models.vinish.dev/people/casual-man.glb
  - `casual-woman.glb` — https://models.vinish.dev/people/casual-woman.glb
  - `construction-worker.glb` — https://models.vinish.dev/people/construction-worker.glb
  - `doctor.glb` — https://models.vinish.dev/people/doctor.glb
  - `runner-woman.glb` — https://models.vinish.dev/people/runner-woman.glb
  - `soldier.glb` — https://models.vinish.dev/people/soldier.glb
- **Original specs:** 13.4k–15.9k triangles, 17-bone humanoid rig (Hips, Spine, Chest, Neck,
  Head, arms, hands, legs, feet), Idle / Walk / Run loop clips, ~0.8–1.3 MB GLB each.
- **Modifications (baked by `tools/bake_citizens.gd` into `assets/people/packed/<name>.scn`):**
  - 8–10 material primitives merged into **one skinned surface** (1 draw call per citizen).
  - Base-colour textures composed into a 1024×1088 atlas per model (face 1024×512,
    garment textures 256² with wrapped 4 px padding), BPTC/BC7-compressed with mipmaps;
    normal maps dropped; PBR roughness is constant in `shaders/citizen.gdshader`.
    Result: one ~2 MB `.scn` per model (was 0.8–1.3 MB GLB with 8–10 materials).
  - Garment regions (top / bottom / accent A / accent B / hair) are neutralised to grayscale
    weave detail in the atlas and recoloured per instance with `tint_*` instance uniforms
    (Indian streetwear palettes in `scripts/citizens_lib.gd`). Skin, faces, shoes and
    high-visibility gear stay true to the source textures.
  - Skeleton rests + skin bind data kept from the source; per-instance garment tints,
    height scaling (0.90–1.06), speed (1.1–1.45 m/s walk, 2.65–3.15 m/s jog) and phone /
    talk / browse / vendor / stretch gesture overlays added at runtime
    (`scripts/citizens_lib.gd`).
  - Shared Idle / Walk / Run clips resampled to uniform frames (24 / 16 / 16) for the
    lightweight sampler in `scripts/citizens_anim.gd` (generated file); per-model Hips
    positions and natural stride lengths baked alongside.
- **Bake tool:** `tools/bake_citizens.gd` (Godot headless script; re-run after changing the
  source GLBs or tint group mapping).

## 3.2 Static crowd people — Mint "Everyday People" (CC0)

- **Author:** Mint (https://mint.gg)
- **Source collection:** https://mint.gg/free-3d-models/collection/everyday-people/realistic
- **License:** CC0 1.0 Universal (public domain, no attribution required)
- **Files (pre-existing in `assets/`, unchanged):** `indian-old-woman-in-sari.glb`,
  `woman-in-traditional-sari.glb`, `man-in-casual-clothes.glb`,
  `young-man-in-white-t-shirt.glb`, `woman-in-casual-clothes.glb`, `middle-aged-man.glb`,
  `woman-with-shopping-bags.glb`
- **Modifications:** animated in `shaders/walk.gdshader` (upgraded procedural gait with knee
  flexion, hip sway, torso counter-rotation, idle weight-shift/head turns, talking gesture,
  normal map enabled, and hue-window garment recolouring via instance uniforms). No mesh or
  texture edits.
- **Per-model sources:**
  - https://mint.gg/free-3d-models/indian-old-woman-in-sari
  - https://mint.gg/free-3d-models/woman-in-traditional-sari
  - https://mint.gg/free-3d-models/man-in-casual-clothes
  - https://mint.gg/free-3d-models/young-man-in-white-t-shirt
  - https://mint.gg/free-3d-models/woman-in-casual-clothes
  - https://mint.gg/free-3d-models/middle-aged-man
  - https://mint.gg/free-3d-models/woman-with-shopping-bags

## 3.3 Rider motorcycles — Mint "black-cruiser-motorcycle" (CC0)

- **Author:** Mint (https://mint.gg)
- **Source:** https://mint.gg/free-3d-models/black-cruiser-motorcycle (pre-existing
  `assets/black-cruiser-motorcycle.glb`, unchanged)
- **License:** CC0 1.0 Universal
- **Use (`scripts/traffic_riders.gd`, `scripts/traffic.gd`, `scripts/riders.gd`):** scaled to
  1.95 m length. Every traffic motorcycle (kind 2 in `traffic.gd`) is built by `traffic_riders.gd`
  with the native PBR paint/chrome materials and a posed rider — 24 motorcycles, 10 of them carrying
  a pillion holding the rider's waist; riders are the packed Vinish.Dev citizens posed astride
  procedurally with two-bone IK to the fitted saddle, grips and pegs and a procedural lean/steer
  pose. `scripts/riders.gd` is an optional free-loop rider layer using the same shared helper; it
  is disabled by default (`enabled = false`) so near-miss bikes are not duplicated.

## 3.4 Original work (no third-party assets)

- `scripts/citizens_props.gd` — chai tapri cart built from Godot primitive meshes and
  StandardMaterial3D colours ("CHAI" Label3D uses Godot's built-in font).
- `shaders/citizen.gdshader`, procedural gesture overlays, crowd layout, behaviour and
  culling logic in `scripts/pedestrians.gd`, `scripts/citizens_lib.gd`, `scripts/riders.gd`.
- `scripts/traffic_riders.gd` — shared motorcycle/rider/pillion builder, pose IK and fit-scaling
  helpers used by traffic.gd and riders.gd.

## 3.5 Considered but not used

- tevy.dev CC0 characters / scooters (`casual-walker`, `motor-scooter`, etc.): GLBs use
  `EXT_meshopt_compression` + `KHR_mesh_quantization`, which Godot 4.8's glTF importer
  rejects; downloaded test files were removed (`assets/riders/` deleted).
- Quaternius Universal Base Characters / Universal Animation Library (CC0): not needed —
  Vinish people already ship Walk/Idle/Run clips.

## 3.6 Third-party code

- None. Everything is GDScript + Godot shading language, Godot Engine 4.8.

---

# 4. Base / legacy assets (pre-overhaul, still present in `assets/`)

The GLB source files below are distributed under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The game scales them to fit the simulated vehicles and buildings. These generic models are visual stand-ins.

## Base Mint models (CC0)

- [black-cruiser-motorcycle](https://mint.gg/free-3d-models/black-cruiser-motorcycle)
- [blue-hatchback-car](https://mint.gg/free-3d-models/blue-hatchback-car)
- [blue-pickup-truck](https://mint.gg/free-3d-models/blue-pickup-truck)
- [classic-indian-sedan-car](https://mint.gg/free-3d-models/classic-indian-sedan-car)
- [compact-suv](https://mint.gg/free-3d-models/compact-suv)
- [green-off-road-4x4](https://mint.gg/free-3d-models/green-off-road-4x4)
- [indian-apartment-building](https://mint.gg/free-3d-models/indian-apartment-building)
- [indian-auto-rickshaw](https://mint.gg/free-3d-models/indian-auto-rickshaw)
- [indian-decorated-truck](https://mint.gg/free-3d-models/indian-decorated-truck)
- [indian-house](https://mint.gg/free-3d-models/indian-house)
- [indian-kirana-grocery-shop](https://mint.gg/free-3d-models/indian-kirana-grocery-shop)
- [indian-market-shop-row](https://mint.gg/free-3d-models/indian-market-shop-row)
- [indian-state-transport-bus](https://mint.gg/free-3d-models/indian-state-transport-bus)
- [mid-rise-office-building](https://mint.gg/free-3d-models/mid-rise-office-building)
- [modern-muscle-car](https://mint.gg/free-3d-models/modern-muscle-car)
- [palm-tree](https://mint.gg/free-3d-models/palm-tree)
- [realistic-modern-car](https://mint.gg/free-3d-models/realistic-modern-car)
- [red-sports-car](https://mint.gg/free-3d-models/red-sports-car)
- [silver-city-car](https://mint.gg/free-3d-models/silver-city-car)
- [supercar](https://mint.gg/free-3d-models/supercar)

### Pedestrians

The city uses these [CC0 everyday people models](https://mint.gg/free-3d-models/collection/everyday-people/realistic) with in-game walking and arm motion.

- [indian-old-woman-in-sari](https://mint.gg/free-3d-models/indian-old-woman-in-sari)
- [woman-in-traditional-sari](https://mint.gg/free-3d-models/woman-in-traditional-sari)
- [man-in-casual-clothes](https://mint.gg/free-3d-models/man-in-casual-clothes)
- [young-man-in-white-t-shirt](https://mint.gg/free-3d-models/young-man-in-white-t-shirt)
- [woman-in-casual-clothes](https://mint.gg/free-3d-models/woman-in-casual-clothes)
- [middle-aged-man](https://mint.gg/free-3d-models/middle-aged-man)
- [woman-with-shopping-bags](https://mint.gg/free-3d-models/woman-with-shopping-bags)

## Base Poly Haven assets (CC0)

[CC0 license](https://polyhaven.com/license)

- [Island Tree 02](https://polyhaven.com/a/island_tree_02) reduced to approximately 23,000 triangles with glTF Transform and meshoptimizer
- [Asphalt 02](https://polyhaven.com/a/asphalt_02)
- [Grass Ground](https://polyhaven.com/a/grass_ground)
- [Grey Plaster](https://polyhaven.com/a/grey_plaster)

The material sets use 2K colour, OpenGL normal and roughness maps.

---

# 5. Audio

All engine, transmission, tyre, wind, rain, horn, crash and ambience sounds are synthesized at runtime in GDScript (`scripts/engine_audio.gd`, `scripts/ambience_audio.gd`). No third-party audio recordings are bundled.


---

# 6. Engine & fonts

- Godot Engine 4.8 (MIT license) - https://godotengine.org/license

- Runtime UI text uses Godot's bundled fallback font (Open Sans / Noto, SIL OFL). Shop signboards and road signs were rasterized into textures with the locally installed Windows Nirmala UI font using HarfBuzz/FreeType; the font file itself is not redistributed.

- License texts: CC0 1.0 https://creativecommons.org/publicdomain/zero/1.0/ · CC BY 4.0 https://creativecommons.org/licenses/by/4.0/
## City driving test sky

The sky shader uses two Poly Haven HDR panoramas under [CC0](https://polyhaven.com/license).
The game aligns the panoramas with sunlight and blends them with its weather shader.

- [Kloofendal 48d Partly Cloudy Pure Sky](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky) covers daylight in `sky_day.hdr`.
- [Qwantani Dusk 2 Pure Sky](https://polyhaven.com/a/qwantani_dusk_2_puresky) covers twilight in `sky_evening.hdr`.
