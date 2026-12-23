# PHYSICS.md

Semua perhitungan memakai satuan SI (meter, kilogram, sekon, newton, watt, kelvin).
Model ini adalah model 0D (satu titik kontrol per silinder) yang dijalankan per
langkah waktu tetap 1/60 s. Rumus di bawah ini adalah sumber kebenaran; kode di
`scripts/sim/` harus mengikuti dokumen ini.

## 1. Geometri mesin

- Volume langkah satu silinder: `Vd1 = pi/4 * bore^2 * stroke`
- Volume langkah total: `Vd = Vd1 * jumlah_silinder`
- Rasio kompresi `CR` dipakai langsung dari data part.
- Rotary boleh memakai `displacement_cc` langsung, karena bore/stroke rotor
  tidak sama dengan mesin torak.
- Siklus: 4 langkah memakai pembagi 120, 2 langkah dan rotary memakai 60.
  Faktor pembilasan 0,72 (2 langkah) dan 0,85 (rotary) mengurangi VE.

## 2. Aliran udara dan efisiensi volumetrik

Efisiensi volumetrik memakai kurva lonceng yang dipuncakkan oleh panjang intake
dan durasi cam:

- `rpm_puncak = 5.3 * 343 / panjang_intake * (durasi / 230)`
- `lebar = 0.55 * rpm_puncak + 2800 + 12 * (durasi - 200)`
- `bentuk = max(0.25, 1 - ((rpm - rpm_puncak)/lebar)^2)`
- `VE_maks = 0.9321 + 0.005*(lift - 8) + 0.00172*(durasi - 200)`
- Koreksi aliran:
  `skala_klep = sqrt((jumlah_klep * d_klep^2) / (2 * (0.45*bore)^2))`,
  `skala_port = sqrt(port_cfm / 200)`, `skala_cam` 0,94/1,00/1,10 untuk
  economy/street/race, dan `skala_buang = exp(-backpressure * 0.15)`
- `VE = clamp(VE_maks * bentuk * skala_ve * pembilasan * skala_klep *
  skala_port * skala_cam * skala_buang, 0.25, 1.40)`
- Backpressure knalpot (bar): `0.06 + 0.03*(45/d)^2*aliran*panjang/0.8`,
  dinormalisasi ke ukuran bawaan 45 mm dan dibatasi -0,08 sampai 2,0 bar.
- Turbo: `boost = boost_kurva(rpm) * skala_ukuran` (small 0,72, medium 1,0,
  large 1,35).
- Supercharger: `boost = boost_maks * (0,25 + 0,75*(rpm-800)/(redline-800))`,
  tanpa lag.
- Intake: `skala_intake = sqrt(throttle_body / (0,8*bore)) * filter`, dengan
  filter stock 1,0, sport 1,03, race 1,06.
- Sistem bahan bakar: karburator 0,96 tenaga dan 1,08 konsumsi; injeksi direct
  1,04 tenaga dan 0,97 konsumsi; injeksi port 1,00.
- Pengapian: `waktu_optimal = 20 + 6*(rpm/redline) + 4*boost` derajat.
  `eta_pengapian = 1 - |waktu-waktu_optimal|/35 * 0,35`, dibatasi 0,70-1,02.
  Kelebihan saju 0,15 per derajat menambah indeks knock.
- ECU: stock 1,00; sport 1,02 tenaga dan rev limit 1,05; race 1,04 tenaga dan
  rev limit 1,10.
- Oli: `p_oli = tekanan_pompa * (0,35 + 0,65*(rpm/redline)) * faktor_viskositas`
  (0W20 0,80; 5W30 1,0; 10W40 1,18; 15W50 1,38).
  Di bawah 1,5 bar gesekan naik 1,25x; di bawah 0,8 bar 1,60x.
- Getaran layout: single 0,85; inline 0,25; V90 0,30; V menyimpang 0,55;
  boxer 0,15; rotary 0,20; dikali `(rpm/redline)^2`.

Massa jenis udara masuk:

- Tanpa turbo: `p_man = p_lingkungan`, `T_man = T_lingkungan + 15 K`
- Turbo: `PR = 1 + boost`, `T_keluar = T_lingkungan * (1 + (PR^0.2857 - 1)/0.72)`,
  lalu didinginkan intercooler 70 %: `T_man = T_keluar - 0.70*(T_keluar - T_lingkungan)`
