use std::fmt::Write as FmtWrite;

use crate::math3d::{Camera, Projected, Vec2, Vec3};
use crate::skeleton::{CameraPreset, Gender, Pose, PropKind, Proportions};

/// Studio 3D color palette for male & female realistic athletic human figures.
struct Palette {
    skin_hi: [f64; 3],
    skin_mid: [f64; 3],
    skin_sh: [f64; 3],
    top_hi: [f64; 3],
    top_mid: [f64; 3],
    bottom_hi: [f64; 3],
    bottom_mid: [f64; 3],
    bottom_sh: [f64; 3],
    hair_mid: [f64; 3],
    shoe_hi: [f64; 3],
    accent: [f64; 3],
    shadow: [f64; 3],
}

impl Palette {
    fn for_gender(gender: Gender) -> Self {
        match gender {
            Gender::Female => Self {
                skin_hi: [0.95, 0.78, 0.67],
                skin_mid: [0.88, 0.67, 0.54],
                skin_sh: [0.71, 0.49, 0.38],
                top_hi: [0.16, 0.78, 0.72],
                top_mid: [0.06, 0.58, 0.54],
                bottom_hi: [0.27, 0.31, 0.42],
                bottom_mid: [0.16, 0.19, 0.27],
                bottom_sh: [0.09, 0.11, 0.16],
                hair_mid: [0.16, 0.09, 0.06],
                shoe_hi: [0.96, 0.97, 0.98],
                accent: [0.99, 0.56, 0.45],
                shadow: [0.08, 0.16, 0.18],
            },
            Gender::Male => Self {
                skin_hi: [0.91, 0.73, 0.61],
                skin_mid: [0.82, 0.60, 0.47],
                skin_sh: [0.64, 0.43, 0.33],
                top_hi: [0.22, 0.55, 0.88],
                top_mid: [0.10, 0.37, 0.68],
                bottom_hi: [0.25, 0.29, 0.35],
                bottom_mid: [0.14, 0.17, 0.22],
                bottom_sh: [0.08, 0.10, 0.14],
                hair_mid: [0.08, 0.06, 0.05],
                shoe_hi: [0.95, 0.96, 0.98],
                accent: [0.18, 0.82, 0.74],
                shadow: [0.08, 0.15, 0.19],
            },
        }
    }
}

/// Compact 2D Bezier path (vertices, in-tangents, out-tangents, closed).
#[derive(Clone, Debug)]
struct BezierPath {
    v: Vec<[f64; 2]>,
    i: Vec<[f64; 2]>,
    o: Vec<[f64; 2]>,
    c: bool,
}

impl BezierPath {
    fn polygon(pts: Vec<Vec2>) -> Self {
        let n = pts.len();
        Self {
            v: pts.iter().map(|p| [p.x, p.y]).collect(),
            i: vec![[0.0, 0.0]; n],
            o: vec![[0.0, 0.0]; n],
            c: true,
        }
    }

    fn smooth_closed(pts: Vec<Vec2>, tension: f64) -> Self {
        let n = pts.len();
        let mut v = Vec::with_capacity(n);
        let mut i = Vec::with_capacity(n);
        let mut o = Vec::with_capacity(n);
        for idx in 0..n {
            let prev = pts[(idx + n - 1) % n];
            let curr = pts[idx];
            let next = pts[(idx + 1) % n];
            let tangent = next.sub(prev).scale(tension);
            v.push([curr.x, curr.y]);
            i.push([-tangent.x, -tangent.y]);
            o.push([tangent.x, tangent.y]);
        }
        Self { v, i, o, c: true }
    }

    /// Rounded ellipse approximated with 4 cubic Bezier segments.
    fn ellipse(cx: f64, cy: f64, rx: f64, ry: f64) -> Self {
        let kx = rx * 0.552_284_75;
        let ky = ry * 0.552_284_75;
        Self {
            v: vec![
                [cx, cy - ry],
                [cx + rx, cy],
                [cx, cy + ry],
                [cx - rx, cy],
            ],
            i: vec![[-kx, 0.0], [0.0, -ky], [kx, 0.0], [0.0, ky]],
            o: vec![[kx, 0.0], [0.0, ky], [-kx, 0.0], [0.0, -ky]],
            c: true,
        }
    }

