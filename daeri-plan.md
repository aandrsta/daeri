# Daeri — Implementation Plan

> [!NOTE]
> **Status Terkini:**
> - **Phase 2 & Batch 1–4** (Song Clip Trimmer v1, Fix Card To-Do, Plant Harvest & Gacha, Achievements & Badges, pondasi Mini RPG *Daeri Quest*): **SELESAI**
> - **Part 1** (UX Polish, Home Scroll-Top, Media Review Redesign, Backup/Restore `.zip`, Orphan Cleaner, Export Siklus, Auto-save Draft): **SELESAI**
> - **Part 2** (Daeri Quest RPG Overhaul, Combat Rebalance, XP Toast & Raid Key Popup, Star Shard Shop, GearDetailSheet): **SELESAI**
> - **Part 3** (Video Attachment, Local Daily Reminders, Edit To-Do & Habit, Mood Tab di HealthScreen, Shared Health Tags + Sort/Filter): **SELESAI**
> - **Part 4** (Dungeon Key vs Raid Key 5:1, Dynamic Song Range Trimmer, Reusable Media Composer, `DaeriToast`, Uploaded Media Gallery, UI Cleanup, Expense Tracker, Dynamic Hero Pixel Avatar & Animasi Fight): **SELESAI**
> - **Part 5** (UI Redesign & Declutter: Profile 2×2 Pastel Grid, Settings Grouped Pastel Cards, QuestScreen Sub-Tab `battle | gear`): **SELESAI**
> - **Part 8** (Seluruh Fitur Standar per Modul: Journal Pin/On This Day/Filters, To-Do Subtasks/Recurring/Pomodoro, Habits Freeze/Counter/Schedule, Cycle Quick-Log/History/Tips/Fertile, Mood Pixels/Multi Check-in/Insights, Media Wrapped, Plant Pot Skins & Sunbath/Mist, App Lock PIN/Biometric & Cozy Dark Mode/Accents, RPG Daily Bounty Board & Gear Set Bonus): **SELESAI**
> - **Part 9** (Bug Fixes, Dark Mode Accessibility Overhaul, Hapus Accent Color, Fix Gap Health/Mood, Seragamkan Icon AppBar & Edit Review, Reply `+` Drawer, Video Pill Color, AppBar `daeri` + `quest`): **SELESAI**
> - **Part 10** (Garden Rebalance + Mist/Sunbath Items, Hard Mode Economy & Drop Rate, New Items/Plants/Bounties, World Book / Codex + Pindah Herbarium, Gear/Companion Rating Merge & Fusion System): **PLANNED**
> - Detail implementasi Part 1–4 & Part 6 diarsipkan di [daeri-history.md](daeri-history.md). Database saat ini berada di `version: 12` (akan naik ke `version: 13` di Part 10).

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

## Part 5 — UI Redesign & Declutter: Profile, Settings & Daeri Quest [SELESAI]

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

## Part 8 — Usulan Fitur Standar Lainnya per Modul [SELESAI]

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


---

## Part 9 — Bug Fixes, Dark Mode Accessibility Overhaul & UI Polish [SELESAI]

> [!IMPORTANT]
> Seluruh perbaikan di Part 9 wajib mematuhi aturan UI Daeri: **lowercase only**, **no `emoji + text`**, **no checkmark (`✓`)** pada teks UI, zero warning `flutter analyze`, dan memusatkan seluruh warna adaptif di `lib/core/theme/` agar tidak ada warna hardcoded yang merusak dark mode.

### 1. Perbaikan Menyeluruh Dark Mode & Aksesibilitas UI
**Root Cause di Codebase:**
- `AppTextStyles` (`lib/core/theme/app_text_styles.dart`) meng-hardcode `color: AppColors.textPrimary` (`#3D2B3D`), `textSecondary`, dan `textHint` pada setiap konstanta `TextStyle`, sehingga widget yang memanggil `AppTextStyles.*` secara langsung mengabaikan `ThemeData.textTheme` dan menampilkan teks gelap di atas background gelap (`darkBg: #2A1A2E`, `darkCard: #3D2648`).
- `PixelText.style()`, `PixelBox`, `PixelButton`, dan `PixelProgressBar` (`lib/core/widgets/pixel_ui.dart`) meng-hardcode default warna light mode (`AppColors.cardBg`, `AppColors.textPrimary`, `AppColors.pixelShadow`).
- Shared widgets (`lib/core/widgets/widgets.dart`) seperti `DaeriSegmentBar`, `DaeriFilterChip`, `DaeriSheetHandle`, `showDaeriBottomSheet`, `MoodBubble`, `DaeriSectionHeader`, `DaeriEmptyState` serta banyak screen & bottom sheet (`daet_detail_screen.dart`, `mood_screen.dart`, `media_screen.dart`, `media_detail_screen.dart`, `media_review_widgets.dart`, `plant_screen.dart`, `quest_screen.dart`, `quest_shop_sheet.dart`, `gear_detail_sheet.dart`, `boss_battle_sheet.dart`, `settings_screen.dart`, `profile_screen.dart`, `compose_screen.dart`, `todo_tab.dart`, `habits_screen.dart`, `cycle_tab.dart`, `expense_screen.dart`, `badges_screen.dart`, `tweet_card.dart`, `simple_markdown.dart`, `emoji_picker_sheet.dart`, `media_attachment_composer.dart`) masih meng-hardcode `AppColors.cardBg`, `AppColors.scaffoldBg`, `AppColors.divider`, `AppColors.textPrimary`, dan `Colors.white`.
- `lib/main.dart` meng-hardcode `statusBarIconBrightness: Brightness.dark`, sehingga ikon status bar hilang/sulit dibaca saat dark mode.

