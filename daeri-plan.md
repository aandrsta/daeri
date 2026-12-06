# Daeri — Implementation Plan

> [!NOTE]
> **Status Terkini:**
> - **Phase 2 & Batch 1–4** (Song Clip Trimmer v1, Fix Card To-Do, Plant Harvest & Gacha, Achievements & Badges, serta pondasi Mini RPG *Daeri Quest*): **SELESAI**
> - **Part 1** (UX Polish, Home Scroll-Top, Media Review Redesign, Backup/Restore `.zip`, Orphan Cleaner, Export Siklus, Auto-save Draft): **SELESAI**
> - **Part 2** (Daeri Quest RPG Overhaul: Tab Bottom Bar ke-5, Cozy-Pixel UI & Sprites, Fix Combat Power & Rebalance Boss, XP Toast & Raid Key Popup, Star Shard Shop, Clean Gear Bag & GearDetailSheet, Pindah Check for Updates ke Settings): **SELESAI**
> - **Part 3** (Video Attachment, Local Daily Reminders, Edit To-Do & Habit, Mood Tab di HealthScreen, Shared Health Tags + Sort/Filter): **SELESAI**
> - **Part 4** (Dungeon Key vs Raid Key 5:1, Dynamic Song Range Trimmer, Reusable Media Composer Compose & Replies, Penyeragaman `DaeriToast`, Galeri Uploaded Media di Profile, Pembersihan Card Profile, Hapus `emoji + text` & `✓`, Expense Tracker, Dynamic Hero Pixel Avatar, 28 Gear Templates, & Animasi Fight `BossBattleSheet`): **SELESAI**
> - Database saat ini berada di `version: 11`.

> [!IMPORTANT]
> **UI Copy & Typography Rules (Wajib untuk Seluruh Fitur Baru & Refactor):**
> 1. **Lowercase Only:** Seluruh teks UI, label tombol, tab, badge, nama item RPG, snackbar/toast, dialog konfirmasi, dan placeholder wajib menggunakan huruf kecil (`lowercase`).
> 2. **No Emoji + Text & No Checkmark in UI Text:** Dilarang menggabungkan emoji dengan teks dalam satu string (`emoji + text`, misal `'daeri quest ⚔️'`, `'keep key ✨'`, `'backup zip ready 🌸'`) maupun tanda checklist (`✓` / `✅`) agar tampilan bersih dan tidak terasa seperti teks *generative AI*. Emoji **tetap diperbolehkan jika berdiri sendiri (standalone emoji)** sebagai ikon/visual terpisah (misal widget `Text('🏆')` di slot ikon, avatar, atau input catatan user).
>
> **Codebase & Architecture Rules (Wajib untuk Seluruh Fitur Baru & Refactor):**
> 1. **Codebase Harus Selalu Clean:** Nol warning/error dari `flutter analyze` — tidak boleh ada unused imports, unused variables, atau dead code. Pecah widget atau method yang panjang menjadi komponen/helper yang kecil, fokus, dan mudah dibaca.
> 2. **Cek Component yang Sudah Ada Sebelum Bikin Baru:** Sebelum membuat widget atau helper baru, selalu cek terlebih dahulu `lib/core/widgets/` (`DaeriCard`, `DaeriChip`, `DaeriFilterChip`, `DaeriSegmentBar`, `DaeriIconBadge`, `DaeriEmptyState`, `DaeriSectionHeader`, `DaeriFloatingAddButton`, `DaeriSheetHandle`, `showDaeriBottomSheet`, `DaeriToast`, `showDaeriConfirmDialog`, `showDaeriInputDialog`, `PixelBox`, `PixelButton`, `PixelProgressBar`, `MediaAttachmentToolbar`, `MediaAttachmentPreviewList`, dll.) serta `lib/core/utils/` (`time_formatter.dart`, `achievement_hooks.dart`, dll.). Hindari duplikasi komponen antar fitur.
> 3. **Jangan Kebanyakan Hard Code:** Dilarang menyebar hex color (`Color(0x...)`), palet warna berulang, format tanggal/mata uang berulang, atau konstanta konfigurasi di dalam file feature/UI. Pusatkan warna di `AppColors` (`lib/core/theme/app_colors.dart`), tipografi di `AppTextStyles`, dan helper format di `lib/core/utils/`.

---

## Part 1 — UX Polish, Home & Media Review Redesign [SELESAI]

- [x] **1. Double-Tap Tab Home → Scroll ke Paling Atas** (`lib/core/router.dart`, `lib/features/home/home_screen.dart`)
- [x] **2. Media Review (`watchs` & `reads`): Metadata Lengkap** (`watched at`, `started at`, status, progress stepper, rewatch counter, tags)
- [x] **3. Redesign Layout Review Media: Gaya Komentar / Daet Card** (`MediaDetailScreen`, `AddMediaReviewScreen`, `media_review_widgets.dart`)
- [x] **4. Backup & Restore Data Lengkap (`.zip`) + Wire `SettingsScreen`** (`BackupService`, `/settings`, versi dinamis `PackageInfo`)
- [x] **5. Fitur Data, Export & UX Tambahan:** Orphan Media Storage Cleaner, Export Ringkasan Siklus, Media Filter/Sort/Quick `+1`, dan Auto-Save Draft Daet.