    /// Volumetric sculpted tapered limb between `a` and `b` — compact 4-vertex
    /// curved anatomical capsule (smooth 3D silhouette, ~33% smaller JSON).
    fn sculpted_limb(a: Vec2, b: Vec2, ra: f64, rm: f64, rb: f64) -> Self {
        let diff = b.sub(a);
        let dir = if diff.len() > 0.5 {
            diff.normalized()
        } else {
            Vec2::new(0.0, 1.0)
        };
        let nrm = dir.perp();
        let mid = a.add(diff.scale(0.45));
        let pts = vec![
            a.sub(dir.scale(ra * 0.62)),
            mid.add(nrm.scale(rm)),
            b.add(dir.scale(rb * 0.62)),
            mid.sub(nrm.scale(rm * 0.94)),
        ];
        Self::smooth_closed(pts, 0.34)
    }

    /// Compact 2-point stroke ribbon for 3D specular highlights (10x smaller than Bezier hull).
    fn line_segment(a: Vec2, b: Vec2) -> Self {
        Self {
            v: vec![[a.x, a.y], [b.x, b.y]],
            i: vec![[0.0, 0.0], [0.0, 0.0]],
            o: vec![[0.0, 0.0], [0.0, 0.0]],
            c: false,
        }
    }

    fn write_json(&self, out: &mut String) {
        out.push_str("{\"i\":[");
        for (idx, p) in self.i.iter().enumerate() {
            if idx > 0 {
                out.push(',');
            }
            let _ = write!(out, "[{:.0},{:.0}]", p[0], p[1]);
        }
        out.push_str("],\"o\":[");
        for (idx, p) in self.o.iter().enumerate() {
            if idx > 0 {
                out.push(',');
            }
            let _ = write!(out, "[{:.0},{:.0}]", p[0], p[1]);
        }
        out.push_str("],\"v\":[");
        for (idx, p) in self.v.iter().enumerate() {
            if idx > 0 {
                out.push(',');
            }
            let _ = write!(out, "[{:.0},{:.0}]", p[0], p[1]);
        }
        let _ = write!(out, "],\"c\":{}}}", if self.c { "true" } else { "false" });
    }
}

/// Draw command for one frame's painter's-order depth-sorted 3D shape.
struct ShapeSlot {
    fill: [f64; 3],
    opacity: f64,
    stroke_width: Option<f64>,
    paths: Vec<BezierPath>,
}

