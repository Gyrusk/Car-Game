#!/usr/bin/env python3
"""Vehicle asset pipeline for the Indian driving simulator.

Takes the CC BY 4.0 "Free Realistic Car 3D Models" by Vinish.Dev
(https://vinish.dev/free-3d-models/realistic-cars, GLBs served from
https://models.vinish.dev/realistic-cars/<name>.glb), converts the LHD
(left-hand-drive) models to RHD (right-hand-drive) Indian cars, bakes Indian
HSRP-style registration plates into them, writes the playable and traffic GLBs
plus manifests, renders standalone Indian plate PNGs and produces the credits
snippet.

What it does (re-runnable, no external glTF library required):

  1. Source cache / download:
       `.work/vinish_cars/<name>.glb` and `.work/vehicle_assets/src/<name>.glb`
       are used as cache; missing models are downloaded into
       `.work/vehicle_assets/src/`.

  2. Optional accessory removal (source/LHD coordinates, per connected
     component inside each primitive, before mirroring):
       - boxy-off-roader -> `dune_220d`: removes roof rack, rooftop cargo box
         and LED light bar (every component that sits entirely above the roof
         line, y >= 1.895 and z <= 0.60) plus the rear ladder.
       - boxy-off-roader -> `breeze_150`: removes only the rear ladder.

  3. RHD conversion by mirroring across the YZ plane (no negative scale):
       - POSITION.x  -> -x            NORMAL.x -> -x
       - TANGENT     -> (-x, y, z, -w)
       - triangle winding reversed (index 2 <-> 3 of every triangle; also
         handles non-indexed primitives by swapping vertices across every
         attribute stream)
       - node translation.x -> -x, node rotation (x,y,z,w) -> (x,-y,-z,w)
         (conjugation by the X axis automorphism; rotation about X is
         unchanged, rotations about Y/Z are negated), node matrix -> M A M
       - `Wheel_FL` <-> `Wheel_FR` and `Wheel_RL` <-> `Wheel_RR` node names
         are swapped so that, with the nose facing +Z, left is +X and right is
         -X (the steering wheel ends up at -X = right-hand drive).
       - the 180-degree Y flip of the left wheels is baked into separate
         YZ-mirrored left-wheel meshes (`Wheel_Left` / `Wheel_Front_Left` /
         `Wheel_Rear_Left`), so all four wheel nodes have identity rotation,
         the rim face points outboard on both sides and every wheel spins the
         same way about +X.
       - UVs of the `Screens` primitive are mirrored (u -> 1-u) so dashboard
         text stays readable; `Plate` UVs are rebuilt from scratch.

  4. Indian licence plates:
       - `render_indian_plate()` draws HSRP-inspired plates with PIL: blue
         "IND" strip + Ashoka Chakra, embossed bold condensed text (Bahnschrift
         when present, Arial Bold fallback), snap-lock rivets, laser PIN.
         Kinds: `private` (white, black text), `commercial` (yellow, black
         text), `ev` (green, white text).
       - a front+rear atlas is baked into every GLB (`Plate` material texture)
         and the `Plate` primitive UVs are recomputed so the text reads
         left-to-right for a viewer standing in front of the front plate and
         behind the rear plate (planar projection on the real, possibly slanted,
         plate quads).

  5. Outputs:
       - assets/vehicles/<id>.glb + assets/vehicles/manifest.json
       - assets/traffic_vehicles/<id>.glb + assets/traffic_vehicles/manifest.json
       - assets/plates/<plate>.png + assets/plates/index.json
       - .work/credits_vehicles.md (snippet for CREDITS.md)
       - .work/vehicle_assets/build_report.json (validation details)
       - .work/vehicle_assets/plate_atlases/<id>.png (atlas previews)

Coordinate conventions (glTF 2.0 right-handed, +Y up):
  - Source models face +Z (nose, headlights, steering wheel at +Z; tail lights
    at -Z) and are LHD (steering wheel at +X = car's left side).
  - Godot 4's glTF importer keeps glTF axes 1:1 (no swap, no rotation, no
    mirror): glTF +X/+Y/+Z map to Godot +X/+Y/+Z.  Therefore after import the
    car's nose faces +Z in Godot as well (Godot's camera / `look_at` forward is
    -Z, so rotate by PI about Y if -Z forward is required, or simply drive along
    the +Z basis vector).  Left side is +X, right side is -X, steering wheel
    x < 0.

Godot import note (verified with Godot 4.8): the instantiated scene root is a
Node3D named after the vehicle id (glTF scene name), with child `Body`
(MeshInstance3D) holding `Wheel_FL/FR/RL/RR` (MeshInstance3D) and the steering
wheel.  Godot's scene importer treats node names ending in `_Wheel` as a
VehicleWheel3D hint, so by default `Steering_Wheel` imports as `Body/Steering`
(VehicleWheel3D) wrapping `Body/Steering/Steering` (MeshInstance3D), and
`Spare_Wheel` as `Body/Spare` + `Body/Spare/Spare`.  The manifest records both
the glTF paths (`gltf_node_paths`, `steering_wheel.node_path`) and the default
imported paths (`godot.imported_node_paths`, `steering_wheel.godot_node_path`);
setting `nodes/use_name_suffixes=false` in the `.glb.import` disables the
wrapper and keeps `Body/Steering_Wheel` as a plain MeshInstance3D.

Manifest schema (`manifest.json` is a flat object keyed by vehicle id; every
value has the same shape; see `build_manifest_entry`):
  id, category, display_name, note, file, res_path, file_size_bytes,
  file_size_mb, source{name,title,author,license,license_url,url,page,copyright,sha256},
  mirrored, rhd, steering_side, front_gltf, front_godot,
  godot{import_axes, front, left, right, up, driver_side, forward_convention,
        root_node, root_class, body_node, body_class, gltf_node_paths,
        imported_node_paths, wheel_suffix_import_quirk},
  bounds, body_bounds, dimensions, source_bounds, source_body_bounds,
  wheelbase, track_front, track_rear, wheel_radius,
  wheels{Wheel_FL..}{node, node_path, godot_node_path, mesh, axle, side,
        translation, rotation_quat_xyzw, center, radius, width, local_bounds,
        bounds, triangles},
  wheel_order, spare_wheel (optional), steering_wheel{node, node_path,
        godot_node_path, godot_mesh_node_path, translation, rotation_quat_xyzw,
        center, bounds, local_bounds, diameter, x, side, ...},
  paint_materials, paint_colors, paint_clearcoat, glass_materials, glass_alpha,
  emissive_lamp_materials, emissive_materials, lamp_materials, materials,
  material_count, license_plate{material, mesh, primitive_index, triangles,
        back_material, back_primitive_index, back_triangles, texture_image,
        atlas_px, atlas_cells_uv, front{present, center, width, height, aspect,
        normal, triangles, bounds, uv_upright, uv_rect, atlas_cell},
        rear{...}, text, kind, front_text, rear_text, standalone_png,
        standalone_png_path},
  triangles{total, by_node, by_mesh}, mesh_count, primitive_count, image_count,
  extensions_used, modifications, accessory_removal, checks.

`triangles.total` / `by_node` count rendered triangles (the left and right
wheel meshes are separate, so all four wheels are counted); `by_mesh` lists
the unique meshes stored in the GLB.  `bounds` are world-space AABBs in final
RHD/glTF=Godot coordinates; `source_bounds` are the LHD source AABBs.

Usage:
  python tools/prepare_vehicles.py                 # full build + validate
  python tools/prepare_vehicles.py --plates-only   # only assets/plates
  python tools/prepare_vehicles.py --validate      # re-validate existing GLBs
  python tools/prepare_vehicles.py --only aro_k10  # rebuild a subset, keep
                                                   # manifests complete
  python tools/prepare_vehicles.py --skip-traffic  # playable cars only
  python tools/prepare_vehicles.py --force-download
"""

from __future__ import annotations

import argparse
import copy
import hashlib
import io
import json
import math
import struct
import sys
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

# ---------------------------------------------------------------------------
# Paths & constants
# ---------------------------------------------------------------------------

ROOT = Path(__file__).resolve().parents[1]
WORK_DIR = ROOT / ".work" / "vehicle_assets"
SRC_DOWNLOAD_DIR = WORK_DIR / "src"
SRC_CACHE_DIRS = [ROOT / ".work" / "vinish_cars", SRC_DOWNLOAD_DIR]
PLAYABLE_DIR = ROOT / "assets" / "vehicles"
TRAFFIC_DIR = ROOT / "assets" / "traffic_vehicles"
PLATES_DIR = ROOT / "assets" / "plates"
ATLAS_DIR = WORK_DIR / "plate_atlases"
REPORT_PATH = WORK_DIR / "build_report.json"
CREDITS_PATH = ROOT / ".work" / "credits_vehicles.md"

SRC_AUTHOR = "Vinish.Dev"
SRC_LICENSE = "CC BY 4.0, Vinish.Dev"
SRC_LICENSE_URL = "https://creativecommons.org/licenses/by/4.0/"
SRC_PAGE = "https://vinish.dev/free-3d-models/realistic-cars"
SRC_URL_TEMPLATE = "https://models.vinish.dev/realistic-cars/{name}.glb"

# ---------------------------------------------------------------------------
# Vehicle catalogue
# ---------------------------------------------------------------------------
# remove_accessories: None | "ladder" | "roof_rack_ladder_lightbar"
# (predicates below in ACCESSORY_RULES, evaluated in source/LHD coordinates).

PLAYABLE_VEHICLES = [
    dict(id="aro_k10", source="retro-city-car", title="Retro City Car",
         display_name="Aro K10 1.0 MT", plate="KA 03 MG 2417", plate_kind="private",
         remove_accessories=None,
         note="Alto K10-inspired tiny hatch."),
    dict(id="saffron_120", source="hot-hatchback", title="Hot Hatchback",
         display_name="Saffron 120", plate="KA 01 AB 1234", plate_kind="private",
         remove_accessories=None,
         note="Swift-inspired sporty hatch."),
    dict(id="vega_120", source="electric-fastback", title="Electric Fastback",
         display_name="Vega 120 EV", plate="KA 05 Z 9876", plate_kind="private",
         remove_accessories=None,
         note="Premium electric hatch/fastback; intended to be scaled down at runtime."),
    dict(id="breeze_150", source="boxy-off-roader", title="Boxy Off-Roader",
         display_name="Breeze 1.5 MT", plate="KA 51 MM 4421", plate_kind="private",
         remove_accessories="ladder",
         note="Brezza-inspired compact SUV; rear ladder removed, roof rack/light bar kept."),
    dict(id="terra_150d", source="luxury-suv", title="Luxury SUV",
         display_name="Terra 1.5 Diesel", plate="KA 09 E 7788", plate_kind="private",
         remove_accessories=None,
         note="Full-size SUV."),
    dict(id="dune_220d", source="boxy-off-roader", title="Boxy Off-Roader",
         display_name="Dune 2.2 Diesel 6MT", plate="KA 02 N 1200", plate_kind="private",
         remove_accessories="roof_rack_ladder_lightbar",
         note="Thar-inspired off-roader; roof rack, cargo box, LED light bar and rear ladder removed."),
    dict(id="scorpio_220d", source="boxy-off-roader", title="Boxy Off-Roader",
         display_name="Scorpio 2.2 Diesel", plate="KA 41 6620", plate_kind="private",
         remove_accessories=None,
         note="Boxy off-roader with full roof rack / light bar / ladder / spare wheel."),
    dict(id="fortuner_280d", source="luxury-suv", title="Luxury SUV",
         display_name="Fortuner 2.8 Diesel", plate="KA 19 CC 1900", plate_kind="private",
         remove_accessories=None,
         note="Full-size SUV (second luxury-suv copy)."),
]

TRAFFIC_VEHICLES = [
    dict(id="exec_sedan", source="executive-sedan", title="Executive Sedan",
         display_name="Executive Sedan", plate="KA 01 MN 5520", plate_kind="private",
         remove_accessories=None, note="NPC traffic sedan."),
    dict(id="sport_sedan", source="sport-sedan", title="Sport Sedan",
         display_name="Sport Sedan Taxi", plate="KA 53 AC 4521", plate_kind="commercial",
         remove_accessories=None, note="NPC taxi with yellow commercial plate."),
    dict(id="grand_tourer", source="grand-tourer", title="Grand Tourer",
         display_name="Grand Tourer", plate="KA 01 GT 7788", plate_kind="private",
         remove_accessories=None, note="NPC traffic coupe."),
    dict(id="limo", source="luxury-limousine", title="Luxury Limousine",
         display_name="Luxury Limousine", plate="KA 01 LM 0007", plate_kind="private",
         remove_accessories=None, note="NPC traffic limousine."),
    dict(id="muscle", source="muscle-coupe", title="Muscle Coupe",
         display_name="Muscle Coupe", plate="KA 03 MX 1969", plate_kind="private",
         remove_accessories=None, note="NPC traffic muscle coupe."),
    dict(id="supercar", source="mid-engine-supercar", title="Mid-Engine Supercar",
         display_name="Mid-Engine Supercar", plate="KA 02 SP 0088", plate_kind="private",
         remove_accessories=None, note="NPC traffic supercar (rear plate only, as authored)."),
    dict(id="classic_coupe", source="rear-engine-sports-coupe", title="Rear-Engine Sports Coupe",
         display_name="Rear-Engine Sports Coupe", plate="KA 04 CL 1965", plate_kind="private",
         remove_accessories=None, note="NPC traffic classic 911-style coupe (rear plate only, as authored)."),
]

