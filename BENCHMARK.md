# BENCHMARK.md

Pengukuran headless di container Linux, Godot 4.8 stable, CPU virtual.
Perintah: `godot --headless --path . tests/benchmark.tscn` (3 kali).

| Ukuran | Hasil |
| --- | --- |
| Waktu muat arena + mobil | 17,1 - 20,5 ms |
| Evaluasi torsi mesin | 33,3 - 34,4 us |
| Kurva dyno penuh | 9,2 - 9,3 ms |
| Ringkasan performa kendaraan | 136 - 138 ms |
| Memori statis | 94,2 MB |
| Node saat benchmark | 112 |

Keputusan T02: simulasi tidak dipindah ke C++. Pada 60 FPS satu frame punya
16.700 us. Satu evaluasi torsi 34 us adalah sekitar 0,2% frame. Bahkan 20
mobil bersamaan hanya sekitar 4% frame untuk torsi. Kurva dyno dan ringkasan
performa hanya dipanggil saat layar uji dibuka, bukan setiap frame. Profiling
belum menunjukkan kebutuhan C++.

Adaptive quality: `PerformanceGuard` menurunkan resolusi 3D 0,15 tiap 4 detik
saat FPS di bawah 30, sampai batas 0,55, dan menaikkannya kembali setelah
10 detik di atas 55 FPS. Tes unit memeriksa kedua arah.

Batas: angka ini bukan FPS HP. Pengukuran HP menunggu perangkat ADB (T04/T07).
