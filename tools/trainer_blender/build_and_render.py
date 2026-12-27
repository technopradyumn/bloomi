"""
Bloomi Realistic 3D Athlete Renderer for Blender 5.3+

Reads exact 3D joint positions exported by `tools/trainer_rust` (--export-poses)
and renders seamless, smooth-shaded PBR athletic human figures with rich
3-point studio lighting, soft floor contact shadows, and accurate props.
"""

import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector


def parse_args():
    argv = sys.argv
    argv = argv[argv.index("--") + 1 :] if "--" in argv else []
    opts = {
        "poses": "tools/trainer_blender/pose_data.json",
        "out": "assets/trainer_3d",
        "only": None,
        "genders": ["female", "male"],
        "views": ["front", "side"],
        "size": 384,
        "preview_dir": None,
        "save_blend": "tools/trainer_blender/bloomi_athlete_studio.blend",
        "samples": 24,
    }
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--poses" and i + 1 < len(argv):
            opts["poses"] = argv[i + 1]; i += 2
        elif a == "--out" and i + 1 < len(argv):
            opts["out"] = argv[i + 1]; i += 2
        elif a == "--only" and i + 1 < len(argv):
            opts["only"] = [s.strip() for s in argv[i + 1].split(",") if s.strip()]; i += 2
        elif a == "--genders" and i + 1 < len(argv):
            opts["genders"] = [s.strip() for s in argv[i + 1].split(",") if s.strip()]; i += 2
        elif a == "--views" and i + 1 < len(argv):
            opts["views"] = [s.strip() for s in argv[i + 1].split(",") if s.strip()]; i += 2
        elif a == "--size" and i + 1 < len(argv):
            opts["size"] = int(argv[i + 1]); i += 2
        elif a == "--preview-dir" and i + 1 < len(argv):
            opts["preview_dir"] = argv[i + 1]; i += 2
        elif a == "--save-blend" and i + 1 < len(argv):
            opts["save_blend"] = argv[i + 1]; i += 2
        elif a == "--samples" and i + 1 < len(argv):
            opts["samples"] = int(argv[i + 1]); i += 2
        else:
            i += 1
    return opts


def r2b(v):
    return Vector((float(v[0]), -float(v[2]), float(v[1])))


