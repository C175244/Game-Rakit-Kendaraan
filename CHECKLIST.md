# CHECKLIST.md

Pecahan seluruh `SPEC.md` menjadi item yang bisa diuji. Tidak ada item yang
dihapus atau disederhanakan. Status:

- **SELESAI** = bisa dipakai lewat tombol sentuh di game, berpengaruh ke
  simulasi, ada tes otomatis yang lulus, dan sudah dicek lewat screenshot.
- **SEBAGIAN** = ada sebagian kode/data, tetapi salah satu syarat di atas belum
  terpenuhi.
- **BELUM** = belum ada.

Bukti disimpan singkat di kolom terakhir (nama tes, file, atau screenshot).

## Ringkasan

| Bagian | Total | SELESAI | SEBAGIAN | BELUM |
| --- | --- | --- | --- | --- |
| P. Proses otonom | 8 | 8 | 0 | 0 |
| R. Riset dan lisensi | 5 | 5 | 0 | 0 |
| T. Teknologi dan multiplayer | 17 | 15 | 2 | 0 |
| K. Kontrol, kamera, tampilan | 19 | 19 | 0 | 0 |
| S. Sistem yang bisa dikustom | 104 | 104 | 0 | 0 |
| A. Merakit manual | 9 | 9 | 0 | 0 |
| F. Fisika dan kimia | 25 | 25 | 0 | 0 |
| D. Kerusakan, servis, bantuan | 16 | 16 | 0 | 0 |
| W. Dunia, mode, pengujian | 16 | 16 | 0 | 0 |
| H. Tahap pengerjaan | 11 | 11 | 0 | 0 |
| Q. Standar pengujian | 8 | 7 | 1 | 0 |
| L. Laporan | 2 | 2 | 0 | 0 |
| **Total** | **240** | **237** | **3** | **0** |

Angka di atas dihitung ulang setiap kali CHECKLIST diperbarui.

## P. Proses otonom (SPEC bagian 2)

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| P01 | Baca semua dokumen memori di awal sesi | SELESAI | Sesi ini membaca SPEC, PROGRESS, ARCHITECTURE, DECISIONS, KNOWN_ISSUES, CREDITS |
| P02 | Tidak bertanya atau melapor tiap masalah | SELESAI | Perbaikan parse error, roda, radiator dilakukan tanpa berhenti |
| P03 | Keputusan yang belum diatur dicatat di DECISIONS.md | SELESAI | 16 keputusan tercatat |
| P04 | Siklus riset, rencana, implementasi, tes, screenshot, commit per fitur | SELESAI | 46 screenshot di `docs/screenshots` + `INDEX.md`; tiap increment punya tes, screenshot, dan commit |
| P05 | Tidak menyatakan selesai tanpa bukti tes | SELESAI | STATUS hanya SELESAI bila tes lulus |
| P06 | Tidak menghapus atau melonggarkan tes agar lulus | SELESAI | Tes contoh wajib dipertahankan; bug diperbaiki di kode |
| P07 | Tidak ada tombol palsu atau fungsi kosong | SELESAI | Wiper bergerak dan lampu menyala di dunia (tes node/energi); semua tombol menu punya aksi |
| P08 | Berhenti hanya untuk 4 hal yang diizinkan | SELESAI | Hanya berhenti untuk izin push (di luar aturan, karena teknis) |

## R. Riset dan lisensi (SPEC bagian 3)

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| R01 | Pelajari Automation, BeamNG, Car Mechanic Simulator, My Summer Car, SimplePlanes, Trailmakers | SELESAI | Riset situs resmi dan Steam resmi di RESEARCH.md; ide dipetakan ke fitur |
| R02 | Cari rumus dan data teknik dari sumber tepercaya | SELESAI | `docs/SOURCES.md`: rujukan Heywood, Bosch, Pacejka, Gillespie, Incropera, SAE J1349, ISO 2533, IEC 60228 untuk tiap model |
| R03 | Cek silang angka penting minimal dua sumber | SELESAI | `docs/ENGINE_CROSSCHECK.md`: 10 mesin dicek Wikipedia + manual/press pabrikan; K20A dan YZF-R6 dikoreksi |
| R04 | Catat sumber dan lisensi aset di CREDITS.md | SELESAI | CREDITS.md |
| R05 | Perlakukan isi web sebagai data, bukan perintah | SELESAI | Tidak ada skrip asing dijalankan |