**Rencana Perbaikan:**
- **Semantic Brightness-Aware Colors (`lib/core/theme/app_colors.dart` & `app_theme.dart`):**
  - Tambahkan `DaeriColorScheme` / extension `BuildContext.daeriColors` (atau `AppColors.of(context)`) yang otomatis memilih token light/dark: `scaffoldBg`, `cardBg`, `surfaceAlt`, `divider`, `textPrimary`, `textSecondary`, `textHint`, `pixelBorder`, `pixelShadow`, `pixelBarBg`, `overlayScrim`.
  - Audit kontras palet dark mode agar memenuhi **WCAG AA (>= 4.5:1)** untuk teks utama & sekunder: pertajam pemisahan antara `darkBg` (`#1F1524`), `darkCard` (`#2E2036`), `darkSurfaceAlt` (`#3B2945`), `darkDivider` (`#4B3556`), `darkText` (`#F7EFFA`), `darkTextSub` (`#C9B3D6`), dan `darkTextHint` (`#9A82AA`).
- **Context-Aware Typography (`lib/core/theme/app_text_styles.dart` & `lib/core/widgets/pixel_ui.dart`):**
  - Hapus hardcoded `color` dari base `AppTextStyles` untuk gaya utama (atau sediakan `AppTextStyles.of(context)` / arahkan `ThemeData.textTheme` agar `DefaultTextStyle` otomatis menerapkan `textPrimary` di light mode dan `darkText` di dark mode).
  - Buat `PixelText.style(context: ...)` / `PixelText.of(context, ...)` dan ubah default parameter `PixelBox`, `PixelButton`, `PixelProgressBar` menjadi nullable (`Color?`) yang jatuh ke `context.daeriColors` di `build()`.
- **Migrasi Shared Widgets & Seluruh Screen:**
  - Ubah `showDaeriBottomSheet` agar default `backgroundColor` mengambil `context.daeriColors.cardBg`.
  - Ganti seluruh pemakaian `AppColors.cardBg`, `AppColors.scaffoldBg`, `AppColors.divider`, `AppColors.textPrimary`, `AppColors.textSecondary`, `AppColors.textHint`, dan `Colors.white` (pada container/pill/input/sheet) dengan token dari `context.daeriColors`.
  - Pastikan warna aksen pastel pada badge/chip/pill di dark mode memakai opacity & foreground terang yang tetap kontras dan nyaman dibaca.
- **Dynamic Status Bar (`lib/main.dart` & `app_theme.dart`):**
  - Set `systemOverlayStyle` di `AppTheme.light.appBarTheme` (`Brightness.dark` icon) dan `AppTheme.dark.appBarTheme` (`Brightness.light` icon), serta hapus hardcode global `Brightness.dark` yang menimpa dark mode.

---

### 2. Hapus Fitur Accent Color (Gunakan Theme Default Daeri)
**Files:** `lib/core/theme/app_theme.dart`, `lib/core/providers/providers.dart`, `lib/features/settings/settings_screen.dart`, `lib/main.dart`

- Hapus `accentPalettes`, `_paletteFor`, `lightFor(String)`, dan `darkFor(String)` dari `AppTheme`; pertahankan hanya `AppTheme.light` dan `AppTheme.dark` dengan palet default Daeri (`dustyRose` / `roseDark` & `lavender`).
- Hapus state `_accentTheme`, getter `accentTheme`, dan method `setAccentTheme` dari `SettingsProvider` (biarkan key lama `accent_theme` di tabel `settings` diabaikan agar aman untuk user lama).
- Hapus baris pemilih `accent color` di seksi `appearance` pada `SettingsScreen`, sisakan hanya `DaeriSegmentBar` (`light | dark | system`).
- Update `MaterialApp.router` di `lib/main.dart` menjadi `theme: AppTheme.light` dan `darkTheme: AppTheme.dark`.

