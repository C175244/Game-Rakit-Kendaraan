# PROGRESS.md

Diperbarui 23 Desember 2026 (sesi pertama).

## Ringkasan

Tahap 1, 2, dan 3 selesai dan sudah diuji otomatis. Game sudah bisa dimainkan
sebagai sandbox sederhana: satu mobil template bisa dikemudikan di arena datar,
mesin bisa diubah di Lab Mesin, dan hasilnya langsung terlihat di dyno serta di
jalan.

## Apa yang bisa dimainkan sekarang

- Menu utama: Kemudikan, Lab Mesin, Rakit, Pengaturan.
- Kemudikan: mobil sedan template di arena datar. Gas, rem, kopling, rem tangan,
  gigi naik/turun, lampu, wiper, klakson, kamera (orang pertama, orang ketiga,
  drone), dan reset.
- Lab Mesin: ubah bore, stroke, jumlah silinder, rasio kompresi, durasi cam,
  angkat klep, panjang intake, batas putaran, pegas klep, gaya pegas, dan
  radiator. Grafik tenaga/torsi, peringatan valve float, tabrakan klep-piston,
  detonasi, dan overheat muncul langsung.
- Rakit: taruh part di grid, putar, hapus, undo/redo, ukur jarak, simpan.
  Part menambah massa nyata ke mobil yang dikemudikan.
- Pengaturan: bahasa Indonesia/Inggris, kualitas grafis, kedalaman simulasi,
  ukuran tombol, kopling otomatis.

## Lokasi APK dan cara memasang

- APK: `build/RakitKendaraan.apk` (27,6 MB, arm64-v8a, Android 7.0+).
- Pasang lewat kabel: `adb install -r build/RakitKendaraan.apk`.
- Tanpa kabel: salin file APK ke HP, buka, izinkan "instal dari sumber tidak
  dikenal".
- APK ini ditandatangani dengan debug key, bukan kunci rilis.

## Bukti pengujian

- `godot --headless --path . tests/test_scene.tscn` -> **294 lulus, 0 gagal**
  (exit code 0).
- `godot --headless --path . tests/smoke_main.tscn` -> **8/8 lulus**: menu utama,
  arena, HUD, tombol sentuh, Lab Mesin, Rakit, Pengaturan, dan kembali ke menu
  bisa dibuka tanpa error.
- Sepuluh mesin acuan: galat tenaga/torsi puncak maksimum 8.7 % (latih) dan
  11.3 % (uji), di bawah target 15 %.
- Tiga contoh wajib SPEC bagian 8 lulus:
  1. Bore diperbesar 86 -> 96 mm menaikkan gaya piston, gaya batang torak, dan
     beban baut, serta menurunkan faktor keamanan.
  2. Pegas klep lemah (8 N/mm, 120 N) membuat klep mengambang di bawah redline
     dan memicu risiko tabrakan piston.
  3. Mesin 5.9 L dengan radiator kecil (UA 320) overheat; radiator besar
     (UA 2600) tetap dingin.
- Uji ekstrem: bore nol, negatif, 1 juta mm, silinder 0 dan 1000, redline 0 dan
  10 juta, spesifikasi kosong -> tidak crash dan tidak NaN.
- Uji integrasi: mobil muncul, gas ditekan 4 detik, mobil bergerak > 5 km/j,
  gigi masuk, keadaan mesin terbatas dan wajar.
- Simpan/muat blueprint dan savegame berhasil (versi 1).

## Ukuran performa (headless, bukan HP)

- Waktu membangun arena di headless: 4.4 ms.
- Satu evaluasi torsi mesin: 12.8 mikrosekund.
- Satu kurva dyno (800-8400 rpm): 3.6 ms.
- Ringkasan performa kendaraan (top speed, 0-100, rem): 61.5 ms (hanya dipakai
  di editor, bukan tiap frame).
- Memori statis saat tes: 91 MB, 77 node.
- Screenshot dirender lewat Xvfb + llvmpipe dan tertulis FPS 9; angka ini
  **bukan** performa HP dan belum bisa dipakai sebagai bukti 30/60 FPS.

## Status tiap tahap SPEC bagian 11

| Tahap | Status | Catatan |
| --- | --- | --- |
| 1. Proyek, APK, tes, kontrol sentuh, kamera | Selesai | APK debug terbangun dan terverifikasi |
| 2. Mobil template di arena datar | Selesai | Sedan template bisa dikemudikan |
| 3. Editor mesin, simulasi, dyno, 3 tes wajib | Selesai | 294 tes lulus |
| 4. Editor rangka/bodi, pusat massa, suspensi, test drive | Sebagian | Part bisa ditempel dan menambah massa; pusat massa, sambungan, dan geometri suspensi belum bisa diubah |
| 5. Drivetrain, rem, ban, listrik, fluida, pendinginan | Sebagian | Drivetrain, rem, ban dasar, dan pendinginan ada; listrik, fluida, AC belum |
| 6. Merakit manual, baut, las | Belum | Ditunda, dicatat di KNOWN_ISSUES |
| 7. Kerusakan dan servis | Sebagian | Hanya overheat yang menandai kerusakan; penyok, bocor, karat belum |
| 8. Motor, truk, bus, van, campervan, interior | Sebagian | Data kendaraan ada, tampilan masih kotak generik; interior belum |
| 9. EV dan hybrid | Sebagian | Model torsi motor listrik ada; baterai, BMS, inverter belum |
| 10. Map, cuaca, karier, legalitas, livery, tutorial, blueprint | Sebagian | Blueprint simpan/muat ada; sisanya belum |
| 11. Optimasi dan pemolesan | Sebagian | Sudah ada setelan kualitas; profiling HP belum |

## Yang belum teruji

- Performa di HP asli (tidak ada perangkat ADB saat sesi ini).
- Layar sentuh asli (input baru diuji lewat emulasi mouse dan headless).
- Instalasi APK di HP (APK sudah diverifikasi tanda tangannya, belum dipasang).
- Suara mesin (belum ada; baru klakson).
- Multiplayer (struktur siap, jaringan belum).

## Masalah yang masih ada

Lihat `KNOWN_ISSUES.md`. Yang paling terasa: tampilan kendaraan masih balok,
mode rakit belum mengubah pusat massa, dan belum ada sistem listrik/fluida.

## Langkah berikutnya

1. Rapikan mode rakit: hitung pusat massa, sambungan part, dan pengaruhnya ke
   suspensi.
2. Tambah sistem listrik dan fluida minimal (aki, lampu, kabel, bahan bakar).
3. Model kerusakan: penyok, kebocoran, ban bocor.
4. Interior campervan dan bus.
5. Optimasi dan uji di HP asli lewat ADB.