# Standalone plate variants rendered into assets/plates/ in addition to the
# plates used by vehicles above.
EXTRA_CATALOG_PLATES = [
    dict(text="KA 01 AC 4521", kind="commercial", note="Yellow commercial (taxi) plate."),
    dict(text="KA 57 B 8890", kind="commercial", note="Yellow commercial plate, older single-letter series."),
    dict(text="KA 25 C 1200", kind="commercial", note="Yellow commercial plate, older single-letter series."),
    dict(text="KA 05 EV 9876", kind="ev", note="Green private-electric variant of vega_120's mark."),
    dict(text="KA 01 EV 4500", kind="ev", note="Green private-electric plate."),
]

# ---------------------------------------------------------------------------
# GLB / accessor codec
# ---------------------------------------------------------------------------

COMPONENT_DTYPES = {5120: "<i1", 5121: "<u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
TYPE_COUNTS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT2": 4, "MAT3": 9, "MAT4": 16}
GLB_JSON_CHUNK = 0x4E4F534A
GLB_BIN_CHUNK = 0x004E4942
ARRAY_BUFFER = 34962
ELEMENT_ARRAY_BUFFER = 34963


def read_glb(path):
    """Parse a GLB container into (gltf_json_dict, bin_chunk_bytes)."""
    data = Path(path).read_bytes()
    if len(data) < 20:
        raise ValueError(f"{path}: file too small for GLB")
    magic, version, length = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF" or version != 2:
        raise ValueError(f"{path}: not a GLB v2 file")
    off = 12
    gltf = None
    bin_chunk = b""
    while off + 8 <= min(length, len(data)):
        clen, ctype = struct.unpack_from("<II", data, off)
        chunk = data[off + 8: off + 8 + clen]
        off += 8 + clen
        if ctype == GLB_JSON_CHUNK:
            gltf = json.loads(chunk.decode("utf-8"))
        elif ctype == GLB_BIN_CHUNK:
            bin_chunk = bytes(chunk)
    if gltf is None:
        raise ValueError(f"{path}: missing JSON chunk")
    return gltf, bin_chunk


def write_glb(path, gltf, bin_data):
    """Write a single-buffer GLB v2 file (JSON chunk padded with spaces, BIN with zeros)."""
    bin_padded = bytes(bin_data) + b"\x00" * ((4 - len(bin_data) % 4) % 4)
    gltf = dict(gltf)
    gltf["buffers"] = [{"byteLength": len(bin_padded)}]
    js = json.dumps(gltf, separators=(",", ":"), ensure_ascii=True).encode("utf-8")
    js += b" " * ((4 - len(js) % 4) % 4)
    total = 12 + 8 + len(js) + 8 + len(bin_padded)
    blob = (struct.pack("<4sII", b"glTF", 2, total)
            + struct.pack("<II", len(js), GLB_JSON_CHUNK) + js
            + struct.pack("<II", len(bin_padded), GLB_BIN_CHUNK) + bin_padded)
    # Windows: another process (e.g. Godot's importer or a virus scanner) may briefly hold the file.
    import time
    tmp = Path(str(path) + ".tmp")
    last_exc = None
    for attempt in range(8):
        try:
            tmp.write_bytes(blob)
            import os
            os.replace(tmp, path)
            return
        except PermissionError as exc:
            last_exc = exc
            time.sleep(0.25 * (attempt + 1))
    try:
        if tmp.exists():
            tmp.unlink()
    except OSError:
        pass
    raise last_exc


def read_accessor(gltf, bin_data, index):
    """Decode accessor `index` into a numpy array (1-D for SCALAR, (n, k) otherwise)."""
    acc = gltf["accessors"][index]
    if "sparse" in acc:
        raise ValueError("sparse accessors are not supported")
    bv = gltf["bufferViews"][acc["bufferView"]]
    dt = np.dtype(COMPONENT_DTYPES[acc["componentType"]])
    ncomp = TYPE_COUNTS[acc["type"]]
    count = int(acc["count"])
    elem_size = dt.itemsize * ncomp
    stride = int(bv.get("byteStride", elem_size))
    base = int(bv.get("byteOffset", 0)) + int(acc.get("byteOffset", 0))
    if base < 0 or base + stride * max(0, count - 1) + elem_size > len(bin_data):
        raise ValueError(f"accessor {index} reads outside the binary buffer")
    if stride == elem_size:
        arr = np.frombuffer(bin_data, dtype=dt, count=count * ncomp, offset=base).reshape(count, ncomp).copy()
    else:
        fields = []
        for c in range(ncomp):
            fields.append((f"v{c}", dt, c * dt.itemsize))
        sd = np.dtype({"names": [f[0] for f in fields], "formats": [f[1] for f in fields],
                       "offsets": [f[2] for f in fields], "itemsize": stride})
        chunk = np.frombuffer(bin_data, dtype=np.uint8, count=stride * count, offset=base)
        rec = chunk.view(sd)
        arr = np.empty((count, ncomp), dtype=dt)
        for c in range(ncomp):
            arr[:, c] = rec[f"v{c}"]
    if ncomp == 1:
        return arr.reshape(count)
    return arr


class GlbModel:
    """Mutable in-memory GLB: JSON + decoded accessors + lazily re-packed binary."""

    def __init__(self, path):
        self.path = Path(path)
        self.j, self.bin = read_glb(path)
        self.acc = {}
        for i in range(len(self.j.get("accessors", []))):
            self.acc[i] = read_accessor(self.j, self.bin, i)
        # Non-accessor bufferViews (images) are carried through verbatim.
        used_by_acc = {a["bufferView"] for a in self.j.get("accessors", [])}
        self.image_bv = {}
        for img in self.j.get("images", []):
            if "bufferView" in img:
                bv = self.j["bufferViews"][img["bufferView"]]
                o = int(bv.get("byteOffset", 0))
                self.image_bv[img["bufferView"]] = self.bin[o:o + bv["byteLength"]]
        stray = [i for i in range(len(self.j.get("bufferViews", [])))
                 if i not in used_by_acc and i not in self.image_bv]
        if stray:
            raise ValueError(f"{path}: bufferViews not referenced by an accessor or image: {stray}")
        self._next_virtual_bv = max(len(self.j.get("bufferViews", [])), 0) + 1000

    # -- accessor helpers ---------------------------------------------------
    def add_accessor(self, arr, atype, ctype, minmax=False, normalized=False):
        arr = np.asarray(arr)
        idx = len(self.j["accessors"])
        acc = {"bufferView": -1, "componentType": int(ctype), "count": int(arr.shape[0]), "type": atype}
        if normalized:
            acc["normalized"] = True
        if minmax:
            acc["min"] = [float(v) for v in np.min(arr, axis=0)]
            acc["max"] = [float(v) for v in np.max(arr, axis=0)]
        self.j["accessors"].append(acc)
        self.acc[idx] = arr
        return idx

    def replacement_image(self, data, mime="image/png"):
        """Register new image bytes, returning a virtual bufferView key to point j['images'] at."""
        key = self._next_virtual_bv
        self._next_virtual_bv += 1
        self.image_bv[key] = bytes(data)
        return key

    # -- serialisation ------------------------------------------------------
    def compact_and_rebuild(self):
        """Drop unreferenced accessors, pack every accessor and image into one BIN chunk."""
        j = self.j
        for forbidden in ("skins", "animations"):
            if j.get(forbidden):
                raise ValueError(f"{self.path}: {forbidden} are not supported by this pipeline")
        used, seen = [], set()

        def mark(ai):
            if ai not in seen:
                seen.add(ai)
                used.append(ai)

        for mesh in j.get("meshes", []):
            for pr in mesh["primitives"]:
                for k in sorted(pr["attributes"]):
                    mark(pr["attributes"][k])
                if "indices" in pr:
                    mark(pr["indices"])
        remap = {old: new for new, old in enumerate(used)}
        attr_accs, idx_accs = set(), set()
        for mesh in j.get("meshes", []):
            for pr in mesh["primitives"]:
                pr["attributes"] = {k: remap[v] for k, v in pr["attributes"].items()}
                attr_accs.update(pr["attributes"].values())
                if "indices" in pr:
                    pr["indices"] = remap[pr["indices"]]
                    idx_accs.add(pr["indices"])
        j["accessors"] = [j["accessors"][old] for old in used]
        self.acc = {new: self.acc[old] for new, old in enumerate(used)}

        views = []
        blob = bytearray()

        def append_view(raw, target=None):
            while len(blob) % 4:
                blob.append(0)
            view = {"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw)}
            if target is not None:
                view["target"] = target
            blob.extend(raw)
            views.append(view)
            return len(views) - 1

        for ai, acc in enumerate(j["accessors"]):
            arr = self.acc[ai]
            dt = np.dtype(COMPONENT_DTYPES[acc["componentType"]])
            raw = np.ascontiguousarray(arr).astype(dt, copy=False).tobytes()
            target = ELEMENT_ARRAY_BUFFER if ai in idx_accs else (ARRAY_BUFFER if ai in attr_accs else None)
            acc["bufferView"] = append_view(raw, target)
            acc.pop("byteOffset", None)
        for img in j.get("images", []):
            if "bufferView" in img:
                data = self.image_bv[img["bufferView"]]
                img["bufferView"] = append_view(data)
        while len(blob) % 4:
            blob.append(0)
        j["bufferViews"] = views
        j["buffers"] = [{"byteLength": len(blob)}]
        return bytes(blob)


# ---------------------------------------------------------------------------
# Small math helpers
# ---------------------------------------------------------------------------

def rl(values, nd=4):
    """Round a sequence of numbers to `nd` decimals and return a list."""
    return [round(float(v), nd) for v in values]


def bounds_dict(mn, mx, nd=4):
    mn = [float(v) for v in mn]
    mx = [float(v) for v in mx]
    return {"min": rl(mn, nd), "max": rl(mx, nd),
            "size": rl([mx[k] - mn[k] for k in range(3)], nd),
            "center": rl([(mx[k] + mn[k]) / 2.0 for k in range(3)], nd)}


def bounds_from_points(points, nd=4):
    return bounds_dict(np.min(points, axis=0), np.max(points, axis=0), nd)


def quat_to_matrix(q):
    x, y, z, w = [float(v) for v in q]
    n = math.sqrt(x * x + y * y + z * z + w * w) or 1.0
    x, y, z, w = x / n, y / n, z / n, w / n
    return np.array([
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)],
    ], dtype=np.float64)


def node_local_matrix(node):
    if "matrix" in node:
        return np.array(node["matrix"], dtype=np.float64).reshape(4, 4).T
    T = np.eye(4)
    R = np.eye(4)
    S = np.eye(4)
    if "translation" in node:
        T[:3, 3] = node["translation"]
    if "rotation" in node:
        R[:3, :3] = quat_to_matrix(node["rotation"])
    if "scale" in node:
        S[0, 0], S[1, 1], S[2, 2] = node["scale"]
    return T @ R @ S


def world_matrices(gltf):
    nodes = gltf["nodes"]
    out, parent = {}, {}

    def walk(i, pm):
        out[i] = pm @ node_local_matrix(nodes[i])
        for c in nodes[i].get("children", []):
            parent[c] = i
            walk(c, out[i])

    scene = gltf["scenes"][gltf.get("scene", 0)]
    for root in scene["nodes"]:
        walk(root, np.eye(4))
    return out, parent


def transform_points(M, pts):
    return pts @ M[:3, :3].T + M[:3, 3]


# ---------------------------------------------------------------------------
# Accessory removal (connected components inside body primitives)
# ---------------------------------------------------------------------------

ACCESSORY_RULES = {
    # Predicates receive (material_name, comp_min_xyz, comp_max_xyz) in SOURCE (LHD) coordinates.
    "roof_rack_lightbar": dict(
        # everything riding on the roof panel between the two A-pillars: rack rails/feet/cross bars,
        # rooftop cargo box, LED light-bar housing/bezels/LED pods.  Components beyond |x| > 0.78
        # (the A-pillar snorkel and its ram-air head) are deliberately kept.
        label="roof rack, rooftop cargo box and LED light bar",
        predicate=lambda mat, mn, mx: (mat != "Paint_White" and float(mn[1]) >= 1.895 and float(mx[2]) <= 0.60
                                       and max(abs(float(mn[0])), abs(float(mx[0]))) <= 0.78),
    ),
    "ladder": dict(
        # two side rails (y 0.77..2.01, z -2.25..-1.97), five rungs and the top hook, all at x 0.49..0.75
        label="rear ladder",
        predicate=lambda mat, mn, mx: (mat == "Plastic" and float(mn[0]) >= 0.48 and float(mx[0]) <= 0.76
                                       and float(mn[2]) >= -2.27 and float(mx[2]) <= -1.95 and float(mn[1]) >= 0.75),
    ),
}


def rule_set(name):
    if not name:
        return []
    if name == "roof_rack_ladder_lightbar":
        return ["roof_rack_lightbar", "ladder"]
    if name == "ladder":
        return ["ladder"]
    raise ValueError(f"unknown accessory rule set: {name}")


def triangle_components(pos, tris, weld=1e-4):
    """Connected-component id per triangle, welding vertices by quantised position."""
    keys = np.round(pos.astype(np.float64) / weld).astype(np.int64)
    _, inv = np.unique(keys, axis=0, return_inverse=True)
    inv = np.asarray(inv).reshape(-1)
    parent = np.arange(int(inv.max()) + 1, dtype=np.int64)

    def find(x):
        root = x
        while parent[root] != root:
            root = parent[root]
        while parent[x] != root:
            parent[x], x = root, parent[x]
        return root

    tri_w = inv[tris]
    for a, b, c in tri_w:
        ra, rb, rc = find(int(a)), find(int(b)), find(int(c))
        if ra != rb:
            parent[rb] = ra
        if ra != rc:
            parent[rc] = ra
    roots = np.array([find(i) for i in range(len(parent))], dtype=np.int64)
    return roots[tri_w[:, 0]]