- `rho = p_man / (R_udara * T_man)`, `R_udara = 287.05 J/(kg K)`

Laju massa udara (4 langkah): `mdot_udara = VE * rho * Vd * rpm / 120`
Untuk 2 langkah rumusnya berbeda; mesin 2 langkah belum diimplementasikan.

## 3. Bahan bakar dan energi

- AFR stoikiometri: bensin 14.7, diesel 14.5, E85 9.8
- AFR tenaga penuh: bensin 12.8, diesel 25.0, E85 8.5
- AFR aktual = interpolasi linear menurut posisi gas.
- `mdot_bb = mdot_udara / AFR`
- `Q = mdot_bb * LHV` (bensin 43.5 MJ/kg, diesel 42.7 MJ/kg, E85 29.2 MJ/kg)

Efisiensi indikasi:

- Otto: `eta_siklus = 1 - 1/CR^(gamma-1)`, `gamma = 1.32`
- Diesel: `rc = 1.8 + 0.35*CR/17`,
  `eta_siklus = 1 - (1/CR^(gamma-1)) * (rc^gamma - 1)/(gamma*(rc-1))`
- `eta_indikasi = eta_siklus * eta_pembakaran * 0.70`
  dengan `eta_pembakaran` 0.96 (bensin) atau 0.98 (diesel).
  Faktor 0.70 adalah faktor kehilangan panas hasil kalibrasi (lihat bagian 8).

## 4. Rugi mekanis dan keluaran

- Tekanan gesek rata-rata (FMEP, bar):
  `FMEP = 0.35 + 0.05*Sp + 0.001*Sp^2`, diesel dikali 1.15,
  dengan kecepatan piston rata-rata `Sp = 2*stroke*rpm/60` (m/s)
- Tekanan pompa (PMEP, bar): bensin `0.10 + 0.0042*(rpm/1000)^2`, diesel `0.10`,
  ditambah backpressure knalpot.
- `P_gesek = FMEP * Vd * rpm/120`, `P_pompa = PMEP * Vd * rpm/120`
- `P_indikasi = mdot_bb * LHV * eta_indikasi`
- `P_rem = P_indikasi - P_gesek - P_pompa`
- `Torsi = P_rem / omega`, `omega = rpm*2*pi/60`
- `BMEP = 4*pi*Torsi/Vd`

Batas putaran memotong bahan bakar (rev limiter) di `redline_rpm`.

## 5. Tekanan silinder dan beban mekanis

- `p_kompresi = p_man * CR^gamma` (bar)
- `p_max = p_kompresi * faktor_pembakaran * (0.55 + 0.45*gas)`
  dengan faktor 2.20 (bensin) atau 1.55 (diesel)
- Gaya gas piston: `F_gas = p_max * 1e5 * pi/4 * bore^2`
- Gaya inersia: `F_inersia = m_timbal_balik * omega^2 * (stroke/2) * (1 + 1/1.6)`
  dengan `m_timbal_balik = m_piston * (1 + 0.5*0.55*faktor_massa_batang)`.
- Massa piston: `0.45*(bore/86mm)^3 * faktor_material`; cast 1,0,
  hypereutectic 0,94, forged 0,82. Batas putaran piston memakai faktor 0,92 /
  1,02 / 1,14.
- Kekuatan batang: cast 450 MPa, forged 620 MPa, titanium 900 MPa.
- Gaya batang torak: `F_rod = 1.08*F_gas + 0.35*F_inersia`
- Beban baut kepala silinder: `F_baut = 1.25*F_gas / 4`
- Faktor keamanan: `SF = tegangan_luluh * luas / beban`
  (batang 620 MPa, baut kelas 10.9 640 MPa, luas baut M12 84.3 mm^2)

## 6. Klep dan valve float

Profil angkat klep: `L(t) = L_max * sin^2(pi * theta / durasi)`.
Percepatan puncak: `a = 2 * L_max * (pi/durasi_rad)^2 * omega_cam^2`.

Pegas harus menahan gaya `F_pegas = F_terpasang + k*L_max`.
Klep mulai mengambang saat `m_katup * a > F_pegas`:

- `omega_cam = sqrt((F_terpasang + k*L_max) / (m_katup * 2*L_max*(pi/durasi_rad)^2))`
- `rpm_float = omega_cam * 60 / pi`