---

## Part 2 — Daeri Quest RPG Overhaul [SELESAI]

- [x] **1. Mini RPG "Daeri Quest" Bergaya Cozy-Pixel + Tab Bottom Bar Tersendiri** (`home · health · quest · media · profile`, `PixelBox` rounded `14px`, `PixelButton` rounded `10px`, custom `PixelSprite`, animasi battle di `BossBattleSheet`)
- [x] **2. Perbaikan Bug Combat & Rebalance Power System** (stat pasif Garden & Badge masuk langsung ke `totalAtk`/`totalHp`/`totalDef`, kalibrasi rumus `totalPower`, `maxTurns = 24`, rebalance boss Stage 1–4 & Weekly Raid, indikator `ready`/`risky`, unit test simulasi `test/rpg_combat_test.dart`)
- [x] **3. XP Toast Selalu Muncul & Raid Key Story Pop-Up** (`achievement_hooks.dart`, `raid_key_popup.dart`)
- [x] **4. Star Shard Shop** (`quest_shop_sheet.dart`, 5 item termasuk chest, raid key, garden fertilizer, EXP potion)
- [x] **5. Redesign Gear Bag & `GearDetailSheet`** (`auto-equip best`, `salvage extras`, detail modal terpisah dengan perbandingan stat & preview upgrade)
- [x] **6. Pindah `check for updates` ke `SettingsScreen`** (dengan ikon `CupertinoIcons.arrow_down_circle` yang seragam).

---

## Part 3 — Core Utility, Video Attachment & Daily Reminders [SELESAI]

1. **Video Attachment di Compose & Feed (Camera, Galeri Foto/Video, Voice Notes, Songs)**
   - **Files:** `lib/core/widgets/video_attachment_player.dart` (baru), `lib/core/widgets/tweet_card.dart`, `lib/features/home/daet_detail_screen.dart`, `lib/core/models/models.dart`, `lib/core/database/database_helper.dart`
   - **Toolbar:** Camera (foto / rekam video, auto-save ke galeri via `Gal.putImage` / `Gal.putVideo`), Galeri (foto atau 1 video per post/reply), Voice Note, Song (dengan dynamic range trimmer di Part 4).
   - **Pemutar Video (`VideoAttachmentPlayer`):** Menggunakan `video_player` dengan preview inline, play/pause, durasi, mute/unmute, fullscreen playback, dan hold-to-save (`Gal.putVideo`).
   - **DB:** Tambah kolom `video_paths TEXT` di tabel `entries` dan `entry_replies`.

2. **Local Daily Reminders (`flutter_local_notifications` + `timezone`)**
   - **Files:** `lib/core/utils/notification_service.dart` (baru), `lib/features/settings/settings_screen.dart`
   - Toggle & pilih jam di `SettingsScreen`: **Plant Watering Reminder**, **Daily Habit Check-in**, dan **Cycle Prediction Reminder** (H-2 perkiraan haid).

3. **Edit To-Do & Edit Habit**
   - **Files:** `lib/features/health/todo_tab.dart`, `lib/core/providers/todo_provider.dart`, `lib/features/habits/habits_screen.dart`, `lib/core/providers/providers.dart`
   - Modal pre-filled untuk edit judul, catatan, priority, due date (To-Do) serta nama, ikon, warna pastel, kategori (Habit).

4. **Hubungkan `MoodScreen` ke `HealthScreen` / `router.dart`**
   - **Files:** `lib/core/router.dart`, `lib/features/health/health_screen.dart`, `lib/features/mood/mood_screen.dart`
   - Hubungkan `MoodScreen` sebagai tab di `HealthScreen` (`to-do | habits | mood | cycle`).

5. **Sort, Filter & Sistem Tag Sinkron untuk To-Do List & Habits**
   - **Files:** `lib/core/database/database_helper.dart`, `lib/core/models/models.dart`, `lib/core/providers/todo_provider.dart`, `lib/core/providers/providers.dart`, `lib/features/health/todo_tab.dart`, `lib/features/habits/habits_screen.dart`
   - **Shared Tag System:** Tabel master `health_tags` (`id`, `name` unique lowercase, `color`, `created_at`) + kolom `tags TEXT NOT NULL DEFAULT '[]'` di `todos` dan `habits`.
   - **Sort & Filter To-Do & Habits:** Sort (`priority`, `due date`, `newest`, `oldest`, `a–z` / `streak`, `undone first`), filter status, dan filter by Tag sinkron.

---

## Part 4 — RPG Key Hierarchy, Dynamic Song Trimmer, Reusable Media Composer, UI Cleanup & Expense Tracker [SELESAI]