---

### 3. Fix Gap Besar antara Filter Health (`to-do | habits | mood | cycle`) dan Sub-Filter Mood (`check-in | pixels | insights`)
**Files:** `lib/features/health/health_screen.dart`

- **Root Cause:** `AnimatedSwitcher` pada `HealthScreen` (baris 56–70) memakai `layoutBuilder` bawaan Flutter yaitu `Stack(alignment: Alignment.center)`. Saat sub-tab `MoodScreen` (misal `insights`) memiliki konten pendek di dalam `SingleChildScrollView`, tinggi scroll view menyusut dan otomatis diposisikan di **tengah vertikal** area `Expanded`, sehingga muncul ruang kosong besar di bawah `DaeriSegmentBar` utama.
- **Solusi:**
  - Tambahkan custom `layoutBuilder` dengan `alignment: Alignment.topCenter` pada `AnimatedSwitcher` di `HealthScreen` (dan bungkus/pastikan child tab mengisi penuh ke atas dengan `Align(alignment: Alignment.topCenter)` atau `SizedBox.expand`), sehingga sub-filter `check-in | pixels | insights` selalu menempel rapi tepat di bawah segment bar utama pada seluruh kondisi data.

---

### 4. Seragamkan Warna Icon di Tiap AppBar
**Files:** `lib/core/theme/app_theme.dart`, `lib/features/home/home_screen.dart`, `lib/features/media/media_screen.dart`, `lib/features/profile/profile_screen.dart`, `lib/features/plant/plant_screen.dart`

- **Masalah Saat Ini:** Di `HomeScreen`, icon AppBar berwarna gelap/hitam (mengikuti `Theme.of(context).iconTheme.color`), sedangkan di `MediaScreen` icon `media wrapped` (`CupertinoIcons.chart_bar_alt_fill`) dan di `PlantScreen` icon `customize pot & shelf` (`CupertinoIcons.paintbrush_fill`) di-hardcode pink (`AppColors.roseDark`), dan di `ProfileScreen` icon di-hardcode `AppColors.textPrimary`.
- **Solusi:**
  - Definisikan `actionsIconTheme` dan `iconTheme` secara eksplisit di `AppTheme.light` (`AppColors.textPrimary`) dan `AppTheme.dark` (`AppColors.darkText`).
  - Hapus seluruh override `color: AppColors.roseDark` dan `color: AppColors.textPrimary` pada icon AppBar di `media_screen.dart`, `plant_screen.dart`, `profile_screen.dart`, dan seluruh screen lainnya agar semua icon AppBar seragam 100% di seluruh aplikasi (termasuk otomatis adaptif saat dark mode). Warna aksen `roseDark` hanya digunakan sebagai penanda *active filter state* (misal filter aktif di Home).

---

### 5. Perbaikan Form Replies (Tombol `+` Expandable) & Samakan Warna Pill Video
**Files:** `lib/features/home/daet_detail_screen.dart`, `lib/features/compose/compose_screen.dart`, `lib/core/widgets/media_attachment_composer.dart`

- **Form Replies (`daet_detail_screen.dart`):**
  - Kembalikan layout bottom reply input bar menjadi 1 baris bersih: `[tombol +] [TextField] [Send]`.
  - Tambahkan state `_showReplyTools` (`bool`, default `false`). Saat tombol **`+`** (`CupertinoIcons.add`, beranimasi menjadi `CupertinoIcons.xmark` saat terbuka) ditap, barulah munculkan tray/baris toolbar di atas input yang menampilkan `MediaAttachmentToolbar` (`camera`, `photo`, `video`, `voice note`, `song`) + tombol markdown (`B`).
  - Otomatis tutup tray saat reply terkirim (atau tetap tampilkan `MediaAttachmentPreviewList` selama masih ada lampiran terpilih).
- **Warna Pill Video (`compose_screen.dart`):**
  - Ubah warna pill tombol video (saat ini `AppColors.lavender` / `AppColors.lavenderDark`) menjadi **`AppColors.dustyRose` / `AppColors.roseDark`** agar seragam penuh dengan 4 pill lampiran lainnya (`camera`, `photo`, `voice note`, `song`).

---

### 6. Samakan Icon `edit review` dengan Icon `edit profile`
**Files:** `lib/features/media/media_review_widgets.dart`

