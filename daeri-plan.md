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
> - **Part 29** (Toggleable Edit Daet [default OFF], Hapus Garis Cycle di Plan Calendar & Pertahankan View Saat Pindah Tab): **SELESAI** *(Proposal fitur baru A/B/C disimpan sebagai backlog opsional untuk nanti)*.
> - **Part 30** (Restore Shorebird OTA Patch Scripts & Workflows, Penghapusan Total Google Drive Sync & Windows Desktop App, Edit Daets untuk Replies & Major Codebase Refactor): **SELESAI**.
> - **Part 31** (Shop Daily Purchase Limits per Item & Weekly Limits untuk Dungeon, Raid & Starlight Tower): **SELESAI**.
> - Database saat ini berada di `version: 23` *(menambahkan `entry_replies.edited_at` untuk penanda Reply yang diedit secara konsisten dengan Daet)*.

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

---

## Part 29 — Toggleable Edit Daet, Hapus Garis Cycle di Plan Calendar & Pertahankan View Saat Pindah Tab [SELESAI]

### 1. Fitur Edit Daet dengan Toggle Pengaturan (`edit daets`)

**Tujuan & UX:**
- Memberi kebebasan penuh kepada user: apakah ingin mempertahankan gaya *micro-journal* autentik tanpa edit (toggle **OFF**), atau mengaktifkan kemampuan mengedit Daet yang sudah diposting untuk memperbaiki typo, menambah/mengganti foto, video, voice note, lagu, lokasi, weather, mood, atau tag (toggle **ON**).
- Saat toggle **OFF**, seluruh titik masuk tombol `edit` di feed maupun halaman detail disembunyikan total agar UI tetap bersih.

**Rencana Implementasi:**

#### 1.1. Toggle Preferensi di `SettingsProvider` & `SettingsScreen`
- **Files:** `lib/core/providers/providers.dart` (`SettingsProvider`), `lib/features/settings/settings_screen.dart`
- **Persistensi (`SettingsProvider`):**
  - Simpan key `'allow_edit_daets'` (`'true'` / `'false'`) di tabel SQLite `settings` sehingga otomatis ikut ter-backup (`BackupService`) dan sinkron lintas perangkat (`SyncEngine`).
  - Default: `false` *(opt-in untuk menjaga nuansa diary autentik; bisa diubah ke `true` bila diinginkan)*.
  - Tambahkan getter `bool get allowEditDaets` dan method `Future<void> setAllowEditDaets(bool enabled)`.
- **UI (`SettingsScreen`):**
  - Tambahkan seksi ringkas **`journal`** (tepat di bawah `appearance` dan di atas `privacy`) menggunakan `_SettingsGroupCard` + `_SettingsGroupTile` yang sudah ada:
    - Ikon `CupertinoIcons.pencil_circle_fill`, `iconBg: AppColors.dustyRose.withAlpha(80)`, `iconColor: AppColors.roseDark`.
    - Title: `'edit daets'` *(seluruh copy wajib lowercase, tanpa emoji+teks)*.
    - Trailing: `Switch.adaptive(value: settings.allowEditDaets, activeTrackColor: AppColors.roseDark, onChanged: ...)` dengan feedback `DaeriToast.show` (`'edit daets enabled'` / `'edit daets disabled'`).

#### 1.2. Database & Model (`version: 21 -> 22`)
- **Files:** `lib/core/database/database_helper.dart`, `lib/core/models/models.dart`
- **Migrasi Idempoten (`runV22Migration` & `_onCreate`):**
  - Cek kolom `entries` via `PRAGMA table_info(entries)` lalu tambahkan `ALTER TABLE entries ADD COLUMN edited_at INTEGER` *(nullable epoch ms)*.
  - Alasan memakai kolom terpisah `edited_at` (bukan sekadar `updated_at > created_at`): aksi non-konten seperti `like`, `save`, `pin`, atau `echo` tidak pernah secara keliru memunculkan label `edited`.
- **Model `EntryModel` (`lib/core/models/models.dart`):**
  - Tambahkan `final DateTime? editedAt;` dan getter `bool get isEdited => editedAt != null;`.
  - Perluas `EntryModel.fromMap` & `toMap` dengan `'edited_at'`.
  - Perbaiki `EntryModel.copyWith`:
    - Tambahkan flag penghapusan eksplisit saat user menghapus lampiran/metadata ketika mengedit: `clearMoodId`, `clearVoiceNote`, `clearSong`, `clearUnlockAt`, `clearLocation`, `clearWeatherId`.
    - Ubah `updatedAt` default di `copyWith` dari `DateTime.now()` menjadi `updatedAt ?? this.updatedAt` dan tambahkan parameter `DateTime? editedAt`, sehingga timestamp hanya maju saat benar-benar diperbarui.

#### 1.3. Mutasi Update di `JournalProvider`
- **Files:** `lib/core/providers/providers.dart` (`JournalProvider`)
- Tambahkan method **`updateEntry(...)`**:
  - Menerima `id`, `body`, `moodId`, `imagePaths`, `videoPaths`, `tags`, `voiceNotePath`, `voiceNoteDurationMs`, `songTitle`, `songArtist`, `songArtworkUrl`, `songPreviewUrl`, `songStartMs`, `songEndMs`, `unlockAt`, `location`, `weatherId`.
  - **Aturan Integritas:**
    - Mempertahankan `id`, `createdAt` *(urutan kronologis timeline tidak berubah/melompat)*, `quotedEntryId`, `isLiked`, `isRetweeted`, `isSaved`, `isPinned`, `retweetCount`, dan `echoedAt`.
    - Menolak aman bila entry tidak ditemukan atau masih terkunci sebagai Time Capsule (`entry.isLockedCapsule == true`).
    - Mengisi `updatedAt = now` dan `editedAt = now`, lalu `db.update('entries', updated.toMap(), where: 'id = ?', whereArgs: [id])`, memperbarui `_entries[idx]`, dan `notifyListeners()`.
    - **Tidak** memicu reward EXP RPG / Daily Bounty baru saat menyimpan edit (mencegah farming EXP via edit berulang).

#### 1.4. Reuse `ComposeScreen` sebagai Mode Edit & Routing
- **Files:** `lib/features/compose/compose_screen.dart`, `lib/core/router.dart`
- **Router (`lib/core/router.dart`):**
  - Perluas route `/compose` untuk menerima query parameter `editId` (`ComposeScreen(quotedEntryId: state.uri.queryParameters['quoteId'], editEntryId: state.uri.queryParameters['editId'])`).
- **`ComposeScreen` (`lib/features/compose/compose_screen.dart`):**
  - Tambah parameter opsional `final String? editEntryId;`, helper `bool get _isEditMode => widget.editEntryId != null;`.
  - **Guard & Pre-fill saat `_isEditMode`:**
    - Nonaktifkan `_loadDraft()` dan `_scheduleDraftSave()` agar draft Daet baru milik user tidak tertimpa/terhapus saat mengedit Daet lama.
    - Muat `EntryModel` dari `JournalProvider.getEntryById(widget.editEntryId!)` di `initState`:
      - Jika `!settings.allowEditDaets` atau entry null / `isLockedCapsule`, langsung pop aman dengan toast info.
      - Pre-fill `_controller.text` (`entry.body`), `_selectedMoodId` (`entry.moodId`), `_unlockAt` (`entry.unlockAt`), dan `_media` (`MediaAttachmentDraft` lengkap: `imagePaths`, `videoPaths`, `voiceNotePath`, `voiceNoteDurationMs`, `song`, `location`, `weatherId`).
      - Tampilkan preview `quotedEntry` jika `entry.quotedEntryId != null`.
    - AppBar title: `'edit daets'`; label tombol kanan: `'save'`.
    - Dirty check sebelum simpan: jika seluruh field sama persis dengan kondisi awal, cukup `context.pop()` tanpa mengubah `editedAt`.
    - Jika ada perubahan: panggil `journal.updateEntry(...)`, tampilkan `DaeriToast.show(context, message: 'daets updated')`, lalu `context.pop()`.

#### 1.5. Titik Masuk UI & Indikator `edited`
- **Files:** `lib/core/widgets/tweet_card.dart`, `lib/features/home/home_screen.dart`, `lib/features/home/daet_detail_screen.dart`
- **`TweetCard` (`lib/core/widgets/tweet_card.dart`):**
  - Tambah callback opsional `final VoidCallback? onEdit;`.
  - Tampilkan ikon kecil `Icons.edit_rounded` (`size: 16`, warna `c.textHint`, sejajar dengan ikon `pin` & `delete` di pojok kanan header kartu) hanya saat `onEdit != null && !entry.isLockedCapsule`.
  - Jika `entry.isEdited`, tampilkan penanda halus `'· edited'` di baris metadata waktu (`'· ${formatRelativeTime(entry.createdAt)} · edited'`).
- **`HomeScreen` (`lib/features/home/home_screen.dart`):**
  - Oper `onEdit: settings.allowEditDaets && !entry.isLockedCapsule ? () => context.push('/compose?editId=${entry.id}') : null` ke `TweetCard`.
- **`TweetDetailScreen` (`lib/features/home/daet_detail_screen.dart`):**
  - Jika `settings.allowEditDaets && !entry.isLockedCapsule`, tampilkan `IconButton` `Icons.edit_rounded` (tooltip `'edit daets'`) di AppBar `actions`.
  - Pada baris timestamp detail di bawah isi Daet, tambahkan `' · edited'` jika `entry.isEdited`.

---

### 2. Hapus Garis Cycle di Plan Calendar

**Masalah Saat Ini:**
- Di `PlanTab` (`lib/features/health/plan_tab.dart`), kalender bulanan menampilkan garis horizontal berwarna (`cycleUnderline`: `width: 14, height: 2`) di bawah hampir setiap tanggal (menstruation, ovulation, fertile, luteal), disertai background tint, legenda `_LegendBar` (`period`, `fertile`), pill toggle `cycle`, dan titik cycle di `PlanDayGrid`. Karena Cycle Tracker sudah punya tab khusus (`cycle`) tepat di sebelah `plan` pada `HealthScreen`, garis cycle di Plan Calendar membuat grid agenda terasa ramai.

**Rencana Penghapusan Bersih (Zero Dead Code):**
- **Files:** `lib/features/health/plan_tab.dart`, `lib/features/health/plan_day_grid.dart`, `test/part21_plan_and_dynamic_bosses_test.dart`
- **`lib/features/health/plan_tab.dart`:**
  - Hapus state `bool _showCycleOverlay = true;`.
  - Hapus tombol pill toggle `cycle` dari baris header `month | day | tasks | today`.
  - Hapus `cycle` watch (`_maybeWatch<CycleProvider>(context)`), `phase`, `isFertile`, `cycleUnderline`, `subtleBg`, blok render `Container(width: 14, height: 2, ...)` di sel kalender bulanan, `selectedPhase` chip di header agenda tanggal terpilih, legenda `_LegendBar` (`period`, `fertile`), serta class `_LegendBar` agar tidak ada dead code.
  - Pertahankan legenda bersih hanya untuk dot `event` & `task` dan fokus kalender murni pada jadwal & tugas.
- **`lib/features/health/plan_day_grid.dart`:**
  - Hapus parameter `showCycleOverlay` dan `cyclePhaseForDate`, hapus helper `_cycleTint`, import `cycle_provider.dart` yang tidak terpakai, serta dot indikator cycle pada week strip 7 hari.
- **Tab `cycle` di `HealthScreen` (`lib/features/health/cycle_tab.dart`):** Tidak diubah sama sekali — seluruh kalender, log gejala, dan prediksi siklus tetap utuh di tab `cycle`.
- Perbarui test terkait di `test/part21_plan_and_dynamic_bosses_test.dart` agar sesuai signature `PlanDayGrid` yang baru.

---

### 3. Pertahankan View / Sub-Tab Saat Berpindah Tab Utama (`router.dart`)

