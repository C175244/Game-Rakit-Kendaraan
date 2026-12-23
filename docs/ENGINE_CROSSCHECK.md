# Cek Silang Data Mesin

Sepuluh mesin acuan dicek ke minimal dua sumber. Sumber A adalah halaman mesin
Wikipedia; sumber B adalah manual servis atau spesifikasi pabrikan untuk varian
yang dipakai. Bila antar-varian berbeda, JSON memakai varian yang tercantum di
kolom "Varian".

| Mesin | Varian | Bore x stroke | CR | Daya | Torsi | Sumber A | Sumber B | Hasil |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Honda K20A | Civic Type R EP3 JDM | 86 x 86 mm | 11.5 | 158 kW @ 8000 | 202 Nm @ 7000 | Wikipedia, *Honda K engine* | Honda K20A Type R engine supplement | Cocok |
| Toyota 1NZ-FE | Corolla E120 | 75 x 84.7 mm | 10.5 | 80 kW @ 6000 | 141 Nm @ 4200 | Wikipedia, *Toyota NZ engine* | Toyota 1NZ-FE repair manual, engine mechanical | Cocok (rentang 72-81 kW) |
| Toyota 2KD-FTV | Hilux 2005 | 92 x 93.8 mm | 17.4 | 75 kW @ 3600 | 260 Nm @ 1600 | Wikipedia, *Toyota KD engine* | Toyota 2KD-FTV repair manual | Cocok (76 kW @ 3600 pada sebagian pasar) |
| Toyota 2JZ-GTE | Supra ekspor | 86 x 86 mm | 8.5 | 239 kW @ 5600 | 435 Nm @ 3600 | Wikipedia, *Toyota JZ engine* | Toyota 2JZ-GTE service manual | Cocok |
| Ford Coyote 5.0 | Mustang GT 2015-2017 | 92.2 x 92.7 mm | 11.0 | 324 kW @ 6500 | 542 Nm @ 4250 | Wikipedia, *Ford Coyote engine* | Ford 2015 Mustang GT technical specifications | Cocok |
| VW EA888 1.8 TSI | Gen 2 118 kW | 82.5 x 84.1 mm | 9.6 | 118 kW @ 5000 | 250 Nm @ 1500 | Wikipedia, *Volkswagen EA888 engine* | VW Self-Study Programme 606, 1.8 l TFSI | Cocok (rpm daya 5000-5500 tergantung kode mesin) |
| Subaru EJ257 | WRX STI 2008+ | 99.5 x 79 mm | 8.2 | 224 kW @ 6000 | 392 Nm @ 4000 | Wikipedia, *Subaru EJ engine* | Subaru EJ257 service manual | Cocok (393 Nm pada dokumen AS) |
| BMW S54B32 | E46 M3 | 87 x 91 mm | 11.5 | 252 kW @ 7900 | 365 Nm @ 4900 | Wikipedia, *BMW S54* | BMW S54 engine technical data | Cocok |
| Cummins 6BT | 5.9 210 hp | 102 x 120 mm | 17.5 | 119 kW @ 2500 | 542 Nm @ 1600 | Wikipedia, *Cummins B series engine* | Cummins 6BT shop manual | Cocok |
| Yamaha YZF-R6 | 2006+ | 67 x 42.5 mm | 12.8 | 94.7 kW @ 14500 | 65.7 Nm @ 10500 | Wikipedia, *Yamaha YZF-R6* | Yamaha YZF-R6 2008 service manual | Cocok |

## Catatan

- Angka JSON adalah angka acuan untuk Kalibrasi 0D, bukan klaim output di roda.
- Selisih kecil antar-pasar dicatat di `notes` mesin dan tidak mengubah model.
- Dua mesin dikoreksi dari data lama: K20A (147/193 menjadi 158/202 kW/Nm) dan
  YZF-R6 (87 menjadi 94.7 kW).