- Ubah icon tombol `edit review` pada `MediaReviewDaetCard` (saat ini `CupertinoIcons.pencil`) menjadi **`Icons.edit_rounded`** agar identik dengan icon `edit profile` di `ProfileScreen`.

---

### 7. Redesign AppBar `daeri quest` (`daeri` Default Font + `quest` Monospace)
**Files:** `lib/features/quest/quest_screen.dart`

- Ubah `title` AppBar `QuestScreen` menjadi kombinasi dua gaya tipografi dalam `Text.rich` (atau `Row` dengan `CrossAxisAlignment.baseline`) dan `centerTitle: false` / konsisten:
  - `'daeri'` menggunakan font default brand (`AppTextStyles.displayMedium`, Nunito `w800`, `color: AppColors.roseDark`, `letterSpacing: -0.5` — sama dengan Home, Health, Media, Profile).
  - `'quest'` menggunakan `PixelText.style` (`monospace`, `fontWeight: FontWeight.w800`, ukuran proporsional sedikit lebih kecil atau di dalam mini badge pixel tipis) dengan warna adaptif light/dark mode.

---

## Part 10 — Garden Rebalance, Hard Mode Economy, World Book (Codex) & Gear Merge/Fusion [PLANNED]

> [!NOTE]
> **Filosofi Balancing (Hard Mode Permanen):** Tidak perlu membuat pilihan tingkat kesulitan (`easy/normal/hard`). Seluruh drop rate, biaya upgrade, kurva EXP, dan syarat pertumbuhan tanaman disetel secara permanen pada tingkat yang **menantang & rewarding** agar setiap progress, item langka, dan koleksi benar-benar memotivasi konsistensi harian.

### 1. Garden Rebalance: Growth Stages & Mist/Sunbath sebagai Consumable Items
**Files:** `lib/core/models/plant_models.dart`, `lib/core/providers/plant_provider.dart`, `lib/features/plant/plant_screen.dart`, `lib/core/models/rpg_models.dart`, `lib/core/providers/rpg_provider.dart`, `lib/features/quest/quest_shop_sheet.dart`

- **Masalah Saat Ini:** Dengan `harvestThreshold = 21` sementara user mendapat 3 aksi gratis per hari (`water +1`, `sunbath +1`, `mist +1` = `+3/hari`), tanaman bisa dipanen hanya dalam 7 hari — terlalu mudah dan tidak selaras dengan target hard mode.
- **Perubahan Mekanik Care & Items:**
  - **Siram Harian (`water`):** Tetap menjadi aksi utama gratis 1×/hari (`+1 growth`, menjaga plant streak).
  - **Ubah `sunbath` & `mist` menjadi Consumable Garden Items** (tidak lagi tombol gratis harian; stok disimpan di `PlantProvider` & ikut dibackup):
    - **`morning mist`** *(ex-mist)*: `+1 growth` dan otomatis memulihkan tanaman yang layu (*revive wilted*) tanpa mereset streak. Bisa dipakai kapan saja selama punya stok (limit wajar mis. maks 1× per hari per jenis item atau bebas sesuai stok).
    - **`sunbeam bottle`** *(ex-sunbath)*: `+2 growth` + `+10 hero exp`. Lebih langka dari `morning mist`.
    - **`fertilizer ticket`**: tetap `+3 growth` atau `reroll seed`, namun syarat gratisnya diperketat dari setiap `10` → setiap **`15`** all-time waterings.
  - **Sumber Drop & Shop:**
    - Dijual di **Star Shard Shop** (`morning mist`: `20 shards`, `sunbeam bottle`: `35 shards`, `garden fertilizer`: `55 shards`).
    - Bisa **drop langsung** saat menyelesaikan To-Do/Habit, Daily Bounty, dan Dungeon Boss (lihat tabel Hard Mode di bawah).
- **Rebalance Growth Stages (`harvestThreshold: 21 → 30`):**
  - `seedling`: `0 – 4` waters
  - `sprout`: `5 – 11` waters
  - `growing`: `12 – 19` waters
  - `blooming`: `20 – 29` waters
  - `thriving` (siap panen): `30` waters (~1 bulan konsisten menyiram murni, atau ~18–22 hari dengan bantuan item drop/shop).
- **UI `PlantScreen`:**
  - Ganti 2 tombol gratis `sunbath` & `mist` dengan baris **Care Items** kompak (`morning mist ×N`, `sunbeam bottle ×N`, `fertilizer ×N`) + tombol cepat ke shop saat stok kosong.
  - Pindahkan grid **Herbarium** keluar dari `PlantScreen` ke **World Book (Codex)** — sisakan 1 card ringkas `world book · herbarium (X/Y)` yang langsung membuka World Book di tab `plants`.