Jika `rpm_float < redline`, klep mengambang. Jika jarak klep-piston lebih kecil
dari `L_max*(0.10 + 0.25*kelebihan_putaran)`, risiko klep menabrak piston
dinyatakan benar.

## 7. Termal

- Panas ke cairan pendingin: `Q_cool = 0.28 * Q_bahan_bakar`
- Raditor: `Q_keluar = UA * faktor_udara * bukaan_termostat * (T_coolant - T_lingkungan)`
- `faktor_udara = clamp(0.35 + kecepatan/25, 0.35, 1.7)`; kipas menaikkan ke 0.6
  saat kendaraan hampir diam.
- `dT/dt = (Q_cool - Q_keluar) / (m_coolant * 4180)`
- Ambang: 98 C panas, 108 C overheat, 118 C rusak.
- Di atas 105 C torsi dikurangi (derate) 3 % per derajat, maksimum 50 %.

## 8. Kalibrasi

Konstanta global di atas dikalibrasi dengan `tools/calibrate_engine_model.py`
(least squares) pada lima mesin latih, lalu diuji pada lima mesin yang tidak
dipakai menyetel. Hasil terbaru:

```
eta_ht=0.7000 f0=0.3500 f1=0.0500 f2=0.00100 p0=0.100 p1=0.0042
ve_base=0.9321 lift_k=0.0050 dur_k=0.00172

LATIH (maks galat 8.7%)
Honda K20A        P 145.9/147.0 kW (-0.7%)  T 197.7/193.0 Nm (+2.5%)
Toyota 1NZ-FE     P  74.6/ 80.0 kW (-6.7%)  T 138.8/141.0 Nm (-1.6%)
VW EA888 1.8 TSI  P 124.0/118.0 kW (+5.1%)  T 253.5/250.0 Nm (+1.4%)
Cummins 6BT       P 119.0/119.0 kW (+0.0%)  T 554.5/542.0 Nm (+2.3%)
Yamaha YZF-R6     P  91.4/ 87.0 kW (+5.1%)  T  60.0/ 65.7 Nm (-8.7%)

UJI (tidak dipakai menyetel, maks galat 11.3%, target <= 15%)
BMW S54B32        P 223.5/252.0 kW (-11.3%) T 332.2/365.0 Nm  (-9.0%)
Toyota 2JZ-GTE    P 250.5/239.0 kW (+4.8%)  T 484.2/435.0 Nm (+11.3%)
Subaru EJ257      P 229.1/224.0 kW (+2.3%)  T 427.8/392.0 Nm  (+9.1%)
Toyota 2KD-FTV    P  67.8/ 75.0 kW (-9.6%)  T 264.4/260.0 Nm  (+1.7%)
Ford Coyote 5.0   P 327.2/324.0 kW (+1.0%)  T 496.8/542.0 Nm  (-8.3%)
```

Catatan kejujuran: angka acuan diambil dari spesifikasi pabrikan yang umum
dikutip. Pengecekan silang ke sumber kedua belum bisa dilakukan pada sesi ini
karena akses pencarian web habis (lihat `CREDITS.md`).

## 9. Kendaraan

- Tahanan: `F_tahan = 0.5*rho_udara*Cd*A*v^2 + 0.012*m*g`
- Gaya dorong di roda: `F = Torsi_mesin * rasio_total * efisiensi / radius_roda`
- Batas traksi: `F_traksi = grip * m * g * 0.55`
- Kecepatan maksimum: kecepatan tertinggi saat gaya dorong masih lebih besar
  dari tahanan.
- Percepatan: integrasi Euler `dv = (F - F_tahan)/m * dt`, `dt = 0.02 s`.
- Jarak pengereman: `v^2 / (2*grip*g)`.

## 11. Part rakitan: massa, kekuatan, pusat massa (tahap 4)

Semua part rakitan memakai geometri parametrik (bukan mesh bebas). Volume:

- Pipa bulat: `V = pi/4 * (d^2 - (d-2t)^2) * L`
- Pipa kotak: `V = (w*h - (w-2t)*(h-2t)) * L`
- Plat: `V = L * w * t`
- Cangkang (tangki, dudukan): `V = 2*(L*w + L*h + w*h) * t`
- Balok pejal: `V = L * w * h`

Massa `m = rho * V`, dengan `rho` dari `data/parts/materials.json` (baja 7850,
aluminium 2700, carbon 1600, fiberglass 1900, plastik 1040, busa 60, kaca 2500,
kayu 680 kg/m3). Biaya `= m * cost_per_kg`.