def make_pbr_mat(name, base_color, roughness=0.5, metallic=0.0, sss=0.0, sheen=0.0):
    mat = bpy.data.materials.new(name=name)
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf is None:
        bsdf = mat.node_tree.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (*base_color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Subsurface Weight" in bsdf.inputs:
        bsdf.inputs["Subsurface Weight"].default_value = sss
    if "Sheen Weight" in bsdf.inputs:
        bsdf.inputs["Sheen Weight"].default_value = sheen
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.42
    return mat


def create_materials(gender):
    if gender == "female":
        return {
            "skin": make_pbr_mat("Skin_F", (0.64, 0.40, 0.29), roughness=0.42, sss=0.22),
            "top": make_pbr_mat("Top_F", (0.02, 0.34, 0.33), roughness=0.68, sheen=0.52),
            "bottom": make_pbr_mat("Bottom_F", (0.05, 0.07, 0.12), roughness=0.64, sheen=0.35),
            "accent": make_pbr_mat("Accent_F", (0.88, 0.28, 0.20), roughness=0.45),
            "hair": make_pbr_mat("Hair_F", (0.06, 0.03, 0.02), roughness=0.34, sheen=0.28),
            "shoe": make_pbr_mat("Shoe_F", (0.84, 0.86, 0.89), roughness=0.46),
            "sole": make_pbr_mat("Sole_F", (0.14, 0.16, 0.19), roughness=0.72),
            "mat": make_pbr_mat("YogaMat", (0.14, 0.44, 0.42), roughness=0.80),
            "wall": make_pbr_mat("Wall", (0.62, 0.68, 0.74), roughness=0.84),
            "wall_trim": make_pbr_mat("WallTrim", (0.36, 0.43, 0.50), roughness=0.60),
            "prop": make_pbr_mat("StudioProp", (0.28, 0.34, 0.40), roughness=0.55),
            "floor": make_pbr_mat("FloorDisc", (0.72, 0.76, 0.80), roughness=0.88),
            "eye": make_pbr_mat("Eye", (0.03, 0.02, 0.02), roughness=0.10),
        }
    return {
        "skin": make_pbr_mat("Skin_M", (0.56, 0.34, 0.24), roughness=0.44, sss=0.20),
        "top": make_pbr_mat("Top_M", (0.03, 0.16, 0.38), roughness=0.68, sheen=0.45),
        "bottom": make_pbr_mat("Bottom_M", (0.06, 0.08, 0.11), roughness=0.66, sheen=0.30),
        "accent": make_pbr_mat("Accent_M", (0.04, 0.58, 0.52), roughness=0.45),
        "hair": make_pbr_mat("Hair_M", (0.03, 0.02, 0.02), roughness=0.36, sheen=0.22),
        "shoe": make_pbr_mat("Shoe_M", (0.82, 0.84, 0.87), roughness=0.46),
        "sole": make_pbr_mat("Sole_M", (0.12, 0.14, 0.17), roughness=0.72),
        "mat": make_pbr_mat("YogaMat", (0.14, 0.44, 0.42), roughness=0.80),
        "wall": make_pbr_mat("Wall", (0.62, 0.68, 0.74), roughness=0.84),
        "wall_trim": make_pbr_mat("WallTrim", (0.36, 0.43, 0.50), roughness=0.60),
        "prop": make_pbr_mat("StudioProp", (0.28, 0.34, 0.40), roughness=0.55),
        "floor": make_pbr_mat("FloorDisc", (0.72, 0.76, 0.80), roughness=0.88),
        "eye": make_pbr_mat("Eye", (0.03, 0.02, 0.02), roughness=0.10),
    }


def add_lofted_tube(collection, name, sections, mat, segs=24, cap_ends=True):
    """Creates a single seamless, smooth organic lofted mesh across cross-sections.
    Each section is (center_vec, rx, ry, up_hint_vec_or_none)."""
    bm = bmesh.new()
    rings = []
    n = len(sections)
    for idx, (pos, rx, ry) in enumerate(sections):
        if idx == 0:
            tangent = (sections[1][0] - pos)
        elif idx == n - 1:
            tangent = (pos - sections[idx - 1][0])
        else:
            tangent = (sections[idx + 1][0] - sections[idx - 1][0])
        z_axis = tangent.normalized() if tangent.length > 1e-5 else Vector((0, 0, 1))
        ref = Vector((0, -1, 0)) if abs(z_axis.y) < 0.88 else Vector((1, 0, 0))
        x_axis = ref.cross(z_axis).normalized()
        y_axis = z_axis.cross(x_axis).normalized()
        ring = []
        for s in range(segs):
            ang = (s / segs) * math.tau
            p = pos + x_axis * (math.cos(ang) * rx) + y_axis * (math.sin(ang) * ry)
            ring.append(bm.verts.new(p))
        rings.append(ring)

    for i in range(n - 1):
        r0, r1 = rings[i], rings[i + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))

    if cap_ends:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for poly in mesh.polygons:
        poly.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    obj.data.materials.append(mat)
    mod = obj.modifiers.new(name="Subsurf", type="SUBSURF")
    mod.levels = 1
    mod.render_levels = 1
    collection.objects.link(obj)
    return obj


def add_organic_limb(collection, name, a, b, ra, rm, rb, mat, segs=20, extend=0.028):
    """Smooth continuous muscular limb with rounded hemisphere caps extending
    slightly into adjacent joints so there are ZERO seams or gaps."""
    diff = b - a
    if diff.length < 1e-4:
        return None
    d = diff.normalized()
    a_ext = a - d * extend
    b_ext = b + d * extend
    sections = [
        (a_ext - d * ra * 0.45, ra * 0.45, ra * 0.45),
        (a_ext, ra * 0.94, ra * 0.98),
        (a.lerp(b, 0.25), ra * 0.98, ra * 1.04),
        (a.lerp(b, 0.46), rm, rm * 1.06),
        (a.lerp(b, 0.72), (rm + rb) * 0.50, (rm + rb) * 0.54),
        (b_ext, rb * 0.94, rb * 0.98),
        (b_ext + d * rb * 0.45, rb * 0.45, rb * 0.45),
    ]
    return add_lofted_tube(collection, name, sections, mat, segs=segs, cap_ends=True)