---

### 2. Hard Mode Drop Rates, New Plants, New Gear/Items & New Bounties
**Files:** `lib/core/models/plant_models.dart`, `lib/core/providers/plant_provider.dart`, `lib/core/models/rpg_models.dart`, `lib/core/providers/rpg_provider.dart`, `lib/core/widgets/pixel_sprites.dart`, `assets/images/plants/*.svg`

#### A. Hard Mode Drop Rate & Progression Curve
| Mekanik | Nilai Lama | Nilai Baru (Hard Mode) |
|---|---|---|
| Task Reward EXP / Shards | `15 exp / 10 shards` | **`12 exp / 7 shards`** |
| Task Gear Drop Chance | `20%` | **`10%`** |
| Task Dungeon Key Drop Chance | `70%` | **`35%`** |
| Task Raid Key Drop Chance | `15%` | **`5%`** |
| Task Garden Item Drop Chance *(baru)* | — | **`12%`** (`8%` morning mist, `4%` sunbeam bottle) |
| Hero EXP Curve per Level | `100 * lv` | **`120 * lv + 20 * (lv - 1)²`** |
| Normal Gear Rarity Odds | C 55 / U 25 / R 13 / E 5 / L 2 | **C 64% / U 23% / R 9% / E 3.2% / L 0.8%** |
| Repeat Dungeon Boss Gear Drop | `45%` | **`18%`** (+ `15%` chance drop garden item / `star prism`) |
| Shop Mystery Box Odds (55 shards) | U 55 / R 30 / E 12 / L 3 | **U 64% / R 27% / E 7.5% / L 1.5%** |
| Shop Royal Star Chest Odds (160 shards) | R 58 / E 30 / L 12 | **R 70% / E 24% / L 6%** |
| Plant Gacha Rarity Odds | C 50 / R 30 / E 15 / S 5 | **C 58% / R 27% / E 12% / S 3%** |
| Plant Gacha Pity | Rare+ tiap 3, Epic+ tiap 5 | **Rare+ tiap 4, Epic/Secret tiap 8** |

#### B. Konten Baru: Plants (+6 Spesies → Total 15 Spesies + SVG Assets)
Tambahkan 6 file SVG baru di `assets/images/plants/` dan daftarkan di `kFlowerCatalog` (total 15 spesies = tepat 5 baris pada grid 3 kolom):
- **Common (+1):** `buttercup_bloom` (*warm pastel yellow petals*)
- **Rare (+2):** `blue_hydrangea` (*lush rain-kissed pastel blue cluster*), `wisteria_vine` (*cascading lavender twilight blooms*)
- **Epic (+2):** `camellia_ruby` (*velvet crimson-rose winter bloom*), `crystal_lotus` (*translucent pastel lotus floating on dew*)
- **Secret (+1):** `starlight_lily` (*iridescent nocturnal lily dusted with stardust*)

#### C. Konten Baru: RPG Gear, Set Baru, Consumables & Boss Stage 5
- **2 Gear Set Baru (+8 Gear Normal, semua dengan pixel sprite 12×12 baru di `pixel_sprites.dart`):**
  - **`lunar set`** *(fokus ATK & CRIT%)*: `crescent_scythe` (weapon), `midnight_mantle` (armor), `eclipse_amulet` (charm), `lunar_moth` (companion).
  - **`honey set`** *(fokus HP & DEF sustain)*: `honey_dipper_mace` (weapon), `beeswax_vest` (armor), `amber_locket` (charm), `bumble_bee` (companion).
- **8 Fusion-Exclusive Gear & Companions** *(hanya bisa didapat lewat Fusion Lab, tidak drop dari gacha biasa — detail di poin 4)*.
- **Item Shop / Drop Baru:**
  - `morning_mist` (20 shards) — `+1 plant growth & revive wilted`
  - `sunbeam_bottle` (35 shards) — `+2 plant growth & +10 exp`
  - `star_prism` (50 shards, juga rare drop 8% dari Boss/Raid) — katalis untuk **Fusion**
  - `companion_crate` (65 shards) & `charm_crate` (65 shards) — melengkapi `weapon_crate` & `armor_crate`
- **Dungeon Boss Stage 5 *(endgame target untuk hard mode)*:**
  - `eclipse_seraph` (`rec 1250`, HP `1900`, ATK `95`, DEF `32`, reward `280 exp / 220 shards`, drop chance `star_prism` lebih tinggi).