Kekuatan lentur memakai modulus penampang `Z`:

- Pipa bulat: `Z = pi*(d^4 - di^4) / (64 * d/2)`
- Pipa kotak: `Z = (w*h^2 - wi*hi^2) / (6*h)`
- Plat: `Z = w * t^2 / 6`
- Balok/cangkang: `Z = w * h^2 / 6`

Momen patah `M = sigma_yield * Z`. Nilai ini yang dibandingkan dengan beban
mesin dan beban jalan; belum ada faktor kelelahan (lihat batas model).

Pusat massa:

```text
r_com = sum(m_i * r_i) / sum(m_i)
```

Entri massa yang dipakai mobil: rangka (preset, di `y = 0,45 m`), mesin (di
`(0; 0,35; -1,1)`), sisa massa curb kendaraan (di `(0; 0,6; 0,15)`), dan setiap
part rakitan di titik tengahnya. Nilai `r_com` dikurangi 0,45 m lalu dibatasi
ke `x [-0,9; 0,9]`, `y [-0,55; 0,85]`, `z [-2,0; 2,0]` supaya fisika Jolt tetap
stabil. `Car.mass` = massa curb + (massa rangka preset - massa rangka stok) +
massa semua part.

Pemetaan suspensi ke Godot dikalibrasi supaya nilai bawaan tidak berubah:

- `suspension_stiffness = 0,91 * spring_rate_N_per_mm` (35 N/mm -> 32)
- `damping_compression = 0,024 * damper_Ns_per_mm` (100 -> 2,4)
- `wheel_rest_length = ride_height_m` (jarak tanah)
- `suspension_travel` dari preset (0,16-0,34 m)

Batas: anti-roll bar hanya tersimpan di blueprint, belum mengubah redaman
roll; geometri suspensi (camber, caster, bump steer) belum dimodelkan; ban
memakai friksi Godot, bukan Pacejka.

## 12. Bahan bakar, kopling, ban, transfer case (tahap 5)

Tangki:

- Kapasitas = `fuel_capacity_l` kendaraan + `capacity_l` setiap part tangki.
- Konsumsi memakai aliran massa mesin: `V = m_dot * dt / 0.745` (bensin 0,745
  kg/L).
- Sisa bahan bakar tidak bisa negatif. Jika tangki kosong, torsi mesin menjadi 0.
- Jarak tempuh = `sisa_l / konsumsi_L_per_100km * 100`. Konsumsi memakai angka
  kendaraan sampai jarak tempuh 300 m, lalu memakai angka terukur.

Kopling:

```text
kapasitas = kapasitas_dasar * (1 - 0,6 * keausan) * clamp(1 - 0,2 * pedal, 0,75, 1)
torsi_kirim = min(|torsi_mesin|, kapasitas) * tanda(torsi)
keausan += slip * dt * 0,002, slip = (|torsi| - kapasitas) / kapasitas
```

Kalau pedal kopling > 0,85, torsi yang dikirim 0. Kopling yang sering slip
kehilangan kapasitas sampai 40% (keausan 1,0).

Ban:

```text
faktor_grip = clamp(1 - 0,4 * |tekanan - target| / target, 0,5, 1,05)
grip_roda = grip_kendaraan * 2 * faktor_grip
```

Tekanan di luar target mengurangi grip; tidak ada efek ke rolling resistance
atau keausan ban (lihat batas).

Transfer case:

- `transfer_low` di gearbox menandakan kendaraan punya reduksi rendah.
- Rasio total = `rasio_gigi * final_drive * (low_range ? transfer_low : 1)`.
- Tombol 4L hanya bekerja jika kendaraan punya transfer case.

## 13. Asumsi dan batas model

- Model 0D: tidak ada gelombang tekanan, tidak ada CFD, tidak ada detonasi
  waktu-nyata. Indeks detonasi hanya peringatan berbasis rasio kompresi, suhu
  intake, tekanan boost, dan oktan.
- Kurva boost adalah data turbo (dari spesifikasi/wastegate), bukan hasil
  simulasi kompresor.
- Rugi gesek memakai korelasi FMEP global, bukan per mesin.
- Ban memakai model gesek Godot (tanpa Pacejka penuh) dan suspensi pegas-damper
  sederhana.
