# KNOWN_ISSUES.md

## Kerusakan (terbaru)

- Bodi miring/memudar dan kaca mengeruh, tetapi belum ada deformasi per panel
  atau pecahan kaca.
- Part yang patah hilang selama sesi, tetapi kembali saat blueprint dimuat ulang.
- Kerusakan tidak memengaruhi handling atau aerodinamika; baru peringatan,
  massa part hilang, dan biaya perbaikan.
- Ban bocor hanya menurunkan tekanan/grip; belum ada ban serep, getaran, atau
  visual ban kempes.
- Kebocoran hanya bahan bakar; oli dan coolant belum, dan tidak ada genangan.
- Korsleting hanya mematikan mesin dan listrik; belum ada kabel/sekring per
  sirkuit.
- Api hanya visual kerucut dan padam sendiri setelah 8 detik; belum menyebar
  dan belum ada pemadam.
- Mesin jebol hanya kondisi biner dari overheat; belum ada komponen internal
  yang patah.

## Map

- Sirkuit dan kota hanya dekorasi; grip, permukaan, dan fisika sama dengan arena.
- Belum ada lalu lintas, pejalan kaki, pencatatan lap, atau jalan bercabang.
- Gedung kota adalah kotak tabrakan sederhana.

## Servis

- Keausan hanya oli, kampas rem, dan ban; belum ada karat, kebocoran fluida,
  ban bocor, korsleting, atau mesin jebol.
- Kondisi disimpan saat keluar arena; menutup aplikasi langsung dari arena
  kehilangan keausan sesi itu.
- Panel servis hanya diagnosa dan perbaikan; belum ada jadwal servis tanggal.

## Karier

- Muatan kontrak menambah massa dan menggeser CoM, tetapi tidak bergeser saat
  pengereman/belok dan tidak bisa jatuh.
- Harga part memakai pengali tetap 10x; belum ada stok/diskon.
- Chassis tidak ditagih saat "Beli & Uji".
- Kontrak memakai satu arena datar; peta sirkuit/kota hanya dekorasi, belum
  punya rute atau lalu lintas.
- Reputasi sudah dicatat tetapi belum mengunci/membuka kontrak sendiri.

## Tahap 6

- Baut memakai satu nilai torsi per part, bukan per buah.
- Torsi berlebih baru memberi peringatan; ulir dol/patah baut belum.
- Memotong, mengebor, menekuk, dan menjepit belum ada.
- Mutu las belum mengubah kekuatan part; las buruk hanya menambah risiko lepas.
- Belum ada busur las visual, percikan, atau suara.
- Part longgar lepas setelah 6 detik di atas 43 km/jam; belum ada suara/getaran
  kamera.

## Tahap 5

- ARB hanya menambah kekakuan; belum memindahkan beban saat body roll.
- Rem angin belum punya kebocoran, panas, atau fade; rem parkir belum terpisah.
- Massa pelek/ban belum masuk massa tak terdukung.
- Skuter dan bus bisa dipilih di Pengaturan, tetapi tampilan bodi masih kotak.


- Tekanan ban hanya mengubah grip; rolling resistance dan keausan ban belum.
- Kopling punya slip/keausan, tetapi belum ada panas kopling atau bau gosong.
- Transfer case hanya dua posisi (high/low); belum ada 4WD/AWD split per roda.
- Pompa bahan bakar, filter, selang, dan jalur bahan bakar belum dimodelkan.
- Listrik dasar ada (aki, alternator, starter, sekring), tetapi kabel, relay,
  jatuh tegangan, dan panas kabel belum dimodelkan.
- Rem angin dan pelek belum ada.

## Tahap 4

- Editor bentuk bebas (vertex, ekstrusi, lengkung) belum ada; part memakai
  geometri parametrik.
- Part rakitan belum punya sambungan fisik (baut/las); part hanya menempel di
  grid dan menambah massa/kekuatan.