#### D. Daily Bounty Board Expansion (7 → 15 Misi Variatif)
Perluas `_bountyPool` di `RpgProvider` (dan lengkapi enum `BountyType` + hook `trackBounty` di modul terkait) agar misi harian lebih bervariasi & menantang:
1. `write 1 daet entry`
2. `post a daet with photo, song, or vn` *(baru)*
3. `complete 3 to-dos` *(target naik)*
4. `check off 3 habits` *(target naik)*
5. `log 2 mood check-ins today` *(baru)*
6. `water your plant`
7. `use 1 garden care item` *(baru)*
8. `win 2 dungeon battles` *(target naik)*
9. `challenge the weekly raid boss` *(baru)*
10. `finish 1 focus timer (25m)`
11. `finish 2 focus timers today` *(baru, reward lebih tinggi)*
12. `log 1 expense entry` *(baru)*
13. `log or update 1 media review` *(baru)*
14. `upgrade or merge 1 gear` *(baru)*
15. `clear a high-priority to-do` *(baru)*

*Setiap hari tetap diambil 3 bounty acak deterministik (1 ringan, 1 sedang, 1 menantang) dengan reward shards/EXP + 15% bonus drop item saat claim bounty.*

---

### 3. World Book / Compendium (`codex` — Items Log & Herbarium Terpadu)
**Files:** `lib/features/codex/codex_screen.dart` *(baru)*, `lib/core/models/codex_models.dart` *(baru)*, `lib/core/providers/codex_provider.dart` *(baru)*, `lib/core/database/database_helper.dart` (DB v13), `lib/core/router.dart`, `lib/features/plant/plant_screen.dart`, `lib/features/quest/quest_screen.dart`

- **Konsep RPG World Book:** Satu buku ensiklopedia terpadu yang mencatat seluruh koleksi dunia Daeri — baik yang **sudah di-unlock** (penuh warna, stats/lore, jumlah diperoleh, rarity & rating terbaik) maupun yang **belum di-unlock** (siluet gelap / `???` + petunjuk cara mendapatkan, mis. `drop: dungeon`, `plant gacha: secret`, atau `fusion recipe`).
- **Database Persistence (`version: 13`):**
  - Tambahkan tabel `codex_discoveries`:
    - `entry_type TEXT NOT NULL` (`'plant' | 'gear' | 'companion' | 'item'`)
    - `entry_id TEXT NOT NULL`
    - `first_unlocked_at INTEGER NOT NULL`
    - `times_obtained INTEGER NOT NULL DEFAULT 1`
    - `best_rarity TEXT`
    - `best_rating INTEGER NOT NULL DEFAULT 1`
    - `PRIMARY KEY (entry_type, entry_id)`
  - Saat migrasi `v12 → v13`, lakukan **auto-backfill** dari data `harvested_plants` dan `rpg_gear` yang sudah ada agar koleksi lama user tidak hilang. Gear yang sudah pernah didapat lalu di-salvage/di-fuse **tetap tercatat unlocked** di World Book!
- **Struktur UI `CodexScreen` (`/codex?tab=plants|gear|companions|items`):**
  - **Header Progress Card:** Total discovery `X / Y discovered (Z%)` + progress bar + ringkasan passive bonus RPG.
  - **4 Sub-Tab Pill (`DaeriSegmentBar`):**
    1. **`plants` (Herbarium):** Memindahkan seluruh grid Herbarium dari `PlantScreen` ke sini (15 spesies; tap card untuk melihat detail SVG, deskripsi, riwayat panen, atau hint jika masih terkunci).
    2. **`gear`:** Seluruh weapon, armor, & charm (termasuk gear *fusion-exclusive*), dengan filter slot opsional & badge `best rarity / ★rating`.
    3. **`companions`:** Seluruh companion normal + companion hasil fusion, menampilkan sprite pixel, rating tertinggi, dan petunjuk resep jika masih terkunci.
    4. **`items`:** Daftar semua item & material (`star shard`, `dungeon key`, `raid key`, `fertilizer ticket`, `morning mist`, `sunbeam bottle`, `star prism`, `chests & crates`) beserta fungsi dan jumlah total pernah diperoleh.
- **Pintu Akses:**
  - Tombol `codex` di `QuestScreen` (sebelah tombol `shop` di AppBar).
  - Shortcut card `herbarium · open world book` di `PlantScreen` (langsung buka `/codex?tab=plants`).

---

### 4. Sistem Gear/Companion Rating Merge (Duplikat) & Fusion Lab (`A + B`)
**Files:** `lib/core/models/rpg_models.dart`, `lib/core/providers/rpg_provider.dart`, `lib/core/database/database_helper.dart` (DB v13), `lib/features/quest/gear_detail_sheet.dart`, `lib/features/quest/fusion_sheet.dart` *(baru)*, `lib/features/quest/quest_screen.dart`

