use crate::math3d::{lerp, wave01, wave_signed, Vec3, TAU};
use crate::skeleton::{CameraPreset, ExerciseScene, Gender, Pose, PropKind, Proportions};

/// Helper: symmetric or asymmetric squat pose.
fn make_squat(g: Gender, depth: f64, stance_w: f64, arms_fwd: f64) -> Pose {
    let mut p = Pose::standing(g);
    let pr = Proportions::for_gender(g);
    let drop = depth * 0.34;
    let hip_back = -depth * 0.17;
    p.translate(Vec3::new(0.0, -drop, hip_back));
    p.l_hip.x = pr.hip_half_w + stance_w * 0.08;
    p.r_hip.x = -pr.hip_half_w - stance_w * 0.08;
    p.l_ankle = Vec3::new(pr.hip_half_w + stance_w * 0.16, 0.055, 0.0);
    p.r_ankle = Vec3::new(-pr.hip_half_w - stance_w * 0.16, 0.055, 0.0);
    p.l_toe = Vec3::new(p.l_ankle.x + stance_w * 0.06, 0.02, pr.foot_len);
    p.r_toe = Vec3::new(p.r_ankle.x - stance_w * 0.06, 0.02, pr.foot_len);
    p.l_knee = Vec3::new(
        p.l_ankle.x + depth * 0.05,
        lerp(pr.calf + 0.03, 0.44, depth),
        lerp(0.02, 0.24, depth),
    );
    p.r_knee = Vec3::new(
        p.r_ankle.x - depth * 0.05,
        lerp(pr.calf + 0.03, 0.44, depth),
        lerp(0.02, 0.24, depth),
    );
    p.bend_torso_x(depth * 0.48);
    p.set_l_arm(
        g,
        Vec3::new(0.18, lerp(-1.0, 0.12, arms_fwd), lerp(0.08, 1.0, arms_fwd)),
        Vec3::new(0.05, lerp(-1.0, 0.18, arms_fwd), lerp(0.15, 1.0, arms_fwd)),
    );
    p.set_r_arm(
        g,
        Vec3::new(-0.18, lerp(-1.0, 0.12, arms_fwd), lerp(0.08, 1.0, arms_fwd)),
        Vec3::new(-0.05, lerp(-1.0, 0.18, arms_fwd), lerp(0.15, 1.0, arms_fwd)),
    );
    p
}

/// Helper: lunge pose (`dir` = +1 left leg forward, -1 right leg forward).
fn make_lunge(g: Gender, depth: f64, left_fwd: bool) -> Pose {
    let mut p = Pose::standing(g);
    let pr = Proportions::for_gender(g);
    let drop = depth * 0.30;
    p.translate(Vec3::new(0.0, -drop, 0.0));
    let (fk, fa, ft, bk, ba, bt) = if left_fwd {
        (
            Vec3::new(pr.hip_half_w, lerp(0.45, 0.42, depth), lerp(0.05, 0.38, depth)),
            Vec3::new(pr.hip_half_w, 0.055, lerp(0.0, 0.42, depth)),
            Vec3::new(pr.hip_half_w, 0.02, lerp(pr.foot_len, 0.56, depth)),
            Vec3::new(-pr.hip_half_w, lerp(0.44, 0.12, depth), lerp(0.0, -0.20, depth)),
            Vec3::new(-pr.hip_half_w, lerp(0.055, 0.08, depth), lerp(0.0, -0.52, depth)),
            Vec3::new(-pr.hip_half_w, 0.02, lerp(pr.foot_len, -0.44, depth)),
        )
    } else {
        (
            Vec3::new(pr.hip_half_w, lerp(0.44, 0.12, depth), lerp(0.0, -0.20, depth)),
            Vec3::new(pr.hip_half_w, lerp(0.055, 0.08, depth), lerp(0.0, -0.52, depth)),
            Vec3::new(pr.hip_half_w, 0.02, lerp(pr.foot_len, -0.44, depth)),
            Vec3::new(-pr.hip_half_w, lerp(0.45, 0.42, depth), lerp(0.05, 0.38, depth)),
            Vec3::new(-pr.hip_half_w, 0.055, lerp(0.0, 0.42, depth)),
            Vec3::new(-pr.hip_half_w, 0.02, lerp(pr.foot_len, 0.56, depth)),
        )
    };
    p.l_knee = fk;
    p.l_ankle = fa;
    p.l_toe = ft;
    p.r_knee = bk;
    p.r_ankle = ba;
    p.r_toe = bt;
    p.bend_torso_x(depth * 0.18);
    p.set_l_arm(
        g,
        Vec3::new(0.18, -0.85, if left_fwd { -0.35 } else { 0.45 } * depth),
        Vec3::new(0.06, -0.35, 0.85),
    );
    p.set_r_arm(
        g,
        Vec3::new(-0.18, -0.85, if left_fwd { 0.45 } else { -0.35 } * depth),
        Vec3::new(-0.06, -0.35, 0.85),
    );
    p
}

/// Helper: high plank / push-up body aligned along Z axis (`+Z` = head forward).
fn make_plank(g: Gender, depth: f64, hand_w: f64, knees_down: bool) -> Pose {
    let mut p = Pose::standing(g);
    let piv = p.pelvis;
    // Rotate body forward 90 deg so head points along +Z and feet along -Z
    p.rotate_around_x(piv, 1.48 - depth * 0.16);
    p.translate(Vec3::new(0.0, -p.pelvis.y + lerp(0.48, 0.24, depth), 0.0));
    let sh_y = lerp(0.56, 0.26, depth);
    p.l_shoulder.y = sh_y;
    p.r_shoulder.y = sh_y;
    p.thorax.y = sh_y - 0.03;
    p.neck_base.y = sh_y + 0.02;
    p.head.y = sh_y + 0.08;
    p.head_dir = Vec3::new(0.0, -0.8, 0.6).normalized();

    let el_out = hand_w * 0.22 + depth * 0.22;
    let hand_x = hand_w;
    p.l_elbow = Vec3::new(p.l_shoulder.x + el_out, lerp(0.32, 0.28, depth), p.l_shoulder.z - depth * 0.12);
    p.r_elbow = Vec3::new(p.r_shoulder.x - el_out, lerp(0.32, 0.28, depth), p.r_shoulder.z - depth * 0.12);
    p.l_wrist = Vec3::new(hand_x, 0.04, p.l_shoulder.z + 0.04);
    p.r_wrist = Vec3::new(-hand_x, 0.04, p.r_shoulder.z + 0.04);
    p.l_hand = Vec3::new(hand_x, 0.02, p.l_wrist.z + 0.09);
    p.r_hand = Vec3::new(-hand_x, 0.02, p.r_wrist.z + 0.09);

    if knees_down {
        p.l_knee = Vec3::new(0.12, 0.07, p.pelvis.z - 0.36);
        p.r_knee = Vec3::new(-0.12, 0.07, p.pelvis.z - 0.36);
        p.l_ankle = Vec3::new(0.12, 0.26, p.pelvis.z - 0.66);
        p.r_ankle = Vec3::new(-0.12, 0.26, p.pelvis.z - 0.66);
        p.l_toe = Vec3::new(0.12, 0.22, p.pelvis.z - 0.74);
        p.r_toe = Vec3::new(-0.12, 0.22, p.pelvis.z - 0.74);
    } else {
        p.l_ankle.y = 0.08;
        p.r_ankle.y = 0.08;
        p.l_toe.y = 0.02;
        p.r_toe.y = 0.02;
    }
    p
}

/// Helper: supine (lying flat on back on mat, head toward +Z).
fn make_supine(g: Gender) -> Pose {
    let mut p = Pose::standing(g);
    let piv = p.pelvis;
    p.rotate_around_x(piv, -std::f64::consts::FRAC_PI_2);
    p.translate(Vec3::new(0.0, -p.pelvis.y + 0.11, 0.0));
    p.head_dir = Vec3::new(0.0, 1.0, 0.0);
    p
}

/// Helper: prone (lying face down on mat, head toward +Z).
fn make_prone(g: Gender) -> Pose {
    let mut p = Pose::standing(g);
    let piv = p.pelvis;
    p.rotate_around_x(piv, std::f64::consts::FRAC_PI_2);
    p.translate(Vec3::new(0.0, -p.pelvis.y + 0.10, 0.0));
    p.head_dir = Vec3::new(0.0, -1.0, 0.0);
    p
}

/// Helper: all-fours quadruped pose (hands & knees on mat).
fn make_all_fours(g: Gender) -> Pose {
    let mut p = Pose::standing(g);
    let pr = Proportions::for_gender(g);
    p.pelvis = Vec3::new(0.0, 0.48, -0.26);
    p.lumbar = Vec3::new(0.0, 0.50, -0.06);
    p.thorax = Vec3::new(0.0, 0.51, 0.16);
    p.neck_base = Vec3::new(0.0, 0.52, 0.30);
    p.head = Vec3::new(0.0, 0.54, 0.46);
    p.head_dir = Vec3::new(0.0, -0.35, 0.94).normalized();
    p.l_shoulder = Vec3::new(pr.shoulder_half_w * 0.85, 0.50, 0.24);
    p.r_shoulder = Vec3::new(-pr.shoulder_half_w * 0.85, 0.50, 0.24);
    p.l_elbow = Vec3::new(p.l_shoulder.x, 0.27, 0.24);
    p.r_elbow = Vec3::new(p.r_shoulder.x, 0.27, 0.24);
    p.l_wrist = Vec3::new(p.l_shoulder.x, 0.04, 0.25);
    p.r_wrist = Vec3::new(p.r_shoulder.x, 0.04, 0.25);
    p.l_hand = Vec3::new(p.l_shoulder.x, 0.02, 0.33);
    p.r_hand = Vec3::new(p.r_shoulder.x, 0.02, 0.33);
    p.l_hip = Vec3::new(pr.hip_half_w, 0.46, -0.26);
    p.r_hip = Vec3::new(-pr.hip_half_w, 0.46, -0.26);
    p.l_knee = Vec3::new(pr.hip_half_w, 0.07, -0.26);
    p.r_knee = Vec3::new(-pr.hip_half_w, 0.07, -0.26);
    p.l_ankle = Vec3::new(pr.hip_half_w, 0.06, -0.64);
    p.r_ankle = Vec3::new(-pr.hip_half_w, 0.06, -0.64);
    p.l_toe = Vec3::new(pr.hip_half_w, 0.02, -0.72);
    p.r_toe = Vec3::new(-pr.hip_half_w, 0.02, -0.72);
    p
}

