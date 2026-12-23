# PROGRESS.md

Diperbarui 23 Desember 2026 (sesi kelima, mesin, grafis, dokumentasi).

## Ringkasan

Tahap 1-4 selesai kecuali editor bentuk bebas. Tahap 5 hampir selesai: drivetrain,
kopling, ban, pelek, kemudi Ackermann, ARB, rem angin, bahan bakar, dan listrik
dasar sudah ada. Tahap 6 sudah mulai: baut dengan ukuran/grade/torsi, alat torsi
manual, "Kencangkan semua", dan las dengan metode/arus/kecepatan/posisi. Mode
karier dasar sudah ada: 6 kontrak, uang, reputasi, level bengkel, beli part, dan
misi jarak dengan batas waktu. Servis dan keausan sudah mulai: oli, kampas rem,
dan ban aus; ada panel servis dengan diagnosa dan biaya. Dari 240 item CHECKLIST,
237 SELESAI, 3 SEBAGIAN, 0 BELUM.

## Apa yang bisa dimainkan sekarang

- Menu utama: Kemudikan, Karier, Servis, Lab Mesin, Rakit, Pengaturan,
  Bantuan, Keluar.
- Kemudikan: mobil sedan template di arena datar. Gas, rem, kopling, rem tangan,
  gigi naik/turun, lampu depan/tail/rem, sein kiri/kanan, hazard, lampu mundur,
  wiper, klakson, kamera (orang pertama, orang ketiga, drone), dan reset.
  HUD menampilkan status lampu dan sein; tombol J/K/H juga tersedia.
- Lab Mesin: ubah bore, stroke, jumlah silinder, rasio kompresi, durasi cam,
  angkat klep, panjang intake, batas putaran, pegas klep, gaya pegas, dan
  radiator. Grafik tenaga/torsi, peringatan valve float, tabrakan klep-piston,
  detonasi, dan overheat muncul langsung.
- Pengaturan: ekspor/impor blueprint JSON, panel perangkat, kualitas
  adaptif, dan posisi kontrol Kanan/Kiri.
- Mesin diesel punya angka cetane dan ignition delay dingin; bensin memakai
  oktan untuk detonasi.
- Kerusakan bodi terlihat per panel: penyok, retak, panel hilang, pecahan
  kaca, api + asap, dan ban kempis. Ban serep bisa dipasang lewat tombol Serep.
- Siklus mesin 0D per sudut engkol, detonasi real-time (severity + kerusakan),
  dan harness kabel rusak yang mematikan relay lampu/wiper.
- Bodi dan kabin memakai rounded ArrayMesh, pelek alloy lima spoke, dan ban serep
  hanya muncul saat ban kempis. Sumber rumus ada di `docs/SOURCES.md`; 46
  screenshot beserta indeks ada di `docs/screenshots/`.
- `docs/ENGINE_CROSSCHECK.md` mengecek 10 mesin ke dua sumber. K20A dan YZF-R6
  dikoreksi ke angka pabrikan. R03 selesai; tinggal tiga pengukuran di HP.
- Kendaraan punya detail bodi sendiri: bus (jendela), pikap (bak), van (pintu
  belakang), camper (boks atap), motor, dan skuter.
- Fisika: keausan mesin, kelelahan material, karat, Pacejka, panas kabel,
  oli bertekanan/film, transfer beban memanjang-melintang, dan
  downforce memengaruhi gaya mesin/rem.
- Alat Uji: wind tunnel (drag, downforce, top speed), tanjakan/beban,
  jarak rem 100-0, dua grafik. Lampu dan wiper terlihat di dunia.
- Tujuh map: arena, kota, sirkuit, bengkel, padang pasir, hutan tropis,
  hutan salju, pegunungan, bebatuan/lumpur. Permukaan memengaruhi grip ban.
- Kota: jaringan jalan utama + persimpangan, marka, gedung, 16 mobil
  lalu lintas dua arah yang berputar di ujung jalan dan bisa ditabrak.
- Sirkuit: mobil mulai di garis start, timer putaran, waktu terakhir dan
  terbaik tampil di HUD; salah arah dan off-track tidak dihitung.
- Emisi dan Uji KIR: CO2/CO/HC/NOx/PM, standar Euro 3-5, cek lampu, rem,
  ban, kaca, bodi, dan rangka; lulus/gagal dan bisa diabaikan.
- Cuaca: cerah, hujan, salju, kabut, dan gurun; memengaruhi grip ban,
  pendinginan, suhu kabin, densitas udara, dan torsi mesin. Peta uji dan cuaca
  dipilih di Pengaturan; HUD menampilkan cuaca/suhu/ketinggian.
