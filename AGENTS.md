# AGENTS.md

Panduan kerja untuk agen berikutnya di repo ini.

## Proyek

Game Android "Rakit Kendaraan" (Godot 4.8, GDScript). Spesifikasi lengkap ada di
`SPEC.md`. Dokumen teknis: `PHYSICS.md`, `ARCHITECTURE.md`, `DECISIONS.md`,
`PROGRESS.md`, `KNOWN_ISSUES.md`.

## Perintah penting

```bash
# Godot ada di /workspace/tools (bukan di PATH)
GODOT=/workspace/tools/Godot_v4.8-stable_linux.x86_64

# Cek parse seluruh proyek
$GODOT --headless --path . --editor --quit

# Tes otomatis (294 tes, exit 0 = lulus)
$GODOT --headless --path . tests/test_scene.tscn

# Smoke test layar utama (8 pemeriksaan)
$GODOT --headless --path . tests/smoke_main.tscn

# Benchmark simulasi
$GODOT --headless --path . tests/benchmark.tscn

# Screenshot QA (tanpa layar)
xvfb-run -a -s "-screen 0 1280x720x24" $GODOT --path . --resolution 1280x720 \
  --rendering-driver opengl3 tests/screenshot_scene.tscn
# Hasil: build/shot_*.png, pindahkan ke docs/screenshots/

# Build APK
$GODOT --headless --path . --export-debug "Android" build/RakitKendaraan.apk
/workspace/android-sdk/build-tools/36.1.0/apksigner verify build/RakitKendaraan.apk
```

Android: SDK di `/workspace/android-sdk` (build-tools 36.1.0, platform 36),
JDK 21 di `/usr/lib/jvm/java-21-openjdk-amd64`. Keystore debug ada di
`~/.local/share/godot/keystores/debug.keystore` dan **tidak** masuk repo.

## Konvensi kode

- Indentasi 4 spasi. Jangan pakai tab (heredoc terminal bisa menghapus tab).
- Tipe eksplisit untuk variabel yang mengambil nilai dari `Dictionary`:
  `var x: float = data["key"]`. Proyek memperlakukan "inference on Variant"
  sebagai error, jadi `:=` dengan akses dictionary akan gagal parse.
- Simulasi di `scripts/sim/` harus tetap `RefCounted` dan tidak memakai node.
- Semua aksi pemain lewat `Car.apply_command()`.
- Semua teks UI lewat `GameState.t()` dengan kunci di `game_state.gd`.
- Part baru = file JSON baru di `data/`, tanpa mengubah kode.

## Jebakan yang sudah ditemukan

- `VehicleWheel3D` tidak punya `wheel_width`, `suspension_damping`, atau
  `max_suspension_force`. Properti yang benar: `suspension_travel`,
  `suspension_stiffness`, `suspension_max_force`, `damping_compression`,
  `damping_relaxation`, `wheel_rest_length`.
- `VehicleBody3D` mendorong ke +Z dengan `engine_force` positif. Mobil proyek
  ini menghadap -Z, jadi gaya dibalik (`wheel.engine_force = -per_wheel`).
- Bodi mobil harus lebih sempit dari track agar roda terlihat.
- Jangan menambah child ke `get_tree().root` di dalam `_ready()` node yang baru
  ditambahkan; pakai `add_child.call_deferred()` lalu await dua frame.
- Rebuild APK setelah mengubah skrip; APK lama ada di `build/` dan ikut commit.

## Status

Lihat `PROGRESS.md`. Tahap 4-11 SPEC baru sebagian; `KNOWN_ISSUES.md` memuat
daftar kerja berikutnya.