**Akar Masalah Saat Ini:**
- Di `createAppRouter()` (`lib/core/router.dart`), branch `HomeScreen` (`/`) dan `HealthScreen` (`/health`) membangun `NoTransitionPage(...)` non-`const` **tanpa `key` eksplisit** (`Page.key == null`). Akibatnya, saat user berpindah antar tab utama (mis. `home` → `health` → `habits` → `profile` → `health`), `Navigator` mengganti instance `Page` sehingga `State` `HealthScreen` dan `HomeScreen` ter-dispose & dibuat ulang (kembali ke sub-tab default `plan` / `all`).

**Perbaikan yang Dilakukan:**
- **Files:** `lib/core/router.dart`
- Pasang `ValueKey` tetap pada seluruh 5 branch `NoTransitionPage` di `StatefulShellRoute.indexedStack` (`page_tab_home`, `page_tab_health`, `page_tab_quest`, `page_tab_media`, `page_tab_profile`).
- Seluruh state sub-tab (`HealthScreen`: `plan | habits | cycle`, `PlanTab`: `month | day | tasks`, `HomeScreen`: `all | saved` & filter/scroll, `QuestScreen`: `battle | gear | forge`, `AnimeScreen`: `watchs | reads`) kini terjaga utuh saat berpindah-pindah tab utama.

---

### 4. Backlog Proposal Fitur Baru (Ditunda — Opsional untuk Part Selanjutnya)

Berikut **3 kandidat fitur modular** yang benar-benar mengisi celah penggunaan harian di luar seluruh fitur Part 1–28 (dan di luar fitur yang pernah dipangkas di Part 19). User bisa memilih menerapkan seluruhnya atau memilih sebagian terlebih dahulu:

#### Proposal A — **Quick Notes & Reusable Checklists (`notes`)** *(Rekomendasi Utama #1)*
- **Kenapa pasti kepake:** Daets bersifat kronologis (sekali tulis untuk cerita hari itu), sedangkan Tasks di `plan` bersifat sekali centang selesai. Dalam keseharian, user selalu butuh ruang catatan fleksibel yang sering dibuka ulang & diedit terus — misalnya *daftar belanja, packing list liburan, skincare routine, ide kado, resep minuman, wishlist, atau catatan kuliah/kerja singkat*.
- **Konsep & UI Cozy:**
  - Akses 1 tap dari kartu shortcut baru di `ProfileScreen` (atau tombol ikon catatan di `HomeScreen` / `DesktopNavSidebar`) — **tanpa menambah tab baru** di bottom navigation bar.
  - Layout **2-kolom pastel cards** (`Masonry` / staggered grid) dengan pilihan warna dari `AppColors.pastelSwatches`, fitur **pin ke atas**, dan **instant search**.
  - Mendukung 2 mode catatan:
    1. **Freeform Note:** teks bebas dengan format `SimpleMarkdownText` (`B / I / U / S`).
    2. **Reusable Checklist:** daftar item yang bisa dicentang/geser urutannya, dilengkapi tombol 1-tap **`uncheck all`** (sangat kepake untuk *packing list*, *weekly grocery*, atau *routine checklist* yang dipakai berulang!).
  - **Integrasi Ekosistem Daeri:** Tombol cepat **`post as daets`** (mengirim isi catatan ke `ComposeScreen`) dan **`send to plan`** (mengubah checklist item menjadi Task di `TodoProvider`).
- **Teknis Ringan:**
  - **DB (`runV22Migration`):** 1 tabel baru `quick_notes (id TEXT PRIMARY KEY, title TEXT NOT NULL DEFAULT '', body TEXT NOT NULL DEFAULT '', items_json TEXT, is_checklist INTEGER NOT NULL DEFAULT 0, color INTEGER NOT NULL, is_pinned INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)`.
  - **Files:** `lib/core/models/note_models.dart` (baru), `lib/core/providers/note_provider.dart` (baru), `lib/features/notes/notes_screen.dart` (baru), `lib/features/notes/note_editor_sheet.dart` (baru), `lib/core/router.dart` (`/notes`), `lib/main.dart`, `lib/features/profile/profile_screen.dart`.
  - Otomatis ikut Backup `.zip` dan Google Drive Sync karena tersimpan di `daeri.db`.

#### Proposal B — **Smart Global Search (`search everywhere`) + Expense Subtotal** *(Rekomendasi Utama #2)*
- **Kenapa pasti kepake:** Data user di Daeri tersebar di 5–6 modul (Daets & Replies, Plan Events & Tasks, Media Diary, Expenses, Scrapbook Albums, dan Quick Notes). Saat ingin mencari *"kapan terakhir makan ramen dan habis berapa?"* atau *"buku apa yang kutulis bulan lalu?"*, saat ini user harus membuka setiap tab dan mencari satu per satu.
- **Konsep & UI Cozy:**
  - Satu layar/sheet pencarian terpadu (**`/search`**) yang dapat dibuka dari bar search `HomeScreen` (pill **`search everywhere`**) atau shortcut **`Ctrl/Cmd + K`** di Desktop.
  - Filter pill horizontal: `all | daets | plan | media | expenses | albums` *(+ `notes` jika Proposal A diaktifkan)* dengan hasil real-time 100% offline.
  - **Keunggulan Praktis — Expense Subtotal Instan:** Setiap kali hasil pencarian cocok dengan transaksi di `ExpenseProvider` (mis. ketik `"matcha"` atau `"grab"`), header grup `expenses` otomatis menampilkan **jumlah transaksi + total nominal** (`6 items · rp 184.000`), sehingga user bisa langsung tahu total pengeluaran untuk kata kunci apa pun!
  - **Privasi Aman:** Time Capsule yang masih terkunci tetap tidak pernah membocorkan isi di hasil pencarian global.
  - Tap hasil langsung menavigasi ke halaman tujuan (`/tweet/:id`, `/health?tab=plan`, `/media`, `/expenses`, `/albums`).
- **Teknis Ringan:**
  - **0 perubahan DB** (100% pure Dart query ke provider yang sudah ada di memory).
  - **Files:** `lib/core/utils/global_search_engine.dart` (baru, pure unit-testable), `lib/features/home/global_search_screen.dart` (baru), `lib/core/router.dart` (`/search`), `lib/features/home/home_screen.dart`.

#### Proposal C — **D-Day Countdowns & Milestones di `plan`** *(Rekomendasi Utama #3)*
- **Kenapa pasti kepake:** Event besar seperti *liburan, konser, ujian/sidang, ulang tahun teman, anniversary, atau tanggal gajian* sering tenggelam di kalender bulanan. Strip hitung mundur **`d-14`** / **`day 120`** di atas `plan` membuat momen penting selalu terlihat jelas dan memotivasi setiap hari.
- **Konsep & UI Cozy:**
  - Strip horizontal kompak **`milestones`** di bagian atas `PlanTab` (hanya muncul bila ada minimal 1 countdown aktif — **0 clutter** jika kosong!).
  - Mendukung 2 mode:
    - **Count Down (`d-14` / `today`):** target tanggal mendatang, mendukung **repeat yearly** (otomatis bergulir tiap tahun untuk ulang tahun & anniversary) + opsi pengingat H-7 / H-1 / hari-H lewat `NotificationService`.
    - **Count Up (`day 128`):** menghitung hari sejak tanggal bersejarah (*since moving in*, *since graduation*, dll.).
  - Terintegrasi mulus dengan **`PlanItemSheet`**: cukup nyalakan switch **`pin as countdown`** saat membuat/mengedit event, atau buat milestone mandiri dengan emoji standalone & warna pastel dari `AppColors.pastelSwatches`.
  - Bonus tombol **`share card`** via `CardCaptureHelper` yang sudah ada.
- **Teknis Ringan:**
  - **DB (`runV22Migration`):** 1 tabel baru `countdowns (id TEXT PRIMARY KEY, title TEXT NOT NULL, target_date TEXT NOT NULL, mode TEXT NOT NULL DEFAULT 'countdown', emoji TEXT, color INTEGER NOT NULL, repeat_yearly INTEGER NOT NULL DEFAULT 0, linked_event_id TEXT, reminder_days_before INTEGER, created_at INTEGER NOT NULL)`.
  - **Files:** `lib/core/models/countdown_models.dart` (baru), `lib/core/providers/countdown_provider.dart` (baru), `lib/features/health/countdown_strip.dart` (baru), `lib/features/health/countdown_sheet.dart` (baru), `lib/features/health/plan_tab.dart`, `lib/features/health/plan_item_sheet.dart`, `lib/main.dart`.

---

### 5. Verifikasi & Unit/Widget Test (`Part 29`)
- **Files:** `test/part29_edit_daet_plan_cleanup_tab_state_test.dart`
- Memverifikasi `SettingsProvider.allowEditDaets` (default `false`), `EntryModel.editedAt` & `copyWith`, `JournalProvider.updateEntry` (menjaga `createdAt`/pin/save & menolak Time Capsule terkunci), alur UI edit di `HomeScreen`/`ComposeScreen`/`TweetDetailScreen`, penghapusan garis/overlay cycle di `PlanTab`, serta ketahanan state sub-tab saat berpindah `home` → `health` (`habits`) → `profile` → `health` dan `home` (`saved`) → `profile` → `home`.

---

## Part 30 — Restore Shorebird OTA Patch Scripts, Hapus Total Google Drive Sync, Edit Replies & Major Codebase Refactor [SELESAI]

> [!NOTE]
> **Urutan Eksekusi yang Disarankan:**
> 1. **Tahap 1 — Hapus Total Google Drive Sync & Bersihkan Dependensi** (pangkas ~3.300+ baris kode sync & 3 package eksternal dulu agar codebase jauh lebih ringan sebelum refactor).
> 2. **Tahap 2 — Restore Shorebird OTA Patch Scripts, Workflows & In-App Updater** (kembalikan konfigurasi Shorebird, workflow GitHub Actions, script lokal/remote, dan deteksi patch Android).
> 3. **Tahap 3 — Aktifkan Fitur `edit daets` untuk Replies (`DB v23`)** (tambahkan `entry_replies.edited_at`, `JournalProvider.updateReply`, serta `EditReplySheet`).
> 4. **Tahap 4 — Major Codebase Refactor (4 Gelombang Aman & Non-Breaking)** (hapus dead code, sentralisasi helper/warna/widget, pecah file monolitik core & features, sambil menjaga `flutter analyze` & `flutter test` hijau di setiap gelombang).

---

### 1. Penghapusan Total Fitur Google Drive Sync & Pembersihan Codebase

**Tujuan:** Mengembalikan Daeri menjadi 100% *offline / local-first* dengan backup manual `.zip` yang ringan, bebas dari kompleksitas OAuth, antrean Wi-Fi, dan dependensi berat (`google_sign_in`, `connectivity_plus`, `url_launcher`).

#### 1.1. Ekstrak Helper Backup Lokal Sebelum Menghapus `sync_snapshot_builder.dart`
- **Masalah:** `BackupService` (`lib/core/utils/backup_service.dart`) saat ini memanggil 6 helper murni dari `SyncSnapshotBuilder` (`checkpointAndReadDbBytes`, `exportPrefsMap`, `importPrefsMap`, `collectReferencedMediaPaths`, `isValidSqliteBytes`, `remapDbPaths`).
- **Solusi:**
  - Buat **`lib/core/utils/backup_snapshot_helper.dart`** (baru) yang hanya berisi 6 helper murni untuk backup/restore `.zip` & pemindaian orphan media.
  - Hapus seluruh kode khusus cloud sync (`SyncMediaRef`, `SyncSnapshotBundle`, `buildSyncSnapshot`, `buildLocalRemapForMediaKeys`, `gzipCompress`, `gzipDecompress`, `sha256Hex`, serta prefix `sync_local_` / `sync_oauth_`, cukup pertahankan `'desktop_window_'` untuk preferensi lokal Windows).
  - Perbarui `lib/core/utils/backup_service.dart` agar memakai `BackupSnapshotHelper`.