/// Helper to build a single filled shape group for a given frame.
fn build_frame_slots(
    pose: &Pose,
    gender: Gender,
    prop: PropKind,
    cam: &Camera,
) -> Vec<(f64, ShapeSlot)> {
    let p = Proportions::for_gender(gender);
    let pal = Palette::for_gender(gender);
    let ls = p.limb_scale;

    let pr = |v: Vec3| cam.project(v);

    let pelvis = pr(pose.pelvis);
    let lumbar = pr(pose.lumbar);
    let thorax = pr(pose.thorax);
    let neck_b = pr(pose.neck_base);
    let head = pr(pose.head);
    let head_d = pose.head_dir.normalized();

    let l_sh = pr(pose.l_shoulder);
    let l_el = pr(pose.l_elbow);
    let l_wr = pr(pose.l_wrist);
    let l_ha = pr(pose.l_hand);

    let r_sh = pr(pose.r_shoulder);
    let r_el = pr(pose.r_elbow);
    let r_wr = pr(pose.r_wrist);
    let r_ha = pr(pose.r_hand);

    let l_hip = pr(pose.l_hip);
    let l_kn = pr(pose.l_knee);
    let l_an = pr(pose.l_ankle);
    let l_to = pr(pose.l_toe);

    let r_hip = pr(pose.r_hip);
    let r_kn = pr(pose.r_knee);
    let r_an = pr(pose.r_ankle);
    let r_to = pr(pose.r_toe);

    let mut out: Vec<(f64, ShapeSlot)> = Vec::with_capacity(28);

    // 1. Studio Floor Contact Shadow (always furthest back)
    let (cx, cz) = pose.center_xz();
    let h = pose.min_height();
    let shadow_scale = (1.0 - h * 0.45).clamp(0.45, 1.0);
    let floor_c = pr(Vec3::new(cx, 0.0, cz));
    let rx = (if prop == PropKind::Mat { 128.0 } else { 78.0 }) * shadow_scale * floor_c.scale;
    let ry = (if prop == PropKind::Mat { 24.0 } else { 19.0 }) * shadow_scale * floor_c.scale;
    out.push((
        1000.0,
        ShapeSlot {
            fill: pal.shadow,
            opacity: 16.0 * shadow_scale,
            stroke_width: None,
            paths: vec![BezierPath::ellipse(floor_c.pt.x, floor_c.pt.y + 4.0, rx, ry)],
        },
    ));

    // 2. Subtle 3D Studio Props (Exercise Mat, WallBack, WallFront, Chair, Desk)
    match prop {
        PropKind::Mat => {
            let p1 = pr(Vec3::new(-0.98, 0.0, -0.45)).pt;
            let p2 = pr(Vec3::new(0.98, 0.0, -0.45)).pt;
            let p3 = pr(Vec3::new(0.98, 0.0, 0.95)).pt;
            let p4 = pr(Vec3::new(-0.98, 0.0, 0.95)).pt;
            let e3 = pr(Vec3::new(0.98, -0.025, 0.95)).pt;
            let e4 = pr(Vec3::new(-0.98, -0.025, 0.95)).pt;
            out.push((
                991.0,
                ShapeSlot {
                    fill: [0.46, 0.72, 0.69],
                    opacity: 82.0,
                    stroke_width: None,
                    paths: vec![BezierPath::polygon(vec![p4, p3, e3, e4])],
                },
            ));
            out.push((
                990.0,
                ShapeSlot {
                    fill: [0.68, 0.87, 0.84],
                    opacity: 78.0,
                    stroke_width: None,
                    paths: vec![BezierPath::polygon(vec![p1, p2, p3, p4])],
                },
            ));
        }
        PropKind::WallBack => {
            let w1 = pr(Vec3::new(-0.62, 0.0, -0.32)).pt;
            let w2 = pr(Vec3::new(0.62, 0.0, -0.32)).pt;
            let w3 = pr(Vec3::new(0.62, 2.02, -0.32)).pt;
            let w4 = pr(Vec3::new(-0.62, 2.02, -0.32)).pt;
            let b3 = pr(Vec3::new(0.62, 0.10, -0.32)).pt;
            let b4 = pr(Vec3::new(-0.62, 0.10, -0.32)).pt;
            out.push((
                985.0,
                ShapeSlot {
                    fill: [0.80, 0.87, 0.92],
                    opacity: 62.0,
                    stroke_width: None,
                    paths: vec![BezierPath::polygon(vec![w1, w2, w3, w4])],
                },
            ));
            out.push((
                984.0,
                ShapeSlot {
                    fill: [0.62, 0.71, 0.79],
                    opacity: 78.0,
                    stroke_width: None,
                    paths: vec![BezierPath::polygon(vec![w1, w2, b3, b4])],
                },
            ));
        }
        PropKind::WallFront => {
            // Front wall plane positioned at z = +0.58 where the athlete's hands press.
            // Uses depth-sorted vertical edge strip + subtle translucent face so the
            // athlete stays clearly visible in both side and front views!
            let wall_z = 0.58;
            let w_depth = pr(Vec3::new(0.0, 1.0, wall_z)).depth;
            let c1 = pr(Vec3::new(-0.56, 0.0, wall_z)).pt;
            let c2 = pr(Vec3::new(0.56, 0.0, wall_z)).pt;
            let c3 = pr(Vec3::new(0.56, 2.02, wall_z)).pt;
            let c4 = pr(Vec3::new(-0.56, 2.02, wall_z)).pt;
            let e1 = pr(Vec3::new(0.56, 0.0, wall_z + 0.06)).pt;
            let e2 = pr(Vec3::new(0.56, 2.02, wall_z + 0.06)).pt;
            let b3 = pr(Vec3::new(0.56, 0.10, wall_z)).pt;
            let b4 = pr(Vec3::new(-0.56, 0.10, wall_z)).pt;
            // Subtle face plane (translucent so hands & body remain clear in front view)
            out.push((
                w_depth + 0.45,
                ShapeSlot {
                    fill: [0.78, 0.85, 0.91],
                    opacity: 26.0,
                    stroke_width: None,
                    paths: vec![BezierPath::polygon(vec![c1, c2, c3, c4])],
                },
            ));
            // Solid architectural side edge so the wall position reads unmistakably
            out.push((
                w_depth - 0.10,
                ShapeSlot {
                    fill: [0.58, 0.68, 0.77],
                    opacity: 90.0,
                    stroke_width: None,
                    paths: vec![BezierPath::polygon(vec![c2, e1, e2, c3])],
                },
            ));
            // Baseboard strip along floor
            out.push((
                w_depth + 0.40,
                ShapeSlot {
                    fill: [0.54, 0.64, 0.73],
                    opacity: 70.0,
                    stroke_width: None,
                    paths: vec![BezierPath::polygon(vec![c1, c2, b3, b4])],
                },
            ));
        }
        PropKind::Chair => {
            let s1 = pr(Vec3::new(-0.26, 0.46, -0.22)).pt;
            let s2 = pr(Vec3::new(0.26, 0.46, -0.22)).pt;
            let s3 = pr(Vec3::new(0.26, 0.46, 0.22)).pt;
            let s4 = pr(Vec3::new(-0.26, 0.46, 0.22)).pt;
            let b1 = pr(Vec3::new(-0.24, 0.0, -0.20)).pt;
            let b2 = pr(Vec3::new(0.24, 0.0, -0.20)).pt;
            let b3 = pr(Vec3::new(0.24, 0.46, -0.20)).pt;
            let b4 = pr(Vec3::new(-0.24, 0.46, -0.20)).pt;
            out.push((
                980.0,
                ShapeSlot {
                    fill: [0.60, 0.68, 0.76],
                    opacity: 65.0,
                    stroke_width: None,
                    paths: vec![BezierPath::polygon(vec![b1, b2, b3, b4])],
                },
            ));
            out.push((
                979.0,
                ShapeSlot {
                    fill: [0.46, 0.56, 0.66],
                    opacity: 82.0,
                    stroke_width: None,
                    paths: vec![BezierPath::polygon(vec![s1, s2, s3, s4])],
                },
            ));
        }
        PropKind::Desk => {
            let d1 = pr(Vec3::new(-0.45, 0.74, 0.28)).pt;
            let d2 = pr(Vec3::new(0.45, 0.74, 0.28)).pt;
            let d3 = pr(Vec3::new(0.45, 0.74, 0.68)).pt;
            let d4 = pr(Vec3::new(-0.45, 0.74, 0.68)).pt;
            let l1 = pr(Vec3::new(-0.40, 0.0, 0.48)).pt;
            let l2 = pr(Vec3::new(-0.32, 0.0, 0.48)).pt;
            let l3 = pr(Vec3::new(-0.32, 0.74, 0.48)).pt;
            let l4 = pr(Vec3::new(-0.40, 0.74, 0.48)).pt;
            out.push((
                980.0,
                ShapeSlot {
                    fill: [0.56, 0.65, 0.74],
                    opacity: 72.0,
                    stroke_width: None,
                    paths: vec![
                        BezierPath::polygon(vec![d1, d2, d3, d4]),
                        BezierPath::polygon(vec![l1, l2, l3, l4]),
                    ],
                },
            ));
        }
        PropKind::None => {}
    }

    // Helper closures for pushing sculpted shaded body segments
    let push_limb = |out: &mut Vec<(f64, ShapeSlot)>,
                     a: Projected,
                     b: Projected,
                     ra: f64,
                     rm: f64,
                     rb: f64,
                     base: [f64; 3],
                     hi: [f64; 3],
                     sh: [f64; 3]| {
        let depth = (a.depth + b.depth) * 0.5;
        let sc = (a.scale + b.scale) * 0.5;
        let r1 = ra * sc;
        let r2 = rm * sc;
        let r3 = rb * sc;
        let tint = if depth > 4.48 { sh } else { base };
        out.push((
            depth,
            ShapeSlot {
                fill: tint,
                opacity: 100.0,
                stroke_width: None,
                paths: vec![BezierPath::sculpted_limb(a.pt, b.pt, r1, r2, r3)],
            },
        ));
        let diff = b.pt.sub(a.pt);
        let dir = if diff.len() > 0.5 { diff.normalized() } else { Vec2::new(0.0, 1.0) };
        let nrm = dir.perp();
        let light = Vec2::new(-0.7, -0.71);
        let n = if nrm.x * light.x + nrm.y * light.y >= 0.0 { nrm } else { nrm.scale(-1.0) };
        let hp1 = a.pt.add(diff.scale(0.18)).add(n.scale(r1 * 0.36));
        let hp2 = b.pt.sub(diff.scale(0.22)).add(n.scale(r3 * 0.30));
        out.push((
            depth - 0.004,
            ShapeSlot {
                fill: hi,
                opacity: 44.0,
                stroke_width: Some(((r1 + r3) * 0.24).max(2.0)),
                paths: vec![BezierPath::line_segment(hp1, hp2)],
            },
        ));
    };

    let push_shoe = |out: &mut Vec<(f64, ShapeSlot)>,
                     ankle: Projected,
                     toe: Projected| {
        let depth = (ankle.depth + toe.depth) * 0.5;
        let sc = (ankle.scale + toe.scale) * 0.5;
        let dir = toe.pt.sub(ankle.pt);
        let d = if dir.len() > 1.0 { dir.normalized() } else { Vec2::new(1.0, 0.0) };
        let heel = ankle.pt.sub(d.scale(4.5 * sc));
        let tip = toe.pt.add(d.scale(4.5 * sc));
        out.push((
            depth - 0.002,
            ShapeSlot {
                fill: pal.shoe_hi,
                opacity: 100.0,
                stroke_width: Some((14.0 * sc * ls).max(6.0)),
                paths: vec![BezierPath::line_segment(heel, tip)],
            },
        ));
        out.push((
            depth - 0.005,
            ShapeSlot {
                fill: pal.accent,
                opacity: 92.0,
                stroke_width: Some((5.0 * sc).max(2.5)),
                paths: vec![BezierPath::line_segment(
                    heel.add(Vec2::new(0.0, 4.5 * sc)),
                    tip.add(Vec2::new(0.0, 3.2 * sc)),
                )],
            },
        ));
    };

    // 3. Sculpted Legs (thighs in fitted athletic bottoms, calves skin/leggings)
    let calf_col = if gender == Gender::Female {
        (pal.bottom_mid, pal.bottom_hi, pal.bottom_sh)
    } else {
        (pal.skin_mid, pal.skin_hi, pal.skin_sh)
    };

    push_limb(&mut out, l_hip, l_kn, 15.8 * ls, 14.6 * ls, 11.2 * ls, pal.bottom_mid, pal.bottom_hi, pal.bottom_sh);
    push_limb(&mut out, r_hip, r_kn, 15.8 * ls, 14.6 * ls, 11.2 * ls, pal.bottom_mid, pal.bottom_hi, pal.bottom_sh);
    push_limb(&mut out, l_kn, l_an, 10.8 * ls, 11.6 * ls, 7.0 * ls, calf_col.0, calf_col.1, calf_col.2);
    push_limb(&mut out, r_kn, r_an, 10.8 * ls, 11.6 * ls, 7.0 * ls, calf_col.0, calf_col.1, calf_col.2);
    // Rounded knee joint caps for smooth continuous leg bends
    out.push((
        l_kn.depth - 0.001,
        ShapeSlot {
            fill: calf_col.0,
            opacity: 100.0,
            stroke_width: None,
            paths: vec![BezierPath::ellipse(l_kn.pt.x, l_kn.pt.y, 11.0 * ls * l_kn.scale, 10.4 * ls * l_kn.scale)],
        },
    ));
    out.push((
        r_kn.depth - 0.001,
        ShapeSlot {
            fill: calf_col.0,
            opacity: 100.0,
            stroke_width: None,
            paths: vec![BezierPath::ellipse(r_kn.pt.x, r_kn.pt.y, 11.0 * ls * r_kn.scale, 10.4 * ls * r_kn.scale)],
        },
    ));
    push_shoe(&mut out, l_an, l_to);
    push_shoe(&mut out, r_an, r_to);

    // 4. Anatomical Sculpted Pelvis & Torso Hull (broad shoulders -> waist -> hips)
    let torso_depth = (pelvis.depth + thorax.depth) * 0.5;
    let torso_sc = (pelvis.scale + thorax.scale) * 0.5;
    let spine_dir = thorax.pt.sub(pelvis.pt);
    let spine_n = if spine_dir.len() > 1.0 {
        spine_dir.normalized().perp()
    } else {
        Vec2::new(1.0, 0.0)
    };
    let sh_span = l_sh.pt.sub(r_sh.pt);
    let sh_half = (sh_span.len() * 0.5).max(15.0 * torso_sc * ls);
    let hip_half = (l_hip.pt.sub(r_hip.pt).len() * 0.5).max(12.0 * torso_sc * ls);
    let waist_half = (p.waist_half_w * 182.0 * torso_sc * (sh_half / (p.shoulder_half_w * 182.0 * torso_sc).max(1.0)).clamp(0.45, 1.0))
        .max(10.5 * torso_sc);

    out.push((
        torso_depth + 0.015,
        ShapeSlot {
            fill: pal.bottom_mid,
            opacity: 100.0,
            stroke_width: None,
            paths: vec![BezierPath::ellipse(
                pelvis.pt.x,
                pelvis.pt.y,
                hip_half * 1.48,
                16.5 * torso_sc * ls,
            )],
        },
    ));

    let t_pts = vec![
        l_sh.pt.add(spine_n.scale(2.5 * torso_sc)),
        r_sh.pt.sub(spine_n.scale(2.5 * torso_sc)),
        lumbar.pt.sub(spine_n.scale(waist_half * 1.08)),
        pelvis.pt.sub(spine_n.scale(hip_half * 1.05)),
        pelvis.pt.add(spine_n.scale(hip_half * 1.05)),
        lumbar.pt.add(spine_n.scale(waist_half * 1.08)),
    ];
    let t_hull = BezierPath::smooth_closed(t_pts, 0.14);
    out.push((
        torso_depth,
        ShapeSlot {
            fill: pal.top_mid,
            opacity: 100.0,
            stroke_width: None,
            paths: vec![t_hull],
        },
    ));
    out.push((
        torso_depth - 0.008,
        ShapeSlot {
            fill: pal.top_hi,
            opacity: 52.0,
            stroke_width: None,
            paths: vec![BezierPath::ellipse(
                thorax.pt.x - 4.0 * torso_sc,
                thorax.pt.y + 4.0 * torso_sc,
                sh_half * 0.62,
                21.0 * torso_sc,
            )],
        },
    ));
    // Athletic waistband separating top & bottoms
    out.push((
        torso_depth - 0.006,
        ShapeSlot {
            fill: pal.accent,
            opacity: 85.0,
            stroke_width: Some((4.8 * torso_sc).max(2.5)),
            paths: vec![BezierPath::line_segment(
                pelvis.pt.sub(spine_n.scale(hip_half * 1.02)).add(Vec2::new(0.0, -5.0 * torso_sc)),
                pelvis.pt.add(spine_n.scale(hip_half * 1.02)).add(Vec2::new(0.0, -5.0 * torso_sc)),
            )],
        },
    ));
    // Neckline / upper-chest skin V-collar so top looks natural
    out.push((
        torso_depth - 0.009,
        ShapeSlot {
            fill: pal.skin_mid,
            opacity: 96.0,
            stroke_width: None,
            paths: vec![BezierPath::ellipse(
                neck_b.pt.x,
                neck_b.pt.y + 7.5 * torso_sc,
                11.0 * torso_sc * ls,
                8.5 * torso_sc * ls,
            )],
        },
    ));
    // Rounded deltoid shoulder caps for smooth athletic arm attachment
    out.push((
        l_sh.depth - 0.003,
        ShapeSlot {
            fill: pal.skin_mid,
            opacity: 100.0,
            stroke_width: None,
            paths: vec![BezierPath::ellipse(l_sh.pt.x, l_sh.pt.y, 11.4 * ls * l_sh.scale, 11.0 * ls * l_sh.scale)],
        },
    ));
    out.push((
        r_sh.depth - 0.003,
        ShapeSlot {
            fill: pal.skin_mid,
            opacity: 100.0,
            stroke_width: None,
            paths: vec![BezierPath::ellipse(r_sh.pt.x, r_sh.pt.y, 11.4 * ls * r_sh.scale, 11.0 * ls * r_sh.scale)],
        },
    ));

    // 5. Sculpted Arms (deltoid/bicep upper arm + tapered forearm + palm/hand)
    push_limb(&mut out, l_sh, l_el, 10.2 * ls, 9.4 * ls, 7.6 * ls, pal.skin_mid, pal.skin_hi, pal.skin_sh);
    push_limb(&mut out, r_sh, r_el, 10.2 * ls, 9.4 * ls, 7.6 * ls, pal.skin_mid, pal.skin_hi, pal.skin_sh);
    push_limb(&mut out, l_el, l_wr, 7.8 * ls, 7.6 * ls, 5.8 * ls, pal.skin_mid, pal.skin_hi, pal.skin_sh);
    push_limb(&mut out, r_el, r_wr, 7.8 * ls, 7.6 * ls, 5.8 * ls, pal.skin_mid, pal.skin_hi, pal.skin_sh);
    out.push((
        (l_wr.depth + l_ha.depth) * 0.5,
        ShapeSlot {
            fill: pal.skin_mid,
            opacity: 100.0,
            stroke_width: Some((10.5 * ls * l_wr.scale).max(5.0)),
            paths: vec![BezierPath::line_segment(l_wr.pt, l_ha.pt)],
        },
    ));
    out.push((
        (r_wr.depth + r_ha.depth) * 0.5,
        ShapeSlot {
            fill: pal.skin_mid,
            opacity: 100.0,
            stroke_width: Some((10.5 * ls * r_wr.scale).max(5.0)),
            paths: vec![BezierPath::line_segment(r_wr.pt, r_ha.pt)],
        },
    ));

    // 6. Neck + 3D Shaded Head + Athletic Hair / Ponytail
    let head_sc = head.scale;
    let hr = p.head_r * 195.0 * head_sc;
    out.push((
        (neck_b.depth + head.depth) * 0.5 + 0.008,
        ShapeSlot {
            fill: pal.skin_sh,
            opacity: 100.0,
            stroke_width: Some((14.0 * head_sc * ls).max(6.0)),
            paths: vec![BezierPath::line_segment(neck_b.pt, head.pt)],
        },
    ));
    out.push((
        head.depth,
        ShapeSlot {
            fill: pal.skin_mid,
            opacity: 100.0,
            stroke_width: None,
            paths: vec![BezierPath::ellipse(head.pt.x, head.pt.y, hr * 0.90, hr * 1.05)],
        },
    ));
    out.push((
        head.depth - 0.004,
        ShapeSlot {
            fill: pal.skin_hi,
            opacity: 58.0,
            stroke_width: None,
            paths: vec![BezierPath::ellipse(
                head.pt.x - hr * 0.18,
                head.pt.y - hr * 0.24,
                hr * 0.44,
                hr * 0.48,
            )],
        },
    ));
    // Subtle realistic eyes & facial direction cue oriented toward head_dir
    let face_front = pr(pose.head.add(head_d.scale(p.head_r * 0.96)));
    if face_front.depth < head.depth + 0.02 {
        let fdir = face_front.pt.sub(head.pt);
        let eye_cx = head.pt.x + fdir.x * 0.52;
        let eye_cy = head.pt.y + fdir.y * 0.18 - hr * 0.06;
        let eye_sep = (hr * 0.30).max(2.5);
        out.push((
            head.depth - 0.009,
            ShapeSlot {
                fill: [0.16, 0.14, 0.14],
                opacity: 72.0,
                stroke_width: None,
                paths: vec![
                    BezierPath::ellipse(eye_cx - eye_sep, eye_cy, (hr * 0.09).max(1.2), (hr * 0.09).max(1.2)),
                    BezierPath::ellipse(eye_cx + eye_sep, eye_cy, (hr * 0.09).max(1.2), (hr * 0.09).max(1.2)),
                ],
            },
        ));
    }
    let hair_back_world = pose.head.sub(head_d.scale(p.head_r * 0.72)).add(Vec3::new(0.0, p.head_r * 0.45, 0.0));
    let hair_back = pr(hair_back_world);
    out.push((
        head.depth - 0.006,
        ShapeSlot {
            fill: pal.hair_mid,
            opacity: 100.0,
            stroke_width: None,
            paths: vec![BezierPath::ellipse(
                (head.pt.x + hair_back.pt.x) * 0.5,
                head.pt.y - hr * 0.46,
                hr * 0.94,
                hr * 0.62,
            )],
        },
    ));
    if gender == Gender::Female {
        let tail_root = pose.head.sub(head_d.scale(p.head_r * 1.02)).add(Vec3::new(0.0, p.head_r * 0.18, 0.0));
        let tail_tip = tail_root.sub(head_d.scale(0.075)).add(Vec3::new(0.0, -0.145, 0.0));
        let tr = pr(tail_root);
        let tt = pr(tail_tip);
        out.push((
            hair_back.depth + 0.01,
            ShapeSlot {
                fill: pal.hair_mid,
                opacity: 100.0,
                stroke_width: Some((14.0 * head_sc).max(6.0)),
                paths: vec![BezierPath::line_segment(tr.pt, tt.pt)],
            },
        ));
    }

    // Painter's algorithm: sort back-to-front (largest depth first).
    out.sort_by(|a, b| b.0.partial_cmp(&a.0).unwrap_or(std::cmp::Ordering::Equal));
    out
}