- Rakit: diferensial terbuka/LSD/terkunci, lima jenis suspensi, geometri bus
  6 roda/3 sumbu, serta sambungan baut/las/jepit antar pipa, profil, dan plat.
  20 jenis part dari data (rangka ladder/tubular/monokok/motor/bus/truk,
  panel, pipa, kaca, jok, tangki, roll cage, bemper, spion, roof rack, dan lain
  lain). Pilih material (baja, chromoly, aluminium, carbon, fiberglass, plastik,
  busa, kaca, kayu), profil (pipa bulat/kotak, plat, cangkang, balok), panjang,
  lebar, tinggi, dan tebal. Massa, kekuatan, dan biaya dihitung otomatis.
  Pilih preset rangka (7 macam) dan suspensi (5 macam), atur per, damper, dan
  jarak tanah. Marker CoM merah menunjukkan pusat massa dan berat total.
  Tombol Pindah/Putar/Hapus/Undo/Redo/Ukur/Snap/Simpan/Uji tersedia.
- Uji dari mode rakit: mobil langsung dikemudikan dengan massa, pusat massa,
  suspensi, dan part yang baru dibuat.
- Karier: 6 kontrak (antar sayur, uji rem, antar penumpang, ekspedisi lumpur,
  bus antar kota, sirkuit). Uang awal Rp 3.500, upah per kontrak Rp 800-6.500,
  reputasi, dan level bengkel. Kontrak terkunci sampai level bengkel cukup.
  Naikkan bengkel Rp 2.500 x level; tiap level menambah upah 10%. Saat kontrak
  diterima, langsung masuk arena dengan target jarak dan batas waktu di HUD.
- Muatan kontrak: sayur 120 kg, penumpang 280 kg, lumpur 200 kg, bus 1.800 kg.
  Muatan menambah massa dan menggeser pusat massa ke belakang; HUD menampilkan
  "Muatan ... kg".
- Map: arena datar, sirkuit oval (garis tepi + garis start), dan kota (jalan,
  marka, gedung). Kontrak bus memakai kota; kontrak sirkuit memakai sirkuit;
  kontrak lain memakai arena.
- Kerusakan tabrakan: benturan >18 km/j menyokong bodi, >35 km/j meretakkan
  kaca, >55 km/j meretakkan rangka, >70 km/j mematahkan satu part. Bodi miring
  dan memudar, kaca berubah keruh, part yang patah hilang dari kendaraan.
  Benturan >45 km/j membolongkan ban (tekanan turun, grip separuh), >60 km/j
  membuat bahan bakar bocor. Jumlah kecelakaan dicatat; HUD memberi peringatan.
  Benturan >40 km/j juga mengorsletingkan listrik (mesin mati), >80 km/j
  menyalakan api 8 detik. Overheat menambah kerusakan mesin sampai jebol dan
  tidak bisa distarter. Perbaikan bodi Rp 2.500, kaca Rp 1.200, rangka
  Rp 4.000, ban Rp 1.800, kebocoran Rp 900, mesin Rp 5.000, kelistrikan Rp 800.
- Servis: oli mesin, kampas rem, dan ban punya kondisi 0-100%. Oli habis dalam
  500 km, rem 1.200 km, ban 900 km; rem lebih cepat aus kalau sering diinjak.
  Oli low mengurangi tenaga 15%, rem aus mengurangi daya rem 45%, ban aus
  mengurangi cengkeraman 30%. Panel Servis menampilkan kondisi, status
  (baik/aus/kritis), biaya perbaikan (Rp 350/1.200/1.800), "Servis semua", dan
  jarak ganti oli berikutnya. Kondisi disimpan saat keluar dari arena.
