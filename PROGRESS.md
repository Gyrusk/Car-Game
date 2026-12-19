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

# Progress & QA Audit — Indian Driving Simulator (Revamp Pass 3)

**Audit date:** 2026-12-18
**Scope:** user-reported issues after overhaul 2 — high gears never stalling, blurry/low-res
graphics, riderless motorcycles, broken/janky collisions, plus a focused QA sweep (18 findings,
`.work/qa_report.md` scratch).

## Status by area

| Area | Percent | Verified evidence | Remaining honest gap |
|---|---:|---|---|
| 1. Vehicles & RHD interiors | 89% | 8 RHD GLBs, plates, wheel/steer rig, paint/glass/lamps, micro-relief mean body heave; `fleet_test.gd` passes. | 5 unique body shells for 8 cars; model instrument cluster sits left of steering wheel in some shells (HUD cluster is primary); static mirrors/wipers. |
| 2. Manual drivetrain & chassis physics | 95% | High-gear stall cutoffs + zero governor authority in 3rd+; launch assist only while slipping in 1st/2nd/reverse; 15–25% 1st and reverse launches pass for all 8 cars; stall tables pass (`gears`, `lugging`, `drivetrain_test`, `sim_test`, `handling`); 0–100 in 11.4–14.4 s, top 139–175 km/h; `_collide()` now called every tick (5-circle capsule, impulse/friction/torque, wall slide, 0.000 m penetration in 100 km/h wall test); swept traffic separation ≤0.075 m/call with mass impulse and NPC stun. | Open diffs only, no tyre wear/thermal or hydroplaning; torque curves partly estimates; collision is circle-based (no detailed panel deformation). |
| 3. Indian open world | 90% | City/landmarks/countryside/ghat/mountains intact; village spur asphalt now clear of mud lanes (verified height sweep + screenshots); parked bicycles moved onto footpath; power-line strips widened; terrain monsoon puddles toned down; speed breakers heave body with wheels. | Startup world build ~9 s (no threaded streaming); some building kits repeat; median/pillar colliders intentionally intrude at kerb edges; distant clouds stylized. |
| 4. Traffic, riders, pedestrians | 90% | 192 vehicles; 24/24 traffic motorcycles carry IK riders (10 with pillion), 3 rider-carrying bikes visible near spawn, 0 overlap pairs over 120 s, min physical gap 0.85 m; signal stop margins 1.2 m (0 queue violations); bend-parked yield min center 4.56 m / 0.00 m displacement; speed-gated overtaking; round wheels on fitted bus/truck/rickshaw meshes; per-kind surface-raycast lamps; `traffic_test.gd` passes. | Fixed circuits, no arbitrary junction/roundabout router; riders/pedestrians visual only; one transient turner can clip a junction corner <0.5 m; 7 extra traffic GLBs unused. |
| 5. Graphics, lighting, weather, audio | 93% | Native 1920×1080 fullscreen (no TAA), MSAA 4x/2x + SMAA, FSR 2.2 Performance, ACES, restrained glow (`glow_hdr_luminance_cap`), 5-octave sky with precision-robust hashes, 36 Poly Haven 2K mipmapped maps, `gfx_window` night windows, wet shader tuned without noisy SSR, `post_fx` sharpen/clarity/grade/vignette below HUD; day/golden/sunset/night/rain/monsoon screenshots inspected; all Ultra scenarios 85–99 FPS mean, 60+ FPS 1% lows. | DLSS/NGX unavailable in Godot 4.8 (not integrated, documented); SSR off by design; close-up tree leaf cards can look like shards; FSR 2.2 0.67× softer than native; 1K sources remain without mipmaps (bypassed by runtime swap). |
| 6. Menus, garage, cameras, HUD | 84% | Live 3D garage menu, vehicle cards/graph/paint chips/controller monitor, 21 settings, 7 cameras + seat/FOV, 3 HUD modes; post-FX on layer 0 keeps UI pixel-sharp; `input_test.gd` passes. | Paint-only customization; cockpit shows both static model dials and live HUD cluster; no upgrades/tuning/photo mode. |
| 7. Optimization, tests, gallery, docs, GitHub | 92% | All 8 headless tests pass with 0 script errors; benchmark sweep re-measured (Ultra day 90.0/62.2, High day 99.7/64.2, Perf day 101.1/78.7, night/rain/monsoon/fog recorded); 32 gallery shots re-rendered at 1920×1080 and inspected; README, CREDITS, DEVELOPMENT_STATUS, PROGRESS updated; `project.godot` at 1080p fullscreen/AA/AF16/deband. | Performance ~101 FPS mean vs 120+ aspiration (documented); fresh-clone verification run after push (see checklist). |

## Overall: ~92%

Weighted: P1 15% · P2 20% · P3 20% · P4 15% · P5 10% · P6 10% · P7 10% ≈ 92.3.

## QA 18-item disposition

- **P0 world collisions never ran** — fixed: `_collide()` called per physics tick; rewritten
  capsule impulse/friction resolver; regression tests in `traffic_test.gd`.
- **P1-1 bend yield** — fixed: sampled lane-centre corridor (44 m), bend-parked regression passes.
- **P1-2 signal queues** — fixed: stop distance `6.0 + half_length + 1.2 m`, amber clear logic.
- **P1-3 gentle/reverse launch stalls** — fixed: start-off launch assist + governor while slipping,
  tests cover 15/25/35% 1st and reverse for all 8 cars; high-gear stalls unchanged.
- **P1-4 village road terrain/mud overlap** — fixed: mud radial lanes skip road corridor when
  building the village; height sweep and screenshots confirm full asphalt width.
- **P1-5 floating lamps** — fixed: per-kind anchors raycast onto fitted mesh surfaces; day/night
  brightness tuned.
- **P1-6 oval traffic wheels** — fixed: wheel-zone Z pre-compression in `fleet_mesh()`.
- **P2-1 duplicate near-miss rider loops** — fixed: `riders.gd` disabled by default; main wiring
  removed; all traffic bikes carry riders/pillions.
- **P2-2 monsoon blown-white sheen / dither** — fixed: SSR off, wet roughness/specular and terrain
  puddle tuning.
- **P2-3 night windows/shopfronts white** — fixed: `gfx_window.gdshader`, lower emissive, night
  exposure 0.98, glow luminance cap.
- **P2-4/5/6/7 etc.** — P2-6 speed-breaker wheel-in-arch fixed via mean micro heave; P2-7 gallery
  studio/obstruction fixed and all shots re-rendered at 1080p; P2-4 cockpit dual cluster and P2-5
  sparse close-up leaf cards remain documented cosmetic limitations.

## Release checklist

- [x] High-gear stalling, gentle/reverse launches verified by automated tests.
- [x] World and traffic collision resolution implemented, called every tick and regression-tested.
- [x] All 24 traffic motorcycles carry riders (10 pillions); spawn clearance and spacing clean.
- [x] Native 1080p crisp rendering; TAA/SSR off; post-FX wired and UI kept sharp.
- [x] All 8 headless tests pass on final tree.
- [x] Benchmarks re-measured and recorded; no regression versus old build (Ultra day mean 90.0,
      better 1% lows; Performance 1% lows 78.7).
- [x] 32 gallery shots re-rendered at 1920×1080 and visually reviewed.
- [x] README/CREDITS/DEVELOPMENT_STATUS/PROGRESS updated; DLSS limitation stated honestly.
- [x] Working tree committed and pushed; `origin/main` equals local HEAD.
- [x] Fresh clone imported headlessly and passed the full headless test suite.
