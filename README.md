# Rakit Kendaraan

Sandbox dan karier merakit kendaraan untuk Android. Semua part adalah data,
simulasi mesin memakai fisika 0D, dan hasil rakitan bisa langsung dikemudikan.

Proyek pribadi, tidak dirilis ke publik. Merek asli boleh dipakai.

## Status

Tahap 1-3 SPEC selesai: proyek, APK, tes otomatis, kontrol sentuh, kamera,
mobil template yang bisa dikemudikan, Lab Mesin dengan dyno, dan tiga contoh
fisika wajib. Lihat `PROGRESS.md` untuk status tiap tahap dan
`KNOWN_ISSUES.md` untuk yang belum selesai.

## Cepat mulai (pemilik proyek)

1. Pasang `build/RakitKendaraan.apk` di HP Android 7.0+ (arm64).
   - Lewat kabel: `adb install -r build/RakitKendaraan.apk`
   - Tanpa kabel: salin APK ke HP lalu buka dan izinkan instalasi.
2. Buka aplikasi "Rakit Kendaraan".
3. Pilih **Kemudikan** untuk langsung menyetir.
4. Pilih **Lab Mesin** untuk mengubah mesin dan melihat dyno.
5. Pilih **Rakit** untuk menaruh part di grid.

## Fabrikasi

Tombol Fabrikasi di Build Mode membuka meja kerja: stok bahan, ukur dan tandai,
potong, bor, tekuk pipa, dan jepit. Part baru memakai stok material; sisa
potongan dan geram kembali ke stok. Jepit part sebelum mengelas agar mutu las
maksimal.

## Lab mesin

Lab mesin sekarang bisa memilih siklus 4-tak, 2-tak, dan rotary; material
piston dan batang piston; jumlah serta diameter klep; profil cam; aliran port
head dan volume ruang bakar; diameter serta panjang knalpot; dan ukuran turbo.
Setiap pilihan langsung mengubah kurva dyno, tenaga puncak, dan peringatan.
Manajemen mesin juga bisa diatur: karburator atau injeksi port/direct, waktu
pengapian, ECU stock/sport/race, throttle body dan filter udara, kekentalan
dan tekanan oli, serta supercharger. Layout V dan boxer memberi getaran
berbeda.

## Bentuk bebas
Di Mode Rakit, tombol "Tambah bentuk bebas" membuat part mesh khusus. Pilih mode
vertex (8 titik), ekstrusi (profil dengan taper), atau lengkung (elips dengan
segmen). Ukuran, massa, dan bentuk tersimpan di blueprint dan tampil saat uji.

## Geometri suspensi
Atur panjang lengan, camber, toe, caster, scrub radius, dan Ackermann. Setelan
yang buruk mengurangi grip atau kestabilan; setelan baik membuat mobil lebih
lengket dan setir lebih stabil.

## Livery dan stiker
Pilih 6 livery (polos, garis, rally, api, camper, dua warna) dan tambahkan sampai
10 stiker (nomor, pita, api, bintang, logo). Livery dan stiker tersimpan di
blueprint dan tampil di bodi mobil.

## Interior dan camper
Part interior dan camper bisa ditempatkan bebas: jok, dashboard, kaca, tempat
tidur, tangki air 80 L, pompa, wastafel, toilet, kompor, kulkas, AC camper,
panel surya, dan inverter. Tombol Tata camper mengisi denah otomatis. Air bisa
dipakai dan diisi ulang; AC camper butuh inverter dan sumber daya; panel surya
mengisi baterai.

## Kerusakan dan ban serep
Tabrakan menyokong panel bodi, memunculkan retak, dan bisa menghilangkan panel
pada kerusakan berat. Kaca retak menampilkan pecahan. Kebakaran menampilkan api
dan asap. Ban kempis terlihat kempis; tombol Serep memasang ban serep sekali
pakai dan mengembalikan tekanan.

## EV dan hybrid
Panel EV mengatur jumlah sel seri/paralel, kapasitas sel, inverter, pengisi
daya, BMS, pendingin baterai, regen, dan motor bantu hybrid. HUD kendaraan
listrik menampilkan SOC baterai traksi, suhu baterai, dan suhu kabin. Tombol
isi ulang mengisi baterai sampai penuh.