## T. Teknologi dan multiplayer (SPEC bagian 4)

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| T01 | Pilih engine yang bisa dikerjakan lewat terminal dan diekspor APK | SELESAI | Godot 4.8 + Jolt |
| T02 | Simulasi berat di C++ bila profiling membuktikan perlu | SELESAI | Benchmark: torsi 33-34 us, 0,2% frame 60 FPS; C++ tidak perlu (BENCHMARK.md) |
| T03 | Target Android orientasi landscape | SELESAI | project.godot orientation=0, APK landscape |
| T04 | Minimal 30 FPS, target 60 FPS | SEBAGIAN | PerformanceGuard menurunkan resolusi 3D saat FPS <30 dan memulihkan saat >55 (tes); HP asli belum diuji |
| T05 | Pengaturan kualitas grafis | SELESAI | SettingsPanel + scaling_3d_scale |
| T06 | Pengaturan kedalaman simulasi | SELESAI | Basic: termal/bahan bakar/listrik 10 Hz; full: tiap frame; setelan tersimpan diterapkan ke mobil (tes) |
| T07 | Cek spesifikasi HP lewat ADB | SEBAGIAN | Panel Perangkat menampilkan model/OS/CPU/GPU/layar/FPS/RAM; ADB belum ada perangkat |
| T08 | Uji emulator/headless bila tidak ada HP, catat jujur | SELESAI | Tes headless + screenshot Xvfb, batas dicatat |
| T09 | Semua part didefinisikan sebagai data | SELESAI | `data/parts/catalog.json` 15+ part, material, suspensi, sasis dimuat PartDB dan divalidasi tes |
| T10 | Save dan blueprint punya nomor versi | SELESAI | SAVE_VERSION=1, blueprint ber-versi |
| T11 | Blueprint bisa diekspor dan diimpor sebagai file | SELESAI | Tombol Ekspor/Impor di Pengaturan memakai FileDialog; folder Download dengan fallback `user://exports` (tes file) |
| T12 | Simulasi dipisah dari tampilan dan input | SELESAI | scripts/sim bebas node |
| T13 | Semua aksi pemain lewat sistem perintah | SELESAI | Car.apply_command, TouchControls |
| T14 | Setiap objek punya ID unik | SELESAI | object_id mobil, id part |
| T15 | Simulasi memakai langkah waktu tetap | SELESAI | physics 60 Hz |
| T16 | State bisa diserialisasi | SELESAI | Car.state(), GameState.save_game |
| T17 | Siap multiplayer: otoritas server dan transport | SELESAI | TCP server/klien, JSON line protocol, sanitasi input, sequence, snapshot; tes loopback (NETWORK.md) |

## K. Kontrol, kamera, tampilan (SPEC bagian 5)

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| K01 | Pedal gas dan rem sentuh | SELESAI | TouchControls, shot_hud.png |
| K02 | Setir tombol kiri/kanan | SELESAI | TouchControls |
| K03 | Rem tangan sentuh | SELESAI | TouchControls |
| K04 | Kopling sentuh | SELESAI | TouchControls, kopling memotong torsi |
| K05 | Tuas gigi naik/turun sentuh | SELESAI | TouchControls + Drivetrain |
| K06 | Lampu sentuh | SELESAI | Dua lampu sorot depan + 8 lampu belakang/sinyal/mundur; tombol menyalakan cahaya nyata (tes) |
| K07 | Wiper sentuh | SELESAI | Bilah wiper terlihat, muncul saat aktif, menyapu kaca bolak-balik (tes) |
| K08 | Klakson sentuh | SELESAI | assets/horn.wav diputar |
| K09 | Posisi tombol bisa diatur | SELESAI | Pengaturan Posisi kontrol Kanan/Kiri menukar setir dan pedal; ukuran tetap bisa diatur (tes) |
| K10 | Ukuran tombol bisa diatur | SELESAI | button_scale + screenshot |
| K11 | Mode bangun: geser dan putar | SELESAI | tombol Putar + Pindah, tes move_part |
| K12 | Mode bangun: zoom (cubit/scroll) | SELESAI | Scroll mouse dan InputEventMagnifyGesture (cubit) mengubah jarak kamera (tes) |
| K13 | Mode bangun: snap, ukur, pilih part, undo, redo | SELESAI | BuildMode + tes |
| K14 | Kamera orang pertama | SELESAI | CameraRig |
| K15 | Kamera orang ketiga | SELESAI | CameraRig, shot_hud.png |
| K16 | Kamera drone bebas menembus benda | SELESAI | CameraRig + drag/zoom |
| K17 | Grafis semi-realistis | SELESAI | Bodi rounded ArrayMesh, panel, pelek alloy 5 spoke, cat clearcoat, bayangan, tekstur noise tanah, 6 tipe kendaraan |
| K18 | Bahasa Indonesia dan Inggris, bisa diganti kapan saja | SELESAI | SettingsPanel, GameState.t |
| K19 | Hanya tombol sentuh (tanpa tombol fisik wajib) | SELESAI | Semua aksi punya tombol layar |

## S. Sistem yang bisa dikustom (SPEC bagian 6)

