# DECISIONS.md

Keputusan yang tidak diatur SPEC, beserta alasannya.

1. **Engine: Godot 4.8 stable + Jolt Physics.**
   Godot bisa dijalankan dari terminal secara headless, punya export Android
   resmi, dan Jolt sudah terpasang. Tidak perlu build engine sendiri.

2. **Bahasa simulasi: GDScript, bukan C++.**
   Profiling awal menunjukkan satu evaluasi torsi 12.8 mikrosekund dan satu
   kurva dyno 3.6 milidetik. Ini cukup untuk 60 FPS. GDExtension C++ baru
   dipertimbangkan bila profiling di HP membuktikan perlu.

3. **Model mesin 0D quasi-steady, bukan 1D gas dynamics.**
   Model 0D cukup akurat untuk tenaga/torsi puncak (galat <= 11.3 % pada lima
   mesin uji) dan tetap ringan di HP. Batasnya dicatat di `PHYSICS.md`.

4. **Kurva boost disimpan sebagai data turbo.**
   Bentuk kurva boost ditentukan wastegate dan ukuran turbo, bukan geometri
   mesin. Data ini bisa diedit pemain. Model kompresor penuh ditunda.

5. **Kurva VE dipuncakkan oleh panjang intake dan durasi cam.**
   Ini memberi hubungan yang bisa dirasakan pemain: intake panjang menurunkan
   puncak, durasi besar menaikkan puncak. Konstanta hasil kalibrasi global.

6. **Kalibrasi memakai lima mesin latih dan lima mesin uji terpisah.**
   Sesuai SPEC bagian 12, mesin uji tidak dipakai menyetel. Hasil: galat
   maksimum 8.7 % di data latih dan 11.3 % di data uji.

7. **Kendaraan memakai `VehicleBody3D` bawaan Godot.**
   Suspensi raycast bawaan stabil dan cukup untuk tahap ini. Model ban Pacejka
   penuh, gearbox manual dengan kopling slip, dan rem angin ditunda.

8. **Kamera ketiga (drone) menembus objek.**
   Sesuai SPEC, kamera drone tidak memakai collision.

9. **Tombol sentuh dibuat dari kode, bukan tekstur.**
   Ukuran bisa diubah lewat setelan tanpa aset tambahan. Keyboard tetap ada
   sebagai alat bantu pengembangan; di HP tombol sentuh tetap satu-satunya
   kontrol yang ditampilkan.

10. **Mode rakit tahap ini berbasis grid 0.5 m.**
    Pemain bisa menaruh, memutar, menghapus, undo/redo, mengukur, dan menyimpan.
    Bagian memberi massa nyata ke mobil. Editor bentuk bebas (vertex, ekstrusi)
    dan las/baut manual ditunda ke tahap 4 dan 6.

11. **Bahasa Indonesia default, Inggris tersedia.**
    Semua label UI lewat `GameState.t()`.

12. **Debug keystore tidak masuk repo.**
    Kunci adalah kredensial. Repo menyimpan skrip pembuatan kunci; APK debug
    yang dihasilkan tetap disertakan di `build/` untuk pemilik proyek.

13. **Grafik memakai renderer GL Compatibility dan kualitas diatur lewat
    `scaling_3d_scale` (0.65 / 0.85 / 1.0).**
    Ini pengaturan termurah yang berpengaruh nyata di HP kelas bawah.

14. **Tes ditulis sebagai scene Godot, bukan plugin pihak ketiga.**
    Tidak ada dependensi tambahan; cukup `godot --headless`.

15. **Screenshot QA disimpan di `docs/screenshots/`.**
    Dibuat dengan Xvfb + llvmpipe, jadi FPS di screenshot bukan angka HP asli.

16. **APK debug disertakan di repo (27.6 MB).**
    Pemilik proyek tidak bisa coding dan butuh file yang bisa langsung dipasang.

## 17. Part rakitan memakai geometri parametrik

Tanggal: 23 Desember 2026.

Keputusan: part dirakit dari pipa, plat, cangkang, dan balok dengan dimensi
yang bisa diubah, bukan editor vertex bebas.