def add_ellipsoid(collection, name, center, radii, mat, rot_vec=None, segs=24, rings=16):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0)
    for v in bm.verts:
        v.co.x *= radii[0]
        v.co.y *= radii[1]
        v.co.z *= radii[2]
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for poly in mesh.polygons:
        poly.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    obj.location = center
    if rot_vec is not None and rot_vec.length > 1e-4:
        obj.rotation_euler = rot_vec.to_track_quat("-Y", "Z").to_euler()
    obj.data.materials.append(mat)
    collection.objects.link(obj)
    return obj


def add_box(collection, name, center, size, mat):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= size[0]
        v.co.y *= size[1]
        v.co.z *= size[2]
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(size) * 0.08, segments=2, affect="EDGES")
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for poly in mesh.polygons:
        poly.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    obj.location = center
    obj.data.materials.append(mat)
    collection.objects.link(obj)
    return obj


def build_athlete(collection, frame, gender, mats, body_offset=Vector((0, 0, 0))):
    is_f = gender == "female"
    ls = 0.94 if is_f else 1.06

    def pt(k):
        return r2b(frame[k]) + body_offset

    pelvis = pt("pelvis")
    lumbar = pt("lumbar")
    thorax = pt("thorax")
    neck = pt("neck")
    head = pt("head")
    head_dir = r2b(frame["head_dir"]).normalized()

    l_sh, l_el, l_wr, l_ha = pt("l_sh"), pt("l_el"), pt("l_wr"), pt("l_ha")
    r_sh, r_el, r_wr, r_ha = pt("r_sh"), pt("r_el"), pt("r_wr"), pt("r_ha")
    l_hip, l_kn, l_an, l_to = pt("l_hip"), pt("l_kn"), pt("l_an"), pt("l_to")
    r_hip, r_kn, r_an, r_to = pt("r_hip"), pt("r_kn"), pt("r_an"), pt("r_to")

    sh_half = max((l_sh - r_sh).length * 0.5, 0.17)
    hip_half = max((l_hip - r_hip).length * 0.5, 0.12)

    # 1. Seamless Athletic Pelvis / Shorts Hip Block (tilted along spine so it never pokes out!)
    spine_vec = (lumbar - pelvis).normalized() if (lumbar - pelvis).length > 1e-4 else Vector((0, 0, 1))
    waist_rot = spine_vec.to_track_quat("Z", "Y").to_euler()
    pelvis_obj = add_ellipsoid(
        collection, "Pelvis_Shorts", pelvis,
        (hip_half * (1.34 if is_f else 1.24), 0.132 * ls, 0.126 * ls),
        mats["bottom"], segs=24, rings=16,
    )
    pelvis_obj.rotation_euler = waist_rot

    # 2. ONE CONTINUOUS Sculpted Anatomical Torso anchored deep inside Pelvis (ZERO gap!)
    waist_w = hip_half * (0.92 if is_f else 1.00)
    torso_sections = [
        (pelvis.lerp(lumbar, 0.08), hip_half * 1.12, 0.112 * ls),
        (pelvis.lerp(lumbar, 0.55), waist_w * 1.02, 0.102 * ls),
        (lumbar.lerp(thorax, 0.30), waist_w * 1.08, 0.110 * ls),
        (lumbar.lerp(thorax, 0.78), sh_half * 0.90, 0.124 * ls),
        (thorax, sh_half * (0.96 if is_f else 1.02), 0.126 * ls),
        (thorax.lerp(neck, 0.65), sh_half * 0.78, 0.104 * ls),
        (neck, 0.088 * ls, 0.072 * ls),
    ]
    add_lofted_tube(collection, "Torso_Seamless", torso_sections, mats["top"], segs=28)

    # Flush tilted athletic waistband collar hugging the waist along the spine
    wb = add_ellipsoid(
        collection, "Waistband", pelvis.lerp(lumbar, 0.36),
        (hip_half * 1.12, 0.112 * ls, 0.022 * ls), mats["accent"], segs=24, rings=10,
    )
    wb.rotation_euler = waist_rot

    # 3. Seamless Neck + Sculpted Head + Natural Hair + Facial Features
    add_organic_limb(collection, "Neck", thorax.lerp(neck, 0.55), head, 0.062 * ls, 0.052 * ls, 0.050 * ls, mats["skin"], extend=0.02)
    head_r = 0.106 if is_f else 0.112
    add_ellipsoid(collection, "Head", head, (head_r * 0.86, head_r * 0.96, head_r * 1.12), mats["skin"], head_dir)

    # Nose bridge & subtle eyes
    nose_pos = head + head_dir * (head_r * 0.96) + Vector((0, 0, -0.012))
    add_ellipsoid(collection, "Nose", nose_pos, (0.014, 0.022, 0.022), mats["skin"], head_dir, segs=12, rings=10)
    side_dir = head_dir.cross(Vector((0, 0, 1)))
    side_dir = Vector((1, 0, 0)) if side_dir.length < 0.05 else side_dir.normalized()
    for sgn, ename in [(-1, "Eye_L"), (1, "Eye_R")]:
        epos = head + head_dir * (head_r * 0.88) + side_dir * (sgn * head_r * 0.34) + Vector((0, 0, 0.018))
        add_ellipsoid(collection, ename, epos, (0.010, 0.010, 0.009), mats["eye"], segs=10, rings=8)

    # Full rounded hair cap + Female ponytail
    hair_pos = head - head_dir * (head_r * 0.10) + Vector((0, 0, head_r * 0.28))
    add_ellipsoid(collection, "Hair_Cap", hair_pos, (head_r * 0.93, head_r * 1.02, head_r * 0.88), mats["hair"], head_dir)
    if is_f:
        tail_root = head - head_dir * (head_r * 0.88) + Vector((0, 0, head_r * 0.18))
        tail_tip = tail_root - head_dir * 0.075 + Vector((0, 0, -0.20))
        add_organic_limb(collection, "Ponytail", tail_root, tail_tip, 0.048, 0.054, 0.024, mats["hair"], segs=14, extend=0.01)

    # 4. Seamless Muscular Arms (overlapping rounded joints -> zero wooden gaps!)
    for label, sh, el, wr, ha in [
        ("L", l_sh, l_el, l_wr, l_ha),
        ("R", r_sh, r_el, r_wr, r_ha),
    ]:
        add_ellipsoid(collection, f"Deltoid_{label}", sh, (0.068 * ls, 0.066 * ls, 0.068 * ls), mats["skin"], segs=18, rings=12)
        add_organic_limb(collection, f"UpperArm_{label}", sh, el, 0.056 * ls, 0.054 * ls, 0.043 * ls, mats["skin"])
        add_organic_limb(collection, f"Forearm_{label}", el, wr, 0.043 * ls, 0.042 * ls, 0.030 * ls, mats["skin"])
        add_organic_limb(collection, f"Hand_{label}", wr, ha, 0.032 * ls, 0.036 * ls, 0.022 * ls, mats["skin"], segs=14, extend=0.012)

    # 5. Seamless Muscular Legs & Realistic Athletic Sneakers
    calf_mat = mats["bottom"] if is_f else mats["skin"]
    for label, hip, kn, an, to in [
        ("L", l_hip, l_kn, l_an, l_to),
        ("R", r_hip, r_kn, r_an, r_to),
    ]:
        add_organic_limb(collection, f"Thigh_{label}", hip, kn, 0.094 * ls, 0.088 * ls, 0.064 * ls, mats["bottom"], extend=0.036)
        add_organic_limb(collection, f"Calf_{label}", kn, an, 0.062 * ls, 0.066 * ls, 0.040 * ls, calf_mat, extend=0.030)
        shoe_dir = (to - an).normalized() if (to - an).length > 1e-4 else Vector((0, -1, 0))
        heel = an - shoe_dir * 0.034 + Vector((0, 0, -0.012))
        tip = to + shoe_dir * 0.040
        add_organic_limb(collection, f"Shoe_{label}", heel, tip, 0.052 * ls, 0.048 * ls, 0.038 * ls, mats["shoe"], segs=16, extend=0.01)
        add_organic_limb(
            collection, f"ShoeSole_{label}",
            heel + Vector((0, 0, -0.024)), tip + Vector((0, 0, -0.020)),
            0.048 * ls, 0.046 * ls, 0.036 * ls, mats["sole"], segs=14, extend=0.008,
        )