/// Helper: seated on chair at height 0.46m.
fn make_seated_chair(g: Gender) -> Pose {
    let mut p = Pose::standing(g);
    let pr = Proportions::for_gender(g);
    let seat_y = 0.50;
    p.translate(Vec3::new(0.0, seat_y - p.pelvis.y, -0.04));
    p.l_knee = Vec3::new(pr.hip_half_w, 0.46, 0.36);
    p.r_knee = Vec3::new(-pr.hip_half_w, 0.46, 0.36);
    p.l_ankle = Vec3::new(pr.hip_half_w, 0.055, 0.38);
    p.r_ankle = Vec3::new(-pr.hip_half_w, 0.055, 0.38);
    p.l_toe = Vec3::new(pr.hip_half_w, 0.02, 0.51);
    p.r_toe = Vec3::new(-pr.hip_half_w, 0.02, 0.51);
    p.set_l_arm(g, Vec3::new(0.15, -0.92, 0.25), Vec3::new(-0.08, -0.15, 0.96));
    p.set_r_arm(g, Vec3::new(-0.15, -0.92, 0.25), Vec3::new(0.08, -0.15, 0.96));
    p
}

/// Helper: seated on floor mat.
fn make_seated_floor(g: Gender) -> Pose {
    let mut p = Pose::standing(g);
    let pr = Proportions::for_gender(g);
    p.translate(Vec3::new(0.0, 0.11 - p.pelvis.y, -0.08));
    p.l_knee = Vec3::new(pr.hip_half_w + 0.04, 0.14, 0.30);
    p.r_knee = Vec3::new(-pr.hip_half_w - 0.04, 0.14, 0.30);
    p.l_ankle = Vec3::new(pr.hip_half_w + 0.02, 0.07, 0.66);
    p.r_ankle = Vec3::new(-pr.hip_half_w - 0.02, 0.07, 0.66);
    p.l_toe = Vec3::new(pr.hip_half_w + 0.02, 0.11, 0.74);
    p.r_toe = Vec3::new(-pr.hip_half_w - 0.02, 0.11, 0.74);
    p
}