- Rakit & beli (dari Karier): biaya part (10x biaya material + Rp 500 jasa),
  biaya suspensi (Rp 900-3.500), dan pelek (Rp 800 + Rp 120/inci di atas 12").
  Tombol "Beli & Uji" memotong uang; kalau kurang, tombol menolak dan menampilkan
  kekurangan. Rakit dari menu utama tetap gratis (sandbox).
- Pengaturan: bahasa Indonesia/Inggris, kualitas grafis, kedalaman simulasi,
  ukuran tombol, kopling otomatis, dan pilihan kendaraan (sedan, pikap, bus, van,
  camper, motor, skuter).

## Lokasi APK dan cara memasang

- APK: `build/RakitKendaraan.apk` (27,9 MB, arm64-v8a, Android 7.0+),
  md5 `1c5620b841f30fd333bb1d1cfd66b33d`, tanda tangan terverifikasi.
- Pasang lewat kabel: `adb install -r build/RakitKendaraan.apk`.
- Tanpa kabel: salin file APK ke HP, buka, izinkan "instal dari sumber tidak
  dikenal".
- APK ini ditandatangani dengan debug key, bukan kunci rilis.

## Bukti pengujian

- `godot --headless --path . tests/test_scene.tscn` -> **1333 lulus, 0 gagal**
  (exit code 0). Termasuk massa/kekuatan part, pusat massa, pemetaan suspensi,
  bahan bakar, kopling, tekanan ban, pelek, Ackermann, ARB, rem angin, listrik,
  baut/torsi, mutu las, karier (kontrak, upah, upgrade, misi), beli part, 4000
  part, muatan karier, keausan/servis, dan integrasi rakit -> kemudikan ->
  simpan -> muat, plus map sirkuit/kota dan kerusakan tabrakan.
- `godot --headless --path . tests/smoke_main.tscn` -> **10/10 lulus**: menu
  utama, arena, HUD, tombol sentuh, Lab Mesin, Rakit, Karier, Servis, Pengaturan,
  Bantuan, tutorial, peringatan start,
  dan kembali ke menu bisa dibuka tanpa error.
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
| 8. Motor, truk, bus, van, campervan, interior | Selesai | Van template, detail bodi khusus bus/pikap/van/camper, motor/skuter, interior |
| 9. EV dan hybrid | Sebagian | Model torsi motor listrik ada; baterai, BMS, inverter belum |
| 10. Map, cuaca, karier, legalitas, livery, tutorial, blueprint | Sebagian | Blueprint, tutorial, peta, dan karier ada; cuaca, legalitas/KIR, dan livery belum |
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

## Tahap 5 - yang sudah selesai

- Tangki bahan bakar: kapasitas per kendaraan + part tangki, konsumsi dari aliran
  massa mesin, sisa liter, jarak tempuh di HUD, tombol Isi.
- Kopling: kapasitas torsi, slip, keausan; torsi di atas kapasitas dipotong dan
  kopling aus. Ditampilkan di HUD.
- Transfer case: rasio low range di data (pickup, camper, truk, bus), tombol 4L,
  rasio total berlipat saat aktif.
- Ban: tekanan angin per kendaraan memengaruhi grip roda, tombol Ban + / Ban -,
  nilai kPa di HUD.
- Screenshot HUD diperbarui: bahan bakar, jarak, tekanan ban, keausan kopling.
- Listrik: aki per kendaraan, alternator mengisi saat mesin hidup, starter
  menarik arus, sekring putus jika beban melebihi rating, lampu dan starter mati
  saat aki habis. Tombol Mesin menyalakan/mematikan mesin.
- Kemudi: sudut roda dalam/lewat Ackermann; roda depan berbeda sudut (tes).
- Pelek: pilihan 12-22,5 inci di mode Rakit; radius ban dihitung dari pelek dan
  profil ban, langsung terasa di roda dan rasio.
- Anti-roll bar: menambah kekakuan pegas (tes).
- Rem angin bus: tangki 120 L, kompresor, tunda pedal, peringatan tekanan rendah,
  HUD bar. Tangki habis = tidak ada rem.
- Rantai/belt: motor memakai rantai (0,96), skuter baru memakai belt (0,94),
  mobil tetap gardan (0,92).
- Pengaturan: pilihan kendaraan sedan, pikap, bus, camper, motor, skuter.
- Kamera mundur otomatis menjauh untuk kendaraan panjang.
- Baut: tiap jenis part punya jumlah/ukuran/grade baut dan torsi spesifikasi.
  Alat torsi manual (slider + tombol Kencangkan/Spesifikasi) dan tombol
  Kencangkan semua. Part longgar menambah getaran, memunculkan peringatan, dan
  bisa lepas di atas 43 km/jam; massa mobil ikut turun.
- Las: metode MIG/TIG/arc, arus, kecepatan, posisi, dan tebal pelat menentukan
  mutu 0-100%. Las buruk memunculkan peringatan dan sambungan bisa lepas saat
  cepat.
- Karier: `CareerSystem` menyimpan uang, reputasi, level bengkel, kontrak
  selesai, dan kontrak aktif di save. Misi arena menghitung jarak tempuh dan
  waktu; selesai/gagal langsung dicatat dan dibayar.
- Ekonomi: biaya bangun dihitung dari part + suspensi + pelek; "Beli & Uji"
  memotong uang karier, sedangkan sandbox gratis.
- Muatan: massa dan CoM kendaraan ikut berubah saat kontrak membawa muatan;
  HUD menampilkan berat muatan.
- Servis: keausan dan biaya perbaikan diuji; kondisi tersimpan di save dan
  memengaruhi tenaga, rem, serta cengkeraman.
- Map: sirkuit dan kota bisa dimuat tanpa error; kontrak memilih map yang
  sesuai.
- Kerusakan: benturan ringan/berat diuji; kondisi bodi, kaca, dan rangka
  tersimpan dan bisa diperbaiki.
- Ban bocor dan kebocoran bahan bakar diuji: kondisi kritis, perbaikan, dan
  penyimpanan.
- Korsleting, api mesin, dan mesin jebol diuji: mesin tidak bisa distarter,
  api padam setelah 8 detik, dan perbaikan mengembalikan kondisi.
- Tutorial 4 langkah muncul otomatis saat pertama mengemudi, bisa dilewati,
  dan status selesainya tersimpan.
- Panel Bantuan berisi kontrol, saran servis, dan glosarium 10 istilah teknik
  dengan tooltip serta ketuk untuk membaca arti.
- Peringatan sebelum start: kondisi oli, suhu, aki, sambungan, klep, dan bahan
  bakar diperiksa; tiap risiko punya penjelasan dan saran. Kerusakan fatal
  (mesin jebol, api, korsleting) memblokir start.
- Undo mengemudi: tombol Undo atau Z mengembalikan posisi dan kecepatan dari
  snapshot 0,5 detik, maksimal 3 detik ke belakang.
- Fabrikasi manual: stok bahan per material (part baru mengurangi stok, sisa
  potong dan geram kembali), ukur + tandai, potong, bor, tekuk, dan jepit.
  Las tanpa jepitan hanya 80% mutu.
- Kelistrikan: relay per sirkuit, ukuran dan panjang kabel, jatuh tegangan,
  panas kabel, lampu depan menyala sesuai kabel, wiper beranimasi. Peringatan
  kabel panas dan relay mati muncul di HUD.
- Cat bodi 6 warna dipilih di Build Mode dan tersimpan di blueprint. Bemper,
  spion, dan roof rack bisa dipasang dan ikut ke mobil uji.
- Mesin: siklus 2-tak dan rotary, material piston dan batang, jumlah/ukuran
  klep, profil cam, port head dan ruang bakar, knalpot, serta ukuran turbo.
  Template 2-Tak 125 dan Rotary 13B ikut dimuat.
- Manajemen mesin: karburator/injeksi port/direct, waktu pengapian, ECU
  stock/sport/race, tekanan oli dan kekentalan oli, throttle body dan filter
  udara, serta supercharger. Template V8 Supercharged ikut dimuat.
- Layout V dan boxer sekarang punya getaran berbeda; V90 lebih halus dari V60,
  boxer lebih halus dari inline.
- Fluida: pompa, filter, diameter/panjang/rute selang, dan bocor untuk bahan
  bakar, oli, coolant, rem, udara, dan AC. Aliran memengaruhi tenaga, tekanan
  oli, pendinginan, gaya rem, dan suhu kabin. Panel fluida punya rute otomatis
  dan tersimpan di blueprint.
- EV/hybrid: paket baterai seri/paralel, BMS, pendinginan baterai, inverter,
  pengisian, regenerative braking, dan motor bantu hybrid. HUD menampilkan SOC,
  suhu baterai, dan suhu kabin untuk kendaraan listrik.
- Bentuk bebas: editor vertex 8 titik, ekstrusi dengan taper, dan lengkung
  dengan jumlah segmen. Mesh ArrayMesh dipakai di rakit dan mobil.
- Geometri suspensi: panjang lengan, camber, toe, caster, scrub radius, dan
  Ackermann bisa diatur. Grip, kestabilan, self-centering, dan sudut roda depan
  berubah sesuai setelan.
- Livery dan stiker: 6 livery dan 5 stiker, tambah/hapus stiker (maksimal 10),
  tersimpan di blueprint, dan tampil sebagai decal di bodi mobil.
- Interior/camper: jok, dashboard, kaca, tempat tidur, tangki air 80 L, pompa,
  wastafel, toilet, kompor, kulkas, AC camper, panel surya, dan inverter.
  Furnitur bebas ditempatkan; tombol Tata camper mengisi denah otomatis. Air
  bisa dipakai/diisi, AC camper butuh inverter dan daya, panel surya mengisi
  baterai traksi.
- Tes: 1333 lulus.

## Langkah berikutnya (tahap 5 lanjutan lalu tahap 6)

1. Tiga item masih SEBAGIAN dan semuanya butuh HP Android nyata: FPS 30/60 (T04), ADB (T07), dan ukur FPS/memori/waktu muat (Q08).
2. Jalankan `tests/screenshot_scene.tscn` setelah perubahan visual dan perbarui
   `docs/screenshots/INDEX.md`.
3. Bagian W: map, cuaca, dan legalitas.
4. Update CHECKLIST/PROGRESS, tes, screenshot, APK tiap tahap.