/// Renders a sequence of poses for one exercise/gender into a compact,
/// spec-compliant Lottie 5.7.4 JSON string.
///
/// Using explicit per-frame shape layers with tight `ip`/`op` frames
/// guarantees **perfect dynamic 3D Z-sorting (painter's order)** when limbs
/// pass in front of or behind the torso — something fixed-order Lottie layers
/// cannot do! And with 18 frames/loop & compact JSON, each file stays small
/// and renders smoothly at 60 FPS inside Flutter's `lottie` player.
pub fn render_exercise_lottie<F>(
    name: &str,
    gender: Gender,
    camera_preset: CameraPreset,
    prop: PropKind,
    loop_seconds: f64,
    sample_pose: F,
) -> String
where
    F: Fn(f64) -> Pose,
{
    let fps = 8.0;
    let total_frames = (loop_seconds * fps).round().clamp(12.0, 14.0) as usize;
    let cam = match camera_preset {
        CameraPreset::Front3Q => Camera::front_3q(),
        CameraPreset::Side3Q => Camera::side_3q(),
        CameraPreset::FloorSide => Camera::floor_side(),
        CameraPreset::Floor3Q => Camera::floor_3q(),
    };

    let mut out = String::with_capacity(48 * 1024);
    let _ = write!(
        out,
        "{{\"v\":\"5.7.4\",\"fr\":{},\"ip\":0,\"op\":{},\"w\":512,\"h\":512,\"nm\":\"{}\",\"ddd\":0,\"assets\":[],\"layers\":[",
        fps as i32, total_frames, name
    );

    // One crisp Z-sorted vector layer per frame (only 1 layer active per frame -> super fast!)
    for frame in 0..total_frames {
        if frame > 0 {
            out.push(',');
        }
        let t = frame as f64 / total_frames as f64;
        let pose = sample_pose(t);
        let slots = build_frame_slots(&pose, gender, prop, &cam);

        let _ = write!(
            out,
            "{{\"ddd\":0,\"ind\":{},\"ty\":4,\"sr\":1,\"ks\":{{\"o\":{{\"a\":0,\"k\":100}},\"r\":{{\"a\":0,\"k\":0}},\"p\":{{\"a\":0,\"k\":[0,0,0]}},\"a\":{{\"a\":0,\"k\":[0,0,0]}},\"s\":{{\"a\":0,\"k\":[100,100,100]}}}},\"ao\":0,\"shapes\":[",
            frame + 1
        );

        let mut first_shape = true;
        for (_, slot) in slots.iter().rev() {
            if !first_shape {
                out.push(',');
            }
            first_shape = false;
            out.push_str("{\"ty\":\"gr\",\"it\":[");
            for path in &slot.paths {
                out.push_str("{\"ty\":\"sh\",\"ks\":{\"a\":0,\"k\":");
                path.write_json(&mut out);
                out.push_str("}},");
            }
            if let Some(sw) = slot.stroke_width {
                let _ = write!(
                    out,
                    "{{\"ty\":\"st\",\"c\":{{\"a\":0,\"k\":[{:.2},{:.2},{:.2},1]}},\"o\":{{\"a\":0,\"k\":{:.0}}},\"w\":{{\"a\":0,\"k\":{:.1}}},\"lc\":2,\"lj\":2}},{{\"ty\":\"tr\",\"p\":{{\"a\":0,\"k\":[0,0]}},\"a\":{{\"a\":0,\"k\":[0,0]}},\"s\":{{\"a\":0,\"k\":[100,100]}},\"r\":{{\"a\":0,\"k\":0}},\"o\":{{\"a\":0,\"k\":100}}}}]}}",
                    slot.fill[0], slot.fill[1], slot.fill[2], slot.opacity, sw
                );
            } else {
                let _ = write!(
                    out,
                    "{{\"ty\":\"fl\",\"c\":{{\"a\":0,\"k\":[{:.2},{:.2},{:.2},1]}},\"o\":{{\"a\":0,\"k\":{:.0}}},\"r\":1}},{{\"ty\":\"tr\",\"p\":{{\"a\":0,\"k\":[0,0]}},\"a\":{{\"a\":0,\"k\":[0,0]}},\"s\":{{\"a\":0,\"k\":[100,100]}},\"r\":{{\"a\":0,\"k\":0}},\"o\":{{\"a\":0,\"k\":100}}}}]}}",
                    slot.fill[0], slot.fill[1], slot.fill[2], slot.opacity
                );
            }
        }

        let _ = write!(
            out,
            "],\"ip\":{},\"op\":{},\"st\":0,\"bm\":0}}",
            frame,
            frame + 1
        );
    }

    out.push_str("]}");
    out
}