Alasan: massa, kekuatan, dan pusat massa bisa dihitung langsung dan diuji, dan
pemain tetap bisa membuat ukuran apa pun. Editor bentuk bebas (vertex,
ekstrusi, lengkung) tetap dicatat sebagai pekerjaan tahap 4 lanjutan.

## 18. Bodi bawaan disembunyikan saat ada part rakitan

Keputusan: jika blueprint berisi part, mesh bodi dan kabin bawaan
disembunyikan, tetapi collider tetap dipakai.

Alasan: part rakitan berada di dalam bodi sehingga tidak terlihat. Collider
tetap membuat mobil bisa dikemudikan walau rakitan belum punya bodi penuh.
Batas: collider belum mengikuti bentuk rakitan.

## 19. Pemetaan suspensi linear terhadap nilai Godot

Keputusan: stiffness = 0,91 x spring rate (N/mm), damping = 0,024 x damper
(Ns/mm), jarak tanah = `wheel_rest_length`.

Alasan: nilai bawaan mobil (35 N/mm, 100 Ns/mm) harus menghasilkan perilaku
yang sama seperti sebelum tahap 4. Angka ini dikalibrasi dari perilaku roda
saat ini, bukan dari persamaan suspensi penuh. Batas dicatat di PHYSICS.md.

## 20. Konsumsi bahan bakar dari aliran massa mesin

Keputusan: tangki menyimpan liter, konsumsi dihitung dari `fuel_flow_kg_s` mesin
dibagi densitas 0,745 kg/L. Jarak tempuh memakai konsumsi kendaraan sampai
300 m, lalu konsumsi terukur.

Alasan: tidak perlu tabel konsumsi terpisah; angka keluar dari simulasi mesin
yang sama. Batas: pompa, filter, dan selang belum dimodelkan; injeksi belum
memengaruhi AFR secara langsung.

## 21. Tekanan ban dan kopling disederhanakan

Keputusan: grip turun linear 40% pada deviasi 100% dari tekanan target (batas
bawah 0,5). Kopling memakai kapasitas torsi, slip, dan keausan linear.

Alasan: cukup untuk menunjukkan sebab-akibat tanpa solver ban penuh. Batas:
tidak ada rolling resistance dari tekanan, tidak ada panas kopling, dan tidak
ada kurva ban Pacejka.

## 22. Listrik 12 V dengan model charge sederhana

Keputusan: satu sistem listrik per kendaraan (aki Ah, alternator A, sekring A,
starter A). Tegangan = 12,6 V x charge saat mesin mati, 14,1 V saat alternator
bekerja. Sekring putus jika arus di atas rating.

Alasan: cukup untuk menunjukkan lampu mati, starter gagal, dan sekring putus
tanpa simulasi rangkaian penuh. Batas: belum ada jatuh tegangan per kabel,
panas kabel, relay, dan sekring per sirkuit.

## 23. ARB, rem angin, dan pelek disederhanakan

Keputusan: ARB menambah kekakuan pegas (bukan model puntiran), rem angin memakai
tank/kompresor/tunda, pelek menentukan radius dari rumus ban.

Alasan: efeknya terasa dan bisa diuji tanpa solver suspensi penuh. Batas: ARB
tidak memindahkan beban saat roll, rem angin belum punya kebocoran/panas/fade,
dan massa pelek belum memengaruhi massa tak terdukung.

## 24. Baut memakai satu nilai torsi per part

Keputusan: setiap jenis part punya jumlah/ukuran/grade baut, dan pemain mengatur
satu nilai torsi untuk semua baut part itu. Torsi di bawah 60% dianggap longgar,
di atas 120% dianggap terlalu kencang.

Alasan: cukup untuk mengajarkan torsi tanpa memaksa memutar 4 baut satu per satu.
Batas: belum ada baut per buah, ulir dol, atau torsi sudut; akibat terlalu
kencang masih peringatan, belum patah baut.

## 25. Mutu las dari arus, kecepatan, posisi, dan tebal

Keputusan: satu rumus skor 0-1 untuk las; las buruk diperlakukan seperti sambungan
longgar (bisa lepas saat cepat).

Alasan: parameter nyata (arus, kecepatan, posisi) punya akibat yang terasa tanpa
simulasi termal las. Batas: penetrasi, porositas, dan distorsi belum dimodelkan;
mutu las belum mengubah kekuatan lentur part secara numerik.

