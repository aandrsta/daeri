# Daeri — Implementation Plan

Belum ada tahap implementasi aktif. Dokumentasi hingga Part 38 ada di [riwayat implementasi](daeri-history.md).

## Aturan proyek

- Gunakan huruf kecil untuk teks UI. Pisahkan emoji dari teks dan hindari tanda centang di dalam string.
- Gunakan `DepartureMono` melalui `PixelText.style` di Quest dan Codex, kecuali wordmark `daeri`. Pertahankan fallback `DaeriEmoji` dan dukungan font pilihan pengguna.
- Periksa komponen, tema dan utilitas bersama sebelum membuat yang baru. Pusatkan warna, tipografi, konfigurasi dan format berulang. Jaga perubahan data tetap kompatibel dengan versi lama.
- Untuk tahap baru, tulis tujuan, berkas terdampak, langkah per lapisan dan cara verifikasi. Jalankan analisis Flutter tanpa temuan serta tes terkait, lalu arsipkan hasil yang selesai.

## Tindak lanjut terbuka

- Uji manual Android untuk editor foto Part 34 meliputi crop ulang, posisi layer saat ekspor, alur galeri dan kamera, keyboard, foto besar, serta tema terang dan gelap. Daftar lengkap ada di riwayat.
- Periksa tampilan, gestur, keyboard dan performa efek blur Part 37 di perangkat fisik.
- Usulan opsional Part 29 mencakup catatan dan checklist, pencarian global dan subtotal pengeluaran, serta hitung mundur di Plan. Detail usulan tetap tersimpan di riwayat.