#### 1.2. File & Folder yang Dihapus Permanen
- `lib/core/sync/drive_sync_client.dart` *(337 baris)*
- `lib/core/sync/google_auth_service.dart` *(458 baris)*
- `lib/core/sync/sync_engine.dart` *(742 baris)*
- `lib/core/sync/sync_models.dart` *(216 baris)*
- `lib/core/sync/sync_provider.dart` *(299 baris)*
- Direktori `lib/core/sync/`
- `lib/core/utils/sync_snapshot_builder.dart` *(490 baris — digantikan `backup_snapshot_helper.dart`)*
- `lib/core/utils/video_compressor.dart` *(159 baris — khusus kompresi upload Drive)*
- `lib/features/settings/sync_settings_sheet.dart` *(603 baris)*
- `test/desktop_phase4_drive_sync_test.dart`

#### 1.3. Pembersihan Dependensi di `pubspec.yaml`
- **Hapus:** `google_sign_in`, `connectivity_plus`, `url_launcher` *(ketiganya 100% hanya digunakan oleh Google Drive Sync)*.
- **Pertahankan:** `crypto` *(masih aktif digunakan oleh `lib/core/utils/media_storage.dart` untuk deduplikasi file media lokal berbasis SHA-256 di folder `daeri_media/`)*.

#### 1.4. Pembersihan Referensi di File Existing
- **`lib/main.dart`:** Hapus import `SyncProvider`, field `_sync`, `_trackedDataProviders`, `_onAnyProviderChanged`, `_sync.attachDependencies(...)`, `_sync.init()`, `_sync.onAppPaused()`, `_sync.onAppResumed()`, `_sync.dispose()`, dan `ChangeNotifierProvider.value(value: _sync)`. Ganti nama `_attachSyncListeners()` → `_attachReactiveListeners()`.
- **`SettingsProvider` (`lib/core/providers/settings_provider.dart`):** Hapus import `video_compressor.dart`, konstanta `_kAutoSync`, `_kMediaWifiOnly`, `_kVideoOnDemand`, `_kMediaQuality`, seluruh getter/setter terkait sync, serta pembacaan key `sync_local_*` di `load()`.
- **`lib/core/router.dart`:** Hapus import `SyncProvider` & `SyncSettingsSheet`, hapus `handleSyncTap`, hapus argumen `syncState` & `onTapSync` pada `DesktopNavSidebar`, serta hapus keyboard shortcut `Ctrl+S`.
- **`lib/core/widgets/desktop_nav_sidebar.dart`:** Hapus import `sync_models.dart`, properti `syncState` & `onTapSync`, dan class `_SidebarSyncTile`.
- **`lib/features/settings/settings_screen.dart`:** Hapus import `sync_models.dart`, `sync_provider.dart`, `sync_settings_sheet.dart`, serta hapus tile `'google drive sync'` di bagian `data & storage` *(tetap pertahankan `export backup`, `restore backup`, dan `clean unused media`)*.
- **`lib/features/home/home_screen.dart`:** Hapus import & pemanggilan `SyncProvider.syncNow()` / `SyncSettingsSheet.show` di `RefreshIndicator.onRefresh`.
- **`lib/core/widgets/video_attachment_player.dart`:** Hapus import `SyncProvider`, state `_missingLocally` / `_downloadingFromCloud`, method `_downloadFromCloud()`, dan tombol `'download video from drive'` *(tampilkan fallback bersih `'video unavailable'`)*.
- **`test/desktop_phase3_sync_foundation_test.dart`:** Bersihkan & ganti nama menjadi **`test/backup_and_media_storage_test.dart`** — pertahankan seluruh test `MediaStorage` deduplication dan `BackupSnapshotHelper` DB/prefs/path remapping; hapus test `VideoCompressor` & `SyncSnapshotBundle`.
- **`daeri-desktop.md`:** Perbarui status dokumen bahwa Windows Desktop Port tetap aktif (Phase 1, 2, 5), sedangkan Google Drive Sync (Phase 4) telah dihapus.

---

### 2. Restore Script & Workflow Release OTA Patch dengan Shorebird

**Tujuan:** Menghidupkan kembali pipeline rilis **Shorebird OTA Patch** (khusus Android) melalui script PowerShell yang praktis dan GitHub Actions, tanpa mengganggu build Windows portable ZIP.

#### 2.1. Konfigurasi Proyek Shorebird
- **`shorebird.yaml` (baru / restore di root repo):**
  - Kembalikan `app_id: a2fe544a-8fe6-407f-812e-a21a177d4c24` (ID aplikasi Daeri yang sudah terdaftar sebelumnya di Shorebird Console).
- **`pubspec.yaml`:**
  - Tambahkan kembali `shorebird_code_push: ^2.0.7` pada `dependencies`.
  - Tambahkan kembali `- shorebird.yaml` pada `flutter: assets:`.

#### 2.2. GitHub Actions Workflows
- **`.github/workflows/ota_patch.yml` (baru / restore):**
  - Trigger `workflow_dispatch` dengan input opsional:
    - `release_version` (`string`, default `'latest'` — target versi rilis Shorebird yang akan di-patch)
    - `allow_native_diffs` (`boolean`, default `false`)
    - `allow_asset_diffs` (`boolean`, default `false`)
  - Job `verify` memanggil `./.github/workflows/ci.yml` (`flutter analyze` + `flutter test`).
  - Job `patch` (`needs: verify`, `runs-on: ubuntu-latest`):
    - Checkout, `subosito/flutter-action@v2`, `gradle/actions/setup-gradle@v4`, `shorebirdtech/setup-shorebird@v1`.
    - Decode keystore & tulis `android/key.properties` dari GitHub Secrets (`KEYSTORE_BASE64`, `KEYSTORE_STORE_PASSWORD`, `KEYSTORE_KEY_PASSWORD`, `KEYSTORE_KEY_ALIAS`).
    - Jalankan:
      ```bash
      shorebird patch android --track=stable --release-version="$RELEASE_VER" $EXTRA_FLAGS -- --no-tree-shake-icons
      ```
      dengan `SHOREBIRD_TOKEN: ${{ secrets.SHOREBIRD_TOKEN }}`.
- **`.github/workflows/base-release.yml` (update):**
  - Tambahkan step `shorebirdtech/setup-shorebird@v1` pada job `release` (Android).
  - Ubah perintah build APK Android menjadi:
    ```bash
    shorebird release android --artifact apk --target-platform android-arm64 -- --no-tree-shake-icons
    ```
    dengan `SHOREBIRD_TOKEN: ${{ secrets.SHOREBIRD_TOKEN }}` agar setiap rilis tag `v*` menghasilkan Base APK yang siap menerima OTA patch.
  - Pertahankan job `release-windows` dan `publish` (APK Android + Windows ZIP di GitHub Releases).

#### 2.3. Script PowerShell Lokal & CI Launcher
- **`scripts/shorebird_patch.ps1` (baru — script dedicated OTA patch):**
  - Parameter:
    - `-Mode` (`'remote'` default via `gh workflow run ota_patch.yml` | `'local'` via `shorebird patch android` langsung di mesin lokal)
    - `-ReleaseVersion` (default `'latest'`)
    - `-AllowNativeDiffs` (`[switch]`)
    - `-AllowAssetDiffs` (`[switch]`)
    - `-SkipPreflight` (`[switch]`, default `false`)
  - Validasi otomatis: memastikan `shorebird.yaml` ada, menjalankan `flutter analyze` & `flutter test`, memeriksa ketersediaan `gh` CLI (mode `remote`) atau `shorebird` CLI + `android/key.properties` (mode `local`), dan meneruskan flag dengan aman.
- **`release.ps1` (update menu interaktif):**
  - `[1] Verify Local + Push & Run CI (Analyze + Test)`
  - `[2] Verify Local + Deploy OTA Patch (Shorebird — Remote GitHub Actions / Local)` *(memanggil `scripts/shorebird_patch.ps1` dengan pilihan cepat mode & opsi `allow_native_diffs` / `allow_asset_diffs`)*
  - `[3] Verify Local + Build Base Release APK (Shorebird) & Windows (Git Tag + GitHub Releases)`
  - `[4] Verify Local + Build Windows Desktop Release (.zip lokal)`

#### 2.4. Integrasi Shorebird di Aplikasi Android (`UpdateChecker` & `SettingsScreen`)
- **Files:** `lib/core/utils/update_checker.dart`, `lib/features/settings/settings_screen.dart`
- Tambahkan kembali `ShorebirdUpdater` dengan guard ketat `if (PlatformHelper.isAndroid)` (no-op aman di Windows & unit test):
  - `UpdateChecker.currentPatchNumber()` → menampilkan `'daeri v6.x.x · patch #N'` di `SettingsScreen` jika patch aktif terpasang.
  - Silent startup check (`UpdateChecker.check`): cek GitHub Release lebih dulu; jika tidak ada rilis baru, cek Shorebird OTA patch di background (`UpdateStatus.outdated` → `updater.update()` → toast `'patch downloaded — restart daeri to apply'`).
  - Manual check (`UpdateChecker.checkManual`): cek GitHub Release dan Shorebird OTA patch secara eksplisit dengan feedback toast lowercase (`'patch ready — restart daeri to apply'`, `'restart daeri to apply downloaded patch'`, atau `'daeri is already up to date (v... · patch #...)'`).

---

### 3. Aktifkan Fitur `edit daets` untuk Replies

**Tujuan:** Saat toggle **`edit daets`** di `SettingsScreen` aktif (`SettingsProvider.allowEditDaets == true`), user dapat mengedit bukan hanya Daet utama, tetapi juga seluruh **Replies** pada Daet yang tidak terkunci (teks, format markdown, link daets, foto, video, voice note, lagu, lokasi, dan weather) dengan penanda `'· edited'` yang konsisten.

#### 3.1. Database & Model (`version: 22 -> 23`)
- **Files:** `lib/core/database/database_helper.dart`, `lib/core/database/database_migrations.dart`, `lib/core/models/journal_models.dart`
- **Migrasi Idempoten (`runV23Migration` & `_onCreate`):**
  - Cek kolom `entry_replies` melalui `PRAGMA table_info(entry_replies)` lalu tambahkan `ALTER TABLE entry_replies ADD COLUMN edited_at INTEGER` *(nullable epoch ms)*.
- **Model `EntryReply`:**
  - Tambah `final DateTime? editedAt;` dan getter `bool get isEdited => editedAt != null;`.
  - Perluas `EntryReply.fromMap` & `toMap` dengan `'edited_at'`.
  - Tambahkan method **`EntryReply.copyWith(...)`** lengkap dengan clear flags eksplisit (`clearVoiceNote`, `clearSong`, `clearLocation`, `clearWeatherId`) agar penghapusan lampiran saat mengedit reply bekerja deterministik.

#### 3.2. Mutasi Update di `JournalProvider`
- **Files:** `lib/core/providers/journal_provider.dart`
- Tambahkan helper **`EntryReply? getReplyById(String entryId, String replyId)`**.
- Tambahkan method **`Future<EntryReply?> updateReply(...)`**:
  - Menerima `entryId`, `replyId`, `body`, `imagePaths`, `videoPaths`, `voiceNotePath`, `voiceNoteDurationMs`, `songTitle`, `songArtist`, `songArtworkUrl`, `songPreviewUrl`, `songStartMs`, `songEndMs`, `location`, `weatherId`.
  - **Aturan Integritas:**
    - Mempertahankan `id`, `entryId`, dan `createdAt` *(urutan kronologis replies tidak berubah)*.
    - Menolak aman bila parent entry tidak ditemukan, parent entry adalah Time Capsule terkunci (`parent.isLockedCapsule == true`), reply tidak ditemukan, atau seluruh isi + lampiran kosong.
    - Mengisi `editedAt = DateTime.now()`, update tabel `entry_replies` di SQLite, update `_replies[entryId][idx]`, dan panggil `notifyListeners()`.
    - Tidak memicu reward EXP/bounty baru.
    - Otomatis memperbarui data di Scrapbook Albums (`ScrapbookItem.reply`), Memory Places (`placeMemoryGroups`), dan Mixtape (`mixtapeTracks`) karena ketiganya membaca langsung dari `_replies`.

