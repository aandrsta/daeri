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
> - **Part 27** (Scrapbook Editable Cover Page, Penghapusan Fitur Mood di Health & Sunday-Only Interactive Photo Stack Rollcall): **SELESAI** *(detail lengkap diarsipkan di [daeri-history.md](daeri-history.md))*.
> - **Part 28** (Theme-Synced & Dynamic-Size Android Home Screen Widgets Suite + Context-Aware Dynamic Daily Bounties): **SELESAI**.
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

---

## Part 28 — Theme-Synced & Dynamic-Size Android Home Screen Widgets Suite + Context-Aware Dynamic Daily Bounties [SELESAI]

### 1. Sinkronisasi Tema Aplikasi ke Seluruh Android Home Screen Widget (`DaeriWidgetTheme`)
**Akar Masalah Saat Ini:**
- Widget Android saat ini (`DaeriScheduleWidgetProvider.kt`, `res/values/colors.xml`, `res/values-night/colors.xml`) hanya mengandalkan resource qualifier bawaan OS (`values/` vs `values-night/`), bukan pengaturan tema di dalam aplikasi (`SettingsProvider.themeModeKey`: `'light' | 'dark' | 'system'`, default `'light'`).
- `HomeWidgetSync` belum mengirim `themeMode` ke Android, dan `main.dart` belum memicu refresh widget ketika `SettingsProvider` berubah. Akibatnya, jika tema di dalam Daeri berbeda dari tema sistem HP (mis. Daeri di-set `dark` saat HP `light`, atau Daeri `light` saat HP `dark`), warna widget tidak sinkron dengan tema aplikasi.

**Rencana Perbaikan:**
- **Files:** `lib/core/utils/home_widget_sync.dart`, `lib/main.dart`, `android/app/src/main/kotlin/com/dimsseung/daeri/MainActivity.kt`, `android/app/src/main/kotlin/com/dimsseung/daeri/DaeriWidgetTheme.kt` (baru), `android/app/src/main/res/drawable/widget_*_light.xml` & `widget_*_dark.xml` (baru)
- Kirim `themeMode` (`'light' | 'dark' | 'system'`) di setiap payload `HomeWidgetSync` dan simpan di `SharedPreferences` bersama (`daeri_home_widgets`).
- Daftarkan listener `SettingsProvider` di `DaeriApp` (`lib/main.dart`) sehingga setiap kali user mengganti tema (`light` / `dark` / `system`) di `SettingsScreen`, seluruh widget Android yang terpasang langsung di-refresh seketika.
- Buat helper terpusat **`DaeriWidgetTheme.kt`** di Android yang me-resolve palet aktif:
  - `'light'` → selalu memakai palet `AppColors` Light (`bg #FDF7F9`, `card #FFFFFF`, `pill #F5E4EA`, `divider #F0E6F0`, `textPrimary #3D2B3D`, `textSecondary #7A5C7A`, `accent #D98FA0`).
  - `'dark'` → selalu memakai palet `AppColors` Dark (`bg #1F1524`, `card #2E2036`, `pill #3B2945`, `divider #4B3556`, `textPrimary #F7EFFA`, `textSecondary #C9B3D6`, `accent #F4B6C4`).
  - `'system'` → mengikuti `Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES`.
- Terapkan warna secara eksplisit ke `RemoteViews` menggunakan drawable varian `_light` / `_dark` (`setInt(viewId, "setBackgroundResource", ...)`) serta `setTextColor(...)` / `setInt(..., "setBackgroundColor", ...)` — berlaku merata di container widget maupun item `RemoteViewsService`, kompatibel penuh Android API 21–35 tanpa ketergantungan pada mode malam OS.

---