### 1. Hierarki Kunci RPG: Dungeon Key vs Raid Key
**Files:** `lib/core/models/rpg_models.dart`, `lib/core/providers/rpg_provider.dart`, `lib/core/widgets/pixel_sprites.dart`, `lib/core/widgets/raid_key_popup.dart`, `lib/core/utils/achievement_hooks.dart`, `lib/features/quest/quest_screen.dart`, `lib/features/quest/quest_shop_sheet.dart`, `test/rpg_combat_test.dart`

- **Konsep Hierarki (`raid key >> dungeon key`):**
  - **Dungeon Key** (kunci standar, maks. simpan `20`):
    - Dibutuhkan untuk menantang **Dungeon Stages** (`1 dungeon key` per pertarungan stage 1–4).
    - Drop rate **70%** setiap kali menyelesaikan To-Do atau Habit.
  - **Raid Key** (kunci langka, maks. simpan `10`):
    - Dibutuhkan untuk menantang **Weekly Raid Boss** (`1 raid key` per raid).
    - Drop rate **rare (15%)** setiap kali menyelesaikan To-Do atau Habit (tidak lagi 100% pasti dapat setiap selesai task).
  - **Konversi / Crafting (`1 raid key = 5 dungeon keys`):**
    - Tambahkan aksi **`craft raid key (5 dungeon keys)`** di `QuestScreen` / `QuestShopSheet` agar user bisa menukar `5 dungeon keys` menjadi `1 raid key` (selama `raidKeys < maxRaidKeys`).
- **Perubahan Teknis:**
  - Tambah state `_dungeonKeys` (key `SharedPreferences`: `rpg_dungeon_keys`, default awal `3` agar pemain baru bisa langsung coba dungeon) serta getter `dungeonKeys`, `maxDungeonKeys = 20`, `dungeonKeysPerRaidKey = 5`.
  - Tambah method `craftRaidKeyFromDungeonKeys()` di `RpgProvider`.
  - Update `fightBoss(boss)`:
    - Jika `!boss.isWeeklyRaid`: cek `_dungeonKeys > 0` dan kurangi `1 dungeon key`.
    - Jika `boss.isWeeklyRaid`: cek `_raidKeys > 0` dan kurangi `1 raid key`.
  - Update `claimTaskReward(claimKey)`:
    - Roll `dungeonKeysGained` (70% peluang `+1`).
    - Roll `raidKeysGained` (15% peluang `+1`, independen atau eksklusif saat rare roll kena).
  - Update `QuestShopSheet`: tambah item **`dungeon key`** (mis. `12 star shards`), pertahankan **`raid key`** (`45 star shards`), dan tampilkan tombol tukar `5 dungeon keys -> 1 raid key`.
  - Tambah sprite pixel terpisah untuk `dungeon_key` (warna silver/sage) dan `raid_key` (warna emas/lavender), serta update `RaidKeyPopup` agar tetap muncul spesial saat dapat rare `raid key` (sedangkan `dungeon key` cukup tampil di toast reward agar tidak spam).

---

### 2. Dynamic Song Range Trimmer (Start & End Resizable Window)
**Files:** `lib/features/compose/song_picker_sheet.dart`, `lib/core/widgets/song_attachment_card.dart`, `lib/core/models/models.dart`, `lib/core/database/database_helper.dart`

- **Masalah Saat Ini:** `SongPickerSheet` hanya menyimpan `startMs` dan selalu memutar sampai akhir preview audio; panjang segmen belum bisa diatur secara dinamis.
- **Solusi (Draggable & Resizable Rectangular Selection Window):**
  - Tambahkan field `endMs` pada `SongSelection` dan kolom `song_end_ms INTEGER` pada tabel `entries` & `entry_replies` (nullable / default durasi penuh preview).
  - Bangun widget **`SongRangeTrimmer`** di atas waveform bar:
    - Sebuah kotak seleksi persegi panjang yang mempresentasikan rentang `[startMs, endMs]`.
    - **Handle Sisi Kiri (Left Edge Drag):** Menggeser `startMs` secara independen sehingga panjang durasi klip berubah dinamis (dengan durasi minimum `3000ms` / 3 detik).
    - **Handle Sisi Kanan (Right Edge Drag):** Menggeser `endMs` secara independen sehingga panjang durasi klip berubah dinamis (hingga batas durasi total audio).
    - **Body / Bagian Dalam Kotak (Center Pan Drag):** Menggeser seluruh persegi panjang ke kiri/kanan sehingga `startMs` dan `endMs` berpindah bersamaan dengan **panjang durasi tetap** (memilih dari menit/detik berapa ke menit/detik berapa).
  - Tampilkan indikator real-time `mm:ss - mm:ss (Xs)` di atas waveform.
  - Saat preview diputar (baik di trimmer maupun di `SongAttachmentCard` pada feed/reply), player otomatis mulai dari `startMs` dan berhenti (atau loop saat di trimmer) tepat ketika mencapai `endMs`.

---

### 3. Reusable Media Attachment Component untuk Compose & Replies
**Files:** `lib/core/widgets/media_attachment_composer.dart` (baru), `lib/features/compose/compose_screen.dart`, `lib/features/home/daet_detail_screen.dart`, `lib/core/models/models.dart`, `lib/core/database/database_helper.dart`, `lib/core/providers/providers.dart`