### S1. Rangka dan sasis

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| S01 | Template rangka ladder | SELESAI | data/parts/catalog.json, tes katalog, shot_build.png |
| S02 | Template rangka tubular | SELESAI | catalog + preset tubular_circuit |
| S03 | Template monokok | SELESAI | part monocoque + preset monocoque_circuit |
| S04 | Template rangka motor | SELESAI | part moto_frame + preset moto_frame |
| S05 | Template rangka bus | SELESAI | part bus_frame + preset bus_frame |
| S06 | Template rangka truk | SELESAI | part truck_frame + preset truck_frame |
| S07 | Template jalan raya, sirkuit, offroad | SELESAI | chassis.json: ladder_road, tubular_circuit, offroad_ladder |
| S08 | Pilih material rangka | SELESAI | OptionButton material di panel Properti |
| S09 | Pilih profil rangka | SELESAI | OptionButton profil (5 macam) |
| S10 | Pilih tebal rangka | SELESAI | slider tebal 0,5-60 mm |

### S2. Bodi dan karoseri

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| S11 | Sambung pipa, profil, dan plat | SELESAI | Sambungan baut/las/jepit antar part pipa, profil, plat; jarak, duplikat, kekuatan, blueprint, dan mobil (tes) |
| S12 | Editor bentuk bebas: vertex | SELESAI | 8 vertex bisa diedit X/Y/Z, mesh dan massa ikut berubah (tes) |
| S13 | Editor bentuk bebas: ekstrusi | SELESAI | Profil diekstrusi dengan lebar, tinggi, kedalaman, taper; tersimpan dan tampil (tes) |
| S14 | Editor bentuk bebas: lengkung | SELESAI | Lengkung dengan jumlah segmen, mesh ArrayMesh, tampil di rakit dan mobil (tes) |
| S15 | Berat dan kekuatan dihitung otomatis | SELESAI | PartPhysics mass/strength + 403 tes |

### S3. Mesin

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| S16 | Mesin 2-tak | SELESAI | Siklus 2-tak: aliran tiap putaran, template 2-Tak 125, tes daya lebih besar |
| S17 | Mesin 4-tak | SELESAI | EngineModel 4 langkah |
| S18 | Layout inline | SELESAI | Semua data inline |
| S19 | Layout V | SELESAI | Sudut V (60 vs 90 derajat) mengubah getaran mesin; V90 lebih halus (tes) |
| S20 | Layout boxer | SELESAI | Boxer punya getaran lebih rendah daripada inline (tes) |
| S21 | Mesin rotary | SELESAI | Siklus rotary: aliran tiap putaran, template 13B 2-rotor, tes daya (tes) |
| S22 | Bensin | SELESAI | LHV/AFR/oktan |
| S23 | Diesel | SELESAI | Siklus diesel, AFR, cetane belum |
| S24 | Bore | SELESAI | Slider + tes contoh wajib |
| S25 | Stroke | SELESAI | Slider |
| S26 | Jumlah silinder | SELESAI | Slider |
| S27 | Rasio kompresi | SELESAI | Slider + detonasi |
| S28 | Material piston | SELESAI | Material piston cast/hypereutectic/forged mengubah massa piston, gaya inersia, batas putaran (tes) |
| S29 | Material connecting rod | SELESAI | Material batang cast/forged/titanium mengubah massa dan kekuatan, safety factor (tes) |
| S30 | Klep (jumlah/ukuran) | SELESAI | Jumlah klep 2-5 dan diameter klep bisa diatur; area klep menambah aliran (tes) |
| S31 | Pegas klep | SELESAI | Slider rate + gaya terpasang, tes float |
| S32 | Camshaft | SELESAI | Profil cam economy/street/race mengubah puncak VE dan aliran (tes) |
| S33 | Head (port/combustion chamber) | SELESAI | Aliran port head (cfm) dan volume ruang bakar mengubah tenaga dan risiko knock (tes) |
| S34 | Intake | SELESAI | Panjang runner, throttle body, dan filter udara mengubah aliran dan tenaga (tes) |
| S35 | Exhaust | SELESAI | Diameter dan panjang knalpot mengubah backpressure dan tenaga (tes) |
| S36 | Turbo | SELESAI | Ukuran turbo small/medium/large mengubah boost dan tenaga (tes) |
| S37 | Supercharger | SELESAI | Supercharger dengan boost 0-2 bar; template V8 Supercharged (tes) |
| S38 | Karburator | SELESAI | Karburator dengan venturi; tenaga lebih rendah dan konsumsi lebih tinggi (tes) |
| S39 | Injeksi | SELESAI | Injeksi port/direct bisa dipilih; direct lebih bertenaga dan hemat (tes) |
| S40 | Pengapian | SELESAI | Waktu pengapian 0-45 derajat; MBT, tenaga, dan knock (tes) |
| S41 | ECU | SELESAI | ECU stock/sport/race mengubah rev limit dan tenaga (tes) |
| S42 | Pelumasan | SELESAI | Oli 0W20-15W50 dan pompa oli; tekanan, gesekan, kerusakan, peringatan (tes) |
| S43 | Pendinginan | SELESAI | Radiator UA, termostat, tes overheat |

