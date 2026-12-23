# ARCHITECTURE.md

## Gambaran

```
Main (scripts/game/main.gd)
 |-- MainMenu / SettingsPanel (UI, CanvasLayer/Control)
 |-- Arena (Node3D, dunia + mobil)
 |    |-- Car (VehicleBody3D)
 |    |    |-- EngineModel (RefCounted, fisika mesin)
 |    |    |-- Drivetrain (RefCounted, gigi & rasio)
 |    |    |-- ThermalModel (RefCounted, suhu & radiator)
 |    |    |-- VehicleWheel3D x4/6
 |    |-- CameraRig (Camera3D)
 |-- Hud (CanvasLayer)
 |-- TouchControls (CanvasLayer)
 |-- EngineEditor (Control + DynoGraph)
 |-- BuildMode (Node3D + UI)
```

Tidak ada scene 3D yang disimpan sebagai `.tscn` besar. Semua dibangun dari kode
agar mudah diuji headless dan mudah diubah lewat data.

## Lapisan simulasi

`scripts/sim/` tidak bergantung pada node, render, atau input:

| Berkas | Isi |
| --- | --- |
| `engine_model.gd` | Termodinamika 0D, VE, turbo, rugi gesek, tekanan silinder, konsumsi bahan bakar, panas |
| `valve_train.gd` | Perhitungan valve float dan risiko tabrakan klep-piston |
| `stress.gd` | Gaya gas, inersia, batang torak, baut kepala silinder, faktor keamanan |
| `thermal.gd` | Integrasi suhu cairan pendingin dan status overheat |
| `drivetrain.gd` | Rasio gigi, kopel roda, perpindahan gigi otomatis |
| `vehicle_perf.gd` | Kecepatan maksimum, 0-100 km/j, jarak pengereman |

Karena semuanya `RefCounted`, tes bisa memanggilnya tanpa membuka jendela.

## Data rakitan (tahap 4)

- `data/parts/materials.json` - densitas, yield strength, harga per kg.
- `data/parts/catalog.json` - 20 jenis part (rangka, bodi, interior, aksesori)
  dengan profil, material, dimensi, dan tebal bawaan.
- `data/parts/suspension.json` - 5 preset (MacPherson, double wishbone,
  offroad, daun rigid axle, air suspension).
- `data/parts/chassis.json` - 7 preset rangka (ladder jalan raya, tubular
  sirkuit, monokok, motor, bus, truk, offroad).
- `scripts/sim/part_physics.gd` - volume, massa, kekuatan, pusat massa, dan
  pemetaan suspensi. Fungsi murni, dipakai BuildMode dan Car.
- `scripts/sim/fuel_system.gd` - kapasitas tangki, konsumsi liter, jarak tempuh.
- `scripts/sim/electrical.gd` - aki, alternator, starter, sekring, tegangan.
- `scripts/sim/air_brake.gd` - tangki angin, kompresor, tunda rem, peringatan.
- `VehiclePerf.ackermann_angles` dan `VehiclePerf.wheel_radius` - geometri kemudi
  dan ukuran roda dari pelek/ban.
- `scripts/sim/career.gd` - kontrak, upah, reputasi, level bengkel, misi aktif.
- `scripts/ui/career_panel.gd` - daftar kontrak, dompet, dan upgrade bengkel.
- `data/career/jobs.json` - data 6 kontrak.
- Arena punya map `arena`, `sirkuit`, `kota`; kontrak memilih map lewat data.
- `scripts/sim/maintenance.gd` - keausan, kerusakan, ban bocor, kebocoran,
  kerusakan mesin, korsleting, api, biaya servis.
- `scripts/ui/tutorial_overlay.gd` - tutorial 4 langkah saat pertama mengemudi.
- `scripts/ui/fabrication_panel.gd` - meja fabrikasi: stok bahan, ukur/tandai,
  potong, bor, tekuk, jepit.
- `scripts/ui/start_warning_panel.gd` - peringatan risiko sebelum starter.
- `scripts/ui/help_panel.gd` - kontrol, saran, dan glosarium dengan tooltip.
- `scripts/ui/service_panel.gd` - panel servis dan perbaikan.
- Car memuat/menyimpan kondisi ke `GameState.progress.maintenance`; HUD
  menampilkan peringatan oli/rem/ban dan kerusakan tabrakan. Kerusakan juga
  mengubah visual bodi/kaca, menampilkan api, dan bisa melepas part.