- **Tujuan:** Fitur lampiran media (Foto, Video, Voice Note, dan Song dengan dynamic range trimmer) tidak lagi duplikat dan berlaku penuh di **Compose Daet** maupun **Replies**.
- **Solusi:**
  - Buat model data terpadu `MediaAttachmentDraft` (`imagePaths`, `videoPaths`, `voiceNotePath`, `voiceNoteDurationMs`, `songSelection`).
  - Buat komponen reusable di `lib/core/widgets/media_attachment_composer.dart`:
    - `MediaAttachmentToolbar`: tombol aksi standar (camera/photo, video, voice note, song) dengan validasi limit & state aktif.
    - `MediaAttachmentPreviewList`: merender preview foto, thumbnail video, `VoiceNotePlayer`, dan `SongAttachmentCard` lengkap dengan tombol hapus/edit clip.
  - Refactor `ComposeScreen` dan `TweetDetailScreen` (reply composer) agar keduanya memakai komponen ini.
  - Perluas model `EntryReply` dan tabel `entry_replies` di DB v11 dengan kolom media yang setara (`video_paths`, `voice_note_path`, `voice_note_duration_ms`, `song_title`, `song_artist`, `song_artwork_url`, `song_preview_url`, `song_start_ms`, `song_end_ms`) serta tampilkan seluruh lampiran media pada setiap item reply di `TweetDetailScreen`.

---

### 4. Penyeragaman Snackbar / Toast (`DaeriToast`) di Seluruh Aplikasi
**Files:** `lib/core/widgets/daeri_toast.dart`, `lib/core/utils/update_checker.dart`, dan seluruh file di `lib/features/**` yang masih memanggil `ScaffoldMessenger.showSnackBar`

- **Masalah Saat Ini:** Sebagian notifikasi memakai `DaeriToast.show(...)` (mis. saat post daet), sedangkan bagian lain seperti `UpdateChecker._showSnack` ("aplikasi sudah versi terbaru") masih memakai `ScaffoldMessenger.of(context).showSnackBar(...)` sehingga tampilan, posisi, dan gaya teksnya berbeda.
- **Solusi:**
  - Audit seluruh codebase untuk `showSnackBar` dan migrasi 100% ke `DaeriToast.show(context, message: ..., type: ...)`.
  - Pastikan semua pesan di `UpdateChecker` (`daeri is already up to date (vX.Y.Z)`, error jaringan, dll.) konsisten lowercase, tanpa emoji, dan memakai `DaeriToast`.

---

### 5. Galeri Media Terupload (Foto & Video) di Profile
**Files:** `lib/features/profile/uploaded_media_screen.dart` (baru), `lib/features/profile/profile_screen.dart`, `lib/core/router.dart`

- **Penempatan:** Tambahkan card menu **`uploaded media`** di `ProfileScreen` tepat **di bawah card `achievements`** (mengikuti gaya card bersih tanpa subtitle semak).
- **Fitur `UploadedMediaScreen` (route `/profile/media`):**
  - Mengumpulkan seluruh file **foto dan video** yang masih valid di disk dari semua `entries` dan `entry_replies`, diurutkan dari yang terbaru.
  - Filter tab sederhana: `all | photos | videos` + counter jumlah item.
  - Tampilan grid 3 kolom dengan aspect ratio 1:1; item video menampilkan overlay ikon play & durasi.
  - Tap foto → buka `FullscreenImageViewer` (dengan tombol opsional `open daet` untuk menuju postingan asalnya).
  - Tap video → buka pemutar video fullscreen (`VideoAttachmentPlayer`).

---

### 6. Bersihkan Card Profile yang Semak (Sesuai Desain Baru)
**Files:** `lib/features/profile/profile_screen.dart`

- **Perubahan:**
  - Card **`daeri quest · lv. X`**: hapus baris subtitle (`power · raid keys · gear`), tampilkan judulnya saja agar bersih dan tidak penuh.
  - Card **`achievements · X/20 (Y pts)`**: hapus deretan chip preview badge di bawah judul, tampilkan judulnya saja.
  - Card **`uploaded media`** (baru, di bawah `achievements`): tampilkan judul bersih yang senada.

---

### 7. Hapus Semua `Emoji + Teks` & Tanda Checklist (`✓`) pada UI
**Files:** Seluruh `lib/features/**`, `lib/core/widgets/**`, `lib/core/utils/**`, `lib/core/models/**` (label UI)

