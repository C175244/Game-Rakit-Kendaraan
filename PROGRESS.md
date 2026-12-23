# PROGRESS.md

Diperbarui 23 Desember 2026 (sesi kedua, tahap 4).

## Ringkasan

Tahap 1, 2, dan 3 selesai. Tahap 4 sudah sebagian besar: editor rangka dan bodi
berbasis data, pusat massa, suspensi, dan test drive sudah jalan. Yang belum dari
tahap 4 hanya editor bentuk bebas (vertex, ekstrusi, lengkung). Dari 240 item
CHECKLIST, 84 SELESAI, 51 SEBAGIAN, 105 BELUM.

## Apa yang bisa dimainkan sekarang

- Menu utama: Kemudikan, Lab Mesin, Rakit, Pengaturan.
- Kemudikan: mobil sedan template di arena datar. Gas, rem, kopling, rem tangan,
  gigi naik/turun, lampu, wiper, klakson, kamera (orang pertama, orang ketiga,
  drone), dan reset.
- Lab Mesin: ubah bore, stroke, jumlah silinder, rasio kompresi, durasi cam,
  angkat klep, panjang intake, batas putaran, pegas klep, gaya pegas, dan
  radiator. Grafik tenaga/torsi, peringatan valve float, tabrakan klep-piston,
  detonasi, dan overheat muncul langsung.
- Rakit: 20 jenis part dari data (rangka ladder/tubular/monokok/motor/bus/truk,
  panel, pipa, kaca, jok, tangki, roll cage, bemper, spion, roof rack, dan lain
  lain). Pilih material (baja, chromoly, aluminium, carbon, fiberglass, plastik,
  busa, kaca, kayu), profil (pipa bulat/kotak, plat, cangkang, balok), panjang,
  lebar, tinggi, dan tebal. Massa, kekuatan, dan biaya dihitung otomatis.
  Pilih preset rangka (7 macam) dan suspensi (5 macam), atur per, damper, dan
  jarak tanah. Marker CoM merah menunjukkan pusat massa dan berat total.
  Tombol Pindah/Putar/Hapus/Undo/Redo/Ukur/Snap/Simpan/Uji tersedia.
- Uji dari mode rakit: mobil langsung dikemudikan dengan massa, pusat massa,
  suspensi, dan part yang baru dibuat.
- Pengaturan: bahasa Indonesia/Inggris, kualitas grafis, kedalaman simulasi,
  ukuran tombol, kopling otomatis.

## Lokasi APK dan cara memasang

- APK: `build/RakitKendaraan.apk` (27,7 MB, arm64-v8a, Android 7.0+).
- Pasang lewat kabel: `adb install -r build/RakitKendaraan.apk`.
- Tanpa kabel: salin file APK ke HP, buka, izinkan "instal dari sumber tidak
  dikenal".
- APK ini ditandatangani dengan debug key, bukan kunci rilis.

## Bukti pengujian

- `godot --headless --path . tests/test_scene.tscn` -> **403 lulus, 0 gagal**
  (exit code 0). Termasuk massa/kekuatan part, pusat massa, pemetaan suspensi,
  4000 part, dan integrasi rakit -> kemudikan -> simpan -> muat.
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


## Tahap 4 - rincian

Selesai:

- Data part di `data/parts/` (material, katalog 20 part, 5 suspensi, 7 rangka).
- `PartPhysics`: volume, massa, kekuatan lentur, pusat massa, pemetaan suspensi.
- Blueprint versi 2 (rangka, suspensi, part dengan material/profil/dimensi),
  migrasi otomatis dari versi 1.
- Pusat massa dipakai `Car.center_of_mass` dan dilaporkan di state.
- Massa mobil = curb - rangka stok + rangka preset + semua part.
- Massa, kekuatan, dan biaya tampil saat part dipilih.
- Slider per, damper, jarak tanah langsung mengubah roda mobil.
- Tombol Uji membawa blueprint ke arena.
- Tes: 403 lulus. Screenshot: `shot_build.png`, `shot_build_drive.png`.

Belum (tercatat di KNOWN_ISSUES):

- Editor bentuk bebas: vertex, ekstrusi, lengkung.
- Sambungan fisik antar part (baut/las).
- Anti-roll bar belum memengaruhi redaman roll.
- Collider mobil belum mengikuti bentuk rakitan.

## Langkah berikutnya (tahap 5)

1. Kapasitas tangki dan jarak tempuh: `fuel_capacity_l`, konsumsi L/100 km di HUD,
   isi ulang di arena.
2. Listrik dasar: aki 12 V, alternator, starter, sekring, relay, kabel, jatuh
   tegangan, panas kabel; lampu mati jika aki habis.
3. Rem angin untuk bus/truk, tekanan ban, dan pelek.
4. Fluida: jalur bahan bakar/oli/coolant dengan pompa dan filter, bocor jika
   jalur salah.
5. Update CHECKLIST/PROGRESS, tes, screenshot, APK tahap 5.