#### 3.3. Modal Editor `EditReplySheet` & Titik Masuk UI
- **Files:** `lib/features/home/edit_reply_sheet.dart` (baru), `lib/features/home/daet_reply_card.dart` (ekstrak dari `daet_detail_screen.dart`), `lib/features/home/daet_detail_screen.dart`
- **`EditReplySheet` (dibuka via `showDaeriBottomSheet`):**
  - Pre-fill teks reply (`reply.body`) dan `MediaAttachmentDraft` lengkap (`imagePaths`, `videoPaths`, `voiceNotePath`, `voiceNoteDurationMs`, `song`, `location`, `weatherId`).
  - Menyediakan preview linked Daets (`DaetLinkParser` + `QuotedEntryPreview`), `MediaAttachmentPreviewList`, dan `MediaAttachmentToolbar(compact: true)` lengkap dengan tombol format markdown (`B / I / U / S`).
  - Header lowercase `'edit reply'`, tombol `'cancel'` dan `'save'`.
  - **Dirty Check:** Jika seluruh field identik dengan kondisi awal, tutup sheet tanpa menulis DB maupun mengubah `editedAt`.
  - Jika ada perubahan: panggil `journal.updateReply(...)`, tampilkan `DaeriToast.show(context, message: 'reply updated')`, lalu tutup sheet.
  - Tidak menimpa draft reply baru yang mungkin sedang diketik user pada input bar di bagian bawah `TweetDetailScreen`.
- **Titik Masuk UI & Indikator `edited` (`DaetReplyCard`):**
  - Tampilkan tombol ikon kecil `Icons.edit_rounded` (`size: 15`, warna `c.textHint`, sejajar di sebelah ikon `book` dan `xmark`) **hanya saat** `settings.allowEditDaets && !entry.isLockedCapsule`.
  - Saat `settings.allowEditDaets` OFF, ikon `edit` pada reply disembunyikan total.
  - Jika `reply.isEdited`, tampilkan `'${formatRelativeTime(reply.createdAt)} · edited'` pada baris metadata waktu reply.

---

### 4. Major Codebase Refactor (4 Gelombang Terstruktur & Non-Breaking)

Hasil audit codebase saat ini menemukan beberapa titik penumpukan: file monolitik hingga `1.500–3.454` baris, 1 file dead code (`todo_tab.dart`, 879 baris), 1 folder kosong (`lib/features/study`), duplikasi helper provider (`_maybeRead`/`_maybeWatch`/`tryRead` di 4+ file), duplikasi widget avatar & markdown wrap, serta `40+` hardcoded `Color(0x...)` di luar `AppColors`.

Seluruh refactor berikut menjaga **kompatibilitas 100% (barrel export & Dart `part` files)** agar tidak merusak API publik maupun test yang sudah ada.

#### Gelombang A — Dead Code & Hygiene Cleanup
- Hapus **`lib/features/health/todo_tab.dart`** *(879 baris dead code yang tidak lagi diimport di seluruh `lib/` setelah `PlanTab` menggantikannya di Part 21)*.
- Perbarui **`test/part1_song_todo_test.dart`** agar menguji `PlanTab` / `TodoProvider` (menghapus ketergantungan pada `TodoTab` yang usang).
- Hapus direktori kosong **`lib/features/study/`**.
- Jalankan audit import & lint agar `flutter analyze` nol warning/info.

#### Gelombang B — Sentralisasi Utility, Widget Bersama & Palet Warna
- **`lib/core/utils/provider_ext.dart` (baru):**
  - Extension `BuildContext.maybeRead<T>()` dan `BuildContext.maybeWatch<T>()` — menggantikan seluruh duplikasi `_maybeRead`, `_maybeWatch`, `tryRead`, dan blok `try/catch ProviderNotFoundException` di `achievement_hooks.dart`, `backup_service.dart`, `plan_tab.dart`, `day_recap_sheet.dart`, dll.
- **Helper Markdown Wrap Bersama (`lib/core/widgets/simple_markdown.dart`):**
  - Tambahkan fungsi terpusat `wrapMarkdownSelection(TextEditingController ctrl, String prefix, String suffix, String placeholder)` — menggantikan duplikasi `_wrapSelection` / `_wrapReplySelection` di `compose_screen.dart`, `daet_detail_screen.dart`, dan dipakai oleh `edit_reply_sheet.dart`.
- **`lib/core/widgets/daeri_avatar.dart` (baru, diekspor via `widgets.dart`):**
  - Widget reusable `DaeriAvatar` untuk avatar foto/gradien inisial — menggantikan duplikasi di `daet_detail_screen.dart` (2 tempat), `daet_reply_card.dart`, `tweet_card.dart`, dan `daet_albums_screen.dart`.
- **Pindahkan Hardcoded Hex Colors ke `AppColors` (`lib/core/theme/app_colors.dart`):**
  - Konsolidasikan konstanta `Color(0x...)` yang tersebar di `daet_share_card_sheet.dart` (11), `scrapbook_paper.dart` (8), `photobooth_strip_sheet.dart` (7), `media_share_card_sheet.dart` (6), `boss_battle_sheet.dart` (6), `mixtape_screen.dart` (3), `video_attachment_player.dart` (1), `daeri_toast.dart` (1), dan `memory_places_screen.dart` (1) ke grup warna terstruktur di `AppColors` *(khusus palet sprite internal `pixel_sprites.dart` tetap terisolasi di file sprite)*.

#### Gelombang C — Pemecahan File Monolitik Core (`models/`, `providers/`, `database/`)
- **`lib/core/models/models.dart` (1.428 baris → barrel file):**
  - Pecah per domain:
    - `lib/core/models/journal_models.dart` (`LocationAttachment`, `ScrapbookPaperTheme`, `EntryReply`, `EntryModel`, `DaetAlbum`, `ScrapbookItem`, `PlaceMemoryGroup`, `MixtapeTrack`)
    - `lib/core/models/health_models.dart` (`HealthTag`, `HabitModel`, `CycleLog`)
    - `lib/core/models/media_models.dart` (`MediaEntry`)
    - `lib/core/models/plan_models.dart` (`TodoSubtask`, `TodoModel`, `PlanEventModel`)
    - `lib/core/models/rollcall_models.dart` (`RollcallModel`)
  - `models.dart` menjadi pure barrel export → **0 perubahan import di feature files**.
- **`lib/core/providers/providers.dart` (2.215 baris → barrel file):**
  - Pecah menjadi:
    - `lib/core/providers/journal_provider.dart`
    - `lib/core/providers/habit_provider.dart`
    - `lib/core/providers/settings_provider.dart`
    - `lib/core/providers/media_provider.dart`
    - `lib/core/providers/health_tag_provider.dart`
  - `providers.dart` menjadi pure barrel export → **0 perubahan import di feature files**.
- **`lib/core/providers/rpg_provider.dart` (3.454 baris → modular `part` files):**
  - `lib/core/providers/rpg_provider.dart` (core state, `load`/`save`, hero stats & passive bonuses)
  - `lib/core/providers/rpg_combat_part.dart` (dungeon, raid, tower & battle simulation)
  - `lib/core/providers/rpg_gear_forge_part.dart` (gear drops, equip, salvage, upgrade, merge, fusion & perks)
  - `lib/core/providers/rpg_bounty_expedition_part.dart` (dynamic daily bounties, reroll, expeditions & companion bond)
  - `lib/core/providers/rpg_job_shop_part.dart` (job rolls, shop & key crafting)
- **`lib/core/models/rpg_models.dart` (1.941 baris → modular domain/part files):**
  - Pecah menjadi `rpg_gear_models.dart`, `rpg_boss_models.dart`, `rpg_job_models.dart`, `rpg_bounty_models.dart` dan re-export di `rpg_models.dart`.
- **`lib/core/database/database_helper.dart` (1.145 baris):**
  - Ekstrak seluruh migrasi `v2..v23` ke **`lib/core/database/database_migrations.dart`** (dengan wrapper static forwarding di `DatabaseHelper` jika ada test yang memanggil `DatabaseHelper.runV*Migration` langsung agar 100% kompatibel).

#### Gelombang D — Pemecahan Feature Screens Monolitik (`> 900` baris)
- **`lib/features/home/daet_albums_screen.dart` (2.019 baris):**
  - Ekstrak ke `daet_album_detail_screen.dart`, `album_form_sheet.dart`, dan `scrapbook_collage_sheet.dart` (re-export `DaetAlbumDetailScreen` & `showAlbumPickerSheet` di `daet_albums_screen.dart`).
- **`lib/features/home/rollcall_screen.dart` (1.819 baris):**
  - Ekstrak ke `rollcall_photo_stack_card.dart`, `rollcall_archive_widgets.dart`, dan `rollcall_viewer_sheet.dart` (re-export `WeeklyPhotoStackCard` di `rollcall_screen.dart`).
- **`lib/features/quest/quest_screen.dart` (1.644 baris):**
  - Ekstrak tab & kartu ke `quest_battle_tab.dart`, `quest_gear_tab.dart`, `quest_forge_tab.dart`, dan `quest_widgets.dart`.
- **`lib/features/habits/habits_screen.dart` (1.519 baris):**
  - Ekstrak ke `habit_tile.dart`, `add_habit_sheet.dart`, dan `habit_calendar_sheet.dart`.
- **`lib/features/home/daet_detail_screen.dart` (918 baris):**
  - Ekstrak `daet_reply_card.dart` + tambahkan `edit_reply_sheet.dart`.
- **`lib/features/settings/settings_screen.dart` (1.059 baris):**
  - Setelah penghapusan Drive Sync, ekstrak komponen reminder & sheet jadwal rollcall ke `reminder_settings_section.dart`.

---

### 5. Verifikasi & Test Suite (`Part 30`)
- **Files:** `test/part30_edit_replies_and_cleanup_test.dart` (baru), `test/backup_and_media_storage_test.dart` (refactor dari `desktop_phase3_sync_foundation_test.dart`), `test/part1_song_todo_test.dart` (update), plus seluruh test suite existing.
- **Cakupan Verifikasi:**
  1. **Zero Google Drive Sync:** Pastikan tidak ada lagi referensi `SyncProvider`, `SyncEngine`, `GoogleAuthService`, `DriveSyncClient`, `SyncSettingsSheet`, `google_sign_in`, `connectivity_plus`, atau `url_launcher` di `lib/`, `test/`, dan `pubspec.yaml`; pastikan `BackupService` export/restore `.zip` & `MediaStorage` tetap lulus 100%.
  2. **Shorebird Scripts & Workflows:** Validasi sintaks PowerShell (`release.ps1` & `scripts/shorebird_patch.ps1`), validasi struktur YAML (`shorebird.yaml`, `.github/workflows/ota_patch.yml`, `.github/workflows/base-release.yml`), dan pastikan `UpdateChecker` aman di Windows/test environment.
  3. **Edit Replies (`DB v23`):**
     - Migrasi `runV23Migration` bersifat idempoten dan menambah kolom `entry_replies.edited_at`.
     - `EntryReply.fromMap` / `toMap` / `copyWith` (termasuk clear lampiran foto, video, voice note, lagu, lokasi, weather).
     - `JournalProvider.updateReply` mempertahankan `createdAt`, mengisi `editedAt`, menolak edit pada Time Capsule terkunci, menolak reply kosong total, dan langsung memperbarui `itemsForAlbum` / `mixtapeTracks` / `placeMemoryGroups`.
     - Widget test `TweetDetailScreen`: tombol edit reply tersembunyi saat `allowEditDaets == false`, muncul saat `allowEditDaets == true`, membuka `EditReplySheet`, menyimpan perubahan, dan menampilkan indikator `'· edited'`.
  4. **Codebase Quality Gate:**
     - `flutter pub get`
     - `flutter analyze` → **0 errors, 0 warnings, 0 infos**
     - `flutter test` → **seluruh test lulus 100%**
     - Arsipkan Part 28 & Part 29 ke `daeri-history.md` setelah Part 30 selesai.

---

## Part 31 — Shop Daily Purchase Limits per Item & Weekly Limits untuk Dungeon, Raid & Starlight Tower [SELESAI]

