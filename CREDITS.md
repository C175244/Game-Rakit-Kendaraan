# CREDITS.md

## Perangkat lunak

- **Godot Engine 4.8 stable** - MIT License - https://godotengine.org
- **Jolt Physics** (terpasang di dalam Godot 4.8) - MIT License -
  https://github.com/jrouwe/JoltPhysics
- **Android SDK command line tools, build-tools, platform** - Android SDK
  License - https://developer.android.com
- **OpenJDK 21** - GPLv2 dengan Classpath Exception - https://openjdk.org

## Data acuan mesin

Angka tenaga dan torsi puncak di `data/engines/*.json` (field `reference`)
diambil dari spesifikasi pabrikan yang umum dikutip untuk:

- Honda K20A 2.0 (147 kW @ 7800 rpm, 193 Nm @ 6100 rpm, bore 86 mm, stroke 86 mm)
- Toyota 1NZ-FE 1.5 (80 kW @ 6000 rpm, 141 Nm @ 4200 rpm)
- Volkswagen EA888 1.8 TSI (118 kW @ 5000 rpm, 250 Nm @ 1500-4500 rpm)
- Cummins 6BT 5.9 (119 kW @ 2500 rpm, 542 Nm @ 1600 rpm)
- Yamaha YZF-R6 (87 kW @ 14500 rpm, 65.7 Nm @ 10500 rpm)
- BMW S54B32 3.2 (252 kW @ 7900 rpm, 365 Nm @ 4900 rpm)
- Toyota 2JZ-GTE 3.0 (239 kW @ 5600 rpm, 435 Nm @ 3600 rpm)
- Subaru EJ257 2.5 (224 kW @ 6000 rpm, 392 Nm @ 4000 rpm)
- Toyota 2KD-FTV 2.5 (75 kW @ 3600 rpm, 260 Nm @ 1600 rpm)
- Ford Coyote 5.0 V8 (324 kW @ 6500 rpm, 542 Nm @ 4250 rpm)

Catatan penting: SPEC meminta pengecekan silang minimal dua sumber. Angka
mesin di atas masih berasal dari satu kelompok sumber (spesifikasi pabrikan
yang umum dikutip). Cek silang dua sumber sudah dilakukan untuk massa jenis
udara, rumus jarak rem, resistivitas tembaga, dan gravitasi; lihat
`RESEARCH.md`. Angka mesin masih dicatat sebagai pekerjaan yang belum selesai.

## Aset buatan sendiri

- `icon.svg` - gambar vektor sederhana, dibuat untuk proyek ini.
- `assets/horn.wav` - nada 440 Hz + 554 Hz yang dihasilkan dengan Python
  (`numpy`/`wave`), bukan aset pihak ketiga.
- Semua model 3D dibuat dari primitive Godot (BoxMesh, CylinderMesh) di kode.

## Font

Font UI memakai font bawaan Godot. Tidak ada font eksternal yang ditambahkan.

## Tidak ada aset dari game komersial

Tidak ada kode, model, tekstur, atau data dari Automation, BeamNG.drive, Car
Mechanic Simulator, My Summer Car, SimplePlanes, atau Trailmakers. Hanya ide
umum (editor mesin, dyno, kerusakan, sandbox) yang dipakai.
