mod lottie;
mod math3d;
mod poses;
mod skeleton;

use std::env;
use std::fs;
use std::path::Path;

use lottie::render_exercise_lottie;
use poses::sample_exercise_scene;
use skeleton::{CameraPreset, Gender};

struct ExerciseMeta {
    id: String,
    loop_seconds: f64,
    enabled: bool,
}

/// Parse exercise IDs, loop durations, and enabled flags from `assets/data/exercises.json`
/// without external dependencies.
fn parse_catalog(content: &str) -> Vec<ExerciseMeta> {
    let mut exercises: Vec<ExerciseMeta> = Vec::new();
    let mut in_exercises = false;
    let mut current_id: Option<String> = None;
    let mut current_enabled: Option<bool> = None;
    let mut current_loop: f64 = 0.0;
    let mut in_phases = false;

    for line in content.lines() {
        let trimmed = line.trim();
        if trimmed.starts_with("\"exercises\"") {
            in_exercises = true;
            continue;
        }
        if !in_exercises {
            continue;
        }
        if let Some(rest) = trimmed.strip_prefix("\"id\": \"") {
            if let Some(prev_id) = current_id.take() {
                exercises.push(ExerciseMeta {
                    id: prev_id,
                    loop_seconds: if current_loop > 0.0 { current_loop } else { 2.2 },
                    enabled: current_enabled.unwrap_or(true),
                });
                current_enabled = None;
                current_loop = 0.0;
                in_phases = false;
            }
            if let Some(end) = rest.find('"') {
                current_id = Some(rest[..end].to_string());
            }
        } else if trimmed.starts_with("\"phases\"") {
            in_phases = true;
        } else if in_phases && trimmed.starts_with(']') {
            in_phases = false;
        } else if in_phases {
            if let Some(rest) = trimmed.strip_prefix("\"seconds\": ") {
                let val = rest.trim_end_matches(',').trim();
                if let Ok(sec) = val.parse::<f64>() {
                    current_loop += sec;
                }
            }
        } else if let Some(rest) = trimmed.strip_prefix("\"enabled\": ") {
            let val = rest.trim_end_matches(',').trim();
            current_enabled = Some(val == "true");
        }
    }
    if let Some(prev_id) = current_id.take() {
        exercises.push(ExerciseMeta {
            id: prev_id,
            loop_seconds: if current_loop > 0.0 { current_loop } else { 2.2 },
            enabled: current_enabled.unwrap_or(true),
        });
    }
    exercises
}

fn camera_for_view(default_cam: CameraPreset, view: &str) -> CameraPreset {
    let is_floor = matches!(default_cam, CameraPreset::FloorSide | CameraPreset::Floor3Q);
    match (is_floor, view) {
        (true, "front") => CameraPreset::Floor3Q,
        (true, _) => CameraPreset::FloorSide,
        (false, "front") => CameraPreset::Front3Q,
        (false, _) => CameraPreset::Side3Q,
    }
}