## 26. Karier memakai jarak tempuh, bukan muatan fisik

Keputusan: kontrak memakai target jarak + batas waktu di arena datar. Uang,
reputasi, dan level bengkel disimpan di `GameState.progress`.

Alasan: memberi loop karier yang jelas tanpa menunggu sistem muatan, penumpang,
dan peta kota. Batas: belum ada muatan yang memengaruhi massa/CoM, belum ada
pembelian part, dan bengkel belum punya tampilan fisik.

## 27. Harga part = 10x biaya material + jasa

Keputusan: biaya bangun = (biaya material semua part x 10) + Rp 500 jasa + biaya
suspensi + biaya pelek. Chassis tidak ditagih karena kendaraan dianggap sudah
dimiliki.

Alasan: harga material mentah terlalu murah untuk jadi harga jual, sedangkan
menagih chassis membuat kontrak pertama tidak terjangkau. Batas: belum ada
diskon, stok, atau harga per bengkel.

## 28. Muatan karier sebagai titik massa

Keputusan: muatan kontrak disimpan sebagai `cargo_kg` + `cargo_z` dan masuk ke
perhitungan massa serta pusat massa sebagai satu titik massa.

Alasan: efek berat dan distribusi langsung terasa tanpa sistem kargo fisik.
Batas: muatan tidak bergeser saat pengereman/belok, tidak bisa jatuh, dan tidak
punya tabrakan sendiri.

## 29. Keausan disederhanakan per kilometer

Keputusan: oli habis dalam 500 km, rem 1.200 km, ban 900 km; pengereman menambah
keausan rem. Efek: tenaga -15% saat oli habis, rem -45% saat kampas habis, grip
-30% saat ban habis. Kondisi disimpan saat keluar arena, bukan tiap frame.

Alasan: cukup terasa dalam beberapa kontrak tanpa sistem servis berkala yang
rumit. Batas: belum ada karat, kebocoran, ban bocor, atau jadwal servis tanggal.

## 30. Map sederhana berbasis dekorasi

Keputusan: sirkuit dan kota dibuat dari mesh dekorasi di arena yang sama; fisik
jalan, grip, dan ukuran dunia tidak berbeda. Kontrak memilih map lewat field
`map` di data pekerjaan.

Alasan: memberi variasi visual dan konteks kontrak tanpa sistem streaming atau
jaringan jalan. Batas: belum ada lalu lintas, pencatatan lap, atau permukaan
khusus per map.

## 31. Kerusakan tabrakan memakai selisih kecepatan

Keputusan: benturan dihitung dari penurunan kecepatan per frame minimal 5 m/s
(18 km/j), dengan jeda 1 detik. Bodi penyok >18 km/j, kaca retak >35 km/j,
rangka retak >55 km/j. Semua disimpan di `maintenance`.

Alasan: tidak perlu mendeteksi kontak per panel, tetap terasa saat menabrak.
Batas: belum ada deformasi visual, pecahan kaca, part lepas, atau kebocoran.

## 32. Kerusakan visual dan part patah

Keputusan: bodi yang penyok dimiringkan dan warna materialnya dipudarkan; kaca
yang retak dibuat lebih keruh dan kasar. Benturan >70 km/j melepas satu part
dari daftar part kendaraan (massa ikut turun).

Alasan: memberi umpan balik visual tanpa deformasi mesh per titik. Batas: part
yang patah kembali saat kendaraan dimuat ulang dari blueprint, dan kaca belum
pecah menjadi serpihan.

## 33. Ban bocor dan kebocoran bahan bakar dari benturan

Keputusan: benturan >45 km/j membolongkan ban (tekanan maksimal 90 kPa, grip
dikalikan 0,5), >60 km/j membuat bahan bakar bocor 0,02 L/detik saat mesin
hidup. Ban bocor membuat kondisi ban langsung kritis dan diganti lewat servis
ban; kebocoran diperbaiki lewat baris Kebocoran Rp 900.

Alasan: memakai ambang benturan yang sudah ada, tanpa simulasi ban serep atau
aliran fluida. Batas: hanya bahan bakar yang bocor; oli dan coolant belum.

## 34. Korsleting, api, dan mesin jebol

