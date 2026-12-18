class_name CarData
extends RefCounted
## Indian-market vehicle catalog (original fictional brands, real segment engineering).
##
## All eight vehicles are inspired by Indian-market cars and carry mechanically
## researched specifications (see docs/vehicle_specs_research.md). Curves and some
## transmission/clutch figures are calibrated engineering estimates where factory
## data is not published.
##
## Drivetrain keys:
##  - torque: full-load engine torque curve [[rpm, Nm], ...]
##  - friction: [f0, f1] Nm, closed-throttle mechanical friction = f0 + f1*rpm
##  - idle_assist: idle governor / launch assist torque budget (fraction of peak torque)
##  - turbo: optional dictionary {threshold, full, authority, lag_up, lag_down}
##  - clutch_mult: max clutch torque = peak torque * clutch_mult
##  - bite / bite_width: clutch pedal (0 released .. 1 pressed) friction zone.
##    All cars use a wide progressive zone (0.50 +/- 0.20 -> pedal 0.70..0.30)
##    so analog LT release gives a generous, smooth slip window.
##  - efficiency: drivetrain efficiency
##  - fourwd: optional {low, modes} for selectable 4x4 (base drive is RWD)
##
## Chassis keys:
##  - sus: spring/damper/ARB rates per corner, travel, ride height
##  - brake_g, brake_bias, handbrake_torque, steering lock, tyres, mu, cda.