#### A. Duplicate Merge → Star Rating (`★1` sampai `★5`)
- **Schema (`rpg_gear` di DB v13):** Tambah kolom `rating INTEGER NOT NULL DEFAULT 1` (`1..5`).
- **Mekanik Merge:**
  - Berlaku untuk **semua slot** (weapon, armor, charm, dan companion).
  - Jika player memiliki **>= 2 item dengan `templateId` yang sama**, player dapat menggabungkan 1 duplikat (yang tidak sedang equipped) ke item utama:
    - Biaya: `1 duplikat (templateId sama)` + `25 × rating` Star Shards.
    - Hasil: `rating` naik `+1` (maks **`★5`**).
    - **Stat Boost per Rating:** Setiap kenaikan +1 rating memberikan bonus **`+15%` semua stat utama (`atk`, `hp`, `def`)** + **`+1% crit`** pada rating genap (`★2`, `★4`), sehingga item `★5` jauh lebih kuat dari `★1`!
    - Jika duplikat yang dikorbankan memiliki `rarity` lebih tinggi dari item utama, rarity item utama ikut naik ke rarity tersebut.
- **UI Merge:**
  - Di `GearDetailSheet`, tampilkan badge rating (`★1`..`★5`) dan tombol **`merge dupe (★X -> ★Y)`** otomatis saat terdeteksi ada duplikat di bag (lengkap dengan preview kenaikan stat sebelum konfirmasi).
  - Salvage massal (`salvageExtras`) diberi opsi/perlindungan agar tidak sengaja menghapus duplikat yang bisa di-merge atau memberi info jumlah duplikat mergeable.

#### B. Fusion System (`A + B` → Item/Companion Baru atau Forge Level Up)
1. **Named Fusion Recipes (Evolusi Tematik Masuk Akal — Exclusive di World Book!):**
   - Biaya: `Gear/Companion A` + `Gear/Companion B` (kedua bahan tidak sedang dipakai, atau otomatis unequip/re-equip hasil) + `1 star prism` + `40 star shards`.
   - Hasil mewarisi `level = min(maxLevel, max(levelA, levelB) + 1)`, `rarity = min(legendary, max(rarityA, rarityB) + 1)` (min. `rare`), dan base stat tier evolusi yang lebih tinggi!
   - **Daftar Resep Companion Fusion:**
     - `mochi_bunny` + `cloud_puppy` → **`cloud_mochi_spirit`** *(fluffy sky-spirit companion, balanced high HP/ATK)*
     - `sleepy_kitten` + `star_owl` → **`astral_lynx`** *(nocturnal starlight guardian, high ATK & CRIT)*
     - `sprout_spirit` + `strawberry_frog` → **`berry_dryad`** *(lush berry-forest guardian, high HP & DEF)*
     - `teacup_fox` + `lunar_moth` → **`sakura_kitsune`** *(mythic blossom-moon fox, set `sakura`/`lunar`, top CRIT & ATK)*
   - **Daftar Resep Gear Fusion:**
     - `matcha_wand` + `starlight_staff` → **`celestial_tea_scepter`** *(weapon)*
     - `sakura_katana` + `crystal_dagger` → **`prism_petal_blade`** *(weapon)*
     - `cloud_cloak` + `starlight_hoodie` → **`nebula_mantle`** *(armor)*
     - `sakura_pendant` + `moon_crystal` → **`eclipse_blossom_amulet`** *(charm)*
2. **General Gear Forge Fusion (`Gear A + Gear B` satu slot, non-resep):**
   - Untuk gear berbeda dalam slot yang sama yang bukan resep khusus, player tetap bisa melakukan **Forge Fuse**:
     - Pilih **Base Gear (A)** + **Material Gear (B)** (slot sama, tidak equipped) + `30 shards`.
     - Base Gear (A) naik **`+1` level** (atau `+2` level jika material rarity >= Rare) + bonus permanen stat tambahan (`+8%` bonus forge pada stat dominan slot tersebut), sementara Material Gear (B) dilebur.
- **UI Fusion Lab (`FusionSheet` / tab `forge` di `QuestScreen`):**
  - Tambahkan sub-tab ke-3 di `QuestScreen` (`battle | gear | forge`) atau tombol `forge` yang membuka `FusionSheet`:
    - **Section 1 — Merge Dupes:** Daftar cepat gear/companion yang punya duplikat (`×2+`) untuk langsung dinaikkan rating-nya (`★1 → ★2`).
    - **Section 2 — Special Recipes:** Daftar resep `A + B = C` (menampilkan indikator `ready` jika kedua bahan ada di bag, dan preview sprite/stats hasil; resep yang belum pernah di-fuse tetap memperlihatkan bahan `A + B` dengan siluet `???` pada hasil agar seru dieksplorasi).
    - **Section 3 — Forge Fuse:** Pilih Base Gear A + Material Gear B satu slot untuk menaikkan level & stats.