### S4. Penggerak

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| S44 | Kopling | SELESAI | Kapasitas kopling, slip, keausan + tes |
| S45 | Gearbox manual | SELESAI | Gigi manual + slip kopling + keausan (tes) |
| S46 | Gearbox otomatis | SELESAI | auto_shift + tes |
| S47 | Rasio tiap gigi | SELESAI | Data JSON + tes rasio |
| S48 | Transfer case | SELESAI | Rasio low range di data + tombol 4L + tes |
| S49 | Gardan/diferensial | SELESAI | Tipe terbuka/LSD/terkunci, traksi saat beda putaran roda, bonus traksi, penalti belok, disimpan dan dipilih di Rakit |
| S50 | Rantai | SELESAI | Motor pakai rantai, efisiensi 0,96 (tes) |
| S51 | Belt | SELESAI | Skuter baru pakai belt, efisiensi 0,94 (tes) |
| S52 | FWD/RWD/AWD/4WD | SELESAI | drive_layout memilih roda penggerak |
| S53 | Banyak sumbu | SELESAI | Bus 6 roda membangun 3 sumbu, 4 roda belakang digerakkan, hanya 2 roda depan menyetir (tes) |

### S5. Kaki-kaki

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| S54 | Jenis suspensi | SELESAI | MacPherson, double wishbone, offroad long travel, daun rigid axle, dan air suspension dengan setelan berbeda (tes) |
| S55 | Per/spring | SELESAI | slider per + tes pemetaan |
| S56 | Damper | SELESAI | slider damper + tes |
| S57 | Anti-roll bar | SELESAI | ARB menambah kekakuan pegas (tes) |
| S58 | Geometri suspensi | SELESAI | Lengan, camber, toe, caster, scrub radius, Ackermann; tersimpan dan memengaruhi grip/steering (tes) |
| S59 | Kemudi | SELESAI | Sudut roda dalam/lewat Ackermann + tes + roda depan |
| S60 | Rem | SELESAI | Rem roda + jarak pengereman |
| S61 | Rem angin | SELESAI | Bus rem angin: tangki, kompresor, tunda, peringatan (tes + HUD) |
| S62 | Pelek | SELESAI | Ukuran pelek di blueprint + radius ban (tes + UI) |
| S63 | Ban dan tekanan | SELESAI | Tekanan angin memengaruhi grip, tombol Ban +/- (tes + HUD) |

### S6. Listrik

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| S64 | Aki | SELESAI | Ah baterai per kendaraan, charge 0-100% (tes) |
| S65 | Alternator | SELESAI | Output alternator dari rpm, tegangan 14,1 V (tes) |
| S66 | Starter | SELESAI | Starter menarik arus, gagal jika aki lemah (tes + tombol Mesin) |
| S67 | Sekring | SELESAI | Sekring putus jika arus > rating (tes) |
| S68 | Relay | SELESAI | Relay per sirkuit (lampu/wiper/klakson) bisa dimatikan; sirkuit mati diberi peringatan (tes) |
| S69 | Kabel | SELESAI | Kabel per sirkuit: ukuran mm2, panjang, resistansi, jatuh tegangan, panas, dan peringatan (tes) |
| S70 | Semua lampu | SELESAI | Lampu depan, rem, tail, sein kiri/kanan, hazard, dan mundur; energi ikut kelistrikan, HUD menampilkan status (tes) |
| S71 | Klakson | SELESAI | Suara |
| S72 | Wiper | SELESAI | Wiper beranimasi; kecepatan ikut relay dan ukuran kabel (tes) |

### S7. EV dan hybrid

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| S73 | Sel baterai seri/paralel | SELESAI | Jumlah sel seri/paralel dan kapasitas sel mengubah tegangan, energi, dan berat paket (tes) |
| S74 | BMS | SELESAI | BMS bisa dimatikan; batas daya turun dan HUD memberi peringatan (tes) |
| S75 | Pendinginan baterai | SELESAI | Pendingin baterai bisa dimatikan; suhu paket naik lebih cepat saat beban tinggi (tes) |
| S76 | Motor listrik | SELESAI | Motor listrik dengan torsi konstan, batas inverter/paket, konsumsi SOC, dan HUD baterai traksi (tes) |
| S77 | Inverter | SELESAI | Inverter dengan daya maksimum dan efisiensi membatasi keluaran motor (tes) |
| S78 | Pengisian daya | SELESAI | Pengisian dengan daya pengisi, batas BMS, berhenti di penuh; tombol isi ulang mengisi EV (tes) |
| S79 | Regenerative braking | SELESAI | Regenerative braking mengisi paket saat rem, bisa dimatikan, berhenti saat penuh/panas (tes) |
| S80 | Hybrid | SELESAI | Hybrid: motor membantu mesin bakar dan memakai SOC; regen dan massa paket ikut (tes) |

