# NETWORK.md

Fondasi multiplayer: transport, otoritas server, dan pengujian. Belum ada
lobi, kendaraan pemain lain, atau NAT traversal.

## Transport

- TCP, port bawaan 47831. Server mendengarkan di `0.0.0.0`; klien memanggil
  `NetSession.join(ip, port)`.
- Pesan adalah satu baris JSON dengan `version: 1` dan `type`:
  `hello`, `welcome`, `input`, `snapshot`.
- Batas satu baris 4096 byte, maksimal 8 klien.

## Otoritas server

- Klien hanya mengirim input: throttle, rem, kemudi, rem tangan, sequence.
- `NetAuthority.sanitize()` mengurung throttle/rem ke 0..1 dan kemudi ke -1..1.
- Server menolak sequence lama, sequence sama, atau lompatan di atas 240.
- Server menyimpan input terbaru per peer dan menyiarkan snapshot ke klien.

## Pengujian

`tests/test_runner.gd` membuka server TCP di port acak, menghubungkan klien
loopback, mengirim input di luar batas, memeriksa hasil sanitasi, menolak
sequence lama, dan menerima snapshot. Tes berjalan headless bersama seluruh tes lain.

## Belum dikerjakan

- Lobi dan tombol host/join.
- Mobil pemain lain, interpolasi posisi, prediksi klien, dan rekonsiliasi.
- NAT traversal, enkripsi, dan autentikasi pemain.
- Uji di jaringan Wi-Fi nyata dan HP.
