# Daeri — Implementation Plan

> [!NOTE]
> **Status Terkini:**
> - **Phase 2, Batch 1–4 & Part 1–13 + Custom Emoji Fallback (`DaeriEmoji.ttf`):** **SELESAI** *(seluruh detail historis Part 1–13 sudah diarsipkan rapi di [daeri-history.md](daeri-history.md))*.
> - **Part 14** (Companion Expeditions, Multi-Tier Job Awakening Lv. 30/60/99, Cozy Flower Bouquet, Savings Jar, Night Wind-Down & Daet Scrapbook Albums): **SELESAI**
> - **Part 15** (Responsive Viewport & Anti-Overflow Polish + Daeri Quest Rebalance, Full Stat Breakdown, Weekly Raid Counter, Unique Boss Drops & Notification Reminder Fix): **SELESAI** *(Track A, B, dan C seluruhnya telah diimplementasikan dan terverifikasi lewat `flutter analyze` & full `flutter test`)*.
> - Database saat ini berada di `version: 15`.

> [!IMPORTANT]
> **UI Copy & Typography Rules (Wajib untuk Seluruh Fitur Baru & Refactor):**
> 1. **Lowercase Only:** Seluruh teks UI, label tombol, tab, badge, nama item RPG, snackbar/toast, dialog konfirmasi, dan placeholder wajib menggunakan huruf kecil (`lowercase`).
> 2. **No Emoji + Text & No Checkmark in UI Text:** Dilarang menggabungkan emoji dengan teks dalam satu string (`emoji + text`, misal `'daeri quest ⚔️'`, `'keep key ✨'`, `'backup zip ready 🌸'`) maupun tanda checklist (`✓` / `✅`) agar tampilan bersih dan tidak terasa seperti teks *generative AI*. Emoji **tetap diperbolehkan jika berdiri sendiri (standalone emoji)** sebagai ikon/visual terpisah (misal widget `Text('🏆')` di slot ikon, avatar, atau input catatan user).
> 3. **Daeri Quest Typography:** Seluruh teks di dalam Daeri Quest (termasuk Shop, Forge, Battle, Job Roll, Gear Detail, Raid Key Popup, dan World Book) wajib memakai `DepartureMono` (`PixelText.style`), kecuali wordmark `'daeri'` di AppBar.
> 4. **Emoji Fallback:** Seluruh gaya teks (`AppTheme`, `AppTextStyles`, `PixelText`) mempertahankan `fontFamilyFallback: const ['DaeriEmoji']` agar emoji tetap merender `DaeriEmoji.ttf` tanpa menimpa `Nunito` atau `DepartureMono`.
>
> **Codebase & Architecture Rules (Wajib untuk Seluruh Fitur Baru & Refactor):**
> 1. **Codebase Harus Selalu Clean:** Nol warning/error dari `flutter analyze` — tidak boleh ada unused imports, unused variables, atau dead code. Pecah widget atau method yang panjang menjadi komponen/helper yang kecil, fokus, dan mudah dibaca.
> 2. **Cek Component yang Sudah Ada Sebelum Bikin Baru:** Sebelum membuat widget atau helper baru, selalu cek terlebih dahulu `lib/core/widgets/` (`DaeriCard`, `DaeriChip`, `DaeriFilterChip`, `DaeriSegmentBar`, `DaeriIconBadge`, `DaeriEmptyState`, `DaeriSectionHeader`, `DaeriFloatingAddButton`, `DaeriSheetHandle`, `showDaeriBottomSheet`, `DaeriToast`, `showDaeriConfirmDialog`, `showDaeriInputDialog`, `PixelBox`, `PixelButton`, `PixelProgressBar`, `MediaAttachmentToolbar`, `MediaAttachmentPreviewList`, dll.) serta `lib/core/utils/` (`time_formatter.dart`, `number_formatter.dart`, `achievement_hooks.dart`, dll.). Hindari duplikasi komponen antar fitur.
> 3. **Jangan Kebanyakan Hard Code:** Dilarang menyebar hex color (`Color(0x...)`), palet warna berulang, format tanggal/mata uang berulang, atau konstanta konfigurasi di dalam file feature/UI. Pusatkan warna di `AppColors` (`lib/core/theme/app_colors.dart`), tipografi di `AppTextStyles`, dan helper format di `lib/core/utils/`.

---

## Part 15 — Responsive Viewport Polish & Daeri Quest Rebalance + QOL [SELESAI]

### Track A — Proportional Viewport & Anti-Overflow Polish [SELESAI]