> [!NOTE]
> **Tujuan Utama:**
> 1. Mencegah *farming* `dungeon key` (maupun item bernilai tinggi lainnya) tanpa batas dari **Star Shard Shop** dengan menambahkan **daily purchase limit** pada setiap item di `kShopItems`.
> 2. Menambahkan **weekly limit** yang terstruktur dan direset setiap **Senin 00:00** (selaras dengan `_currentWeekKey`) pada **Dungeon Stages**, **Weekly Raid**, dan **Starlight Tower** (berdampingan dengan daily limit Tower yang sudah ada), lengkap dengan indikator UI `DepartureMono` lowercase dan proteksi *Daily Bounty* agar tidak memunculkan misi yang terkunci kuota.
> 3. **0 perubahan skema SQLite** — seluruh counter harian & mingguan disimpan di `SharedPreferences` (`rpg_*`), sehingga otomatis ikut ter-backup dan ter-restore oleh `BackupSnapshotHelper` (`.zip` backup).

---

### 1. Daily Purchase Limit untuk Tiap Item di Star Shard Shop

**Akar Masalah Saat Ini:**
- Di `kShopItems` (`lib/core/models/rpg_bounty_shop_models.dart`) dan `RpgJobShopActions.buyShopItem()` (`lib/core/providers/rpg_job_shop_part.dart`), pembelian hanya memeriksa saldo `starShards`, kapasitas tas key (`maxDungeonKeys = 20`, `maxRaidKeys = 10`), serta syarat `isJobUnlocked` untuk `jobScroll`.
- Pemain yang memiliki banyak `star shards` dapat membeli `dungeon key` (`12 shards`) berkali-kali dalam satu hari lalu terus-menerus masuk Dungeon tanpa jeda.

**Rencana Implementasi:**

#### 1.1. Definisi Limit Harian pada Setiap Item Shop (`ShopItemDefinition`)
- **Files:** `lib/core/models/rpg_bounty_shop_models.dart`
- Tambahkan field `final int dailyLimit;` pada `ShopItemDefinition` sehingga setiap item di `kShopItems` memiliki aturan batas harian yang seragam dan deklaratif:
  - `dungeonKey` (`12 shards`): **`2 / day`** *(mencegah farming key dari shop untuk spam dungeon)*
  - `raidKey` (`45 shards`): **`1 / day`**
  - `expPotion` (`30 shards`): **`3 / day`**
  - `fertilizerTicket` (`55 shards`): **`3 / day`**
  - `starPrism` (`50 shards`): **`2 / day`**
  - `mysteryGearBox` (`55 shards`): **`3 / day`**
  - `weaponCrate` (`65 shards`): **`2 / day`**
  - `armorCrate` (`65 shards`): **`2 / day`**
  - `charmCrate` (`65 shards`): **`2 / day`**
  - `companionCrate` (`65 shards`): **`2 / day`**
  - `royalStarChest` (`160 shards`): **`1 / day`**
  - `jobScroll` (`120 shards`): **`1 / day`**

#### 1.2. State, Sinkronisasi Harian & Guard di `RpgProvider`
- **Files:** `lib/core/providers/rpg_provider.dart`, `lib/core/providers/rpg_job_shop_part.dart`
- **Persistensi `SharedPreferences`:**
  - `_kShopPurchaseDate = 'rpg_shop_purchase_date'` *(format `YYYY-MM-DD` dari `_todayDateKey`)*
  - `_kShopDailyPurchases = 'rpg_shop_daily_purchases'` *(JSON map `{ShopItemType.name: count}`)*
- **Helper & Getter di `RpgProvider`:**
  - `_syncShopDailyCycle()`: bila `_shopPurchaseDate != _todayDateKey`, reset `_shopPurchaseDate = _todayDateKey` dan `_shopDailyPurchases = {}`.
  - `int shopPurchasedToday(ShopItemType type)`
  - `int shopDailyLimitFor(ShopItemType type)` *(mengambil dari `kShopItems`)*
  - `int shopRemainingToday(ShopItemType type)`
  - `bool isShopItemSoldOutToday(ShopItemType type)`
- **Validasi di `buyShopItem(ShopItemType type)` (`rpg_job_shop_part.dart`):**
  - Panggil `_syncShopDailyCycle()` di awal method.
  - Tambahkan *exception/guard* sebelum memotong `_starShards`:
    - Jika `shopRemainingToday(type) <= 0`, kembalikan `ShopPurchaseResult(success: false, message: 'daily limit reached (${def.dailyLimit}/${def.dailyLimit} today)')`.
  - Setelah pembelian berhasil, increment `_shopDailyPurchases[type.name]`, lalu panggil `_savePrefs()` dan `_notify()`.

#### 1.3. Indikator Limit Harian di UI Shop (`QuestShopSheet`)
- **Files:** `lib/features/quest/quest_shop_sheet.dart`
- Pada setiap kartu item di `ListView.separated`:
  - Tampilkan status sisa kuota harian dengan `PixelText.style` (`DepartureMono`, lowercase), misalnya `'daily: ${rpg.shopRemainingToday(item.type)}/${item.dailyLimit} left'` (berubah ke warna `c.textHint` / `AppColors.roseDark` saat `0` tersisa).
  - Perbarui kondisi tombol beli (`enabled = canAfford && !soldOutToday && !keysFull && !jobLocked`) dan label tombol dengan prioritas:
    1. `soldOutToday` → `'sold out'`
    2. `keysFull` → `'maxed'`
    3. `jobLocked` → `'lv. ${RpgProvider.jobUnlockLevel}+'`
    4. Default → `'${item.costShards} shards'`

---

### 2. Weekly Limit untuk Dungeon, Weekly Raid & Starlight Tower

**Akar Masalah Saat Ini:**
- **Dungeon Stages:** Siklus boss & daftar stage yang sudah clear (`_weeklyClearedStages`) sudah reset mingguan setiap Senin (`_weeklyDungeonWeek`), namun belum ada batas jumlah pertarungan mingguan — pemain tetap bebas spam `'rematch'` atau retry berulang kali selama punya `dungeonKeys`.
- **Weekly Raid:** `_weeklyRaidAttempts` dan `_weeklyRaidClears` sudah dihitung dan di-reset tiap Senin (`_weeklyRaidWeek`), tetapi tidak pernah dibatasi.
- **Starlight Tower:** Baru memiliki batas harian (`maxDailyTowerAttempts = 3`) dan reset lantai bulanan (`_towerMonth`), belum memiliki batas mingguan (`weekly limit`).

**Rencana Implementasi:**

#### 2.1. Konstanta & State Limit Mingguan (`RpgProvider`)
- **Files:** `lib/core/providers/rpg_provider.dart`
- **Konstanta Baru di `RpgProvider`:**
  - `static const int maxWeeklyDungeonAttempts = 10;` *(cukup untuk menuntaskan Stage 1–5 + hingga 5 kali retry/rematch per minggu)*
  - `static const int maxWeeklyRaidAttempts = 5;` *(tetap mendukung chip-down HP boss dalam beberapa key sekaligus mencegah spam raid tanpa batas)*
  - `static const int maxWeeklyTowerAttempts = 12;` *(batas mingguan selain batas harian `maxDailyTowerAttempts = 3`)*
- **Persistensi `SharedPreferences`:**
  - `_kWeeklyDungeonAttempts = 'rpg_weekly_dungeon_attempts'` *(reset ke `0` di `_syncWeeklyDungeonCycle()` saat `_weeklyDungeonWeek != _currentWeekKey`)*
  - `_kWeeklyRaidAttempts` *(sudah ada — reset ke `0` di `_syncWeeklyRaidCycle()`)*
  - `_kTowerWeeklyAttemptsUsed = 'rpg_tower_weekly_attempts_used'`
  - `_kTowerWeeklyAttemptsWeek = 'rpg_tower_weekly_attempts_week'` *(reset ke `0` di `_syncTowerCycles()` saat `_towerWeeklyAttemptsWeek != _currentWeekKey`)*
- **Getter Publik:**
  - **Dungeon:** `weeklyDungeonAttempts`, `weeklyDungeonAttemptsRemaining` (`(maxWeeklyDungeonAttempts - weeklyDungeonAttempts).clamp(0, maxWeeklyDungeonAttempts)`), `canEnterWeeklyDungeon`.
  - **Raid:** `weeklyRaidAttemptsRemaining` (`(maxWeeklyRaidAttempts - weeklyRaidAttempts).clamp(0, maxWeeklyRaidAttempts)`), `canEnterWeeklyRaid`.
  - **Tower:**
    - `towerDailyAttemptsRemaining` (`(maxDailyTowerAttempts - _towerAttemptsUsed).clamp(0, maxDailyTowerAttempts)`)
    - `towerWeeklyAttemptsUsed`, `towerWeeklyAttemptsRemaining` (`(maxWeeklyTowerAttempts - _towerWeeklyAttemptsUsed).clamp(0, maxWeeklyTowerAttempts)`)
    - `towerAttemptsRemaining` mengembalikan `math.min(towerDailyAttemptsRemaining, towerWeeklyAttemptsRemaining)` agar seluruh pemanggil & test existing tetap konsisten.
    - `bool get isTowerWeeklyLimitReached => towerWeeklyAttemptsRemaining <= 0;`

#### 2.2. Enforcement di Logika Pertarungan (`rpg_combat_part.dart`)
- **Files:** `lib/core/providers/rpg_combat_part.dart`
- **`fightBoss(BossDefinition boss)`:**
  - **Weekly Raid (`boss.isWeeklyRaid`):**
    - Panggil `_syncWeeklyRaidCycle()`.
    - Cek `if (_weeklyRaidAttempts >= RpgProvider.maxWeeklyRaidAttempts || _raidKeys <= 0) return null;` sebelum memotong `_raidKeys` dan menaikkan `_weeklyRaidAttempts += 1`.
  - **Dungeon (`!boss.isWeeklyRaid`):**
    - Panggil `_syncWeeklyDungeonCycle()`.
    - Cek `if (_weeklyDungeonAttempts >= RpgProvider.maxWeeklyDungeonAttempts || _dungeonKeys <= 0) return null;` sebelum memotong `_dungeonKeys`.
    - Naikkan `_weeklyDungeonAttempts += 1` bersamaan dengan pemakaian 1 `dungeonKey`.
- **`fightTowerFloor()`:**
  - Panggil `_syncTowerCycles()`.
  - Cek `if (_towerAttemptsUsed >= RpgProvider.maxDailyTowerAttempts || _towerWeeklyAttemptsUsed >= RpgProvider.maxWeeklyTowerAttempts) return null;`.
  - Increment `_towerAttemptsUsed += 1` dan `_towerWeeklyAttemptsUsed += 1`.

#### 2.3. Sinkronisasi Context-Aware Daily Bounties (`RpgProvider`)
- **Files:** `lib/core/providers/rpg_provider.dart`
- Perbarui `_canChallengeRaidToday` dan `_isBountySpecEligible` agar Daily Bounty tidak pernah memunculkan misi yang terkunci oleh limit mingguan:
  - `bounty_raid` (`challenge the weekly raid boss`): hanya eligible jika `(_raidKeys > 0 || canCraftRaidKey) && weeklyRaidAttemptsRemaining > 0`.
  - `bounty_battle` (`win 2 dungeon battles`): hanya eligible jika `weeklyDungeonAttemptsRemaining >= 2` (saat sisa run mingguan `< 2` dan progress masih `0`, otomatis ter-swap ke Hard bounty lain yang doable).