### 2. Ukuran Widget Dinamis & Layout Responsif (`2x2`, `2x3`, `2x4`, `4x2`, `4x3`, `4x4`, dst.)
**Akar Masalah Saat Ini:**
- `daeri_schedule_widget_info.xml` mengunci `minResizeWidth="180dp"` dan `targetCellWidth="4"`, sehingga di banyak launcher widget tidak bisa diperkecil ke ukuran `2x2` atau `2x4`.
- `DaeriScheduleWidgetProvider` belum meng-override `onAppWidgetOptionsChanged(...)`, sehingga ketika user mengubah ukuran widget, layout tetap memaksa tombol navigasi penuh, kolom jam `70dp`, dan badge samping hingga konten terpotong.

**Rencana Perbaikan:**
- **Files:** `android/app/src/main/res/xml/daeri_*_widget_info.xml`, `android/app/src/main/kotlin/com/dimsseung/daeri/DaeriWidgetSizing.kt` (baru), seluruh `*WidgetProvider.kt` & `*WidgetService.kt`
- Standarisasi konfigurasi provider XML pada **seluruh widget Daeri**:
  - `android:minWidth="110dp"`, `android:minHeight="110dp"`
  - `android:minResizeWidth="110dp"`, `android:minResizeHeight="110dp"`
  - `android:targetCellWidth="2"`, `android:targetCellHeight="2"` (atau default ideal per widget, tetap bebas di-resize ke bawah sampai `2x2` maupun ditarik lebar/tinggi hingga `2x4`, `4x2`, `4x4`, `5x4`, dst.)
  - `android:resizeMode="horizontal|vertical"`
- Buat helper **`DaeriWidgetSizing.kt`** yang membaca `OPTION_APPWIDGET_MIN_WIDTH` & `OPTION_APPWIDGET_MIN_HEIGHT` (dipanggil di `onUpdate` dan `onAppWidgetOptionsChanged`) dan memetakan ukuran ke 4 tier layout adaptif:
  - **`compact` (`2x2`, `widthDp < 200 && heightDp < 180`):** Layout mini padat — header ringkas, kontrol minimal, teks maksimal 1–2 baris tanpa elemen dekoratif yang memakan ruang.
  - **`tall` (`2x3` / `2x4`, `widthDp < 200 && heightDp >= 180`):** Layout kolom vertikal sempit — elemen disusun bertumpuk (stacked) agar judul tidak terpotong oleh kolom samping, menampilkan daftar item/konten lebih panjang ke bawah.
  - **`wide` (`4x2`, `widthDp >= 200 && heightDp < 160`):** Layout horizontal lebar pendek — header 1 baris ramping atau split kiri-kanan agar konten utama tetap lega tanpa scroll berlebih.
  - **`expanded` (`4x3` / `4x4+`, `widthDp >= 200 && heightDp >= 160`):** Layout lengkap dengan seluruh metadata, tombol aksi penuh, dan daftar scrollable.
- Simpan `sizeMode` terakhir per `appWidgetId` di `SharedPreferences` agar `RemoteViewsService` (`getViewAt`) ikut memilih template baris (`compact` / `tall` / `full`) yang serasi dengan ukuran widget saat itu, lalu panggil `notifyAppWidgetViewDataChanged` saat ukuran berubah.

---

### 3. Suite Multi-Widget Daeri (Selain Schedule Events & Tasks)
Seluruh widget berikut menggunakan sistem tema (`DaeriWidgetTheme`), ukuran dinamis `2x2`–`4x4+` (`DaeriWidgetSizing`), aturan tipografi **lowercase** tanpa `emoji + text`, serta deep-link ke halaman terkait saat di-tap.

