# Daeri — Implementation Plan

Dokumentasi hingga Part 41 ada di [riwayat implementasi](daeri-history.md).

## Part 42 — Hapus Monthly Budget dan ubah ikon scrapbook (aktif)

Tujuan tahap ini adalah menghapus batas pengeluaran bulanan tanpa mengubah transaksi dan rekap.

Files:
- lib/features/home/home_screen.dart, test/part25_home_filter_typography_scrapbook_preview_test.dart
- lib/core/providers/expense_provider.dart, lib/features/expenses/expense_screen.dart, README.md
- test/rpg_combat_test.dart, test/part11_polish_dungeon_expense_test.dart

1. Hentikan pembacaan dan penulisan preferensi anggaran serta hapus nilai anggaran dari ekspor. Pertahankan skema dan data transaksi.
2. Hapus tombol, dialog, indikator dan peringatan anggaran. Pertahankan total, rata-rata, kategori dan navigasi bulan.
3. Gunakan ikon sticky note dengan sudut terlipat untuk scrapbook di Home dan pertahankan tumpukan foto untuk rollcall.
4. Periksa ikon, tampilan dan ekspor dengan preferensi lama. Jalankan analisis Flutter, tes dan build APK debug.

## Aturan proyek

- Gunakan huruf kecil untuk teks UI. Pisahkan emoji dari teks dan hindari tanda centang di dalam string.
- Gunakan `DepartureMono` melalui `PixelText.style` di Quest dan Codex, kecuali wordmark `daeri`. Pertahankan fallback `DaeriEmoji` dan dukungan font pilihan pengguna.
- Periksa komponen, tema dan utilitas bersama sebelum membuat yang baru. Pusatkan warna, tipografi, konfigurasi dan format berulang. Jaga perubahan data tetap kompatibel dengan versi lama.
- Untuk tahap baru, tulis tujuan, berkas terdampak, langkah per lapisan dan cara verifikasi. Jalankan analisis Flutter tanpa temuan serta tes terkait, lalu arsipkan hasil yang selesai.

## Tindak lanjut terbuka

- Uji manual Android untuk editor foto Part 34 meliputi crop ulang, posisi layer saat ekspor, alur galeri dan kamera, keyboard, foto besar, serta tema terang dan gelap. Daftar lengkap ada di riwayat.
- Periksa tampilan, gestur, keyboard dan performa efek blur Part 37 di perangkat fisik.
- Usulan opsional Part 29 mencakup catatan dan checklist, pencarian global dan subtotal pengeluaran, serta hitung mundur di Plan. Detail usulan tetap tersimpan di riwayat.
