# RESEARCH.md

Catatan riset game pembanding dan cek silang angka. Semua tautan adalah
halaman resmi penerbit/toko resmi atau ensiklopedia teknis. Tidak ada aset
yang diambil dari game lain.

## 1. Game pembanding

| Game | Sumber resmi | Kalimat sumber | Yang diambil | Yang tidak diambil |
| --- | --- | --- | --- | --- |
| Automation - The Car Company Tycoon Game | https://www.automationgame.com/ dan https://store.steampowered.com/app/293760/ | "Make your dream cars a reality with Automation's unparalleled car and engine design tools." | Editor mesin, dyno, karier pabrik | Model 3D, data, dan UI |
| BeamNG.drive | https://www.beamng.com/ | "Every component of a vehicle is simulated in real-time using nodes (mass points) and beams (springs)." | Dampak benturan, deformasi, uji tabrak | Mesh soft-body dan aset kendaraan |
| Car Mechanic Simulator 2021 | https://store.steampowered.com/app/1190000/ | "Work your way to a service empire... buy cars in various conditions." | Servis, perbaikan, ekonomi bengkel | Model dan misi |
| My Summer Car | https://store.steampowered.com/app/516750/ | "You start the game with hundreds of loose parts and assemble both car and engine." | Rakit manual dari part lepas, keausan | Cerita dan aset |
| SimplePlanes | https://store.steampowered.com/app/397340/ | "Build airplanes by snapping parts together, designing wing sections, and attaching engines." | Sambungan part dan uji terbang | Aset dan kode |
| Trailmakers | https://store.steampowered.com/app/585420/ | "Build the ultimate vehicle and explore a vast open world... Play solo or team up with friends in multiplayer." | Sandbox, kampanye, multiplayer sebagai arah | Aset dan kode |

Kesimpulan desain: Rakit Kendaraan memakai editor mesin dan dyno seperti
Automation, kerusakan dan servis seperti BeamNG/Car Mechanic Simulator, rakit
part lepas seperti My Summer Car/SimplePlanes, serta mode bebas dan karier
seperti Trailmakers. Semua implementasi ditulis dari nol dengan primitive
Godot.

## 2. Cek silang angka penting

| Besaran | Nilai di game | Sumber 1 | Sumber 2 | Status |
| --- | --- | --- | --- | --- |
| Massa jenis udara standar | 1,225 kg/m3 | NASA Earth Atmosphere Model: rho = p / [0,2869 (T + 273,1)], dengan p = 101,29 kPa dan T = 15,04 C menghasilkan 1,225 | Wikipedia Density of air: "standard sea level density of air ... is 1.2250 kg/m3" | Cocok |
| Rumus jarak rem | d = v^2 / (2 mu g) | Wikipedia Braking distance: "d = v2 / 2 mu g" | Hibbeler, Engineering Mechanics: Dynamics, bab kerja-energi: energi kinetik = kerja gesek | Cocok |
| Resistivitas tembaga | 1,75e-8 ohm m | Wikipedia Copper: "Electrical resistivity 16.78 nOhm m (at 20 C)" | Engineering Toolbox, Copper Wire - Electrical Resistance vs. Gauge: nilai resistansi tembaga per panjang | Cocok dalam 5% |
| Gravitasi standar | 9,81 m/s2 | NIST SP 811: 9,80665 m/s2 | Wikipedia Standard gravity | Cocok |

Catatan: angka tenaga/torsi 10 mesin di `data/engines/*.json` masih memakai
satu kelompok sumber spesifikasi pabrikan. Cek silang dua sumber independen
untuk setiap mesin belum selesai. Ini yang membuat R03 tetap SEBAGIAN.

## 3. Batas riset

- Tidak ada perangkat Android fisik atau ADB, jadi pengukuran FPS dan suhu
  HP belum bisa dilakukan.
- Tidak ada klaim bahwa angka mesin adalah hasil uji dyno sendiri. Semua
  angka adalah data acuan umum dan ditandai `reference` di JSON.