#### 3.1. `daeri schedule` (Upgrade Widget Existing)
- **Files:** `DaeriScheduleWidgetProvider.kt`, `DaeriScheduleWidgetService.kt`, `res/layout/widget_daeri_schedule*.xml`
- Mengikuti tema aplikasi (`light`/`dark`/`system`) dan 4 tier ukuran dinamis:
  - `2x2` (`compact`): tanggal pendek (`16 dec`) + count, tombol `<` `>` mini, item hanya accent bar + judul + jam ringkas.
  - `2x4` (`tall`): header 2 baris rapi + list vertikal bertumpuk (jam di atas judul, tanpa kolom samping `70dp`).
  - `4x2` (`wide`): header compact 1 baris + item padat optimal untuk 2–3 baris agenda.
  - `4x3` / `4x4+` (`expanded`): layout timetable penuh (`< | today | >`, jam `monospace`, subtitle lokasi/subtasks, badge `event`/`task`/`done`).
- Tap membuka langsung halaman `plan` (`/health`).

#### 3.2. `today media` (Widget Baru — Currently Watching & Reading Tracker)
- **Files:** `DaeriMediaWidgetProvider.kt`, `DaeriMediaWidgetService.kt` (untuk mode list `4x4`), `res/layout/widget_daeri_media*.xml`, `res/xml/daeri_media_widget_info.xml`
- **Data (`HomeWidgetSync` + `MediaProvider`):** Mengambil daftar `MediaEntry` dengan `status == 'watching'` (sedang ditonton/dibaca, diurutkan berdasarkan `updatedAt` terbaru; fallback ke media terakhir yang diperbarui bila belum ada yang berstatus `watching`).
- **Poster Cover Offline Cache:** `HomeWidgetSync` mengunduh/meng-cache thumbnail cover lokal kecil (`<= 240px` lebar, JPEG/PNG terkompresi di folder `app_flutter/widget_media_cache/`) agar cepat ditampilkan di `RemoteViews` tanpa memicu error batas ukuran IPC Binder Android.
- **Interaksi Langsung dari Home Screen:**
  - Tombol `<` dan `>` untuk berpindah antar-judul aktif.
  - Tombol **`+1`** (`ep +1` / `ch +1`) langsung dari widget: melakukan *optimistic update* pada tampilan progress widget & menyimpan delta antrean di `SharedPreferences`, lalu `HomeWidgetSync.consumePendingMediaIncrements(...)` langsung menyinkronkannya ke `MediaProvider` + SQLite + reward Daeri Quest saat app terbuka/resumed.
- **Layout Responsif:**
  - `2x2` (`compact`): Poster cover ala kartu koleksi + badge progress (`ep 8/12`) + judul singkat + tombol `+1`.
  - `2x4` (`tall`): Poster besar di atas + judul, tipe (`watch`/`read`), progress bar pastel, tombol `<` `+1` `>`, serta daftar mini media aktif lainnya di bawah.
  - `4x2` (`wide`): Split horizontal — poster di kiri, detail judul + progress bar + kontrol `<` `+1` `>` di kanan.
  - `4x4+` (`expanded`): Kartu featured media di atas + daftar scrollable seluruh media `watching` di bawah.
- Tap judul/poster membuka langsung `/media`.

#### 3.3. `daeri habits` (Widget Baru — Today's Habits & Streak)
- **Files:** `DaeriHabitsWidgetProvider.kt`, `DaeriHabitsWidgetService.kt`, `res/layout/widget_daeri_habits*.xml`, `res/xml/daeri_habits_widget_info.xml`
- **Data (`HomeWidgetSync` + `HabitProvider`):** Daftar habit aktif yang dijadwalkan hari ini (`habit.isScheduledOn(today)`), status `done`/`count`/`targetCount`, ikon emoji standalone, warna pastel, serta `streak` aktif tiap habit.
- **Layout Responsif:**
  - `2x2` (`compact`): Ringkasan progress hari ini (`3/5 done` + progress bar pastel) dan 2–3 baris habit prioritas yang belum selesai.
  - `2x4` (`tall`): Header progress + daftar scrollable seluruh habit hari ini lengkap dengan indikator selesai & angka streak.
  - `4x2` (`wide`): Header ringkas + tampilan grid/list padat untuk scan cepat seluruh habit harian.
  - `4x4+` (`expanded`): Progress bar lengkap + scrollable list habit hari ini dengan ikon standalone, target (`2/4`), dan badge streak (`7d`).
