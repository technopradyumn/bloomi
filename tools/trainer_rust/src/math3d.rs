/// Lightweight 3D vector & perspective camera math for Rust-generated
/// human-body trainer animations. Zero external dependencies.

pub const TAU: f64 = std::f64::consts::TAU;

#[derive(Clone, Copy, Debug, Default)]
pub struct Vec3 {
    pub x: f64,
    pub y: f64,
    pub z: f64,
}

impl Vec3 {
    #[inline]
    pub const fn new(x: f64, y: f64, z: f64) -> Self {
        Self { x, y, z }
    }

    #[inline]
    pub fn add(self, o: Self) -> Self {
        Self::new(self.x + o.x, self.y + o.y, self.z + o.z)
    }

    #[inline]
    pub fn sub(self, o: Self) -> Self {
        Self::new(self.x - o.x, self.y - o.y, self.z - o.z)
    }

    #[inline]
    pub fn scale(self, s: f64) -> Self {
        Self::new(self.x * s, self.y * s, self.z * s)
    }

    #[inline]
    pub fn dot(self, o: Self) -> f64 {
        self.x * o.x + self.y * o.y + self.z * o.z
    }

    #[inline]
    pub fn len(self) -> f64 {
        self.dot(self).sqrt()
    }

    #[inline]
    pub fn normalized(self) -> Self {
        let l = self.len();
        if l > 1e-6 {
            self.scale(1.0 / l)
        } else {
            Self::new(0.0, 1.0, 0.0)
        }
    }

    #[inline]
    pub fn rotate_x(self, rad: f64) -> Self {
        let (s, c) = rad.sin_cos();
        Self::new(self.x, self.y * c - self.z * s, self.y * s + self.z * c)
    }

    #[inline]
    pub fn rotate_y(self, rad: f64) -> Self {
        let (s, c) = rad.sin_cos();
        Self::new(self.x * c + self.z * s, self.y, -self.x * s + self.z * c)
    }

    #[inline]
    pub fn rotate_z(self, rad: f64) -> Self {
        let (s, c) = rad.sin_cos();
        Self::new(self.x * c - self.y * s, self.x * s + self.y * c, self.z)
    }
}

#[derive(Clone, Copy, Debug)]
pub struct Vec2 {
    pub x: f64,
    pub y: f64,
}

impl Vec2 {
    #[inline]
    pub const fn new(x: f64, y: f64) -> Self {
        Self { x, y }
    }

    #[inline]
    pub fn add(self, o: Self) -> Self {
        Self::new(self.x + o.x, self.y + o.y)
    }

    #[inline]
    pub fn sub(self, o: Self) -> Self {
        Self::new(self.x - o.x, self.y - o.y)
    }

    #[inline]
    pub fn scale(self, s: f64) -> Self {
        Self::new(self.x * s, self.y * s)
    }

    #[inline]
    pub fn len(self) -> f64 {
        (self.x * self.x + self.y * self.y).sqrt()
    }

    #[inline]
    pub fn normalized(self) -> Self {
        let l = self.len();
        if l > 1e-6 {
            self.scale(1.0 / l)
        } else {
            Self::new(1.0, 0.0)
        }
    }

    #[inline]
    pub fn perp(self) -> Self {
        Self::new(-self.y, self.x)
    }
}

#[derive(Clone, Copy, Debug)]
pub struct Projected {
    pub pt: Vec2,
    /// Larger depth means further from camera (drawn earlier).
    pub depth: f64,
    /// Perspective scale factor applied to limb thickness/radii.
    pub scale: f64,
}

#[derive(Clone, Copy, Debug)]
pub struct Camera {
    pub yaw: f64,
    pub pitch: f64,
    pub dist: f64,
    pub focal: f64,
    pub cx: f64,
    pub cy: f64,
    pub target_y: f64,
}

impl Camera {
    pub fn front_3q() -> Self {
        Self {
            yaw: 0.24,      // ~14 deg slight 3/4 turn for real 3D depth
            pitch: 0.14,    // ~8 deg slightly elevated studio lens
            dist: 4.35,
            focal: 790.0,
            cx: 256.0,
            cy: 266.0,
            target_y: 0.90,
        }
    }

    pub fn side_3q() -> Self {
        Self {
            yaw: 1.24,      // ~71 deg dramatic athletic 3/4 side view
            pitch: 0.14,
            dist: 4.35,
            focal: 790.0,
            cx: 256.0,
            cy: 266.0,
            target_y: 0.88,
        }
    }

    pub fn floor_side() -> Self {
        Self {
            yaw: 1.28,
            pitch: 0.26,    // Slightly higher camera for floor/mat exercises
            dist: 4.25,
            focal: 760.0,
            cx: 256.0,
            cy: 274.0,
            target_y: 0.42,
        }
    }

    pub fn floor_3q() -> Self {
        Self {
            yaw: 0.56,
            pitch: 0.30,
            dist: 4.25,
            focal: 760.0,
            cx: 256.0,
            cy: 274.0,
            target_y: 0.42,
        }
    }

    pub fn project(&self, world: Vec3) -> Projected {
        let p = Vec3::new(world.x, world.y - self.target_y, world.z);
        let r = p.rotate_y(self.yaw).rotate_x(self.pitch);
        let z_cam = (self.dist - r.z).max(0.8);
        let s = self.focal / z_cam;
        Projected {
            pt: Vec2::new(self.cx + r.x * s, self.cy - r.y * s),
            depth: z_cam,
            scale: s / 182.0,
        }
    }
}

/// Smooth sinusoidal oscillation in [0, 1] starting at 0, peaking at 0.5.
#[inline]
pub fn wave01(t: f64) -> f64 {
    0.5 - 0.5 * (TAU * t).cos()
}

/// Smooth signed oscillation in [-1, 1].
#[inline]
pub fn wave_signed(t: f64) -> f64 {
    (TAU * t).sin()
}

#[inline]
pub fn lerp(a: f64, b: f64, t: f64) -> f64 {
    a + (b - a) * t
}