- BuildMode punya `economy_mode`; `purchase()` memotong uang karier sebelum uji.
- Arena menghitung jarak dan waktu misi; HUD menampilkan progres kontrak.
- Pengaturan punya pilihan kendaraan (sedan, pikap, bus, camper, motor, skuter).
- `Drivetrain` - rasio, kopling (kapasitas/slip/keausan), transfer case low range.
- `VehiclePerf.tire_grip_factor` - faktor grip dari tekanan angin.

BuildMode membaca katalog, menampilkan massa setiap part, dan menyimpan
blueprint versi 2:

```json
{"version": 2, "vehicle_id": "sedan_template",
 "chassis": {"preset": "ladder_road"},
 "suspension": {"preset": "macpherson", "spring_rate_n_mm": 35,
                "damper_ns_mm": 100, "travel_m": 0.22,
                "ride_height_m": 0.22, "arb_n_m_deg": 0},
 "parts": [{"type": "seat", "material": "foam", "profile": "box",
            "dims": [0.55, 0.5, 0.55], "thickness_m": 0.0,
            "pos": [0.35, 0.0, 0.2], "rot_y": 0.0}]}
```

Blueprint versi 1 (hanya `parts` dengan `mass_kg`) dimigrasi otomatis saat
dimuat. Tombol Uji mengirim blueprint ke `Main.show_drive()`, lalu `Arena`
meneruskannya ke `Car.setup()`, sehingga massa, pusat massa, suspensi, dan
tampilan part ikut berubah.

## Data part

Semua part adalah JSON di `data/`:

- `data/engines/*.json` - mesin (bore, stroke, silinder, CR, cam, lift, intake,
  redline, kurva boost, pegas klep, radiator, massa, data acuan)
- `data/vehicles/*.json` - kendaraan (massa, mesin, gearbox, roda, aero, rem,
  dimensi)

`PartDB` (autoload) memuat semuanya saat mulai. Menambah part = menambah file
JSON, tanpa mengubah kode.

## Aliran perintah (siap multiplayer)

1. `TouchControls` mengumpulkan input menjadi `Dictionary` perintah.
2. `Car.apply_command()` adalah satu-satunya pintu masuk aksi pemain.
3. `Car` punya `object_id` unik; setiap part di mode rakit punya `id` unik.
4. Simulasi berjalan pada langkah waktu tetap 60 Hz (`physics_ticks_per_second=60`).
5. `Car.state()` menghasilkan kamus yang bisa diserialisasi (dipakai HUD dan bisa
   dikirim lewat jaringan).

Yang belum ada untuk multiplayer: transport jaringan, otoritas server, dan
prediksi klien. Strukturnya sudah memisahkan input, simulasi, dan tampilan.

## Simpanan dan blueprint

- `user://savegame.json`: versi, setelan, progres, kendaraan terpilih, blueprint.
- `user://blueprint.json`: hasil mode rakit (daftar part).
- `user://engine_blueprint.json`: hasil Lab Mesin (spesifikasi mesin).
- `GameState.SAVE_VERSION = 1`; pembacaan versi lebih baru memberi peringatan.

## Alur tes

```
godot --headless --path . tests/test_scene.tscn   # 294 tes, exit code 0/1
godot --headless --path . tests/benchmark.tscn    # biaya simulasi
xvfb-run -a godot --path . --rendering-driver opengl3 tests/screenshot_scene.tscn
```

Tes mencakup: integritas data, geometri, 10 mesin acuan, kurva torsi, bahan
bakar/panas, drivetrain, performa kendaraan, tiga contoh wajib bagian 8,
detonasi, nilai ekstrem, simpan/muat, dan integrasi (muncul, gas, bergerak).

## Build Android

```
godot --headless --path . --export-debug "Android" build/RakitKendaraan.apk
```

Preset ada di `export_presets.cfg` (arm64-v8a, landscape, minSdk 24, target 36).
Butuh Godot 4.8, export template 4.8, Android SDK build-tools 36.1.0, dan JDK 17+.
Debug keystore tidak disimpan di repo; buat dengan `keytool` (lihat README).