#### 2.4. Guard Toast & Indikator UI di Quest (`QuestScreen`, `BossDetailSheet`)
- **Files:** `lib/features/quest/quest_screen.dart`, `lib/features/quest/quest_battle_tab.dart`, `lib/features/quest/quest_widgets.dart`, `lib/features/quest/boss_detail_sheet.dart`
- **Guard & Feedback Toast (`quest_screen.dart`):**
  - `_startBossBattle`:
    - Jika `boss.isWeeklyRaid && !rpg.canEnterWeeklyRaid` → tampilkan `DaeriToast.show` `'weekly raid limit reached (${RpgProvider.maxWeeklyRaidAttempts}/${RpgProvider.maxWeeklyRaidAttempts}) — resets monday'`.
    - Jika `!boss.isWeeklyRaid && !rpg.canEnterWeeklyDungeon` → tampilkan `DaeriToast.show` `'weekly dungeon limit reached (${RpgProvider.maxWeeklyDungeonAttempts}/${RpgProvider.maxWeeklyDungeonAttempts}) — resets monday'`.
  - `_startTowerBattle`:
    - Jika `rpg.isTowerWeeklyLimitReached` → tampilkan `DaeriToast.show` `'weekly tower limit reached (${RpgProvider.maxWeeklyTowerAttempts}/${RpgProvider.maxWeeklyTowerAttempts}) — resets monday'`.
    - Jika `rpg.towerDailyAttemptsRemaining <= 0` → `'no tower attempts left today — resets tomorrow'`.
- **UI Battle Tab & Boss Detail Sheet (`quest_battle_tab.dart`, `quest_widgets.dart`, `boss_detail_sheet.dart`):**
  - **Weekly Raid:** tampilkan `'${rpg.weeklyRaidAttemptsRemaining}/${RpgProvider.maxWeeklyRaidAttempts} tries left'` pada kartu/header raid dan `'weekly cap'` (disabled) bila habis.
  - **Starlight Tower:** tampilkan `'best f.${rpg.towerBestFloor} · ${rpg.towerDailyAttemptsRemaining}/${RpgProvider.maxDailyTowerAttempts} today · ${rpg.towerWeeklyAttemptsRemaining}/${RpgProvider.maxWeeklyTowerAttempts} wk'`, dan label tombol `'weekly cap'` / `'done today'` sesuai penyebab limit.
  - **Dungeon Stages:** tampilkan `'${rpg.weeklyDungeonAttemptsRemaining}/${RpgProvider.maxWeeklyDungeonAttempts} runs left · ${rpg.weeklyDungeonStage}/${kDungeonBosses.length}'` di header `dungeon stages`, dan label `'limit reached'` (disabled) pada stage yang terbuka bila kuota mingguan habis.
  - **`BossDetailSheet`:** perbarui `_entryCostLabel` untuk menampilkan sisa kuota mingguan/harian (mis. `'cost: 1 dungeon key · 8/10 weekly runs left'`, `'cost: 1 raid key · 4/5 weekly tries left'`, `'free · 2/3 today · 9/12 this week'`), dan nonaktifkan tombol aksi saat limit tercapai.
  - Seluruh teks baru wajib **lowercase**, tanpa `emoji + text`, dan menggunakan `PixelText.style` (`DepartureMono`).

---

### 3. Verifikasi & Test Suite (`Part 31`)
- **Files:** `test/part31_shop_and_weekly_battle_limits_test.dart` (baru), serta pastikan `test/part13_bond_tower_digest_capsule_test.dart`, `test/part15_quest_rebalance_notifications_test.dart`, `test/part28_widgets_and_dynamic_bounties_test.dart`, dan `test/rpg_combat_test.dart` tetap hijau.
- **Cakupan Unit & Widget Test:**
  1. **Shop Daily Limits:**
     - Setiap `ShopItemType` di `kShopItems` punya `dailyLimit > 0` dan tidak bisa dibeli melebihi `dailyLimit` pada tanggal yang sama (`buyShopItem` mengembalikan `success: false` dan `starShards` tidak berkurang).
     - `dungeonKey` tertahan di `2/day` dan `raidKey` tertahan di `1/day`; berpindah ke hari berikutnya (`_now() + 1 day`) otomatis mereset kuota pembelian harian.
     - Persistensi `rpg_shop_purchase_date` & `rpg_shop_daily_purchases` bertahan saat `rpg.load()` dipanggil ulang pada hari yang sama.
  2. **Weekly Limits (Dungeon, Raid & Tower):**
     - **Dungeon:** maksimal `maxWeeklyDungeonAttempts` (`10`) dalam 1 minggu; percobaan ke-11 mengembalikan `null` dan tidak memotong `dungeonKeys`; reset kembali ke `10/10` pada hari Senin berikutnya.
     - **Raid:** maksimal `maxWeeklyRaidAttempts` (`5`) dalam 1 minggu; percobaan ke-6 mengembalikan `null` dan tidak memotong `raidKeys`; reset pada hari Senin berikutnya.
     - **Tower:** kombinasi batas harian (`3/day`) dan mingguan (`12/week`) — melakukan `3` run/hari selama `4` hari (`12` total), lalu di hari ke-5 pada minggu yang sama tidak bisa climb meskipun kuota harian hari ke-5 masih baru; reset pada hari Senin berikutnya (sementara `towerFloor` tetap mengikuti reset bulanan `_towerMonth`).
  3. **Daily Bounty Safety:**
     - Saat `weeklyRaidAttemptsRemaining == 0`, `bounty_raid` tidak terpilih.
     - Saat `weeklyDungeonAttemptsRemaining < 2`, `bounty_battle` tidak terpilih.
  4. **Widget Tests (`QuestShopSheet` & `QuestScreen`):**
     - `QuestShopSheet` menampilkan badge sisa harian dan label `'sold out'` setelah batas harian tercapai.
     - `QuestScreen` Battle Tab menampilkan sisa kuota mingguan Dungeon/Raid/Tower dan menonaktifkan tombol saat limit habis.
  5. **Quality Gate:** `flutter analyze` (0 errors, 0 warnings, 0 infos) dan `flutter test` lulus 100%.

## Part 32 — Font style di Appearance (SELESAI)

Tujuan: ganti Nunito yang ditetapkan langsung dengan pilihan Inter (bawaan) atau Nunito, tanpa mengubah tipografi piksel dan fallback emoji.

Files: pubspec.yaml, assets/fonts/Inter.ttf dan assets/fonts/Inter-OFL.txt (baru), lib/core/theme/{app_text_styles,app_theme}.dart, lib/core/providers/settings_provider.dart, lib/main.dart, lib/features/settings/settings_screen.dart, test/{part9_polish_dark_mode,part25_home_filter_typography_scrapbook_preview}_test.dart, test/font_style_test.dart (baru).

1. Bundel Inter lokal dan simpan font_style di tabel settings yang ada.
2. Muat pilihan di SettingsProvider dan terapkan ke kedua tema.
3. Tambahkan pilihan font style dengan DaeriSegmentBar.
4. Verifikasi pewarisan font, persistensi, fallback dan pergantian tema dengan flutter test dan flutter analyze.

Hasil verifikasi Part 32: 173 tes lulus, flutter analyze tanpa temuan.

## Part 33 — Quicksand dan Lora

Tujuan: tambahkan dua pilihan font lokal untuk Appearance.
Files: assets/fonts/{Quicksand,Lora}.ttf dan assets/fonts/{Quicksand,Lora}-OFL.txt (baru), pubspec.yaml, lib/core/theme/app_text_styles.dart, lib/features/settings/settings_screen.dart.
1. Bundel font dan lisensi, lalu perluas AppFont untuk pemuatan dan penyimpanan melalui SettingsProvider.
2. Pastikan pilihan terbaca di Appearance dan pertahankan Inter sebagai bawaan.
3. Periksa aset dan deklarasi tanpa menjalankan tes sesuai permintaan.
Aset dan deklarasi diperiksa. Nama font tampil sebagai pratinjau dengan DaeriFilterChip. Tes dilewati sesuai permintaan.

## Part 34 — Preview dan editor foto untuk Daet dan reply

**Status — Implementasi selesai dan tes otomatis lulus. Uji manual Android masih terbuka.**

### Tujuan dan interaksi

Sebelumnya `MediaAttachmentPreviewList` menampilkan foto tanpa aksi pada gambar. Kini alat edit berada di preview layar penuh agar pengguna bisa memeriksa foto sebelum memutuskan untuk mengeditnya.

| Aksi pengguna | Hasil yang diharapkan |
| --- | --- |
| Ketuk tombol × di kanan atas thumbnail | Lepas hanya lampiran itu dari draft tanpa membuka preview atau menghapus file asli. |
| Ketuk bagian foto lainnya, termasuk kanan bawah | Buka foto yang dipilih secara utuh di layar penuh. Panel bawah langsung menampilkan `crop`, `text`, dan `add photo`. |
| Pilih `crop` | Geser dan perbesar foto untuk mengatur potongan. Terapkan atau batalkan potongan tanpa kehilangan layer lain. |
| Pilih `text` | Ketik teks, pilih warna dan ukuran, lalu geser ke posisi tujuan. Ketuk lagi untuk mengedit atau menghapus teks. |
| Pilih `add photo` | Pilih foto dari galeri sebagai overlay. Geser, cubit untuk mengubah ukuran, putar, atau hapus overlay. Jumlah lampiran tetap. |
| Ketuk `done` | Kembali ke draft. Ganti thumbnail pada posisi semula hanya bila ada perubahan. |
| Tutup atau tekan kembali | Tutup alat aktif terlebih dahulu. Jika ada perubahan yang belum disimpan, tawarkan `discard changes` atau `keep editing`. Preview tanpa perubahan langsung ditutup. |

Berlaku saat membuat dan mengedit Daet maupun reply. Pertahankan aturan akses edit yang ada. Viewer untuk postingan yang sudah terbit, editor foto profil, dan Rollcall tetap seperti sekarang.

### Files:

- `lib/core/widgets/media_attachment_composer.dart` — ubah interaksi thumbnail di `MediaAttachmentPreviewList`.
- `lib/core/widgets/attachment_photo_editor.dart` dan `lib/core/widgets/attachment_photo_canvas.dart` (baru) — layar preview, panel alat, kanvas, dan gestur.
- `lib/core/models/attachment_photo_edit.dart` dan `lib/core/utils/attachment_photo_renderer.dart` (baru) — state sesi dan proses ekspor.
- `lib/core/widgets/profile_photo_cropper.dart` — gunakan kembali logika crop yang sesuai. Pisahkan perhitungan area crop dari ekspor jika diperlukan.
- `lib/core/utils/media_storage.dart` — gunakan API penyimpanan yang ada.
- `lib/features/compose/compose_screen.dart`, `lib/features/home/daet_detail_screen.dart`, `lib/features/home/edit_reply_sheet.dart` — periksa integrasi komponen bersama dan alur simpan draft.
- `test/attachment_photo_editor_test.dart` dan `test/attachment_photo_renderer_test.dart` (baru) — uji interaksi dan hasil render.

### Tahap implementasi

1. **Data dan state sesi.** Pertahankan `MediaAttachmentDraft.imagePaths` tanpa migrasi database. Simpan sumber asli, area crop, dan urutan layer teks/foto di memori selama editor terbuka. Gunakan koordinat relatif terhadap foto setelah koreksi orientasi. Saat crop berubah, potong tampilan layer di batas foto tanpa menggeser posisinya terhadap objek pada foto. Simpan state sebelum membuka tiap alat agar batal hanya mengurungkan aksi alat tersebut.
2. **Render dan penyimpanan.** Gunakan transformasi yang sama untuk preview dan ekspor. Render foto beserta layer dalam urutan yang terlihat, tanpa bingkai seleksi atau kontrol editor. Hitung resolusi dari area piksel sumber dengan batas memori untuk foto besar. Hindari ekspor sementara setiap kali crop. Saat `done`, simpan hasil sebagai satu file baru melalui `MediaStorage.persistFile`. File asli tetap aman jika dipakai postingan lain. Saat hasil dibuka kembali, teks dan overlay sudah menyatu dengan foto.
3. **UI dan navigasi.** Buka editor melalui satu route layar penuh dari komponen bersama. Pisahkan target sentuh × dari gambar dengan label aksesibilitas yang jelas. Hilangkan ikon crop pada thumbnail. Tampilkan foto dengan `BoxFit.contain` dan panel bawah dalam `SafeArea`. Saat layer dipilih, arahkan gestur ke layer tersebut. Pastikan keyboard tidak menutupi input teks. Gunakan tema Daeri dan label lowercase.
4. **Integrasi draft dan kegagalan.** Kembalikan path hasil setelah ekspor berhasil. Periksa bahwa composer masih aktif dan foto pada indeks tujuan masih sesuai sebelum memperbarui draft terbaru lewat `copyWith`. Pertahankan urutan foto, teks draft, dan lampiran lain. Cegah simpan ganda. Jika picker dibatalkan, biarkan editor tetap terbuka. Jika ekspor gagal, pertahankan sesi untuk dicoba lagi dan bersihkan file sementara milik sesi.