- **Masalah Saat Ini:** Banyak string UI menggabungkan teks dengan emoji (`emoji + text` seperti `daeri quest ⚔️`, `shop 🛒`, `keep key ✨`, `backup zip ready 🌸`, `victory! 🎉`) dan tanda `✓` (`equipped ✓`, `cleared ✓`, `ready ✓`), sehingga terasa terlalu ramai dan mirip output *generative AI*.
- **Solusi:**
  - Audit dan bersihkan seluruh string UI di aplikasi:
    - Hapus seluruh `emoji + text` dari judul AppBar, label tombol, tab, snackbar/toast, dialog konfirmasi, badge status, dan teks narasi RPG.
    - Emoji **tetap boleh dipakai jika standalone** (berdiri sendiri di widget terpisah sebagai ikon, misal `🏆` / `⚔️` / `🌱` di slot `leading` card Profile atau avatar).
    - Hapus simbol `✓` / `✅` dari seluruh teks tombol dan status (mis. `equipped ✓` → `equipped`, `ready ✓` → `ready`, `cleared ✓` → `cleared`, `max level ✓` → `max level`), lalu bedakan status lewat warna fill/border atau ikon vektor halus bila perlu.
  - Perbarui unit/widget test yang sebelumnya memeriksa string `emoji + text` atau `✓`.

---

### 8. Fitur Baru: Expense Tracker (Khusus Pencatatan Pengeluaran)
**Files:** `lib/core/models/expense_models.dart` (baru), `lib/core/providers/expense_provider.dart` (baru), `lib/core/database/database_helper.dart`, `lib/features/expenses/expense_screen.dart` (baru), `lib/features/expenses/add_expense_sheet.dart` (baru), `lib/core/router.dart`, `lib/main.dart`, `lib/features/profile/profile_screen.dart` (atau `health_screen.dart`)

- **Ruang Lingkup:** Pencatatan **pengeluaran saja** (tanpa pencatatan pemasukan/income), 100% offline-first di SQLite dan otomatis ikut ter-backup di `.zip`.
- **Database Schema (DB v11):**
  - Tabel **`expenses`**:
    - `id TEXT PRIMARY KEY`
    - `amount INTEGER NOT NULL` *(nominal pengeluaran, mis. dalam rupiah)*
    - `title TEXT NOT NULL` *(deskripsi singkat, mis. `iced matcha latte`)*
    - `category_id TEXT NOT NULL` *(mis. `food`, `transport`, `shopping`, `bills`, `health`, `entertainment`, `coffee`, `other`)*
    - `payment_method TEXT NOT NULL DEFAULT 'qris'` *(`cash`, `qris`, `transfer`, `ewallet`, `card`)*
    - `note TEXT` *(catatan tambahan opsional)*
    - `spent_at INTEGER NOT NULL` *(tanggal & waktu transaksi)*
    - `created_at INTEGER NOT NULL`
  - Tabel **`expense_categories`** (opsional / seeded default agar user bisa tambah kategori custom):
    - `id TEXT PRIMARY KEY, name TEXT NOT NULL UNIQUE, icon_name TEXT NOT NULL, color INTEGER NOT NULL`
  - `SharedPreferences`: `expense_monthly_budget` (INTEGER, opsional batas pengeluaran bulanan).
- **Fitur Lengkap:**
  1. **Ringkasan Pengeluaran & Navigasi Bulan:**
     - Header pemilih bulan (`< dec 2026 >`) dengan total pengeluaran bulan terpilih, total hari ini, dan rata-rata harian.
     - **Monthly Budget Bar (Opsional):** User dapat mengatur batas anggaran bulanan; tampilkan progress bar terpakai (`Rp 640.000 / Rp 1.500.000`) dengan perubahan warna pastel saat mendekati (`>= 80%`) atau melewati batas (`> 100%`).
  2. **Breakdown per Kategori:**
     - Ringkasan visual proporsi pengeluaran per kategori (horizontal stacked bar / bar per kategori dengan persentase & nominal) yang bisa ditap untuk langsung memfilter daftar transaksi.
  3. **Tambah, Edit & Hapus Pengeluaran (`AddExpenseSheet`):**
     - Input nominal dengan pemisah ribuan otomatis (`Rp`), nama pengeluaran, pilihan chip kategori (ikon vektor + warna pastel, tanpa emoji), metode pembayaran, pemilih tanggal & waktu (default hari ini), dan catatan opsional.
     - Tap item transaksi untuk edit atau hapus (dengan konfirmasi dialog).
  4. **Daftar Transaksi Terkelompok per Tanggal + Search & Filter:**
     - Daftar pengeluaran dikelompokkan berdasarkan hari (`today`, `yesterday`, `dec 4, 2026`) lengkap dengan subtotal harian.
     - Search bar (cari judul/catatan), filter kategori, filter metode pembayaran, dan sort (`newest`, `highest amount`, `lowest amount`).
  5. **Export Ringkasan Pengeluaran:**
     - Tombol export laporan bulanan ke teks/Markdown/CSV via `share_plus` (selaras dengan fitur export siklus).
  6. **Akses Masuk:**
     - Daftarkan route `/expenses` di `router.dart` dan tambahkan shortcut card **`expenses`** di `ProfileScreen` (atau tab/akses cepat di `HealthScreen`).

---

### 9. Daeri Quest Upgrade: Konsistensi Border Filter Chip, Dynamic Hero Pixel Avatar, Katalog Item Lebih Banyak & Animasi Fight
**Files:** `lib/features/quest/quest_screen.dart`, `lib/features/quest/boss_battle_sheet.dart`, `lib/core/widgets/pixel_sprites.dart`, `lib/core/models/rpg_models.dart`, `lib/features/quest/quest_shop_sheet.dart`