def build_props(collection, prop, mats):
    # Soft studio floor disc anchors feet visually in every exercise
    if prop == "mat":
        add_box(collection, "Prop_Mat", Vector((0.0, -0.15, -0.016)), (1.96, 1.45, 0.030), mats["mat"])
    elif prop == "wall_back":
        add_box(collection, "Prop_WallBack", Vector((0.0, 0.34, 1.05)), (1.35, 0.08, 2.10), mats["wall"])
        add_box(collection, "Prop_WallBackTrim", Vector((0.0, 0.30, 0.05)), (1.35, 0.09, 0.10), mats["wall_trim"])
    elif prop == "wall_front":
        # Positioned cleanly at y = -0.68 so palms press directly on wall with head clearance
        add_box(collection, "Prop_WallFront", Vector((0.0, -0.71, 1.05)), (1.20, 0.07, 2.10), mats["wall"])
        add_box(collection, "Prop_WallFrontTrim", Vector((0.0, -0.69, 0.05)), (1.20, 0.09, 0.10), mats["wall_trim"])
    elif prop == "chair":
        add_box(collection, "Prop_ChairSeat", Vector((0.0, 0.0, 0.46)), (0.54, 0.46, 0.06), mats["prop"])
        for sx in (-0.21, 0.21):
            for sy in (-0.17, 0.17):
                add_box(collection, f"Prop_ChairLeg_{sx}_{sy}", Vector((sx, sy, 0.22)), (0.045, 0.045, 0.44), mats["wall_trim"])
    elif prop == "desk":
        add_box(collection, "Prop_DeskTop", Vector((0.0, -0.46, 0.74)), (0.94, 0.42, 0.05), mats["prop"])
        add_box(collection, "Prop_DeskLegL", Vector((-0.40, -0.46, 0.36)), (0.06, 0.08, 0.72), mats["wall_trim"])
        add_box(collection, "Prop_DeskLegR", Vector((0.40, -0.46, 0.36)), (0.06, 0.08, 0.72), mats["wall_trim"])