### Verifikasi dan kriteria penerimaan

- [x] Uji ketuk tengah, tepi, bekas tombol crop, dan × pada foto kedua dari beberapa lampiran. Hanya × yang melepas foto. Geser daftar horizontal tidak membuka editor.
- [x] Uji preview tanpa edit, batal crop, buang perubahan, batal pilih overlay, dan gagal simpan. Pastikan sesi tetap tersedia saat ekspor gagal.
- [x] Uji piksel hasil crop, rotasi dan urutan overlay pada foto portrait dan landscape. Simpan PNG berisi teks, buka ulang, dan periksa bahwa isi file asli tetap sama.
- [x] Uji geser overlay pada layar 320 × 568 dengan tema gelap. Jalankan analyzer dengan fatal infos dan warnings serta seluruh suite Flutter. Hasil akhir 179 tes lulus dan analyzer tanpa temuan.
- [ ] Uji kombinasi crop, teks, dan overlay lalu crop ulang. Bandingkan posisi, skala, rotasi, urutan, serta area yang terpotong antara preview dan file hasil pada foto portrait dan landscape.
- [ ] Periksa alur buat/edit Daet dan reply dari galeri maupun kamera. Simpan postingan, buka kembali, dan pastikan hasil edit tampil di urutan yang benar tanpa mengubah sumber asli.
- [ ] Periksa keyboard dan batal input teks, tema terang/gelap, foto besar, serta regresi crop profil dan lampiran nonfoto di perangkat Android. Saat verifikasi, `adb devices` tidak mendeteksi perangkat.

Editor membatasi sisi terpanjang foto utama hingga 3072 piksel dan overlay hingga 1536 piksel untuk mengendalikan penggunaan memori. Koordinat layer menggunakan piksel foto yang sudah didekode. Preview dan ekspor memakai fungsi gambar yang sama. File hasil berupa PNG datar tanpa perubahan skema database.

## Part 35 — Feature Cleanup, Font Lucu Tambahan, dan Redesign Gaya iPhone (iOS Aesthetic) [SELESAI]

**Status — Implementasi selesai, `flutter analyze` (0 issues) dan `flutter test` (180/180 lulus). Albums & Scrapbook Collage dipertahankan.**

### 1. Tujuan & Referensi Layar (iPhone vs Samsung Galaxy A15)

Mengubah Daeri menjadi lebih ringkas (menghapus fitur yang tidak dipakai), memperkaya pilihan font lucu, dan merombak sistem desain UI agar terasa **iPhone / iOS-native** (translucent glass bars, grouped inset cards, Cupertino controls, iOS swipe-back & sheets) sambil tetap mempertahankan palet pastel Daeri.

#### Perbandingan Ukuran Layar (Logical Points / dp)