- Anti-roll bar tersimpan di blueprint tetapi belum memengaruhi redaman roll.
- Collider mobil tidak mengikuti bentuk rakitan; bodi bawaan hanya
  disembunyikan.
- Bagian yang terlihat di mobil dibatasi 250 mesh pertama (alasan performa).
- Warna part belum bisa diubah pemain (masih dari katalog).


Diurutkan dari yang paling terasa.

## Tampilan dan isi

1. **Bentuk kendaraan masih balok.** Bodi mobil hanya kotak dengan kaca dan roda
   silinder. Belum ada panel, bemper, spion, dan lampu yang terlihat.
2. **Mode rakit belum mengubah pusat massa dan collision.** Part hanya menambah
   massa mobil. Pusat massa tetap di tengah, dan part tidak menabrak apa pun.
3. **Interior, campervan, bus, dan motor belum punya tampilan khusus.** Data
   kendaraannya ada, tetapi semuanya memakai bodi kotak yang sama.
4. **Belum ada suara mesin.** Hanya klakson yang berbunyi.
5. **Map hanya satu arena datar** dengan garis dan kerucut. Nama "track" dan
   "highway" ada di kode tetapi belum bisa dipilih.
6. **Cuaca, legalitas/KIR, dan livery belum ada.**

## Simulasi

7. **Model mesin 0D.** Tidak ada gelombang tekanan, CFD, atau detonasi waktu
   nyata. Indeks detonasi hanya peringatan.
8. **Mesin 2 langkah, rotary, dan hybrid belum punya model khusus.**
9. **Kurva boost adalah data, bukan simulasi kompresor.** Turbo bisa "disetel"
   dengan mengubah tabel boost tanpa mengubah ukuran turbo.
10. **Model ban sederhana (grip Godot).** Belum ada Pacejka, aquaplaning, atau
    pengaruh tekanan ban.
11. **Suspensi belum bisa diubah pemain.** Nilai pegas/damper ada di data
    kendaraan, tetapi belum ada slider.
12. **Kopling otomatis/tertunda.** Kopling hanya mengurangi torsi; belum ada
    model slip dan gesekan kopel.
13. **Rem angin bus belum ada.**
14. **Sistem listrik, kabel, sekring, dan fluida belum ada.** Pengaturan radiator
    sudah memengaruhi suhu.
15. **Kerusakan hanya overheat.** Belum ada penyok, retak, bocor, karat, ban
    bocor, atau servis terjadwal.

## Teknis

16. **Verifikasi di HP asli belum dilakukan.** Tidak ada perangkat ADB pada sesi
    ini. FPS 9 pada screenshot berasal dari renderer software (llvmpipe), bukan
    HP.
17. **APK hanya arm64-v8a.** HP 32-bit tidak bisa memasang.
18. **APK memakai debug key.** Untuk rilis perlu kunci rilis sendiri.
19. **Ringkasan performa kendaraan butuh ~61 ms.** Slider di Lab Mesin bisa
    terasa berat saat digeser cepat. Perlu cache atau perhitungan bertahap.
20. **Tes integrasi memakai waktu nyata 60 Hz.** Tes ini menunggu 4 detik.
21. **Belum ada migrasi save.** Baru versi 1; pembaca menolak versi lebih baru
    dengan peringatan.
22. **Keyboard masih aktif sebagai alat bantu pengembangan** meskipun SPEC
    meminta kontrol sentuh saja. Di HP tombol sentuh tetap satu-satunya kontrol
    yang tampil.
23. **Motor dua roda belum diuji.** `VehicleBody3D` dengan dua roda berisiko
    jatuh; data motor ada tetapi belum dipakai.
24. **Editor mesin belum bisa mengubah jenis bahan bakar dan kurva boost.**
    Hanya parameter slider yang tersedia.
25. **Screenshot QA tidak otomatis memeriksa ukuran tombol.** Ukuran diperiksa
    manual dari gambar.