def setup_scene(size, samples):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    if hasattr(scene, "eevee") and hasattr(scene.eevee, "taa_render_samples"):
        scene.eevee.taa_render_samples = samples
    scene.render.resolution_x = size
    scene.render.resolution_y = size
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    if "AgX" in [i.identifier for i in scene.view_settings.bl_rna.properties["view_transform"].enum_items]:
        scene.view_settings.view_transform = "AgX"
    scene.view_settings.exposure = -0.45

    world = bpy.data.worlds.new("BloomiStudioWorld")
    scene.world = world
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.78, 0.84, 0.90, 1.0)
        bg.inputs["Strength"].default_value = 0.28

    # High-contrast 3-point studio lighting for rich realistic 3D depth
    def add_area_light(name, loc, target, energy, color, light_size):
        ld = bpy.data.lights.new(name=name, type="AREA")
        ld.energy = energy
        ld.color = color
        ld.size = light_size
        lo = bpy.data.objects.new(name=name, object_data=ld)
        lo.location = loc
        lo.rotation_euler = (Vector(target) - Vector(loc)).normalized().to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(lo)

    add_area_light("KeyLight", (-2.6, -3.1, 3.8), (0, 0, 0.9), 220, (1.0, 0.95, 0.88), 2.0)
    add_area_light("FillLight", (3.2, -2.0, 2.0), (0, 0, 0.9), 52, (0.80, 0.90, 1.0), 3.0)
    add_area_light("RimLight", (0.9, 3.2, 3.1), (0, 0, 1.0), 155, (0.92, 0.97, 1.0), 1.8)

    cam_data = bpy.data.cameras.new("StudioCam")
    cam_data.lens = 50.0
    cam_obj = bpy.data.objects.new("StudioCam", cam_data)
    scene.collection.objects.link(cam_obj)
    scene.camera = cam_obj
    return scene, cam_obj