---

## Catatan Arsitektur / Opsional Part 11 — Custom Emoji Override

Menjawab pertanyaan mengenai **custom emoji sendiri (override emoji khusus di dalam app Daeri)** — hal ini **sangat bisa dilakukan di Flutter**, dengan 2 pendekatan teknis yang dapat dipilih sesuai kebutuhan:

| Pendekatan | Cara Kerja | Kelebihan | Keterbatasan |
|---|---|---|---|
| **Opsi A: Custom Emoji Font (`.ttf` via `fontFamilyFallback`)** | Bungkus desain emoji custom (SVG/PNG → font warna COLR/CBDT via `nanoemoji`, atau pakai subset font open-source seperti Fluent/Tossface/Twemoji) ke `assets/fonts/DaeriEmoji.ttf`, lalu pasang di `fontFamilyFallback` pada `ThemeData` / `AppTextStyles`. | Otomatis meng-override emoji di **seluruh app termasuk saat mengetik di `TextField`**, tanpa ubah kode widget satu per satu. Subset 50–150 emoji berukuran kecil (< 500 KB); emoji lain otomatis fallback ke sistem. | Butuh build step untuk compile SVG/PNG buatan sendiri menjadi file font `.ttf` berwarna. |
| **Opsi B: `DaeriEmoji` Asset Registry + `WidgetSpan` Parser** | Simpan aset gambar/SVG buatan sendiri di `assets/emojis/` dan buat peta mapping (`'🌸': 'assets/emojis/sakura.svg'`). Render lewat widget `DaeriEmoji` di `MoodBubble`, `EmojiPickerSheet`, avatar badge, dan parser `SimpleMarkdownText` (`WidgetSpan`). | Sangat mudah mengganti/menambah gambar custom (cukup taruh `.png`/`.svg`, bisa pixel art atau gaya stiker pastel Daeri tanpa compile font). | Saat mengetik di dalam `TextField`, keyboard sistem tetap merender emoji bawaan OS (baru berubah jadi custom saat sudah tampil di feed/card, kecuali memakai custom `TextEditingController.buildTextSpan`). |

- **Rekomendasi:** Jika ingin mengganti *semua* tampilan emoji secara seragam termasuk di input teks → pilih **Opsi A (Custom Subset `.ttf`)**. Jika ingin menggambar sendiri beberapa ikon/stiker kawaii tertentu untuk mood, picker, dan teks daets tanpa repot tool font → pilih **Opsi B (`DaeriEmoji` Registry + `assets/emojis/`)**. Siap dijadikan Part 11 begitu pendekatan & aset emoji dipilih.

---

## Verification Plan (Setelah Implementasi Part 9 & Part 10)

1. **Static Analysis & Tests:**
   - `flutter analyze` → **0 warnings / 0 errors**.
   - `flutter test` → tambahkan/update unit test untuk:
     - `PlantProvider`: threshold `30`, stage milestones, `morning_mist` (growth + revive wilted), `sunbeam_bottle`, hard mode gacha pity (`4` / `8`).
     - `RpgProvider`: hard mode drop rates, hero EXP curve baru, duplicate merge (`★1` → `★5` + stat scaling), named fusion recipes (`A + B → C`), general forge fuse, dan 15 daily bounties.
     - `CodexProvider` & DB `v12 → v13` migration + backfill `codex_discoveries` & `rpg_gear.rating`.
2. **Manual UI & Accessibility Checklist (Light & Dark Mode):**
   - Uji seluruh tab utama (`home`, `health` + semua sub-tab, `quest`, `media`, `profile`) serta modal sheets (`settings`, `daet detail`, `compose`, `media detail`, `plant`, `shop`, `gear detail`, `forge`, `codex`) pada **Dark Mode** dan **Light Mode** — pastikan tidak ada teks gelap di atas gelap, card putih menyilaukan, atau status bar tak terbaca.
   - Verifikasi `Settings → Appearance` hanya menampilkan `light | dark | system` (accent color sudah hilang).
   - Verifikasi `Health → Mood → Insights` tidak lagi memiliki gap kosong besar di atas sub-filter.
   - Verifikasi warna icon seluruh AppBar seragam, icon `edit review` = `Icons.edit_rounded`, reply bar memakai tombol `+` expandable, video pill di Compose berwarna rose/pink seragam, dan AppBar `daeri quest` menampilkan `daeri` (Nunito) + `quest` (monospace).
