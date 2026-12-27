use crate::math3d::Vec3;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Gender {
    Female,
    Male,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum PropKind {
    None,
    Mat,
    WallBack,
    WallFront,
    Chair,
    Desk,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum CameraPreset {
    Front3Q,
    Side3Q,
    FloorSide,
    Floor3Q,
}

/// Anatomically proportioned 3D human skeleton.
/// Right-handed world space:
///   +X = viewer's right (character's left when facing +Z)
///   +Y = up (y = 0.0 is the studio floor)
///   +Z = toward camera (character faces +Z in standard front pose)
#[derive(Clone, Copy, Debug)]
pub struct Pose {
    pub pelvis: Vec3,
    pub lumbar: Vec3,
    pub thorax: Vec3,
    pub neck_base: Vec3,
    pub head: Vec3,
    pub head_dir: Vec3,

    pub l_shoulder: Vec3,
    pub l_elbow: Vec3,
    pub l_wrist: Vec3,
    pub l_hand: Vec3,

    pub r_shoulder: Vec3,
    pub r_elbow: Vec3,
    pub r_wrist: Vec3,
    pub r_hand: Vec3,

    pub l_hip: Vec3,
    pub l_knee: Vec3,
    pub l_ankle: Vec3,
    pub l_toe: Vec3,

    pub r_hip: Vec3,
    pub r_knee: Vec3,
    pub r_ankle: Vec3,
    pub r_toe: Vec3,
}

#[derive(Clone, Copy, Debug)]
pub struct Proportions {
    pub shoulder_half_w: f64,
    pub hip_half_w: f64,
    pub waist_half_w: f64,
    pub upper_arm: f64,
    pub forearm: f64,
    pub hand_len: f64,
    pub thigh: f64,
    pub calf: f64,
    pub foot_len: f64,
    pub torso_h: f64,
    pub head_r: f64,
    pub limb_scale: f64,
}

impl Proportions {
    pub fn for_gender(gender: Gender) -> Self {
        match gender {
            Gender::Male => Self {
                shoulder_half_w: 0.215,
                hip_half_w: 0.118,
                waist_half_w: 0.132,
                upper_arm: 0.295,
                forearm: 0.255,
                hand_len: 0.085,
                thigh: 0.435,
                calf: 0.420,
                foot_len: 0.135,
                torso_h: 0.505,
                head_r: 0.112,
                limb_scale: 1.06,
            },
            Gender::Female => Self {
                shoulder_half_w: 0.180,
                hip_half_w: 0.128,
                waist_half_w: 0.105,
                upper_arm: 0.275,
                forearm: 0.240,
                hand_len: 0.075,
                thigh: 0.425,
                calf: 0.410,
                foot_len: 0.120,
                torso_h: 0.475,
                head_r: 0.106,
                limb_scale: 0.94,
            },
        }
    }
}

impl Pose {
    /// Neutral athletic standing pose facing +Z with feet on y = 0.
    pub fn standing(gender: Gender) -> Self {
        let p = Proportions::for_gender(gender);
        let pelvis_y = p.thigh + p.calf + 0.03;
        let pelvis = Vec3::new(0.0, pelvis_y, 0.0);
        let lumbar = Vec3::new(0.0, pelvis_y + p.torso_h * 0.36, 0.01);
        let thorax = Vec3::new(0.0, pelvis_y + p.torso_h * 0.80, 0.01);
        let neck_base = Vec3::new(0.0, pelvis_y + p.torso_h, 0.0);
        let head = Vec3::new(0.0, neck_base.y + p.head_r * 1.48, 0.01);

        let l_sh = Vec3::new(p.shoulder_half_w, thorax.y + 0.06, 0.0);
        let r_sh = Vec3::new(-p.shoulder_half_w, thorax.y + 0.06, 0.0);
        let l_el = Vec3::new(p.shoulder_half_w + 0.035, l_sh.y - p.upper_arm, 0.01);
        let r_el = Vec3::new(-p.shoulder_half_w - 0.035, r_sh.y - p.upper_arm, 0.01);
        let l_wr = Vec3::new(l_el.x + 0.015, l_el.y - p.forearm, 0.04);
        let r_wr = Vec3::new(r_el.x - 0.015, r_el.y - p.forearm, 0.04);
        let l_ha = Vec3::new(l_wr.x, l_wr.y - p.hand_len, l_wr.z + 0.015);
        let r_ha = Vec3::new(r_wr.x, r_wr.y - p.hand_len, r_wr.z + 0.015);

        let l_hip = Vec3::new(p.hip_half_w, pelvis_y - 0.02, 0.0);
        let r_hip = Vec3::new(-p.hip_half_w, pelvis_y - 0.02, 0.0);
        let l_kn = Vec3::new(p.hip_half_w, p.calf + 0.03, 0.02);
        let r_kn = Vec3::new(-p.hip_half_w, p.calf + 0.03, 0.02);
        let l_an = Vec3::new(p.hip_half_w, 0.055, 0.0);
        let r_an = Vec3::new(-p.hip_half_w, 0.055, 0.0);
        let l_to = Vec3::new(p.hip_half_w, 0.02, p.foot_len);
        let r_to = Vec3::new(-p.hip_half_w, 0.02, p.foot_len);

        Self {
            pelvis,
            lumbar,
            thorax,
            neck_base,
            head,
            head_dir: Vec3::new(0.0, 0.0, 1.0),
            l_shoulder: l_sh,
            l_elbow: l_el,
            l_wrist: l_wr,
            l_hand: l_ha,
            r_shoulder: r_sh,
            r_elbow: r_el,
            r_wrist: r_wr,
            r_hand: r_ha,
            l_hip,
            l_knee: l_kn,
            l_ankle: l_an,
            l_toe: l_to,
            r_hip,
            r_knee: r_kn,
            r_ankle: r_an,
            r_toe: r_to,
        }
    }

    /// Translate the entire body in world space.
    pub fn translate(&mut self, delta: Vec3) {
        self.pelvis = self.pelvis.add(delta);
        self.lumbar = self.lumbar.add(delta);
        self.thorax = self.thorax.add(delta);
        self.neck_base = self.neck_base.add(delta);
        self.head = self.head.add(delta);

        self.l_shoulder = self.l_shoulder.add(delta);
        self.l_elbow = self.l_elbow.add(delta);
        self.l_wrist = self.l_wrist.add(delta);
        self.l_hand = self.l_hand.add(delta);

        self.r_shoulder = self.r_shoulder.add(delta);
        self.r_elbow = self.r_elbow.add(delta);
        self.r_wrist = self.r_wrist.add(delta);
        self.r_hand = self.r_hand.add(delta);

        self.l_hip = self.l_hip.add(delta);
        self.l_knee = self.l_knee.add(delta);
        self.l_ankle = self.l_ankle.add(delta);
        self.l_toe = self.l_toe.add(delta);

        self.r_hip = self.r_hip.add(delta);
        self.r_knee = self.r_knee.add(delta);
        self.r_ankle = self.r_ankle.add(delta);
        self.r_toe = self.r_toe.add(delta);
    }

    /// Rotate the entire pose around a pivot point on X axis (forward/back lean).
    pub fn rotate_around_x(&mut self, pivot: Vec3, rad: f64) {
        let f = |v: Vec3| v.sub(pivot).rotate_x(rad).add(pivot);
        self.pelvis = f(self.pelvis);
        self.lumbar = f(self.lumbar);
        self.thorax = f(self.thorax);
        self.neck_base = f(self.neck_base);
        self.head = f(self.head);
        self.head_dir = self.head_dir.rotate_x(rad);

        self.l_shoulder = f(self.l_shoulder);
        self.l_elbow = f(self.l_elbow);
        self.l_wrist = f(self.l_wrist);
        self.l_hand = f(self.l_hand);

        self.r_shoulder = f(self.r_shoulder);
        self.r_elbow = f(self.r_elbow);
        self.r_wrist = f(self.r_wrist);
        self.r_hand = f(self.r_hand);

        self.l_hip = f(self.l_hip);
        self.l_knee = f(self.l_knee);
        self.l_ankle = f(self.l_ankle);
        self.l_toe = f(self.l_toe);

        self.r_hip = f(self.r_hip);
        self.r_knee = f(self.r_knee);
        self.r_ankle = f(self.r_ankle);
        self.r_toe = f(self.r_toe);
    }

    /// Rotate the entire pose around a pivot point on Y axis.
    pub fn rotate_around_y(&mut self, pivot: Vec3, rad: f64) {
        let f = |v: Vec3| v.sub(pivot).rotate_y(rad).add(pivot);
        self.pelvis = f(self.pelvis);
        self.lumbar = f(self.lumbar);
        self.thorax = f(self.thorax);
        self.neck_base = f(self.neck_base);
        self.head = f(self.head);
        self.head_dir = self.head_dir.rotate_y(rad);

        self.l_shoulder = f(self.l_shoulder);
        self.l_elbow = f(self.l_elbow);
        self.l_wrist = f(self.l_wrist);
        self.l_hand = f(self.l_hand);

        self.r_shoulder = f(self.r_shoulder);
        self.r_elbow = f(self.r_elbow);
        self.r_wrist = f(self.r_wrist);
        self.r_hand = f(self.r_hand);

        self.l_hip = f(self.l_hip);
        self.l_knee = f(self.l_knee);
        self.l_ankle = f(self.l_ankle);
        self.l_toe = f(self.l_toe);

        self.r_hip = f(self.r_hip);
        self.r_knee = f(self.r_knee);
        self.r_ankle = f(self.r_ankle);
        self.r_toe = f(self.r_toe);
    }

    /// Rotate only the upper body (above pelvis) around pelvis on X axis.
    pub fn bend_torso_x(&mut self, rad: f64) {
        let piv = self.pelvis;
        let f = |v: Vec3| v.sub(piv).rotate_x(rad).add(piv);
        self.lumbar = f(self.lumbar);
        self.thorax = f(self.thorax);
        self.neck_base = f(self.neck_base);
        self.head = f(self.head);
        self.head_dir = self.head_dir.rotate_x(rad);

        self.l_shoulder = f(self.l_shoulder);
        self.l_elbow = f(self.l_elbow);
        self.l_wrist = f(self.l_wrist);
        self.l_hand = f(self.l_hand);

        self.r_shoulder = f(self.r_shoulder);
        self.r_elbow = f(self.r_elbow);
        self.r_wrist = f(self.r_wrist);
        self.r_hand = f(self.r_hand);
    }

    /// Twist upper body around pelvis on Y axis (torso rotations, punches, twists).
    pub fn twist_torso_y(&mut self, rad: f64) {
        let piv = self.pelvis;
        let f = |v: Vec3, amt: f64| v.sub(piv).rotate_y(rad * amt).add(piv);
        self.lumbar = f(self.lumbar, 0.35);
        self.thorax = f(self.thorax, 0.8);
        self.neck_base = f(self.neck_base, 0.9);
        self.head = f(self.head, 0.95);
        self.head_dir = self.head_dir.rotate_y(rad * 0.95);

        self.l_shoulder = f(self.l_shoulder, 1.0);
        self.l_elbow = f(self.l_elbow, 1.0);
        self.l_wrist = f(self.l_wrist, 1.0);
        self.l_hand = f(self.l_hand, 1.0);

        self.r_shoulder = f(self.r_shoulder, 1.0);
        self.r_elbow = f(self.r_elbow, 1.0);
        self.r_wrist = f(self.r_wrist, 1.0);
        self.r_hand = f(self.r_hand, 1.0);
    }

    /// Side-bend upper body around pelvis on Z axis.
    pub fn tilt_torso_z(&mut self, rad: f64) {
        let piv = self.pelvis;
        let f = |v: Vec3| v.sub(piv).rotate_z(rad).add(piv);
        self.lumbar = f(self.lumbar);
        self.thorax = f(self.thorax);
        self.neck_base = f(self.neck_base);
        self.head = f(self.head);
        self.head_dir = self.head_dir.rotate_z(rad);

        self.l_shoulder = f(self.l_shoulder);
        self.l_elbow = f(self.l_elbow);
        self.l_wrist = f(self.l_wrist);
        self.l_hand = f(self.l_hand);

        self.r_shoulder = f(self.r_shoulder);
        self.r_elbow = f(self.r_elbow);
        self.r_wrist = f(self.r_wrist);
        self.r_hand = f(self.r_hand);
    }

    /// Set left arm by explicit direction vectors for upper arm and forearm.
    pub fn set_l_arm(&mut self, g: Gender, upper_dir: Vec3, fore_dir: Vec3) {
        let p = Proportions::for_gender(g);
        let u = upper_dir.normalized();
        let f = fore_dir.normalized();
        self.l_elbow = self.l_shoulder.add(u.scale(p.upper_arm));
        self.l_wrist = self.l_elbow.add(f.scale(p.forearm));
        self.l_hand = self.l_wrist.add(f.scale(p.hand_len));
    }

    /// Set right arm by explicit direction vectors for upper arm and forearm.
    pub fn set_r_arm(&mut self, g: Gender, upper_dir: Vec3, fore_dir: Vec3) {
        let p = Proportions::for_gender(g);
        let u = upper_dir.normalized();
        let f = fore_dir.normalized();
        self.r_elbow = self.r_shoulder.add(u.scale(p.upper_arm));
        self.r_wrist = self.r_elbow.add(f.scale(p.forearm));
        self.r_hand = self.r_wrist.add(f.scale(p.hand_len));
    }

    /// Set left leg by explicit direction vectors for thigh, calf, and foot.
    pub fn set_l_leg(&mut self, g: Gender, thigh_dir: Vec3, calf_dir: Vec3, toe_dir: Vec3) {
        let p = Proportions::for_gender(g);
        let th = thigh_dir.normalized();
        let ca = calf_dir.normalized();
        let td = toe_dir.normalized();
        self.l_knee = self.l_hip.add(th.scale(p.thigh));
        self.l_ankle = self.l_knee.add(ca.scale(p.calf));
        self.l_toe = self.l_ankle.add(td.scale(p.foot_len));
    }

    /// Set right leg by explicit direction vectors for thigh, calf, and foot.
    pub fn set_r_leg(&mut self, g: Gender, thigh_dir: Vec3, calf_dir: Vec3, toe_dir: Vec3) {
        let p = Proportions::for_gender(g);
        let th = thigh_dir.normalized();
        let ca = calf_dir.normalized();
        let td = toe_dir.normalized();
        self.r_knee = self.r_hip.add(th.scale(p.thigh));
        self.r_ankle = self.r_knee.add(ca.scale(p.calf));
        self.r_toe = self.r_ankle.add(td.scale(p.foot_len));
    }

    /// Place body onto the floor plane so its lowest contact point sits at y = 0.0.
    pub fn ground_to_floor(&mut self) {
        let pts = [
            self.pelvis,
            self.l_knee,
            self.r_knee,
            self.l_ankle,
            self.r_ankle,
            self.l_toe,
            self.r_toe,
            self.l_wrist,
            self.r_wrist,
            self.l_hand,
            self.r_hand,
            self.l_elbow,
            self.r_elbow,
            self.l_shoulder,
            self.r_shoulder,
        ];
        let min_y = pts
            .iter()
            .map(|v| v.y)
            .fold(f64::INFINITY, f64::min);
        if min_y.is_finite() {
            self.translate(Vec3::new(0.0, -min_y + 0.015, 0.0));
        }
    }

    /// Approximate center X/Z of the body for shadow placement.
    pub fn center_xz(&self) -> (f64, f64) {
        let cx = (self.pelvis.x + self.thorax.x) * 0.5;
        let cz = (self.pelvis.z + self.thorax.z) * 0.5;
        (cx, cz)
    }

    /// Approximate minimum height above floor for shadow scaling.
    pub fn min_height(&self) -> f64 {
        [self.l_toe.y, self.r_toe.y, self.l_ankle.y, self.r_ankle.y, self.l_hand.y, self.r_hand.y]
            .into_iter()
            .fold(f64::INFINITY, f64::min)
            .max(0.0)
    }
}

/// Complete rendered animation specification for one exercise.
pub struct ExerciseScene {
    pub camera: CameraPreset,
    pub prop: PropKind,
    pub pose: Pose,
}
