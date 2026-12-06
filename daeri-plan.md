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
> - Detail implementasi Part 1–4 & Part 6 diarsipkan di [daeri-history.md](daeri-history.md). Database saat ini berada di `version: 12`.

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
