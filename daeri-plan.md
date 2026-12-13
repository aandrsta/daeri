# Daeri — Implementation Plan

> [!NOTE]
> **Status Terkini:**
> - **Phase 2, Batch 1–4 & Part 1–15 + Custom Emoji Fallback (`DaeriEmoji.ttf`):** **SELESAI** *(seluruh detail historis Part 1–15 sudah diarsipkan rapi di [daeri-history.md](daeri-history.md))*.
> - **Part 16** (Quest Long-Press Encounter Detail Sheet & Pixel Hero Status Breakdown Redesign): **SELESAI**.
> - **Part 17** (Scrapbook Daet Replies & Compact Health Tag Filter): **SELESAI**.
> - **Part 18** (Lightweight Updates: `--split-per-abi` ABI-Aware Updater, Lowercase Copy & Release Signing Config): **SELESAI (Kode)** · *Shorebird CLI (`shorebird login` & `shorebird init`) menunggu setup akun & keystore oleh user*.
> - **Part 19** (Feature Declutter, Forge `+Lv` Transfer, Tower Boss Floor x10, Codex Naming & Reply Toolbar Parity): **SELESAI**.
> - **Part 20** (Random Throwback, Calendar Day Recap, Boss Codex & Epic/Legendary Gear Perks): **SELESAI**.
> - **Part 21** (`plan` Calendar — Month/Day/Tasks + Reminders + Cycle Overlay & Dynamic Weekly Dungeon/Raid Boss Power): **SELESAI** *(detail lengkap diarsipkan di [daeri-history.md](daeri-history.md))*.
> - **Part 22** (Location Attachment & Weather Stamp di Daets & Replies + Scrollable Attachment Toolbar): **SELESAI** *(detail lengkap diarsipkan di [daeri-history.md](daeri-history.md))*.
> - **Part 23** (Visual Cards & Creative Studio — Share Daet Polaroid Card, 4-Cut Photobooth Strip, Cinema Ticket & Library Card): **SELESAI** *(detail lengkap diarsipkan di [daeri-history.md](daeri-history.md))*.
> - **Part 24** (Daeri Mixtape, Memory Pinboard & Scrapbook Aesthetic Upgrade — Paper Themes, Washi Tape & Collage Export): **SELESAI** *(detail lengkap diarsipkan di [daeri-history.md](daeri-history.md))*.
> - **Part 25** (Home Filter Pill Redesign & AppBar Declutter, Daets Typing Font Parity, Scrapbook Hold-to-Preview, Copy/Attach Daet Link & RPG Gear Set Effect Fix): **SELESAI** *(detail lengkap diarsipkan di [daeri-history.md](daeri-history.md))*.
> - **Part 26** (Weekly Rollcall — Multi-Photo Weekly Recap maks. 10 foto bebas dari Galeri atau Media Terupload, Collage Card, Weekly Streak, Weekly Reminder & Arsip Mingguan): **SELESAI** *(detail lengkap diarsipkan di [daeri-history.md](daeri-history.md))*.
> - Database saat ini berada di `version: 20` *(mencakup tabel `rollcalls` dengan kolom `photo_paths` untuk multi-photo weekly rollcall serta kolom lokasi & weather pada `entries`/`entry_replies` dan `daet_albums.paper_theme`)*.

> [!IMPORTANT]
> **UI Copy & Typography Rules (Wajib untuk Seluruh Fitur Baru & Refactor):**
> 1. **Lowercase Only:** Seluruh teks UI, label tombol, tab, badge, nama item RPG, snackbar/toast, dialog konfirmasi, dan placeholder wajib menggunakan huruf kecil (`lowercase`).
> 2. **No Emoji + Text & No Checkmark in UI Text:** Dilarang menggabungkan emoji dengan teks dalam satu string (`emoji + text`, misal `'daeri quest ⚔️'`, `'keep key ✨'`, `'backup zip ready 🌸'`) maupun tanda checklist (`✓` / `✅`) agar tampilan bersih dan tidak terasa seperti teks *generative AI*. Emoji **tetap diperbolehkan jika berdiri sendiri (standalone emoji)** sebagai ikon/visual terpisah (misal widget `Text('🏆')` di slot ikon, avatar, atau input catatan user).
> 3. **Daeri Quest Typography:** Seluruh teks di dalam Daeri Quest (termasuk Shop, Forge, Battle, Job Roll, Gear Detail, Raid Key Popup, Hero Status Breakdown, Encounter Detail, dan Codex) wajib memakai `DepartureMono` (`PixelText.style`), kecuali wordmark `'daeri'` di AppBar.
> 4. **Emoji Fallback:** Seluruh gaya teks (`AppTheme`, `AppTextStyles`, `PixelText`) mempertahankan `fontFamilyFallback: const ['DaeriEmoji']` agar emoji tetap merender `DaeriEmoji.ttf` tanpa menimpa `Nunito` atau `DepartureMono`.
>
> **Codebase & Architecture Rules (Wajib untuk Seluruh Fitur Baru & Refactor):**
> 1. **Codebase Harus Selalu Clean:** Nol warning/error untuk CI/CD — tidak boleh ada unused imports, unused variables, atau dead code. Pecah widget atau method yang panjang menjadi komponen/helper yang kecil, fokus, dan mudah dibaca.
> 2. **Cek Component yang Sudah Ada Sebelum Bikin Baru:** Sebelum membuat widget atau helper baru, selalu cek terlebih dahulu `lib/core/widgets/` (`DaeriCard`, `DaeriChip`, `DaeriFilterChip`, `DaeriSegmentBar`, `DaeriIconBadge`, `DaeriEmptyState`, `DaeriSectionHeader`, `DaeriFloatingAddButton`, `DaeriSheetHandle`, `showDaeriBottomSheet`, `DaeriToast`, `showDaeriConfirmDialog`, `showDaeriInputDialog`, `PixelBox`, `PixelButton`, `PixelProgressBar`, `PixelSprite`, `DynamicHeroPixelSprite`, `MediaAttachmentToolbar`, `MediaAttachmentPreviewList`, `LocationBadgePill`, `WeatherStampBadge`, `ScrapbookPaperBackground`, `WashiTapeStrip`, dll.) serta `lib/core/utils/` (`time_formatter.dart`, `number_formatter.dart`, `daet_link_parser.dart`, `achievement_hooks.dart`, `card_capture_helper.dart`, dll.). Hindari duplikasi komponen antar fitur.
> 3. **Jangan Kebanyakan Hard Code:** Dilarang menyebar hex color (`Color(0x...)`), palet warna berulang, format tanggal/mata uang berulang, atau konstanta konfigurasi di dalam file feature/UI. Pusatkan warna di `AppColors` (`lib/core/theme/app_colors.dart`), tipografi di `AppTextStyles`, dan helper format di `lib/core/utils/`.
> 4. **CI/CD Verification Rule:** Tidak perlu menjalankan `flutter analyze` atau `flutter test` secara lokal karena sudah tersedia pipeline CI/CD tersendiri. Cukup selalu buatkan/perbarui file test case (`test/`) untuk setiap fitur baru dan pastikan kode bersih serta akurat.