Keputusan: benturan >40 km/j memicu korsleting yang mematikan mesin sampai
diperbaiki (Rp 800); >80 km/j menyalakan api 8 detik dengan mesh api di atas
kap mesin. Overheat menambah kerusakan mesin 0,03/detik; di atas 85% muncul api,
di 100% mesin jebol dan tidak bisa distarter sampai rebuild Rp 5.000.

Alasan: memakai sistem suhu dan benturan yang sudah ada. Batas: tidak ada
pemadam api, penyebaran api, atau kabel yang bisa diganti satu per satu.

## 35. Tutorial sekali jalan dan panel bantuan

Keputusan: tutorial 4 langkah tampil otomatis saat pertama kali masuk mode
mengemudi, menjeda permainan, bisa dilewati, dan menandai `tutorial_done` di
save. Bantuan ada di menu utama dan tombol di layar mengemudi; isinya kontrol,
saran servis, dan glosarium 10 istilah yang punya tooltip desktop dan detail
saat diketuk di HP.

Alasan: satu jalur tutorial singkat lebih mudah dirawat daripada tutorial per
layar; glosarium yang bisa diketuk tetap berguna tanpa hover. Batas: belum ada
tutorial kontekstual dan pencarian istilah.

## 36. Peringatan start dan undo posisi

Keputusan: `Car.request_start()` mengumpulkan risiko (mesin jebol, api,
korsleting, panas, oli, aki, sambungan, klep, bahan bakar). Risiko fatal
memblokir start; risiko lunak menampilkan penjelasan dan saran dengan pilihan
"Nyalakan juga". Undo mengemudi memakai snapshot transform dan kecepatan tiap
0,5 detik (maksimal 6 snapshot) dan tidak memutar balik kerusakan.

Alasan: peringatan harus mendidik, bukan sekadar menghentikan pemain. Undo
posisi cepat dipakai saat tersangkut atau salah jalur tanpa membuka celah
menghapus kerusakan akibat tabrakan.

## 37. Fabrikasi manual memakai stok bahan

Keputusan: setiap material punya stok kilogram di Build Mode. Menambah part
mengurangi stok; memotong mengembalikan offcut; mengebor mengembalikan geram.
Alat ukur menandai part di lantai, potong mengubah panjang part, bor menyimpan
diameter dan jumlah lubang, tekuk hanya untuk pipa dan retak di atas 90 derajat,
jepit menaikkan mutu las dari 80% menjadi 100%. Bahan bisa ditambah 20 kg per
klik; di mode ekonomi biayanya memakai harga material.

Alasan: alur ambil bahan dan alat harus terasa seperti bengkel nyata, bukan
menu angka. Semua operasi mengubah data part yang sama sehingga massa, biaya,
blueprint, dan mobil uji ikut berubah.

## 38. Relay, kabel, dan cat sebagai data blueprint

Keputusan: setiap sirkuit (lampu, wiper, klakson) punya relay yang bisa
dimatikan, ukuran kabel mm2, dan panjang meter. Resistansi memakai tembaga
0,0175 ohm mm2/m; jatuh tegangan di atas 1,8 V membuat lampu redup, arus di
atas 1,4 kali batas membuat kabel panas. Nilai ini disimpan di blueprint dan
dipakai mobil uji. Cat disimpan sebagai id warna, bukan angka RGB, supaya
palet bisa berubah tanpa memigrasi save.

Alasan: kesalahan kelistrikan harus punya gejala yang bisa dilihat (lampu
redup, wiper lambat, peringatan HUD), bukan hanya angka di panel.

## 39. Siklus mesin dan material memakai pengali, bukan model baru

Keputusan: 2-tak dan rotary memakai model 0D yang sama dengan pembagi aliran
60 (bukan 120) dan faktor pembilasan. Material piston dan batang mengubah
massa, kekuatan luluh, dan batas putaran. Klep, port head, cam, knalpot, dan
turbo menjadi pengali VE atau backpressure. Semua nilai material dan siklus
disimpan di data mesin, jadi template baru tidak perlu kode baru.

Alasan: model 0D sudah dikalibrasi pada 10 mesin. Menambah model baru berisiko
merusak kalibrasi; pengali menjaga mesin lama tetap sama (uji kalibrasi 815
masih lulus) sambil memberi pilihan yang terasa berbeda di lab mesin.