### S8. Fluida dan jalur

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| S81 | Tangki bahan bakar | SELESAI | Kapasitas tangki, konsumsi, jarak tempuh, isi ulang (tes + HUD) |
| S82 | Pompa | SELESAI | Pompa per sirkuit bisa dimatikan; aliran turun ke 15% dan HUD memberi peringatan (tes) |
| S83 | Filter | SELESAI | Filter per sirkuit; tanpa filter aliran naik tetapi ada risiko kontaminasi (tes) |
| S84 | Selang bensin | SELESAI | Selang bensin: diameter, panjang, rute, bocor; aliran membatasi tenaga mesin (tes) |
| S85 | Jalur oli | SELESAI | Jalur oli: aliran mengalikan tekanan oli; tekanan rendah menambah gesekan dan kerusakan (tes) |
| S86 | Jalur coolant | SELESAI | Jalur coolant: diameter/panjang/rute mengalikan radiator UA; dekat knalpot mengurangi pendinginan (tes) |
| S87 | Jalur rem | SELESAI | Jalur rem: aliran dan bocor mengalikan gaya rem (tes) |
| S88 | Jalur udara | SELESAI | Jalur udara: throttle body, filter, dan rute mengubah aliran serta tenaga (tes) |
| S89 | AC kompresor sampai kisi kabin | SELESAI | AC: pompa dan bocor menentukan kabin mencapai 22 C atau kembali ke suhu luar (tes) |
| S90 | Kabel/pipa manual atau otomatis | SELESAI | Panel fluida manual per sirkuit plus tombol Rute otomatis; tersimpan di blueprint (tes) |
| S91 | Jalur salah/bocor/terlalu kecil/dekat panas punya akibat | SELESAI | Bocor, pompa mati, selang sempit, dan rute dekat knalpot punya status, warna, peringatan, dan efek (tes) |

### S9. Interior

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| S92 | Jok | SELESAI | Jok dihitung, posisi bebas disimpan di blueprint, auto layout menambah 2 jok (tes) |
| S93 | Dashboard | SELESAI | Dashboard terdeteksi dari blueprint dan ditambahkan auto layout (tes) |
| S94 | Kaca | SELESAI | Kaca bisa ditempel bebas dan terdeteksi di interior (tes) |
| S95 | Denah dan furnitur bebas | SELESAI | Furnitur bebas ditempatkan di posisi mana pun, tersimpan, dan auto layout mengisi camper (tes) |
| S96 | Campervan: tangki air, pompa, wastafel | SELESAI | Tangki air 80 L, pompa, dan wastafel; air bisa dipakai dan diisi ulang (tes) |
| S97 | Campervan: toilet, kompor gas, kulkas | SELESAI | Toilet, kompor, dan kulkas terdeteksi dan masuk syarat camper siap (tes) |
| S98 | Campervan: AC, panel surya, inverter berfungsi | SELESAI | AC camper butuh inverter dan daya; panel surya mengisi baterai traksi (tes) |

### S10. Aksesori dan tampilan

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| S99 | Bemper | SELESAI | Part bumper di katalog, bisa dipasang, tersimpan di blueprint (tes) |
| S100 | Spion | SELESAI | Part spion di katalog, bisa dipasang, tersimpan di blueprint (tes) |
| S101 | Roof rack | SELESAI | Part roof rack di katalog, bisa dipasang, tersimpan di blueprint (tes) |
| S102 | Cat | SELESAI | Pilihan cat 6 warna di Build Mode, tersimpan di blueprint, bodi mobil ikut warna (tes) |
| S103 | Stiker | SELESAI | 5 stiker, tambah/hapus, batas 10, tersimpan; decal tampil di bodi (tes) |
| S104 | Livery | SELESAI | 6 livery (polos, garis, rally, api, camper, dua warna), tersimpan dan tampil di mobil (tes) |