const SPECS := [
	{
		"id": "aro_k10",
		"name": "Aro K10",
		"brand": "Aro Motors",
		"model_ref": "Maruti Suzuki Alto K10",
		"segment": "Entry Hatchback",
		"blurb": "Light three-cylinder city hatch. Short gearing, light steering and a gentle clutch, but very little torque to spare. Learn clutch control here.",
		"price": "Rs 4.2 - 6.0 lakh",
		"model": "aro_k10",
		"drive": "FWD", "cyl": 3, "diesel": false, "style": "hatch",
		"color": Color("c9d0d5"),
		"paints": [["Silky Silver", Color("c9d0d5")], ["Fire Red", Color("b3202a")], ["Speedy Blue", Color("2c5d9e")], ["Granite Grey", Color("5b6168")], ["Pearl White", Color("e9ecec")]],
		"mass": 715.0, "payload": 350.0, "weight_front": 0.62, "cg_height": 0.52, "wheelbase": 2.38,
		"length": 3.53, "width": 1.49, "height": 1.52, "track": 1.292, "track_front": 1.295, "track_rear": 1.290,
		"ground_clearance": 0.160,
		"displacement_cc": 998, "aspiration": "Naturally aspirated",
		"idle": 850.0, "redline": 6250.0, "limiter": 6400.0, "stall": 430.0, "inertia": 0.09, "idle_assist": 0.07,
		"friction": [2.6, 0.0055], "throttle_tau": 0.055, "accessories": 1.0, "ac_torque": 1.1,
		"torque": [[0, 0], [500, 30], [850, 46], [1200, 58], [2000, 75], [3400, 90], [4500, 88], [5600, 86], [6250, 72], [6900, 40]],
		"gears": [3.545, 1.905, 1.28, 0.914, 0.757], "reverse": 3.272, "final": 4.389,
		"bite": 0.50, "bite_width": 0.40, "clutch_mult": 1.65, "efficiency": 0.905,
		"sus": {"spring_f": 12800.0, "spring_r": 7100.0, "damp_f": 1050.0, "damp_r": 850.0, "travel_f": 0.13, "travel_r": 0.12, "arb_f": 5000.0, "arb_r": 2500.0},
		"wheel_radius": 0.273, "tyre_width": 155, "wheel_inertia": 0.72, "mu": 0.90,
		"cda": 0.62, "brake_g": 0.90, "brake_bias": 0.66, "handbrake_g": 0.30,
		"max_steer": 0.62, "steer_ratio": 15.0,
		"tyre_size": "155/70 R13",
		"tank": 27.0, "fuel_economy": 22.0,
	},
	{
		"id": "saffron_120",
		"name": "Tarus 1.2",
		"brand": "Tarus Automobiles",
		"model_ref": "Maruti Suzuki Swift",
		"segment": "Sporty Hatchback",
		"blurb": "Peppy three-cylinder hatch with a slick five-speed. Revvy and eager, with a light clutch that rewards clean launches and late downshifts.",
		"price": "Rs 6.5 - 9.6 lakh",
		"model": "saffron_120",
		"drive": "FWD", "cyl": 3, "diesel": false, "style": "hatch",
		"color": Color("b71c25"),
		"paints": [["Sizzling Red", Color("b71c25")], ["Pearl White", Color("e8ebee")], ["Splendid Silver", Color("c4c8cc")], ["Magma Grey", Color("4b4e55")], ["Novel Orange", Color("d55a1d")]],
		"mass": 1015.0, "payload": 420.0, "weight_front": 0.61, "cg_height": 0.52, "wheelbase": 2.45,
		"length": 3.86, "width": 1.735, "height": 1.52, "track": 1.523, "track_front": 1.525, "track_rear": 1.520,
		"ground_clearance": 0.163,
		"displacement_cc": 1197, "aspiration": "Naturally aspirated",
		"idle": 850.0, "redline": 6500.0, "limiter": 6650.0, "stall": 430.0, "inertia": 0.10, "idle_assist": 0.08,
		"friction": [3.0, 0.0060], "throttle_tau": 0.05, "accessories": 1.2, "ac_torque": 1.2,
		"torque": [[0, 0], [500, 40], [900, 62], [1200, 76], [2000, 92], [3200, 104], [4300, 112], [5200, 108], [5700, 101], [6300, 86], [7100, 45]],
		"gears": [3.545, 1.905, 1.28, 0.914, 0.757], "reverse": 3.272, "final": 4.20,
		"bite": 0.50, "bite_width": 0.40, "clutch_mult": 1.6, "efficiency": 0.90,
		"sus": {"spring_f": 17800.0, "spring_r": 10200.0, "damp_f": 1400.0, "damp_r": 1080.0, "travel_f": 0.14, "travel_r": 0.13, "arb_f": 9000.0, "arb_r": 4500.0},
		"wheel_radius": 0.311, "tyre_width": 185, "wheel_inertia": 1.0, "mu": 1.00,
		"cda": 0.65, "brake_g": 1.02, "brake_bias": 0.66, "handbrake_g": 0.32,
		"max_steer": 0.58, "steer_ratio": 14.8,
		"tyre_size": "185/65 R15",
		"tank": 37.0, "fuel_economy": 21.0,
	},
	{
		"id": "vega_120",
		"name": "Vega 1.2",
		"brand": "Vayu Motors",
		"model_ref": "Hyundai i20",
		"segment": "Premium Hatchback",
		"blurb": "Premium four-cylinder city car. Smooth, quiet and refined with a broad midrange, a slick five-speed and a comfortable ride.",
		"price": "Rs 7.2 - 11.2 lakh",
		"model": "vega_120",
		"drive": "FWD", "cyl": 4, "diesel": false, "style": "hatch",
		"color": Color("24506e"),
		"paints": [["Starry Night", Color("1c2a3c")], ["Atlas White", Color("eef0f0")], ["Fiery Red", Color("a51d24")], ["Titan Grey", Color("5a6068")], ["Deep Teal", Color("24506e")]],
		"mass": 1050.0, "payload": 430.0, "weight_front": 0.61, "cg_height": 0.51, "wheelbase": 2.58,
		"length": 3.995, "width": 1.775, "height": 1.505, "track": 1.545, "track_front": 1.544, "track_rear": 1.546,
		"ground_clearance": 0.150,
		"displacement_cc": 1197, "aspiration": "Naturally aspirated",
		"idle": 800.0, "redline": 6500.0, "limiter": 6650.0, "stall": 430.0, "inertia": 0.105, "idle_assist": 0.085,
		"friction": [3.0, 0.0060], "throttle_tau": 0.06, "accessories": 1.2, "ac_torque": 1.3,
		"torque": [[0, 0], [500, 42], [900, 64], [1200, 78], [2000, 94], [3100, 106], [4200, 114.7], [5200, 111], [6000, 103], [6500, 90], [7300, 48]],
		"gears": [3.545, 1.905, 1.217, 0.918, 0.756], "reverse": 3.636, "final": 4.056,
		"bite": 0.50, "bite_width": 0.40, "clutch_mult": 1.6, "efficiency": 0.90,
		"sus": {"spring_f": 18400.0, "spring_r": 10500.0, "damp_f": 1500.0, "damp_r": 1150.0, "travel_f": 0.14, "travel_r": 0.13, "arb_f": 10000.0, "arb_r": 5000.0},
		"wheel_radius": 0.310, "tyre_width": 195, "wheel_inertia": 1.05, "mu": 1.00,
		"cda": 0.67, "brake_g": 1.02, "brake_bias": 0.66, "handbrake_g": 0.32,
		"max_steer": 0.57, "steer_ratio": 14.5,
		"tyre_size": "195/55 R16",
		"tank": 37.0, "fuel_economy": 19.0,
	},
	{
		"id": "breeze_150",
		"name": "Breeze 1.5",
		"brand": "Aro Motors",
		"model_ref": "Maruti Suzuki Brezza",
		"segment": "Compact SUV",
		"blurb": "Boxy compact SUV with a strong 1.5 petrol, high ground clearance and a tall seating position. Five gears, front-wheel drive.",
		"price": "Rs 8.4 - 12.6 lakh",
		"model": "breeze_150",
		"drive": "FWD", "cyl": 4, "diesel": false, "style": "suv",
		"color": Color("2e4f7a"),
		"paints": [["Exuberant Blue", Color("2e4f7a")], ["Pearl White", Color("eef0ee")], ["Sizzling Red", Color("a9222b")], ["Magma Grey", Color("595c61")], ["Brave Khaki", Color("8d8163")]],
		"mass": 1160.0, "payload": 450.0, "weight_front": 0.60, "cg_height": 0.58, "wheelbase": 2.50,
		"length": 3.995, "width": 1.79, "height": 1.685, "track": 1.54, "track_front": 1.540, "track_rear": 1.540,
		"ground_clearance": 0.198,
		"displacement_cc": 1462, "aspiration": "Naturally aspirated",
		"idle": 800.0, "redline": 6500.0, "limiter": 6650.0, "stall": 440.0, "inertia": 0.14, "idle_assist": 0.085,
		"friction": [4.0, 0.0070], "throttle_tau": 0.065, "accessories": 1.4, "ac_torque": 1.5,
		"torque": [[0, 0], [500, 44], [800, 65], [1200, 87], [2000, 112], [3100, 128], [4400, 136.8], [5300, 131], [6000, 120.6], [6500, 103], [7300, 50]],
		"gears": [3.545, 1.904, 1.28, 0.966, 0.757], "reverse": 3.272, "final": 4.353,
		"bite": 0.50, "bite_width": 0.40, "clutch_mult": 1.62, "efficiency": 0.90,
		"sus": {"spring_f": 20100.0, "spring_r": 12000.0, "damp_f": 1600.0, "damp_r": 1250.0, "travel_f": 0.16, "travel_r": 0.15, "arb_f": 11000.0, "arb_r": 5500.0},
		"wheel_radius": 0.332, "tyre_width": 215, "wheel_inertia": 1.25, "mu": 1.00,
		"cda": 0.74, "brake_g": 1.03, "brake_bias": 0.65, "handbrake_g": 0.33,
		"max_steer": 0.58, "steer_ratio": 15.2,
		"tyre_size": "215/60 R16",
		"tank": 48.0, "fuel_economy": 18.0,
	},
	{
		"id": "terra_150d",
		"name": "Terra 1.5D",
		"brand": "Vayu Motors",
		"model_ref": "Hyundai Creta 1.5 CRDi",
		"segment": "Diesel SUV",
		"blurb": "Comfortable six-speed diesel SUV. Strong mid-range surge once the turbo spools, long-legged highway cruiser, front-wheel drive.",
		"price": "Rs 12.5 - 19.5 lakh",
		"model": "terra_150d",
		"drive": "FWD", "cyl": 4, "diesel": true, "style": "suv", "turbo": {"threshold": 1350.0, "full": 1800.0, "authority": 0.36, "lag_up": 0.75, "lag_down": 0.22},
		"color": Color("d9dcde"),
		"paints": [["Atlas White", Color("e6e9ea")], ["Titan Grey", Color("5c6269")], ["Fiery Red", Color("9e2028")], ["Abyss Black", Color("17191d")], ["Deep Forest", Color("2b4a3a")]],
		"mass": 1420.0, "payload": 500.0, "weight_front": 0.61, "cg_height": 0.59, "wheelbase": 2.61,
		"length": 4.335, "width": 1.79, "height": 1.635, "track": 1.565, "track_front": 1.560, "track_rear": 1.570,
		"ground_clearance": 0.190,
		"displacement_cc": 1493, "aspiration": "Turbocharged diesel",
		"idle": 780.0, "redline": 4500.0, "limiter": 4650.0, "stall": 400.0, "inertia": 0.30, "idle_assist": 0.20,
		"friction": [8.0, 0.0120], "throttle_tau": 0.09, "accessories": 1.8, "ac_torque": 1.8,
		"torque": [[0, 0], [500, 95], [750, 130], [1000, 165], [1500, 215], [2000, 240], [2500, 250], [2750, 250], [3200, 238], [4000, 204], [4600, 160], [5200, 70]],
		"gears": [3.769, 2.036, 1.292, 0.909, 0.737, 0.600], "reverse": 3.636, "final": 3.583,
		"bite": 0.50, "bite_width": 0.40, "clutch_mult": 1.55, "efficiency": 0.89,
		"sus": {"spring_f": 25000.0, "spring_r": 14300.0, "damp_f": 1900.0, "damp_r": 1450.0, "travel_f": 0.17, "travel_r": 0.16, "arb_f": 14000.0, "arb_r": 7000.0},
		"wheel_radius": 0.345, "tyre_width": 215, "wheel_inertia": 1.35, "mu": 1.02,
		"cda": 0.75, "brake_g": 1.05, "brake_bias": 0.65, "handbrake_g": 0.33,
		"max_steer": 0.57, "steer_ratio": 15.0,
		"tyre_size": "215/60 R17",
		"tank": 50.0, "fuel_economy": 19.0,
	},
	{
		"id": "dune_220d",
		"name": "Dune 2.2D 4x4",
		"brand": "Aro Motors",
		"model_ref": "Mahindra Thar 2.2 mHawk",
		"segment": "Off-Roader 4x4",
		"blurb": "Ladder-frame off-roader with a torquey mHawk diesel, six-speed manual and selectable 2H / 4H / 4L. Heavy flywheel lets it crawl at idle; tall body rolls on the road.",
		"price": "Rs 11.5 - 17.5 lakh",
		"model": "dune_220d",
		"drive": "RWD", "fourwd": {"low": 2.48, "modes": ["2H", "4H", "4L"]}, "cyl": 4, "diesel": true, "style": "suv",
		"turbo": {"threshold": 1350.0, "full": 1800.0, "authority": 0.30, "lag_up": 0.9, "lag_down": 0.25},
		"color": Color("3f5642"),
		"paints": [["Deep Green", Color("3f5642")], ["Napoli Black", Color("1a1c1e")], ["Red Rage", Color("8f1f22")], ["Desert Soil", Color("b39a74")], ["Pearl White", Color("eceeed")]],
		"mass": 1830.0, "payload": 450.0, "weight_front": 0.55, "cg_height": 0.72, "wheelbase": 2.45,
		"length": 3.985, "width": 1.855, "height": 1.844, "track": 1.57, "track_front": 1.570, "track_rear": 1.570,
		"ground_clearance": 0.226,
		"displacement_cc": 2184, "aspiration": "Turbocharged diesel",
		"idle": 780.0, "redline": 4300.0, "limiter": 4450.0, "stall": 400.0, "inertia": 0.37, "idle_assist": 0.24,
		"friction": [8.0, 0.0120], "throttle_tau": 0.095, "accessories": 1.8, "ac_torque": 1.9,
		"torque": [[0, 0], [500, 90], [780, 135], [1050, 180], [1300, 225], [1600, 290], [2000, 300], [2800, 300], [3300, 276], [3750, 244], [4300, 185], [4900, 70]],
		"gears": [4.15, 2.36, 1.53, 1.15, 1.0, 0.79], "reverse": 3.84, "final": 4.30,
		"bite": 0.50, "bite_width": 0.40, "clutch_mult": 1.60, "efficiency": 0.88,
		"sus": {"spring_f": 29000.0, "spring_r": 21300.0, "damp_f": 2200.0, "damp_r": 1900.0, "travel_f": 0.20, "travel_r": 0.20, "arb_f": 12000.0, "arb_r": 8000.0},
		"wheel_radius": 0.394, "tyre_width": 255, "wheel_inertia": 1.7, "mu": 0.92,
		"cda": 1.15, "brake_g": 0.92, "brake_bias": 0.64, "handbrake_g": 0.36,
		"max_steer": 0.60, "steer_ratio": 16.0,
		"tyre_size": "255/65 R18",
		"tank": 57.0, "fuel_economy": 15.0,
	},
	{
		"id": "scorpio_220d",
		"name": "Kalinga 2.2D",
		"brand": "Kalinga Motors",
		"model_ref": "Mahindra Scorpio-N 2.2 mHawk",
		"segment": "Body-on-Frame SUV",
		"blurb": "Big seven-seat ladder-frame SUV. 400 Nm from the mHawk diesel, a long-throw six-speed and optional 4x4. Heavy, tall and torquey with a firm ride.",
		"price": "Rs 13.6 - 24.5 lakh",
		"model": "scorpio_220d",
		"drive": "RWD", "fourwd": {"low": 2.72, "modes": ["2H", "4H", "4L"]}, "cyl": 4, "diesel": true, "style": "suv",
		"turbo": {"threshold": 1450.0, "full": 1900.0, "authority": 0.32, "lag_up": 1.0, "lag_down": 0.28},
		"color": Color("1b1f24"),
		"paints": [["Napoli Black", Color("1b1f24")], ["Deep Forest", Color("24412f")], ["Silver", Color("b9bfc4")], ["Royal Gold", Color("9a8252")], ["Red Rage", Color("8b1c22")]],
		"mass": 2040.0, "payload": 600.0, "weight_front": 0.54, "cg_height": 0.70, "wheelbase": 2.75,
		"length": 4.662, "width": 1.917, "height": 1.857, "track": 1.57, "track_front": 1.570, "track_rear": 1.570,
		"ground_clearance": 0.187,
		"displacement_cc": 2184, "aspiration": "Turbocharged diesel",
		"idle": 750.0, "redline": 4300.0, "limiter": 4450.0, "stall": 390.0, "inertia": 0.40, "idle_assist": 0.22,
		"friction": [9.0, 0.0130], "throttle_tau": 0.095, "accessories": 2.0, "ac_torque": 2.0,
		"torque": [[0, 0], [500, 110], [800, 170], [1100, 230], [1400, 290], [1750, 370], [2000, 400], [3000, 400], [3500, 352], [4000, 290], [4500, 190], [5000, 80]],
		"gears": [4.739, 2.634, 1.723, 1.237, 1.0, 0.815], "reverse": 3.84, "final": 3.538,
		"bite": 0.50, "bite_width": 0.40, "clutch_mult": 1.55, "efficiency": 0.88,
		"sus": {"spring_f": 31800.0, "spring_r": 24200.0, "damp_f": 2400.0, "damp_r": 2100.0, "travel_f": 0.20, "travel_r": 0.19, "arb_f": 16000.0, "arb_r": 9000.0},
		"wheel_radius": 0.372, "tyre_width": 255, "wheel_inertia": 1.85, "mu": 0.98,
		"cda": 0.83, "brake_g": 0.95, "brake_bias": 0.64, "handbrake_g": 0.35,
		"max_steer": 0.58, "steer_ratio": 16.0,
		"tyre_size": "255/60 R18",
		"tank": 57.0, "fuel_economy": 14.0,
	},
	{
		"id": "fortuner_280d",
		"name": "Sahyadri 2.8D 4x4",
		"brand": "Sahyadri Motors",
		"model_ref": "Toyota Fortuner 2.8 GD",
		"segment": "Full-Size Premium SUV",
		"blurb": "Flagship seven-seat 4x4. 2.8-litre turbo diesel with 420 Nm, six-speed manual and dual-range 4WD. Massive, planted and unstoppable on any road.",
		"price": "Rs 33.4 - 51.4 lakh",
		"model": "fortuner_280d",
		"drive": "RWD", "fourwd": {"low": 2.56, "modes": ["2H", "4H", "4L"]}, "cyl": 4, "diesel": true, "style": "suv",
		"turbo": {"threshold": 1400.0, "full": 1700.0, "authority": 0.30, "lag_up": 0.9, "lag_down": 0.25},
		"color": Color("e8eaea"),
		"paints": [["Super White", Color("e8eaea")], ["Attitude Black", Color("15171a")], ["Silver Metallic", Color("b6bbc0")], ["Phantom Brown", Color("4a382d")], ["Bronze", Color("7a5f43")]],
		"mass": 2280.0, "payload": 650.0, "weight_front": 0.53, "cg_height": 0.68, "wheelbase": 2.745,
		"length": 4.795, "width": 1.855, "height": 1.835, "track": 1.555, "track_front": 1.555, "track_rear": 1.555,
		"ground_clearance": 0.220,
		"displacement_cc": 2755, "aspiration": "Turbocharged diesel",
		"idle": 750.0, "redline": 4500.0, "limiter": 4650.0, "stall": 390.0, "inertia": 0.42, "idle_assist": 0.22,
		"friction": [9.0, 0.0130], "throttle_tau": 0.09, "accessories": 2.0, "ac_torque": 2.2,
		"torque": [[0, 0], [500, 130], [800, 200], [1100, 270], [1400, 340], [1600, 405], [2000, 420], [2600, 420], [3000, 418], [3400, 421], [3600, 390], [3800, 340], [4300, 260], [4800, 170], [5200, 80]],
		"gears": [3.83, 2.062, 1.436, 1.0, 0.838, 0.716], "reverse": 3.83, "final": 3.909,
		"bite": 0.50, "bite_width": 0.40, "clutch_mult": 1.55, "efficiency": 0.87,
		"sus": {"spring_f": 34900.0, "spring_r": 27700.0, "damp_f": 2600.0, "damp_r": 2350.0, "travel_f": 0.20, "travel_r": 0.19, "arb_f": 18000.0, "arb_r": 10000.0},
		"wheel_radius": 0.388, "tyre_width": 265, "wheel_inertia": 2.0, "mu": 1.00,
		"cda": 0.84, "brake_g": 0.95, "brake_bias": 0.64, "handbrake_g": 0.35,
		"max_steer": 0.58, "steer_ratio": 16.2,
		"tyre_size": "265/60 R18",
		"tank": 80.0, "fuel_economy": 14.0,
	},
]