- Tap membuka tab `habits` di `/health`.

#### 3.4. `memory frame` (Widget Baru — Polaroid Throwback & Rollcall Frame)
- **Files:** `DaeriMemoryWidgetProvider.kt`, `res/layout/widget_daeri_memory*.xml`, `res/xml/daeri_memory_widget_info.xml`
- **Data (`HomeWidgetSync` + `JournalProvider` + `RollcallProvider`):** Kumpulan kenangan terpilih (foto valid dari Daets yang tidak terkunci / Pinned Daets / arsip Weekly Rollcall — disiapkan hingga 10 snapshot thumbnail lokal ringan agar aman untuk `RemoteViews`).
- **Fitur:** Rotasi kenangan harian otomatis + tombol shuffle (`↻`) langsung di pojok widget untuk memutar ke kenangan lain; menampilkan foto bergaya bingkai polaroid, kutipan singkat Daet (jika ada), cap tanggal (`14 oct 2025`), dan nama lokasi/weather jika tersedia.
- **Layout Responsif:**
  - `2x2` (`compact`): Bingkai polaroid persegi bersih (foto + cap tanggal & tombol shuffle).
  - `2x4` (`tall`): Foto polaroid di atas + kutipan Daet hingga 4 baris + lokasi di bawah.
  - `4x2` (`wide`): Foto persegi di kiri + kutipan Daet, tanggal, & lokasi di kanan.
  - `4x4+` (`expanded`): Foto besar berbingkai + kutipan lebih panjang + metadata lengkap.
- Tap membuka langsung Daet (`/home`) atau arsip `/rollcall`.

#### 3.5. `garden & quest` (Widget Baru — Cozy Plant & Daily Bounties Status)
- **Files:** `DaeriCompanionWidgetProvider.kt`, `res/layout/widget_daeri_companion*.xml`, `res/xml/daeri_companion_widget_info.xml`
- **Data (`HomeWidgetSync` + `PlantProvider` + `RpgProvider`):** Status tanaman hari ini (`needs water` / `hydrated`, nama spesies, tahap tumbuh, streak siram) serta ringkasan Daeri Quest (Hero Level, jumlah dungeon/raid keys, dan daftar 3 Daily Bounties hari ini beserta progress-nya).
- **Layout Responsif:**
  - `2x2` (`compact`): Kartu ringkas status siram tanaman + ringkasan `lv. X · 2/3 bounties`.
  - `2x4` (`tall`): Kartu status tanaman di atas + 3 baris progress Daily Bounties di bawah.
  - `4x2` (`wide`): Split 2 panel — kiri untuk Garden Plant status, kanan untuk Hero & Daily Bounties summary.
  - `4x4+` (`expanded`): Kartu Garden lengkap + Hero keys summary + daftar lengkap 3 Daily Bounties dengan progress bar masing-masing.
- Tap bagian Garden membuka `/plant`; tap bagian Quest membuka `/quest`.

#### 3.6. Shared Native Bridge, Deep-Link & Lifecycle Sync
- **Files:** `lib/core/utils/home_widget_sync.dart`, `lib/main.dart`, `lib/core/router.dart`, `android/app/src/main/kotlin/com/dimsseung/daeri/MainActivity.kt`, `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/res/values/strings.xml`
- Perluas MethodChannel `com.dimsseung.daeri/home_widget` dengan method:
  - `updateAllWidgets` (mendorong snapshot terpadu: `themeMode`, `schedule`, `media`, `habits`, `memories`, `companion` — dengan debounce ringan `~300ms` di sisi Dart agar perubahan beruntun tidak men-spam IPC).
  - `consumePendingActions` (membaca & mengosongkan antrean aksi cepat dari widget, seperti `media_increment` `+1`, untuk langsung diterapkan ke `MediaProvider` saat app startup & `AppLifecycleState.resumed`).
  - `getInitialWidgetRoute` / intent extra `daeri_widget_route` agar tap dari tiap widget langsung menavigasi ke route tujuan (`/health?tab=plan`, `/health?tab=habits`, `/media`, `/plant`, `/quest`, `/rollcall`).