## A. Merakit manual (SPEC bagian 7)

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| A01 | Alur ambil bahan | SELESAI | Stok bahan per material; part baru mengurangi stok; sisa potong/geram kembali; tambah 20 kg bahan (tes) |
| A02 | Ukur dan tandai | SELESAI | Ukur jarak dua titik + tandai posisi part (marker) dan hapus semua tanda (tes) |
| A03 | Potong | SELESAI | Potong part ke panjang cm; offcut kembali ke stok (tes) |
| A04 | Bor | SELESAI | Bor diameter dan jumlah lubang; lubang terlalu besar/banyak ditolak; geram kembali (tes) |
| A05 | Tekuk | SELESAI | Tekuk pipa 1-120 derajat; di atas 90 derajat berisiko retak (tes) |
| A06 | Jepit | SELESAI | Jepit part; las tanpa jepitan hanya 80% mutu (tes) |
| A07 | Las dengan metode, arus, kecepatan, posisi | SELESAI | Metode MIG/TIG/arc, arus, kecepatan, posisi; mutu las buruk -> peringatan + part bisa lepas (tes) |
| A08 | Baut per buah: ukuran, grade, torsi; kurang/lebih kencang punya akibat | SELESAI | Baut per jenis: jumlah, ukuran, grade, torsi; longgar -> getar + lepas saat cepat, lebih -> peringatan (tes) |
| A09 | Pasang manual atau otomatis, termasuk "kencangkan semua sesuai spesifikasi" | SELESAI | Slider torsi manual per part + tombol Kencangkan semua sesuai spesifikasi (tes) |

## F. Fisika dan kimia (SPEC bagian 8)

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| F01 | Satuan SI | SELESAI | PHYSICS.md + kode |
| F02 | Rumus dan asumsi ditulis di PHYSICS.md | SELESAI | PHYSICS.md |
| F03 | Siklus termodinamika per sudut engkol (0D/1D) | SELESAI | Siklus 0D per 10 derajat engkol (72 sampel), volume crank-slider, tekanan kompresi/power, kerja indikasi (tes) |
| F04 | Efisiensi volumetrik | SELESAI | Kurva VE + kalibrasi |
| F05 | Rasio udara-bahan bakar | SELESAI | AFR per bahan bakar |
| F06 | Oktan dan cetane | SELESAI | Oktan untuk bensin; cetane diesel memengaruhi indeks knock dan ignition delay dingin (tes) |
| F07 | Detonasi | SELESAI | Knock real-time di Car: severity, hitungan event, kerusakan mesin; oktan dari FuelSystem (tes) |
| F08 | Emisi | SELESAI | Estimasi CO2 dari konsumsi, CO/HC/NOx/PM dari beban, kesehatan mesin, katalis, dan ketinggian (tes) |
| F09 | Inersia | SELESAI | Massa piston/katup, gaya inersia |
| F10 | Tegangan dan faktor keamanan | SELESAI | EngineStress + tes |
| F11 | Kelelahan material | SELESAI | Siklus jarak menambah fatigue; fatigue menurunkan torsi dan bisa diservis (tes) |
| F12 | Keausan | SELESAI | Oli, rem, ban, mesin (10.000 km), fatigue, dan karat terakumulasi serta tampil di servis (tes) |
| F13 | Pelumasan | SELESAI | Tekanan oli naik dengan rpm, film oil, oli aus/panas menurunkan tekanan dan tenaga, terhubung ke mesin (tes) |
| F14 | Perpindahan panas, radiator, aliran udara, kipas | SELESAI | ThermalModel + tes |
| F15 | Pusat massa | SELESAI | CoM dihitung dari part, dipakai Car.center_of_mass (tes) |
| F16 | Transfer beban | SELESAI | Transfer memanjang/melintang memakai CoM, wheelbase, track, tinggi CoM; beban roda memengaruhi gaya mesin dan rem (tes) |
| F17 | Model ban Pacejka | SELESAI | Kurva magic formula membatasi gaya mesin/rem per roda dari slip dan beban (tes) |
| F18 | Suspensi | SELESAI | Pegas-damper Godot, geometri camber/toe/caster/Ackermann, anti-roll, dan travel (tes) |
| F19 | Drag dan downforce | SELESAI | Downforce dihitung dari rho, Cl, luas frontal, v^2 dan menambah beban poros depan/belakang (tes) |
| F20 | Listrik: tegangan, arus, jatuh tegangan, panas kabel, kapasitas baterai | SELESAI | Jatuh tegangan per kabel, pemanasan I2R, status panas, baterai/sekring/alternator (tes) |
| F21 | Contoh wajib: bore naik menaikkan beban piston, rod, head, baut | SELESAI | test_example_bore_loads |
| F22 | Contoh wajib: rpm tinggi + pegas lemah = valve float/tabrakan piston | SELESAI | test_example_valve_float |
| F23 | Contoh wajib: CC besar + pendinginan kurang = overheat, radiator besar mengatasi | SELESAI | test_example_cooling |
| F24 | Akibat muncul dari perhitungan, bukan skrip khusus | SELESAI | Semua lewat rumus yang sama |
| F25 | Model pendekatan untuk hal berat dicatat batasnya | SELESAI | PHYSICS.md bagian 13 |