#### 1. Global Proportional Viewport (`ResponsiveViewport`) & Independent Typography
- **Masalah yang dilaporkan:** Saat pengguna mengubah **Screen Zoom (Display Size)** atau **Font Size sistem** di HP, ukuran elemen menjadi tidak proporsional dan banyak komponen (terutama di Daeri Quest) terpotong/overflow.
- **Solusi yang diterapkan:**
  - `ResponsiveViewport` di `lib/core/theme/responsive.dart` (dipasang di `MaterialApp.builder` pada `lib/main.dart`) mengunci `MediaQuery.textScaler` ke **`TextScaler.noScaling`** agar aplikasi menggunakan skala tipografi sendiri dan tidak terpengaruh font sistem HP.
  - Menetapkan lebar logis minimal **`412 dp`** (`kMinLogicalWidth = 412.0`): pada layar lebih sempit atau Screen Zoom besar (`< 412 dp`), seluruh viewport diskalakan turun secara proporsional (termasuk `padding`, `viewInsets`, dan `devicePixelRatio`); pada layar `>= 412 dp`, dirender 1:1 secara natural.
  - Merapikan layout rentan terpotong di **Daeri Quest** (`quest_screen.dart` & `expedition_sheet.dart`): Hero Header top row, pemisahan baris currency badge & stat strip (`atk/hp/def/crit`), header `starlight tower`, `dungeon stages`, `companion expeditions`, `gear bag`, rasio grid `equipped`, dan teks loadout preset.
  - Diverifikasi dengan widget test lintas 5 layar utama pada simulasi `320 dp` + font sistem `1.6x` (`test/responsive_viewport_test.dart`).
- **Tindak lanjut (jika ditemukan di QA device):** Audit tambahan untuk seluruh bottom sheet/dialog sekunder (`boss_battle_sheet`, `quest_shop_sheet`, `gear_detail_sheet`, `job_roll_sheet`, `codex_screen`, `plant_screen`, `expense_screen`).

---

### Track B — Daeri Quest Algorithm Rebalance & QOL [SELESAI]

#### 2. Weekly Dungeon Reset & Evaluasi Algoritma ("Hard Mode, Bukan Hardcore")
- **Masalah saat ini:**
  - Drop rate `dungeon key` dari task saat ini `35%` (butuh ~14–15 task selesai untuk 5 key), sementara progres dungeon stage 1–5 direset **setiap hari** (`_syncDailyDungeonDate`) kembali ke Stage 1. Akibatnya pemain terasa dipaksa grind harian yang terlalu hardcore.
- **Perubahan yang direncanakan:**
  - **Ubah Reset Dungeon dari Daily → Weekly** (reset setiap awal minggu, misal Senin `00:00`, menggantikan `_dailyDungeonDate` / `_dailyDungeonStage` menjadi pelacakan mingguan `weeklyDungeonWeek` & `weeklyDungeonStage`, sambil mempertahankan migrasi data lama yang aman).
  - **Label UI:** Ubah copy `'resets daily · X/5'` di `quest_screen.dart` menjadi `'resets weekly · X/5'`.
  - **Balancing Ekonomi Key & Drop ("Hard Mode, Bukan Hardcore"):**
    - Pertahankan tingkat kesulitan taktis boss (butuh upgrade gear/set/job untuk menembus stage tinggi & raid), namun perhalus aksesibilitas key:
      - Tambah mekanisme **pity key** atau naikkan `taskDungeonKeyDropChance` (mis. `45%` + jaminan minimal 1 key per 3 task jika belum drop) serta peluang bonus `dungeon key` dari klaim daily bounty.
      - Sesuaikan `weeklyFirstClearGearDropChance` (`~45%`) vs `repeatBossGearDropChance` (`~25%`) agar farming ulang stage tertentu tetap terasa memuaskan.
      - Evaluasi kurva stat stage 3→4→5 (`480 → 800 → 1250` rec power) dan HP Weekly Raid (`2200 HP`) agar progres 1 minggu terasa menantang namun realistis dicapai.

#### 3. Full Status Breakdown (`show full` di Hero Header Daeri Quest)
- **Kenapa berguna:** Pemain bisa melihat secara transparan dari mana total `atk`, `hp`, `def`, `crit`, dan `pwr` berasal, sehingga lebih mudah menyusun build gear, set bonus, dan job.
- **Mekanik & UI:**
  - Tambahkan tombol kecil **`show full`** (dengan `PixelText.style`, lowercase) di dekat stat strip Hero Header pada `quest_screen.dart`.
  - Saat diketuk, tampilkan modal/bottom sheet **`HeroStatsBreakdownSheet`** berisi rincian terstruktur per kategori:
    1. **base hero** (berdasarkan level saat ini)
    2. **equipped gear** (rincian tiap slot: `weapon`, `armor`, `charm`, `companion` lengkap dengan level `+N`, rating bintang, dan kontribusi stat masing-masing)
    3. **set bonuses** (daftar set aktif 2pc / 4pc beserta bonus statnya)
    4. **job & awakening** (bonus pasif base job + tier cabang aktif)
    5. **passive & cozy buffs** (bonus Herbarium species, Badges unlocked, Bouquet crit/exp buff, Companion Bond bonus)
    6. **total summary** (total akhir `atk`, `hp`, `def`, `crit%`, dan `pwr` yang cocok 100% dengan kalkulasi `RpgProvider`).