static func all() -> Array:
	var out := []
	for s in SPECS:
		var c: Dictionary = s.duplicate(true)
		_normalize(c)
		out.append(c)
	return out


static func by_id(id: String) -> Dictionary:
	for s in all():
		if s["id"] == id:
			return s
	return {}


static func _normalize(c: Dictionary) -> void:
	# Derived compatibility and physics values.
	if not c.has("track_front"):
		c["track_front"] = c["track"]
	if not c.has("track_rear"):
		c["track_rear"] = c["track"]
	if not c.has("limiter"):
		c["limiter"] = float(c["redline"]) + 150.0
	if not c.has("payload"):
		c["payload"] = float(c["mass"]) * 0.4
	# Legacy keys used by the old single-axle drivetrain.
	c["clutch_mult"] = c["clutch_mult"]
	var peak := 0.0
	for p in c["torque"]:
		peak = maxf(peak, float(p[1]))
	c["peak_torque"] = peak
	var peak_kw := 0.0
	for p in c["torque"]:
		if float(p[0]) <= float(c["redline"]) and float(p[0]) >= 1000.0:
			peak_kw = maxf(peak_kw, float(p[1]) * float(p[0]) / 9549.0)
	c["peak_kw"] = peak_kw
	c["peak_ps"] = peak_kw * 1.3596
	if not c.has("paints"):
		c["paints"] = [["Standard", c["color"]]]


## Peak power (kW) and torque (Nm) helper for UI.
static func spec_summary(c: Dictionary) -> Dictionary:
	return {"kw": c["peak_kw"], "ps": c["peak_ps"], "nm": c["peak_torque"]}