## Fluida dan jalur
Panel fluida mengatur pompa, filter, diameter, panjang, rute, dan bocor untuk
bahan bakar, oli, coolant, rem, udara, dan AC. Selang sempit membatasi tenaga,
jalur oli yang buruk menurunkan tekanan oli, coolant yang dekat knalpot
mengurangi pendinginan, dan rem bocor kehilangan gaya pengereman. Tombol Rute
otomatis memasang jalur terbaik untuk semua sirkuit.

## Kelistrikan dan cat

Di Build Mode, panel Properti berisi bagian Kelistrikan: pilih sirkuit
(Lampu/Wiper/Klakson), ukuran kabel, panjang kabel, dan relay. Kabel terlalu
kecil membuat lampu redup atau wiper berhenti; kabel panas dan relay mati
muncul sebagai peringatan di HUD. Pilihan cat 6 warna ikut tersimpan di
blueprint.

## Emisi dan Uji KIR

Menu Uji KIR menghitung CO2, CO, HC, NOx, dan PM dari konsumsi, beban, kondisi
mesin, dan ketinggian. Panel juga memeriksa lampu depan/belakang, rem, ban,
kaca, bodi, dan rangka dengan standar Euro 4. Status LULUS/TIDAK LULUS
ditampilkan; pemilik bisa memilih Tetap jalan dan flag abaikan disimpan.

## Blueprint dan jaringan
Di Pengaturan ada Ekspor/Impor blueprint JSON lewat FileDialog, posisi
kontrol Kanan/Kiri, dan kualitas adaptif. Fondasi
multiplayer (TCP, otoritas server, sanitasi input, snapshot) dijelaskan di
`NETWORK.md`.

## Riset dan performa
Riset game pembanding, sumber resmi, dan cek silang angka ada di
`RESEARCH.md`. Hasil profiling dan alasan belum memakai C++ ada di
`BENCHMARK.md`.

## Keausan dan servis
Mesin, oli, rem, ban, rangka, dan panel aus seiring jarak dan cuaca. Panel
bisa berkarat. Bocor oli dan coolant muncul setelah benturan. Servis
menampilkan kondisi tiap bagian, biaya perbaikan, sisa kilometer, dan
perkiraan hari sampai servis berikutnya.

## Fisika ban dan oli
Tekanan oli, suhu, usia oli, dan pompa menentukan film pelumas serta tenaga
mesin. Saat menambah kecepatan, beban pindah ke belakang; saat mengerem,
beban pindah ke depan. Downforce menambah cengkeraman pada kecepatan tinggi.

## Alat Uji
Menu Alat Uji menghitung gaya angin, downforce, kecepatan puncak, kemampuan
menanjak, dan jarak rem 100-0 untuk kendaraan terpilih. Slider mengubah
kecepatan, kemiringan, beban, dan permukaan; hasil langsung tampil di dua
grafik.

## Peta

Peta uji: arena, kota, sirkuit, bengkel, padang pasir, hutan tropis, hutan
salju, pegunungan, dan bebatuan/lumpur. Setiap peta punya pemandangan sendiri;
permukaannya mengubah grip ban: salju paling licin, lalu lumpur, gurun, tropis,
gunung, dan aspal.

## Kota dan lalu lintas

Peta kota punya jalan utama utara-selatan, jalan silang timur-barat,
persimpangan, marka putus-putus, dan gedung. Enam belas mobil lalu lintas
berjalan dua arah, berputar di ujung jalan, dan bisa ditabrak. Mobil pemain
mulai di sisi jalan agar tidak langsung bertabrakan.

## Sirkuit dan lap

Peta sirkuit memulai mobil di garis start dan mencatat setiap putaran.
HUD menampilkan lap sekarang, waktu putaran berjalan, waktu terbaik, dan waktu
terakhir. Berkendara mundur atau keluar dari area track tidak dihitung sebagai
lap.