| Perangkat | Resolusi Fisik | Rasio | Ukuran Logis (Width × Height) | Catatan |
| --- | --- | --- | --- | --- |
| iPhone SE (2nd/3rd) | 750 × 1334 px | 16:9 | `375 × 667 pt` | Layar compact klasik |
| iPhone 13 / 14 (6.1") | 1170 × 2532 px | 19.5:9 | `390 × 844 pt` | Standar iPhone modern |
| iPhone 14 Pro / 15 / 16 (6.1") | 1179 × 2556 px | 19.5:9 | `393 × 852 pt` | Standar iPhone terbaru |
| iPhone 16 Pro (6.3") | 1206 × 2622 px | 19.5:9 | `402 × 874 pt` | Sedikit lebih lebar |
| iPhone 15 / 16 Pro Max (6.7"–6.9") | 1290×2796 / 1320×2868 | 19.5:9 | `430 × 932 pt` / `440 × 956 pt` | Layar besar |
| **Samsung Galaxy A15 (6.5")** | **1080 × 2340 px** | **19.5:9** | **~`360 × 780 dp` (default One UI) atau `384`–`411 dp`** | Aspek rasio identik dengan iPhone modern (19.5:9) |

#### Rekomendasi UI Scale (`ResponsiveViewport`)

- Saat ini `ResponsiveViewport.kMinLogicalWidth = 412.0` (patokan Android Pixel) dan default `UiScalePreset.cozy = 0.92`.
- Untuk mendapatkan proporsi **iPhone standar (6.1")** di Samsung A15:
  - Ubah `kMinLogicalWidth` dari `412.0` menjadi **`390.0`** (lebar logis iPhone 13/14/15).
  - Gunakan preset default **`cozy` (`0.92`)** atau **`ios` (`0.94`)** sehingga pada layar Samsung A15 (`360–384 dp`), lebar kanvas efektif berada di kisaran **`390–408 pt`** — pas seperti iPhone 6.1"–6.3" (card, tab bar, dan tipografi terasa crisp, tidak kebesaran seperti `360 dp` mentah dan tidak terlalu kecil seperti `0.85`).
  - Pertahankan `compact (0.85)`, `cozy (0.92)`, dan `standard (1.0)` sebagai opsi di Appearance agar tetap fleksibel.

---

### 2. Tahap Pelaksanaan

#### Phase 1 — Feature Cleanup, Penyederhanaan Filter & UX Polish

Daftar item cleanup yang **sudah dikonfirmasi user**:
1. **Hapus Mixtape (`mixtape_screen.dart`):** Hapus route `/mixtape` di `lib/core/router.dart`, hapus entry navigasi di `HomeScreen` / `AppShell`, dan hapus `lib/features/home/mixtape_screen.dart` beserta test terkait (lampiran lagu di Daet tetap dipertahankan jika masih dipakai di timeline, atau ikut dibersihkan sesuai kebutuhan).
2. **Hapus Fitur Pin Daet:** Karena sudah ada fitur `Saved`, hapus aksi Pin/Unpin dari menu Daet (`tweet_card.dart`, `daet_detail_screen.dart`, `home_screen.dart`), hapus filter `_MediaTypeFilter.pinned`, dan pertahankan kolom DB `is_pinned` secara pasif (atau abaikan di UI) agar migrasi tidak merusak data lama.
3. **Hapus Fitur Share Daet:** Hapus `lib/features/home/daet_share_card_sheet.dart` dan tombol/aksi share card dari `TweetCard` & `DaetDetailScreen`.
4. **Sederhanakan Filter di Seluruh Aplikasi (`home_screen.dart`, `plan_tab.dart`, `habits_screen.dart`, `media_screen.dart`):**
   - **Home (`home_screen.dart`):** Ringkas `_MediaTypeFilter` (`all, photos, videos, songs, voice, places, pinned`) menjadi kategori yang lebih simpel (`all`, `media`, `audio`, `places`) dengan tampilan teks/chip bersih tanpa deretan ikon padat.
   - **Health / Plan (`plan_tab.dart`):** Ringkas `_PlanTaskFilter` (`all, pending, noDate, today, overdue, important`) dan `_PlanTaskSort` yang terlalu ramai menjadi filter inti yang ringkas (misalnya `all`, `today`, `upcoming`/`overdue`, `important`) dengan kontrol iOS yang rapi (menu popover / segmented bar), bukan deretan chip penuh ikon.
   - **Tab lain (`habits_screen.dart`, `media_screen.dart`):** Audit dan rapikan bar filter serupa agar konsisten bersih, tanpa ikon berlebihan.
5. **Completed Tasks Auto-Closed Default (`lib/features/health/plan_tab.dart`):** Ubah nilai awal `_showCompleted` dari `true` menjadi `false` agar bagian `completed (...)` tertutup otomatis secara default.
6. **Auto-Fetch Lokasi Saat Compose Daet (`compose_screen.dart` & `location_picker_sheet.dart`):**
   - Tambahkan `geolocator` di `pubspec.yaml` + izin lokasi (`ACCESS_COARSE_LOCATION` / `ACCESS_FINE_LOCATION`) di `android/app/src/main/AndroidManifest.xml`.
   - Saat membuka `ComposeScreen` untuk Daet baru (bukan edit), coba ambil koordinat perangkat secara otomatis di background dengan timeout singkat, lalu reverse-geocode via OpenStreetMap Nominatim (reuse `Dio` di `location_picker_sheet.dart`) untuk mengisi lokasi awal. Jika izin ditolak / GPS mati / offline, gagal secara senyap tanpa mengganggu proses menulis.

> [!NOTE]
> **Klarifikasi Opsional — Albums vs Scrapbook:**
> Di codebase saat ini, `DaetAlbumsScreen` (`lib/features/home/daet_albums_screen.dart`) adalah fitur **Scrapbook Albums** itu sendiri, sedangkan `_ScrapbookCollageSheet` (`lib/features/home/scrapbook_collage_sheet.dart`) adalah **sheet ekspor kolase gambar** di dalam sebuah Album. Konfirmasi jika ingin mempertahankan Albums (dengan/tanpa collage sheet) atau menghapus keduanya.

Langkah teknis Phase 1:
1. **UI & Router:** Hapus route, entry menu, tombol Pin/Share, dan sederhanakan filter bar di `HomeScreen`.
2. **State & Location Service:** Buat helper auto-lokasi (`LocationService` / perluas `LocationPickerSheet`) dengan cache & timeout aman, lalu integrasikan ke `ComposeScreen`.
3. **Database & Backup:** Jaga agar `DatabaseHelper` & `BackupService` tetap aman saat membaca backup lama tanpa crash.
4. **Verifikasi Phase 1:** `flutter analyze` (0 issues) dan `flutter test` lulus.

---

#### Phase 2 — Tambah Font Lucu & Kawaii Baru

Font lokal saat ini: `Inter` (default), `Nunito`, `Quicksand`, `Lora` (+ `DepartureMono`, `DaeriEmoji`).

Kandidat font baru (lisensi OFL, di-bundle offline di `assets/fonts/`):
1. **`Fredoka`** — rounded, bouncy, sangat cocok untuk nuansa playful/cute ala iOS.
2. **`Mali`** — gaya tulisan tangan rapi dan imut, cocok untuk nuansa diary/jurnal.
3. **`Comfortaa`** — rounded geometris yang lembut dan modern.
4. **`Varela Round`** — clean rounded yang mirip perpaduan SF Rounded & Quicksand.

Langkah teknis:
1. **Assets & Manifest:** Tambahkan file `.ttf` dan `-OFL.txt` ke `assets/fonts/` dan daftarkan `family` di `pubspec.yaml`.
2. **Theme & Provider:** Tambahkan enum entry di `AppFont` (`lib/core/theme/app_text_styles.dart`) dengan label ramah dan preview font di `SettingsScreen` (`lib/features/settings/settings_screen.dart`). `SettingsProvider` sudah menyimpan `font_style` berdasarkan `font.name`, jadi kompatibel mundur.
3. **Emoji Fallback:** Pastikan semua font baru tetap mewarisi `AppTextStyles.emojiFallback` (`DaeriEmoji`).

---

#### Phase 3 — Redesign UI "iPhone Banget" (iOS / Cupertino Aesthetic) & UI Scale

**Files terdampak (perkiraan):**
- `lib/core/theme/responsive.dart` — sesuaikan `kMinLogicalWidth = 390.0` dan kalibrasi preset `UiScalePreset`.
- `lib/core/theme/app_colors.dart`, `app_theme.dart`, `app_text_styles.dart` — tambah token iOS grouped background, hairline border (`0.5px`), frosted glass surface, `CupertinoPageTransitionsBuilder` (swipe-back gesture), dan penyesuaian tracking/weight ala SF Pro.
- `lib/core/router.dart` — ganti `AppShell` bottom `NavigationBar` Material 3 menjadi floating/docked **iOS Translucent Tab Bar** (`BackdropFilter` blur + `CupertinoIcons` + hairline divider tipis, tanpa pill indicator).
- `lib/core/widgets/` — perbarui komponen bersama (`daeri_widgets.dart`, `daeri_sheet`, `daeri_toast`, `daeri_segment_bar`, `pixel_ui.dart` jika masih dipakai) menuju gaya iOS:
  - **Grouped Inset Section** (`borderRadius: 16–20`, surface bersih, divider indent `16px`).
  - **Cupertino Controls:** `CupertinoSwitch.adaptive` / `CupertinoSwitch`, `CupertinoSlidingSegmentedControl` style untuk segment bar, `CupertinoDatePicker` (wheel picker) untuk tanggal/jam, `CupertinoAlertDialog` / `CupertinoActionSheet` untuk konfirmasi & menu opsi.
  - **iOS Large Title Header:** AppBar/Sliver header dengan judul besar bold di kiri saat scroll di atas dan title centered + frosted blur saat di-scroll.
  - **Haptic Feedback:** `HapticFeedback.selectionClick()` untuk pergantian tab, switch, dan segment control.
- `lib/features/*` — migrasi bertahap screen utama (`Home`, `Health`, `Media`, `Profile`, `Settings`, `Compose`) ke komponen iOS bersama di atas tanpa menduplikasi styling.

---

### 3. Rencana Verifikasi

1. Jalankan `flutter analyze` (wajib 0 errors, 0 warnings, 0 infos) di akhir setiap phase.
2. Jalankan `flutter test` untuk seluruh test yang tersisa + tambahkan unit/widget test untuk:
   - `ResponsiveViewport` pada ukuran Samsung A15 (`360 × 780 dp`) dan iPhone 15 (`393 × 852 pt`).
   - Pilihan `AppFont` baru (load, persist di `SettingsProvider`, fallback `DaeriEmoji`).
   - Navigasi `AppShell` iOS tab bar dan transisi swipe-back.
3. Uji visual langsung di Samsung A15 (light mode & dark mode, keyboard muncul di compose, bottom sheet, dan scroll performance frosted blur).

## Perbaikan FAB pada navigasi bawah

Files: `lib/core/router.dart`, `test/state_preservation_test.dart`.

- Periksa pilihan font dan fallback pengaturan lama tanpa migrasi data.
- Cegah bilah navigasi menutupi FAB pada scaffold di setiap tab.
- Selesai. FAB teruji di Home, Plan, Habits, Cycle dan Media. Tes Quest memastikan kartu Stage 5 tampil penuh dan tombol fight bisa ditekan saat daftar digulir sampai akhir.

## Pilihan font dan ketebalan v6.6.2

Files: `assets/fonts`, `pubspec.yaml`, `lib/core/theme/{app_text_styles,app_theme}.dart`, `lib/core/providers/settings_provider.dart`, `lib/main.dart`, `lib/features/settings/settings_screen.dart`, `lib/core/widgets/simple_markdown.dart`, `lib/features/compose/compose_screen.dart`, `lib/features/home/{daet_detail_screen,daet_album_detail_screen,edit_reply_sheet,rollcall_editor_sheet}.dart`, `test/font_style_test.dart`.

- Sinkronkan main, hapus empat keluarga font dan pertahankan fallback Nunito untuk preferensi lama.
- Simpan font_weight di tabel settings. Gunakan tema terang dan gelap untuk teks, editor, serta pratinjau pilihan regular, medium dan bold.
- Sesuaikan pratinjau ketebalan di `lib/core/widgets/widgets.dart` agar mengikuti gaya label.
- Selesai. Seluruh 182 tes lulus, analisis statis bersih, dan APK debug memuat sepuluh keluarga font yang diminta.

## Lokasi manual dan tujuh pilihan font

Files: `lib/features/compose/compose_screen.dart`, `lib/core/utils/location_service.dart`, `android/app/src/main/AndroidManifest.xml`, `pubspec.yaml`, `pubspec.lock`, `assets/fonts`, `lib/core/theme/app_text_styles.dart`, `test/font_style_test.dart`.

- Hapus deteksi lokasi perangkat dan izin Android. Pertahankan lokasi di draf, entri lama, dan pencarian manual.
- Batasi AppFont ke tujuh pilihan, gunakan Nunito untuk pilihan lama yang hilang, dan pertahankan aset internal emoji dan Quest.
- Selesai. Seluruh 182 tes lulus dan analisis Flutter bersih. APK debug memuat tujuh pilihan font serta kedua font internal tanpa Varela Round atau izin lokasi.

---

## Part 32 — Perbaikan Semantics Tab Bar & Polish UI iPhone / iOS

**Tujuan:**
1. Memperbaiki 3 test gagal (`part29_edit_daet_plan_cleanup_tab_state_test.dart` & `state_preservation_test.dart`) akibat node `Semantics` pada `_IosTabItem` menggabungkan label dengan teks anak (`'health\nhealth'`).
2. Menyelesaikan polish UI bergaya iPhone (iOS / Cupertino) pada komponen bersama dan layar Settings tanpa merusak tema pastel, aturan copywriting lowercase, atau tipografi `DepartureMono` di Daeri Quest.

**Files:**
- `lib/core/router.dart` — tambahkan `excludeSemantics: true` pada `Semantics` di `_IosTabItem` agar label semantik persis sama dengan `tabs[i].label`.
- `lib/core/widgets/daeri_toast.dart` — ubah `showDaeriConfirmDialog` & `showDaeriInputDialog` memakai `CupertinoAlertDialog` + `CupertinoDialogAction` + `CupertinoTextField` (tetap mendukung `usePixelFont` untuk Daeri Quest dan teks lowercase).
- `lib/core/widgets/widgets.dart` — hilangkan splash Material pada `DaeriCard` dan beri hairline border `0.5px` + radius `16` ala iOS grouped card.
- `lib/core/theme/app_theme.dart` — tambahkan hairline border `0.5px` di bawah `AppBarTheme` (light & dark) ala `CupertinoNavigationBar`.
- `lib/features/settings/settings_widgets.dart` & `lib/features/settings/settings_screen.dart` — ubah `_SettingsGroupCard` agar menampilkan inset hairline divider `0.5px` antar baris, pakai `CupertinoSwitch`, `CupertinoActivityIndicator`, dan ikon badge `borderRadius: 9` ala iOS Settings.

**Verifikasi:**
- `flutter analyze` (0 errors, 0 warnings, 0 infos).
- `flutter test` (seluruh 183+ test lulus).

---

## Part 36 — Polish UI iPhone / iOS Menyeluruh & Ekspansi Item Daeri Quest [SELESAI]

**Tujuan:**
1. Menyempurnakan tampilan UI di seluruh aplikasi agar terasa lebih autentik seperti **UI iPhone (iOS / Cupertino)** tanpa mengubah palet pastel Daeri, aturan copywriting `lowercase`, maupun tipografi `DepartureMono` di Daeri Quest.
2. Menambahkan item-item baru di **Daeri Quest** secara menyeluruh (Weapon, Armor, Charm, Companion, Fusion Recipes, Pixel Sprites, Shop Consumables, dan Codex).
3. Memperbaiki 3 test gagal pada `part29_edit_daet_plan_cleanup_tab_state_test.dart` dan `state_preservation_test.dart` (`SemanticsHandle` / tab bar test).

### 1. Polish UI iPhone / iOS (`Core Theme`, `Router`, `Shared Widgets`, `Settings`, `Pickers`)
**Files:**
- `lib/core/router.dart` — tambahkan dukungan `activeIcon` pada `DaeriNavTab` agar tab yang tidak aktif memakai ikon outline (`CupertinoIcons.house`, `heart`, `shield`, `film`, `person`) dan tab aktif memakai ikon filled (`_fill`), khas tab bar iOS.
- `lib/core/theme/app_theme.dart` — tambahkan hairline border `0.5px` di bawah `AppBarTheme` (light & dark) ala `CupertinoNavigationBar`, serta rapikan `inputDecorationTheme` agar lebih lembut.
- `lib/core/widgets/widgets.dart` — perbarui `DaeriCard` agar memakai gaya iOS grouped inset card (`borderRadius: 16`, hairline border `0.5px`, tanpa Material ripple splash), dan tambahkan shared helper **`showDaeriDatePicker`** & **`showDaeriTimePicker`** berbasis `CupertinoDatePicker` (wheel picker iOS dengan header `cancel` / `done`).
- `lib/core/widgets/daeri_toast.dart` — ubah `showDaeriConfirmDialog` dan `showDaeriInputDialog` agar memakai `CupertinoAlertDialog`, `CupertinoDialogAction`, dan `CupertinoTextField` (via `showCupertinoDialog`), tetap mendukung `usePixelFont` untuk Daeri Quest.
- `lib/features/settings/settings_widgets.dart` & `lib/features/settings/settings_screen.dart` — tambahkan inset hairline divider `0.5px` antar baris di `_SettingsGroupCard`, pakai `CupertinoSwitch` & `CupertinoActivityIndicator`, ikon badge rounded-square `borderRadius: 9` ala iOS Settings, serta ganti `showTimePicker` dengan `showDaeriTimePicker`.
- Migrasi `showDatePicker`, `showTimePicker`, `Switch.adaptive`, dan `CircularProgressIndicator` di layar utama (`home_screen.dart`, `compose_screen.dart`, `plan_item_sheet.dart`, `plan_tab.dart`, `cycle_tab.dart`, `add_habit_sheet.dart`, `add_expense_sheet.dart`, `add_media_review_screen.dart`, `media_detail_screen.dart`, `edit_profile_screen.dart`, `rollcall_editor_sheet.dart`, `media_screen.dart`) ke komponen iOS bersama di atas.

### 2. Ekspansi Item Daeri Quest (Semua Slot Gear, Fusion, Shop & Codex)
**Files:**
- `lib/core/models/rpg_gear_models.dart` — tambahkan 12 template gear baru (masing-masing 2 normal + 1 fusion-exclusive per slot):
  - **Weapon:** `clover_crossbow`, `cloud_halberd`, `lunar_eclipse_glaive` *(fusion)*
  - **Armor:** `matcha_haori`, `sunlit_cuirass`, `sakura_empress_robe` *(fusion)*
  - **Charm:** `honey_compass`, `cloud_pinwheel`, `matcha_jade_seal` *(fusion)*
  - **Companion:** `peach_shiba`, `star_jellyfish`, `honey_cloud_bear` *(fusion)*
  - Tambahkan 4 `FusionRecipe` baru untuk 4 item fusion-exclusive di atas.
- `lib/core/models/rpg_bounty_shop_models.dart` — tambahkan support type & quote untuk companion baru (`peach_shiba`, `star_jellyfish`, `honey_cloud_bear`), serta 2 item shop baru: `grandExpElixir` (`grand starlight elixir`, +150 exp) dan `flowerTreatPack` (`flower petal treat`, +1 treat untuk companion bond).
- `lib/core/providers/rpg_job_shop_part.dart` — tangani pembelian `ShopItemType.grandExpElixir` dan `ShopItemType.flowerTreatPack` (termasuk field `flowerTreatsGained` pada `ShopPurchaseResult` jika diperlukan).
- `lib/core/models/rpg_models.dart` / `rpg_boss_models.dart` (jika `ShopPurchaseResult` ada di sana), `lib/features/quest/quest_shop_sheet.dart`, `lib/core/models/codex_models.dart` — sinkronkan sprite mapping & daftar `kCodexItems`.
- `lib/core/widgets/pixel_sprites.dart` — tambahkan 12×12 pixel art sprite untuk seluruh 12 gear baru + `grand_exp_elixir`, serta pemetaan warna di `DynamicHeroPixelSprite`.

### 3. Verifikasi & Test
- Perbaiki 3 test yang gagal (`SemanticsHandle` di `part29_edit_daet_plan_cleanup_tab_state_test.dart` & `state_preservation_test.dart`).
- Tambahkan unit/widget test di `test/` untuk memverifikasi item-item baru Daeri Quest (template, fusion recipe, shop purchase, pixel sprite) dan komponen iOS (`showDaeriConfirmDialog`, `showDaeriDatePicker`).
- Jalankan `flutter analyze` (wajib 0 issues) dan `flutter test` (seluruh suite lulus).