- **1. Konsistensi Border Radius Filter Chip (`all`, `weapon`, `armor`, `charm`, `companion`):**
  - Samakan radius `_SlotChip` di `QuestScreen` dengan `PixelButton` (`BorderRadius.circular(10)`) agar tidak lagi tajam (`3px`) dibanding komponen lainnya (`PixelBox: 14px`, `PixelButton: 10px`). *(Sudah langsung diterapkan di `quest_screen.dart`.)*
- **2. Dynamic Hero Pixel Avatar (Menyesuaikan Gear yang Dipakai):**
  - Avatar pixel hero di sisi kiri Hero Banner (`lv · power · star shards · keys`) dan di arena `BossBattleSheet` tidak lagi statis, melainkan dirender secara dinamis melalui **`DynamicHeroPixelSprite`** (`CustomPainter` berlapis) mengikuti `rpg.equippedBySlot`:
    - **Armor (`GearSlot.armor`):** mengubah warna & siluet baju/jubah/cardigan/robe hero.
    - **Weapon (`GearSlot.weapon`):** merender senjata yang sedang dipakai di tangan hero (wand, parasol, staff, katana, bow, dll.).
    - **Charm (`GearSlot.charm`):** menambahkan aksen aura/kalung/kristal melayang di sekitar hero.
    - **Companion (`GearSlot.companion`):** menampilkan sprite pet kecil di samping kaki hero (mochi bunny, sleepy kitten, sprout spirit, dll.).
- **3. Perbanyak Katalog Item & Gear (`kGearTemplates`):**
  - Tambah variasi gear secara signifikan di seluruh 4 slot (dari 12 item → **28–32 item**, masing-masing memiliki `PixelSprite` & visual layer sendiri):
    - **Weapons (7–8):** tambah mis. `sakura katana`, `honeycomb bow`, `lavender lantern`, `crystal dagger`, `bubble tea mace`.
    - **Armor (7–8):** tambah mis. `starlight hoodie`, `matcha kimono`, `petal mantle`, `velvet cape`, `knit sweater`.
    - **Charms (7–8):** tambah mis. `lucky clover`, `starlight bell`, `aurora brooch`, `paper crane`, `dreamcatcher`.
    - **Companions (7–8):** tambah mis. `cloud puppy`, `teacup fox`, `star owl`, `strawberry frog`, `sleepy shiba`.
  - Tambah opsi item baru di `QuestShopSheet` (mis. `dungeon key`, `weapon crate`, `armor crate`).
- **4. Animasi Fight yang Lebih Hidup di `BossBattleSheet` *(Disarankan dieksekusi dengan model Claude / Neon)*:**
  - Gunakan `DynamicHeroPixelSprite` (hero tampil lengkap dengan gear & companion yang dipakai) berhadapan dengan sprite boss.
  - **Attack Trajectory & Impact VFX:** animasi lunge melengkung saat menyerang, slash arc / magic star burst `CustomPainter` saat serangan mengenai target (efek burst emas lebih besar & dramatis saat `CRIT!`).
  - **Hit Feedback & Shake:** efek getar (*shake*) pada kartu/target yang terkena serangan, flash putih/merah, serta floating pixel damage popup (`-24`, `crit! -52`) yang melayang naik dan memudar.
  - **Smooth HP Bar + Damage Trail:** transisi HP bar mulus dengan bar putih/pink tertinggal sesaat setelah terkena damage, plus animasi selebrasi pixel confetti & hero meloncat saat menang.

---

## Part 5 — UI Redesign & Declutter: Profile, Settings & Daeri Quest

> [!IMPORTANT]
> Seluruh redesign di Part 5 wajib mempertahankan tema **cute / cozy pastel** khas Daeri sambil mematuhi penuh aturan di atas: **lowercase only**, **no `emoji + text`**, **no checkmark (`✓`)**, dan **standalone emoji** hanya jika berdiri sendiri sebagai elemen visual terpisah.

### 1. Redesign Menyeluruh `ProfileScreen` *(Prinsip: UX >> UI)*
**Files:** `lib/features/profile/profile_screen.dart`

- **Masalah Saat Ini:** Tumpukan 5 card shortcut vertikal (`my little plant`, `daeri quest`, `achievements`, `uploaded media`, `expenses`) diikuti `about me` & `interests` membuat halaman terlalu panjang untuk di-scroll, padahal `quest` sudah memiliki tab tersendiri di bottom bar.
- **Keputusan Desain (1-Tap Access Tanpa Duplikasi):**
  - **Hapus Duplikat `daeri quest`:** Karena `quest` sudah ada di bottom navigation bar (`home · health · quest · media · profile`), hapus card shortcut `daeri quest` dari `ProfileScreen` agar tidak redundan.
  - **2×2 Cute Pastel Grid (`my little plant` · `achievements` · `uploaded media` · `expenses`):** Gunakan grid 2×2 langsung di bawah Hero Profile Card (tanpa sub-tab tambahan agar semua fitur tetap **1-tap access**). Tiap tile hanya menampilkan ikon pastel + label singkat 1–2 kata (plus indikator status tipis bila perlu, mis. badge titik saat plant siap panen), tanpa subtitle atau chevron yang penuh.
  - **Hero Profile Card + About Me & Interests:** Dengan grid 2×2 yang ringkas, tinggi halaman berkurang >50% sehingga `about me` & `interests` langsung terlihat rapi di layar utama tanpa scroll jauh.

