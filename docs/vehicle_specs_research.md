# Verified Indian-Market Vehicle Specifications for Simulation (8 Vehicles)

**Prepared:** 17 December 2026  
**Scope:** Indian-market (BS6 Phase 2) vehicles as specified by the requesting session. Data are drawn from manufacturer brochures, owner's manuals, official technical sheets, and reputable Indian/regional road tests and price reports. No photographs are included.

---

## 0. Confidence, conventions, and calculations

| Tag | Meaning |
|---|---|
| **[V]** | Verified directly from an Indian manufacturer brochure, owner's manual, press release, or official specification page. |
| **[V\*]** | Verified from a manufacturer/technical document for the same engine, transmission, or platform in another market, or from an official technical document of the same family. High confidence for India, but market-specific calibration may differ. |
| **[R]** | Reputable secondary source: controlled road test, regulatory/price report, or specialist publication. |
| **[E]** | **Engineering estimate.** Not factory-published; basis is stated in the notes. Use with the stated uncertainty. |
| **[C]** | Calculated in this report from listed inputs (formula given below). |

**Key calculation conventions**

- **Tyre static (unloaded) radius:** `r_s = (rim_in × 25.4 / 2 + section_width_mm × aspect_ratio / 100) / 1000` metres.
- **Effective rolling radius:** `r_e ≈ 0.97 × r_s` (typical loaded/rolling radius factor for radial passenger tyres; the exact factor varies with load, pressure, speed and tyre construction). Use `r_e` for road-speed/gearing calculations and `r_s` for suspension geometry.
- **Aero drag area:** `CdA = Cd × A`, where frontal area `A` is estimated as `fill_factor × width × height`, with `fill_factor ≈ 0.78–0.80` for hatchbacks/crossovers, `0.80–0.82` for SUVs, and `0.85` for very boxy off-roaders. Where `Cd` itself is not published, it is an estimate from body class. All `A` and `CdA` values are therefore **[C]** or **[E]**, even when `Cd` is sourced.
- **Steering lock (road-wheel angle):** `δ_max ≈ asin(wheelbase / (turning_radius − track/2))`. This is an approximate kinematic angle that reproduces the quoted kerb-to-kerb turning radius; it is not a measured wheel-cut angle. All `δ_max` values are **[C]** from listed turning radius/wheelbase/track.
- **Crawl ratio:** `1st gear ratio × transfer-case low ratio × final-drive (axle) ratio`.
- **Prices:** Ex-showroom, India, approximate 2024–2026 ranges. Indian GST changes (notably September 2025) and frequent revisions make older and newer prices discontinuous; verify with a dealer before use in any commercial context.

---

## 1. Quick-reference comparison

| Model / configuration | Engine | Peak power | Peak torque | Gearbox / drive | Kerb weight (kg) | Tyres (main) | 0–100 km/h (s) | Top speed (km/h) | ARAI FE | Ex-showroom price, 2024–26 (₹ lakh) |
|---|---|---|---|---|---|---|---|---|---|---|
| **Maruti Suzuki Alto K10** (2022+) | 1.0 L K10C, 3-cyl NA petrol | 50.4 kW (68.5 PS) @ 5600 rpm (current; launch 49 kW/66.6 PS @ 5500) | 91.1 Nm @ 3400 rpm (launch 89 Nm @ 3500) | 5MT, FWD | 730–748 (MT) | 145/80 R13 | 12.2–13.3 (tests) | ~145–155 [E] | 24.39 km/l MT | 3.7–6.2 |
| **Maruti Suzuki Swift Z12E** (2024+) | 1.2 L Z12E, 3-cyl NA petrol | 60 kW (81.6 PS) @ 5700 (latest brochure 61 kW/82.9 PS) | 111.7 Nm @ 4300 rpm | 5MT, FWD | 920–950 [R] | 185/65 R15 (ZXi/ZXi+); 165/80 R14 (LXi/VXi) | 12.2–12.5 (tests) | ~160–170 [E] | 24.8 km/l MT | 5.8–9.7 |
| **Maruti Suzuki Swift K12M** (previous gen reference) | 1.2 L K12M, 4-cyl NA petrol | 66 kW (90 PS) @ 6000 rpm | 113 Nm @ 4400 rpm | 5MT, FWD | ~905 | 185/65 R15 | ~11.0–12.0 [E] | ~170 [E] | 22.38 km/l MT | discontinued |
| **Hyundai i20** (current) | 1.2 L Kappa, 4-cyl NA petrol | 61 kW (83 PS) @ 6000 rpm | 114.7 Nm @ 4200 rpm | 5MT, FWD | 925–1015 | 195/55 R16 (Sportz/Asta); 185/65 R15 (Magna) | 13.1 (Hyundai EU 1.2 MPi 5MT) | 173 (Hyundai EU) | 20.35 km/l MT | 7.0–11.2 |
| **Maruti Suzuki Brezza** (2022+) | 1.5 L K15C, 4-cyl NA petrol | 74.0 kW (100.6 PS) LXi/VXi MT; 75.8 kW (103.1 PS) ZXi/ZXi+ MT Smart Hybrid @ 6000 | 136.8–137.1 Nm @ 4300–4400 rpm | 5MT, FWD | 1135–1190 (MT) | 215/60 R16 | 12.68 (Autocar MT test) | ~160–170 [E] | 17.38–19.89 km/l MT (variant) | 7.5–14.1 |
| **Hyundai Creta** (2024 facelift) | 1.5 L U2 CRDi VGT diesel, 4-cyl | 85 kW (116 PS) @ 4000 rpm | 250 Nm @ 1500–2750 rpm | 6MT, FWD | ~1344–1395 (diesel MT) | 215/60 R17 (S(O)/SX); 205/65 R16 (E/EX) | 11.75 (diesel MT tested) | ~170–180 [E] | 21.8 km/l MT | 10.9–20.5 overall; diesel MT 12.5–19.1 |
| **Mahindra Thar** (3-door, 2.2 diesel) | 2.2 L mHawk Gen-II, 4-cyl CRDi turbo | 97 kW (130/132 PS) @ 3750 rpm | 300 Nm @ 1600–2800 rpm | 6MT, part-time 4x4 (2H/4H/4L) | 1750–1845 | 255/65 R18 (LX 4WD); 245/75 R16 (AX) | 13.36 (Autocar diesel MT test) | 155 (limited/estimate) | 15.2 km/l | 10.3–18.0 (2025–26) |
| **Mahindra Scorpio-N** (2.2 diesel MT) | 2.2 L mHawk Gen-II “D22”, 4-cyl CRDi turbo | 128.6 kW (175 PS) @ 3500 rpm (low tune 97 kW/132 PS) | 370 Nm @ 1500–3000 rpm (MT); 400 Nm @ 1750–2750 (AT) | 6MT, RWD or part-time 4x4 (4XPLOR) | 1900–2120 (4x4 ~2050–2120) | 255/60 R18; 245/65 R17 (lower trims) | ~11.0–11.7 | ~165–170 [E] | 15.42 km/l | 13.6–25.5 |
| **Toyota Fortuner** (2.8 diesel 4x4 MT) | 2.8 L 1GD-FTV, 4-cyl CRDi VNT turbo | 150 kW (204 PS) @ 3400 rpm | 420 Nm @ 1400–3400 rpm (MT); 500 Nm @ 1600–2800 (AT) | 6MT with iMT, part-time 4x4 (2H/4H/4L) | ~2180–2190 | 265/60 R18 (4WD); 265/65 R17 (2WD) | ~11.0–11.2 (MT) | 175–180 (limited) | 14.2 km/l MT | 33.4–51.4 (2024); 35.8–51.0 (2026); 4x4 MT ~39.7 |

---

## 2. Maruti Suzuki Alto K10 (2022+)

**Configuration covered:** 1.0 L K10C petrol, 5MT, FWD. Current generation launched August 2022 (third-generation Alto K10, Heartect platform).

### 2.1 Engine and performance

| Item | Value | Confidence / source |
|---|---|---|
| Engine code / family | K10C, Next-Gen K-Series 1.0 L Dual Jet, Dual VVT, 3-cylinder | **[V]** [S1][S2][S3] |
| Displacement | 998 cc | **[V]** [S1][S3] |
| Cylinders / valvetrain | 3-cyl inline; DOHC, 4 valves/cyl, 12 valves | **[V]** for 3-cyl/4-valve [S1][S3]; DOHC **[V\*]** [S7] |
| Fuel / aspiration | Petrol, naturally aspirated, multi-point fuel injection (dual injectors) | **[V]** [S2][S3] |
| Compression ratio | 11.5:1 | **[V]** [S1] |
| Bore × stroke | 73.0 × 79.5 mm | **[V]** [S1] |
| Peak power — launch / 2024 brochure | 49 kW (66.62 PS) @ 5500 rpm | **[V]** [S2][S3] |
| Peak power — BS6 Phase 2 / 2024–26 listings | 50.4 kW (68.5 PS) @ 5600 rpm | **[R]** [S4] (some Maruti dealer PDFs still quote 49 kW/5500) |
| Peak torque — launch / 2024 brochure | 89 Nm @ 3500 rpm | **[V]** [S2][S3] |
| Peak torque — 2024–26 listings | 91.1 Nm @ 3400 rpm | **[R]** [S4] |
| Published torque curve info | No factory torque curve is published. Peak points only. For simulation, use the higher current tune (50.4 kW / 91.1 Nm); the difference from launch tune is ~3%. | — |
| Idle rpm | 840–900 (OBD-II observation on an Alto K10; no factory figure) | **[E]** [R] basis; see §10 |
| Rev limit / fuel cut-off | ~6500 rpm recommended simulation cut-off (no tachometer on base trims; max power at 5500–5600 rpm) | **[E]** |

### 2.2 Transmission and drivetrain