- Daftarkan seluruh `AppWidgetProvider` dan `RemoteViewsService` baru di `AndroidManifest.xml` dengan label & deskripsi lowercase di `strings.xml`.

---

### 4. Context-Aware Dynamic Daily Bounties (`RpgProvider`)
**Akar Masalah Saat Ini:**
- Di `RpgProvider.dailyBounties` (`lib/core/providers/rpg_provider.dart`), 3 bounty harian (`easy`, `medium`, `hard`) dipilih secara statis hanya memakai seed tanggal (`today`) tanpa memeriksa data nyata user.
- Akibatnya, bounty seperti **`clear a high-priority to-do`** (`bounty_high_todo`) tetap muncul meski user **tidak memiliki satu pun task penting (`priority >= 1`)**, begitu juga `complete 3 to-dos` saat task kurang dari 3, `check off 3 habits` saat habit terjadwal kurang dari 3, `use 1 fertilizer ticket` saat tiket 0, atau `challenge the weekly raid boss` saat tidak punya raid key maupun bahan craft.

**Rencana Perbaikan:**
- **Files:** `lib/core/models/rpg_models.dart`, `lib/core/providers/rpg_provider.dart`, `lib/main.dart`, `lib/features/quest/quest_screen.dart`
- **Model `BountyContextSnapshot` (`lib/core/models/rpg_models.dart`):**
  - Menyimpan kondisi nyata user hari ini:
    - `pendingHighPriorityTodosCount` (to-do belum selesai dengan `priority >= 1`)
    - `pendingTodosCount` (seluruh to-do belum selesai)
    - `scheduledHabitsTodayCount` (habit aktif yang dijadwalkan pada hari ini)
    - `fertilizerTicketsCount` (`PlantProvider.fertilizerTickets`)
    - `hasUpgradeableOrMergeableGear` (punya gear layak upgrade/merge & cukup shards)
    - `canChallengeRaid` (`raidKeys > 0 || canCraftRaidKey`)
- **Sinkronisasi Konteks Otomatis (`main.dart` & `QuestScreen`):**
  - Tambahkan `RpgProvider.updateBountyContext(BountyContextSnapshot snapshot)` yang dipanggil saat `_reloadAllData()`, saat `TodoProvider` / `HabitProvider` / `PlantProvider` berubah, dan saat `QuestScreen` dibuka.
- **Aturan Gating Ketat & Dynamic Target Scaling (`RpgProvider`):**
  - **`bounty_high_todo` (`clear a high-priority to-do`):** **Hanya eligible jika `pendingHighPriorityTodosCount > 0`**. Jika `0`, tidak pernah dijadikan bounty — otomatis memilih kandidat Hard lain yang valid.
  - **`bounty_todos` (`complete N to-dos`):** Hanya eligible jika `pendingTodosCount > 0`, dengan **target dinamis** `min(3, pendingTodosCount)` (judul otomatis menyesuaikan: `'complete 1 to-do'` / `'complete 2 to-dos'` / `'complete 3 to-dos'`).
  - **`bounty_habit` (`check off N habits`):** Hanya eligible jika `scheduledHabitsTodayCount > 0`, dengan **target dinamis** `min(3, scheduledHabitsTodayCount)`.
  - **`bounty_garden_item` (`use 1 fertilizer ticket`):** Hanya eligible jika `fertilizerTicketsCount > 0`.
  - **`bounty_upgrade_gear` (`upgrade or merge 1 gear`):** Hanya eligible jika `hasUpgradeableOrMergeableGear == true`.
  - **`bounty_raid` (`challenge the weekly raid boss`):** Hanya eligible jika `canChallengeRaid == true`.
  - **Fallback Hard Pool yang Selalu Doable & Anti-Duplikat `BountyType`:**
    - Tambahkan kandidat Hard yang selalu bisa dikerjakan tanpa bergantung pada keberadaan high-priority task atau raid key (mis. `bounty_hard_journal`: `'write 2 daets entries'` memakai `BountyType.journalEntry` target `2`, serta `bounty_hard_habits_all`: `'check off all today\'s habits'` saat `scheduledHabitsTodayCount >= 3`).
    - Pastikan pemilihan 3 slot (`easy`, `medium`, `hard`) tidak pernah menghasilkan dua bounty dengan `BountyType` yang sama pada hari yang sama.