---

### 2. Redesign Menyeluruh `SettingsScreen`
**Files:** `lib/features/settings/settings_screen.dart`

- **Masalah Saat Ini:** Campuran antara tombol penuh, teks penjelasan panjang, dan card dengan gaya berbeda-beda membuat `SettingsScreen` terasa penuh dan kurang seragam.
- **Solusi (Grouped Cute Pastel Settings):**
  - Gunakan pola **grouped rounded cards** yang konsisten untuk semua seksi, dengan ikon lingkaran pastel seragam di kiri, label singkat lowercase di tengah, dan kontrol/chevron rapi di kanan:
    1. **profile:** kartu ringkas akun (avatar, display name, `@handle`) dengan aksi cepat edit.
    2. **reminders:** `plant watering`, `habit check-in`, dan `cycle prediction` — masing-masing menampilkan pill jam pastel yang bisa ditap + toggle switch tanpa teks panjang.
    3. **data & storage:** `export backup`, `restore backup`, `clean unused media`, dan `export cycle summary` dalam list tile seragam (status ukuran sampah tampil sebagai badge kecil, bukan paragraf panjang).
    4. **app:** versi aplikasi + `check for updates` dalam satu grup card yang bersih.

---

### 3. Declutter & Redesign `QuestScreen` (`daeri quest`)
**Files:** `lib/features/quest/quest_screen.dart`, `lib/features/quest/quest_shop_sheet.dart`, `lib/features/quest/gear_detail_sheet.dart`

- **Masalah Saat Ini:** Halaman `daeri quest` terlalu semak dan terlalu banyak tulisan dalam satu scroll panjang (Hero Banner padat teks + 4 slot equipped + Weekly Raid + 4 Dungeon Stages + tombol utility + filter + Gear Bag semua bertumpuk sekaligus).
- **Solusi (Ringkas, Visual-First & Berbasis Sub-Tab):**
  - **Hero Header Ringkas & Visual:**
    - Kiri: `DynamicHeroPixelSprite` (dinamis sesuai gear terpasang).
    - Kanan: `lv. X` + angka `power` besar + bar EXP tipis (tanpa baris teks panjang).
    - Baris bawah header: 3 mini-badge ikon+angka kompak (`PixelSprite` `star_shard`, `dungeon_key`, `raid_key` + angka saja, bukan teks `120 shards · 3/20 d-keys · 1/10 r-keys`) dan 4 stat mini (`atk`, `hp`, `def`, `crit`) yang ramping.
  - **Pecah Halaman dengan 2 Sub-Tab Pill (`battle` | `gear`):**
    - **Tab `battle`:** Fokus hanya pada **Weekly Raid** (dengan tombol kecil `craft key` saat punya >= 5 dungeon keys) dan **Dungeon Stages** (Stage 1–4).
    - **Tab `gear`:** Fokus hanya pada **4 Equipped Slots** (ringkas, ikon + nama saja, tap untuk detail) dan **Gear Bag** (filter slot `all | weapon | armor | charm | companion` + tombol kompak `auto-equip` & `salvage`).
  - **Kurangi Teks di Card Boss & Gear:**
    - **Boss Card:** cukup tampilkan sprite boss, nama boss, 1 pill status warna (`rec 120` hijau jika siap / kuning jika berisiko), dan tombol `fight` / `raid`. Detail reward (`exp`, `shards`, `defeats`) diringkas seminimal mungkin agar tidak penuh teks.
    - **Gear Card:** cukup sprite, nama + level, dot/pill warna rarity, dan 1 tombol `equip` / `equipped` — detail perbandingan stat & upgrade cukup di `GearDetailSheet` saat ditap.

---

## Part 6 — Perubahan DB Schema, Assets, Packages & Urutan Pengerjaan

### 1. Database (`database_helper.dart` — sudah di `version: 11`)
- **`entries` (ALTER TABLE):**
  - `video_paths TEXT` *(JSON array path video lokal)*
  - `song_end_ms INTEGER` *(batas akhir klip lagu dinamis)*
- **`entry_replies` (ALTER TABLE):**
  - `video_paths TEXT`
  - `voice_note_path TEXT`
  - `voice_note_duration_ms INTEGER`
  - `song_title TEXT`, `song_artist TEXT`, `song_artwork_url TEXT`, `song_preview_url TEXT`, `song_start_ms INTEGER NOT NULL DEFAULT 0`, `song_end_ms INTEGER`