def remove_accessories(model, rules):
    """Remove connected components matching any rule from the Body mesh primitives."""
    j = model.j
    rule_names = rule_set(rules)
    report = {"performed": bool(rule_names), "rules": list(rule_names),
              "labels": [ACCESSORY_RULES[r]["label"] for r in rule_names],
              "removed_triangles": 0, "removed_components": [], "removed_primitives": []}
    if not rule_names:
        return report
    mats = [m.get("name", "") for m in j.get("materials", [])]
    body_mesh_idx = None
    for i, n in enumerate(j["nodes"]):
        if n.get("name") == "Body" and "mesh" in n:
            body_mesh_idx = n["mesh"]
            break
    if body_mesh_idx is None:
        raise ValueError("Body mesh node not found")
    mesh = j["meshes"][body_mesh_idx]
    new_prims = []
    for pi, pr in enumerate(mesh["primitives"]):
        mname = mats[pr["material"]] if "material" in pr else ""
        pos = model.acc[pr["attributes"]["POSITION"]]
        idx_acc = model.acc[pr["indices"]]
        idx = idx_acc.reshape(-1, 3).astype(np.int64)
        comps = triangle_components(pos, idx)
        keep = np.ones(len(idx), dtype=bool)
        for root in np.unique(comps):
            sel = comps == root
            vids = np.unique(idx[sel])
            mn = pos[vids].min(axis=0)
            mx = pos[vids].max(axis=0)
            for rname in rule_names:
                if ACCESSORY_RULES[rname]["predicate"](mname, mn, mx):
                    keep[sel] = False
                    report["removed_components"].append({
                        "material": mname, "primitive_index": pi, "rule": rname,
                        "triangles": int(sel.sum()), "min": rl(mn, 3), "max": rl(mx, 3)})
                    break
        if keep.all():
            new_prims.append(pr)
            continue
        removed_here = int((~keep).sum())
        report["removed_triangles"] += removed_here
        if not keep.any():
            report["removed_primitives"].append({"material": mname, "primitive_index": pi, "triangles": removed_here})
            continue
        tri_keep = idx[keep]
        used = np.unique(tri_keep)
        remap = np.full(len(pos), -1, dtype=np.int64)
        remap[used] = np.arange(len(used))
        new_pr = {"attributes": {}, "mode": pr.get("mode", 4)}
        if "material" in pr:
            new_pr["material"] = pr["material"]
        if "extensions" in pr:
            new_pr["extensions"] = pr["extensions"]
        for k, ai in pr["attributes"].items():
            arr = model.acc[ai]
            acc = j["accessors"][ai]
            sub = np.ascontiguousarray(arr[used])
            new_pr["attributes"][k] = model.add_accessor(
                sub, acc["type"], acc["componentType"], minmax=(k == "POSITION"), normalized=acc.get("normalized", False))
        new_idx = remap[tri_keep].reshape(-1).astype(idx_acc.dtype)
        new_pr["indices"] = model.add_accessor(new_idx, "SCALAR", j["accessors"][pr["indices"]]["componentType"])
        new_prims.append(new_pr)
    mesh["primitives"] = new_prims
    report["removed_materials"] = sorted({c["material"] for c in report["removed_components"]})
    return report


# ---------------------------------------------------------------------------
# RHD mirroring
# ---------------------------------------------------------------------------

WHEEL_SWAP = {"Wheel_FL": "Wheel_FR", "Wheel_FR": "Wheel_FL",
              "Wheel_RL": "Wheel_RR", "Wheel_RR": "Wheel_RL"}


def mirror_model(model):
    """Bake a mirror across the YZ plane into nodes and geometry (LHD -> RHD)."""
    j = model.j
    # 1. node transforms
    for n in j["nodes"]:
        if "translation" in n:
            t = [float(v) for v in n["translation"]]
            n["translation"] = [-t[0], t[1], t[2]]
        if "rotation" in n:
            x, y, z, w = [float(v) for v in n["rotation"]]
            n["rotation"] = [x, -y, -z, w]
        if "matrix" in n:
            M = np.array(n["matrix"], dtype=np.float64).reshape(4, 4).T
            S = np.diag([-1.0, 1.0, 1.0, 1.0])
            M2 = S @ M @ S
            n["matrix"] = [float(v) for v in M2.T.reshape(-1)]
        if "scale" in n:
            for s in n["scale"]:
                if s < 0:
                    raise ValueError("source contains negative scale; refusing to mirror")

    # 2. swap wheel node names so left wheels stay at +X
    for n in j["nodes"]:
        nm = n.get("name", "")
        if nm in WHEEL_SWAP:
            n["name"] = WHEEL_SWAP[nm]

    # 3. geometry
    position_accs, normal_accs, tangent_accs, index_accs, nonindexed_accs = set(), set(), set(), set(), set()
    for mesh in j["meshes"]:
        for pr in mesh["primitives"]:
            for k, ai in pr["attributes"].items():
                if k == "POSITION":
                    position_accs.add(ai)
                elif k == "NORMAL":
                    normal_accs.add(ai)
                elif k == "TANGENT":
                    tangent_accs.add(ai)
                if "indices" not in pr:
                    nonindexed_accs.add(ai)
            if "indices" in pr:
                index_accs.add(pr["indices"])

    for ai in position_accs:
        arr = model.acc[ai].astype(np.float64, copy=True)
        arr[:, 0] = -arr[:, 0]
        acc = j["accessors"][ai]
        acc["min"] = [float(v) for v in arr.min(axis=0)]
        acc["max"] = [float(v) for v in arr.max(axis=0)]
        model.acc[ai] = arr.astype(model.acc[ai].dtype)
    for ai in normal_accs:
        arr = model.acc[ai].copy()
        arr[:, 0] = -arr[:, 0]
        model.acc[ai] = arr
    for ai in tangent_accs:
        arr = model.acc[ai].copy()
        arr[:, 0] = -arr[:, 0]
        arr[:, 3] = -arr[:, 3]
        model.acc[ai] = arr
    for ai in index_accs:
        arr = model.acc[ai]
        tris = arr.reshape(-1, 3)
        model.acc[ai] = np.ascontiguousarray(tris[:, [0, 2, 1]]).reshape(-1)
    for ai in nonindexed_accs:
        arr = model.acc[ai]
        rest = arr.shape[1:]
        view = arr.reshape((-1, 3) + rest)
        model.acc[ai] = np.ascontiguousarray(view[:, [0, 2, 1]]).reshape(arr.shape)

    # 4. tidy mesh names: shared wheel meshes get neutral names
    users = {}
    for n in j["nodes"]:
        if "mesh" in n and n.get("name", "").startswith("Wheel_"):
            users.setdefault(n["mesh"], []).append(n["name"])
    for mi, names in users.items():
        if len(names) >= 2:
            front = any(x in ("Wheel_FL", "Wheel_FR") for x in names)
            rear = any(x in ("Wheel_RL", "Wheel_RR") for x in names)
            j["meshes"][mi]["name"] = "Wheel" if (front and rear) else ("Wheel_Front" if front else "Wheel_Rear")
    return {
        "positions_mirrored": sorted(position_accs),
        "normals_mirrored": sorted(normal_accs),
        "tangents_mirrored": sorted(tangent_accs),
        "index_buffers_reversed": sorted(index_accs),
    }


def _add_mirrored_mesh(model, mesh_idx, new_name):
    """Append a mirrored-across-YZ copy of mesh `mesh_idx` (new accessors, same materials)."""
    j = model.j
    src = j["meshes"][mesh_idx]
    new_mesh = {"name": new_name, "primitives": []}
    for pr in src["primitives"]:
        if "indices" not in pr:
            raise ValueError("non-indexed wheel primitives are not supported by bake_wheel_handedness")
        npr = {"mode": pr.get("mode", 4), "attributes": {}}
        if "material" in pr:
            npr["material"] = pr["material"]
        if "extensions" in pr:
            npr["extensions"] = copy.deepcopy(pr["extensions"])
        for k, ai in pr["attributes"].items():
            arr = model.acc[ai]
            acc = j["accessors"][ai]
            a = np.array(arr, copy=True)
            if k == "POSITION":
                a[:, 0] = -a[:, 0]
                new_ai = model.add_accessor(a, acc["type"], acc["componentType"], minmax=True,
                                             normalized=acc.get("normalized", False))
            elif k == "NORMAL":
                a[:, 0] = -a[:, 0]
                new_ai = model.add_accessor(a, acc["type"], acc["componentType"], normalized=acc.get("normalized", False))
            elif k == "TANGENT":
                a[:, 0] = -a[:, 0]
                a[:, 3] = -a[:, 3]
                new_ai = model.add_accessor(a, acc["type"], acc["componentType"], normalized=acc.get("normalized", False))
            else:
                new_ai = model.add_accessor(a, acc["type"], acc["componentType"], normalized=acc.get("normalized", False))
            npr["attributes"][k] = new_ai
        tris = model.acc[pr["indices"]].reshape(-1, 3)
        new_idx = np.ascontiguousarray(tris[:, [0, 2, 1]]).reshape(-1).astype(model.acc[pr["indices"]].dtype)
        npr["indices"] = model.add_accessor(new_idx, "SCALAR", j["accessors"][pr["indices"]]["componentType"])
        new_mesh["primitives"].append(npr)
    j["meshes"].append(new_mesh)
    return len(j["meshes"]) - 1


def bake_wheel_handedness(model):
    """Bake the 180-degree Y flip of the left wheels into dedicated left-wheel meshes.

    The source LHD cars share one wheel mesh and flip the right-side wheel nodes by 180 deg
    about Y.  After mirroring, Wheel_FL/Wheel_RL carry that rotation.  Baking it into a
    mirrored copy of the wheel mesh gives all four wheel nodes identity rotation, so the rim
    face points outboard on both sides and every wheel spins the same way about +X even if a
    runtime rig resets wheel node transforms to identity.
    """
    j = model.j
    nodes = j["nodes"]
    by_name = {n.get("name"): n for n in nodes}
    names = ("Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR")
    if not all(nm in by_name and "mesh" in by_name[nm] for nm in names):
        return {"baked": False, "reason": "wheel nodes missing"}

    def is_y_180(n):
        q = n.get("rotation")
        return (q is not None and abs(q[0]) < 1e-6 and abs(abs(q[1]) - 1.0) < 1e-6
                and abs(q[2]) < 1e-6 and abs(q[3]) < 1e-6)

    left, right = ("Wheel_FL", "Wheel_RL"), ("Wheel_FR", "Wheel_RR")
    if not all(is_y_180(by_name[n]) for n in left) or any("rotation" in by_name[n] for n in right):
        return {"baked": False, "reason": "unexpected wheel node rotations"}

    wheel_meshes = {nm: by_name[nm]["mesh"] for nm in names}
    axle_of = {"Wheel_FL": "Front", "Wheel_FR": "Front", "Wheel_RL": "Rear", "Wheel_RR": "Rear"}

    def base_name(orig_mesh, only_nodes=None):
        used = [n for n in names if wheel_meshes[n] == orig_mesh and (only_nodes is None or n in only_nodes)]
        axles = {axle_of[n] for n in used}
        return "Wheel" if len(axles) > 1 else "Wheel_" + next(iter(axles))

    left_cache = {}
    for nm in left:
        node = by_name[nm]
        mi = node["mesh"]
        if mi not in left_cache:
            left_cache[mi] = _add_mirrored_mesh(model, mi, base_name(mi) + "_Left")
        node["mesh"] = left_cache[mi]
        node.pop("rotation", None)

    right_base = {}
    for mi in sorted({wheel_meshes[n] for n in right}):
        base = base_name(mi)
        j["meshes"][mi]["name"] = base + "_Right"
        right_base[mi] = base + "_Right"
    return {"baked": True,
            "left_meshes": {nm: j["meshes"][by_name[nm]["mesh"]]["name"] for nm in left},
            "right_meshes": {nm: right_base[wheel_meshes[nm]] for nm in right}}


def mirror_readable_uvs(model, material_names=("Screens",)):
    """Flip u (u -> 1-u) on text-bearing primitives so text stays readable after mirroring."""
    j = model.j
    mats = [m.get("name", "") for m in j.get("materials", [])]
    touched = []
    for mi, mesh in enumerate(j["meshes"]):
        for pi, pr in enumerate(mesh["primitives"]):
            mname = mats[pr["material"]] if "material" in pr else ""
            if mname in material_names and "TEXCOORD_0" in pr["attributes"]:
                ai = pr["attributes"]["TEXCOORD_0"]
                arr = model.acc[ai].astype(np.float64, copy=True)
                arr[:, 0] = 1.0 - arr[:, 0]
                model.acc[ai] = arr.astype(model.acc[ai].dtype)
                touched.append({"mesh": mesh.get("name"), "primitive_index": pi, "material": mname})
    return touched


# ---------------------------------------------------------------------------
# Indian HSRP-style registration plates (PIL renderer)
# ---------------------------------------------------------------------------

FONT_DIRS = [Path(r"C:\Windows\Fonts"), Path("/usr/share/fonts"), Path("/usr/local/share/fonts"), Path("/Library/Fonts")]