- Panas raditor memakai satu nilai UA, belum memisahkan aliran udara dan air.
- Satuan sudut cam dalam derajat engkol.
- Mesin 2 langkah, rotary, dan hybrid belum punya model khusus.

## 14. Fluida dan jalur (tahap 7)

Setiap sirkuit punya pompa, filter, diameter, panjang, rute, dan status bocor.

- `aliran = (d/d_ideal)^1,6 * panjang * rute * filter * pompa * bocor`
- Faktor panjang: `1 - max(0, L-3)*0,03` (batas 0,70-1,0).
- Rute: pendek 1,0; panjang 0,88; dekat knalpot 0,94. Dekat knalpot
  menaikkan `faktor_panas` menjadi 1,30.
- Filter terpasang 1,0; tanpa filter 1,04 tetapi `risiko_kontaminasi = 1`.
- Pompa wajib yang mati mengalikan aliran 0,15. Bocor mengalikan 0,45.
- Diameter ideal: bahan bakar 8, oli 10, coolant 16, rem 6, udara 65, AC 12 mm.
- Efek: tenaga mesin `aliran_bahan_bakar^0,6 * aliran_udara^0,35`; tekanan oli
  dikali aliran oli; radiator UA dikali `aliran_coolant / faktor_panas`; gaya
  rem dikali aliran rem; AC mencapai 22 C bila pompa hidup dan tidak bocor.

## 15. Baterai, motor bantu, dan regen (tahap 8)

- Tegangan paket: `V = sel_seri * 3,7`. Energi: `E = V * sel_paralel * Ah / 1000`.
- Berat paket: `0,75 kg * sel_seri * sel_paralel`.
- Batas pelepasan: `3C * E`. Tanpa BMS dikali 0,65 dan faktor suhu 0,80.
  Suhu di atas 55 C menurunkan batas 3% per derajat sampai 0,25.
- Daya tersedia: `min(inverter_maks, batas_paket) * efisiensi_inverter`.
- Konsumsi: `SOC -= daya / (ef_inverter * ef_motor) * dt / 3600 / E`.
- Pengisian: `min(pengisi, 1C * E)`, turun 35% bila panas dan 50% bila dingin,
  berhenti di SOC 1,0.
- Regen: `min(rem * 60 kW * kecepatan/25, 0,6 * daya_tersedia) * 0,70`,
  berhenti bila SOC >= 0,98 atau baterai panas.
- Panas baterai: rugi daya + 2% keluaran, didinginkan
  `1500 W/K * aliran udara` bila pendingin hidup, `25 W/K` bila mati.
- Hybrid: torsi bantu `kW_bantu * 1000 / omega`, hanya bila SOC > 0,10.

## 16. Interior dan camper (tahap 9)

- Jok, dashboard, kaca, dan furnitur dihitung dari part blueprint. Posisi bebas
  disimpan sebagai `pos` per part.
- Tangki air: 80 L per unit. Pompa dan wastafel wajib agar air bisa dipakai.
- `use_water(liter)` mengurangi `water_level`; `refill_water()` mengisi penuh.
- Kebutuhan daya camper: kulkas 0,08 kW + AC 0,6 kW. Inverter 2 kW per unit.
- Sumber daya: surya 0,4 kW per panel, mesin hidup 1 kW, atau baterai traksi
  EV/hybrid. AC camper menyala bila sumber daya >= beban dan inverter cukup.
- Panel surya mengisi baterai traksi EV/hybrid atau aki 12 V saat berjalan.
- Camper siap bila ada tempat tidur, tangki+pompa+wastafel, toilet, kompor,
  dan kulkas.

## 17. Livery dan stiker
- Livery hanya mengubah tampilan: polos, garis, rally, api, camper, dua warna.
- Stiker maksimal 10, posisi y/z disimpan ternormalisasi -1..1 lalu diskalakan ke
  ukuran bodi. Stiker nomor memakai Label3D "7".
- Decal adalah plat tipis di permukaan bodi; tidak menambah massa atau gaya.
- Bila livery/stiker dipakai pada mobil rakitan, bodi berwarna tetap tampil agar
  decal punya permukaan.

## 18. Geometri suspensi
- Setelan: panjang lengan (0,2-0,7 m), camber (-4..4°), toe (-0,6..0,6°),
  caster (0..12°), scrub radius (0..0,12 m), dan Ackermann (0..100%).