| Gear | Ratio | Confidence / source |
|---|---|---|
| 1st | 3.545 | **[V\*]** Suzuki S-Presso K10C 5MT brochure [S7]; India Alto-specific not published — same K10C/5MT family **[E]** |
| 2nd | 1.864 | **[V\*]** [S7] |
| 3rd | 1.240 | **[V\*]** [S7] |
| 4th | 0.906 | **[V\*]** [S7] |
| 5th | 0.718 | **[V\*]** [S7] |
| Reverse | 3.273 | **[V\*]** [S7] |
| Final drive | 4.471 | **[V\*]** [S7] |
| Transfer case | None | — |
| Drivetrain layout | Front engine, transverse, FWD | **[V]** [S3] |
| Clutch | Dry single-plate, cable-operated (owner's manual: “Cable control clutch”; clutch pedal play 10–15 mm) | **[V]** for cable operation [S1]; dry single plate **[V\*]** / conventional [R] |
| Clutch diameter / capacity | ~180 mm; ~140 Nm capacity recommended for simulation | **[E]** |

> **Honesty note on Alto ratios:** The Indian Alto K10 ratios/final drive are not printed in the owner's manual or the Indian brochure. The ratios above come from Suzuki's K10C 5MT S-Presso specification (same engine, same transmission family, same 4.471 final-drive class). Treat them as high-quality engineering estimates for India; verify against a Maruti service manual if exact rpm-at-speed is critical.

### 2.3 Dimensions, mass and chassis

| Item | Value | Confidence / source |
|---|---|---|
| Kerb weight | 730–748 kg (MT, K10C petrol); 752–754 kg (AGS) | **[V]** 2026 owner's manual [S1] (2023 manual quoted 716–735 kg) |
| Weight distribution (F/R) | ~61/39 | **[E]** front-engine FWD city car class |
| Wheelbase | 2380 mm | **[V]** [S1][S3] |
| Track (F/R) | 1315 / 1320 mm | **[V]** [S1] |
| L × W × H | 3530 × 1490 × 1520 mm | **[V]** [S1][S3] |
| Ground clearance | 167 mm unladen (some Maruti/older sources quote 160 mm) | **[R]** [S6]; 160 mm quoted by other sources |
| Suspension (F/R) | MacPherson strut with coil spring / torsion beam with coil spring | **[V]** [S3] |

### 2.4 Tyres, brakes, steering and aero

| Item | Value | Confidence / source |
|---|---|---|
| Tyre size | 145/80 R13 tubeless (all variants) | **[V]** [S3]; Team-BHP confirms 145/80 R13 [S6] |
| Static radius / effective radius | 0.2811 m / 0.2727 m | **[C]** |
| Brakes (F/R) | Disc / drum | **[V]** [S3] |
| Steering | Electric power steering (manual on STD(O)); rack & pinion | **[V]** [S3]; CarWale FAQ |
| Steering wheel turns, lock-to-lock | “A little more than three-and-a-half turns” (~3.5–3.6) | **[R]** CarWale road test [S5] |
| Turning radius | 4.5 m (turning circle ~9 m) | **[V]** [S3]; CarWale [S5] |
| Steering max angle (road wheel, derived) | 38.3° | **[C]** from R=4.5 m, WB=2.38 m, track=1.315 m |
| Drag coefficient Cd | ~0.33 | **[E]** tall budget hatchback; no factory Cd located |
| Frontal area A / CdA | ~1.77 m² / ~0.58 m² | **[E]/[C]** |

### 2.5 Performance, efficiency and price

| Item | Value | Confidence / source |
|---|---|---|
| 0–100 km/h | 12.15 s (CarWale VXi+ MT test); 13.3 s (ET Auto figure) | **[R]** [S5]; range ~12.2–13.3 s |
| Top speed | ~145–155 km/h (no manufacturer claim; speedometer-video claims higher are not verifiable) | **[E]** |
| Fuel tank | 27 L | **[V]** [S3] |
| ARAI fuel efficiency | 24.39 km/l (5MT); 24.90 km/l (AGS); 33.85 km/kg (CNG) | **[V]** [S2][S3] |
| Ex-showroom price (2024–26) | 2024: ₹3.99–5.96 lakh; 2025 after 6-airbag update: ₹4.23–6.21 lakh; Dec 2026 listings: ₹3.70–5.45 lakh (CNG variants ~₹4.8–5.3 lakh) | **[R]** [S8] |

**Notes:** The 2022 launch car made 49 kW/89 Nm; current listings and AutoCar India's 2026 specification page show 50.4 kW/91.1 Nm. Both are listed above. The kerb-weight spread reflects variant/AGS differences and model-year updates (2023 owner's manual vs 2026 owner's manual). Ground clearance is often quoted as 167 mm in current reviews, while Maruti's older platform material quotes 160 mm.

---

## 3. Maruti Suzuki Swift (Z12E 2024+; K12M previous generation)

**Configurations covered:** 2024+ Swift with 1.2 L Z12E 3-cylinder petrol, 5MT, FWD; previous-generation Swift with 1.2 L K12M 4-cylinder petrol, 5MT, FWD.

### 3.1 Engine and performance

| Item | Z12E (2024+) | K12M (previous gen, reference) | Confidence / source |
|---|---|---|---|
| Engine code / family | Z12E, Z-series, 3-cyl; Dual VVT, electric water pump, lambda airflow sensor | K12M, K-series, 4-cyl; VVT | **[V]** [S10][S12] |
| Displacement | 1197 cc | 1197 cc | **[V]** [S12]; **[R]** [S10] for K12M |
| Cylinders / valvetrain | 3-cyl inline; DOHC, 4 valves/cyl, 12 valves | 4-cyl inline; DOHC, 4 valves/cyl, 16 valves | **[V]** [S12]; K12M **[R]** |
| Fuel / aspiration | Petrol, naturally aspirated, multipoint injection | Petrol, naturally aspirated, multipoint injection | **[V]** [S12] |
| Compression ratio | 13.9:1 (India, Autocar review; Suzuki Europe also 13.9); Suzuki South Africa brochure lists 12.7:1 for its local spec | 11.0:1 | **[V]** India via [S10]; **[V\*]** [S12] regional difference |
| Bore × stroke | 74.0 × 92.8 mm (long-stroke) | 73.0 × 71.5 mm | **[V]** [S12]; K12M **[R]** |
| Peak power | 60 kW (81.58 PS) @ 5700 rpm at launch; latest Maruti vertical brochure lists 61 kW (82.93 PS) @ 5700 rpm | 66 kW (90 PS) @ 6000 rpm | **[V]** [S9]; launch **[V]** [S15]; K12M **[R]** |
| Peak torque | 111.7 Nm @ 4300 rpm (some sources round to 112 Nm @ 4500; Maruti dealer sheet says 4300 rpm) | 113 Nm @ 4400 rpm | **[V]** [S9][S13]; K12M **[R]** |
| Published torque curve info | No full curve. Maruti claims low-end torque +3.5% vs K12M and overall acceleration +10%. | None published | — |
| Idle rpm | ~750 (not factory-published) | ~750 | **[E]** |
| Rev limit / cut-off | 6000 rpm — Autocar India: “revs max out at 6,000 rpm rather abruptly” | ~6800 rpm (est.; K12M is more rev-happy) | **[R]** [S10]; K12M **[E]** |

### 3.2 Transmission and drivetrain

| Gear | Z12E 5MT ratio | K12M 5MT ratio (reference) | Confidence / source |
|---|---|---|---|
| 1st | 3.545 | 3.545 | Z12E **[V\*]** Suzuki UK 2024 brochure [S11]; final drive 4.294 **[R]** [S10] |
| 2nd | 1.905 | 1.904 | Z12E **[V\*]** [S11] |
| 3rd | 1.240 | 1.280 | Z12E **[V\*]** [S11] |
| 4th | 0.906 | 0.966 | Z12E **[V\*]** [S11]; Autocar confirms 4th/5th taller than K12M [S10] |
| 5th | 0.697 | 0.783 | Z12E **[V\*]** [S11] |
| Reverse | 3.273 | 3.272 | Z12E **[V\*]** [S11] |
| Final drive | 4.294 | 4.389 | Z12E **[R]** Autocar India explicitly states 4.294:1 [S10]; **[V\*]** UK brochure [S11]; K12M **[R]** |
| Transfer case | None | None | — |
| Drivetrain layout | FWD, transverse | FWD, transverse | **[V]** [S13] |
| Clutch | Hydraulic clutch (Autocar); dry single-plate diaphragm spring | Dry single-plate | **[R]** [S10] for hydraulic operation; type conventional **[V\*]** |
| Clutch diameter / capacity | ~200 mm; ~170 Nm recommended | ~200 mm; ~170 Nm | **[E]** |

> The Z12E ratios above are the global Suzuki 5MT ratios (UK 2024 brochure) and the final drive 4.294 is independently confirmed for India by Autocar India. India's Z12E is non-mild-hybrid (unlike Europe), but the manual gearbox ratios and final drive match the published UK 5MT set. This is therefore **[V\*]** for ratios and **[R]** for the India final drive.

### 3.3 Dimensions, mass and chassis

| Item | Value | Confidence / source |
|---|---|---|
| Kerb weight | Z12E petrol: ~920 kg max MT, ~925 kg AMT (Maruti dealer spec); Autocar says 20–25 kg heavier than old car (old ~905 kg) → ~925–930 kg. Some portals list up to 1004 kg for top/CNG variants. | **[R]** [S13][S10]; use 935 kg for simulation |
| Weight distribution (F/R) | ~61/39 | **[E]** |
| Wheelbase | 2450 mm | **[V]** [S13] |
| Track (F/R) | 1530 / 1520 mm (Suzuki global/previous Swift; India tracks unchanged per Autocar) | **[V\*]** Suzuki global data; **[R]** [S10] |
| L × W × H | 3860 × 1735 × 1520 mm | **[V]** [S13] |
| Ground clearance | 163 mm unladen | **[V]** [S13] |
| Suspension (F/R) | MacPherson strut / torsion beam (Heartect; larger front stabiliser bar and increased rear suspension stroke for 2024) | **[V]** [S13]; **[R]** [S10] |

### 3.4 Tyres, brakes, steering and aero

| Item | Value | Confidence / source |
|---|---|---|
| Tyre sizes | 165/80 R14 (LXi, VXi); 185/65 R15 (ZXi, ZXi+); spare 165/80 R14 steel on petrol variants | **[V]** [S13] |
| Static / effective radius | 165/80 R14: 0.3098 / 0.3005 m; 185/65 R15: 0.3108 / 0.3014 m | **[C]** |
| Brakes (F/R) | Ventilated disc / drum | **[V]** [S13] |
| Steering | Electric power steering, rack & pinion; tilt adjustable | **[V]** [S13] |
| Steering wheel turns, lock-to-lock | ~3.0 (not published; typical EPS supermini) | **[E]** |
| Turning radius | 4.8 m | **[V]** [S13] |
| Steering max angle (road wheel, derived) | 37.4° | **[C]** from R=4.8 m, WB=2.45 m, track=1.53 m |
| Drag coefficient Cd | 0.320 (published value cited in an aero-model comparison; not found in Maruti's own brochure) | **[R]/[E]** |
| Frontal area A / CdA | ~2.08 m² / ~0.67 m² | **[E]/[C]** |

### 3.5 Performance, efficiency and price

| Item | Value | Confidence / source |
|---|---|---|
| 0–100 km/h | 12.16 s (CarWale test of 2024 Swift MT); other independent tests range 12.2–15.5 s; ZigWheels video test 14.24 s for manual | **[R]** [S14]; range ~12.2–15.5 s |
| Top speed | ~160–170 km/h (not officially published for India; European Z12E 5MT mild hybrid is in this range) | **[E]** |
| Fuel tank | 37 L | **[V]** [S13] |
| ARAI fuel efficiency | 24.8 km/l (5MT); 25.75 km/l (AGS); K12M previous gen: 22.38 km/l MT (as listed) | **[V]** [S13]; K12M **[R]** |
| Ex-showroom price (2024–26) | 2024 launch: ₹6.49–9.65 lakh; Dec 2026: ₹5.84–8.96 lakh (after GST/price changes) | **[R]** [S15] |

---

## 4. Hyundai i20 (1.2 L Kappa petrol, 5MT, FWD)

**Configuration covered:** Current-generation India i20 (2023 facelift onward), 1.2 L Kappa MPi petrol, 5-speed manual, FWD.

### 4.1 Engine and performance

| Item | Value | Confidence / source |
|---|---|---|
| Engine code / family | 1.2 L Kappa, 4-cylinder, DOHC, dual CVVT, MPi | **[V]** [S16] |
| Displacement | 1197 cc | **[V]** [S16] |
| Cylinders / valvetrain | 4-cyl inline; DOHC, 4 valves/cyl, 16 valves | **[V]** [S16] |
| Fuel / aspiration | Petrol, naturally aspirated, multipoint injection | **[V]** [S16] |
| Compression ratio | 11.0:1 | **[V\*]** Hyundai Europe i20 technical data (1.2 MPi) [S17] |
| Bore × stroke | 71.0 × 75.6 mm | **[V\*]** [S17] |
| Peak power | 61 kW (83 PS) @ 6000 rpm (MT); IVT version 64.7 kW (88 PS) @ 6000 rpm | **[V]** [S16] |
| Peak torque | 114.7 Nm (11.7 kgm) @ 4200 rpm | **[V]** [S16] |
| Published torque curve info | No full curve published; peak point only. | — |
| Idle rpm | ~750 (not factory-published) | **[E]** |
| Rev limit / cut-off | ~6500 rpm (max power at 6000 rpm) | **[E]** |

### 4.2 Transmission and drivetrain

| Gear | Ratio | Confidence / source |
|---|---|---|
| 1st | 3.727 | **[V\*]** Hyundai Europe i20 1.2 MPi 5MT technical data (M5EF2 transmission, Aug 2023) [S17] |
| 2nd | 2.056 | **[V\*]** [S17] |
| 3rd | 1.269 | **[V\*]** [S17] |
| 4th | 0.853 | **[V\*]** [S17] |
| 5th | 0.697 | **[V\*]** [S17] |
| Reverse | 3.636 | **[V\*]** [S17] |
| Final drive | 4.600 / 4.800 (ACS) | **[V\*]** [S17]. The sheet lists 4.600/4.800 (ACS) for the 1.2 MPi 5MT; use 4.600 as the dominant ratio and note the 4.800 alternative if your model needs the ACS-specific set. |
| Transfer case | None | — |
| Drivetrain layout | FWD, transverse | **[V]** [S16] |
| Clutch | Dry single-plate with diaphragm spring | **[V\*]** / conventional; India CarWale lists “Dry (Single Plate)” for i20 |
| Clutch diameter / capacity | ~200–210 mm; ~175 Nm recommended | **[E]** |

> The European i20 1.2 MPi 5MT uses the same 1197 cc Kappa engine family and M5EF2 5-speed manual; Indian 1.2 Kappa 5MT is expected to share these ratios. Indian i20 is rated 83 PS vs Europe's 84 PS, so engine calibration differs slightly, but the transmission ratios are a high-confidence match. Label: **[V\*]**.

### 4.3 Dimensions, mass and chassis

| Item | Value | Confidence / source |
|---|---|---|
| Kerb weight | 925–1015 kg across 1.2 Kappa variants (agency brochure); typical mid MT ~990 kg; EU 1.2 MPi 5MT 1013–1123 kg (higher equipment) | **[V]** India dealer brochure via [S16] / dealer PDF; EU **[V\*]** [S17] |
| Weight distribution (F/R) | ~60/40 | **[E]** |
| Wheelbase | 2580 mm | **[V]** [S16] |
| Track (F/R) | 1539 / 1543 mm (UK 16-inch specification) | **[V\*]** Hyundai UK i20 technical specification [S19] |
| L × W × H | 3995 × 1775 × 1505 mm | **[V]** [S16] |
| Ground clearance | 170 mm | **[R]** Indian dealer/brochure data |
| Suspension (F/R) | McPherson strut / coupled torsion beam axle; gas shock absorbers | **[V]** [S16] |

### 4.4 Tyres, brakes, steering and aero

| Item | Value | Confidence / source |
|---|---|---|
| Tyre sizes | 185/65 R15 steel (Magna); 195/55 R16 styled wheel (Sportz); 195/55 R16 (Asta/Asta(O)); spare 185/70 R14 (Magna) or 185/65 R15 | **[V]** [S16] |
| Static / effective radius | 195/55 R16: 0.3105 / 0.3011 m; 185/65 R15: 0.3108 / 0.3014 m | **[C]** |
| Brakes (F/R) | Disc / drum (India brochure) | **[V]** [S16] |
| Steering | Electric power steering (MDPS), rack & pinion; tilt + telescopic on higher trims | **[V]** [S16] |
| Steering wheel turns, lock-to-lock | 2.7 turns | **[V\*]** Hyundai UK i20 MY2025 technical specification [S19] |
| Turning radius | 5.1 m (India) / 5.2 m (UK) | **[R]** India dealer data; **[V\*]** [S19] |
| Steering max angle (road wheel, derived) | 36.6° (India R=5.1 m) | **[C]** |
| Drag coefficient Cd | 0.30 (Hyundai design press: new-generation i20 lowered Cd to 0.30) | **[V]** [S18] |
| Frontal area A / CdA | ~2.08 m² / ~0.625 m² | **[E]/[C]** |

### 4.5 Performance, efficiency and price

| Item | Value | Confidence / source |
|---|---|---|
| 0–100 km/h | 13.1 s (Hyundai Europe 1.2 MPi 84 PS 5MT) | **[V\*]** [S17] / Hyundai EU press page |
| Top speed | 173 km/h (Hyundai Europe 1.2 MPi 84 PS 5MT) | **[V\*]** [S17] |
| Fuel tank | 37 L | **[V]** [S16] |
| ARAI fuel efficiency | 20.35 km/l (5MT); 19.65 km/l (IVT) | **[R]** [S20] |
| Ex-showroom price (2024–26) | ₹7.04–11.21 lakh (2024–26 listings; some 2026 portals show lower base prices ~₹6.0–10.7 lakh after revisions/offers) | **[R]** [S20] |

---

## 5. Maruti Suzuki Brezza (2022+ K15C 1.5 L petrol, 5MT, FWD)

**Configuration covered:** 2022+ Brezza (second generation, YTB/Heartect), 1.5 L K15C Dual Jet Dual VVT petrol, 5-speed manual, FWD. Top 5MT trims (ZXi/ZXi+) carry Progressive Smart Hybrid; LXi/VXi MT do not.

### 5.1 Engine and performance

| Item | Value | Confidence / source |
|---|---|---|
| Engine code / family | K15C, 1.5 L Advanced K-Series Dual Jet, Dual VVT, 4-cyl; cooled EGR | **[V]** [S21][S22] |
| Displacement | 1462 cc | **[V]** [S21] |
| Cylinders / valvetrain | 4-cyl inline; DOHC, 4 valves/cyl, 16 valves | **[V]** [S21] |
| Fuel / aspiration | Petrol, naturally aspirated, dual-injector multipoint; Smart Hybrid (ISG + lithium-ion) on ZXi/ZXi+ MT and AT | **[V]** [S22] |
| Compression ratio | 12.0:1 (±0.3) | **[R]/[E]**; K15C family ratio commonly quoted as 12.0:1 |
| Bore × stroke | 74.0 × 85.0 mm | **[R]** [S22] |
| Peak power | LXi/VXi MT (no Smart Hybrid): 74.0 kW (100.6 PS) @ 6000 rpm. ZXi/ZXi+ MT (Smart Hybrid): 75.8 kW (103.1 PS) @ 6000 rpm. | **[V]** [S22] |
| Peak torque | 137.1 Nm @ 4300 rpm (2025–26 brochure; earlier 2022 brochure: 136.8 Nm @ 4400 rpm; non-hybrid listings often 136.8 Nm @ 4400) | **[V]** [S22]; earlier **[V]** [S21] |
| Published torque curve info | No full curve. Smart Hybrid adds torque assist and brake energy regeneration on ZXi/ZXi+ MT; peak torque remains 136.8–137.1 Nm. | — |
| Idle rpm | ~750 (not factory-published) | **[E]** |
| Rev limit / cut-off | ~6300 rpm recommended (max power at 6000 rpm) | **[E]** |

### 5.2 Transmission and drivetrain

| Gear | Ratio | Confidence / source |
|---|---|---|
| 1st | 3.545 | **[E]** engineering estimate from Suzuki K15 5MT family (see note) |
| 2nd | 1.904 | **[E]** |
| 3rd | 1.280 | **[E]** |
| 4th | 0.914 | **[E]** |
| 5th | 0.757 | **[E]** |
| Reverse | 3.272 | **[E]** |
| Final drive | 4.389 | **[E]** |
| Transfer case | None | — |
| Drivetrain layout | FWD, transverse | **[V]** [S21] |
| Clutch | Dry single-plate with diaphragm spring (conventional); exact actuation not stated in Indian brochure | **[E]** type; conventional |
| Clutch diameter / capacity | ~215 mm; ~210 Nm recommended | **[E]** |

> **Honesty note on Brezza ratios:** Maruti does not publish a gear-ratio table in the Indian Brezza brochure/owner's manual. The ratios above are the widely used Suzuki K15 1.5 L 5MT set (3.545 / 1.904 / 1.280 / 0.914 / 0.757, reverse 3.272) with final drive 4.389, matching the K15 5MT family and a listed Brezza CNG ZXi ratio table. Treat them as engineering estimates for India; the final drive in particular is not factory-confirmed for the K15C Brezza.

### 5.3 Dimensions, mass and chassis

| Item | Value | Confidence / source |
|---|---|---|
| Kerb weight | 1135–1190 kg (5MT); 1180–1220 kg (6AT) | **[V]** Brezza owner's manual (April 2024) [S21] |
| Weight distribution (F/R) | ~60/40 | **[E]** |
| Wheelbase | 2500 mm | **[V]** [S21] |
| Track (F/R) | 1530 / 1505 mm | **[V]** [S21] |
| L × W × H | 3995 × 1790 × 1685 mm | **[V]** [S21] |
| Ground clearance | 198 mm (unladen) | **[V]** [S22] / Indian dealer spec |
| Suspension (F/R) | MacPherson strut & coil / torsion beam & coil spring | **[V]** [S22] |

### 5.4 Tyres, brakes, steering and aero

| Item | Value | Confidence / source |
|---|---|---|
| Tyre size | 215/60 R16 (all trims; # note in brochure likely relates to tyres supplied) | **[V]** [S22] |
| Static / effective radius | 0.3322 m / 0.3222 m | **[C]** |
| Brakes (F/R) | Ventilated disc / drum | **[V]** [S22] |
| Steering | Electric power steering, rack & pinion; tilt (telescopic on some trims) | **[V]** [S22] |
| Steering wheel turns, lock-to-lock | ~2.8 (not published) | **[E]** |
| Turning radius | 5.2 m | **[V]** [S22] / dealer spec |
| Steering max angle (road wheel, derived) | 34.3° | **[C]** from R=5.2 m, WB=2.50 m, track=1.53 m |
| Drag coefficient Cd | ~0.36 | **[E]**; Maruti SAE technical paper (2024-01-2535) discusses aero development of new Brezza/Fronx but no free public Cd value was retrievable |
| Frontal area A / CdA | ~2.41 m² / ~0.87 m² | **[E]/[C]** |

### 5.5 Performance, efficiency and price

| Item | Value | Confidence / source |
|---|---|---|
| 0–100 km/h | 12.68 s (Autocar India test, 2022 Brezza 5MT) | **[R]** [S23] |
| Top speed | ~160–170 km/h (not officially published; class-typical) | **[E]** |
| Fuel tank | 48 L | **[V]** [S21][S22] |
| ARAI fuel efficiency | 17.38 km/l (MT, non-hybrid/earlier brochure); 17.80 km/l (LXi/VXi MT per later brochure); 19.89 km/l (ZXi/ZXi+ MT with Smart Hybrid); 19.80 km/l (AT); CNG 25.51 km/kg | **[V]** [S22] |
| Ex-showroom price (2024–26) | 2024: ₹8.34–14.14 lakh (V3Cars March 2024); Dec 2026 listings: ₹7.55–13.76 lakh (range now includes newer turbo variants; K15C 5MT typically ₹8.3–13.5 lakh in 2024–25) | **[R]** [S24] |

**Notes:** For simulation use the ZXi+ 5MT Smart Hybrid tune (75.8 kW / 137.1 Nm) if modelling a top 5MT; use 74.0 kW / 136.8 Nm for LXi/VXi MT. The mild-hybrid ISG adds small torque assist during acceleration and recuperation under braking; this is not captured in a simple engine-only torque curve, so either add a small low-rpm torque bonus on ZXi/ZXi+ MT or model the non-hybrid tune conservatively.

---

## 6. Hyundai Creta (1.5 L U2 CRDi diesel, 6MT, FWD — 2024 facelift/current)

**Configuration covered:** 2024 facelift/current Creta (SU2i), 1.5 L U2 CRDi diesel, 6-speed manual, FWD.

### 6.1 Engine and performance

| Item | Value | Confidence / source |
|---|---|---|
| Engine code / family | 1.5 L U2 CRDi diesel, 4-cylinder; common rail direct injection, variable-geometry turbocharger (VGT), intercooled; DOHC 16-valve | **[V]** engine family/output [S25]; VGT/16V **[V\*]** Hyundai U2 1.5 VGT product guide [S29] |
| Displacement | 1493 cc | **[V]** [S25] |
| Cylinders / valvetrain | 4-cyl inline; DOHC, 4 valves/cyl, 16 valves | **[V]** [S25] |
| Fuel / aspiration | Diesel, CRDi, turbocharged VGT, intercooled | **[V]** [S25]; **[V\*]** [S29] |
| Compression ratio | 16.0:1 | **[V\*]** Hyundai Creta South Africa 2020 spec sheet (1.5 diesel) and Hyundai Creta Grand U2 1.5 VGT product guide (same U2 family) [S29] |
| Bore × stroke | 75.0 × 84.5 mm | **[V\*]** [S29] |
| Peak power | 85 kW (116 PS) @ 4000 rpm | **[V]** [S25] |
| Peak torque | 250 Nm (25.5 kgm) @ 1500–2750 rpm | **[V]** [S25] |
| Published torque curve info | Plateau of 250 Nm from 1500 to 2750 rpm is published. No full curve is public. | — |
| Idle rpm | ~780 rpm (not factory-published) | **[E]** |
| Rev limit / cut-off | ~4800 rpm recommended cut-off (max power at 4000 rpm) | **[E]** |

### 6.2 Transmission and drivetrain

| Gear | Ratio | Confidence / source |
|---|---|---|
| 1st | 3.833 | **[V]** Hyundai India Creta 2020 specification sheet (6-speed manual column) [S26]; **[V\*]** Hyundai APAC/Indonesia Creta 6MT brochure [S27] |
| 2nd | 2.143 | **[V]** [S26]; **[V\*]** [S27] |
| 3rd | 1.370 | **[V]** [S26]; **[V\*]** [S27] |
| 4th | 1.036 | **[V]** [S26]; **[V\*]** [S27] |
| 5th | 0.839 | **[V]** [S26]; **[V\*]** [S27] |
| 6th | 0.727 | **[V]** [S26]; **[V\*]** [S27] |
| Reverse | 3.700 | **[V\*]** Hyundai APAC/Indonesia Creta 6MT brochure [S27] |
| Final drive | 4.563 | **[V\*]** [S27] |
| Transfer case | None | — |
| Drivetrain layout | Front engine, transverse, FWD | **[V]** [S25] |
| Clutch | Conventional dry single-plate with diaphragm spring | **[V\*]** Hyundai Creta Grand U2 1.5 VGT 6MT specification table [S29]; India portal lists “Dry (Single Plate)” |
| Clutch diameter / capacity | ~240 mm; ~380 Nm recommended | **[E]** |

> **Honesty note on Creta final drive:** Ratios 1–6 are printed in Hyundai India's 2020 Creta specification sheet and are carried over to the 2024 facelift (same 6MT). Reverse 3.700 and final drive 4.563 come from Hyundai's Creta APAC/Indonesia 6MT brochure; the same gear ratios appear in both documents. Treat reverse/final drive as **[V\*]** (very high confidence, but not printed in the current India brochure). If exact India diesel calibration matters, verify final drive in a Hyundai service manual.

### 6.3 Dimensions, mass and chassis

| Item | Value | Confidence / source |
|---|---|---|
| Kerb weight | 1344 kg (diesel MT, 2020–24 listings), Autocar quotes 1350 kg; 2024 facelift gained some reinforcement mass, so ~1350–1395 kg is a fair range. Use 1355 kg for simulation. | **[R]** [S26][S30]; **[E]** for facelift offset |
| Weight distribution (F/R) | ~60/40 | **[E]** |
| Wheelbase | 2610 mm | **[V]** [S25] |
| Track (F/R) | 1560 / 1560 mm (estimated; Hyundai Indonesia MY24 petrol lists 1572 / 1576 mm, Autocar says India tracks are unchanged from pre-facelift) | **[E]**; regional **[V\*]** [S28] |
| L × W × H | 4330 × 1790 × 1635 mm (height with roof rails) | **[V]** [S25] |
| Ground clearance | 190 mm | **[V]** [S25] / official spec page |
| Suspension (F/R) | McPherson strut with coil spring / coupled torsion beam axle | **[V]** [S25] |
| Boot space | 433 L | **[V]** [S25] / official spec page |

### 6.4 Tyres, brakes, steering and aero

| Item | Value | Confidence / source |
|---|---|---|
| Tyre sizes | 205/65 R16 (E, EX, EX(O)); 215/60 R17 (S(O), SX, SX Premium); 215/55 R18 (S(O) Knight, King, King Knight, Lounge); spare 205/65 R16 steel | **[V]** [S25] |
| Static / effective radius | 205/65 R16: 0.3364 / 0.3264 m; 215/60 R17: 0.3449 / 0.3346 m; 215/55 R18: 0.3469 / 0.3364 m | **[C]** |
| Brakes (F/R) | Disc / disc | **[V]** [S25] |
| Steering | Electric power steering (EPS), rack & pinion; tilt + telescopic | **[V]** [S25] |
| Steering wheel turns, lock-to-lock | 2.74 turns (Hyundai Creta RHD specification/brochure; regional 2024 sheet lists 2.98 for Indonesian spec) | **[V\*]** [S27] and Hyundai Creta RHD spec page (hyundai.sc) |
| Turning radius | 5.3 m | **[V]** [S25] / Autocar |
| Steering max angle (road wheel, derived) | 35.3° | **[C]** from R=5.3 m, WB=2.61 m, track=1.56 m |
| Drag coefficient Cd | 0.348 (Hyundai Indonesia Creta MY24 website spec sheet) | **[V\*]** [S28] |
| Frontal area A / CdA | ~2.28 m² / ~0.79 m² | **[E]/[C]** |

### 6.5 Performance, efficiency and price

| Item | Value | Confidence / source |
|---|---|---|
| 0–100 km/h | 11.75 s (pre-facelift 1.5 diesel MT test; powertrain carried over); 2024 diesel AT around 12.0 s (evo India) | **[R]** [S31] |
| Top speed | ~170–180 km/h (Hyundai Indonesia 1.5 petrol MT: 170 km/h; Indian diesel listings range 165–180; use ~175 km/h for simulation) | **[E]** |
| Fuel tank | 50 L | **[V]** [S25] |
| ARAI fuel efficiency | 21.8 km/l (diesel MT); 19.1 km/l (diesel 6AT) | **[V/R]** [S31]; Autocar/India Today first-drive data |
| Ex-showroom price (2024–26) | Jan 2024 launch: ₹11.00–20.00 lakh overall; 1.5 diesel MT: ₹12.45–18.74 lakh; 2026 official price page: ₹10.91 lakh onward; diesel MT: ₹12.69–19.10 lakh (top overall diesel AT ~₹20.48 lakh) | **[R/V]** [S30][S32] |

---

## 7. Mahindra Thar (3-door, 2.2 L mHawk diesel, 6MT, 4x4)

**Configuration covered:** 3-door Thar (2020+; facelift 2025), 2.2 L mHawk 130 CRDe Gen-II diesel, 6-speed manual, part-time 4x4 with 2H / 4H / 4L.

### 7.1 Engine and performance

| Item | Value | Confidence / source |
|---|---|---|
| Engine code / family | 2.2 L mHawk Diesel Gen-II (mHawk 130 CRDe); 4-cylinder, compression ignition, 4-stroke, DI turbocharged intercooler | **[V]** owner's manual [S33]; brochure [S34] |
| Displacement | 2184 cc | **[V]** [S33] |
| Cylinders / valvetrain | 4-cyl inline; DOHC, 4 valves/cyl, 16 valves (owner's manual confirms 4-cyl; DOHC 16V is the published mHawk specification but is not stated in the extracted manual/brochure text) | **[V]** cyl [S33]; DOHC 16V **[R]/[E]** |
| Fuel / aspiration | Diesel, common rail direct injection, turbocharged & intercooled. VGT is widely reported for the Gen-II mHawk; not explicitly stated in the owner's manual. | **[V]** turbo/intercooler [S33]; VGT **[E]** |
| Compression ratio | 16.5:1 (widely reported for Thar/global Gen-II mHawk; Scorpio-N's same-family D22 is 16.0:1 in its owner's manual; Thar India manual omits CR) | **[E]** medium confidence |
| Bore × stroke | 84.0 × 98.5 mm | **[V]** [S33] |
| Peak power | 97 kW @ 3750 rpm (marketed 130 PS / 130 bhp; 97 kW = 131.9 PS) | **[V]** [S33][S34] |
| Peak torque | 300 Nm @ 1600–2800 rpm (MT and AT) | **[V]** [S33][S34] |
| Published torque curve info | 300 Nm plateau from 1600 to 2800 rpm. No full curve public. | — |
| Idle rpm | ~800 rpm (not factory-published) | **[E]** |
| Rev limit / cut-off | ~4700 rpm (Autocar India: “the pretty high 4,700 rpm rev limit”) | **[R]** [S35] |

### 7.2 Transmission and drivetrain

| Gear | Ratio | Confidence / source |
|---|---|---|
| 1st | 3.96 | **[R]/[C]** Team-BHP technical comparo states 3.96:1 first gear; matches published ~42:1 crawl ratio [S36] |
| 2nd | 2.34 | **[E]** |
| 3rd | 1.52 | **[E]** |
| 4th | 1.00 | **[E]** |
| 5th | 0.82 | **[E]** |
| 6th | 0.716 | **[C]** derived from Team-BHP top-gear overall ratio 3.08 ÷ axle 4.3; also consistent with Autocar's 100 km/h @ ~2100 rpm in 6th [S36][S38] |
| Reverse | 3.80 | **[E]** |
| Final drive (axle) | 4.3:1 front and rear (4WD) | **[V]** owner's manual [S33]; brochure [S34] |
| Transfer case — high (2H/4H) | 1.000:1 | **[V\*]** BorgWarner 45-55 class transfer case; Mahindra museum lists Thar 2020 under BW 45-55 [S44] |
| Transfer case — low (4L) | 2.48:1 | **[V\*]** BorgWarner 45-55 low ratio; current reviews and Thar crawl-ratio figures confirm 2.48 [S44][S36] |
| Crawl ratio (1st × low × axle) | 3.96 × 2.48 × 4.3 = **42.23:1** | **[C]** matches Mahindra/road-test ~42:1 claim [S36] |
| Drivetrain layout | Front engine, longitudinal, part-time 4WD; 2H = RWD; 4H/4L = front + rear axles locked 50:50; manual shift lever (2H–4H–N–4L); automatic front axle disconnect | **[V]** owner's manual [S33]; **[V\*]** transfer case type [S44] |
| Clutch | Single plate, dry, diaphragm type (MT) | **[V]** owner's manual [S33] |
| Clutch diameter / capacity | ~240 mm; ~460 Nm recommended | **[E]** |

> **Honesty note on Thar ratios:** Mahindra does not publish the full Thar 6MT ratio table in the owner's manual or brochure. 1st (3.96), 6th (~0.716, from top-gear overall 3.08 with 4.3 axle) and the 42.23 crawl ratio are corroborated by independent technical analysis; 2nd–5th and reverse are engineering estimates with plausible even progression. If exact shift-point/acceleration matching is required, obtain the Mahindra workshop manual ratio table.

### 7.3 Dimensions, mass and chassis

| Item | Value | Confidence / source |
|---|---|---|
| Kerb weight | 1,750–1,845 kg depending on roof/engine/trim. Autocar India weighed the diesel-manual at 1,774 kg (petrol AT 1,735 kg, diesel AT 1,783 kg). Use 1,775 kg for 2.2 diesel MT hard-top 4x4. | **[R]** [S38]; range **[R]** |
| Weight distribution (F/R) | ~53/47 | **[E]** |
| Wheelbase | 2450 mm | **[V]** [S33][S34] |
| Track (F/R) | 1520 / 1520 mm | **[V]** [S33][S34] |
| L × W × H | 3985 mm × 1850 mm (1820 body / 1855 with flares) × 1855 mm hard-top (brochure); owner's manual lists height 1837–1920 mm depending on roof | **[V]** [S33][S34] |
| Ground clearance | 226 mm (unladen) | **[V]** [S34] |
| Approach / departure / ramp-over | 41.2° / 36° / 26.2° (2025 brochure); 41.8° / 36.8° / 27° quoted at 2020 launch | **[V]** [S34] |
| Wading depth | 650 mm | **[V]** [S34] |
| Suspension (F/R) | Independent double wishbone with coil-over damper & stabiliser bar / multilink solid rear axle with coil-over damper & stabiliser bar | **[V]** [S34] |
| Chassis | Body-on-frame ladder chassis | **[V]** [S34] |

### 7.4 Tyres, brakes, steering and aero

| Item | Value | Confidence / source |
|---|---|---|
| Tyre sizes | 255/65 R18 tubeless all-terrain (LX 4WD); 245/75 R16 tubeless all-terrain (AX / AX Opt) | **[V]** [S34] |
| Static / effective radius | 255/65 R18: 0.3944 / 0.3825 m; 245/75 R16: 0.3870 / 0.3753 m | **[C]** |
| Brakes (F/R) | 303 mm disc / 282 mm drum | **[V]** [S34] |
| Steering | Rack & pinion, hydraulic power steering; tilt adjustable | **[V]** [S33][S34] |
| Steering wheel turns, lock-to-lock | ~3.6 (not published; typical hydraulic off-roader, old Thar quoted 3.6 turns) | **[E]** |
| Turning radius | 5.9 m (Autocar India) | **[R]** [S35] / Autocar model page |
| Steering max angle (road wheel, derived) | 28.5° | **[C]** from R=5.9 m, WB=2.45 m, track=1.52 m |
| Drag coefficient Cd | ~0.50 | **[E]** boxy body-on-frame 4x4 with exposed spare, roof, A/T tyres |
| Frontal area A / CdA | ~2.90 m² / ~1.45 m² | **[E]/[C]** |

### 7.5 Performance, efficiency and price

| Item | Value | Confidence / source |
|---|---|---|
| 0–100 km/h | 13.36 s (Autocar India test, Thar 4x4 diesel MT, Nov 2025) | **[R]** [S37] |
| Top speed | 155 km/h (commonly quoted); Car India recorded just under 160 km/h; treat as ~155–160 km/h | **[R]/[E]** |
| Fuel tank | 57 L diesel (+ 20 L DEF) | **[V]** [S33][S34] |
| ARAI fuel efficiency | 15.2 km/l (2.2 diesel MT/AT) | **[R]** [S38] / regulatory leak reported by V3Cars/Cartoq |
| Ex-showroom price (2024–26) | May 2024: ₹11.35–17.60 lakh; Oct 2025 facelift: ₹9.99–16.99 lakh; Jul 2026 after hikes: ₹10.32–17.99 lakh | **[R]** [S39][S40] |

---

## 8. Mahindra Scorpio-N (2.2 L mHawk diesel, 6MT, RWD / 4x4)

**Configuration covered:** Scorpio-N (2022+; 2026 facelift mechanically unchanged), 2.2 L mHawk high-output diesel (175 PS), 6-speed manual, RWD or part-time 4WD with 4XPLOR (4H / 4L). Low-output 132 PS diesel MT (Z2/Z4 2WD) is noted where relevant.

### 8.1 Engine and performance

| Item | Value | Confidence / source |
|---|---|---|
| Engine code / family | D22 / 2.2 L mHawk Gen-II, 4-cylinder, 4-stroke, DI turbocharged intercooler, common rail | **[V]** owner's manual [S41]; brochure [S42] |
| Displacement | 2183 cc in owner's manual (marketed 2184 cc; 2.2 L) | **[V]** [S41]; marketing 2184 cc **[V]** [S42] |
| Cylinders / valvetrain | 4-cyl inline; DOHC, 4 valves/cyl, 16 valves (owner's manual confirms 4-cyl; DOHC 16V from published spec listings) | **[V]** cyl [S41]; DOHC 16V **[R]** |
| Fuel / aspiration | Diesel, CRDi, turbocharged & intercooled. VGT is standard on this mHawk family (not spelled out in owner's manual). | **[V]** turbo/intercooler [S41]; VGT **[E]/[V\*]** |
| Compression ratio | 16.0:1 | **[V]** [S41] |
| Bore × stroke | 84.0 × 98.5 mm (same mHawk Gen-II/D22 family as Thar; gives 2184 cc; not printed in Scorpio-N manual excerpt) | **[V\*]/[E]** from Thar owner's manual [S33] |
| Peak power — high output | 128.6 kW (≈175 PS) @ 3500 rpm (±50 rpm) | **[V]** [S41][S42] |
| Peak torque — high output MT | 370 Nm @ 1500–3000 rpm | **[V]** [S41][S42] |
| Peak torque — high output AT | 400 Nm @ 1750–2750 rpm | **[V]** [S41][S42] |
| Low-output tune (Z2/Z4 2WD MT) | 97 kW (132 PS) @ 3750 rpm; 300 Nm @ 1500–3000 rpm (brochure says 1600–2800 rpm for one listing) | **[V]** [S41][S42] |
| Published torque curve info | 370 Nm plateau from 1500 to 3000 rpm (MT). No full curve public. | — |
| Idle rpm | ~800 rpm (not factory-published) | **[E]** |
| Rev limit / cut-off | ~4700 rpm (Team-BHP: diesel AT in manual mode revs to ~4700 rpm; use for MT too) | **[R]** [S48] |

### 8.2 Transmission and drivetrain

| Gear | Ratio | Confidence / source |
|---|---|---|
| 1st | 3.96 | **[E]** taken from Mahindra Scorpio Classic 2.2 mHawk 6MT owner's manual ratio set [S43]; exact Scorpio-N 6MT table not located in public official documents |
| 2nd | 2.21 | **[E]** [S43] |
| 3rd | 1.42 | **[E]** [S43] |
| 4th | 1.00 | **[E]** [S43] |
| 5th | 0.80 | **[E]** [S43] |
| 6th | 0.71 | **[E]** [S43] |
| Reverse | 3.553 | **[E]** [S43] |
| Final drive (axle) | 4.3:1 | **[E]** (Mahindra 4x4 axle ratio used on Thar/Scorpio; not printed in public Scorpio-N brochure) |
| Transfer case — high | 1.000:1 | **[V\*]** BorgWarner 45-55 class; Mahindra museum lists Scorpio-N under BW 45-55 [S44] |
| Transfer case — low | 2.48:1 | **[V\*]** [S44] (4XPLOR 4L) |
| Crawl ratio (estimated) | 3.96 × 2.48 × 4.3 = **42.23:1** | **[C]** / **[E]** |
| Drivetrain layout | Front engine, longitudinal, RWD standard; 4x4 optional on diesel (4XPLOR part-time, shift-on-the-fly 4H, 4L at low speed; terrain modes Normal/Snow/Mud & Ruts/Sand; mechanical rear diff lock + brake locking diff) | **[V]** [S42] |
| Clutch | Conventional single-plate, dry, diaphragm-spring clutch (MT) — type not printed in the public Scorpio-N manual excerpt; Scorpio Classic uses a single-plate dry clutch | **[E]** (conventional MT); confirm in workshop manual |
| Clutch diameter / capacity | ~250 mm; ~560 Nm recommended | **[E]** |

> **Honesty note on Scorpio-N ratios:** The Scorpio-N owner's manual gives engine and transfer-case info but no public gear-ratio table. The ratios listed here are those printed in Mahindra's Scorpio Classic 2.2 mHawk 6MT owner's manual, used as an engineering estimate for the Scorpio-N's 6MT. The final drive 4.3 is also an estimate from Mahindra's 4x4 hardware. These values give a plausible ~42:1 crawl ratio, but should be treated as **[E]** until confirmed in a Scorpio-N workshop manual. The automatic (Aisin 6AT) is not modelled here.

### 8.3 Dimensions, mass and chassis

| Item | Value | Confidence / source |
|---|---|---|
| Kerb weight | 1,825–2,070 kg range (Wikipedia); CarWale as-tested diesel AT 2,070 kg; CAR Magazine tested Z8L 4Xplor at 2,120 kg; 91Wheels lists 1,885 kg for a lower variant. For 2.2 MT 4x4 use ~2,050 kg; for RWD MT use ~1,900 kg. | **[R]** [S45][S46][S47] |
| Weight distribution (F/R) | ~54/46 (4x4); ~52/48 (RWD) | **[E]** |
| Wheelbase | 2750 mm | **[V]** [S42] |
| Track (F/R) | 1580 / 1580 mm (South Africa 4x4/4XPLOR brochure; India tracks not published — use as estimate) | **[V\*]/[E]** |
| L × W × H | 4662 × 1917 × 1857 mm (without ski rack/antenna) | **[V]** [S42] |
| Ground clearance | 187 mm (India); export/Australian listing 227 mm (different measurement/tyres) | **[V/R]** [S42]; export **[V\*]** |
| Wading depth | 500 mm (India) | **[R]** [Autocar spec page] |
| Suspension (F/R) | Double wishbone with coil-over shocks, FDD & MTV-CL / pentalink with Watt's linkage, FDD & MTV-CL | **[V]** [S42] |
| Chassis | Next-gen body-on-frame ladder frame (3G) | **[V]** [S42] |

### 8.4 Tyres, brakes, steering and aero

| Item | Value | Confidence / source |
|---|---|---|
| Tyre sizes | 245/65 R17 (Z2, Z4, Z6 steel; Z8S/Z8 alloy); 255/60 R18 (Z8T, Z8L); spare 245/65 R17 or 255/60 R18 depending on trim | **[V]** [S42] |
| Static / effective radius | 245/65 R17: 0.3751 / 0.3639 m; 255/60 R18: 0.3816 / 0.3702 m | **[C]** |
| Brakes (F/R) | Ventilated disc / ventilated disc | **[V]** [S42] |
| Steering | 175 PS diesel: Electric Power Steering (EPS); 132 PS diesel: hydraulic power steering (HPS) (owner's manual) | **[V]** [S41] |
| Steering wheel turns, lock-to-lock | ~3.2 (not published; estimate) | **[E]** |
| Turning radius | 5.4 m (91Wheels specifications; check against owner's manual if precise) | **[R]** [S47] |
| Steering max angle (road wheel, derived) | 36.6° | **[C]** from R=5.4 m, WB=2.75 m, track=1.58 m |
| Drag coefficient Cd | ~0.43 | **[E]** large, upright body-on-frame SUV |
| Frontal area A / CdA | ~2.92 m² / ~1.26 m² | **[E]/[C]** |

### 8.5 Performance, efficiency and price

| Item | Value | Confidence / source |
|---|---|---|
| 0–100 km/h | 11.69 s (CAR Magazine test, 2.2D Z8L 4XPLOR AT); 11.67 s (ParkPlus test, AT); MT estimate 11.0–11.5 s | **[R]** [S46]; MT **[E]** |
| Top speed | ~165–170 km/h (not officially published; class/road-test data around 165 km/h) | **[E]** |
| Fuel tank | 57 L | **[V]** [S42] |
| ARAI fuel efficiency | 15.42 km/l (diesel MT and AT per 2024 regulatory figures); some listings quote 15.94 km/l MT | **[R]** [S49] |
| Ex-showroom price (2024–26) | Jan 2024: ₹13.60–24.54 lakh; 2026: ₹13.69–25.49 lakh (ADAS/top trims higher on-road) | **[R]** [S49][S42] |

---

## 9. Toyota Fortuner (2.8 L 1GD-FTV diesel, 6MT, 4x4)

**Configuration covered:** Current India Fortuner (AN150/AN160, 2020 facelift onward), 2.8 L 1GD-FTV turbo-diesel, 6-speed manual with iMT, 4x4.

### 9.1 Engine and performance

| Item | Value | Confidence / source |
|---|---|---|
| Engine code / family | 1GD-FTV, 2.8 L D-4D, 4-cylinder, DOHC 16-valve, common rail direct injection, variable-nozzle turbocharger with intercooler | **[V]** India brochure [S50]; Toyota/regional tech sheet [S51] |
| Displacement | 2755 cc | **[V]** [S50] |
| Cylinders / valvetrain | 4-cyl inline; DOHC, 4 valves/cyl, 16 valves; chain-driven | **[V]** [S50]; chain **[V\*]** [S51] |
| Fuel / aspiration | Diesel, common rail, VNT turbocharged, intercooled | **[V]** [S50] |
| Compression ratio | 15.6:1 | **[V\*]** Toyota Fortuner/Hilux 2.8 GD-6 technical specifications [S51] |
| Bore × stroke | 92.0 × 103.6 mm | **[V\*]** [S51] |
| Peak power | 150 kW (204 PS) @ 3400 rpm (brochure expresses 57 s⁻¹ = 3420 rpm; use 3400 rpm) | **[V]** [S50] |
| Peak torque — 6MT | 420 Nm @ 1400–3400 rpm (brochure: 23–57 s⁻¹ = 1380–3420 rpm) | **[V]** [S50] |
| Peak torque — 6AT | 500 Nm @ 1600–2800 rpm (brochure: 27–47 s⁻¹ = 1620–2820 rpm) | **[V]** [S50] |
| Published torque curve info | 420 Nm plateau from ~1400 to 3400 rpm for MT (very wide); 500 Nm 1600–2800 for AT. No full curve public. | — |
| Idle rpm | ~720 rpm (not factory-published) | **[E]** |
| Rev limit / cut-off | ~4700 rpm recommended cut-off (max power at 3400 rpm) | **[E]** |

### 9.2 Transmission and drivetrain

| Gear | Ratio | Confidence / source |
|---|---|---|
| 1st | 4.784 | **[V\*]** Toyota 2.8 GD-6 6MT specifications (RC61F 4WD transmission) [S51] |
| 2nd | 2.423 | **[V\*]** [S51] |
| 3rd | 1.443 | **[V\*]** [S51] |
| 4th | 1.000 | **[V\*]** [S51] |
| 5th | 0.826 | **[V\*]** [S51] |
| 6th | 0.643 | **[V\*]** [S51] |
| Reverse | 4.066 | **[V\*]** [S51] |
| Final drive — 2.8 4x4 6MT | 3.583:1 | **[V\*]** Toyota Fortuner 2.8 GD-6 4x4 6MT table [S51] |
| Final drive — 2.8 4x4 6AT (for reference) | 3.909:1 | **[V\*]** [S51] |
| Transfer case — high (2H/4H) | 1.000:1 | **[V\*]** Toyota VF2A part-time transfer case training material [S52] |
| Transfer case — low (4L) | 2.566:1 | **[V\*]** VF2A transfer case specification; Toyota Hilux/Fortuner 4x4 [S52] |
| Crawl ratio (1st × low × axle) | 4.784 × 2.566 × 3.583 = **43.98:1** | **[C]** |
| Drivetrain layout | Front engine, longitudinal, part-time 4WD; 2H/4H/4L via rotary dial; rear differential lock on 4x4 India variants | **[V]** 4WD and lockable diff [S50]; transfer ratios **[V\*]** [S52] |
| Clutch | Dry single-plate clutch with diaphragm spring; 6MT with iMT (Intelligent Manual Transmission) rev-matching | **[V]** iMT [S50]; clutch type **[V\*]/[E]** |
| Clutch diameter / capacity | ~275 mm; ~640 Nm recommended | **[E]** |

> The Fortuner 2.8 4x4 MT gear ratios and 3.583 final drive are from Toyota's 2.8 GD-6 4x4 6MT technical table (South Africa/Africa market; same RC61F transmission and 1GD-FTV engine as India). Indian brochure confirms 6MT with iMT, 204 PS/420 Nm, 265/60 R18 4WD and 2WD/4WD. Treat ratios/final drive as **[V\*]** high confidence.

### 9.3 Dimensions, mass and chassis

| Item | Value | Confidence / source |
|---|---|---|
| Kerb weight | ~2180 kg (Indian 2.8 4x4 MT listings: 2180–2190 kg). Regional 2.8 4x4 AT: 2160 kg (Malaysia) to 2185–2190 kg (Australia). Use 2180 kg for India 4x4 MT. | **[R]/[V\*]** [S53][S55] |
| Weight distribution (F/R) | ~54/46 | **[E]** |
| Wheelbase | 2745 mm | **[V]** [S50] |
| Track (F/R) | 1545 / 1555 mm (regional 2.8 4x4 spec; Australia lists 1540 / 1555) | **[V\*]** regional spec; use 1545/1555 |
| L × W × H | 4795 × 1855 × 1835 mm | **[V]** [S50] |
| Ground clearance | 225 mm (India published/common); regional 2.8 4x4 listings quote 279 mm (different measurement/tyre or market spec) | **[R]** [S53]; regional **[V\*]** |
| Wading depth | 700 mm | **[R]** [S53] |
| Suspension (F/R) | Double wishbone / 4-link with coil spring; stabiliser bars front & rear; pitch & bounce control (diesel) | **[V]** [S50] |
| Chassis | Body-on-frame ladder frame (IMV platform) | **[V]** [S50] |

### 9.4 Tyres, brakes, steering and aero

| Item | Value | Confidence / source |
|---|---|---|
| Tyre sizes | 265/60 R18 (4WD); 265/65 R17 (2WD); full-size spare | **[V]** [S50] |
| Static / effective radius | 265/60 R18: 0.3876 / 0.3760 m; 265/65 R17: 0.3881 / 0.3765 m | **[C]** |
| Brakes (F/R) | Ventilated disc / ventilated disc | **[V]** [S50] |
| Steering | Rack & pinion, hydraulic power steering with Variable Flow Control (VFC); tilt + telescopic | **[V]** [S50]; **[V\*]** VFC [S51] |
| Steering wheel turns, lock-to-lock | ~3.2 (not published; estimate for hydraulic SUV) | **[E]** |
| Turning radius | 5.8 m | **[V]** [S50] |
| Steering max angle (road wheel, derived) | 33.1° | **[C]** from R=5.8 m, WB=2.745 m, track=1.545 m |
| Drag coefficient Cd | ~0.38 | **[E]** large body-on-frame SUV |
| Frontal area A / CdA | ~2.72 m² / ~1.04 m² | **[E]/[C]** |

### 9.5 Performance, efficiency and price

| Item | Value | Confidence / source |
|---|---|---|
| 0–100 km/h | ~11.2 s for 6MT (The Hindu road test: 11.21 s; Autocar India expert review quotes ~11.2 s for the diesel range; UK Hilux 2.8 6MT 10.13 s with less weight/different gearing). Use 11.0 s for simulation; AT tested at 9.96 s by Autocar India. | **[R]** [S56] |
| Top speed | 175–180 km/h (Toyota regional spec sheets: 2.8 4x4 6AT 180 km/h; India listings quote 180–190; use 180 km/h limited) | **[V\*]** [S51]; **[E]** for MT |
| Fuel tank | 80 L | **[V]** [S50] |
| ARAI fuel efficiency | 14.2 km/l (2.8 diesel MT); 14.4 km/l (diesel AT); 14.6 km/l (Neo Drive 48V) | **[R]** [S56] |
| Ex-showroom price (2024–26) | 2024: ₹33.43–51.44 lakh overall; 2025: ₹33.65–48.85 lakh; 2026 (Oct): ₹35.11–50.97 lakh overall; 2.8 diesel 4x4 MT ₹39.74 lakh (May 2026: ₹39.35 lakh) | **[R]** [S54] |

---

## 10. Recommended simulation parameters (per car)

All values in this section are **recommended inputs for vehicle simulation**, not factory claims, unless separately tagged in earlier sections. Idle/stall rpm, engine inertia, clutch capacity, boost thresholds, aero area, rolling resistance, tyre friction and brake decel are engineering estimates with stated basis. Use them as a consistent starting set, then tune to match the published 0–100 km/h and top-speed targets.

### 10.1 Consolidated parameter table

| Car / configuration | Idle rpm | Launch (stall) rpm | Hard cut-off rpm | Engine inertia Jₑ (kg·m², crank + flywheel) | Clutch torque capacity (Nm) | Turbo boost threshold / max boost (bar gauge) | Drivetrain efficiency η | Aero CdA (m²) | Rolling resistance C_rr | Tyre grip μ (dry, peak) | Brake decel (g, avg) | Steering max angle δ_max (road wheel, °) |
|---|---:|---:|---:|---:|---:|---|---:|---:|---:|---:|---:|---:|
| **Alto K10 1.0 5MT** | 850 | 1200 | 6500 | 0.07 | 140 | N/A (NA) | 0.90 | 0.58 | 0.010 | 0.82 | 0.85 | 38.3 |
| **Swift Z12E 1.2 5MT** | 750 | 1400 | 6000 | 0.10 | 170 | N/A (NA) | 0.91 | 0.67 | 0.011 | 0.92 | 0.92 | 37.4 |
| **Swift K12M 1.2 5MT** (reference) | 750 | 1500 | 6800 | 0.12 | 170 | N/A (NA) | 0.91 | 0.67 | 0.011 | 0.92 | 0.92 | 37.4 |
| **i20 1.2 5MT** | 750 | 1300 | 6500 | 0.11 | 175 | N/A (NA) | 0.91 | 0.625 | 0.011 | 0.95 | 0.95 | 36.6 |
| **Brezza 1.5 5MT** | 750 | 1400 | 6300 | 0.15 | 210 | N/A (NA) | 0.90 | 0.87 | 0.012 | 0.97 | 0.90 | 34.3 |
| **Creta 1.5 CRDi 6MT** | 780 | 1300 | 4800 | 0.26 | 380 | 1500 rpm / 1.35 bar | 0.91 | 0.79 | 0.012 | 0.97 | 0.95 | 35.3 |
| **Thar 2.2 mHawk 6MT 4x4** | 800 | 1200 (4L: 900) | 4700 | 0.38 | 460 | 1500–1600 rpm / 1.25 bar | 0.86 (2H) / 0.84 (4H) / 0.81 (4L) | 1.45 | 0.015 | 0.87 | 0.86 | 28.5 |
| **Scorpio-N 2.2 mHawk 6MT 4x4** | 800 | 1300 | 4700 | 0.38 | 560 | 1500 rpm / 1.40 bar | 0.86 (2H) / 0.84 (4H) / 0.81 (4L); RWD: 0.90 | 1.26 | 0.014 | 0.90 | 0.88 | 36.6 |
| **Fortuner 2.8 1GD-FTV 6MT 4x4** | 720 | 1300 (4L: 1000) | 4700 | 0.48 | 640 | 1400 rpm / 1.50 bar | 0.86 (2H) / 0.84 (4H) / 0.81 (4L) | 1.04 | 0.014 | 0.92 | 0.90 | 33.1 |

**Basis for each estimate column**

- **Idle rpm:** not manufacturer-published for these models. Petrol 3/4-cyl: 750–850 rpm (Alto's 850 is informed by an owner OBD observation of 840–900 rpm); diesel 4-cyl: 720–800 rpm. Use closed-loop idle control around these targets; cold idle may be 100–250 rpm higher.
- **Launch/stall rpm:** typical clutch-engagement launch speed used in manual-gearbox acceleration simulations: 1200–1500 rpm for NA petrol, 1200–1400 rpm for diesel; 4L launches are at lower rpm (900–1000). Not factory data.
- **Hard cut-off rpm:** Swift's is verified (6000 rpm); Thar's ~4700 rpm is from road-test observation. Others are set 300–700 rpm above max-power rpm, consistent with class practice.
- **Engine inertia Jₑ:** order-of-magnitude estimates for engine rotating assembly + flywheel referred to crank; excludes clutch disc/gearbox. Scaling used: small 3-cyl ~0.07–0.10; 1.2–1.5 L four-cyl petrol ~0.11–0.15; 1.5 L diesel ~0.26; 2.2–2.8 L diesel ~0.38–0.48 kg·m². For a more exact value, measure or obtain OEM rotating-inertia data.
- **Clutch torque capacity:** recommended simulation capacity = ~1.5 × peak engine torque (range 137–640 Nm). This is a simulation margin for launch/gear-change without slip under full torque; actual clutch clamp load/plate diameter is not factory-published.
- **Turbo boost threshold / max boost:** threshold set near the rpm where peak torque begins (published bands: Creta 1500, Thar 1600, Scorpio-N 1500, Fortuner 1400 rpm). Max boost is a plausible gauge-pressure target for a modern VGT diesel of this class (1.25–1.50 bar gauge); exact ECU boost maps are not public. Use a first-order boost lag (τ ≈ 0.25–0.45 s at 2000 rpm, longer below threshold) and a torque curve that starts rising from the threshold.
- **Drivetrain efficiency:** steady-state mechanical efficiency: FWD petrol 0.90–0.91; FWD diesel 0.91; part-time 4x4 0.86 in 2H, ~0.84 in 4H, ~0.81 in 4L (extra transfer-case/extra axle losses). During gear shifts, add shift time/loss separately.
- **CdA:** calculated from Cd × estimated frontal area; see each car's table. These are dry, still-air values at sea level (ρ = 1.225 kg/m³). Real-world road-test CdA may differ by ±10%.
- **Rolling resistance C_rr:** 0.010–0.012 for low-rolling-resistance/economy and passenger tyres on asphalt; 0.014–0.015 for all-terrain/off-road tyres (Thar 255/65 R18 A/T; Scorpio-N 4x4; Fortuner H/T). Increase ~20–30% for rough roads.
- **Tyre grip μ:** dry-asphalt peak friction coefficient; see §10.2. For wet/asphalt or gravel, multiply by ~0.65–0.80 or use a friction model. If your simulation uses a single sliding μ instead of a peak μ, use ~0.88 × the listed peak value.
- **Brake decel:** average deceleration from 100–0 km/h tests/class data. Creta: 41.3 m (Hyundai regional, ~0.95 g); Brezza AT: 43.87 m (~0.90 g); Thar/Scorpio-N class tests 42–45 m (~0.86–0.88 g); Fortuner ~43.8 m (~0.90 g). Alto on narrow 145 tyres/rear drums: ~0.85 g; i20 and Swift ~0.92–0.95 g. These are braking-system limits, not tyre-only limits; do not exceed tyre μ × g in the tyre model.
- **Steering max angle:** road-wheel angle derived from turning radius and wheelbase/track. For steering-wheel angle simulation, multiply by steering ratio or use lock-to-lock turns where verified (Alto ~3.5+, i20 2.7, Creta 2.74). Values for Thar/Scorpio-N/Fortuner are derived from quoted turning radius and are sensitive to track measurement.

### 10.2 Tyre grip coefficient μ for 215-width tyres, by class

Use this table when your tyre model is parameterised by section width and vehicle class rather than by a specific OEM tyre. Values are for **dry asphalt, peak (pre-slide) friction**; sliding friction is ~0.86–0.90 × peak.

| Class (typical vehicle) | Representative 215-width fitment | Tyre character | Recommended μ (peak) | Sliding μ (approx.) |
|---|---|---|---:|---:|
| Budget/eco MPV or hatch on 215-width eco tyres | 215/60 R16 or 215/65 R16 | low-RR / touring | 0.93 | 0.82 |
| Compact SUV (Brezza class) | 215/60 R16 | touring / all-season | **0.97** | 0.86 |
| Mid-size SUV (Creta class) | 215/60 R17 (or 215/55 R18) | touring / all-season | **0.97** | 0.86 |
| 215-width all-terrain/off-road | 215/75 R15 or similar A/T | all-terrain | 0.85 | 0.75 |
| 215-width high-performance summer (reference only) | 215/45 R17 / 215/50 R17 | performance | 1.05 | 0.93 |

Cars in this report that actually run 215-width tyres are the **Brezza (215/60 R16 → μ 0.97)** and **Creta (215/60 R17 or 205/65 R16/215/55 R18 → μ 0.97)**. Other cars use their own width/tyre class: Alto 145 eco → 0.82; Swift 185/65 R15 → 0.92; i20 195/55 R16 → 0.95; Thar 255 A/T → 0.87; Scorpio-N 255/60 R18 → 0.90 (use 0.86 if the optional all-terrain pack is fitted); Fortuner 265/60 R18 H/T → 0.92 (use 0.88 for A/T replacement tyres).

### 10.3 Torque-curve synthesis when no factory curve is available

No manufacturer in this set publishes a complete wide-open-throttle torque curve in its public Indian brochure or owner's manual. For simulation, build a piecewise WOT torque curve from the public figures:

1. **Below torque-band start:** linearly ramp torque from ~35–45% of peak at 1000 rpm (diesel) or 1200–1500 rpm (NA petrol) up to 100% at the published low-rpm end of the torque band. For NA petrol with only a single peak-torque rpm, use a broad dome: ~70% of peak at 1500 rpm, 90% at 2500 rpm, 100% at the torque-peak rpm, then ~92% at the power-peak rpm.
2. **Torque plateau:** hold 100% of peak torque from the published low-rpm to high-rpm end (e.g., Creta 1500–2750, Thar 1600–2800, Scorpio-N 1500–3000, Fortuner MT 1400–3400 rpm). This plateau is the most important verified feature for diesels.
3. **Above the plateau:** taper torque so that power follows the published peak-power point: torque at peak power = `P_peak / (2π × rpm_peak_power / 60)`. For example, Fortuner MT at 3400 rpm: 150,000 W / (2π × 3400/60) = 421 Nm, essentially equal to its 420 Nm plateau; this confirms a nearly flat torque curve right up to peak power. For Creta at 4000 rpm: 85,000 / (418.9) = 203 Nm. Continue a linear fall to ~80–85% of that value at the hard cut-off rpm.
4. **Stall/launch control:** for manual launches, use throttle/clutch modulation to hold launch rpm in the 1200–1500 rpm range (diesels 1200–1400; 4L starts 900–1000) without exceeding the clutch torque capacity.
5. **Validation targets:** compare simulated 0–100 km/h, top speed, and gear-speed-in-top-gear rpm against the values in the vehicle tables. For example, Thar 6th at 100 km/h should be ~2100 rpm; Fortuner 6MT at 100 km/h with 3.583 final drive and 0.643 sixth should be ~1630 rpm (very tall overdrive); Swift Z12E 5MT at 100 km/h should be ~2640 rpm in 5th. Adjust only uncertain parameters (inertia, shift time, traction, boost lag) first; do not alter verified ratios unless correcting against factory data.

### 10.4 4x4 and transfer-case simulation notes

- **Thar:** model three drivetrain states: 2H (RWD only, η≈0.86), 4H (front + rear locked, 1:1 transfer, η≈0.84), 4L (transfer ratio 2.48:1, η≈0.81, reduce torque split 50:50 front/rear). Crawl ratio 42.23:1. Off-road tyre μ drops to ~0.55–0.65 on loose gravel and ~0.35–0.50 on wet grass/mud; use a surface-friction multiplier on the base μ.
- **Scorpio-N:** same three states; 4H shift-on-the-fly, 4L ratio 2.48:1, crawl ratio (estimated) 42.23:1. Rear mechanical locking differential + brake-based locking differential; for simulation, model the rear diff as lockable and the front/rear distribution as 50:50 in 4H/4L. RWD variant: remove transfer case and front axle; use η≈0.90 and kerb ≈1,900 kg.
- **Fortuner:** 2H/4H/4L; 4L low ratio 2.566:1, crawl ratio 43.98:1; rear diff lock. In 4H/4L, 50:50 front/rear locked; off-road surfaces reduce tyre μ as above. The 6MT's iMT system rev-matches downshifts and does not change the mechanical ratios; it reduces shift shock and should be modelled as a faster/rev-matched shift if desired.
- **Creta, i20, Swift, Brezza, Alto:** no transfer case. Model as FWD with open front differential; optional ESC/TC can be added as a torque-reduction overlay on driven wheels.

---

## 11. Sources

Sources were accessed on 17 December 2026. Where a manufacturer PDF URL changes, search by document title and model year.

### Maruti Suzuki Alto K10
- **[S1]** Maruti Suzuki Alto K10 Owner's Manual, Part No. 99011M53T09-74W, March 2026 (dimensions, mass, engine, compression ratio, bore/stroke, tracks, 12V system). https://www.marutisuzuki.com/content/dam/msil/arena/in/en/assets/cars/alto-k10/manuals/Alto_99011M53T09-74W.pdf
- **[S2]** Maruti Suzuki, “Introducing the Maruti Suzuki All-New Alto K10,” press release, 18 Aug 2022 (49 kW/66.62 PS @ 5500 rpm, 89 Nm @ 3500 rpm, 24.39/24.90 km/l). https://www.marutisuzuki.com/corporate/media/press-releases/2022/august/introducing-the-maruti-suzuki-all-new-alto-k10
- **[S3]** Maruti Suzuki Alto K10 brochure/spec sheet (2024; dimensions, 145/80 R13, disc/drum, 27 L, 24.39/24.90 km/l, power/torque). https://img.gaadicdn.com/brochures/files/Maruti-Alto-K10/STD/1726576708953/Alto-Brochure-and-Spec-Sheet.pdf
- **[S4]** Autocar India, “Maruti Suzuki Alto K10 Specifications (2026)” (50.4 kW/68.5 PS @ 5600 rpm, 91.1 Nm @ 3400 rpm, 4.5 m turning radius). https://www.autocarindia.com/cars/maruti-suzuki/alto-k10/specifications
- **[S5]** CarWale, “Maruti Alto K10 Road Test,” 30 Apr 2023 (0–100 km/h 12.15 s, steering lock >3.5 turns, turning circle 9 m). https://www.carwale.com/marutisuzuki-cars/alto-k10/expert-reviews/maruti-suzuki-alto-k10-road-test
- **[S6]** Team-BHP, “New Maruti Alto K10 2022: Observations after a day of driving,” 24 Aug 2022 (145/80 R13 tyres, 4.5 m turning radius, city/highway behaviour). https://www.team-bhp.com/news/new-maruti-alto-k10-2022-observations-after-day-driving
- **[S7]** Suzuki South Africa, S-Presso K10C brochure (K10C 5MT ratios 3.545/1.864/1.240/0.906/0.718, R 3.273, final 4.471; used only as same-family transmission estimate). https://www.suzuki.na/wp-content/uploads/2026/07/Spresso-Brochure.pdf
- **[S8]** Financial Express, “2025 Maruti Alto K10 launched: Here's what's new,” 2025 (price range ₹4.23–6.21 lakh); CarWale Alto K10 price page, Dec 2026 (₹3.70–5.45 lakh). https://www.financialexpress.com/auto/car-news/2025-maruti-alto-k10-launched-heres-whats-new/3764008/ ; https://carwale.com/maruti-suzuki-cars/alto-k10

### Maruti Suzuki Swift
- **[S9]** Maruti Suzuki Swift Owner's Manual, Part No. 99011M75T08-74W (owner's manual reference). https://marutisuzuki.com/content/dam/msil/arena/in/en/assets/cars/swift/manuals/Swift_99011M75T08-74W.pdf ; Maruti Suzuki Swift vertical brochure (revised; latest listing 61 kW/82.93 PS @ 5700 rpm, 111.7 Nm @ 4300 rpm, kerb 920 kg max MT). https://marutisuzuki.com/content/dam/msil/arena/in/en/assets/cars/swift/brochures/Vertical%20Brochure%20revised_5.pdf
- **[S10]** Autocar India, “2024 Maruti Swift review: does it stick to its ethos?,” 16 May 2024 (compression ratio 13.9:1, final drive 4.294:1 vs K12M 4.389:1, 6000 rpm cut-off, hydraulic clutch, 20–25 kg weight increase). https://www.autocarindia.com/car-reviews/2024-maruti-swift-review-does-it-stick-to-its-ethos-431568
- **[S11]** Suzuki UK, “All-New Swift Hybrid” range brochure, March 2024 (Z12E 5MT ratios 3.545/1.905/1.240/0.906/0.697, R 3.273, final 4.294). https://media.suzuki.co.uk/assets/applications/original/6710-all-new-swift-hybrid-range-brochure-march-2024.pdf
- **[S12]** Suzuki South Africa, Swift 2024 digital brochure (Z12E 3-cyl, 1197 cc, 74.0 × 92.8 mm, 12 valves, outputs, SA compression ratio 12.7:1). https://content.suzukiauto.co.za/hubfs/Swift%202024/Swift%20Brochure_October%202024/Suzuki%20Swift%20Digital%20Brochure_2024.pdf
- **[S13]** Maruti Suzuki dealer specification page (Maruti Seva), “Epic New Swift” (dimensions, kerb weight 920 kg max MT, ARAI 24.8/25.75, tyres, brakes, turning radius, GC). https://marutiseva.com/swift.php ; Maruti Suzuki Swift S-CNG vertical brochure (kerb weight, turning radius, GC). https://www.marutisuzuki.com/content/dam/msil/arena/in/en/assets/cars/swift/document/Swift_SCNG_VerticalBrochure.pdf
- **[S14]** CarWale, “2024 Maruti Swift: New Z Series 3-cyl vs Old K Series 4-cyl engine” (0–100 km/h 12.16 s test); ZigWheels, “How Quick Is The 2024 Maruti Suzuki Swift From 0 To 100 kmph?” (14.24 s manual test). https://carwale.com/news/2024-maruti-swift-new-z-series-3-cyl-vs-old-k-series-4-cyl-engine ; https://www.zigwheels.com/news-features/general-news/watch-how-quick-is-the-2024-maruti-suzuki-swift-from-0-to-100-kmph/53078/
- **[S15]** Times of India, “2024 Maruti Suzuki Swift launched in India at Rs 6.49 lakh,” 2024 (launch price range ₹6.49–9.64/9.65 lakh); Cardekho/CarWale Swift price page, Dec 2026 (₹5.84–8.96 lakh). https://timesofindia.indiatimes.com/auto/cars/2024-maruti-suzuki-swift-launched-in-india-at-rs-6-49-lakh-check-new-design-features-safety-and-more/articleshow/109970185.cms ; https://cardekho.com/maruti/swift-2024

### Hyundai i20
- **[S16]** Hyundai Motor India, i20 brochure, August 2024 (dimensions, 1197 cc/4-cyl, 61 kW/83 PS @ 6000, 114.7 Nm @ 4200, 5MT/IVT, tyres, disc/drum, fuel tank 37 L); dealer brochure PDF with kerb 925–1015 kg, GC 170 mm, turning circle 5.1 m. https://www.hyundai.com/content/dam/hyundai/in/en/data/brochure/i20brochure-aug24.pdf ; https://bharatpurhyundai.com/wp-content/uploads/2024/04/i20-Brochure-New-1-1.pdf
- **[S17]** Hyundai Motor Europe, “Hyundai i20 & i20 N Line Technical Specifications,” August 2023 (1.2 MPi: 1197 cc, 71.0 × 75.6 mm, CR 11.0, 5MT M5EF2 ratios 3.727/2.056/1.269/0.853/0.697, R 3.636, final 4.600/4.800 ACS; 0–100 13.1 s; top speed 173 km/h). https://www.hyundai.news/newsroom/dam/eu/press-kits/20230908_i20/hyundai-i20-technical-data-0823.pdf
- **[S18]** Hyundai Motor Europe, “New Generation Hyundai i20 – Design” press kit (Cd 0.30). https://hyundai.news/eu/press-kits/new-generation-hyundai-i20-design
- **[S19]** Hyundai Motor UK, “Hyundai i20 – Technical, Specifications and Pricing – Model Year 2025,” April 2024 (steering lock-to-lock 2.7 turns, turning circle 5.2 m, front/rear track 1539/1543 mm). https://www.hyundai.news/newsroom/dam/uk/press-kits/hyundai-uk-i20-tech-spec-pricing-model-year-2025-0424.pdf
- **[S20]** Cars24, “Hyundai i20 On-Road Price in Mumbai” (2024–26 price range ₹7.04–11.21 lakh); AutoCarSpecs, “i20 Mileage” (20.35 km/l MT, 19.65 km/l IVT). https://cars24.com/new-cars/hyundai/i20/price-in-mumbai ; https://autocarspecs.com/i20-mileage

### Maruti Suzuki Brezza
- **[S21]** Maruti Suzuki Brezza Owner's Manual, April 2024 (overall dimensions, wheelbase, tracks 1530/1505 mm, 5MT curb mass 1135–1190 kg, 6AT 1180–1220 kg, GVW 1640/1680 kg). https://manuals.plus/m/022f919173c50d751a25f60bb0b12b456a91a78adea3fd8f2f05c0c893fa3ca3.pdf
- **[S22]** Maruti Suzuki Brezza brochure/specification sheets (K15C 1462 cc, power 74.0/75.8 kW, torque 136.8 Nm @ 4400 / 137.1 Nm @ 4300, 5MT/6AT, 215/60 R16, ventilated disc/drum, 48 L, 17.38–19.89 km/l, 17.80/19.89/19.80 figures). https://www.marutiseva.com/assets/images/vitara-brezza/Brezza_6-Page_CNG_Brochure.pdf ; https://www.marutisuzuki.com/content/dam/msil/arena/in/en/assets/cars/brezza/brochures/Arena-Brezza-Brochure.pdf ; https://autos.maxabout.com/cars/maruti/vitara-brezza/vitara-brezza-petrol-mt-vxi (bore 74 × 85 mm)
- **[S23]** Autocar India, “Maruti Brezza old vs new: performance, acceleration tested, compared” (0–100 km/h 12.68 s for 2022 Brezza MT). https://autocarindia.com/auto-features/maruti-brezza-old-vs-new-performance-acceleration-tested-compared-426768
- **[S24]** V3Cars, “Maruti Suzuki Brezza Updated Prices Inside | March 2024” (₹8.34–14.14 lakh); CarWale Brezza price page, Dec 2026 (₹7.55–13.76 lakh). https://www.v3cars.com/news/maruti-suzuki-brezza-prices-updated-latest-march-2024-price-list-old-vs-new-price-comparison ; https://carwale.com/maruti-suzuki-cars/brezza

### Hyundai Creta
- **[S25]** Hyundai Motor India, Creta digital brochure, August 2026 (dimensions 4330 × 1790 × 1635 mm, wheelbase 2610 mm, fuel 50 L, 1493 cc DOHC 16V, 85 kW/116 PS @ 4000, 250 Nm @ 1500–2750, disc/disc, tyre sizes 205/65 R16, 215/60 R17, 215/55 R18). https://hyundai.com/content/dam/hyundai/in/en/data/brochure/creta.pdf
- **[S26]** Team-BHP attachment, Hyundai Creta official specification sheet (2020; 6-speed manual gear ratios 3.833/2.143/1.370/1.036/0.839/0.727); Autocar India, “Hyundai Creta (2020–2024) specifications” (kerb 1350 kg, GC 190 mm, turning radius 5.3 m, 215/60 R17, front/rear disc). https://team-bhp.com/forum/attachments/official-new-car-reviews/2086333d1606479795-hyundai-creta-official-review-creta_specifications.pdf ; https://www.autocarindia.com/cars/hyundai/creta-2020/specifications
- **[S27]** Hyundai, Creta SU2ID APAC/Indonesia brochure (6MT ratios 3.833/2.143/1.370/1.036/0.839/0.727, R 3.700, final 4.563). https://hyundai.com/content/dam/hyundai/template_en/en/data/marketing/brochure/product/Creta_SU2ID_APAC.pdf ; Hyundai Creta RHD specification page (steering wheel turns lock-to-lock 2.74, turning radius 5.3 m, drag coefficient 0.33 in one market sheet). http://hyundai.sc/creta
- **[S28]** Hyundai, “Creta MY24” Indonesia website specification sheet, 31 Oct 2024 (1.5 MPi: 75.6 × 83.4 mm, CR 10.5, 6MT ratios, final 4.563, clutch dry single plate, 0–100 12.0 s, 100–0 41.3 m, Cd 0.348, tracks 1572/1576 mm, turning radius 5.4 m). https://cdn.hyundai.co.za/Creta_SU2id_Indonesia_2024_Website_Spec_Sheet_20241031_pdf_1731325584.pdf
- **[S29]** Hyundai, “Creta Grand Product Guide” (U2 1.5 VGT diesel: 1493 cc, 75.0 × 84.5 mm, CR 16.0:1, VGT intercooler, CRDi, 115 PS @ 4000, 25.5 kgm @ 1500–2750, 6MT clutch conventional dry single plate with diaphragm spring). https://www.hyundai.com/content/dam/hyundai/middle-east/en/data/marketing/brochure/product/creta-grand-2025/PS7i_FL_CRETA_GRAND_P-GUIDE_GEN_LHD_ENG.pdf
- **[S30]** Autocar India, “Hyundai Creta facelift launched at Rs 11 lakh,” 16 Jan 2024 (2024 price list: diesel MT ₹12.45–18.74 lakh; overall ₹11.00–20.00 lakh). https://www.autocarindia.com/car-news/hyundai-creta-facelift-launched-at-rs-11-lakh-430281
- **[S31]** Evo India, “2024 Hyundai Creta Facelift first drive review: Every engine option driven!,” 17 Jan 2024 (diesel 116 hp/250 Nm, 6MT/6AT, 0–100 ~12 s AT, ARAI 21.8 MT/19.1 AT, top speed 165 km/h quoted); India Today, “2024 Hyundai Creta review, first drive,” 17 Jan 2024 (same specs and prices); Team-BHP forum excerpt of Autocar India road test (2020 Creta diesel manual: 0–60 4.91 s, 0–100 11.75 s). https://www.evoindia.com/cars/car-reviews/2024-hyundai-creta-facelift-first-drive-review ; https://www.indiatoday.in/auto/cars/story/2024-hyundai-creta-facelift-review-exterior-interior-features-specifications-mileage-2489641-2024-01-17 ; https://www.team-bhp.com/forum/indian-car-scene/218827-2nd-gen-hyundai-creta-auto-expo-2020-edit-launched-9-99-lakhs-42.html
- **[S32]** Hyundai Motor India, “Hyundai CRETA Price” official price page, 2026 (overall from ₹10,90,700; diesel MT ₹12.69–19.10 lakh; diesel AT up to ₹20.48 lakh). https://www.hyundai.com/in/en/find-a-car/creta/price

### Mahindra Thar
- **[S33]** Mahindra & Mahindra, “Owner's Manual – All New Thar” (online HTML; Issue Date Sep 2025, Release Feb 2026): dimensions, 2.2L mHawk Gen-II, 2184 cc, 84 × 98.5 mm, 97 kW @ 3750 rpm (AT/MT), 300 Nm @ 1600–2800, clutch single plate dry diaphragm type, axle ratios 4.3:1 front/rear, fuel 57 L + 20 L DEF, 245/75 R16 & 255/65 R18. https://mvault-cloudfront.mahindra.com/Owner%27s-Manual/Thar_HTML_26Feb2026/file3Dc405Busers5Bs054995Bdesktop5Bnewfolder288295B-w501-thar-om.ditamap.html
- **[S34]** Mahindra, Thar 2025 brochure (PDF): engine outputs, 3985 × 1850 × 1855 mm, wheelbase 2450, tracks 1520/1520, GC 226 mm, approach/departure/ramp 41.2°/36°/26.2°, wading 650 mm, 303 mm disc / 282 mm drum, 245/75 R16 and 255/65 R18, final drive 4.3:1, 57 L. https://auto.mahindra.com/on/demandware.static/-/Sites-amc-Library/default/dwd39c2522/brochure/Thar-Brochure-2025-NEW.pdf
- **[S35]** Autocar India, “2020 Mahindra Thar review, test drive,” 15 Aug 2020 (~4700 rpm rev limit; low-ratio transfer case; turning radius 5.9 m in model spec page). https://www.autocarindia.com/car-reviews/2020-mahindra-thar-review-test-drive-418335 ; https://www.autocarindia.com/cars/mahindra/thar/specifications
- **[S36]** Team-BHP, “2020 Mahindra Thar vs 2021 Force Gurkha: A technical comparo,” 6 Jul 2023 (Thar first gear 3.96:1, axle 4.3, top-gear overall 3.08, crawl ratio 42.26; BW 45-55 low range 2.48 in related source). https://www.team-bhp.com/news/2020-mahindra-thar-vs-2021-force-gurkha-technical-comparo
- **[S37]** Autocar India, “Mahindra Thar 4x4 vs Maruti Jimny performance comparison,” 13 Nov 2025 (Thar diesel-MT 0–100 km/h 13.36 s). https://www.autocarindia.com/auto-features/mahindra-thar-4x4-vs-maruti-jimny-performance-comparison-438836
- **[S38]** Autocar India, “New Mahindra Thar mileage tested and explained,” 10 May 2021 (kerb 1,774 kg diesel-manual; 100 km/h at 2,100 rpm in 6th; real-world FE); V3Cars, “Exclusive – Mahindra Thar Petrol, Diesel Mileage Revealed,” 25 Aug 2024 (ARAI 15.20 km/l diesel); Car India, “Mahindra Thar First Drive Review: Taming the Thar,” 30 Sep 2020 (top speed just under 160 km/h). https://www.autocarindia.com/car-news/mahindra-thar-real-world-fuel-economy-tested-explained-420757 ; https://www.v3cars.com/news/exclusive-mahindra-thar-petrol-diesel-mileage-revealed ; https://carindia.in/mahindra-thar-first-drive-review-taming-the-thar
- **[S39]** Mahindra & Mahindra, “Mahindra Launches New Thar… Starting at ₹9.99 Lakh,” press release, 3 Oct 2025 (price table ₹9.99–16.99 lakh); CarWale, “Mahindra Thar Prices in India Hiked For The Third Time This Year,” 13 Jul 2026 (₹10.32–17.99 lakh). https://www.mahindra.com/news-room/press-release/en/mahindra-launches-new-thar-with-refreshed-design-enhanced-comfort-and-smart-connectivity-starting-at-rupees-9.99-lakh ; http://www.carwale.com/news/mahindra-thar-prices-in-india-hiked-for-the-third-time-this-year
- **[S40]** CarWale, “Mahindra Thar prices in India revised,” 17 May 2024 (₹11.35–17.60 lakh range). https://www.carwale.com/news/mahindra-thar-prices-in-india-revised

### Mahindra Scorpio-N
- **[S41]** Mahindra & Mahindra, Scorpio-N Owner's Manual (online HTML, Issue June 2022 / Revision May 2025; 2026 update): D22 diesel 2183 cc, compression ratio 16:1, 128.6 kW @ 3500 ± 50 rpm, 370 Nm @ 1500–3000 (MT) / 400 Nm @ 1750–2750 (AT); 97 kW/300 Nm low tune; 6-speed MT/AT; EPS for 175 PS, HPS for 132 PS. https://mvault-cloudfront.mahindra.com/2025/08/26/Owners-Manuals/Scorpio-N/Scorpio-N-Owners-Manual.html
- **[S42]** Mahindra, Scorpio-N new brochure (PDF, 2026): 2.2L mHawk, 128.6 kW @ 3500, 370 Nm @ 1500–3000 (MT) / 400 Nm @ 1750–2750 (AT), 97 kW/300 Nm low tune; 4662 × 1917 × 1857 mm, wheelbase 2750 mm, 57 L, ventilated disc front/rear, tyres 245/65 R17 / 255/60 R18, 4WD 4XPLOR. https://auto.mahindra.com/on/demandware.static/-/Sites-amc-Library/default/dw2026f092/brochures/SCN/SCN_brochure.pdf
- **[S43]** Mahindra, Scorpio Classic Owner's Manual (online HTML, 2026): 6MT gear ratios 3.96/2.21/1.42/1.00/0.80/0.71, reverse 3.553; used as engineering estimate for Scorpio-N 6MT. https://mvault-cloudfront.mahindra.com/Owner%27s-Manual/Scorpio%20Classic_HTML_01Sep2026/file3Dc405Busers5Bs054995Bdesktop5B-scorpioclassic-om.ditamap.html
- **[S44]** Transmission Digest, “Identifying BorgWarner Transfer Cases” (BW 45-55: part-time, low ratio 2.48:1, shift pattern 2H-4H-N-4L, used in Mahindra Scorpio); Sam's Mahindra Museum, “Borg-Warner 45-55 Transfer Box” (lists Thar 2020 and Scorpio-N among applications). https://www.transmissiondigest.com/identifying-borgwarner-transfer-cases ; https://mahindramuseum.in/2022/03/30/borg-warner-transfer-box
- **[S45]** CarWale, “Mahindra Scorpio-N Z8L diesel automatic First Drive Review,” 29 Jun 2022 (2,070 kg as tested; 172 hp/400 Nm; engine/gearbox description). https://www.carwale.com/mahindra-cars/scorpio/expert-reviews/mahindra-scorpion-z8l-diesel-automatic-first-drive-review
- **[S46]** CAR Magazine (South Africa), “Road Test: Mahindra Scorpio-N 2.2D Z8L 4XPlor,” 30 Mar 2024 (kerb 2,120 kg; 0–100 km/h 11.69 s). https://www.carmag.co.za/magazine-issues/road-test-mahindra-scorpio-n-2-2d-z8l-4xplor
- **[S47]** 91Wheels, “Mahindra Scorpio N Specifications 2026” (turning radius 5.4 m; kerb 1,885 kg; GC 187 mm; approach/departure/breakover). https://www.91wheels.com/cars/mahindra/scorpio/specifications
- **[S48]** Team-BHP, “Mahindra Scorpio-N Review,” 30 Jun 2022 (diesel AT revs to ~4,700 rpm in manual mode; EPS dual-pinion; dimensions/variants). https://www.team-bhp.com/forum/official-new-car-reviews/253687-mahindra-scorpio-n-review.html
- **[S49]** Livemint, “Mahindra announces price hike on Scorpio-N, Thar and XUV700,” 20 Jan 2024 (Scorpio-N ₹13.60–24.54 lakh); Cartoq/V3Cars, ARAI mileage figures 2024 (diesel MT/AT 15.42 km/l, petrol 12.70/12.12 km/l); Autocar India Scorpio-N specifications page (2026, ₹13.69–25.49 lakh; 187 mm GC, 500 mm wading). https://www.livemint.com/auto-news/mahindra-announces-price-hike-on-scorpio-n-thar-and-xuv700-check-new-variant-wise-prices-11705730084310.html ; https://www.cartoq.com/car-news/2024-mahindra-scorpio-n-mileage-revealed-petrol-diesel-arai-figures/ ; https://www.autocarindia.com/cars/mahindra/scorpio-n/specifications

### Toyota Fortuner
- **[S50]** Toyota Kirloskar Motor, Fortuner brochure/specification sheet (India; 2024–26): 4795 × 1855 × 1835 mm, wheelbase 2745 mm, turning radius 5.8 m, fuel 80 L, 2755 cc DOHC 16V, 150 kW/204 PS (MT) @ 3400 rpm, 420 Nm (MT) @ 1400–3400 rpm, 500 Nm (AT) @ 1600–2800 rpm, 6MT with iMT, 6AT, 265/65 R17 2WD / 265/60 R18 4WD, ventilated disc front and rear, 4WD gross weight 2735 kg. https://www.toyotabharat.com/documents/brochures/fortuner-mmc/combined-specsheet.pdf ; https://s3.ap-southeast-1.amazonaws.com/delen/uploads/afc33dbe-3d0a-48d1-918e-91fb4ec61f75-toyota-fortuner-brochure.pdf
- **[S51]** Toyota (Africa market) Fortuner 2.8 GD-6 brochure/technical sheet (1GD-FTV 2755 cc, 92.0 × 103.6 mm, CR 15.6:1, 130 kW/420 Nm MT; 6MT ratios 4.784/2.423/1.443/1.000/0.826/0.643, R 4.066, final 3.583; 6AT final 3.909); Toyota Great Britain Hilux 2.8 tech spec (Hilux data: 16V DOHC, CR 15.6, 6MT ratios/final). https://toyota.co.tz/wp-content/uploads/2022/07/Fortuner-GD-TTAF-WEB.pdf ; http://www.harrisauto.co.zw/wp-content/uploads/2018/06/Fortuner-Brochure.pdf ; https://media.toyota.co.uk/wp-content/uploads/sites/5/pdf/240528-Hilux-Tech-Specs.pdf
- **[S52]** Toyota VF2A transfer case description (part-time, H2/H4 1.000, L4 2.566, planetary reduction), Toyota Hilux/Fortuner AN150; TRD Motorsports Hilux cross-country spec sheet (transfer High 1, Low 2.566; differential 3.909/4.555; GR-FTV details). https://www.scribd.com/document/412204664/05-AT-A750 ; https://trd-motorsports.jp/competition/spec_crosscountry.html
- **[S53]** Autocar India, “Toyota Fortuner 2.8 Diesel 4x4 MT – specifications” (204 hp @ 3400, 420 Nm @ 1400–3400, 4WD, 265/60 R18, turning radius 5.8 m, GC 225 mm, ladder frame, ventilated discs); Toyota regional Fortuner E-brochure (kerb 2,160–2,220 kg, tracks 1545/1555, GC 279 mm, 0–100/other data). https://www.autocarindia.com/cars/toyota/fortuner/28-diesel-4x4-mt ; https://www.toyota.com.my/content/dam/malaysia/model-brochures/brochures/fortuner/2024/september/Fortuner-E-brochure-2024.pdf
- **[S54]** NDTV Auto, “Toyota Fortuner Prices Increased By Up To Rs 87,000,” 6 May 2026 and “Toyota Innova And Fortuner Get Price Increase By Up To 74,000,” 11 Jan 2026; Autocar India, “Toyota hikes Fortuner prices by up to Rs 87,000,” 6 May 2026 (price tables; 4x4 MT ₹39.35 lakh May 2026; overall ₹34.76–50.46 lakh). https://www.ndtv.com/auto/toyota-fortuner-prices-increased-by-up-to-rs-87-000-heres-what-it-costs-now-11456988 ; https://www.autocarindia.com/car-news/toyota-hikes-fortuner-prices-by-up-to-rs-87000-439644
- **[S55]** CarLelo, “Toyota Fortuner 4X4 Diesel” (kerb weight 2180 kg, ground clearance 225 mm, price ₹39.74 lakh, 6MT); Acko Drive, “Toyota Fortuner Price in India” (2024 price range ₹33.43–51.44 lakh). https://www.carlelo.com/toyota-cars/fortuner/4x4-diesel ; https://www.acko.com/car-guide/fortuner-price-in-india
- **[S56]** Autocar India, “Toyota Fortuner Expert Review (2026)” (ARAI 10.3 petrol, 14.2–14.4 diesel, 14.6 Neo Drive; 0–100 around 11.2 s; AT tested 9.96 s); The Hindu, “Fortune on wheels,” 14 Dec 2016 (2.8 MT 0–100 km/h 11.21 s). https://www.autocarindia.com/cars/toyota/fortuner/expert-reviews ; https://www.thehindu.com/life-and-style/motoring/Fortune-on-wheels/article16805148.ece

---

### Final caveats for the requesting session

1. **Factory-published vs estimated:** Engine displacement, bore/stroke, compression ratio, peak power/torque, dimensions, kerb weight where cited, tyre sizes, brakes, fuel tank, ARAI FE and prices are largely manufacturer-verified. Gear ratios and final drives for Alto, Brezza, Thar (partly), Scorpio-N (mostly) and Creta (reverse/final drive) include substantial engineering estimates; these are explicitly flagged.
2. **Do not treat simulation parameters in §10 as OEM data.** They are recommended calibration inputs designed to reproduce the real cars' broad behaviour. Idle rpm, engine inertia, clutch capacity, boost maps, CdA, C_rr, μ, brake decel and steering angle are estimates unless otherwise stated.
3. **Prices:** The 2024–2026 period includes Indian GST rate changes and multiple price revisions. Use the ranges for relative menu positioning only, and refresh with current dealer quotes before any commercial use.
4. **Variant sensitivity:** Kerb weight, tyres, final drive, ARAI FE and price vary by trim (e.g., Brezza LXi/VXi MT vs ZXi/ZXi+ MT; Creta 16/17/18-inch tyres; Thar AX 16-inch vs LX 18-inch; Scorpio-N 17-inch vs 18-inch; Fortuner 4x2 vs 4x4). The report identifies the representative configurations used for the simulation table.