- **Stabilitas Persistensi Harian & Auto-Swap Aman (`_kBountyState`):**
  - Simpan daftar bounty terpilih hari ini (`assigned: [{id, target}]`) bersama `progress`, `claimed`, dan `rerolled` di `SharedPreferences` untuk `_todayDateKey`.
  - **Proteksi saat progres berjalan / selesai:** Jika suatu bounty sudah memiliki `progress > 0` atau `claimed == true` (misalnya user baru saja menyelesaikan satu-satunya high-priority task mereka sehingga `pendingHighPriorityTodosCount` turun jadi `0`), bounty tersebut **tetap dipertahankan** di board agar user tetap bisa menekan **`claim`**!
  - **Auto-swap jika belum dikerjakan:** Jika suatu bounty masih `progress == 0 && !claimed` dan kondisinya menjadi tidak valid (mis. user menghapus task penting terakhirnya, atau baru upgrade dari versi lama yang terlanjur memunculkan `bounty_high_todo` padahal tidak ada task penting), slot tersebut otomatis di-swap secara deterministik ke kandidat eligible lain.
- **Tombol `reroll` 1x/Hari di `QuestScreen`:**
  - Tambahkan tombol kecil **`reroll`** (`PixelText.style` / `DepartureMono`, lowercase) di samping header `daily bounties` (tersedia 1x per hari selama masih ada minimal 1 bounty berstatus `progress == 0 && !claimed`) untuk mengacak ulang bounty yang belum dimulai dari pool eligible hari ini.

---

### 5. Verifikasi & Unit Test
- **Files:** `test/part28_widgets_and_dynamic_bounties_test.dart` (baru)
- Unit test untuk `HomeWidgetSync`:
  - Verifikasi `themeMode` (`light` / `dark` / `system`) masuk ke payload terpadu.
  - Verifikasi builder payload `today media` (prioritas `watching`, fallback terakhir diupdate), `daeri habits` (hanya habit terjadwal hari ini), `memory frame` (mengabaikan Time Capsule terkunci), dan `garden & quest`.
- Unit test untuk Dynamic Daily Bounties (`RpgProvider`):
  - Ketika `pendingHighPriorityTodosCount == 0`, `bounty_high_todo` tidak pernah muncul pada tanggal mana pun (uji lintas 30+ tanggal).
  - Ketika `pendingTodosCount == 1` atau `2`, target `bounty_todos` otomatis diskalakan ke `1` / `2` dan judul sesuai.
  - Ketika user menyelesaikan satu-satunya high-priority task (`progress` menjadi `1`, `pendingHighPriorityTodosCount` turun ke `0`), bounty tetap ada dan bisa di-`claim`.
  - Ketika high-priority task dihapus saat `progress == 0`, bounty otomatis ter-swap ke kandidat eligible lain.
  - Tidak ada duplikat `BountyType` di antara 3 bounty harian, dan `reroll` hanya mengubah slot dengan `progress == 0` maksimal 1x/hari.
- Verifikasi build & analisis: `flutter analyze`, `flutter test`, dan kompilasi Android Kotlin (`gradlew :app:compileDebugKotlin` / `flutter build apk --debug`).