- Camber -1° memberi grip tertinggi di aspal; semakin jauh dari -1°, grip turun.
- Lengan lebih pendek menambah camber gain dan cornering, tetapi bump steer naik.
- Toe-in menambah kestabilan dan drag; toe-out mengurangi kestabilan.
- Caster menambah self-centering dan feedback setir.
- Ackermann 0% membuat roda depan paralel; 100% memakai sudut Ackermann penuh.
- Scrub radius menambah feedback dan drag. Semua nilai disimpan di blueprint.

## 19. Bentuk bebas (vertex, ekstrusi, lengkung)
- Vertex: delapan titik kotak, tiap titik bisa diubah X/Y/Z. Massa memakai volume
  bounding box x faktor isi 0,62 dan densitas material.
- Ekstrusi: profil trapesium (lebar bawah, lebar atas dari taper, tinggi) ditarik
  sepanjang kedalaman. Faktor isi 0,80.
- Lengkung: profil elips dengan 4-32 segmen, ditarik sepanjang kedalaman. Faktor
  isi 0,70.
- Mesh dibuat dengan SurfaceTool dan normal datar; material double-sided agar
  bentuk non-konveks tetap terlihat.
- Massa, kekuatan, dan pusat massa part mengikuti ukuran mesh. Batas: belum ada
  tabrakan per bentuk dan belum ada UV.

## 20. Lampu kendaraan
- Lampu depan memakai 2 SpotLight3D dan mengikuti relay serta status kabel lampu.
- Lampu tail menyala 0,45 saat sakelar lampu hidup; rem/rem tangan menaikkan
  energi ke 1,8. Lampu rem tetap aman walau sakelar lampu mati.
- Sein kiri/kanan dan hazard memakai OmniLight3D amber dengan blink 0,45 detik.
- Lampu mundur menyala putih saat gigi -1. Semua lampu punya mesh emissive.

## 21. Diferensial dan banyak sumbu
- Tipe terbuka, LSD, dan terkunci dipilih di Rakit dan disimpan di blueprint.
- Bila putaran roda digerakkan berbeda, efisiensi traksi terbuka turun paling
  banyak, LSD setengahnya, terkunci tetap 1,0. Terkunci mendapat bonus traksi
  1,08 tetapi faktor belok 0,90.
- Jumlah roda 4/6/8 membentuk 2/3/4 sumbu. Sumbu tambahan berada di belakang
  dengan jarak `rear_axle_spacing_m` atau 45% wheelbase. Hanya sumbu depan
  menyetir; semua roda belakang digerakkan pada RWD.
- Motor 2 roda tetap dilaporkan sebagai 2 sumbu.

## 22. Sambungan pipa, profil, dan plat
- Sambungan punya dua id part, jenis (baut 4.200 Nm, las 9.000 Nm, jepit
  1.800 Nm), kualitas 0,1-1,0, dan kekuatan hasil kualitas.
- Jarak maksimum 2 m pada bidang X/Z; sambungan duplikat dan part hilang
  ditolak. Normalize membuang sambungan yatim dan duplikat.
- Sambungan disimpan di blueprint dan dihitung kekuatannya di mobil.

## 23. Cuaca, suhu, ketinggian, dan permukaan
- Profil: cerah (25 C, grip 1,0), hujan (17 C, grip 0,72), salju (-6 C,
  grip 0,42), kabut (9 C, grip 0,86), gurun (43 C, grip 0,88).
- Suhu lingkungan masuk ke ThermalModel dan kabin. Hujan/salju menaikkan
  kapasitas radiator; gurun menurunkannya.
- Densitas udara memakai rasio tekanan exp(-tinggi/8500) dan rasio suhu
  ideal; faktor 0,55-1,08 dikalikan ke torsi mesin.
- Grip ban dikalikan langsung ke `wheel_friction_slip`; perubahan cuaca
  menskalakan nilai lama agar tidak menumpuk.
- Fog dan warna langit/tanah mengikuti profil. Pemilihan peta dan cuaca ada
  di Pengaturan.

## 24. Emisi dan Uji KIR
- CO2 = konsumsi L/100 km x 23,10 g/km (bensin) atau 26,80 (diesel).
- CO/HC naik saat mesin rusak atau katalis dingin/rusak; NOx naik dengan beban,
  diesel, dan ketinggian; PM hanya diesel dan mesin aus.
