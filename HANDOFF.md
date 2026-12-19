# Continue Indian Driving Simulator

## Current

Godot only. This graphics and regression pass is complete. Confirm the branch and
remote with git status and git log before continuing. No Unreal work requested.
Read the latest user request first. If asked to continue without a new priority,
work on the next visual bottleneck, repeated vehicle silhouettes. Compare
Breeze, Dune and Kalinga in docs/gallery. Start with one original, distinct
Indian-market body and matching right-hand-drive cabin. Retain the wheel,
steering, instrument and material bindings and validate them with fleet_test.
Use the screenshots and benchmarks below to check for regressions. Keep any
new model source and redistribution terms in CREDITS.md. Do not assume
additional assets in the working directory are tracked or licensed.

## Checkpoints

- Final 1080p Ultra VRR Auto, 720 frames per run on RTX 4060 Laptop. Chase 86.0 FPS average, 61.9 low, 1379 draws. Cockpit 83.1 average, 61.4 low. Single runs in daylight only. Verified the corrected Vega screenshot.
- The user chose Godot only and no subagents. The goal is a realistic Indian manual driving game that feels smooth on an RTX 4060 Laptop. Keep the frame pacing and driving model intact during graphics changes. Test and push changes to origin/main, including updated screenshots when relevant.
- All ten headless scripts below exited zero. Quality switching, console geometry and tint restoration have explicit regression checks. Driving exam, stall, controls, fleet, handling and traffic checks passed. The gears script reports a closed-throttle stall for Aro in third at 17.9 km/h.
- All 32 gallery images rendered. Review revealed that Vega uses only the centre screen. Restored its speed and RPM there. Other vehicles have a separate instrument cluster.
- Fitted a dashboard console across the eight existing GLBs and added a heading-up street map. Several vehicles share body families. No new production car meshes sourced. The map is local road geometry without turn guidance. Dashboard knobs are decorative.
- Added ambientCG office materials, recessed window shading, Ultra 4K asphalt, SSR and paint/glass changes. Fixed tower pane axes, stale sky after a time change and mismatched tree visibility bounds. Paired trees in 96 m batches to reduce draw calls.
- Baseline commit 48ce089 added VRR Auto and camera smoothing. 1080p Ultra chase averaged 88.4 FPS with a 62.7 FPS 1% low. Driver G-SYNC activation remains unverified.

## Runbook

Windows PowerShell from project root. Use Play.bat for normal play.
Godot 4.8 Forward+ starts at main.tscn and scripts/main.gd. Physics runs
at 120 Hz. See scripts/car_data.gd, drivetrain.gd, car.gd, vehicle_visual.gd,
world.gd, greenery.gd, atmosphere.gd, post_fx.gd and shaders/.
Run graphics tests individually with no other game running. Check logs for
SCRIPT ERROR, shader errors and missing files even on exit code zero.

```powershell
$engine = '.\tools\Godot_v4.8-stable_win64_console.exe'
foreach ($test in 'city_test','drivetrain_test','input_test','gears','handling','lugging','sim_test','traffic_test','fleet_test','pacing_test') {
    & $engine --path . --headless --fixed-fps 60 -s "tests/$test.gd"
}
& $engine --path . --fullscreen --resolution 1920x1080 -s tests/benchmark.gd -- 0 day chase 720 3
& $engine --path . --fullscreen --resolution 1920x1080 -s tests/gallery.gd
```

Gallery rewrites tracked JPGs. Local .work logs are disposable and absent
on other machines. Check git status before staging. Untracked maps in
assets/world predate the graphics pass. Only include referenced assets
and their import sidecars. Keep license credits current.