def _find_font(candidates):
    for name in candidates:
        for d in FONT_DIRS:
            p = d / name
            if p.exists():
                return p
        for d in FONT_DIRS:
            try:
                for p in d.rglob(name):
                    return p
            except OSError:
                pass
    return None


FONT_BAHNSCHRIFT = _find_font(["bahnschrift.ttf", "BAHNSCHRIFT.TTF"])
FONT_FALLBACK_BOLD = _find_font(["arialbd.ttf", "Arial Bold.ttf", "DejaVuSans-Bold.ttf", "LiberationSans-Bold.ttf"])

PLATE_PALETTES = {
    "private": {
        "bg": ((252, 252, 249), (236, 236, 231)),
        "text": (12, 12, 12),
        "shadow": (112, 112, 108, 135),
        "highlight": (255, 255, 255, 210),
        "strip": ((22, 64, 154), (9, 36, 100)),
        "pin": (96, 96, 96, 170),
        "border": (30, 30, 30, 235),
    },
    "commercial": {
        "bg": ((253, 205, 24), (240, 177, 6)),
        "text": (14, 12, 8),
        "shadow": (118, 82, 0, 150),
        "highlight": (255, 242, 176, 190),
        "strip": ((20, 60, 144), (8, 34, 96)),
        "pin": (88, 64, 0, 180),
        "border": (30, 26, 14, 235),
    },
    "ev": {
        "bg": ((34, 136, 70), (16, 98, 48)),
        "text": (250, 252, 248),
        "shadow": (0, 42, 18, 195),
        "highlight": (186, 255, 212, 125),
        "strip": ((12, 52, 128), (6, 30, 88)),
        "pin": (205, 238, 214, 165),
        "border": (8, 54, 26, 235),
    },
}
PLATE_KIND_ALIASES = {"white": "private", "yellow": "commercial", "green": "ev", "private": "private",
                      "commercial": "commercial", "ev": "ev"}

PLATE_CATALOG_W, PLATE_CATALOG_H = 600, 144      # 500 x 120 mm official car HSRP aspect (4.167:1)
PLATE_ATLAS_W = 640                              # atlas cell width in px (height follows the mesh aspect)


def plate_font(px, variation="Bold SemiCondensed"):
    px = max(4, int(round(px)))
    if FONT_BAHNSCHRIFT is not None:
        f = ImageFont.truetype(str(FONT_BAHNSCHRIFT), px)
        try:
            f.set_variation_by_name(variation)
        except Exception:
            pass
        return f
    if FONT_FALLBACK_BOLD is not None:
        return ImageFont.truetype(str(FONT_FALLBACK_BOLD), px)
    return ImageFont.load_default()


def plate_slug(text):
    return "".join(ch.lower() if ch.isalnum() else "_" for ch in text.strip()).strip("_").replace("__", "_")


def derive_pin(text):
    """Deterministic fictional 11-character laser PIN: SSDD DDDD DDDDD (state+district+digits)."""
    digits = "".join(ch for ch in text if ch.isdigit())
    letters = "".join(ch for ch in text if ch.isalpha())[:2].upper().ljust(2, "X")
    h = hashlib.md5(text.encode("utf-8")).hexdigest()
    nums = "".join(str(int(c, 16) % 10) for c in h)
    d4 = (digits[-4:] if len(digits) >= 4 else digits.rjust(4, "0"))
    return f"{letters}{digits[:2].ljust(2, '0')} {d4} {nums[:5]}"


def draw_ashoka_chakra(draw, cx, cy, radius, color, line_w):
    draw.ellipse([cx - radius, cy - radius, cx + radius, cy + radius], outline=color, width=line_w)
    hub = radius * 0.2
    draw.ellipse([cx - hub, cy - hub, cx + hub, cy + hub], fill=color)
    spoke_w = max(1, int(round(line_w * 0.7)))
    for k in range(24):
        ang = 2.0 * math.pi * k / 24.0
        ca, sa = math.cos(ang), math.sin(ang)
        draw.line([(cx + ca * hub * 1.02, cy + sa * hub * 1.02),
                   (cx + ca * (radius - line_w * 0.55), cy + sa * (radius - line_w * 0.55))],
                  fill=color, width=spoke_w)


def render_indian_plate(text, kind="private", width=600, height=144, pin=None, supersample=2):
    """Render an Indian HSRP-inspired number plate as an RGB PIL image.

    kind: "private" (white, black text), "commercial" (yellow, black text) or
          "ev" (green, white text).
    """
    kind = PLATE_KIND_ALIASES.get(kind, kind)
    pal = PLATE_PALETTES[kind]
    S = max(1, int(supersample))
    W, H = int(width) * S, int(height) * S

    # -- background gradient + soft reflection bands + subtle sheeting noise --
    c0, c1 = pal["bg"]
    yy = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None]
    yy = np.repeat(yy, W, axis=1)
    xx = np.linspace(0.0, 1.0, W, dtype=np.float32)[None, :]
    xx = np.repeat(xx, H, axis=0)
    base = np.zeros((H, W, 3), dtype=np.float32)
    for k in range(3):
        base[:, :, k] = c0[k] + (c1[k] - c0[k]) * yy
    band = np.exp(-((xx - 0.34 - 0.22 * yy) / 0.055) ** 2) * 0.06 + \
        np.exp(-((xx - 0.72 - 0.20 * yy) / 0.040) ** 2) * 0.04
    base += (255.0 - base) * band[:, :, None]
    rng = np.random.default_rng(sum(ord(ch) for ch in text) + 17 * len(text))
    base += rng.normal(0.0, 1.35, size=(H, W, 1)).astype(np.float32)
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB")
    dr = ImageDraw.Draw(img, "RGBA")

    # -- embossed border ------------------------------------------------------
    p = 0.050 * H
    bw = max(2, int(round(0.022 * H)))
    rad = 0.115 * H
    dr.rounded_rectangle([p - 0.012 * H, p - 0.012 * H, W - p - 0.012 * H, H - p - 0.012 * H],
                         radius=rad, outline=(255, 255, 255, 135), width=bw)
    dr.rounded_rectangle([p, p, W - p, H - p], radius=rad, outline=pal["border"], width=bw)

    # -- blue IND strip with chakra ------------------------------------------
    sx0 = p + 0.034 * W
    sy0 = p + 0.055 * H
    sx1 = sx0 + 0.090 * W
    sy1 = H - p - 0.055 * H
    sw, sh = int(round(sx1 - sx0)), int(round(sy1 - sy0))
    s0, s1 = pal["strip"]
    strip = np.zeros((sh, sw, 3), dtype=np.float32)
    fy = np.linspace(0.0, 1.0, sh, dtype=np.float32)[:, None, None]
    fx = np.linspace(0.0, 1.0, sw, dtype=np.float32)[None, :, None]
    for k in range(3):
        strip[:, :, k] = (s0[k] + (s1[k] - s0[k]) * fy[:, :, 0]) + 14.0 * (1.0 - fx[:, :, 0]) * fy[:, :, 0] * 2.0
    strip_img = Image.fromarray(np.clip(strip, 0, 255).astype(np.uint8), "RGB")
    mask = Image.new("L", (sw, sh), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, sw - 1, sh - 1], radius=0.075 * H, fill=255)
    img.paste(strip_img, (int(round(sx0)), int(round(sy0))), mask)
    dr = ImageDraw.Draw(img, "RGBA")
    scx = (sx0 + sx1) / 2.0
    # "IND" (white, top of strip)
    ind_size = 0.27 * H
    ind_font = plate_font(ind_size, "Bold")
    while dr.textlength("IND", font=ind_font) > 0.082 * W and ind_size > 6:
        ind_size *= 0.92
        ind_font = plate_font(ind_size, "Bold")
    dr.text((scx, sy0 + 0.215 * sh), "IND", font=ind_font, fill=(255, 255, 255, 248), anchor="mm")
    # Ashoka Chakra (white, lower part of strip)
    chakra_r = min(0.165 * H, 0.40 * sw)
    draw_ashoka_chakra(dr, scx, sy0 + 0.665 * sh, chakra_r, (255, 255, 255, 242), max(2, int(round(0.013 * H))))

    # -- registration mark ----------------------------------------------------
    tx0 = sx1 + 0.045 * W
    tx1 = W - p - 0.040 * W
    avail_w = tx1 - tx0
    cx_text = (tx0 + tx1) / 2.0
    cy_text = 0.485 * H
    size = 0.74 * H
    font = plate_font(size)
    tw = dr.textlength(text, font=font)
    if tw > avail_w:
        size *= avail_w / tw
        font = plate_font(size)
    # cap the visual height as well (some marks are short, e.g. "KA 41 6620")
    for _ in range(80):
        bb = font.getbbox(text)
        if (bb[3] - bb[1]) <= 0.62 * H or size <= 8:
            break
        size *= 0.96
        font = plate_font(size)
    d_hi = 0.011 * H
    d_sh = 0.014 * H
    dr.text((cx_text - d_hi, cy_text - d_hi), text, font=font, fill=pal["highlight"], anchor="mm")
    dr.text((cx_text + d_sh, cy_text + d_sh), text, font=font, fill=pal["shadow"], anchor="mm")
    dr.text((cx_text, cy_text), text, font=font, fill=pal["text"], anchor="mm")

    # -- laser PIN microtext (bottom-left of text field) ----------------------
    if pin is None:
        pin = derive_pin(text)
    pin_size = 0.085 * H
    pin_font = plate_font(pin_size, "Bold SemiCondensed")
    dr.text((tx0 + 0.004 * W, H - p - 0.055 * H), pin, font=pin_font, fill=pal["pin"], anchor="ls")

    # -- snap-lock rivets (top edge of text field) ----------------------------
    rr = 0.021 * H
    for fx in (0.27, 0.73):
        rx = tx0 + avail_w * fx
        ry = p + 0.115 * H
        dr.ellipse([rx - rr, ry - rr, rx + rr, ry + rr], fill=(172, 176, 182, 255),
                   outline=(74, 78, 84, 255), width=max(1, int(round(0.006 * H))))
        dr.ellipse([rx - rr * 0.50, ry - rr * 0.50, rx + rr * 0.02, ry + rr * 0.02], fill=(242, 244, 247, 225))

    if S != 1:
        img = img.resize((int(width), int(height)), Image.LANCZOS)
    return img


def render_plate_atlas(text, kind, aspect, front=True, rear=True):
    """Front (top half) + rear (bottom half) plate atlas for a vehicle GLB."""
    wc = PLATE_ATLAS_W
    hc = int(round(wc / max(2.5, min(6.0, aspect))))
    hc = max(64, hc)
    atlas = Image.new("RGB", (wc, hc * 2), (240, 240, 240))
    atlas.paste(render_indian_plate(text, kind, wc, hc), (0, 0))
    atlas.paste(render_indian_plate(text, kind, wc, hc, pin=derive_pin(text)), (0, hc))
    return atlas, (wc, hc * 2)


# UV cells inside the atlas (u0, v0, u1, v1); tiny inset guards against mip bleeding.
PLATE_ATLAS_CELLS = {"front": (0.004, 0.006, 0.996, 0.494), "rear": (0.004, 0.506, 0.996, 0.994)}
PLATE_UV_COLUMNS = (0.004, 0.996)