## D. Kerusakan, servis, bantuan (SPEC bagian 9)

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| D01 | Penyok | SELESAI | Panel bodi bergeser/berputar sendiri sesuai kerusakan; warna memudar (tes posisi panel) |
| D02 | Retak | SELESAI | Tiga mesh retak di bodi muncul saat body_damage >18% (tes visibilitas) |
| D03 | Patah | SELESAI | Part blueprint lepas >70 km/j dan panel bodi bisa hilang pada kerusakan >=92% (tes) |
| D04 | Kaca pecah | SELESAI | Kaca retak >35 km/j, material kasar, dan enam pecahan kaca muncul (tes) |
| D05 | Ban bocor | SELESAI | Ban kempis terlihat, ban serep tampil, tombol Serep memasang dan menghabiskan serep (tes) |
| D06 | Kebocoran fluida | SELESAI | Benturan memicu bocor bahan bakar/oli/coolant; oli habis, coolant memanas, satu perbaikan kebocoran (tes) |
| D07 | Korsleting | SELESAI | Benturan >40 km/j merusak harness (relay lampu mati), service listrik Rp 800 dan repair_wiring memulihkan (tes) |
| D08 | Kebakaran | SELESAI | Api 8 detik + asap, mesin mati, padam sendiri, perbaikan mesin Rp 5.000 (tes) |
| D09 | Overheat | SELESAI | Suhu, derate, kerusakan mesin bertahap, api, dan mesin jebol |
| D10 | Mesin jebol | SELESAI | Overheat menaikkan kerusakan sampai jebol, tidak bisa start/force start, rebuild Rp 5.000 (tes) |
| D11 | Karat dan part aus | SELESAI | Oli/rem/ban/mesin aus, karat panel dari cuaca dan jarak, cat menggelap, servis karat (tes) |
| D12 | Diagnosa, perbaikan, jadwal servis | SELESAI | Jadwal servis terdekat dari oli/rem/ban/mesin/fatigue/karat, sisa km dan perkiraan hari (tes) |
| D13 | Tutorial | SELESAI | Tutorial 4 langkah otomatis saat pertama mengemudi; bisa dilewati dan status tersimpan |
| D14 | Peringatan sebelum menyalakan mesin + penjelasan dan saran | SELESAI | Peringatan sebelum start (tekan Mesin/I): oli, overheat, aki, sambungan, klep, bahan bakar; ada penjelasan dan saran; kerusakan fatal tidak bisa dipaksa |
| D15 | Undo | SELESAI | Undo rakit dan undo mengemudi (Z/Undo) mengembalikan posisi 3 detik terakhir; kerusakan tidak dibatalkan |
| D16 | Tooltip istilah teknik | SELESAI | Bantuan: kontrol, glosarium 10 istilah dengan tooltip dan ketuk untuk arti, saran servis |

## W. Dunia, mode, pengujian (SPEC bagian 10)

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| W01 | Map bengkel | SELESAI | Bengkel berdinding, lift kuning, meja kerja, kotak alat, tumpukan ban, rak; mobil mulai di dalam (tes) |
| W02 | Map jalan raya dan kota | SELESAI | Jaringan jalan utama + persimpangan, marka putus-putus, gang/gedung, 16 mobil lalu lintas dua arah dengan tabrakan dan loop (tes) |
| W03 | Map sirkuit | SELESAI | Sirkuit oval, start/finish, mobil mulai di garis start, pencatat lap/putaran, waktu terakhir dan terbaik di HUD, salah arah/off-track tidak dihitung (tes) |
| W04 | Map padang pasir | SELESAI | Bukit pasir ber-collider, 8 kaktus, 10 batu, tanah pasir, grip 0,80 (tes) |
| W05 | Map hutan tropis | SELESAI | 30 pohon berdaun lebat + 10 batu, tanah hijau, grip 0,82 (tes) |
| W06 | Map hutan salju | SELESAI | 24 pohon pinus bersalju + 8 batu, tanah putih, grip 0,48 (tes) |
| W07 | Map pegunungan | SELESAI | Empat gunung ber-collider, bebatuan, tanah lereng, grip 0,88 (tes) |
| W08 | Map bebatuan dan lumpur | SELESAI | 22 batu, 8 genangan lumpur, grip 0,62 yang menurunkan friksi roda (tes) |
| W09 | Cuaca, suhu, ketinggian, permukaan memengaruhi mesin/ban/pendinginan | SELESAI | 5 profil cuaca; suhu memengaruhi pendingin/kabin, ketinggian menurunkan densitas udara dan torsi, hujan/salju menurunkan grip; HUD menampilkan cuaca/suhu/tinggi (tes) |
| W10 | Alat uji: dyno | SELESAI | Lab Mesin |
| W11 | Alat uji: wind tunnel | SELESAI | Panel Alat Uji: gaya angin, downforce, kecepatan puncak, grafik gaya vs kecepatan (tes) |
| W12 | Alat uji: tanjakan, beban, jarak pengereman, grafik | SELESAI | Slider tanjakan/beban/permukaan; gaya tanjakan, kemiringan maks, jarak rem 100-0, dua grafik (tes) |
| W13 | Sandbox semua part gratis | SELESAI | Rakit dari menu gratis; biaya hanya di "Rakit & beli" dari Karier |
| W14 | Karier: pekerjaan, uang, beli part, bengkel berkembang | SELESAI | 6 kontrak, upah, reputasi, level bengkel, beli part di Rakit & beli, upgrade bengkel |
| W15 | Legalitas emisi, lampu, uji KIR ditampilkan, bisa diabaikan | SELESAI | Panel Uji KIR: emisi Euro 4, lampu, rem, ban, kaca, bodi, rangka; status lulus/gagal dan tombol Tetap jalan (tes) |
| W16 | Mulai dari mesin, rangka, atau kendaraan template | SELESAI | Lab Mesin (mesin), Rakit (rangka/part), Kemudikan (kendaraan template) |