- **`health_tags` (CREATE TABLE):**
  - `id TEXT PRIMARY KEY, name TEXT NOT NULL UNIQUE, color INTEGER NOT NULL, created_at INTEGER NOT NULL`
- **`todos` & `habits` (ALTER TABLE):**
  - `tags TEXT NOT NULL DEFAULT '[]'`
- **`expenses` & `expense_categories` (CREATE TABLE):**
  - `expenses`: `id, amount, title, category_id, payment_method, note, spent_at, created_at`
  - `expense_categories`: `id, name, icon_name, color`

### 2. Packages (`pubspec.yaml`)
- **Sudah terpasang:** `archive`, `file_picker`, `share_plus`, `just_audio`, `record`, `gal`, `image_picker`, `package_info_plus`, `lucide_icons_flutter`.
- **Tambahan untuk Part 3:**
  - `video_player` (putar attachment video inline & fullscreen)
  - `flutter_local_notifications` + `timezone` (Daily reminders untuk plant, habit, & cycle)

### 3. Urutan Pengerjaan yang Direkomendasikan

```mermaid
flowchart TD
    A["Batch A — Part 1 [SELESAI]"] --> B["Batch B — Part 2 [SELESAI]"]
    B --> C["Batch C–E — Part 3 & Part 4 [SELESAI]"]
    C --> D["Batch F — Part 5 UI Redesign & Declutter\n(Redesign Profile bento/grid, Settings grouped pastel,\nDeclutter Daeri Quest dengan sub-tab battle | gear)"]
    D --> E["Part 8 — Backlog Eksekusi Nanti"]
```

1. **Batch C–E (Part 3 & Part 4):** **SELESAI**
2. **Batch F (Part 5 — UI Redesign & Declutter):**
   - Redesign menyeluruh `ProfileScreen` (layout bento/grid cute, bersih, tanpa teks semak).
   - Redesign menyeluruh `SettingsScreen` (grouped pastel cards seragam untuk profile, reminders, data & storage, app).
   - Declutter `QuestScreen` (Hero header visual-first ringkas, pecah sub-tab `battle | gear`, minimalkan teks pada boss card & gear card).

---

## Part 8 — Usulan Fitur Standar Lainnya per Modul (Backlog)

| Modul | Usulan Fitur Standar | Manfaat Utama |
|---|---|---|
| **Journal / Daets** | **1. Pin Daet**<br>**2. "On This Day" Memories**<br>**3. Filter Feed by Media/Mood + Calendar Jump** | Pin daet favorit di atas; kenangan tanggal sama tahun lalu; cari cepat khusus daet ber-foto/lagu/VN. |
| **To-Do List** | **1. Subtasks (Checklist Bertingkat)**<br>**2. Recurring To-Do** (harian/mingguan/bulanan)<br>**3. Focus Timer / Pomodoro** nempel ke task | Pecah tugas besar jadi langkah kecil; tugas rutin otomatis muncul lagi; timer fokus 25m yang bisa kasih bonus EXP di RPG. |
| **Habits** | **1. Streak Freeze / Rest Day**<br>**2. Target Counter** (mis. `5/8` gelas, bukan cuma ya/tidak)<br>**3. Jadwal Hari Tertentu** (mis. Sen–Jum) | Streak tidak hangus saat sakit/istirahat; cocok untuk habit bertahap; tidak memaksa semua habit wajib tiap hari. |
| **Cycle Tracker** | **1. Daily Symptom Quick-Log** (di luar hari haid)<br>**2. Riwayat & Perbandingan Panjang Siklus**<br>**3. Tips Fase & Fertile Window Highlight** | Catat kram/PMS/mood harian meski belum mulai periode baru; lihat perbandingan panjang siklus antar bulan. |
| **Mood Tracker** | **1. Year in Pixels / Monthly Mood Grid**<br>**2. Multi Check-in per Hari + Activity Tags**<br>**3. Grafik Tren & Korelasi Siklus** | Visual kalender warna emosi bulanan; bisa catat mood pagi & malam; lihat hubungan mood/energi dengan fase siklus. |
| **Media Diary** | **1. Yearly Media Wrapped / Stats** | Rekap statistik tontonan & bacaan tahunan (jumlah judul, rata-rata rating, genre favorit). |
| **Plant & Garden** | **1. Kustomisasi Pot & Rak (Pot Skins)**<br>**2. Daily Care Mini-Action** (*sunbath / mist* selain siram) | Variasi visual koleksi lebih kaya dari sekadar jenis bunga dan interaksi harian lebih hidup. |
| **Profile & Settings** | **1. App Lock (PIN / Biometric `local_auth`)**<br>**2. Pilihan Tema Warna / Cozy Dark Mode** | Privasi diary & cycle tracker terjaga; kenyamanan baca malam hari. |
| **Daeri Quest (RPG)** | **1. Daily Bounty Board** (3 misi acak harian)<br>**2. Gear Set Bonus** (bonus stat jika pakai set bertema sama) | Arah misi harian lebih jelas; memberi variasi strategi build equipment selain sekadar angka power tertinggi. |