## Cuaca dan peta

Pengaturan menyediakan lima cuaca: cerah, hujan, salju, kabut, dan gurun.
Hujan/salju menurunkan grip dan menaikkan pendinginan; gurun panas menurunkan
pendinginan. Ketinggian menurunkan densitas udara dan tenaga mesin. HUD
menampilkan cuaca, suhu lingkungan, dan ketinggian. Peta uji bisa dipilih antara
arena, kota, dan sirkuit.

## Sambungan dan drivetrain

Tombol Sambung menghubungkan dua part terpilih dengan baut, las, atau jepit;
jarak maksimum 2 m, duplikat ditolak, dan kekuatan sambungan disimpan di
blueprint. Diferensial bisa terbuka, LSD, atau terkunci: terkunci memberi traksi
terbaik saat roda berbeda putaran, tetapi mengurangi grip belok. Bus 6 roda
membangun tiga sumbu dengan empat roda belakang digerakkan. Pilihan suspensi:
MacPherson, double wishbone, offroad long travel, daun rigid axle, dan air.

## Kontrol

| Tombol | Fungsi |
| --- | --- |
| Gas / Rem | Pedal kanan |
| Kopling | Pedal kiri |
| `<` `>` | Setir kiri/kanan |
| `+` `-` atau `E` `Q` | Gigi naik/turun |
| `I` | Starter mesin, dengan peringatan risiko |
| `Z` / Undo | Kembalikan posisi 3 detik terakhir |
| Rem tangan | Menahan mobil |
| Lampu (L), Wiper, Klakson | Aksesori; lampu rem menyala otomatis saat mengerem |
| Sein kiri / kanan (J/K) | Lampu sein berkedip |
| Hazard (H) | Kedua sein berkedip |
| Kamera | Orang pertama -> orang ketiga -> drone |
| Reset | Kembalikan mobil ke titik awal |

Tombol bisa diperbesar di **Pengaturan**. Di kamera drone, geser layar untuk
memutar dan cubit/gulir untuk zoom.

## Untuk pengembang

Butuh Godot 4.8, JDK 17+, dan Android SDK (build-tools 36.1.0 + platform 36).

```bash
# Jalankan game dari terminal
godot --path . 

# Tes otomatis (294 tes, exit code 0 = lulus)
godot --headless --path . tests/test_scene.tscn

# Benchmark simulasi
godot --headless --path . tests/benchmark.tscn

# Screenshot QA (butuh Xvfb di Linux tanpa layar)
xvfb-run -a godot --path . --rendering-driver opengl3 tests/screenshot_scene.tscn

# Build APK
keytool -genkeypair -keystore android/debug.keystore -storepass android \
  -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 \
  -validity 10000 -dname "CN=Android Debug,O=Android,C=US" -deststoretype pkcs12
godot --headless --path . --export-debug "Android" build/RakitKendaraan.apk
```

Di Godot Editor, atur **Editor Settings > Export > Android**:
`android_sdk_path`, `java_sdk_path`, `debug_keystore`, `debug_keystore_user`,
`debug_keystore_pass`.

## Struktur

```
data/engines/*.json    definisi mesin (10 acuan + 7 template)
data/vehicles/*.json   definisi kendaraan
scripts/sim/           fisika murni (mesin, termal, stress, drivetrain)
scripts/game/          dunia, mobil, kamera, layar utama
scripts/ui/            HUD, tombol sentuh, editor mesin, mode rakit
tests/                 tes otomatis, benchmark, screenshot QA
tools/                 kalibrasi model mesin (Python)
docs/screenshots/      bukti tampilan
```

Dokumen lengkap: `SPEC.md`, `PHYSICS.md`, `ARCHITECTURE.md`, `DECISIONS.md`,
`PROGRESS.md`, `KNOWN_ISSUES.md`, `CREDITS.md`.

## Lisensi

Proyek pribadi. Kode ditulis untuk proyek ini. Godot dan Jolt memakai lisensi
MIT. Data acuan mesin berasal dari spesifikasi pabrikan yang umum dikutip; lihat
`CREDITS.md`.