## 40. Manajemen mesin memakai tuning yang punya gejala

Keputusan: karburator, injeksi, pengapian, ECU, oli, intake, dan supercharger
disimpan sebagai field mesin. Nilai yang salah harus punya gejala: karburator
lebih boros, pengapian terlalu maju menimbulkan knock, oli encer menaikkan
gesekan dan merusak mesin, throttle body kecil membatasi tenaga. Layout V dan
boxer memakai faktor getaran, bukan model keseimbangan silinder penuh.
Alasan: pemain bisa belajar sebab-akibat dari dyno dan peringatan tanpa perlu
membaca angka rumus.

## 41. Fluida memakai satu model sirkuit generik

Keputusan: satu FluidSystem menangani bahan bakar, oli, coolant, rem, udara,
dan AC dengan field yang sama. Perbedaan ada di diameter ideal dan apakah
pompa wajib. Efek disambungkan ke sistem yang sudah ada: tenaga mesin, tekanan
oli, radiator UA, gaya rem, dan suhu kabin.
Alasan: pemain bisa memasang jalur manual atau menekan Rute otomatis, dan
setiap kesalahan punya akibat yang terlihat tanpa enam model terpisah.

## 42. EV memakai satu paket baterai dan satu batas daya

Keputusan: mobil listrik memakai EVSystem yang sama dengan hybrid. Baterai
punya sel seri/paralel, BMS, pendingin, inverter, dan pengisi. Daya motor
dibatasi paket dan inverter. Hybrid menambah torsi motor bantu di atas mesin
bakar dan memakai SOC yang sama.
Alasan: semua kendaraan listrik dan hybrid memakai jalur energi yang sama,
sehingga pengisian, regen, panas, dan peringatan tidak perlu diduplikasi.

## 43. Interior memakai part katalog dan analisis blueprint

Keputusan: jok, dashboard, kaca, dan semua peralatan camper adalah part katalog
yang ditempatkan bebas. InteriorSystem hanya membaca blueprint dan menghitung
fungsi (air, daya, camper siap). Tombol Tata camper menambah part yang belum ada.
Alasan: denah bebas dan fungsi tetap satu sumber data; pemain bisa memindahkan
atau menghapus part tanpa sistem interior terpisah.

## 44. Decal livery berupa plat tipis, bukan tekstur
Keputusan: livery dan stiker dibuat dari plat BoxMesh tipis yang menempel di bodi,
bukan tekstur UV. Alasan: bodi masih primitif dan belum punya UV; plat memberi
hasil yang terlihat tanpa pipeline tekstur. Batas: decal belum mengikuti lengkung
bodi dan bisa menonjol pada bodi rakitan yang tidak rata.

## 45. Geometri suspensi disederhanakan menjadi faktor perilaku
Keputusan: camber, toe, caster, lengan, scrub radius, dan Ackermann dihitung
sebagai faktor grip/kestabilan/self-centering, bukan simulasi kinematika titik
pangsi penuh. Alasan: Godot VehicleWheel3D tidak punya geometri arm; faktor ini
memberi perbedaan perilaku yang terasa dan teruji. Batas: belum ada bump steer
per roda, perubahan camber saat roll, atau visual arm yang bergerak.

## 46. Bentuk bebas memakai mesh hasil generate, bukan model eksternal
Keputusan: vertex, ekstrusi, dan lengkung dihasilkan dari data di blueprint.
Alasan: pemilik tidak perlu impor model 3D dan semua bentuk bisa disimpan,
di-undo, serta dihitung massanya. Batas: hanya 8 vertex untuk mode vertex, belum
ada lubang, subdivision, tabrakan khusus, atau tekstur UV.

## 47. Lampu rem, sein, dan hazard memakai OmniLight3D sederhana
Keputusan: lampu belakang dan sein dibuat dari OmniLight3D kecil plus mesh
emissive, bukan sistem lampu berbayang penuh. Alasan: terlihat di siang/malam,
murah, dan mudah diuji lewat energi lampu. Batas: belum ada lensa, animasi
reflektor, atau lampu sein per sisi yang mengikuti roda.