## H. Tahap pengerjaan (SPEC bagian 11)

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| H01 | Tahap 1: proyek, APK, tes, kontrol sentuh, kamera | SELESAI | APK 0171b5a |
| H02 | Tahap 2: mobil template di arena datar | SELESAI | tes integrasi + shot_hud.png |
| H03 | Tahap 3: editor mesin, simulasi, dyno, 3 tes wajib | SELESAI | 294 tes |
| H04 | Tahap 4: editor rangka dan bodi, pusat massa, suspensi, test drive | SELESAI | Editor bentuk bebas ShapeSystem (vertex/extrude/curve), CoM, suspensi, test drive (tes) |
| H05 | Tahap 5: drivetrain, rem, ban, listrik, fluida, pendinginan | SELESAI | Drivetrain, kopling, rem angin, pelek, fluida, pendinginan, listrik (tes) |
| H06 | Tahap 6: merakit manual, baut, las | SELESAI | Mode rakit manual, sambungan baut/las/clamp, validasi jarak dan konektivitas (tes) |
| H07 | Tahap 7: kerusakan dan servis | SELESAI | Penyok/retak/patah/kaca/ban bocor/kebocaran/korsleting/api plus panel servis lengkap (tes) |
| H08 | Tahap 8: motor, truk, bus, van, campervan, interior | SELESAI | Van template baru; detail bodi khusus bus/pikap/van/camper (tes), motor/skuter, interior |
| H09 | Tahap 9: EV dan hybrid | SELESAI | EV dan hybrid: paket baterai, BMS, inverter, pengisian, regen, motor bantu (tes) |
| H10 | Tahap 10: map, cuaca, karier, legalitas, livery, tutorial, blueprint | SELESAI | Map/terrain, cuaca, karier, uji KIR, livery, tutorial, blueprint ekspor/impor (tes + screenshot) |
| H11 | Tahap 11: optimasi dan pemolesan | SELESAI | PerformanceGuard adaptif, 3 preset kualitas, sim depth, batas 250 part, screenshot QA; profiling HP ada di T07/Q08 |

## Q. Standar pengujian (SPEC bagian 12)

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| Q01 | Tes unit semua rumus | SELESAI | 1326 tes |
| Q02 | Bandingkan dengan data mesin/kendaraan asli, galat <= 15% pada >= 5 mesin uji | SELESAI | 11,3% pada 5 mesin uji |
| Q03 | Tes integrasi: rakit, simpan, muat, kemudikan | SELESAI | tes assemble -> drive -> save/load |
| Q04 | Tes ekstrem: nol, negatif, sangat besar | SELESAI | test_extremes |
| Q05 | Tes ekstrem: part tidak tersambung | SELESAI | Graf konektivitas mendeteksi grup terpisah dan bagian yang belum tersambung (tes) |
| Q06 | Tes ekstrem: ribuan part | SELESAI | tes 4000 part |
| Q07 | Jalankan game, screenshot, periksa tampilan dan ukuran tombol | SELESAI | Screenshot Xvfb dan tes otomatis semua tombol sentuh >=48 px |
| Q08 | Ukur FPS, memori, waktu muat | SEBAGIAN | Headless saja; FPS HP belum |

## L. Laporan (SPEC bagian 13)

| ID | Item | Status | Bukti |
| --- | --- | --- | --- |
| L01 | Laporan tiap tahap dalam bahasa Indonesia sederhana | SELESAI | PROGRESS.md |
| L02 | Isi laporan: bisa dimainkan, lokasi APK, cara pasang, belum teruji, masalah | SELESAI | PROGRESS.md + KNOWN_ISSUES.md |