fn main() {
    let args: Vec<String> = env::args().collect();
    let do_generate = args.iter().any(|a| a == "--generate");
    let do_enable_all = args.iter().any(|a| a == "--enable-all");
    let export_poses_path = args
        .windows(2)
        .find(|w| w[0] == "--export-poses")
        .map(|w| w[1].clone());
    let export_filter: Option<Vec<String>> = args
        .windows(2)
        .find(|w| w[0] == "--only")
        .map(|w| w[1].split(',').map(|s| s.trim().to_string()).collect());

    let catalog_path = Path::new("assets/data/exercises.json");
    if !catalog_path.exists() {
        eprintln!(
            "ERROR: {} not found. Run from the Bloomi repo root.",
            catalog_path.display()
        );
        std::process::exit(1);
    }

    let content = match fs::read_to_string(catalog_path) {
        Ok(c) => c,
        Err(e) => {
            eprintln!("ERROR: Failed to read {}: {}", catalog_path.display(), e);
            std::process::exit(1);
        }
    };

    let exercises = parse_catalog(&content);

    if let Some(out_file) = export_poses_path {
        use std::fmt::Write as FmtWrite;
        let mut out = String::with_capacity(2 * 1024 * 1024);
        out.push_str("{\"exercises\":[");
        let mut first_ex = true;
        let num_frames: usize = 8;

        for ex in &exercises {
            if let Some(ref filter) = export_filter {
                if !filter.iter().any(|f| f == &ex.id) {
                    continue;
                }
            }
            if !first_ex {
                out.push(',');
            }
            first_ex = false;
            let _ = write!(out, "{{\"id\":\"{}\",\"loop\":{:.2},\"genders\":{{", ex.id, ex.loop_seconds.clamp(1.6, 2.8));
            for (gi, (gname, gender)) in [("female", Gender::Female), ("male", Gender::Male)].iter().enumerate() {
                if gi > 0 {
                    out.push(',');
                }
                let s0 = sample_exercise_scene(&ex.id, *gender, 0.0);
                let prop_str = match s0.prop {
                    skeleton::PropKind::None => "none",
                    skeleton::PropKind::Mat => "mat",
                    skeleton::PropKind::WallBack => "wall_back",
                    skeleton::PropKind::WallFront => "wall_front",
                    skeleton::PropKind::Chair => "chair",
                    skeleton::PropKind::Desk => "desk",
                };
                let is_floor = matches!(s0.camera, CameraPreset::FloorSide | CameraPreset::Floor3Q);
                let _ = write!(
                    out,
                    "\"{}\":{{\"prop\":\"{}\",\"floor\":{},\"frames\":[",
                    gname,
                    prop_str,
                    if is_floor { "true" } else { "false" }
                );
                for f in 0..num_frames {
                    if f > 0 {
                        out.push(',');
                    }
                    let t = f as f64 / num_frames as f64;
                    let p = sample_exercise_scene(&ex.id, *gender, t).pose;
                    let v = |vec: math3d::Vec3| format!("[{:.4},{:.4},{:.4}]", vec.x, vec.y, vec.z);
                    let _ = write!(
                        out,
                        "{{\"pelvis\":{},\"lumbar\":{},\"thorax\":{},\"neck\":{},\"head\":{},\"head_dir\":{},\"l_sh\":{},\"l_el\":{},\"l_wr\":{},\"l_ha\":{},\"r_sh\":{},\"r_el\":{},\"r_wr\":{},\"r_ha\":{},\"l_hip\":{},\"l_kn\":{},\"l_an\":{},\"l_to\":{},\"r_hip\":{},\"r_kn\":{},\"r_an\":{},\"r_to\":{}}}",
                        v(p.pelvis), v(p.lumbar), v(p.thorax), v(p.neck_base), v(p.head), v(p.head_dir),
                        v(p.l_shoulder), v(p.l_elbow), v(p.l_wrist), v(p.l_hand),
                        v(p.r_shoulder), v(p.r_elbow), v(p.r_wrist), v(p.r_hand),
                        v(p.l_hip), v(p.l_knee), v(p.l_ankle), v(p.l_toe),
                        v(p.r_hip), v(p.r_knee), v(p.r_ankle), v(p.r_toe)
                    );
                }
                out.push_str("]}");
            }
            out.push_str("}}");
        }
        out.push_str("]}");
        if let Err(e) = fs::write(&out_file, out) {
            eprintln!("ERROR: Failed to write {}: {}", out_file, e);
            std::process::exit(1);
        }
        println!("Exported 3D poses to {}", out_file);
        if !do_generate && !do_enable_all {
            return;
        }
    }

    if do_generate {
        let mut total_bytes: usize = 0;
        let mut total_files: usize = 0;

        for gender_name in ["female", "male"] {
            let gender = if gender_name == "female" {
                Gender::Female
            } else {
                Gender::Male
            };
            for view_name in ["front", "side"] {
                let dir_str = format!("assets/trainer/{}/{}", gender_name, view_name);
                let dir = Path::new(&dir_str);
                if let Err(e) = fs::create_dir_all(dir) {
                    eprintln!("ERROR: Failed to create {}: {}", dir.display(), e);
                    std::process::exit(1);
                }

                for ex in &exercises {
                    let loop_sec = ex.loop_seconds.clamp(1.6, 2.8);
                    let first_scene = sample_exercise_scene(&ex.id, gender, 0.0);
                    let cam = camera_for_view(first_scene.camera, view_name);
                    let json = render_exercise_lottie(
                        &ex.id,
                        gender,
                        cam,
                        first_scene.prop,
                        loop_sec,
                        |t| sample_exercise_scene(&ex.id, gender, t).pose,
                    );
                    let out_path = dir.join(format!("{}.json", ex.id));
                    total_bytes += json.len();
                    total_files += 1;
                    if let Err(e) = fs::write(&out_path, json) {
                        eprintln!("ERROR: Failed to write {}: {}", out_path.display(), e);
                        std::process::exit(1);
                    }
                }
            }
        }

        println!(
            "Generated {} 3D human-body Lottie animations ({} exercises x 2 genders x 2 views, {:.2} MB total).",
            total_files,
            exercises.len(),
            total_bytes as f64 / (1024.0 * 1024.0)
        );
    }

    if do_enable_all {
        let updated = content.replace("\"enabled\": false", "\"enabled\": true");
        if let Err(e) = fs::write(catalog_path, updated) {
            eprintln!("ERROR: Failed to update {}: {}", catalog_path.display(), e);
            std::process::exit(1);
        }
        println!("Updated all exercises to \"enabled\": true in assets/data/exercises.json");
    }

    // Re-read & validate all front & side files for both genders
    let verify_content = fs::read_to_string(catalog_path).unwrap_or(content);
    let verify_list = parse_catalog(&verify_content);

    let total = verify_list.len();
    let mut enabled_count = 0usize;
    let mut ready_quads = 0usize;
    let mut missing_enabled: Vec<String> = Vec::new();
    let mut invalid_files: Vec<String> = Vec::new();

    for ex in &verify_list {
        let paths = [
            format!("assets/trainer/male/front/{}.json", ex.id),
            format!("assets/trainer/male/side/{}.json", ex.id),
            format!("assets/trainer/female/front/{}.json", ex.id),
            format!("assets/trainer/female/side/{}.json", ex.id),
        ];
        let mut all_present = true;
        for p in &paths {
            let exists = Path::new(p).is_file();
            if !exists {
                all_present = false;
                if ex.enabled {
                    missing_enabled.push(p.clone());
                }
            } else if let Ok(bytes) = fs::read(p) {
                let is_gz = bytes.len() >= 2 && bytes[0] == 0x1f && bytes[1] == 0x8b;
                let valid = if is_gz {
                    bytes.len() >= 500
                } else if let Ok(raw) = String::from_utf8(bytes) {
                    raw.starts_with("{\"v\":\"5.7.4\"") && raw.contains("\"layers\":[") && raw.len() >= 1024
                } else {
                    false
                };
                if !valid {
                    invalid_files.push(p.clone());
                }
            }
        }
        if all_present {
            ready_quads += 1;
        }
        if ex.enabled {
            enabled_count += 1;
        }
    }

    println!("Bloomi Trainer Asset Check (Rust)");
    println!("  Total exercises      : {}", total);
    println!("  Enabled              : {}", enabled_count);
    println!("  Complete (M/F F/S)   : {}/{}", ready_quads, total);

    if !missing_enabled.is_empty() {
        eprintln!("ERROR: Missing Lottie files for enabled exercises:");
        for path in missing_enabled {
            eprintln!("  - {}", path);
        }
        std::process::exit(1);
    }
    if !invalid_files.is_empty() {
        eprintln!("ERROR: Invalid Lottie files detected:");
        for path in invalid_files {
            eprintln!("  - {}", path);
        }
        std::process::exit(1);
    }

    println!("STATUS: OK");
}