def rewrite_plate_primitive(model, spec):
    """Rebuild Plate-primitive UVs for readable Indian plates and swap its texture atlas.

    Returns (plate_descriptor, png_bytes) where plate_descriptor records the
    geometry of the front/rear quads (final, mirrored coordinates).
    """
    j = model.j
    mats = [m.get("name", "") for m in j.get("materials", [])]
    found = []
    for mi, mesh in enumerate(j["meshes"]):
        for pi, pr in enumerate(mesh["primitives"]):
            if "material" in pr and mats[pr["material"]] == "Plate":
                found.append((mi, pi, pr))
    if len(found) != 1:
        raise ValueError(f"expected exactly one 'Plate' primitive, found {len(found)}")
    mi, pi, pr = found[0]
    if "TEXCOORD_0" not in pr["attributes"]:
        raise ValueError("Plate primitive has no TEXCOORD_0")
    pos = model.acc[pr["attributes"]["POSITION"]].astype(np.float64)
    idx = model.acc[pr["indices"]].astype(np.int64).reshape(-1, 3)
    uv_acc = pr["attributes"]["TEXCOORD_0"]
    uv = model.acc[uv_acc].astype(np.float64).copy()
    centers = pos[idx].mean(axis=1)
    groups = {"front": idx[centers[:, 2] > 0.0], "rear": idx[centers[:, 2] <= 0.0]}
    up = np.array([0.0, 1.0, 0.0])
    down = -up
    desc = {"material": "Plate", "mesh": j["meshes"][mi].get("name"), "mesh_index": mi,
            "primitive_index": pi, "triangles": int(len(idx)),
            "front": {"present": False}, "rear": {"present": False}}
    aspects = []
    for side in ("front", "rear"):
        tris = groups[side]
        if len(tris) == 0:
            continue
        if side == "front" and centers[:, 2].max() <= 0.0:
            continue
        vids = np.unique(tris)
        P = pos[vids]
        fn = np.cross(pos[tris[:, 1]] - pos[tris[:, 0]], pos[tris[:, 2]] - pos[tris[:, 0]]).sum(axis=0)
        fn = fn / (np.linalg.norm(fn) + 1e-12)
        if side == "front" and fn[2] < 0.2:
            raise ValueError(f"front plate normal does not face +Z after mirror: {fn}")
        if side == "rear" and fn[2] > -0.2:
            raise ValueError(f"rear plate normal does not face -Z after mirror: {fn}")
        r = np.cross(up, fn)
        r = r / np.linalg.norm(r)
        s = (P - P.mean(axis=0)) @ r
        t = (P - P.mean(axis=0)) @ down
        s0, s1, t0, t1 = float(s.min()), float(s.max()), float(t.min()), float(t.max())
        width, height = s1 - s0, t1 - t0
        center = P.mean(axis=0) + r * (s0 + s1) * 0.5 + down * (t0 + t1) * 0.5
        u0, v0, u1, v1 = PLATE_ATLAS_CELLS[side]
        uv[vids, 0] = u0 + (s - s0) / (s1 - s0) * (u1 - u0)
        uv[vids, 1] = v0 + (t - t0) / (t1 - t0) * (v1 - v0)
        aspects.append(width / height)
        desc[side] = {"present": True, "center": rl(center), "width": round(width, 4), "height": round(height, 4),
                      "aspect": round(width / height, 3), "normal": rl(fn), "triangles": int(len(tris)),
                      "bounds": bounds_from_points(P), "atlas_cell": [u0, v0, u1, v1]}
    if not aspects:
        raise ValueError("Plate primitive has neither a front nor a rear plate")
    model.acc[uv_acc] = uv.astype(model.acc[uv_acc].dtype)

    atlas, (aw, ah) = render_plate_atlas(spec["plate"], spec["plate_kind"], float(np.mean(aspects)))
    buf = io.BytesIO()
    atlas.save(buf, format="PNG", optimize=True)
    png = buf.getvalue()
    ATLAS_DIR.mkdir(parents=True, exist_ok=True)
    ATLAS_DIR.joinpath(f"{spec['id']}.png").write_bytes(png)

    plate_mi = pr["material"]
    mat = j["materials"][plate_mi]
    tex_idx = mat["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    img_idx = j["textures"][tex_idx]["source"]
    j["images"][img_idx] = {"name": "indian_plate_atlas", "mimeType": "image/png",
                            "bufferView": model.replacement_image(png)}
    if "name" in j["textures"][tex_idx]:
        j["textures"][tex_idx]["name"] = "indian_plate_atlas"
    mat.setdefault("extras", {})["indian_plate"] = spec["plate"]
    mat["extras"]["indian_plate_kind"] = spec["plate_kind"]
    mat["extras"]["attribution"] = f"Plate art rendered by tools/prepare_vehicles.py ({SRC_LICENSE} for the model)"
    desc["texture_image"] = "indian_plate_atlas"
    desc["atlas_px"] = [aw, ah]
    desc["atlas_cells_uv"] = {k: list(v) for k, v in PLATE_ATLAS_CELLS.items()}
    return desc


# ---------------------------------------------------------------------------
# Source download / cache
# ---------------------------------------------------------------------------

def source_url(name):
    return SRC_URL_TEMPLATE.format(name=name)


def ensure_source(name, force_download=False, log=print):
    """Return path to the cached source GLB, downloading it if necessary."""
    filename = f"{name}.glb"
    if not force_download:
        for d in SRC_CACHE_DIRS:
            p = d / filename
            if p.exists() and p.stat().st_size > 10000:
                try:
                    j, _ = read_glb(p)
                    if "meshes" in j:
                        return p
                except Exception:
                    log(f"  cached source {p} is invalid, ignoring")
    SRC_DOWNLOAD_DIR.mkdir(parents=True, exist_ok=True)
    dest = SRC_DOWNLOAD_DIR / filename
    url = source_url(name)
    log(f"  downloading {url}")
    req = urllib.request.Request(url, headers={"User-Agent": "IndianDrivingSim-vehicle-pipeline/1.0"})
    with urllib.request.urlopen(req, timeout=180) as resp:
        data = resp.read()
    if len(data) < 10000 or data[:4] != b"glTF":
        raise RuntimeError(f"download of {url} did not return a GLB")
    dest.write_bytes(data)
    return dest


def sha256_of(path):
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


# ---------------------------------------------------------------------------
# Analysis, validation and manifest data
# ---------------------------------------------------------------------------

LAMP_PREFIXES = ("Lamp", "LED", "Lens", "Projector", "Reflector", "Bulb")


def _extract_plate_info(gltf, bin_data, acc, mesh, pr, mi, pidx):
    mats = gltf.get("materials", [])
    pos = acc(pr["attributes"]["POSITION"]).astype(np.float64)
    idx = acc(pr["indices"]).astype(np.int64).reshape(-1, 3) if "indices" in pr else np.arange(len(pos)).reshape(-1, 3)
    has_uv = "TEXCOORD_0" in pr["attributes"]
    uv = acc(pr["attributes"]["TEXCOORD_0"]).astype(np.float64) if has_uv else None
    centers = pos[idx].mean(axis=1)
    info = {"material": "Plate", "mesh": mesh.get("name"), "mesh_index": mi, "primitive_index": pidx,
            "triangles": int(len(idx)), "front": {"present": False}, "rear": {"present": False}}
    up = np.array([0.0, 1.0, 0.0])
    for side, sel in (("front", centers[:, 2] > 0.0), ("rear", centers[:, 2] <= 0.0)):
        if not np.any(sel):
            continue
        tris = idx[sel]
        vids = np.unique(tris)
        P = pos[vids]
        fn = np.cross(pos[tris[:, 1]] - pos[tris[:, 0]], pos[tris[:, 2]] - pos[tris[:, 0]]).sum(axis=0)
        fn = fn / (np.linalg.norm(fn) + 1e-12)
        r = np.cross(up, fn)
        r = r / (np.linalg.norm(r) + 1e-12)
        down = -up
        s = (P - P.mean(axis=0)) @ r
        t = (P - P.mean(axis=0)) @ down
        width = float(s.max() - s.min())
        height = float(t.max() - t.min())
        center = P.mean(axis=0) + r * (float(s.min()) + float(s.max())) * 0.5 + down * (float(t.min()) + float(t.max())) * 0.5
        d = {"present": True, "center": rl(center), "width": round(width, 4), "height": round(height, 4),
             "aspect": round(width / height, 3) if height > 0 else None, "normal": rl(fn),
             "triangles": int(len(tris)), "bounds": bounds_from_points(P)}
        if has_uv:
            us = uv[vids, 0]
            vs = uv[vids, 1]
            ru = float(np.corrcoef(s, us)[0, 1]) if np.std(us) > 1e-9 and np.std(s) > 1e-9 else 0.0
            rv = float(np.corrcoef(t, vs)[0, 1]) if np.std(vs) > 1e-9 and np.std(t) > 1e-9 else 0.0
            d["uv_u_along_viewer_right"] = round(ru, 4) if ru == ru else 0.0
            d["uv_v_down"] = round(rv, 4) if rv == rv else 0.0
            d["uv_upright"] = bool((ru == ru and ru > 0.9) and (rv == rv and rv > 0.9))
            d["uv_rect"] = [round(float(us.min()), 4), round(float(vs.min()), 4),
                            round(float(us.max()), 4), round(float(vs.max()), 4)]
            d["atlas_cell"] = list(PLATE_ATLAS_CELLS[side])
        info[side] = d
    if has_uv and "material" in pr:
        try:
            m = mats[pr["material"]]
            if "baseColorTexture" in m.get("pbrMetallicRoughness", {}):
                ti = m["pbrMetallicRoughness"]["baseColorTexture"]["index"]
                ii = gltf["textures"][ti]["source"]
                img = gltf["images"][ii]
                bv = gltf["bufferViews"][img["bufferView"]]
                o = int(bv.get("byteOffset", 0))
                raw = bin_data[o:o + bv["byteLength"]]
                size = Image.open(io.BytesIO(raw)).size
                info["texture_image"] = img.get("name")
                info["atlas_px"] = [int(size[0]), int(size[1])]
        except Exception as exc:  # pragma: no cover - diagnostics only
            info["texture_error"] = str(exc)
    return info


def analyze_glb(path):
    """Parse a GLB and extract everything needed for manifests and validation."""
    path = Path(path)
    gltf, bin_data = read_glb(path)
    cache = {}

    def acc(ai):
        if ai not in cache:
            cache[ai] = read_accessor(gltf, bin_data, ai)
        return cache[ai]

    nodes = gltf["nodes"]
    wm, parent = world_matrices(gltf)
    mats = gltf.get("materials", [])
    scene = gltf["scenes"][gltf.get("scene", 0)]

    def node_path(i):
        parts = [nodes[i].get("name", "node_%d" % i)]
        while i in parent:
            i = parent[i]
            parts.append(nodes[i].get("name", "node_%d" % i))
        return "/".join(reversed(parts))

    mesh_tris = {}
    for mi, mesh in enumerate(gltf["meshes"]):
        mt = 0
        for pr in mesh["primitives"]:
            if "indices" in pr:
                mt += int(acc(pr["indices"]).shape[0]) // 3
            else:
                mt += int(acc(pr["attributes"]["POSITION"]).shape[0]) // 3
        mesh_tris[mi] = mt

    all_min = np.full(3, np.inf)
    all_max = np.full(3, -np.inf)
    nodes_info = {}
    agree = total = 0
    volume = 0.0
    body_agree = body_total = 0
    body_volume = 0.0
    for i, n in enumerate(nodes):
        if "mesh" not in n:
            continue
        mesh = gltf["meshes"][n["mesh"]]
        M = wm[i]
        R = M[:3, :3]
        det = float(np.linalg.det(R))
        Rn = R if abs(det - 1.0) < 1e-6 else np.linalg.inv(R).T
        wmin = np.full(3, np.inf)
        wmax = np.full(3, -np.inf)
        lmin = np.full(3, np.inf)
        lmax = np.full(3, -np.inf)
        tris_count = 0
        prims = []
        for pidx, pr in enumerate(mesh["primitives"]):
            pos = acc(pr["attributes"]["POSITION"]).astype(np.float64)
            if "indices" in pr:
                idx = acc(pr["indices"]).astype(np.int64).reshape(-1, 3)
            else:
                idx = np.arange(len(pos), dtype=np.int64).reshape(-1, 3)
            wp = transform_points(M, pos)
            wmin = np.minimum(wmin, wp.min(axis=0))
            wmax = np.maximum(wmax, wp.max(axis=0))
            lmin = np.minimum(lmin, pos.min(axis=0))
            lmax = np.maximum(lmax, pos.max(axis=0))
            a, b, c = wp[idx[:, 0]], wp[idx[:, 1]], wp[idx[:, 2]]
            fn = np.cross(b - a, c - a)
            area = np.linalg.norm(fn, axis=1)
            valid = area > 1e-12
            vol = float(np.einsum("ij,ij->i", a, np.cross(b, c)).sum() / 6.0)
            volume += vol
            if n.get("name") == "Body":
                body_volume += vol
            if "NORMAL" in pr["attributes"]:
                nor = acc(pr["attributes"]["NORMAL"]).astype(np.float64) @ Rn.T
                vn = nor[idx[:, 0]] + nor[idx[:, 1]] + nor[idx[:, 2]]
                dots = np.einsum("ij,ij->i", fn, vn)
                ag = int(np.sum(dots[valid] > 0.0))
                tt = int(np.sum(valid))
                agree += ag
                total += tt
                if n.get("name") == "Body":
                    body_agree += ag
                    body_total += tt
            nt = int(len(idx))
            tris_count += nt
            prims.append({"index": pidx, "material": mats[pr["material"]].get("name") if "material" in pr else None,
                          "triangles": nt})
        all_min = np.minimum(all_min, wmin)
        all_max = np.maximum(all_max, wmax)
        nm = n.get("name", "node_%d" % i)
        nodes_info[nm] = {
            "node_index": i, "path": node_path(i), "mesh": mesh.get("name"), "mesh_index": n["mesh"],
            "translation": [float(v) for v in n.get("translation", [0.0, 0.0, 0.0])],
            "rotation": [float(v) for v in n.get("rotation", [0.0, 0.0, 0.0, 1.0])],
            "scale": [float(v) for v in n.get("scale", [1.0, 1.0, 1.0])],
            "local_bounds": bounds_dict(lmin, lmax), "bounds": bounds_dict(wmin, wmax),
            "triangles": tris_count, "primitives": prims, "children_names": [nodes[c].get("name") for c in n.get("children", [])],
        }

    # materials summary
    mat_info = {"count": len(mats), "names": [], "paint": [], "paint_colors": {}, "glass": [], "glass_alpha": {},
                "emissive": [], "emissive_lamps": [], "lamp_materials": [], "clearcoat": []}
    for m in mats:
        nm = m.get("name", "")
        mat_info["names"].append(nm)
        pbr = m.get("pbrMetallicRoughness", {})
        if nm.startswith("Paint"):
            mat_info["paint"].append(nm)
            if "baseColorFactor" in pbr:
                mat_info["paint_colors"][nm] = rl(pbr["baseColorFactor"], 4)
            if "baseColorTexture" in pbr:
                mat_info["paint_colors"].setdefault(nm + "__textured", True)
        if "Glass" in nm:
            mat_info["glass"].append(nm)
            mat_info["glass_alpha"][nm] = {"alpha_mode": m.get("alphaMode", "OPAQUE"),
                                           "base_color": rl(pbr.get("baseColorFactor", [1, 1, 1, 1]), 4)}
        ef = m.get("emissiveFactor")
        has_em = ("emissiveTexture" in m) or (ef is not None and max(ef) > 0.01)
        if has_em:
            mat_info["emissive"].append(nm)
            if nm != "Screens":
                mat_info["emissive_lamps"].append(nm)
        if nm.startswith(LAMP_PREFIXES):
            mat_info["lamp_materials"].append(nm)
        if "KHR_materials_clearcoat" in m.get("extensions", {}):
            mat_info["clearcoat"].append(nm)

    # license plate info
    plate = None
    plate_back = None
    for mi, mesh in enumerate(gltf["meshes"]):
        for pidx, pr in enumerate(mesh["primitives"]):
            mname = mats[pr["material"]].get("name") if "material" in pr else None
            if mname == "Plate":
                plate = _extract_plate_info(gltf, bin_data, acc, mesh, pr, mi, pidx)
            elif mname == "Plate_Back":
                plate_back = {"material": "Plate_Back", "mesh": mesh.get("name"), "mesh_index": mi,
                              "primitive_index": pidx,
                              "triangles": (int(acc(pr["indices"]).shape[0]) // 3) if "indices" in pr else 0}
    if plate is not None and plate_back is not None:
        plate["back_material"] = plate_back["material"]
        plate["back_primitive_index"] = plate_back["primitive_index"]
        plate["back_triangles"] = plate_back["triangles"]

    root_idx = scene["nodes"][0] if scene.get("nodes") else None
    return {
        "file": str(path),
        "file_size_bytes": path.stat().st_size,
        "asset": gltf.get("asset", {}),
        "extensions_used": gltf.get("extensionsUsed", []),
        "extensions_required": gltf.get("extensionsRequired", []),
        "scene_name": scene.get("name"),
        "root_node": nodes[root_idx].get("name") if root_idx is not None else None,
        "bounds": bounds_dict(all_min, all_max),
        "triangles": {"total": sum(ni["triangles"] for ni in nodes_info.values()),
                      "by_node": {nm: ni["triangles"] for nm, ni in nodes_info.items()},
                      "by_mesh": {gltf["meshes"][mi].get("name", "mesh_%d" % mi): t for mi, t in mesh_tris.items()}},
        "nodes": nodes_info,
        "materials": mat_info,
        "plate": plate,
        "winding": {"agree": agree, "total": total, "agreement": round(agree / max(1, total), 5),
                    "signed_volume": round(volume, 4)},
        "body_winding": {"agree": body_agree, "total": body_total, "agreement": round(body_agree / max(1, body_total), 5),
                         "signed_volume": round(body_volume, 4)},
        "counts": {"nodes": len(nodes), "meshes": len(gltf["meshes"]), "materials": len(mats),
                   "images": len(gltf.get("images", [])), "accessors": len(gltf.get("accessors", [])),
                   "primitives": sum(len(m["primitives"]) for m in gltf["meshes"])},
        "has_skins_or_animations": bool(gltf.get("skins") or gltf.get("animations")),
    }


def validate_glb_structure(path):
    """Low-level container checks: header, chunk lengths, accessor/bufferView bounds, decodable images."""
    errors = []
    path = Path(path)
    try:
        data = path.read_bytes()
    except OSError as exc:
        return [f"cannot read: {exc}"]
    if len(data) < 20:
        return ["file too small"]
    magic, version, length = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF" or version != 2:
        errors.append("bad GLB header")
    if length != len(data):
        errors.append(f"GLB header length {length} != file size {len(data)}")
    try:
        gltf, bin_data = read_glb(path)
    except Exception as exc:
        return errors + [f"read_glb failed: {exc}"]
    if gltf.get("buffers", [{}])[0].get("byteLength") != len(bin_data):
        errors.append(f"buffer byteLength {gltf.get('buffers', [{}])[0].get('byteLength')} != BIN chunk {len(bin_data)}")
    if len(gltf.get("buffers", [])) != 1:
        errors.append("expected exactly one buffer")
    for ai, a in enumerate(gltf.get("accessors", [])):
        try:
            bv = gltf["bufferViews"][a["bufferView"]]
            dt = np.dtype(COMPONENT_DTYPES[a["componentType"]])
            nc = TYPE_COUNTS[a["type"]]
            need = int(a["count"]) * nc * dt.itemsize
            stride = bv.get("byteStride")
            if stride is not None and stride != dt.itemsize * nc:
                errors.append(f"accessor {ai}: interleaved stride {stride} unsupported")
            if int(a.get("byteOffset", 0)) + need > int(bv["byteLength"]):
                errors.append(f"accessor {ai}: data exceeds bufferView")
            if int(bv.get("byteOffset", 0)) + int(bv["byteLength"]) > len(bin_data):
                errors.append(f"bufferView {a['bufferView']}: data exceeds BIN chunk")
            if a.get("min") is not None and not all(math.isfinite(v) for v in list(a["min"]) + list(a["max"])):
                errors.append(f"accessor {ai}: non-finite min/max")
            arr = read_accessor(gltf, bin_data, ai)
            if arr.shape[0] != int(a["count"]):
                errors.append(f"accessor {ai}: count mismatch")
            if a["type"] == "VEC3" and "min" in a:
                if not np.allclose(arr.min(axis=0), a["min"], atol=1e-4) or not np.allclose(arr.max(axis=0), a["max"], atol=1e-4):
                    errors.append(f"accessor {ai}: min/max not consistent with data")
        except Exception as exc:
            errors.append(f"accessor {ai}: {exc}")
    for bv in gltf.get("bufferViews", []):
        if int(bv.get("byteOffset", 0)) + int(bv["byteLength"]) > len(bin_data):
            errors.append("bufferView exceeds BIN chunk")
    for img in gltf.get("images", []):
        try:
            bv = gltf["bufferViews"][img["bufferView"]]
            o = int(bv.get("byteOffset", 0))
            raw = bin_data[o:o + int(bv["byteLength"])]
            pil = Image.open(io.BytesIO(raw))
            pil.load()
        except Exception as exc:
            errors.append(f"image {img.get('name')}: {exc}")
    if gltf.get("extensionsRequired"):
        errors.append(f"extensionsRequired not expected: {gltf['extensionsRequired']}")
    bad_ext = [e for e in gltf.get("extensionsUsed", []) if e not in ("KHR_materials_clearcoat",)]
    if bad_ext:
        errors.append(f"unexpected extensionsUsed: {bad_ext}")
    return errors


def validate_vehicle(fin, src, spec):
    """Semantic checks on a converted car GLB against its LHD source analysis."""
    errors = []
    checks = {}
    nodes = fin["nodes"]
    required = ("Body", "Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR", "Steering_Wheel")
    missing = [r for r in required if r not in nodes]
    if missing:
        return [f"missing nodes: {missing}"], {"ok": False}
    x = {w: nodes[w]["translation"][0] for w in ("Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR")}
    if not (x["Wheel_FL"] > 0.05 and x["Wheel_RL"] > 0.05):
        errors.append(f"left wheels not at +X: {x}")
    if not (x["Wheel_FR"] < -0.05 and x["Wheel_RR"] < -0.05):
        errors.append(f"right wheels not at -X: {x}")
    for nm, ni in nodes.items():
        for s in ni["scale"]:
            if s < 0 or abs(s - 1.0) > 1e-6:
                errors.append(f"node {nm} has non-unit/negative scale {ni['scale']}")
    sw = nodes["Steering_Wheel"]
    swc = [(sw["bounds"]["min"][k] + sw["bounds"]["max"][k]) * 0.5 for k in range(3)]
    if not (sw["translation"][0] < -0.05 and swc[0] < -0.05):
        errors.append(f"steering wheel not on right-hand side (x={sw['translation'][0]}, center_x={round(swc[0], 3)})")
    if not (sw["translation"][2] > 0.0):
        errors.append(f"steering wheel z={sw['translation'][2]} not in front half (front +Z expected)")
    checks["steering_wheel_x"] = round(sw["translation"][0], 4)
    checks["steering_wheel_center_x"] = round(swc[0], 4)
    checks["wheel_x"] = {k: round(v, 4) for k, v in x.items()}
    wheel_rot_ok = True
    for wn in ("Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"):
        q = nodes[wn]["rotation"]
        if not (abs(q[0]) < 1e-5 and abs(q[1]) < 1e-5 and abs(q[2]) < 1e-5 and abs(abs(q[3]) - 1.0) < 1e-5):
            wheel_rot_ok = False
            errors.append(f"{wn} rotation is not identity after wheel-handedness bake: {q}")
    if nodes["Wheel_FL"]["mesh"] == nodes["Wheel_FR"]["mesh"]:
        errors.append("Wheel_FL and Wheel_FR still share one mesh (left-wheel bake failed)")
    checks["wheel_rotations_identity"] = wheel_rot_ok

    wa, sa = fin["winding"]["agreement"], src["winding"]["agreement"]
    checks["normal_winding_agreement"] = wa
    checks["source_normal_winding_agreement"] = sa
    if wa < 0.90:
        errors.append(f"normal/winding agreement too low: {wa}")
    if wa < sa - 0.02:
        errors.append(f"normal/winding agreement dropped after mirror: {sa} -> {wa}")
    fv, sv = fin["body_winding"]["signed_volume"], src["body_winding"]["signed_volume"]
    checks["signed_volume_body"] = fv
    checks["source_signed_volume_body"] = sv
    if abs(sv) > 1e-3:
        if sv > 0 and not (fv > 0 and abs(fv - sv) <= max(0.05, abs(sv) * 0.02)):
            errors.append(f"body signed volume mismatch after mirror: source {sv} final {fv} (winding flipped?)")
        if sv < 0 and not (fv < 0 and abs(fv - sv) <= max(0.05, abs(sv) * 0.02)):
            errors.append(f"body signed volume mismatch after mirror: source {sv} final {fv}")
    fin_p = fin["plate"]
    src_p = src.get("plate")
    if src_p is not None:
        if fin_p is None:
            errors.append("source had a Plate primitive but final GLB does not")
        else:
            upright = []
            for side in ("front", "rear"):
                s_side = src_p[side]
                f_side = fin_p[side]
                if s_side.get("present") and not f_side.get("present"):
                    errors.append(f"{side} plate disappeared")
                    continue
                if not f_side.get("present"):
                    continue
                n = f_side["normal"]
                if side == "front" and n[2] <= 0.2:
                    errors.append(f"front plate normal not outward (+Z): {n}")
                if side == "rear" and n[2] >= -0.2:
                    errors.append(f"rear plate normal not outward (-Z): {n}")
                if f_side.get("uv_upright") is not True:
                    errors.append(f"{side} plate UVs not upright (u_along_right={f_side.get('uv_u_along_viewer_right')}, v_down={f_side.get('uv_v_down')})")
                upright.append(bool(f_side.get("uv_upright")))
                # mirrored position check: center.x should be negated vs source
                if abs(f_side["center"][0] + s_side["center"][0]) > 0.005 or abs(f_side["center"][2] - s_side["center"][2]) > 0.02:
                    errors.append(f"{side} plate center not mirrored as expected: src {s_side['center']} -> {f_side['center']}")
            checks["plate_uv_upright"] = all(upright) if upright else None
    if fin["has_skins_or_animations"]:
        errors.append("unexpected skins/animations in output")
    checks["ok"] = not errors
    return errors, checks


# ---------------------------------------------------------------------------
# Manifest assembly
# ---------------------------------------------------------------------------

GODOT_AXES_NOTE = (
    "Godot 4's glTF importer keeps glTF axes 1:1 (right-handed, +Y up, +Z toward the viewer; no axis swap, "
    "no mirror, no extra rotation). The source cars and these RHD conversions have their nose at +Z, so in "
    "Godot the nose also points along +Z. Godot's own forward for cameras and Node3D.look_at is -Z, so the "
    "model is 'backwards' relative to Godot's -Z convention: rotate PI about Y to get -Z forward, or drive "
    "along the +Z basis vector. With front = +Z, the car's left side is +X and its right side is -X; the "
    "driver (steering wheel) sits at -X (right-hand drive).")

GODOT_WHEEL_SUFFIX_QUIRK = (
    "Godot 4.x's scene importer treats node names ending in '_Wheel' / '-Wheel' (case-insensitive) as a "
    "VehicleWheel3D import hint: the glTF node 'Steering_Wheel' imports as a VehicleWheel3D named 'Steering' "
    "with a child MeshInstance3D also named 'Steering' (likewise 'Spare_Wheel' -> 'Spare'). Wheel_FL/FR/RL/RR "
    "do not end in '_Wheel' and import as plain MeshInstance3D nodes. Use godot.imported_node_paths below, "
    "call find_child('Steering', true, false), or set 'nodes/use_name_suffixes=false' in the .glb.import file "
    "(or Project Settings > Importer Defaults) to keep a plain MeshInstance3D named 'Steering_Wheel'.")


def build_manifest_entry(spec, category, out_dir, src_path, src_info, fin, acc_report):
    rel_dir = out_dir.relative_to(ROOT).as_posix()
    file_rel = f"{rel_dir}/{spec['id']}.glb"
    nodes = fin["nodes"]

    wheels = {}
    for wn in ("Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"):
        wi = nodes[wn]
        lb, wb = wi["local_bounds"], wi["bounds"]
        radius = ((lb["max"][1] - lb["min"][1]) + (lb["max"][2] - lb["min"][2])) / 4.0
        wheels[wn] = {
            "node": wn, "node_path": wi["path"], "godot_node_path": wi["path"], "mesh": wi["mesh"],
            "axle": "front" if "_F" in wn else "rear", "side": "left" if wn.endswith("L") else "right",
            "translation": rl(wi["translation"]),
            "rotation_quat_xyzw": rl(wi["rotation"], 6),
            "center": wb["center"],
            "radius": round(float(radius), 4),
            "width": round(lb["max"][0] - lb["min"][0], 4),
            "local_bounds": lb, "bounds": wb, "triangles": wi["triangles"],
        }
    spare_wheel = None
    if "Spare_Wheel" in nodes:
        wi = nodes["Spare_Wheel"]
        lb, wb = wi["local_bounds"], wi["bounds"]
        spare_wheel = {
            "node": "Spare_Wheel", "node_path": wi["path"], "mesh": wi["mesh"],
            "godot_node_path": "Body/Spare", "godot_mesh_node_path": "Body/Spare/Spare",
            "translation": rl(wi["translation"]), "rotation_quat_xyzw": rl(wi["rotation"], 6),
            "center": wb["center"], "radius": round(((lb["max"][1] - lb["min"][1]) + (lb["max"][2] - lb["min"][2])) / 4.0, 4),
            "local_bounds": lb, "bounds": wb, "triangles": wi["triangles"],
        }
    swi = nodes["Steering_Wheel"]
    swb, swl = swi["bounds"], swi["local_bounds"]
    steering = {
        "node": "Steering_Wheel", "node_path": swi["path"], "mesh": swi["mesh"],
        "godot_node_path": "Body/Steering", "godot_mesh_node_path": "Body/Steering/Steering",
        "godot_note": ("Godot 4.x default import wraps '_Wheel'-suffixed nodes in a VehicleWheel3D: the glTF node "
                       "'Steering_Wheel' becomes Node3D 'Body/Steering' (VehicleWheel3D) with child "
                       "'Body/Steering/Steering' (MeshInstance3D). With nodes/use_name_suffixes=false it stays "
                       "'Body/Steering_Wheel' (MeshInstance3D)."),
        "translation": rl(swi["translation"]), "rotation_quat_xyzw": rl(swi["rotation"], 6),
        "center": swb["center"], "bounds": swb, "local_bounds": swl,
        "diameter": round(max(swb["size"][1], swb["size"][2]), 4),
        "x": round(swi["translation"][0], 4),
        "side": "right" if swi["translation"][0] < 0 else "left",
        "side_rule": "front = +Z, so car right = -X; steering wheel x < 0 means right-hand drive",
        "triangles": swi["triangles"],
    }
    wb_ = ((wheels["Wheel_FL"]["center"][2] + wheels["Wheel_FR"]["center"][2]) * 0.5
           - (wheels["Wheel_RL"]["center"][2] + wheels["Wheel_RR"]["center"][2]) * 0.5)
    wheel_radius = round(float(np.mean([wheels[w]["radius"] for w in wheels])), 4)

    mi = fin["materials"]
    plate = None
    if fin.get("plate"):
        plate = copy.deepcopy(fin["plate"])
        slug = plate_slug(spec["plate"])
        plate.update({
            "text": spec["plate"], "kind": spec["plate_kind"],
            "front_text": spec["plate"], "rear_text": spec["plate"],
            "standalone_png": f"res://assets/plates/{slug}.png",
            "standalone_png_path": f"assets/plates/{slug}.png",
        })

    bounds = fin["bounds"]
    body_bounds = nodes["Body"]["bounds"]
    modifications = [
        "Mirrored across the YZ plane from LHD to RHD (positions x -> -x, normals x -> -x, tangents (-x,y,z,-w), "
        "triangle winding reversed, node translation x -> -x, node rotation (x,y,z,w) -> (x,-y,-z,w)); no negative scale.",
        "Swapped Left/Right wheel node names (Wheel_FL <-> Wheel_FR, Wheel_RL <-> Wheel_RR) so left stays +X with front = +Z.",
        "Baked wheel handedness: left wheels (Wheel_FL, Wheel_RL) reference separate YZ-mirrored left-wheel meshes, so all four "
        "wheel nodes have identity rotation, the rim faces outboard on both sides and every wheel spins the same way about +X.",
        "Replaced license-plate texture with rendered Indian HSRP-style atlas and rebuilt Plate primitive UVs "
        f"for readable '{spec['plate']}' ({spec['plate_kind']}) front and rear.",
        "Mirrored Screens primitive UVs (u -> 1-u) so dashboard displays stay readable.",
        "Renamed scene to the vehicle id; refreshed asset copyright/extras metadata.",
    ]
    if acc_report.get("performed"):
        modifications.append("Removed accessory geometry from Body: " + ", ".join(acc_report.get("labels", []))
                             + f" ({acc_report.get('removed_triangles', 0)} triangles).")

    entry = {
        "id": spec["id"],
        "category": category,
        "display_name": spec["display_name"],
        "note": spec.get("note", ""),
        "file": file_rel,
        "res_path": "res://" + file_rel,
        "file_size_bytes": fin["file_size_bytes"],
        "file_size_mb": round(fin["file_size_bytes"] / (1024.0 * 1024.0), 2),
        "source": {
            "name": spec["source"],
            "title": spec["title"],
            "author": SRC_AUTHOR,
            "license": SRC_LICENSE,
            "license_url": SRC_LICENSE_URL,
            "url": source_url(spec["source"]),
            "page": SRC_PAGE,
            "copyright": src_info["asset"].get("copyright", ""),
            "sha256": sha256_of(src_path),
        },
        "mirrored": True,
        "rhd": True,
        "steering_side": "right",
        "front_gltf": "+Z",
        "front_godot": "+Z",
        "godot": {
            "import_axes": GODOT_AXES_NOTE,
            "front": "+Z",
            "left": "+X",
            "right": "-X",
            "up": "+Y",
            "driver_side": "-X (right-hand drive)",
            "forward_convention": "-Z is Godot's native forward; model nose is +Z (rotate PI about Y for -Z forward)",
            "root_node": fin.get("scene_name") or spec["id"],
            "root_class": "Node3D",
            "body_node": "Body",
            "body_class": "MeshInstance3D",
            "gltf_node_paths": {
                "body": nodes["Body"]["path"],
                "wheels": {k: wheels[k]["node_path"] for k in wheels},
                "steering_wheel": steering["node_path"],
                "spare_wheel": spare_wheel["node_path"] if spare_wheel else None,
            },
            "imported_node_paths": {
                "body": "Body",
                "wheels": {k: wheels[k]["godot_node_path"] for k in wheels},
                "steering_wheel": {"path": "Body/Steering", "class": "VehicleWheel3D",
                                   "mesh_child_path": "Body/Steering/Steering", "mesh_child_class": "MeshInstance3D"},
                "spare_wheel": ({"path": "Body/Spare", "class": "VehicleWheel3D",
                                 "mesh_child_path": "Body/Spare/Spare", "mesh_child_class": "MeshInstance3D"}
                                if spare_wheel else None),
            },
            "wheel_suffix_import_quirk": GODOT_WHEEL_SUFFIX_QUIRK,
        },
        "bounds": bounds,
        "body_bounds": body_bounds,
        "dimensions": {"length": bounds["size"][2], "width": bounds["size"][0], "height": bounds["size"][1]},
        "source_bounds": src_info["bounds"],
        "source_body_bounds": src_info["nodes"]["Body"]["bounds"],
        "wheelbase": round(float(wb_), 4),
        "track_front": round(wheels["Wheel_FL"]["center"][0] - wheels["Wheel_FR"]["center"][0], 4),
        "track_rear": round(wheels["Wheel_RL"]["center"][0] - wheels["Wheel_RR"]["center"][0], 4),
        "wheel_radius": wheel_radius,
        "wheels": wheels,
        "wheel_order": ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"],
        "spare_wheel": spare_wheel,
        "steering_wheel": steering,
        "paint_materials": mi["paint"],
        "paint_colors": mi["paint_colors"],
        "paint_clearcoat": mi["clearcoat"] and all(p in mi["clearcoat"] for p in mi["paint"]),
        "glass_materials": mi["glass"],
        "glass_alpha": mi["glass_alpha"],
        "emissive_lamp_materials": mi["emissive_lamps"],
        "emissive_materials": mi["emissive"],
        "lamp_materials": mi["lamp_materials"],
        "materials": mi["names"],
        "material_count": mi["count"],
        "license_plate": plate,
        "triangles": fin["triangles"],
        "mesh_count": fin["counts"]["meshes"],
        "primitive_count": fin["counts"]["primitives"],
        "image_count": fin["counts"]["images"],
        "extensions_used": fin["extensions_used"],
        "modifications": modifications,
        "accessory_removal": acc_report,
        "checks": {
            "normal_winding_agreement": fin["winding"]["agreement"],
            "source_normal_winding_agreement": src_info["winding"]["agreement"],
            "signed_volume_body_m3": fin["body_winding"]["signed_volume"],
            "source_signed_volume_body_m3": src_info["body_winding"]["signed_volume"],
            "steering_wheel_x": round(swi["translation"][0], 4),
            "wheel_x": {k: wheels[k]["translation"][0] for k in wheels},
            "plate_uv_upright": (all(plate[s].get("uv_upright") for s in ("front", "rear") if plate[s].get("present"))
                                 if plate and any(plate[s].get("present") for s in ("front", "rear")) else None),
        },
    }
    return entry


# ---------------------------------------------------------------------------
# Build orchestration
# ---------------------------------------------------------------------------

def build_vehicle(spec, out_dir, category, force_download=False, log=print):
    src_path = ensure_source(spec["source"], force_download=force_download, log=log)
    src_info = analyze_glb(src_path)
    if not (src_info["nodes"].get("Steering_Wheel", {}).get("translation", [0])[0] > 0):
        raise RuntimeError(f"{spec['source']}: source is not LHD as expected (steering wheel not at +X)")
    model = GlbModel(src_path)
    acc_report = {"performed": False, "rules": [], "labels": [], "removed_triangles": 0,
                  "removed_components": [], "removed_primitives": []}
    if spec.get("remove_accessories"):
        acc_report = remove_accessories(model, spec["remove_accessories"])
    mirror_info = mirror_model(model)
    wheel_bake = bake_wheel_handedness(model)
    screens_uv = mirror_readable_uvs(model, ("Screens",))
    plate_desc = rewrite_plate_primitive(model, spec)

    j = model.j
    orig_asset = copy.deepcopy(j.get("asset", {}))
    orig_extras = orig_asset.pop("extras", {}) if isinstance(orig_asset.get("extras"), dict) else {}
    j["asset"] = dict(orig_asset)
    j["asset"]["generator"] = ("prepare_vehicles.py (RHD mirror + Indian plates) | original generator: "
                               + str(orig_asset.get("generator", "unknown")))
    j["asset"]["copyright"] = (str(orig_asset.get("copyright", "")).strip()
                               + " | Mirrored to RHD, accessorised, and fitted with Indian plates for the Indian Driving Simulator.")
    j["asset"]["extras"] = {
        "title": spec["title"], "author": SRC_AUTHOR, "license": "CC BY 4.0",
        "licenseUrl": SRC_LICENSE_URL, "source": SRC_PAGE,
        "sourceModelUrl": source_url(spec["source"]),
        "credit": f"\"{spec['title']}\" by {SRC_AUTHOR} ({SRC_PAGE}), CC BY 4.0; mirrored to RHD and modified",
        "vehicleId": spec["id"], "category": category, "rhd": True, "mirrored": True,
        "plate": spec["plate"], "plateKind": spec["plate_kind"],
        "parentExtras": orig_extras,
    }
    scene = j["scenes"][j.get("scene", 0)]
    scene["name"] = spec["id"]

    bin_data = model.compact_and_rebuild()
    out_path = out_dir / f"{spec['id']}.glb"
    write_glb(out_path, j, bin_data)

    struct_errors = validate_glb_structure(out_path)
    fin = analyze_glb(out_path)
    errors, checks = validate_vehicle(fin, src_info, spec)
    errors = struct_errors + errors
    if errors:
        raise RuntimeError(f"{spec['id']}: validation failed:\n  - " + "\n  - ".join(errors))
    entry = build_manifest_entry(spec, category, out_dir, src_path, src_info, fin, acc_report)
    entry["checks"].update({k: v for k, v in checks.items() if k not in entry["checks"]})
    detail = {
        "id": spec["id"], "file": str(out_path.relative_to(ROOT)).replace("\\", "/"),
        "source": str(src_path.relative_to(ROOT)).replace("\\", "/"),
        "source_info": {"bounds": src_info["bounds"], "winding": src_info["winding"], "body_winding": src_info["body_winding"],
                        "steering_x": src_info["nodes"]["Steering_Wheel"]["translation"][0],
                        "triangles_total": src_info["triangles"]["total"]},
        "final_info": {"bounds": fin["bounds"], "winding": fin["winding"], "body_winding": fin["body_winding"],
                       "steering_x": fin["nodes"]["Steering_Wheel"]["translation"][0],
                       "triangles_total": fin["triangles"]["total"]},
        "mirror_info": mirror_info, "wheel_bake": wheel_bake, "screens_uv_mirrored": screens_uv,
        "accessory_removal": acc_report, "checks": checks,
        "structure_errors": struct_errors, "errors": errors,
        "file_size_bytes": fin["file_size_bytes"],
    }
    return entry, detail


def write_manifest(path, entries, order):
    manifest = {vid: entries[vid] for vid in order if vid in entries}
    path.write_text(json.dumps(manifest, indent=2, ensure_ascii=True) + "\n", encoding="utf-8")
    return manifest


def build_credits(playable_entries, traffic_entries, plate_index):
    lines = []
    lines.append("# Vehicle, traffic and registration-plate credits (Vinish.Dev, CC BY 4.0)")
    lines.append("")
    lines.append("The 3D car models below are by **Vinish.Dev** - \"Free Realistic Car 3D Models\" -")
    lines.append(f"licensed under [CC BY 4.0]({SRC_LICENSE_URL}) (attribution: `{SRC_LICENSE}`).")
    lines.append("")
    lines.append(f"- Source page: {SRC_PAGE}")
    lines.append(f"- License: {SRC_LICENSE_URL}")
    lines.append("")
    lines.append("## Modifications applied to every vehicle model")
    lines.append("")
    lines.append("Done by `tools/prepare_vehicles.py` (this project), not by the original author:")
    lines.append("")
    lines.append("1. Mirrored across the YZ plane to convert left-hand drive to right-hand drive (positions/normals x negated, "
                 "tangents (-x,y,z,-w), triangle winding reversed, node translation.x negated, node rotation (x,y,z,w) -> (x,-y,-z,w)); "
                 "the steering wheel and driver sit on the right (-X) with the nose facing +Z.")
    lines.append("2. Renamed `Wheel_FL`/`Wheel_FR` and `Wheel_RL`/`Wheel_RR` nodes to keep left = +X after mirroring, and baked the "
                 "left-wheel 180-degree flip into separate mirrored left-wheel meshes so every wheel node has identity rotation.")
    lines.append("3. Replaced the license-plate texture with a rendered Indian HSRP-style front/rear atlas and rebuilt the `Plate` "
                 "primitive UVs so the registration mark reads correctly on both plates.")
    lines.append("4. Mirrored the `Screens` primitive UVs so dashboard text stays readable.")
    lines.append("5. Renamed the glTF scene to the game id, added metadata (copyright/extras) and, where noted, removed accessory geometry.")
    lines.append("")
    for title, entries in (("Playable cars (`assets/vehicles/`)", playable_entries),
                           ("Traffic cars (`assets/traffic_vehicles/`)", traffic_entries)):
        lines.append(f"## {title}")
        lines.append("")
        lines.append("| Game id | Source model (title) | Author | Source URL | License | Registration plate | Extra modifications |")
        lines.append("| --- | --- | --- | --- | --- | --- | --- |")
        for e in entries:
            extra = ["RHD mirror, wheel-name swap, Indian plate atlas, Screens UV mirror"]
            ar = e.get("accessory_removal") or {}
            if ar.get("performed"):
                extra.append("removed " + ", ".join(ar.get("labels", [])) + f" ({ar.get('removed_triangles', 0)} triangles)")
            lines.append("| `{}` | {} ({}) | {} | {} | {} ({}) | {} ({}) | {} |".format(
                e["id"], e["source"]["title"], e["source"]["name"], e["source"]["author"],
                e["source"]["url"], SRC_LICENSE, SRC_LICENSE_URL,
                e["license_plate"]["text"] if e.get("license_plate") else "-",
                e["license_plate"]["kind"] if e.get("license_plate") else "-",
                "; ".join(extra)))
        lines.append("")
    lines.append("## Indian registration plates (`assets/plates/`)")
    lines.append("")
    lines.append("Original artwork generated procedurally by this project (`tools/prepare_vehicles.py`, PIL renderer): "
                 "HSRP-inspired white private / yellow commercial / green electric plates with blue `IND` strip and "
                 "Ashoka Chakra, embossed lettering, snap-lock rivets and a fictional laser PIN. All registration "
                 "marks are fictional Karnataka (`KA`) numbers for the simulator.")
    lines.append("")
    lines.append("| File | Text | Kind | Used by |")
    lines.append("| --- | --- | --- | --- |")
    for p in plate_index["plates"]:
        lines.append("| `{}` | {} | {} | {} |".format(
            p["path"], p["text"], p["kind"], ", ".join(p["vehicles"]) if p["vehicles"] else "catalog variant"))
    lines.append("")
    return "\n".join(lines) + "\n"


# ---------------------------------------------------------------------------
# Catalog plates (assets/plates)
# ---------------------------------------------------------------------------

def build_plate_catalog():
    """Render standalone Indian plates and write assets/plates/index.json."""
    PLATES_DIR.mkdir(parents=True, exist_ok=True)
    records, by_text = [], {}
    used_slugs = set()

    def add(text, kind, vehicles, category, note):
        slug = plate_slug(text)
        if slug in used_slugs:
            raise ValueError(f"duplicate plate slug {slug}")
        used_slugs.add(slug)
        img = render_indian_plate(text, kind, PLATE_CATALOG_W, PLATE_CATALOG_H)
        out = PLATES_DIR / f"{slug}.png"
        img.save(out, format="PNG", optimize=True)
        bg = {"private": "white", "commercial": "yellow", "ev": "green"}[kind]
        tc = {"private": "black", "commercial": "black", "ev": "white"}[kind]
        rec = {"id": slug, "text": text, "kind": kind, "background": bg, "text_color": tc,
               "file": f"res://assets/plates/{slug}.png", "path": f"assets/plates/{slug}.png",
               "width": PLATE_CATALOG_W, "height": PLATE_CATALOG_H, "vehicles": vehicles,
               "usage": category, "note": note}
        records.append(rec)
        by_text[text] = {"id": slug, "file": rec["file"], "path": rec["path"], "vehicles": vehicles, "kind": kind}

    for spec in PLAYABLE_VEHICLES:
        add(spec["plate"], spec["plate_kind"], [spec["id"]], "playable", spec["note"])
    for spec in TRAFFIC_VEHICLES:
        add(spec["plate"], spec["plate_kind"], [spec["id"]], "traffic", spec["note"])
    for extra in EXTRA_CATALOG_PLATES:
        add(extra["text"], extra["kind"], [], "variant", extra["note"])

    by_vehicle = {}
    for rec in records:
        for v in rec["vehicles"]:
            by_vehicle[v] = {"text": rec["text"], "id": rec["id"], "file": rec["file"], "path": rec["path"], "kind": rec["kind"]}
    index = {
        "generated_by": "tools/prepare_vehicles.py",
        "style": "Indian HSRP-inspired: blue IND strip with Ashoka Chakra, embossed bold condensed lettering, snap-lock rivets, laser PIN",
        "dimensions_px": [PLATE_CATALOG_W, PLATE_CATALOG_H],
        "aspect": round(PLATE_CATALOG_W / PLATE_CATALOG_H, 4),
        "note": ("Fictional Karnataka (KA) registration marks for the simulator. The same renderer produces the "
                 "front/rear plate atlases baked into every vehicle GLB (Plate material)."),
        "kinds": {"private": {"background": "white", "text_color": "black"},
                  "commercial": {"background": "yellow", "text_color": "black"},
                  "ev": {"background": "green", "text_color": "white"}},
        "plates": records,
        "by_text": by_text,
        "by_vehicle": by_vehicle,
    }
    (PLATES_DIR / "index.json").write_text(json.dumps(index, indent=2, ensure_ascii=True) + "\n", encoding="utf-8")
    return index


# ---------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------

def validate_existing(out_dir, specs, log):
    """Re-validate existing GLBs + manifest without rebuilding."""
    manifest_path = out_dir / "manifest.json"
    if not manifest_path.exists():
        return [f"{manifest_path} missing"]
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    problems = []
    for spec in specs:
        vid = spec["id"]
        glb = out_dir / f"{vid}.glb"
        if not glb.exists():
            problems.append(f"{vid}: missing {glb}")
            continue
        serr = validate_glb_structure(glb)
        fin = analyze_glb(glb)
        src = analyze_glb(ensure_source(spec["source"], log=lambda *_: None))
        errs, checks = validate_vehicle(fin, src, spec)
        errs = serr + errs
        if vid not in manifest:
            errs.append("missing from manifest")
        else:
            ent = manifest[vid]
            if ent.get("file_size_bytes") != glb.stat().st_size:
                errs.append("manifest file_size_bytes out of date")
            if ent["triangles"]["total"] != fin["triangles"]["total"]:
                errs.append("manifest triangle count out of date")
        if errs:
            problems.extend(f"{vid}: {e}" for e in errs)
            log(f"  [FAIL] {vid}: " + "; ".join(errs))
        else:
            log(f"  [ok] {vid}: {fin['triangles']['total']} tris, {fin['file_size_bytes'] / 1048576:.2f} MB, "
                f"winding {fin['winding']['agreement']:.4f}, steering x={fin['nodes']['Steering_Wheel']['translation'][0]:.3f}")
    return problems


def main(argv=None):
    ap = argparse.ArgumentParser(description="Prepare RHD Vinish.Dev cars and Indian plates for the simulator.")
    ap.add_argument("--only", default="", help="comma separated vehicle ids to rebuild (manifests stay complete)")
    ap.add_argument("--skip-traffic", action="store_true", help="do not (re)build traffic vehicles")
    ap.add_argument("--plates-only", action="store_true", help="only render assets/plates PNGs + index.json")
    ap.add_argument("--validate", action="store_true", help="validate existing outputs without rebuilding")
    ap.add_argument("--force-download", action="store_true", help="ignore cached source GLBs and download again")
    args = ap.parse_args(argv)

    WORK_DIR.mkdir(parents=True, exist_ok=True)
    only = {s.strip() for s in args.only.split(",") if s.strip()}
    log = print

    if args.plates_only:
        idx = build_plate_catalog()
        log(f"plates: wrote {len(idx['plates'])} PNGs + index.json to {PLATES_DIR}")
        return 0

    if args.validate:
        problems = []
        if not args.skip_traffic:
            log("Validating assets/vehicles ...")
            problems += validate_existing(PLAYABLE_DIR, PLAYABLE_VEHICLES, log)
            log("Validating assets/traffic_vehicles ...")
            problems += validate_existing(TRAFFIC_DIR, TRAFFIC_VEHICLES, log)
        else:
            log("Validating assets/vehicles ...")
            problems += validate_existing(PLAYABLE_DIR, PLAYABLE_VEHICLES, log)
        if problems:
            log(f"VALIDATION FAILED ({len(problems)} problems)")
            return 1
        log("All GLBs valid.")
        return 0

    PLATES_DIR.mkdir(parents=True, exist_ok=True)
    plate_index = build_plate_catalog()
    log(f"plates: {len(plate_index['plates'])} PNGs + index.json -> {PLATES_DIR.relative_to(ROOT)}")

    report = {"playable": {}, "traffic": {}, "manifest_vehicles": {}, "manifest_traffic": {}}
    all_ok = True
    for category, out_dir, specs in (("playable", PLAYABLE_DIR, PLAYABLE_VEHICLES),
                                     ("traffic", TRAFFIC_DIR, TRAFFIC_VEHICLES)):
        if category == "traffic" and args.skip_traffic:
            continue
        out_dir.mkdir(parents=True, exist_ok=True)
        entries = {}
        if only and (out_dir / "manifest.json").exists():
            try:
                entries = json.loads((out_dir / "manifest.json").read_text(encoding="utf-8"))
            except Exception:
                entries = {}
        for spec in specs:
            vid = spec["id"]
            if only and vid not in only and (out_dir / f"{vid}.glb").exists() and vid in entries:
                continue  # keep existing entry
            log(f"[{category}] building {vid} <- {spec['source']} ...")
            try:
                entry, detail = build_vehicle(spec, out_dir, category, force_download=args.force_download, log=log)
            except Exception as exc:
                all_ok = False
                log(f"  FAILED: {exc}")
                report[category][vid] = {"errors": [str(exc)]}
                continue
            entries[vid] = entry
            report[category][vid] = detail
            tr = entry["triangles"]
            log(f"  ok: {entry['file']}  {tr['total']} tris (body {tr['by_node'].get('Body', 0)}), "
                f"{entry['file_size_mb']:.2f} MB, steering x={entry['steering_wheel']['x']}, "
                f"plate '{entry['license_plate']['text']}' ({entry['license_plate']['kind']}), "
                f"winding {entry['checks']['normal_winding_agreement']:.4f} (src {entry['checks']['source_normal_winding_agreement']:.4f})")
            if detail["accessory_removal"].get("performed"):
                ar = detail["accessory_removal"]
                log(f"      accessories removed: {ar['removed_triangles']} tris; dropped prims: "
                    f"{[p['material'] for p in ar['removed_primitives']]}")
        order = [s["id"] for s in specs]
        manifest = write_manifest(out_dir / "manifest.json", entries, order)
        report["manifest_vehicles" if category == "playable" else "manifest_traffic"] = list(manifest.keys())

    # credits snippet (always complete: read manifests from disk if a category was skipped)
    playable_entries = []
    traffic_entries = []
    for out_dir, specs, dest in ((PLAYABLE_DIR, PLAYABLE_VEHICLES, playable_entries),
                                 (TRAFFIC_DIR, TRAFFIC_VEHICLES, traffic_entries)):
        mp = out_dir / "manifest.json"
        if mp.exists():
            m = json.loads(mp.read_text(encoding="utf-8"))
            for s in specs:
                if s["id"] in m:
                    dest.append(m[s["id"]])
    if playable_entries or traffic_entries:
        CREDITS_PATH.write_text(build_credits(playable_entries, traffic_entries, plate_index), encoding="utf-8")
        log(f"credits: {CREDITS_PATH.relative_to(ROOT)}")

    REPORT_PATH.write_text(json.dumps(report, indent=2, ensure_ascii=True) + "\n", encoding="utf-8")
    log(f"report: {REPORT_PATH.relative_to(ROOT)}")

    # final validation pass over everything written
    log("Validating outputs ...")
    problems = []
    if PLAYABLE_DIR.joinpath("manifest.json").exists():
        problems += validate_existing(PLAYABLE_DIR, PLAYABLE_VEHICLES, log)
    if TRAFFIC_DIR.joinpath("manifest.json").exists():
        problems += validate_existing(TRAFFIC_DIR, TRAFFIC_VEHICLES, log)
    if problems or not all_ok:
        log(f"FAILED: {len(problems)} validation problems")
        return 1
    log("All done.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