#### 4. Weekly Raid Counter (Info Jumlah Raid Minggu Ini)
- **Kenapa berguna:** Memberi catatan progres usaha melawan `chaos insomnia lord` sepanjang minggu berjalan.
- **Mekanik & UI:**
  - Simpan counter `weeklyRaidAttempts` (jumlah percobaan raid minggu ini) dan `weeklyRaidClears` (jika sudah tumbang minggu ini) yang otomatis reset setiap pergantian minggu bersama reset HP Weekly Boss.
  - Tampilkan tulisan kecil di header/kartu `weekly raid` pada `quest_screen.dart`, misal: `'raided 2x this week'` (atau `'not raided yet'` jika 0).

#### 5. Unique Boss Drop Tables (Loot Pool Khusus per Monster)
- **Kenapa berguna:** Setiap boss di dungeon punya identitas loot tersendiri sehingga pemain bisa memilih stage mana yang ingin di-farm (misal butuh `armor` → lawan `sleepy slime`, butuh `companion` → lawan `burnout dragon`).
- **Rancangan Drop Table per Boss (`BossDefinition` + `RpgProvider.fightBoss`):**
  - **Stage 1 — `sleepy slime`:** `star shards`, peluang `dungeon key` / `morning mist`, unique gear pool → **`armor`**
  - **Stage 2 — `deadline goblin`:** `star shards`, peluang `dungeon key` / `fertilizer`, unique gear pool → **`weapon`**
  - **Stage 3 — `midnight overthinker`:** `star shards`, peluang `star prism` / `sunbeam bottle`, unique gear pool → **`charm`**
  - **Stage 4 — `burnout dragon`:** `star shards`, peluang `raid key` / `flower treats`, unique gear pool → **`companion`**
  - **Stage 5 — `eclipse seraph`:** `star shards`, peluang `star prism` + `raid key`, unique gear pool → **high-tier `weapon` / `armor`** (rarity bias lebih tinggi)
  - **Weekly Raid — `chaos insomnia lord`:** `star shards` besar, `star prism`, `job scroll`, dan peluang tinggi gear **rare–legendary semua slot**.
- **UI Preview:** Tampilkan ringkasan drop kecil di bawah nama/power pada `_BossCard` (mis. `'drops: shards · key · armor'`) agar pemain langsung tahu monster mana yang harus dilawan.

---

### Track C — Notification Reminder Fix (Android 13+ & Local Timezone) [SELESAI]

#### 6. Perbaikan Menyeluruh Notification Reminder (`plant`, `habit`, `cycle`)
- **Akar masalah yang ditemukan di codebase:**
  1. **`AndroidManifest.xml` belum punya permission & receiver:** Belum ada `POST_NOTIFICATIONS` (wajib Android 13+), `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, serta `<receiver>` `ScheduledNotificationReceiver` dan `ScheduledNotificationBootReceiver` — sehingga jadwal `zonedSchedule` tidak pernah dipicu oleh Android.
  2. **Timezone lokal belum diset:** `NotificationService.init()` hanya memanggil `tz.initializeTimeZones()` tanpa `tz.setLocalLocation(...)`, membuat `tz.local` jatuh ke **UTC (meleset 7 jam di WIB)**.
  3. **Belum ada runtime permission request:** Toggle reminder di Settings belum meminta izin notifikasi (`requestNotificationsPermission()`) maupun memberi feedback bila izin ditolak.
  4. **Inisialisasi & tes notifikasi:** Error di `NotificationService` selama ini ditelan diam-diam (`catch (_) {}`) dan belum ada tombol uji cepat (`test notification`) di Settings untuk memastikan notifikasi benar-benar muncul di HP.
- **Perubahan yang direncanakan:**
  - Lengkapi `android/app/src/main/AndroidManifest.xml` dengan permission (`POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`) dan kedua receiver `flutter_local_notifications` (termasuk `coreLibraryDesugaring` check di `build.gradle` jika belum aktif).
  - Set `tz.setLocalLocation(...)` sesuai offset/timezone lokal device (tanpa perlu internet, cocokkan `DateTime.now().timeZoneOffset` atau `flutter_timezone`) agar jam reminder akurat 100% di waktu lokal.
  - Minta runtime notification permission saat user menyalakan reminder di `settings_screen.dart`, tampilkan toast informatif jika izin ditolak, dan panggil resync reminder saat app startup.
  - Tambahkan opsi kecil `send test notification` di bagian reminder Settings agar bisa langsung diverifikasi di perangkat.