/// Builds a dedicated, biomechanically accurate 3D pose for ANY of the 116 exercises.
pub fn sample_exercise_scene(id: &str, g: Gender, t: f64) -> ExerciseScene {
    let w = wave01(t);
    let s = wave_signed(t);
    let ang = t * TAU;
    let pr = Proportions::for_gender(g);

    match id {
        // ============================================================
        // 1. WARM UP (10)
        // ============================================================
        "march_in_place" => {
            let mut p = Pose::standing(g);
            let l_up = s.max(0.0);
            let r_up = (-s).max(0.0);
            p.set_l_leg(
                g,
                Vec3::new(0.04, lerp(-1.0, 0.18, l_up), lerp(0.06, 1.0, l_up)),
                Vec3::new(0.0, -1.0, lerp(0.04, -0.22, l_up)),
                Vec3::new(0.0, -0.25, 1.0),
            );
            p.set_r_leg(
                g,
                Vec3::new(-0.04, lerp(-1.0, 0.18, r_up), lerp(0.06, 1.0, r_up)),
                Vec3::new(0.0, -1.0, lerp(0.04, -0.22, r_up)),
                Vec3::new(0.0, -0.25, 1.0),
            );
            p.set_l_arm(
                g,
                Vec3::new(0.16, -0.88, -0.45 * s),
                Vec3::new(0.04, -0.2, 0.95),
            );
            p.set_r_arm(
                g,
                Vec3::new(-0.16, -0.88, 0.45 * s),
                Vec3::new(-0.04, -0.2, 0.95),
            );
            p.translate(Vec3::new(0.0, 0.02 * (ang * 2.0).sin().abs(), 0.0));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "arm_circles" => {
            let mut p = Pose::standing(g);
            let cy = 0.36 * ang.sin();
            let cz = 0.36 * ang.cos();
            p.set_l_arm(g, Vec3::new(1.0, cy, cz), Vec3::new(1.0, cy * 0.9, cz * 0.9));
            p.set_r_arm(g, Vec3::new(-1.0, cy, -cz), Vec3::new(-1.0, cy * 0.9, -cz * 0.9));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "hip_circles" => {
            let mut p = Pose::standing(g);
            let dx = 0.11 * ang.cos();
            let dz = 0.09 * ang.sin();
            p.pelvis.x += dx;
            p.pelvis.z += dz;
            p.l_hip.x += dx;
            p.r_hip.x += dx;
            p.lumbar.x += dx * 0.6;
            p.lumbar.z += dz * 0.6;
            p.set_l_arm(g, Vec3::new(0.85, -0.55, 0.1), Vec3::new(-0.6, -0.5, 0.25));
            p.set_r_arm(g, Vec3::new(-0.85, -0.55, 0.1), Vec3::new(0.6, -0.5, 0.25));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "shoulder_rolls" => {
            let mut p = Pose::standing(g);
            let lift = 0.055 * (ang.sin() * 0.5 + 0.5);
            let fwd = 0.045 * ang.cos();
            p.l_shoulder.y += lift;
            p.r_shoulder.y += lift;
            p.l_shoulder.z += fwd;
            p.r_shoulder.z += fwd;
            p.l_elbow.y += lift * 0.8;
            p.r_elbow.y += lift * 0.8;
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "neck_tilts" => {
            let mut p = Pose::standing(g);
            let tilt = 0.32 * s;
            let pivot = p.neck_base;
            p.head = p.head.sub(pivot).rotate_z(tilt).add(pivot);
            p.head_dir = p.head_dir.rotate_z(tilt);
            p.set_l_arm(g, Vec3::new(0.8, -0.5, 0.0), Vec3::new(-0.5, -0.5, 0.2));
            p.set_r_arm(g, Vec3::new(-0.8, -0.5, 0.0), Vec3::new(0.5, -0.5, 0.2));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "torso_twists" => {
            let mut p = Pose::standing(g);
            p.set_l_arm(g, Vec3::new(0.85, 0.05, 0.5), Vec3::new(-0.7, 0.1, 0.5));
            p.set_r_arm(g, Vec3::new(-0.85, 0.05, 0.5), Vec3::new(0.7, 0.1, 0.5));
            p.twist_torso_y(0.68 * s);
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "leg_swings" => {
            let mut p = Pose::standing(g);
            p.set_l_leg(
                g,
                Vec3::new(0.05, -0.82, 0.65 * s),
                Vec3::new(0.03, -0.85, 0.68 * s),
                Vec3::new(0.0, -0.1, 1.0),
            );
            p.set_l_arm(g, Vec3::new(0.25, -0.85, -0.45 * s), Vec3::new(0.0, -0.3, 0.85));
            p.set_r_arm(g, Vec3::new(-0.55, -0.5, 0.2), Vec3::new(-0.4, -0.1, 0.8));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::None, pose: p }
        }
        "knee_circles" => {
            let mut p = make_squat(g, 0.32, 0.0, 0.0);
            let dx = 0.07 * ang.cos();
            let dz = 0.06 * ang.sin();
            p.l_knee.x += dx;
            p.r_knee.x += dx;
            p.l_knee.z += dz;
            p.r_knee.z += dz;
            p.set_l_arm(g, Vec3::new(0.15, -0.82, 0.52), Vec3::new(-0.08, -0.78, 0.45));
            p.set_r_arm(g, Vec3::new(-0.15, -0.82, 0.52), Vec3::new(0.08, -0.78, 0.45));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "ankle_circles" => {
            let mut p = Pose::standing(g);
            let dx = 0.06 * ang.cos();
            let dy = 0.05 * ang.sin();
            p.l_knee = Vec3::new(pr.hip_half_w, 0.48, 0.24);
            p.l_ankle = Vec3::new(pr.hip_half_w, 0.22, 0.28);
            p.l_toe = Vec3::new(pr.hip_half_w + dx, 0.19 + dy, 0.40);
            p.set_l_arm(g, Vec3::new(0.85, -0.45, 0.1), Vec3::new(-0.6, -0.4, 0.2));
            p.set_r_arm(g, Vec3::new(-0.85, -0.45, 0.1), Vec3::new(0.6, -0.4, 0.2));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "step_jacks" => {
            let mut p = Pose::standing(g);
            let spread = w;
            p.l_ankle.x += spread * 0.30;
            p.l_toe.x += spread * 0.34;
            p.l_knee.x += spread * 0.16;
            p.set_l_arm(g, Vec3::new(lerp(0.2, 0.85, spread), lerp(-0.98, 0.95, spread), 0.12), Vec3::new(lerp(0.1, 0.45, spread), lerp(-0.98, 1.0, spread), 0.12));
            p.set_r_arm(g, Vec3::new(lerp(-0.2, -0.85, spread), lerp(-0.98, 0.95, spread), 0.12), Vec3::new(lerp(-0.1, -0.45, spread), lerp(-0.98, 1.0, spread), 0.12));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }

        // ============================================================
        // 2. CARDIO (10)
        // ============================================================
        "jumping_jack" => {
            let mut p = Pose::standing(g);
            let hop = 0.13 * w;
            p.translate(Vec3::new(0.0, hop, 0.0));
            p.set_l_leg(g, Vec3::new(lerp(0.04, 0.40, w), -0.95, 0.02), Vec3::new(lerp(0.02, 0.36, w), -0.95, 0.0), Vec3::new(0.15, -0.15, 1.0));
            p.set_r_leg(g, Vec3::new(lerp(-0.04, -0.40, w), -0.95, 0.02), Vec3::new(lerp(-0.02, -0.36, w), -0.95, 0.0), Vec3::new(-0.15, -0.15, 1.0));
            p.set_l_arm(g, Vec3::new(lerp(0.16, 0.72, w), lerp(-0.98, 0.96, w), 0.08), Vec3::new(lerp(0.1, 0.25, w), lerp(-0.98, 1.0, w), 0.1));
            p.set_r_arm(g, Vec3::new(lerp(-0.16, -0.72, w), lerp(-0.98, 0.96, w), 0.08), Vec3::new(lerp(-0.1, -0.25, w), lerp(-0.98, 1.0, w), 0.1));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "high_knees" => {
            let mut p = Pose::standing(g);
            let l_up = s.max(0.0);
            let r_up = (-s).max(0.0);
            p.translate(Vec3::new(0.0, 0.06 * (ang * 2.0).sin().abs(), 0.0));
            p.bend_torso_x(0.08);
            p.set_l_leg(g, Vec3::new(0.04, lerp(-1.0, 0.36, l_up), lerp(0.08, 0.98, l_up)), Vec3::new(0.0, -0.98, lerp(0.0, -0.28, l_up)), Vec3::new(0.0, -0.3, 1.0));
            p.set_r_leg(g, Vec3::new(-0.04, lerp(-1.0, 0.36, r_up), lerp(0.08, 0.98, r_up)), Vec3::new(0.0, -0.98, lerp(0.0, -0.28, r_up)), Vec3::new(0.0, -0.3, 1.0));
            p.set_l_arm(g, Vec3::new(0.16, -0.78, -0.58 * s), Vec3::new(0.0, 0.12, 0.98));
            p.set_r_arm(g, Vec3::new(-0.16, -0.78, 0.58 * s), Vec3::new(0.0, 0.12, 0.98));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::None, pose: p }
        }
        "butt_kicks" => {
            let mut p = Pose::standing(g);
            let l_k = s.max(0.0);
            let r_k = (-s).max(0.0);
            p.translate(Vec3::new(0.0, 0.05 * (ang * 2.0).sin().abs(), 0.0));
            p.bend_torso_x(0.10);
            p.set_l_leg(g, Vec3::new(0.03, -0.98, lerp(0.05, -0.18, l_k)), Vec3::new(0.0, lerp(-1.0, 0.25, l_k), lerp(0.0, -0.98, l_k)), Vec3::new(0.0, -0.4, -0.9));
            p.set_r_leg(g, Vec3::new(-0.03, -0.98, lerp(0.05, -0.18, r_k)), Vec3::new(0.0, lerp(-1.0, 0.25, r_k), lerp(0.0, -0.98, r_k)), Vec3::new(0.0, -0.4, -0.9));
            p.set_l_arm(g, Vec3::new(0.16, -0.82, -0.45 * s), Vec3::new(0.0, 0.05, 1.0));
            p.set_r_arm(g, Vec3::new(-0.16, -0.82, 0.45 * s), Vec3::new(0.0, 0.05, 1.0));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::None, pose: p }
        }
        "seal_jacks" => {
            let mut p = Pose::standing(g);
            p.translate(Vec3::new(0.0, 0.10 * w, 0.0));
            p.set_l_leg(g, Vec3::new(lerp(0.04, 0.36, w), -0.95, 0.0), Vec3::new(lerp(0.02, 0.34, w), -0.95, 0.0), Vec3::new(0.1, -0.1, 1.0));
            p.set_r_leg(g, Vec3::new(lerp(-0.04, -0.36, w), -0.95, 0.0), Vec3::new(lerp(-0.02, -0.34, w), -0.95, 0.0), Vec3::new(-0.1, -0.1, 1.0));
            p.set_l_arm(g, Vec3::new(lerp(0.08, 1.0, w), 0.05, lerp(1.0, 0.05, w)), Vec3::new(lerp(-0.1, 1.0, w), 0.05, lerp(1.0, 0.05, w)));
            p.set_r_arm(g, Vec3::new(lerp(-0.08, -1.0, w), 0.05, lerp(1.0, 0.05, w)), Vec3::new(lerp(0.1, -1.0, w), 0.05, lerp(1.0, 0.05, w)));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "skaters" => {
            let mut p = make_squat(g, 0.36, 0.2, 0.0);
            p.translate(Vec3::new(0.28 * s, 0.05 * s.abs(), 0.0));
            p.tilt_torso_z(-0.18 * s);
            if s >= 0.0 {
                p.set_r_leg(g, Vec3::new(0.45, -0.82, -0.38), Vec3::new(0.42, -0.78, -0.32), Vec3::new(0.2, -0.2, 0.9));
            } else {
                p.set_l_leg(g, Vec3::new(-0.45, -0.82, -0.38), Vec3::new(-0.42, -0.78, -0.32), Vec3::new(-0.2, -0.2, 0.9));
            }
            p.set_l_arm(g, Vec3::new(-0.45 * s, -0.45, 0.65), Vec3::new(-0.65 * s, -0.1, 0.72));
            p.set_r_arm(g, Vec3::new(-0.45 * s, -0.45, -0.25 * s), Vec3::new(-0.3 * s, 0.0, 0.8));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "mountain_climbers" => {
            let mut p = make_plank(g, 0.0, pr.shoulder_half_w * 0.92, false);
            let l_in = s.max(0.0);
            let r_in = (-s).max(0.0);
            p.l_knee = Vec3::new(0.14, lerp(0.22, 0.32, l_in), lerp(-0.36, 0.14, l_in));
            p.l_ankle = Vec3::new(0.14, 0.10, lerp(-0.74, -0.14, l_in));
            p.l_toe = Vec3::new(0.14, 0.04, p.l_ankle.z + 0.08);
            p.r_knee = Vec3::new(-0.14, lerp(0.22, 0.32, r_in), lerp(-0.36, 0.14, r_in));
            p.r_ankle = Vec3::new(-0.14, 0.10, lerp(-0.74, -0.14, r_in));
            p.r_toe = Vec3::new(-0.14, 0.04, p.r_ankle.z + 0.08);
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "squat_jacks" => {
            let mut p = make_squat(g, w * 0.88, 0.95 * w, 0.0);
            p.translate(Vec3::new(0.0, 0.12 * (1.0 - w), 0.0));
            p.set_l_arm(g, Vec3::new(lerp(0.55, 0.25, w), lerp(0.9, -0.65, w), lerp(0.1, 0.72, w)), Vec3::new(lerp(0.2, 0.0, w), lerp(1.0, 0.2, w), lerp(0.1, 0.9, w)));
            p.set_r_arm(g, Vec3::new(lerp(-0.55, -0.25, w), lerp(0.9, -0.65, w), lerp(0.1, 0.72, w)), Vec3::new(lerp(-0.2, 0.0, w), lerp(1.0, 0.2, w), lerp(0.1, 0.9, w)));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "shadow_boxing" => {
            let mut p = make_squat(g, 0.16, 0.25, 0.0);
            let l_p = s.max(0.0);
            let r_p = (-s).max(0.0);
            p.twist_torso_y(0.28 * s);
            p.set_l_arm(g, Vec3::new(0.15, lerp(-0.45, 0.08, l_p), lerp(0.8, 1.0, l_p)), Vec3::new(-0.2, lerp(0.65, 0.08, l_p), lerp(0.6, 1.0, l_p)));
            p.set_r_arm(g, Vec3::new(-0.15, lerp(-0.45, 0.08, r_p), lerp(0.8, 1.0, r_p)), Vec3::new(0.2, lerp(0.65, 0.08, r_p), lerp(0.6, 1.0, r_p)));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "skipping_without_rope" => {
            let mut p = Pose::standing(g);
            p.translate(Vec3::new(0.0, 0.11 * w, 0.0));
            let cy = 0.35 * ang.sin();
            let cz = 0.35 * ang.cos();
            p.set_l_arm(g, Vec3::new(0.45, -0.85, 0.18), Vec3::new(0.55, cy, 0.65 + cz * 0.4));
            p.set_r_arm(g, Vec3::new(-0.45, -0.85, 0.18), Vec3::new(-0.55, cy, 0.65 + cz * 0.4));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "fast_feet" => {
            let mut p = make_squat(g, 0.34, 0.35, 0.0);
            let l_f = (ang * 2.0).sin().max(0.0);
            let r_f = (-(ang * 2.0).sin()).max(0.0);
            p.l_ankle.y += 0.08 * l_f;
            p.l_toe.y += 0.08 * l_f;
            p.r_ankle.y += 0.08 * r_f;
            p.r_toe.y += 0.08 * r_f;
            p.set_l_arm(g, Vec3::new(0.22, -0.75, -0.22 * s), Vec3::new(0.0, 0.2, 0.95));
            p.set_r_arm(g, Vec3::new(-0.22, -0.75, 0.22 * s), Vec3::new(0.0, 0.2, 0.95));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }

        // ============================================================
        // 3. FULL BODY (9)
        // ============================================================
        "squat_to_reach" => {
            let mut p = make_squat(g, 1.0 - w, 0.35, 0.25);
            let reach = w;
            p.set_l_arm(g, Vec3::new(0.18, lerp(-0.55, 1.0, reach), lerp(0.85, 0.1, reach)), Vec3::new(0.06, lerp(-0.2, 1.0, reach), lerp(0.95, 0.05, reach)));
            p.set_r_arm(g, Vec3::new(-0.18, lerp(-0.55, 1.0, reach), lerp(0.85, 0.1, reach)), Vec3::new(-0.06, lerp(-0.2, 1.0, reach), lerp(0.95, 0.05, reach)));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::None, pose: p }
        }
        "step_back_burpee" | "burpee" | "squat_thrust" => {
            let p = if t < 0.25 {
                let k = t / 0.25;
                make_squat(g, k, 0.2, k)
            } else if t < 0.55 {
                let k = (t - 0.25) / 0.30;
                make_plank(g, if id == "burpee" { (k * std::f64::consts::PI).sin() * 0.65 } else { 0.0 }, pr.shoulder_half_w * 0.92, false)
            } else if t < 0.8 {
                let k = (t - 0.55) / 0.25;
                make_squat(g, 1.0 - k, 0.2, 1.0 - k)
            } else {
                let k = (t - 0.8) / 0.2;
                let mut sp = Pose::standing(g);
                let hop = if id == "burpee" { (k * std::f64::consts::PI).sin() * 0.22 } else { 0.0 };
                sp.translate(Vec3::new(0.0, hop, 0.0));
                sp.set_l_arm(g, Vec3::new(0.18, 1.0, 0.08), Vec3::new(0.08, 1.0, 0.05));
                sp.set_r_arm(g, Vec3::new(-0.18, 1.0, 0.08), Vec3::new(-0.08, 1.0, 0.05));
                sp
            };
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "inchworm" => {
            let mut p = make_plank(g, 0.0, pr.shoulder_half_w * 0.9, false);
            let pike = 1.0 - w;
            p.pelvis.y += pike * 0.42;
            p.lumbar.y += pike * 0.32;
            p.l_wrist.z = lerp(0.55, 0.12, pike);
            p.r_wrist.z = lerp(0.55, 0.12, pike);
            p.l_hand.z = p.l_wrist.z + 0.08;
            p.r_hand.z = p.r_wrist.z + 0.08;
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "bear_crawl" => {
            let mut p = make_all_fours(g);
            p.l_knee.y += 0.07;
            p.r_knee.y += 0.07;
            p.pelvis.y += 0.05;
            p.l_wrist.z += 0.12 * s;
            p.l_hand.z += 0.12 * s;
            p.r_wrist.z -= 0.12 * s;
            p.r_hand.z -= 0.12 * s;
            p.l_knee.z -= 0.12 * s;
            p.r_knee.z += 0.12 * s;
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "crab_walk" => {
            let mut p = Pose::standing(g);
            p.pelvis = Vec3::new(0.0, 0.36, 0.0);
            p.lumbar = Vec3::new(0.0, 0.42, 0.15);
            p.thorax = Vec3::new(0.0, 0.48, 0.32);
            p.neck_base = Vec3::new(0.0, 0.52, 0.42);
            p.head = Vec3::new(0.0, 0.65, 0.42);
            p.l_shoulder = Vec3::new(pr.shoulder_half_w, 0.48, 0.32);
            p.r_shoulder = Vec3::new(-pr.shoulder_half_w, 0.48, 0.32);
            p.l_elbow = Vec3::new(pr.shoulder_half_w, 0.27, 0.38);
            p.r_elbow = Vec3::new(-pr.shoulder_half_w, 0.27, 0.38);
            p.l_wrist = Vec3::new(pr.shoulder_half_w, 0.04, 0.40 + 0.08 * s);
            p.r_wrist = Vec3::new(-pr.shoulder_half_w, 0.04, 0.40 - 0.08 * s);
            p.l_hand = Vec3::new(p.l_wrist.x, 0.02, p.l_wrist.z + 0.08);
            p.r_hand = Vec3::new(p.r_wrist.x, 0.02, p.r_wrist.z + 0.08);
            p.l_hip = Vec3::new(pr.hip_half_w, 0.34, 0.0);
            p.r_hip = Vec3::new(-pr.hip_half_w, 0.34, 0.0);
            p.l_knee = Vec3::new(pr.hip_half_w, 0.44, -0.34);
            p.r_knee = Vec3::new(-pr.hip_half_w, 0.44, -0.34);
            p.l_ankle = Vec3::new(pr.hip_half_w, 0.06, -0.44 - 0.08 * s);
            p.r_ankle = Vec3::new(-pr.hip_half_w, 0.06, -0.44 + 0.08 * s);
            p.l_toe = Vec3::new(pr.hip_half_w, 0.02, p.l_ankle.z - 0.12);
            p.r_toe = Vec3::new(-pr.hip_half_w, 0.02, p.r_ankle.z - 0.12);
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "plank_jacks" => {
            let mut p = make_plank(g, 0.0, pr.shoulder_half_w * 0.92, false);
            let spread = 0.24 * w;
            p.l_ankle.x += spread;
            p.r_ankle.x -= spread;
            p.l_toe.x += spread;
            p.r_toe.x -= spread;
            p.l_knee.x += spread * 0.6;
            p.r_knee.x -= spread * 0.6;
            ExerciseScene { camera: CameraPreset::Floor3Q, prop: PropKind::Mat, pose: p }
        }
        "lunge_with_twist" => {
            let mut p = make_lunge(g, 0.85, s >= 0.0);
            p.twist_torso_y(0.55 * s);
            p.set_l_arm(g, Vec3::new(0.25, -0.2, 0.95), Vec3::new(-0.3, 0.1, 0.9));
            p.set_r_arm(g, Vec3::new(-0.25, -0.2, 0.95), Vec3::new(0.3, 0.1, 0.9));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }

        // ============================================================
        // 4. UPPER BODY (10)
        // ============================================================
        "push_up" => {
            let p = make_plank(g, w, pr.shoulder_half_w * 1.05, false);
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "knee_push_up" => {
            let p = make_plank(g, w, pr.shoulder_half_w * 1.0, true);
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "pike_push_up" => {
            let mut p = make_plank(g, w * 0.72, pr.shoulder_half_w * 0.95, false);
            p.pelvis.y += 0.44;
            p.lumbar.y += 0.30;
            p.l_hip.y += 0.42;
            p.r_hip.y += 0.42;
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "wall_push_up" => {
            // Stand slightly behind the wall (z = -0.02) and lean forward so palms
            // press squarely against the front wall plane at z = +0.58.
            let mut p = Pose::standing(g);
            p.translate(Vec3::new(0.0, 0.0, -0.02));
            let pivot = Vec3::new(0.0, 0.02, -0.02);
            p.rotate_around_x(pivot, 0.16 + w * 0.22);
            let wall_z = 0.58;
            let hand_y = lerp(1.36, 1.32, w);
            p.l_elbow = Vec3::new(pr.shoulder_half_w + 0.08 + w * 0.09, hand_y - 0.04, (p.l_shoulder.z + wall_z) * 0.5 - 0.04);
            p.r_elbow = Vec3::new(-pr.shoulder_half_w - 0.08 - w * 0.09, hand_y - 0.04, (p.r_shoulder.z + wall_z) * 0.5 - 0.04);
            p.l_wrist = Vec3::new(pr.shoulder_half_w * 0.92, hand_y, wall_z - 0.02);
            p.r_wrist = Vec3::new(-pr.shoulder_half_w * 0.92, hand_y, wall_z - 0.02);
            p.l_hand = Vec3::new(pr.shoulder_half_w * 0.92, hand_y + 0.07, wall_z - 0.01);
            p.r_hand = Vec3::new(-pr.shoulder_half_w * 0.92, hand_y + 0.07, wall_z - 0.01);
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::WallFront, pose: p }
        }
        "wide_push_up" => {
            let p = make_plank(g, w, pr.shoulder_half_w * 1.55, false);
            ExerciseScene { camera: CameraPreset::Floor3Q, prop: PropKind::Mat, pose: p }
        }
        "diamond_push_up" => {
            let p = make_plank(g, w, 0.05, false);
            ExerciseScene { camera: CameraPreset::Floor3Q, prop: PropKind::Mat, pose: p }
        }
        "decline_push_up" => {
            let mut p = make_plank(g, w, pr.shoulder_half_w * 1.05, false);
            p.l_ankle.y = 0.42;
            p.r_ankle.y = 0.42;
            p.l_toe.y = 0.40;
            p.r_toe.y = 0.40;
            p.pelvis.y += 0.16;
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Chair, pose: p }
        }
        "chair_triceps_dip" => {
            let mut p = make_seated_chair(g);
            p.translate(Vec3::new(0.0, -w * 0.24, 0.18));
            p.l_elbow = Vec3::new(pr.shoulder_half_w + 0.04, 0.44 - w * 0.14, -0.02);
            p.r_elbow = Vec3::new(-pr.shoulder_half_w - 0.04, 0.44 - w * 0.14, -0.02);
            p.l_wrist = Vec3::new(pr.shoulder_half_w + 0.04, 0.46, -0.08);
            p.r_wrist = Vec3::new(-pr.shoulder_half_w - 0.04, 0.46, -0.08);
            p.l_hand = Vec3::new(p.l_wrist.x, 0.46, -0.14);
            p.r_hand = Vec3::new(p.r_wrist.x, 0.46, -0.14);
            p.l_ankle = Vec3::new(pr.hip_half_w, 0.06, 0.56);
            p.r_ankle = Vec3::new(-pr.hip_half_w, 0.06, 0.56);
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::Chair, pose: p }
        }
        "plank_shoulder_tap" => {
            let mut p = make_plank(g, 0.0, pr.shoulder_half_w * 0.92, false);
            if s >= 0.0 {
                p.l_wrist = p.r_shoulder.add(Vec3::new(0.0, -0.04, 0.0));
                p.l_hand = p.r_shoulder;
                p.l_elbow = Vec3::new(0.05, 0.36, p.l_shoulder.z + 0.08);
            } else {
                p.r_wrist = p.l_shoulder.add(Vec3::new(0.0, -0.04, 0.0));
                p.r_hand = p.l_shoulder;
                p.r_elbow = Vec3::new(-0.05, 0.36, p.r_shoulder.z + 0.08);
            }
            ExerciseScene { camera: CameraPreset::Floor3Q, prop: PropKind::Mat, pose: p }
        }
        "plank_up_down" => {
            let mut p = make_plank(g, w * 0.55, pr.shoulder_half_w * 0.95, false);
            p.l_elbow.y = lerp(0.32, 0.05, w);
            p.r_elbow.y = lerp(0.32, 0.05, w);
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }

        // ============================================================
        // 5. BACK & POSTURE (8)
        // ============================================================
        "superman" => {
            let mut p = make_prone(g);
            let lift = 0.24 * w;
            p.thorax.y += lift * 0.8;
            p.neck_base.y += lift;
            p.head.y += lift * 1.1;
            p.l_shoulder.y += lift * 0.9;
            p.r_shoulder.y += lift * 0.9;
            p.set_l_arm(g, Vec3::new(0.18, 0.45 * w, 1.0), Vec3::new(0.08, 0.5 * w, 1.0));
            p.set_r_arm(g, Vec3::new(-0.18, 0.45 * w, 1.0), Vec3::new(-0.08, 0.5 * w, 1.0));
            p.set_l_leg(g, Vec3::new(0.06, 0.36 * w, -1.0), Vec3::new(0.04, 0.38 * w, -1.0), Vec3::new(0.0, 0.1, -1.0));
            p.set_r_leg(g, Vec3::new(-0.06, 0.36 * w, -1.0), Vec3::new(-0.04, 0.38 * w, -1.0), Vec3::new(0.0, 0.1, -1.0));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "swimmers" => {
            let mut p = make_prone(g);
            p.thorax.y += 0.14;
            p.neck_base.y += 0.18;
            p.head.y += 0.22;
            p.set_l_arm(g, Vec3::new(0.18, 0.48 * s.max(-0.1), 1.0), Vec3::new(0.1, 0.45 * s.max(-0.1), 1.0));
            p.set_r_arm(g, Vec3::new(-0.18, 0.48 * (-s).max(-0.1), 1.0), Vec3::new(-0.1, 0.45 * (-s).max(-0.1), 1.0));
            p.set_l_leg(g, Vec3::new(0.08, 0.38 * (-s).max(-0.1), -1.0), Vec3::new(0.06, 0.38 * (-s).max(-0.1), -1.0), Vec3::new(0.0, 0.0, -1.0));
            p.set_r_leg(g, Vec3::new(-0.08, 0.38 * s.max(-0.1), -1.0), Vec3::new(-0.06, 0.38 * s.max(-0.1), -1.0), Vec3::new(0.0, 0.0, -1.0));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "reverse_snow_angel" => {
            let mut p = make_prone(g);
            p.thorax.y += 0.10;
            p.head.y += 0.14;
            let sweep = lerp(-0.8, 0.95, w);
            p.set_l_arm(g, Vec3::new(1.0, 0.28, sweep), Vec3::new(0.95, 0.30, sweep));
            p.set_r_arm(g, Vec3::new(-1.0, 0.28, sweep), Vec3::new(-0.95, 0.30, sweep));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::Floor3Q, prop: PropKind::Mat, pose: p }
        }
        "prone_y_raise" => {
            let mut p = make_prone(g);
            p.thorax.y += 0.08 + 0.06 * w;
            p.head.y += 0.12 + 0.06 * w;
            p.set_l_arm(g, Vec3::new(0.62, 0.48 * w, 0.78), Vec3::new(0.6, 0.5 * w, 0.8));
            p.set_r_arm(g, Vec3::new(-0.62, 0.48 * w, 0.78), Vec3::new(-0.6, 0.5 * w, 0.8));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::Floor3Q, prop: PropKind::Mat, pose: p }
        }
        "prone_t_raise" => {
            let mut p = make_prone(g);
            p.thorax.y += 0.08 + 0.06 * w;
            p.head.y += 0.12 + 0.06 * w;
            p.set_l_arm(g, Vec3::new(1.0, 0.52 * w, 0.0), Vec3::new(1.0, 0.54 * w, 0.0));
            p.set_r_arm(g, Vec3::new(-1.0, 0.52 * w, 0.0), Vec3::new(-1.0, 0.54 * w, 0.0));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::Floor3Q, prop: PropKind::Mat, pose: p }
        }
        "wall_angel" => {
            let mut p = Pose::standing(g);
            p.translate(Vec3::new(0.0, 0.0, -0.18));
            p.set_l_arm(g, Vec3::new(0.95, lerp(-0.15, 0.55, w), 0.02), Vec3::new(0.15, 1.0, 0.02));
            p.set_r_arm(g, Vec3::new(-0.95, lerp(-0.15, 0.55, w), 0.02), Vec3::new(-0.15, 1.0, 0.02));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::WallBack, pose: p }
        }
        "scapular_push_up" => {
            let mut p = make_plank(g, w * 0.25, pr.shoulder_half_w * 0.95, false);
            p.thorax.y -= 0.06 * w;
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "good_morning" => {
            let mut p = Pose::standing(g);
            p.bend_torso_x(0.98 * w);
            p.pelvis.z -= 0.10 * w;
            p.set_l_arm(g, Vec3::new(0.85, 0.25, 0.15), Vec3::new(-0.45, 0.9, 0.1));
            p.set_r_arm(g, Vec3::new(-0.85, 0.25, 0.15), Vec3::new(0.45, 0.9, 0.1));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::None, pose: p }
        }

        // ============================================================
        // 6. CORE & ABS (14)
        // ============================================================
        "plank" => {
            let mut p = make_plank(g, 0.52, pr.shoulder_half_w * 0.92, false);
            // Subtle breathing micro-motion so it feels alive
            p.thorax.y += 0.015 * w;
            p.l_elbow.y = 0.06;
            p.r_elbow.y = 0.06;
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "crunch" => {
            let mut p = make_supine(g);
            p.l_knee = Vec3::new(pr.hip_half_w, 0.36, -0.34);
            p.r_knee = Vec3::new(-pr.hip_half_w, 0.36, -0.34);
            p.l_ankle = Vec3::new(pr.hip_half_w, 0.06, -0.58);
            p.r_ankle = Vec3::new(-pr.hip_half_w, 0.06, -0.58);
            p.l_toe = Vec3::new(pr.hip_half_w, 0.02, -0.70);
            p.r_toe = Vec3::new(-pr.hip_half_w, 0.02, -0.70);
            p.bend_torso_x(-0.62 * w);
            p.set_l_arm(g, Vec3::new(0.45, 0.65, -0.35), Vec3::new(-0.35, 0.85, 0.1));
            p.set_r_arm(g, Vec3::new(-0.45, 0.65, -0.35), Vec3::new(0.35, 0.85, 0.1));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "dead_bug" => {
            let mut p = make_supine(g);
            p.set_l_arm(g, Vec3::new(0.12, lerp(1.0, 0.18, s.max(0.0)), lerp(0.0, 0.98, s.max(0.0))), Vec3::new(0.0, 1.0, 0.0));
            p.set_r_arm(g, Vec3::new(-0.12, lerp(1.0, 0.18, (-s).max(0.0)), lerp(0.0, 0.98, (-s).max(0.0))), Vec3::new(0.0, 1.0, 0.0));
            p.set_l_leg(g, Vec3::new(0.04, lerp(1.0, 0.22, (-s).max(0.0)), lerp(0.0, -0.95, (-s).max(0.0))), Vec3::new(0.0, lerp(0.0, 0.2, (-s).max(0.0)), -1.0), Vec3::new(0.0, 1.0, 0.0));
            p.set_r_leg(g, Vec3::new(-0.04, lerp(1.0, 0.22, s.max(0.0)), lerp(0.0, -0.95, s.max(0.0))), Vec3::new(0.0, lerp(0.0, 0.2, s.max(0.0)), -1.0), Vec3::new(0.0, 1.0, 0.0));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "side_plank" => {
            let mut p = make_plank(g, 0.35, pr.shoulder_half_w * 0.65, false);
            p.rotate_around_y(p.pelvis, 0.0);
            p.l_shoulder.y += 0.22;
            p.r_shoulder.y = 0.28;
            p.r_elbow = Vec3::new(-0.06, 0.06, p.r_shoulder.z);
            p.r_wrist = Vec3::new(-0.06, 0.06, p.r_shoulder.z + 0.24);
            p.set_l_arm(g, Vec3::new(0.08, 1.0, 0.05), Vec3::new(0.02, 1.0, 0.05));
            p.pelvis.y = 0.28 + 0.03 * w;
            ExerciseScene { camera: CameraPreset::Floor3Q, prop: PropKind::Mat, pose: p }
        }
        "bird_dog" => {
            let mut p = make_all_fours(g);
            let l_ext = s.max(0.0);
            let r_ext = (-s).max(0.0);
            if l_ext > r_ext {
                p.set_l_arm(g, Vec3::new(0.08, lerp(-1.0, 0.12, l_ext), lerp(0.0, 1.0, l_ext)), Vec3::new(0.02, lerp(-1.0, 0.12, l_ext), lerp(0.1, 1.0, l_ext)));
                p.set_r_leg(g, Vec3::new(-0.04, lerp(-1.0, 0.12, l_ext), lerp(0.0, -1.0, l_ext)), Vec3::new(0.0, lerp(0.0, 0.12, l_ext), -1.0), Vec3::new(0.0, -0.3, -1.0));
            } else {
                p.set_r_arm(g, Vec3::new(-0.08, lerp(-1.0, 0.12, r_ext), lerp(0.0, 1.0, r_ext)), Vec3::new(-0.02, lerp(-1.0, 0.12, r_ext), lerp(0.1, 1.0, r_ext)));
                p.set_l_leg(g, Vec3::new(0.04, lerp(-1.0, 0.12, r_ext), lerp(0.0, -1.0, r_ext)), Vec3::new(0.0, lerp(0.0, 0.12, r_ext), -1.0), Vec3::new(0.0, -0.3, -1.0));
            }
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "heel_taps" => {
            let mut p = make_supine(g);
            p.l_knee = Vec3::new(pr.hip_half_w, 0.34, -0.32);
            p.r_knee = Vec3::new(-pr.hip_half_w, 0.34, -0.32);
            p.l_ankle = Vec3::new(pr.hip_half_w + 0.06, 0.06, -0.56);
            p.r_ankle = Vec3::new(-pr.hip_half_w - 0.06, 0.06, -0.56);
            p.bend_torso_x(-0.28);
            p.tilt_torso_z(0.28 * s);
            p.set_l_arm(g, Vec3::new(0.18, 0.1, -1.0), Vec3::new(0.05, 0.05, -1.0));
            p.set_r_arm(g, Vec3::new(-0.18, 0.1, -1.0), Vec3::new(-0.05, 0.05, -1.0));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::Floor3Q, prop: PropKind::Mat, pose: p }
        }
        "reverse_crunch" => {
            let mut p = make_supine(g);
            let curl = w;
            p.set_l_leg(g, Vec3::new(0.04, lerp(0.85, 0.98, curl), lerp(-0.52, 0.38, curl)), Vec3::new(0.0, lerp(0.15, 0.3, curl), -0.95), Vec3::new(0.0, 0.5, -0.8));
            p.set_r_leg(g, Vec3::new(-0.04, lerp(0.85, 0.98, curl), lerp(-0.52, 0.38, curl)), Vec3::new(0.0, lerp(0.15, 0.3, curl), -0.95), Vec3::new(0.0, 0.5, -0.8));
            p.pelvis.y += 0.14 * curl;
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "bicycle_crunch" => {
            let mut p = make_supine(g);
            p.bend_torso_x(-0.56);
            p.twist_torso_y(0.45 * s);
            let l_in = s.max(0.0);
            let r_in = (-s).max(0.0);
            p.set_l_leg(g, Vec3::new(0.05, lerp(0.28, 0.88, l_in), lerp(-0.96, 0.45, l_in)), Vec3::new(0.0, lerp(0.1, 0.18, l_in), -0.98), Vec3::new(0.0, 0.8, 0.2));
            p.set_r_leg(g, Vec3::new(-0.05, lerp(0.28, 0.88, r_in), lerp(-0.96, 0.45, r_in)), Vec3::new(0.0, lerp(0.1, 0.18, r_in), -0.98), Vec3::new(0.0, 0.8, 0.2));
            p.set_l_arm(g, Vec3::new(0.55, 0.55, -0.2), Vec3::new(-0.4, 0.8, 0.2));
            p.set_r_arm(g, Vec3::new(-0.55, 0.55, -0.2), Vec3::new(0.4, 0.8, 0.2));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "sit_up" => {
            let mut p = make_supine(g);
            p.l_knee = Vec3::new(pr.hip_half_w, 0.36, -0.36);
            p.r_knee = Vec3::new(-pr.hip_half_w, 0.36, -0.36);
            p.l_ankle = Vec3::new(pr.hip_half_w, 0.06, -0.62);
            p.r_ankle = Vec3::new(-pr.hip_half_w, 0.06, -0.62);
            p.bend_torso_x(-1.35 * w);
            p.set_l_arm(g, Vec3::new(0.35, 0.65, -0.35), Vec3::new(-0.25, 0.75, 0.2));
            p.set_r_arm(g, Vec3::new(-0.35, 0.65, -0.35), Vec3::new(0.25, 0.75, 0.2));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "leg_raise" => {
            let mut p = make_supine(g);
            let elev = lerp(0.14, 1.0, w);
            p.set_l_leg(g, Vec3::new(0.03, elev, -(1.0 - w * 0.85)), Vec3::new(0.02, elev, -(1.0 - w * 0.85)), Vec3::new(0.0, 0.9, -0.2));
            p.set_r_leg(g, Vec3::new(-0.03, elev, -(1.0 - w * 0.85)), Vec3::new(-0.02, elev, -(1.0 - w * 0.85)), Vec3::new(0.0, 0.9, -0.2));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "flutter_kicks" => {
            let mut p = make_supine(g);
            p.set_l_leg(g, Vec3::new(0.04, 0.26 + 0.22 * s, -0.95), Vec3::new(0.02, 0.26 + 0.22 * s, -0.95), Vec3::new(0.0, 0.6, -0.8));
            p.set_r_leg(g, Vec3::new(-0.04, 0.26 - 0.22 * s, -0.95), Vec3::new(-0.02, 0.26 - 0.22 * s, -0.95), Vec3::new(0.0, 0.6, -0.8));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "russian_twist" => {
            let mut p = make_seated_floor(g);
            p.bend_torso_x(-0.55);
            p.l_knee.y = 0.34;
            p.r_knee.y = 0.34;
            p.l_ankle.y = 0.24;
            p.r_ankle.y = 0.24;
            p.twist_torso_y(0.72 * s);
            p.set_l_arm(g, Vec3::new(-0.15, -0.15, 1.0), Vec3::new(-0.35, 0.05, 0.9));
            p.set_r_arm(g, Vec3::new(0.15, -0.15, 1.0), Vec3::new(0.35, 0.05, 0.9));
            ExerciseScene { camera: CameraPreset::Floor3Q, prop: PropKind::Mat, pose: p }
        }
        "hollow_hold" => {
            let mut p = make_supine(g);
            p.bend_torso_x(-0.36 - 0.04 * w);
            p.set_l_arm(g, Vec3::new(0.12, 0.42, 0.92), Vec3::new(0.05, 0.42, 0.92));
            p.set_r_arm(g, Vec3::new(-0.12, 0.42, 0.92), Vec3::new(-0.05, 0.42, 0.92));
            p.set_l_leg(g, Vec3::new(0.04, 0.36 + 0.04 * w, -0.94), Vec3::new(0.02, 0.36 + 0.04 * w, -0.94), Vec3::new(0.0, 0.2, -1.0));
            p.set_r_leg(g, Vec3::new(-0.04, 0.36 + 0.04 * w, -0.94), Vec3::new(-0.02, 0.36 + 0.04 * w, -0.94), Vec3::new(0.0, 0.2, -1.0));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "v_up" => {
            let mut p = make_supine(g);
            p.bend_torso_x(-1.12 * w);
            p.set_l_arm(g, Vec3::new(0.14, lerp(0.15, 0.95, w), lerp(0.98, -0.35, w)), Vec3::new(0.04, lerp(0.15, 0.95, w), lerp(0.98, -0.35, w)));
            p.set_r_arm(g, Vec3::new(-0.14, lerp(0.15, 0.95, w), lerp(0.98, -0.35, w)), Vec3::new(-0.04, lerp(0.15, 0.95, w), lerp(0.98, -0.35, w)));
            p.set_l_leg(g, Vec3::new(0.03, lerp(0.15, 0.95, w), lerp(-0.98, -0.38, w)), Vec3::new(0.02, lerp(0.15, 0.95, w), lerp(-0.98, -0.38, w)), Vec3::new(0.0, 0.8, -0.4));
            p.set_r_leg(g, Vec3::new(-0.03, lerp(0.15, 0.95, w), lerp(-0.98, -0.38, w)), Vec3::new(-0.02, lerp(0.15, 0.95, w), lerp(-0.98, -0.38, w)), Vec3::new(0.0, 0.8, -0.4));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }

        // ============================================================
        // 7. LOWER BODY (13)
        // ============================================================
        "squat" => ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::None, pose: make_squat(g, w, 0.15, w) },
        "reverse_lunge" => ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::None, pose: make_lunge(g, w.abs(), s >= 0.0) },
        "forward_lunge" => ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::None, pose: make_lunge(g, w, s < 0.0) },
        "sumo_squat" => ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: make_squat(g, w, 1.35, 0.35) },
        "jump_squat" => {
            let mut p = make_squat(g, 1.0 - w, 0.25, 0.55);
            p.translate(Vec3::new(0.0, 0.22 * w, 0.0));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::None, pose: p }
        }
        "wall_sit" => {
            let mut p = make_squat(g, 0.96, 0.1, 0.0);
            p.bend_torso_x(-0.42);
            p.translate(Vec3::new(0.0, 0.0, -0.10));
            p.set_l_arm(g, Vec3::new(0.14, -0.95, 0.12), Vec3::new(0.04, -0.95, 0.15));
            p.set_r_arm(g, Vec3::new(-0.14, -0.95, 0.12), Vec3::new(-0.04, -0.95, 0.15));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::WallBack, pose: p }
        }
        "side_lunge" => {
            let mut p = Pose::standing(g);
            let dir = if s >= 0.0 { 1.0 } else { -1.0 };
            let d = w;
            p.translate(Vec3::new(dir * 0.24 * d, -0.26 * d, -0.08 * d));
            p.bend_torso_x(0.32 * d);
            p.l_ankle = Vec3::new(0.46, 0.055, 0.0);
            p.r_ankle = Vec3::new(-0.46, 0.055, 0.0);
            p.l_toe = Vec3::new(0.50, 0.02, 0.13);
            p.r_toe = Vec3::new(-0.50, 0.02, 0.13);
            p.l_knee = Vec3::new(0.38 + dir * 0.06 * d, lerp(0.45, 0.34, d * if dir > 0.0 { 1.0 } else { 0.0 }), 0.14 * d);
            p.r_knee = Vec3::new(-0.38 + dir * 0.06 * d, lerp(0.45, 0.34, d * if dir < 0.0 { 1.0 } else { 0.0 }), 0.14 * d);
            p.set_l_arm(g, Vec3::new(0.12, -0.45, 0.85), Vec3::new(-0.25, -0.15, 0.92));
            p.set_r_arm(g, Vec3::new(-0.12, -0.45, 0.85), Vec3::new(0.25, -0.15, 0.92));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "curtsy_lunge" => {
            let mut p = make_lunge(g, w, s >= 0.0);
            let dir = if s >= 0.0 { -1.0 } else { 1.0 };
            if s >= 0.0 {
                p.r_ankle.x = dir * -0.22 * w;
                p.r_knee.x = dir * -0.18 * w;
            } else {
                p.l_ankle.x = dir * -0.22 * w;
                p.l_knee.x = dir * -0.18 * w;
            }
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "glute_bridge" | "single_leg_glute_bridge" => {
            let mut p = make_supine(g);
            let lift = 0.24 * w;
            p.pelvis.y += lift;
            p.l_hip.y += lift;
            p.r_hip.y += lift;
            p.lumbar.y += lift * 0.72;
            p.thorax.y += lift * 0.32;
            p.l_knee = Vec3::new(pr.hip_half_w, 0.38 + lift * 0.5, -0.34);
            p.r_knee = Vec3::new(-pr.hip_half_w, 0.38 + lift * 0.5, -0.34);
            p.l_ankle = Vec3::new(pr.hip_half_w, 0.06, -0.58);
            p.r_ankle = Vec3::new(-pr.hip_half_w, 0.06, -0.58);
            if id == "single_leg_glute_bridge" {
                p.set_l_leg(g, Vec3::new(0.03, 0.68, -0.72), Vec3::new(0.02, 0.68, -0.72), Vec3::new(0.0, 0.9, -0.2));
            }
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "donkey_kick" => {
            let mut p = make_all_fours(g);
            p.set_l_leg(g, Vec3::new(0.04, lerp(-1.0, 0.38, w), lerp(0.0, -0.92, w)), Vec3::new(0.0, lerp(0.0, 1.0, w), lerp(-1.0, 0.1, w)), Vec3::new(0.0, 0.2, -1.0));
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "fire_hydrant" => {
            let mut p = make_all_fours(g);
            p.set_l_leg(g, Vec3::new(lerp(0.0, 0.95, w), lerp(-1.0, 0.05, w), 0.0), Vec3::new(0.1, lerp(0.0, -0.98, w), lerp(-1.0, 0.0, w)), Vec3::new(0.0, -0.2, -1.0));
            ExerciseScene { camera: CameraPreset::Floor3Q, prop: PropKind::Mat, pose: p }
        }
        "calf_raise" => {
            let mut p = Pose::standing(g);
            let lift = 0.095 * w;
            p.translate(Vec3::new(0.0, lift, 0.0));
            p.l_toe.y = 0.02;
            p.r_toe.y = 0.02;
            p.set_l_arm(g, Vec3::new(0.45, -0.75, 0.2), Vec3::new(-0.2, -0.2, 0.9));
            p.set_r_arm(g, Vec3::new(-0.45, -0.75, 0.2), Vec3::new(0.2, -0.2, 0.9));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::None, pose: p }
        }

        // ============================================================
        // 8. YOGA (13)
        // ============================================================
        "mountain_pose" => {
            let mut p = Pose::standing(g);
            let breath = 0.02 * w;
            p.thorax.y += breath;
            p.set_l_arm(g, Vec3::new(0.22, -0.96, 0.08), Vec3::new(0.26, -0.96, 0.14));
            p.set_r_arm(g, Vec3::new(-0.22, -0.96, 0.08), Vec3::new(-0.26, -0.96, 0.14));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::Mat, pose: p }
        }
        "downward_dog" => {
            let mut p = make_plank(g, 0.0, pr.shoulder_half_w * 0.95, false);
            p.pelvis = Vec3::new(0.0, 0.86 + 0.04 * w, -0.04);
            p.lumbar = Vec3::new(0.0, 0.70, 0.14);
            p.thorax = Vec3::new(0.0, 0.52, 0.34);
            p.neck_base = Vec3::new(0.0, 0.44, 0.42);
            p.head = Vec3::new(0.0, 0.36, 0.50);
            p.l_shoulder = Vec3::new(pr.shoulder_half_w * 0.9, 0.46, 0.38);
            p.r_shoulder = Vec3::new(-pr.shoulder_half_w * 0.9, 0.46, 0.38);
            p.l_elbow = Vec3::new(p.l_shoulder.x, 0.25, 0.48);
            p.r_elbow = Vec3::new(p.r_shoulder.x, 0.25, 0.48);
            p.l_wrist = Vec3::new(p.l_shoulder.x, 0.04, 0.58);
            p.r_wrist = Vec3::new(p.r_shoulder.x, 0.04, 0.58);
            p.l_hand = Vec3::new(p.l_shoulder.x, 0.02, 0.66);
            p.r_hand = Vec3::new(p.r_shoulder.x, 0.02, 0.66);
            p.l_hip = Vec3::new(pr.hip_half_w, 0.84, -0.04);
            p.r_hip = Vec3::new(-pr.hip_half_w, 0.84, -0.04);
            p.l_knee = Vec3::new(pr.hip_half_w, 0.46, -0.32);
            p.r_knee = Vec3::new(-pr.hip_half_w, 0.46, -0.32);
            p.l_ankle = Vec3::new(pr.hip_half_w, 0.06, -0.58);
            p.r_ankle = Vec3::new(-pr.hip_half_w, 0.06, -0.58);
            p.l_toe = Vec3::new(pr.hip_half_w, 0.02, -0.46);
            p.r_toe = Vec3::new(-pr.hip_half_w, 0.02, -0.46);
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "childs_pose" => {
            let mut p = make_all_fours(g);
            p.pelvis = Vec3::new(0.0, 0.24, -0.42);
            p.lumbar = Vec3::new(0.0, 0.22, -0.18);
            p.thorax = Vec3::new(0.0, 0.16, 0.08);
            p.neck_base = Vec3::new(0.0, 0.14, 0.22);
            p.head = Vec3::new(0.0, 0.12, 0.36);
            p.l_shoulder = Vec3::new(pr.shoulder_half_w * 0.82, 0.15, 0.18);
            p.r_shoulder = Vec3::new(-pr.shoulder_half_w * 0.82, 0.15, 0.18);
            p.l_elbow = Vec3::new(p.l_shoulder.x, 0.08, 0.42);
            p.r_elbow = Vec3::new(p.r_shoulder.x, 0.08, 0.42);
            p.l_wrist = Vec3::new(p.l_shoulder.x * 0.8, 0.04, 0.66);
            p.r_wrist = Vec3::new(p.r_shoulder.x * 0.8, 0.04, 0.66);
            p.l_hand = Vec3::new(p.l_wrist.x, 0.02, 0.74);
            p.r_hand = Vec3::new(p.r_wrist.x, 0.02, 0.74);
            p.l_ankle = Vec3::new(pr.hip_half_w * 0.6, 0.06, -0.64);
            p.r_ankle = Vec3::new(-pr.hip_half_w * 0.6, 0.06, -0.64);
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "tree_pose" => {
            let mut p = Pose::standing(g);
            p.l_knee = Vec3::new(0.32, 0.56, 0.08);
            p.l_ankle = Vec3::new(0.04, 0.48, 0.03);
            p.l_toe = Vec3::new(0.04, 0.38, 0.06);
            p.set_l_arm(g, Vec3::new(0.28, 0.96, 0.06), Vec3::new(-0.18, 0.98, 0.06));
            p.set_r_arm(g, Vec3::new(-0.28, 0.96, 0.06), Vec3::new(0.18, 0.98, 0.06));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::Mat, pose: p }
        }
        "chair_pose" => ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::Mat, pose: make_squat(g, 0.72 + 0.06 * w, 0.0, 0.9) },
        "warrior_one" => {
            let mut p = make_lunge(g, 0.78, true);
            p.set_l_arm(g, Vec3::new(0.18, 1.0, 0.08), Vec3::new(0.06, 1.0, 0.06));
            p.set_r_arm(g, Vec3::new(-0.18, 1.0, 0.08), Vec3::new(-0.06, 1.0, 0.06));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::Mat, pose: p }
        }
        "warrior_two" => {
            let mut p = make_lunge(g, 0.82, true);
            p.twist_torso_y(1.1);
            p.set_l_arm(g, Vec3::new(0.1, 0.04, 1.0), Vec3::new(0.05, 0.04, 1.0));
            p.set_r_arm(g, Vec3::new(-0.1, 0.04, -1.0), Vec3::new(-0.05, 0.04, -1.0));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::Mat, pose: p }
        }
        "triangle_pose" => {
            let mut p = Pose::standing(g);
            p.l_ankle = Vec3::new(0.42, 0.055, 0.0);
            p.r_ankle = Vec3::new(-0.42, 0.055, 0.0);
            p.tilt_torso_z(0.85 + 0.08 * w);
            p.set_l_arm(g, Vec3::new(0.25, -0.95, 0.05), Vec3::new(0.2, -0.98, 0.05));
            p.set_r_arm(g, Vec3::new(-0.25, 0.95, 0.05), Vec3::new(-0.2, 0.98, 0.05));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::Mat, pose: p }
        }
        "cat_cow" => {
            let mut p = make_all_fours(g);
            p.lumbar.y += 0.14 * s;
            p.thorax.y += 0.08 * s;
            p.head.y += -0.10 * s;
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "cobra_pose" => {
            let mut p = make_prone(g);
            let lift = 0.34 + 0.08 * w;
            p.lumbar.y += lift * 0.4;
            p.thorax.y += lift;
            p.neck_base.y += lift * 1.15;
            p.head.y += lift * 1.32;
            p.head_dir = Vec3::new(0.0, 0.35, 0.94).normalized();
            p.l_shoulder.y = lift + 0.08;
            p.r_shoulder.y = lift + 0.08;
            p.l_elbow = Vec3::new(pr.shoulder_half_w * 0.9, 0.22, p.l_shoulder.z - 0.04);
            p.r_elbow = Vec3::new(-pr.shoulder_half_w * 0.9, 0.22, p.r_shoulder.z - 0.04);
            p.l_wrist = Vec3::new(pr.shoulder_half_w * 0.88, 0.04, p.l_shoulder.z + 0.08);
            p.r_wrist = Vec3::new(-pr.shoulder_half_w * 0.88, 0.04, p.r_shoulder.z + 0.08);
            p.l_hand = Vec3::new(p.l_wrist.x, 0.02, p.l_wrist.z + 0.09);
            p.r_hand = Vec3::new(p.r_wrist.x, 0.02, p.r_wrist.z + 0.09);
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "boat_pose" => {
            let mut p = make_seated_floor(g);
            p.bend_torso_x(-0.62);
            p.set_l_leg(g, Vec3::new(0.04, 0.72, 0.72), Vec3::new(0.02, 0.72, 0.72), Vec3::new(0.0, 0.8, 0.4));
            p.set_r_leg(g, Vec3::new(-0.04, 0.72, 0.72), Vec3::new(-0.02, 0.72, 0.72), Vec3::new(0.0, 0.8, 0.4));
            p.set_l_arm(g, Vec3::new(0.15, 0.05, 1.0), Vec3::new(0.05, 0.05, 1.0));
            p.set_r_arm(g, Vec3::new(-0.15, 0.05, 1.0), Vec3::new(-0.05, 0.05, 1.0));
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "corpse_pose" => {
            let mut p = make_supine(g);
            p.set_l_arm(g, Vec3::new(0.45, 0.0, -0.85), Vec3::new(0.45, 0.0, -0.85));
            p.set_r_arm(g, Vec3::new(-0.45, 0.0, -0.85), Vec3::new(-0.45, 0.0, -0.85));
            p.thorax.y += 0.015 * w;
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "surya_namaskar" => {
            let mut p = Pose::standing(g);
            if t < 0.35 {
                let k = t / 0.35;
                p.bend_torso_x(-0.22 * k);
                p.set_l_arm(g, Vec3::new(0.15, 1.0, 0.1), Vec3::new(0.05, 1.0, 0.1));
                p.set_r_arm(g, Vec3::new(-0.15, 1.0, 0.1), Vec3::new(-0.05, 1.0, 0.1));
            } else if t < 0.70 {
                let k = (t - 0.35) / 0.35;
                p.bend_torso_x(lerp(-0.22, 1.65, k));
                p.set_l_arm(g, Vec3::new(0.12, -1.0, 0.15), Vec3::new(0.04, -1.0, 0.15));
                p.set_r_arm(g, Vec3::new(-0.12, -1.0, 0.15), Vec3::new(-0.04, -1.0, 0.15));
            } else {
                p = make_plank(g, 0.25, pr.shoulder_half_w * 0.95, false);
            }
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::Mat, pose: p }
        }

        // ============================================================
        // 9. STRETCHING (12)
        // ============================================================
        "standing_hamstring_stretch" => {
            let mut p = Pose::standing(g);
            p.l_ankle = Vec3::new(pr.hip_half_w, 0.055, 0.30);
            p.l_toe = Vec3::new(pr.hip_half_w, 0.14, 0.40);
            p.bend_torso_x(0.88 + 0.08 * w);
            p.set_l_arm(g, Vec3::new(0.14, -0.78, 0.62), Vec3::new(0.06, -0.75, 0.66));
            p.set_r_arm(g, Vec3::new(-0.14, -0.78, 0.62), Vec3::new(-0.06, -0.75, 0.66));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::Mat, pose: p }
        }
        "standing_quad_stretch" => {
            let mut p = Pose::standing(g);
            p.set_l_leg(g, Vec3::new(0.04, -0.98, -0.05), Vec3::new(0.02, 0.45, -0.9), Vec3::new(0.0, 0.1, -1.0));
            p.set_l_arm(g, Vec3::new(0.18, -0.96, -0.18), Vec3::new(-0.06, -0.82, -0.42));
            p.set_r_arm(g, Vec3::new(-0.55, -0.35, 0.2), Vec3::new(-0.6, -0.1, 0.4));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::Mat, pose: p }
        }
        "cross_body_shoulder_stretch" => {
            let mut p = Pose::standing(g);
            p.set_l_arm(g, Vec3::new(-0.85, 0.05, 0.52), Vec3::new(-0.92, 0.12, 0.38));
            p.set_r_arm(g, Vec3::new(-0.05, -0.32, 0.94), Vec3::new(0.28, 0.85, 0.42));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "overhead_triceps_stretch" => {
            let mut p = Pose::standing(g);
            p.set_l_arm(g, Vec3::new(0.22, 0.96, 0.05), Vec3::new(-0.45, -0.85, -0.2));
            p.set_r_arm(g, Vec3::new(-0.22, 0.98, 0.1), Vec3::new(0.95, 0.25, 0.0));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "chest_opener" => {
            let mut p = Pose::standing(g);
            p.bend_torso_x(-0.14 - 0.06 * w);
            p.set_l_arm(g, Vec3::new(0.32, -0.68, -0.68), Vec3::new(-0.45, -0.65, -0.58));
            p.set_r_arm(g, Vec3::new(-0.32, -0.68, -0.68), Vec3::new(0.45, -0.65, -0.58));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::None, pose: p }
        }
        "side_bend_stretch" => {
            let mut p = Pose::standing(g);
            p.tilt_torso_z(0.42 * s);
            p.set_l_arm(g, Vec3::new(0.18, 1.0, 0.05), Vec3::new(-0.35 * s, 0.95, 0.05));
            p.set_r_arm(g, Vec3::new(-0.2, -0.98, 0.05), Vec3::new(-0.15, -0.98, 0.05));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "calf_stretch" => {
            let mut p = make_lunge(g, 0.45, true);
            p.bend_torso_x(0.32);
            let wall_z = 0.58;
            p.l_wrist = Vec3::new(pr.shoulder_half_w * 0.9, 1.24, wall_z - 0.02);
            p.r_wrist = Vec3::new(-pr.shoulder_half_w * 0.9, 1.24, wall_z - 0.02);
            p.l_hand = Vec3::new(pr.shoulder_half_w * 0.9, 1.32, wall_z - 0.01);
            p.r_hand = Vec3::new(-pr.shoulder_half_w * 0.9, 1.32, wall_z - 0.01);
            p.l_elbow = Vec3::new(pr.shoulder_half_w * 0.95, 1.22, (p.l_shoulder.z + wall_z) * 0.5);
            p.r_elbow = Vec3::new(-pr.shoulder_half_w * 0.95, 1.22, (p.r_shoulder.z + wall_z) * 0.5);
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::WallFront, pose: p }
        }
        "hip_flexor_stretch" => {
            let mut p = make_lunge(g, 0.94, true);
            p.bend_torso_x(-0.08);
            p.set_l_arm(g, Vec3::new(0.18, 0.96, 0.08), Vec3::new(0.06, 0.98, 0.08));
            p.set_r_arm(g, Vec3::new(-0.18, 0.96, 0.08), Vec3::new(-0.06, 0.98, 0.08));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::Mat, pose: p }
        }
        "figure_four_stretch" => {
            let mut p = make_supine(g);
            p.r_knee = Vec3::new(-pr.hip_half_w, 0.38, -0.26);
            p.r_ankle = Vec3::new(-pr.hip_half_w, 0.14, -0.48);
            p.l_knee = Vec3::new(0.28, 0.34, -0.18);
            p.l_ankle = Vec3::new(-0.12, 0.36, -0.22);
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::Floor3Q, prop: PropKind::Mat, pose: p }
        }
        "butterfly_stretch" => {
            let mut p = make_seated_floor(g);
            p.l_knee = Vec3::new(0.32, 0.12 + 0.08 * w, 0.18);
            p.r_knee = Vec3::new(-0.32, 0.12 + 0.08 * w, 0.18);
            p.l_ankle = Vec3::new(0.05, 0.06, 0.32);
            p.r_ankle = Vec3::new(-0.05, 0.06, 0.32);
            p.l_toe = Vec3::new(0.04, 0.07, 0.38);
            p.r_toe = Vec3::new(-0.04, 0.07, 0.38);
            p.set_l_arm(g, Vec3::new(0.18, -0.82, 0.55), Vec3::new(-0.35, -0.45, 0.8));
            p.set_r_arm(g, Vec3::new(-0.18, -0.82, 0.55), Vec3::new(0.35, -0.45, 0.8));
            ExerciseScene { camera: CameraPreset::Floor3Q, prop: PropKind::Mat, pose: p }
        }
        "knees_to_chest" => {
            let mut p = make_supine(g);
            p.l_knee = Vec3::new(pr.hip_half_w, 0.36, 0.18);
            p.r_knee = Vec3::new(-pr.hip_half_w, 0.36, 0.18);
            p.l_ankle = Vec3::new(pr.hip_half_w, 0.24, -0.14);
            p.r_ankle = Vec3::new(-pr.hip_half_w, 0.24, -0.14);
            p.set_l_arm(g, Vec3::new(0.18, 0.65, -0.72), Vec3::new(-0.1, 0.4, -0.9));
            p.set_r_arm(g, Vec3::new(-0.18, 0.65, -0.72), Vec3::new(0.1, 0.4, -0.9));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::FloorSide, prop: PropKind::Mat, pose: p }
        }
        "lying_spinal_twist" => {
            let mut p = make_supine(g);
            p.l_knee = Vec3::new(-0.28, 0.22, -0.18);
            p.l_ankle = Vec3::new(-0.38, 0.08, -0.42);
            p.set_l_arm(g, Vec3::new(1.0, 0.05, 0.0), Vec3::new(1.0, 0.05, 0.0));
            p.set_r_arm(g, Vec3::new(-1.0, 0.05, 0.0), Vec3::new(-1.0, 0.05, 0.0));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::Floor3Q, prop: PropKind::Mat, pose: p }
        }

        // ============================================================
        // 10. OFFICE & DESK (9)
        // ============================================================
        "sit_to_stand" => {
            let p = if w < 0.5 { make_seated_chair(g) } else { make_squat(g, (1.0 - w) * 1.4, 0.0, 0.5) };
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::Chair, pose: p }
        }
        "seated_march" => {
            let mut p = make_seated_chair(g);
            let l_up = s.max(0.0);
            let r_up = (-s).max(0.0);
            p.l_knee.y += 0.22 * l_up;
            p.l_ankle.y += 0.20 * l_up;
            p.l_toe.y += 0.20 * l_up;
            p.r_knee.y += 0.22 * r_up;
            p.r_ankle.y += 0.20 * r_up;
            p.r_toe.y += 0.20 * r_up;
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::Chair, pose: p }
        }
        "seated_leg_extension" => {
            let mut p = make_seated_chair(g);
            p.l_ankle = Vec3::new(pr.hip_half_w, lerp(0.055, 0.48, w), lerp(0.38, 0.78, w));
            p.l_toe = Vec3::new(pr.hip_half_w, p.l_ankle.y + 0.05, p.l_ankle.z + 0.12);
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::Chair, pose: p }
        }
        "seated_neck_stretch" => {
            let mut p = make_seated_chair(g);
            let tilt = 0.34 * s;
            let piv = p.neck_base;
            p.head = p.head.sub(piv).rotate_z(tilt).add(piv);
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::Chair, pose: p }
        }
        "seated_cat_cow" => {
            let mut p = make_seated_chair(g);
            p.bend_torso_x(0.34 * s);
            p.lumbar.z -= 0.06 * s;
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::Chair, pose: p }
        }
        "seated_spinal_twist" => {
            let mut p = make_seated_chair(g);
            p.twist_torso_y(0.62 * s);
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::Chair, pose: p }
        }
        "shoulder_shrug" => {
            let mut p = make_seated_chair(g);
            let lift = 0.065 * w;
            p.l_shoulder.y += lift;
            p.r_shoulder.y += lift;
            p.l_elbow.y += lift * 0.8;
            p.r_elbow.y += lift * 0.8;
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::Chair, pose: p }
        }
        "wrist_circles" => {
            let mut p = make_seated_chair(g);
            p.set_l_arm(g, Vec3::new(0.25, -0.65, 0.72), Vec3::new(0.1 + 0.15 * ang.cos(), 0.1 + 0.15 * ang.sin(), 0.95));
            p.set_r_arm(g, Vec3::new(-0.25, -0.65, 0.72), Vec3::new(-0.1 - 0.15 * ang.cos(), 0.1 + 0.15 * ang.sin(), 0.95));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::Chair, pose: p }
        }
        "desk_push_up" => {
            let mut p = Pose::standing(g);
            p.rotate_around_x(p.l_ankle, 0.56 + 0.24 * w);
            p.set_l_arm(g, Vec3::new(0.18, -0.25, 0.95), Vec3::new(0.05, lerp(-0.1, 0.4, w), 0.92));
            p.set_r_arm(g, Vec3::new(-0.18, -0.25, 0.95), Vec3::new(-0.05, lerp(-0.1, 0.4, w), 0.92));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::Desk, pose: p }
        }

        // ============================================================
        // 11. BALANCE & MOBILITY (8)
        // ============================================================
        "single_leg_stand" => {
            let mut p = Pose::standing(g);
            p.set_l_leg(g, Vec3::new(0.04, 0.05, 0.95), Vec3::new(0.02, -0.98, -0.15), Vec3::new(0.0, -0.2, 1.0));
            p.set_l_arm(g, Vec3::new(0.85, -0.18 + 0.08 * s, 0.2), Vec3::new(0.9, -0.1, 0.2));
            p.set_r_arm(g, Vec3::new(-0.85, -0.18 - 0.08 * s, 0.2), Vec3::new(-0.9, -0.1, 0.2));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "heel_to_toe_walk" => {
            let mut p = Pose::standing(g);
            p.l_ankle = Vec3::new(0.02, 0.055, 0.24 * s);
            p.l_toe = Vec3::new(0.02, 0.02, p.l_ankle.z + 0.13);
            p.r_ankle = Vec3::new(-0.02, 0.055, -0.24 * s);
            p.r_toe = Vec3::new(-0.02, 0.02, p.r_ankle.z + 0.13);
            p.set_l_arm(g, Vec3::new(0.95, -0.12, 0.08), Vec3::new(0.95, -0.12, 0.08));
            p.set_r_arm(g, Vec3::new(-0.95, -0.12, 0.08), Vec3::new(-0.95, -0.12, 0.08));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
        "knee_raise_hold" => {
            let mut p = Pose::standing(g);
            p.set_l_leg(g, Vec3::new(0.04, 0.22 + 0.06 * w, 0.96), Vec3::new(0.02, -0.98, -0.12), Vec3::new(0.0, -0.2, 1.0));
            p.set_l_arm(g, Vec3::new(0.22, -0.85, 0.45), Vec3::new(-0.2, -0.2, 0.92));
            p.set_r_arm(g, Vec3::new(-0.22, -0.85, 0.45), Vec3::new(0.2, -0.2, 0.92));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::None, pose: p }
        }
        "single_leg_reach" => {
            let mut p = Pose::standing(g);
            p.bend_torso_x(1.05 * w);
            p.set_l_leg(g, Vec3::new(0.04, -lerp(1.0, 0.12, w), -lerp(0.0, 1.0, w)), Vec3::new(0.02, -lerp(1.0, 0.12, w), -lerp(0.0, 1.0, w)), Vec3::new(0.0, -0.5, -0.8));
            p.set_l_arm(g, Vec3::new(0.14, -lerp(0.95, 0.15, w), lerp(0.08, 1.0, w)), Vec3::new(0.04, -lerp(0.95, 0.15, w), lerp(0.08, 1.0, w)));
            p.set_r_arm(g, Vec3::new(-0.14, -lerp(0.95, 0.15, w), lerp(0.08, 1.0, w)), Vec3::new(-0.04, -lerp(0.95, 0.15, w), lerp(0.08, 1.0, w)));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::None, pose: p }
        }
        "worlds_greatest_stretch" => {
            let mut p = make_lunge(g, 0.92, true);
            p.bend_torso_x(0.45);
            p.twist_torso_y(0.55 * w);
            p.set_l_arm(g, Vec3::new(0.18, lerp(-0.85, 0.95, w), 0.25), Vec3::new(0.1, lerp(-0.85, 0.95, w), 0.2));
            p.set_r_arm(g, Vec3::new(-0.18, -0.95, 0.35), Vec3::new(-0.1, -0.95, 0.35));
            ExerciseScene { camera: CameraPreset::Side3Q, prop: PropKind::Mat, pose: p }
        }
        "hip_90_90_switch" => {
            let mut p = make_seated_floor(g);
            p.l_knee = Vec3::new(0.30 * s, 0.09, 0.30);
            p.r_knee = Vec3::new(-0.30 * s, 0.09, 0.24);
            p.l_ankle = Vec3::new(0.45 * s, 0.06, 0.05);
            p.r_ankle = Vec3::new(-0.45 * s, 0.06, 0.02);
            p.set_l_arm(g, Vec3::new(0.45, -0.78, -0.35), Vec3::new(0.55, -0.82, -0.35));
            p.set_r_arm(g, Vec3::new(-0.45, -0.78, -0.35), Vec3::new(-0.55, -0.82, -0.35));
            ExerciseScene { camera: CameraPreset::Floor3Q, prop: PropKind::Mat, pose: p }
        }
        "open_book_rotation" => {
            let mut p = make_supine(g);
            p.l_knee = Vec3::new(-0.28, 0.22, -0.22);
            p.r_knee = Vec3::new(-0.24, 0.14, -0.22);
            p.set_l_arm(g, Vec3::new(lerp(-0.8, 0.95, w), lerp(0.15, 0.65, w), 0.1), Vec3::new(lerp(-0.8, 0.95, w), lerp(0.15, 0.65, w), 0.1));
            p.set_r_arm(g, Vec3::new(-0.85, 0.05, 0.12), Vec3::new(-0.85, 0.05, 0.12));
            p.ground_to_floor();
            ExerciseScene { camera: CameraPreset::Floor3Q, prop: PropKind::Mat, pose: p }
        }
        "deep_squat_hold" => {
            let mut p = make_squat(g, 0.96 + 0.04 * w, 0.65, 0.0);
            p.set_l_arm(g, Vec3::new(0.22, -0.45, 0.85), Vec3::new(-0.35, 0.25, 0.85));
            p.set_r_arm(g, Vec3::new(-0.22, -0.45, 0.85), Vec3::new(0.35, 0.25, 0.85));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::Mat, pose: p }
        }

        // Any unexpected future exercise defaults cleanly to standing athletic breathing
        _ => {
            let mut p = Pose::standing(g);
            p.translate(Vec3::new(0.0, 0.02 * w, 0.0));
            ExerciseScene { camera: CameraPreset::Front3Q, prop: PropKind::None, pose: p }
        }
    }
}
