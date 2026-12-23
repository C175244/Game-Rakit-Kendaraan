# Sumber Teknik

Dokumen ini mencatat asal rumus dan angka yang dipakai model simulasi. Semua
rujukan adalah buku teks, standar, atau manual pabrikan, bukan blog.

## Thermodinamika dan mesin

| Rumus / angka | Dipakai di | Rujukan |
| --- | --- | --- |
| Volume silinder crank-slider | `EngineModel.crank_volume_m3` | Heywood, *Internal Combustion Engine Fundamentals*, 2nd ed., Bab 2 |
| Tekanan kompresi/ekspansi politropik, gamma 1.35 | `EngineModel.crank_pressure_bar` | Heywood, Bab 3-4; Bosch, *Automotive Handbook*, 11th ed., "Internal-combustion engine" |
| Efisiensi termal, BSFC, aliran udara | `EngineModel` | Heywood, Bab 1-3; Bosch, "Engine management" |
| Detonasi, angka oktan, integral knock | `EngineModel.knock_index` | Heywood, Bab 9; Bosch, "Fuels" |
| Cetane, ignition delay diesel | `EngineModel.ignition_delay_ms` | Bosch, "Diesel engine"; EN 590 |
| Perpindahan panas radiator | `ThermalModel` | Incropera dkk., *Fundamentals of Heat and Mass Transfer*, 7th ed., Bab 11 |
| Gas buang dan emisi | `EmissionsSystem` | Regulation (EC) No 715/2007 (Euro 5/6); Bosch, "Exhaust emissions" |
| Koreksi daya SAE | `VehiclePerf` | SAE J1349 |

## Kendaraan dan chassis

| Rumus / angka | Dipakai di | Rujukan |
| --- | --- | --- |
| Gaya ban, slip, magic formula | `TireModel`, `VehiclePerf` | Pacejka, *Tire and Vehicle Dynamics*, 3rd ed., Bab 4 |
| Torsi rem dan distribusi | `BrakeSystem` | Bosch, "Brake system"; SAE J1401 |
| Suspensi, anti-roll, geometri | `SuspensionGeometry` | Gillespie, *Fundamentals of Vehicle Dynamics*, Bab 5 |
| Aerodinamika drag/lift | `AeroSystem` | Gillespie, Bab 4; Bosch, "Vehicle aerodynamics" |
| Massa jenis udara 1.225 kg/m3 | `EngineModel`, `AeroSystem` | ISO 2533 standard atmosphere |
| Gravitasi 9.81 m/s2 | seluruh simulasi | ISO 80000-3 |

## Kelistrikan dan bahan

| Rumus / angka | Dipakai di | Rujukan |
| --- | --- | --- |
| Tembaga 0.0175 ohm mm2/m pada 20 C | `ElectricalSystem` | IEC 60228; CRC *Handbook of Chemistry and Physics* |
| Ampere-jam, tegangan sag, starter | `ElectricalSystem` | Bosch, "Electrical system"; manual servis kendaraan |
| Resistivitas dan kekuatan bahan | `PartDB.materials`, `PartPhysics` | ASM *Metals Reference Book*; matweb untuk nilai umum |
| Massa jenis bensin/diesel | `FuelSystem` | Bosch, "Fuels"; EN 228 dan EN 590 |

## Data mesin

Angka bore, stroke, rasio kompresi, dan redline di `data/engines/*.json`
diambil dari data pabrikan dan halaman mesin Wikipedia sebagai pembanding:

- Honda K20A: <https://en.wikipedia.org/wiki/Honda_K_engine>
- Toyota 1NZ-FE: <https://en.wikipedia.org/wiki/Toyota_NZ_engine>
- Toyota 2KD-FTV: <https://en.wikipedia.org/wiki/Toyota_KD_engine>
- Toyota 2JZ-GTE: <https://en.wikipedia.org/wiki/Toyota_JZ_engine>
- Ford Coyote 5.0: <https://en.wikipedia.org/wiki/Ford_Coyote_engine>
- VW EA888 1.8 TSI: <https://en.wikipedia.org/wiki/Volkswagen_EA888_engine>
- Subaru EJ257: <https://en.wikipedia.org/wiki/Subaru_EJ_engine>
- BMW S54B32: <https://en.wikipedia.org/wiki/BMW_S54>
- Cummins 6BT: <https://en.wikipedia.org/wiki/Cummins_B_series_engine>
- Yamaha YZF-R6: <https://en.wikipedia.org/wiki/Yamaha_YZF-R6>

Pembanding kedua adalah manual servis/press kit pabrikan untuk tipe yang sama.
Bila dua sumber berbeda, data JSON memakai angka manual servis dan perbedaan
dicatat di `notes` mesin.

## Cek silang mesin

Perbandingan sepuluh mesin dengan dua sumber ada di
[`ENGINE_CROSSCHECK.md`](ENGINE_CROSSCHECK.md).