## 48. Diferensial dimodelkan sebagai efisiensi traksi
Keputusan: tipe diferensial mengubah efisiensi traksi berdasarkan selisih
putaran roda, ditambah bonus traksi dan penalti belok. Alasan: Godot
VehicleWheel3D tidak memberi torsi per roda dengan model spider gear penuh;
efisiensi membuat perbedaan terbuka/LSD/terkunci terasa dan teruji. Batas:
belum ada distribusi torsi per roda atau suhu oli diferensial.

## 49. Sambungan part disimpan sebagai graf, bukan joint fisika
Keputusan: sambungan antar part berupa daftar id, jenis, kualitas, dan kekuatan.
Alasan: part rakitan belum memakai RigidBody terpisah, jadi joint fisika akan
menambah kompleksitas tanpa manfaat. Batas: sambungan belum patah saat benturan
dan belum menggambar garis sambungan di viewport.

## 50. Cuaca memakai faktor global, bukan simulasi per titik
Keputusan: cuaca mengubah ambient, grip, cooling, dan densitas udara secara
global untuk seluruh arena. Alasan: satu arena hanya punya satu kondisi dan
model sederhana ini teruji tanpa grid cuaca. Batas: belum ada genangan lokal,
angin, hujan yang mengubah suhu ban per roda, atau salju yang menumpuk.

## 51. Emisi dihitung dari konsumsi dan faktor kondisi
Keputusan: emisi memakai CO2 per liter bahan bakar, lalu CO/HC/NOx/PM dari
beban, kesehatan mesin, katalis, jenis bahan bakar, dan ketinggian. Alasan:
tidak ada sensor gas atau siklus WLTP; model faktor ini cukup untuk Uji KIR
dan memberi umpan balik servis. Batas: bukan model pembakaran per siklus atau
sertifikasi emisi nyata.

## 52. Lap dihitung dari sudut, bukan gate fisika
Keputusan: lap dihitung dari akumulasi sudut positif terhadap pusat sirkuit,
dengan batas radius track. Alasan: sirkuit oval datar, sehingga cara ini
tahan terhadap mobil memotong garis start berulang kali. Batas: belum ada
sektor, validasi pit, atau penalti memotong track.

## 53. Lalu lintas kota memakai mobil kinematik sederhana
Keputusan: mobil lalu lintas adalah StaticBody3D yang dipindahkan setiap
frame di jalur lurus, tanpa AI belok, lampu lalu lintas, atau deteksi pemain.
Alasan: memberi rasa kota hidup dan tabrakan dasar tanpa pathfinding.
Batas: belum ada lampu merah, belok, kemacetan, atau reaksi menghindar.

## 54. Peta khusus memakai prop prosedural ringan
Keputusan: setiap peta dibangun dari primitive Godot (kotak, silinder, bola,
kerucut) dengan collider sederhana, bukan model atau heightmap. Alasan: cepat
dibuat, ukuran APK kecil, dan cukup untuk menguji fisika permukaan. Batas:
pemandangan belum semi-realistis dan gunung berbentuk kerucut.

## 55. Alat Uji memakai model satu titik
Keputusan: wind tunnel, tanjakan, dan pengereman memakai model gaya satu
titik, bukan CFD atau simulasi ban penuh. Alasan: cepat, bisa dihitung ulang
saat slider digeser, dan cukup untuk memilih rasio/berat. Batas: belum ada
distribusi downforce depan/belakang atau kurva rem per roda.

## 56. Transfer beban satu titik per poros
Keputusan: beban roda dihitung dari CoM, wheelbase, track, dan akselerasi
memanjang/melintang, lalu dipakai sebagai pengali gaya mesin/rem. Alasan:
cukup untuk membuat traksi belakang dan rem depan terasa berbeda tanpa
simulasi suspensi per pegas. Batas: beban belum diumpan balik ke defleksi
pegas atau geometri ban.

## 57. Keausan memakai jarak, bukan siklus mikro
Keputusan: kelelahan dan keausan mesin bertambah dari kilometer, bukan
simulasi retak per siklus beban. Alasan: hasilnya bisa diprediksi pemain dan
tetap terasa setelah perjalanan panjang. Batas: belum ada riwayat beban
puncak per part atau retak yang merambat.