- Standar Euro 3/4/5 punya batas CO/HC/NOx/PM sendiri; default Euro 4.
- Uji KIR memeriksa emisi, 2 lampu depan + lampu belakang, kampas rem, ban
  (tekanan, aus, bocor), kaca, bodi, dan rangka. Hasil bisa diabaikan lewat
  `Tetap jalan`; flag disimpan di save.

## 25. Pencatatan lap sirkuit
- Timer menghitung perubahan sudut positif di sekitar pusat sirkuit; satu
  putaran penuh 2 pi. Arah mundur tidak menambah sudut.
- Mobil di luar radius 12-45 m dianggap off-track dan tidak menambah sudut.
- Waktu putaran, waktu terakhir, dan waktu terbaik disimpan di Arena dan
  ditampilkan HUD. Garis start berada di x=28 m dan mobil mulai di sana.

## 26. Jaringan jalan dan lalu lintas kota
- Dua jalan: avenue utara-selatan di x=0 dan jalan silang timur-barat di z=0,
  lebar 14 m, panjang 260 m.
- Setiap jalan punya dua lajur pada offset 3,5 m; mobil lalu lintas berjalan
  dua arah dan berputar ke ujung lain saat mencapai 130 m.
- 16 mobil (4 per lajur per jalan) memakai StaticBody3D dengan layer 1 agar
  bertabrakan dengan kendaraan pemain. Kecepatan 9-14 m/s.
- Titik pemain di kota mulai di (10,10), di luar jalan, agar tidak langsung
  tertabrak.

## 27. Peta dan grip permukaan
- Profil peta: arena/kota/sirkuit/bengkel grip 1,0; gurun 0,80; tropis 0,82;
  salju 0,48; gunung 0,88; bebatuan/lumpur 0,62.
- Grip permukaan dikalikan ke `wheel_friction_slip` setelah cuaca, dengan rasio
  agar perubahan tidak menumpuk.
- Bengkel: dinding, lift, meja kerja, kotak alat, ban, rak; mobil mulai di
  dalam. Gurun: bukit pasir, kaktus, batu. Tropis: 30 pohon. Salju: 24 pinus.
  Gunung: empat gunung ber-collider. Bebatuan: 22 batu dan 8 genangan lumpur.

## 28. Aerodinamika, tanjakan, dan pengereman
- Massa jenis udara: 1,225 x exp(-tinggi/8500) x 288,15/(273,15+suhu).
- Gaya angin = 0,5 x rho x Cd x A x v^2; downforce memakai Cl menggantikan Cd.
- Kecepatan puncak dicari per 1 km/j sampai daya yang dibutuhkan melebihi
  daya mesin (daya x 0,85).
- Gaya tanjakan = m x g x sin(atan(kemiringan)).
- Kemiringan maksimum = (traksi - rolling) / (m x g) x 100, dibatasi 150%.
- Jarak rem = v x 0,3 detik + v^2 / (2 x mu x g).

## 29. Pelumasan, transfer beban, dan downforce
- Tekanan oli = (95 + rpm x 0,085) x viskositas suhu x pompa x faktor usia oli.
  Film oli = tekanan/300 x faktor usia, dibatasi 0,12-1,0. Tenaga mesin
  dikalikan 0,72 + 0,28 x film.
- Beban poros: 50% - CoM_z/wheelbase. Transfer memanjang =
  m x a x tinggi CoM / wheelbase. Transfer melintang = m x a_lat x tinggi CoM
  / track. Downforce menambah 40% ke depan dan 60% ke belakang.
- Faktor beban roda = akar(faktor poros x faktor sisi), dipakai untuk gaya
  mesin dan gaya rem per roda.

## 30. Keausan, kelelahan, karat, ban Pacejka, dan kabel
- Keausan mesin naik 1/10.000 per km dan memotong torsi sampai 30%.
  Kelelahan naik 1/20.000 per km dan memotong torsi sampai 12%.
- Karat naik 0,00015/km di cuaca kering dan 0,0008/km di cuaca basah.
- Kurva Pacejka: F = sin(1,65 atan(9,5 s - 0,97(9,5 s - atan(9,5 s)))).
  Gaya mesin/rem per roda dibatasi gaya kurva pada beban dan slip saat itu.
- Kabel: R = 0,0175 x panjang / luas. Panas target = 25 + I^2 R / luas
  permukaan x 0,35; pemanasan 0,35/detik, pendinginan 0,08/detik.