def position_camera(cam_obj, view, is_floor):
    if is_floor:
        target = Vector((0.0, 0.0, 0.42))
        loc = Vector((-1.95, -3.25, 1.48)) if view == "front" else Vector((-3.55, -0.82, 1.38))
    else:
        target = Vector((0.0, 0.0, 0.92))
        loc = Vector((-0.85, -3.72, 1.42)) if view == "front" else Vector((-3.72, -0.95, 1.40))
    cam_obj.location = loc
    cam_obj.rotation_euler = (target - loc).normalized().to_track_quat("-Z", "Y").to_euler()


def main():
    opts = parse_args()
    with open(opts["poses"], "r", encoding="utf-8") as f:
        catalog = json.load(f)

    scene, cam_obj = setup_scene(opts["size"], opts["samples"])
    saved_blend = False

    if opts["preview_dir"]:
        os.makedirs(opts["preview_dir"], exist_ok=True)

    for ex in catalog["exercises"]:
        ex_id = ex["id"]
        if opts["only"] and ex_id not in opts["only"]:
            continue

        for gender in opts["genders"]:
            gdata = ex["genders"].get(gender)
            if not gdata:
                continue
            prop = gdata["prop"]
            is_floor = bool(gdata["floor"])
            frames = gdata["frames"]
            mats = create_materials(gender)
            # Push hands directly onto wall plane for wall_front exercises
            offset = Vector((0.0, 0.04, 0.0)) if prop == "wall_front" else Vector((0.0, 0.0, 0.0))

            for view in opts["views"]:
                out_dir = os.path.join(opts["out"], gender, view)
                os.makedirs(out_dir, exist_ok=True)
                position_camera(cam_obj, view, is_floor)

                if opts["preview_dir"]:
                    mid_idx = min(len(frames) // 2, len(frames) - 1)
                    col = bpy.data.collections.new("DynamicFrame")
                    scene.collection.children.link(col)
                    build_athlete(col, frames[mid_idx], gender, mats, body_offset=offset)
                    build_props(col, prop, mats)

                    if not saved_blend and opts["save_blend"]:
                        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(opts["save_blend"]))
                        saved_blend = True

                    prev_path = os.path.abspath(os.path.join(opts["preview_dir"], f"{ex_id}_{gender}_{view}.png"))
                    scene.render.filepath = prev_path
                    bpy.ops.render.render(write_still=True)

                    for obj in list(col.objects):
                        bpy.data.objects.remove(obj, do_unlink=True)
                    bpy.data.collections.remove(col)
                else:
                    # Render frames & stitch into one horizontal RGBA PNG sprite sheet
                    size = opts["size"]
                    n_fr = len(frames)
                    sheet_pixels = [0.0] * (size * n_fr * size * 4)
                    tmp_path = os.path.abspath(os.path.join(out_dir, f"_tmp_{ex_id}.png"))

                    for fi, fr in enumerate(frames):
                        col = bpy.data.collections.new("DynamicFrame")
                        scene.collection.children.link(col)
                        build_athlete(col, fr, gender, mats, body_offset=offset)
                        build_props(col, prop, mats)

                        if not saved_blend and opts["save_blend"]:
                            bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(opts["save_blend"]))
                            saved_blend = True

                        scene.render.filepath = tmp_path
                        bpy.ops.render.render(write_still=True)

                        img = bpy.data.images.load(tmp_path, check_existing=False)
                        px = list(img.pixels[:])
                        bpy.data.images.remove(img)
                        sheet_w = size * n_fr
                        x_off = fi * size
                        for row in range(size):
                            src_start = row * size * 4
                            dst_start = (row * sheet_w + x_off) * 4
                            sheet_pixels[dst_start : dst_start + size * 4] = px[src_start : src_start + size * 4]

                        for obj in list(col.objects):
                            bpy.data.objects.remove(obj, do_unlink=True)
                        bpy.data.collections.remove(col)

                    if os.path.exists(tmp_path):
                        os.remove(tmp_path)

                    sheet_img = bpy.data.images.new(f"sheet_{ex_id}", width=size * n_fr, height=size, alpha=True)
                    sheet_img.pixels[:] = sheet_pixels
                    sheet_img.filepath_raw = os.path.abspath(os.path.join(out_dir, f"{ex_id}.png"))
                    sheet_img.file_format = "PNG"
                    sheet_img.save()
                    bpy.data.images.remove(sheet_img)

    print("BLENDER_RENDER_COMPLETE")


if __name__ == "__main__":
    main()
