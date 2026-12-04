# 🌸 Daeri — Implementation Plan (Post-Batch 4)

> [!NOTE]
> **Status Terkini:** Phase 2 serta **Batch 1–4** (Song Clip Trimmer, Fix Card To-Do, Plant Harvest & Gacha, Achievements & Badges, serta pondasi Mini RPG *Daeri Quest*) **sudah selesai** dan telah dihapus dari dokumen ini agar plan fokus pada bugfix & fitur berikutnya. Database saat ini berada di `version: 10`.

> [!IMPORTANT]
> **UI Copy & Typography Rule:** Seluruh teks UI, label tombol, tab, badge, nama item RPG, snackbar/toast, dialog konfirmasi, dan placeholder **wajib menggunakan huruf kecil (`lowercase`)** agar konsisten dengan gaya kawaii/minimalis Daeri.

---

## Part 1 — UX Polish, Home & Media Review Redesign 📱✨

### 1. Double-Tap Tab Home → Scroll ke Paling Atas
**Files:** `lib/core/router.dart` (`AppShell`), `lib/features/home/home_screen.dart`

- **Masalah Saat Ini:** Saat sudah scroll jauh ke bawah di timeline `HomeScreen`, user harus scroll manual kembali ke atas.
- **Solusi:**
  - Tambahkan `ScrollController` pada `ListView.separated` di `HomeScreen`.
  - Hubungkan trigger dari `AppShell._onTabTap(i, context)` ke `HomeScreen` (misal via `ValueNotifier<int>` / `ScrollController` bersama atau callback di state shell):
    - Jika user mengetuk tab **`home`** (`i == 0`) saat posisi tab memang sudah di `home` (`currentIdx == 0`) — atau double-tap ikon `home` — animasikan scroll ke posisi `0.0` (`duration: 320ms`, `curve: Curves.easeOutCubic`).
    - Jika posisi scroll sudah di paling atas (`offset <= 0`), bisa memicu refresh halus atau tidak melakukan apa-apa.

---

### 2. Media Review (`watchs` & `reads`): Metadata Lengkap (`watched at`, Status, Progress, Rewatch)
**Files:** `lib/core/models/models.dart`, `lib/features/media/media_detail_screen.dart`, `lib/features/media/add_media_review_screen.dart`, `lib/features/media/media_screen.dart`

- **Kondisi Saat Ini:**
  - Di `models.dart` dan tabel `media_entries`, kolom `status`, `progress`, `is_rewatch`, `rewatch_count`, `started_at`, dan `finished_at` **sudah tersedia**, tetapi `AddMediaReviewScreen` dan `MediaDetailScreen` saat ini men-hardcode `status: 'completed'` dan belum menampilkan input tanggal tonton/baca maupun metadata progres lainnya.
- **Solusi:**
  - **Tanggal Tonton / Baca (`watched at` / `read at`):**
    - Tambahkan pill pemilih tanggal untuk **`watched at` / `finished at`** (default: hari ini saat status `completed`, bisa diganti via date picker atau tombol cepat `today`) dan **`started at`** (opsional).
  - **Status & Progress:**
    - Pill status: `watching / reading | completed | on hold | dropped | plan to watch / read`.
    - Stepper progress episode/chapter (`progress / total`, dengan tombol cepat `+1`).
  - **Rewatch / Reread & Tags:**
    - Toggle `rewatch` / `reread` beserta counter `rewatch #N` (`rewatchCount`).
    - Dukungan tag/mood singkat saat review (mis. `#comfort`, `#tearjerker`, `#10/10`).
  - **Tampilan Metadata Tambahan:**
    - Tampilkan metadata dari katalog (`creator/studio/author`, `year`, `duration/eps/chapters`, `genres`, `community score`) dan metadata personal (`watched on dec 4, 2026`, `rewatch 2x`, `progress`) secara ringkas di halaman detail & grid preview.

---

### 3. Redesign Layout Review Media: Gaya Komentar / Daet Card (Bukan Form)
**Files:** `lib/features/media/media_detail_screen.dart`, `lib/features/media/add_media_review_screen.dart`, `lib/core/widgets/tweet_card.dart` (referensi gaya visual)

- **Masalah Saat Ini:** Bagian bawah `MediaDetailScreen` terlihat kaku seperti form isian (`TextField` berkotak + tombol penuh `save changes`), padahal seharusnya terasa seperti menulis komentar/catatan pribadi di Daeri.
- **Solusi:**
  - **Mode Tampil (Saved Review) → Daet-Style Comment Card:**
    - Render review yang tersimpan menyerupai **Card Daet (`TweetCard` mini)**:
      - Kiri: Avatar profil user (`settings.avatarImagePath` / `avatarEmoji`).
      - Header: `displayName`, `@nickname`, badge `watched on <tanggal>` / timestamp, serta rating bintang pastel (`★ 4.5`).
      - Isi: Teks review dengan gaya tipografi daet (mendukung line break & hashtag/markdown ringan) + chip metadata (`completed · rewatch #2 · 12/12 eps`).
      - Aksi halus di pojok/bawah card: tombol `edit` (ikon pensil) & `delete` agar halaman detail terasa bersih seperti membaca postingan sendiri, bukan melihat form terbuka terus-menerus.
  - **Mode Tulis / Edit → Comment Composer Card:**
    - Saat menambah review baru atau menekan `edit`, tampilkan **Composer Card** bergaya komentar/tweet:
      - Avatar user di sebelah kiri, rating bintang interaktif inline di atas input, `TextField` borderless/soft di dalam card (`hint: "leave your thoughts on this..."`), bar chip kecil untuk `watched at` + `status` + `rewatch`, serta tombol pill kompak `post review 🌸` / `save`.

---

### 4. Backup & Restore Data Lengkap (`.zip` Export/Import) + Wire `SettingsScreen` 📦🔐
**Files:** `lib/core/utils/backup_service.dart` (baru), `lib/features/settings/settings_screen.dart`, `lib/core/router.dart`, `lib/features/profile/profile_screen.dart`

- **Kondisi Saat Ini:**
  - `SettingsScreen` baru berisi profil singkat + placeholder `daeri v1.0.0`, belum terhubung ke `router.dart`, dan belum ada fitur export/import data (sehingga ganti HP/install ulang berisiko kehilangan data lokal).
- **Solusi:**
  - **Hubungkan `/settings`:** Daftarkan route `/settings` di `appRouter` (`router.dart`), tambah tombol gear ⚙️ di `AppBar` `ProfileScreen`, dan tampilkan versi aplikasi dinamis (`PackageInfo`).
  - **Export Full Backup `.zip` (`archive` + `share_plus`):**
    - Kemas `daeri.db` (seluruh tabel SQLite: journal, todos, habits, media, cycle, mood, plant harvests, badges, RPG gear), `prefs_backup.json` (seluruh state `SharedPreferences` termasuk Plant Gacha, Daeri Quest RPG EXP/Shards/Keys/Stage, dan Settings), serta seluruh file media lokal (foto daets, voice notes, cover media, avatar).
    - Bisa langsung di-save ke storage lokal atau di-share ke Google Drive / Telegram Saved Messages.
  - **Restore `.zip` (`file_picker`):**
    - Pilih file `.zip`, validasi struktur (`daeri.db` & header valid) sebelum menimpa database aktif, pulihkan file media & `SharedPreferences`, lalu reload seluruh Provider tanpa perlu restart app.

---

### 5. Fitur Data, Export & UX Tambahan (Dipromosikan dari Part 8 ke Part 1) ✨
1. **Orphan Media Storage Cleaner (`SettingsScreen`):**
   - Scan file foto/VN/cover lokal yang sudah tidak direferensikan di `entries`, `media_entries`, atau `settings`, tampilkan total ukuran sampahnya, dan bersihkan sekali tap agar ukuran backup `.zip` tetap ringan.
2. **Export Ringkasan Siklus & Data (`CycleTab` / `SettingsScreen`):**
   - Export ringkasan riwayat siklus haid (tanggal mulai/selesai, durasi siklus, rata-rata, & catatan gejala) ke teks/Markdown/JSON yang siap disimpan atau dibagikan.
3. **Media Diary Filter Status, Sort & Quick `+1` (`MediaScreen`):**
   - Filter status (`all | watching/reading | completed | on hold | dropped | plan`), sort (`newest | watched at | highest rated | title`), dan tombol cepat `+1` eps/chapter langsung dari list (melengkapi fitur metadata media di poin 2).
4. **Auto-Save Draft Daet (`ComposeScreen`):**
   - Simpan otomatis teks/tag/mood yang sedang diketik di `ComposeScreen` ke `SharedPreferences` setiap ada perubahan dan hapus draft setelah daet diposting, agar tulisan tidak pernah hilang saat keluar layar.

---

## Part 2 — Daeri Quest RPG Overhaul: Pixelated, Tab Tersendiri, Bug Combat, Raid Story & Toko Star Shard 👾⚔️✨

### 1. Fitur Besar: Mini RPG "Daeri Quest" Bergaya Pixelated + Tab Bottom Bar Tersendiri
**Files:** `lib/core/router.dart`, `lib/features/quest/quest_screen.dart`, `lib/features/quest/boss_battle_sheet.dart`, `lib/features/profile/profile_screen.dart`, `assets/images/quest/` (opsional SVG/PNG pixel atau `CustomPainter` pixel grid)

- **Menu Bottom Bar Tersendiri:**
  - Ubah `AppShell` (`lib/core/router.dart`) dari 4 tab menjadi **5 tab**:
    - `home` · `health` · `quest` ⚔️ · `media` · `profile`
  - Pindahkan `/quest` (`QuestScreen`) masuk ke dalam `ShellRoute` & `PageView` `AppShell` sehingga bisa diakses langsung lewat bottom bar maupun swipe horizontal.
  - Pertahankan card ringkas di `ProfileScreen` sebagai shortcut info level/power yang langsung mengarahkan ke tab `quest`.
- **Estetika Pixelated (Cozy 16-Bit Pastel RPG):**
  - **Tipografi Pixel:** Gunakan font pixel (misal `Silkscreen` / `Press Start 2P` / `VT323` lewat `google_fonts` yang sudah terpasang di `pubspec.yaml`, atau bundle `.ttf` di `assets/fonts/` agar 100% offline) untuk judul RPG, angka power/HP/EXP, damage popup, dan label tombol retro.
  - **Pixel UI Frame & Bars:**
    - Card & tombol bertema retro-pastel dengan sudut tajam/bertakik (`BorderRadius.circular(2)`–`4`, border tegas 2px, dan *hard pixel drop-shadow* tanpa blur).
    - HP Bar, EXP Bar, dan Battle Log bergaya kotak dialog RPG klasik dengan palet warna pastel Daeri (lavender, sage, dusty rose, cream).
  - **Pixel Sprites (Custom Pixel Painter / Pixel SVG):**
    - Ganti emoji polos pada hero, boss (`sleepy slime`, `deadline goblin`, `midnight overthinker`, `burnout dragon`, `chaos insomnia lord`), gear, raid key, dan star shard menjadi **pixel art sprites** buatan sendiri (via widget `PixelSprite` / SVG pixel grid).
    - Tambah animasi pixel sederhana di `BossBattleSheet`: hero & monster memantul *idle*, maju saat menyerang, berkedip putih/merah saat kena *hit*, serta floating pixel text `-34` / `CRIT! -58`.

---

### 2. Perbaikan Bug Combat & Rebalance Power System
**Files:** `lib/core/providers/rpg_provider.dart`, `lib/core/models/rpg_models.dart`, `lib/features/quest/quest_screen.dart`

- **Akar Masalah yang Ditemukan (Kenapa Power 160 Kalah di Dungeon Rec. Power 120):**
  1. **Stat Pasif "Hantu" (`passivePowerBonus`):** Di `RpgProvider.totalPower`, bonus bunga & badge (`unlockedSpeciesCount * 4 + unlockedBadgesCount * 3`) ikut menambah `totalPower` yang tampil di UI, **tetapi sama sekali tidak masuk ke `totalAtk`, `totalHp`, atau `totalDef` saat bertarung!** Akibatnya hero dengan tampilan Power `160` bisa punya stat tempur riil setara Power `100–110`.
  2. **Bobot `CRIT%` Terlalu Tinggi (`totalCrit × 5`):** Setiap `+1% crit` menambah `+5` Power Score, padahal di pertarungan 10 turn efek DPS-nya jauh lebih kecil daripada `ATK` atau `HP`.
  3. **Batas `maxTurns = 12` & Stat Stage 1 Terlalu Keras:** *Sleepy Slime* (`Rec. Power: 120`, `HP: 220`, `ATK: 16`, `DEF: 3`) memberi ~13 dmg/turn dan butuh ~12–13 turn untuk mati, sehingga hero dengan Power 160 sering kalah karena kehabisan HP di turn 10 atau kalah waktu di turn 12.
- **Solusi Perbaikan:**
  - **Jujurkan Stat Pasif Garden & Badge:** Salurkan bonus bunga & badge **langsung ke `totalAtk`, `totalHp`, dan `totalDef`** (misal tiap 1 bunga/badge memberi `+1 ATK` / `+4 HP` / `+0.5 DEF` nyata dalam combat), bukan sekadar angka kosmetik di `totalPower`.
  - **Kalibrasi Formula `totalPower`:** Selaraskan bobot power dengan kontribusi tempur nyata: `((totalAtk * 2.5) + (totalHp * 0.35) + (totalDef * 2.0) + (totalCrit * 2.5)).round()`.
  - **Rebalance Boss & Turn Limit:**
    - Naikkan `maxTurns` di `fightBoss` dari `12` menjadi `24` (agar tidak kalah konyol karena turn habis saat masih kuat).
    - Kalibrasi ulang stat `kDungeonBosses` (mis. *Sleepy Slime* Stage 1 `Rec. Power 120` → `maxHp: 155, atk: 11, def: 2`; Stage 2–4 disesuaikan secara bertahap).
    - Tambahkan unit test simulasi (`test/rpg_combat_test.dart`) yang memastikan hero pada `totalPower >= boss.recommendedPower` menang konsisten (>= 90% simulasi).
  - **Indikator Perbandingan Power di Card Boss:** Tampilkan badge singkat di `_BossCard`, mis. `power 160 vs rec 120 · ready ✓` (hijau) atau `risky !` (kuning/merah).

---

### 3. Pop-Up Story Saat Dapat Raid Key + Notification Toast/Snackbar XP
**Files:** `lib/core/utils/achievement_hooks.dart`, `lib/core/widgets/raid_key_popup.dart` (baru), `lib/core/widgets/daeri_toast.dart`, `lib/features/health/todo_tab.dart`, `lib/features/habits/habits_screen.dart`

- **Kondisi Saat Ini:**
  - Di `achievement_hooks.dart` (`handleTaskCompletionRewards`), jika user dapat `droppedGear != null`, fungsi langsung `return` sehingga notif `+15 exp · +10 ✨ · +1 🗝️` tidak muncul. Dan ketika mendapat `raid key`, hanya muncul teks kecil `· +1 🗝️` tanpa momen spesial.
- **Solusi:**
  - **Notification Toast / Snackbar XP Selalu Muncul:**
    - Setiap menyelesaikan To-Do, Habit, (dan aksi lain yang memberi EXP/Shards), **selalu** tampilkan toast/snackbar XP & Star Shards (`⚡ +15 exp · ✨ +10 star shards`, plus indikator `level up!` jika naik level).
    - Jika juga mendapat Gear Drop, tampilkan toast terpisah atau antrean toast agar info XP tidak pernah tertelan.
  - **Raid Key Story Pop-Up Dialog (`RaidKeyPopup`):**
    - Ketika `reward.raidKeysGained > 0`, munculkan **Pixel Story Pop-Up** interaktif dengan sprite `🗝️` dan narasi acak dari pool cerita mini (8–10 variasi), contoh:
      - *"you found a lost key! tucked beneath your finished checklist, a faint silver key hums softly..."*
      - *"a sleepy mochi bunny dropped a mysterious dungeon key near your garden!"*
      - *"something glinted in the grass — you picked up a starlight raid key!"*
    - Di bagian bawah pop-up, tampilkan pill status `raid keys: X/10` + tombol `keep key ✨` dan shortcut `go to quest ⚔️`.
    - *(Opsional agar tidak spam jika user centang 5 to-do beruntun: bisa beri cooldown atau tetap muncul setiap `raidKeysGained > 0` dengan tombol tap-to-dismiss cepat.)*

---

### 4. Penjelasan & Fitur Baru: Star Shard Shop (Toko RPG) ✨🛒
**Files:** `lib/core/models/rpg_models.dart`, `lib/core/providers/rpg_provider.dart`, `lib/features/quest/quest_shop_sheet.dart` (baru) / tab shop di `quest_screen.dart`

- **Apa Itu Star Shard (`✨`)?**
  - **Star Shards** adalah mata uang utama di *Daeri Quest* yang diperoleh dari menyelesaikan To-Do/Habit (`+10 ✨`), membuka Achievement, mengalahkan Boss, dan men-*salvage* gear. Selama ini Star Shards hanya terpakai untuk upgrade level gear sehingga cepat menumpuk.
- **Implementasi Toko Star Shard (`star shard shop`):**
  - Tambahkan akses **Shop 🛒** di `QuestScreen` (dengan badge info kecil `"what are star shards?"` yang menjelaskan cara dapat & kegunaannya).
  - Item yang bisa dibeli dengan Star Shards:
    1. **Mystery Gear Box (`40 ✨`):** Gacha 1 gear acak (minimal *Uncommon*, peluang *Rare/Epic* lebih tinggi).
    2. **Royal Star Chest (`120 ✨`):** Gacha 1 gear acak (dijamin minimal *Rare*, peluang *Epic/Legendary* tinggi).
    3. **Raid Key (`45 ✨`):** +1 `raid key` (maks. 10) untuk langsung menantang Weekly Raid Boss.
    4. **Garden Fertilizer Ticket (`35 ✨`):** +1 `fertilizer ticket` untuk mempercepat pertumbuhan tanaman di *Garden* (sinergi RPG ↔ Garden!).
    5. **EXP Starlight Potion (`30 ✨`):** Langsung memberi `+60 EXP` ke Hero.
  - Setiap pembelian langsung divalidasi di `RpgProvider`, memotong `_starShards`, menyimpan ke `SharedPreferences`/SQLite, memunculkan pop-up/animasi hasil pembelian (mis. reveal gear baru dari chest), dan evaluasi badge RPG.

---

### 5. Redesign Gear Card: Bersih, Tidak Semak & Terpisah ke Detail Sheet
**Files:** `lib/features/quest/quest_screen.dart`, `lib/features/quest/gear_detail_sheet.dart` (baru), `lib/core/providers/rpg_provider.dart`

- **Masalah Saat Ini:** Setiap card di `gear bag` punya 3 aksi sekaligus (`equip`, `up 15✨`, `salvage (+12✨)`) + icon + nama + rarity + stat bonus dalam satu baris sempit, sehingga terlihat penuh/semak dan rawan salah pencet.
- **Solusi (Clean Card + Separate Action Sheet):**
  1. **Card Gear Ringkas di List/Grid (`gear bag`):**
     - Setiap item hanya menampilkan informasi inti: **Pixel Icon (frame warna rarity)**, **Nama + Level** (`matcha wand +2`), **Badge Rarity**, **Ringkasan Stat** (`+18 atk · +3% crit`), dan **1 badge status/aksi tunggal** di kanan (`equipped ✓` atau tombol kecil `equip` saja — *tidak ada lagi tombol upgrade & salvage berserakan di list!*).
  2. **Tap Card → Buka `GearDetailSheet` (Modal Terpisah):**
     - Menampilkan card detail gear lebih besar dengan:
       - Perbandingan stat langsung vs gear yang sedang dipakai di slot sama (mis. `+6 atk · -1 def`).
       - Bar level (`lv. 2 / 10`) dan preview stat level berikutnya kalau di-upgrade.
       - **3 Tombol Aksi Terpisah & Lega:**
         - `equip` / `unequip`
         - `upgrade (30 ✨)`
         - `salvage (+24 ✨)` *(terpisah di bagian bawah dengan konfirmasi aman, dan otomatis nonaktif/tersembunyi jika item sedang dipakai)*.
  3. **Utility Ringkas di Header `gear bag`:**
     - Tambah 2 aksi cepat di header bag: **`auto-equip best`** (otomatis pasang gear ber-power tertinggi untuk tiap slot) dan **`salvage extras`** (dismantle massal gear non-equipped rarity *Common/Uncommon* dengan preview total ✨ yang didapat).

---

## Part 3 — Core Utility, Video Attachment & Daily Reminders 🔜

Seluruh fitur berikut tetap masuk dalam rencana implementasi setelah Part 1 & Part 2:

1. **Video Attachment di Compose & Feed (Camera, Galeri Foto/Video, Voice Notes, Songs)**
   - **Files:** `lib/features/compose/compose_screen.dart`, `lib/core/widgets/tweet_card.dart`, `lib/features/home/daet_detail_screen.dart`, `lib/core/widgets/video_attachment_player.dart` (baru), `lib/core/models/models.dart`, `lib/core/database/database_helper.dart`
   - **Toolbar Compose:** Camera (foto / rekam video, auto-save ke galeri via `Gal.putImage` / `Gal.putVideo`), Galeri (foto atau 1 video per daet), Voice Note, Song (dengan clip start-second trimmer).
   - **Pemutar Video (`VideoAttachmentPlayer`):** Menggunakan `video_player` dengan thumbnail/preview inline, play/pause, durasi, mute/unmute, fullscreen playback, dan hold-to-save (`Gal.putVideo`).
   - **DB:** Tambah kolom `video_paths TEXT` di tabel `entries`.

2. **Local Daily Reminders (`flutter_local_notifications` + `timezone`)**
   - **Files:** `lib/core/utils/notification_service.dart` (baru), `lib/features/settings/settings_screen.dart`
   - Toggle & pilih jam di `SettingsScreen`: **Plant Watering Reminder**, **Daily Habit Check-in**, dan **Cycle Prediction Reminder** (H-2 perkiraan haid).

3. **Edit To-Do & Edit Habit**
   - **Files:** `lib/features/health/todo_tab.dart`, `lib/core/providers/todo_provider.dart`, `lib/features/habits/habits_screen.dart`, `lib/core/providers/providers.dart`
   - Modal pre-filled untuk edit judul, catatan, priority, due date (To-Do) serta nama, emoji icon, warna pastel, kategori (Habit).

4. **Hubungkan `MoodScreen` ke `HealthScreen` / `router.dart`**
   - **Files:** `lib/core/router.dart`, `lib/features/health/health_screen.dart`, `lib/features/mood/mood_screen.dart`
   - Hubungkan `MoodScreen` (yang `MoodProvider`-nya sudah di-load di `main.dart`) sebagai tab di `HealthScreen` (`to-do | habits | mood | cycle`) atau quick-access card agar pencatatan mood harian aktif terpakai.

5. **Sort, Filter & Sistem Tag Sinkron untuk To-Do List & Habits**
   - **Files:** `lib/core/database/database_helper.dart`, `lib/core/models/models.dart`, `lib/core/providers/todo_provider.dart`, `lib/core/providers/providers.dart` (`HabitProvider` + `HealthTagProvider`), `lib/features/health/todo_tab.dart`, `lib/features/habits/habits_screen.dart`
   - **Shared Tag System:** Tabel master `health_tags` (`id`, `name` unique lowercase, `color`, `created_at`) + kolom `tags TEXT NOT NULL DEFAULT '[]'` di `todos` dan `habits`.
   - **Sort & Filter To-Do:** Sort (`priority`, `due date`, `newest`, `oldest`, `a–z`); Filter status (`all | pending | today | overdue | important`); Filter by Tag.
   - **Sort & Filter Habits:** Sort (`default`, `streak`, `undone first`, `a–z`); Filter status (`all | undone today | done today`); Filter by Tag sinkron.

---

## Part 4 — Keputusan Arsitektur: Offline-First + Backup Lokal `.zip`

**Rekomendasi Utama: Tetap Offline-First (SQLite lokal) + Export/Import Backup `.zip` (dengan opsi Google Drive nanti).**

| Pendekatan | Kelebihan | Kekurangan | Cocok Untuk |
|---|---|---|---|
| **100% Offline + Export `.zip` Manual** | 0 biaya server, 100% privat, cepat, tidak butuh login/API key | Harus ingat export manual secara berkala agar aman kalau HP rusak/hilang | Paling simpel & bebas maintenance |
| **Full Cloud Sync (Firebase/Supabase)** | Real-time sync multi-device | Kompleks (auth, conflict resolution, upload file foto/video/VN berbayar/terbatas kuota, butuh maintenance backend) | Aplikasi publik/multi-user, *overkill* untuk dipakai sendiri |
| **Offline-First + Google Drive `appDataFolder` Backup (Opsional Lanjutan)** | Aplikasi tetap jalan 100% offline; gratis pakai kuota Google Drive sendiri; sekali tap langsung backup/restore DB + media | Perlu setup Google Sign-In OAuth di Google Cloud Console saat build | **Pemakaian pribadi jangka panjang** |

> [!TIP]
> **Rencana yang diambil:** Memakai **Offline-First + Export/Import `.zip` lokal** dulu (bisa langsung di-share/simpan ke Google Drive atau Telegram Saved Messages dalam 2 tap). Jika nanti ingin otomatis 1-tap tanpa manual share, bisa ditambah modul Google Drive `appDataFolder` di `SettingsScreen`.

---

## Part 5 — Perubahan DB Schema, Assets, Packages & Urutan Pengerjaan

### 1. Database (`database_helper.dart` — saat ini `version: 10`, naik ke `version: 11`)
- **`entries` (ALTER TABLE):**
  - `video_paths TEXT` *(JSON array path video lokal)*
- **`health_tags` (CREATE TABLE):**
  - `id TEXT PRIMARY KEY, name TEXT NOT NULL UNIQUE, color INTEGER NOT NULL, created_at INTEGER NOT NULL`
- **`todos` & `habits` (ALTER TABLE):**
  - `tags TEXT NOT NULL DEFAULT '[]'` *(JSON array `tag_id` yang merujuk ke `health_tags`)*
- **`media_entries` (Sudah siap di DB v10):**
  - Kolom `status`, `progress`, `is_rewatch`, `rewatch_count`, `started_at`, `finished_at`, `tags` sudah tersedia dan tinggal dihubungkan ke UI Media Review.
  - *(Opsional jika ingin simpan metadata ekstra seperti `creator` / `release_year` secara offline di `media_entries`, bisa ikut ditambahkan di `version: 11`.)*

### 2. Assets & Packages (`pubspec.yaml`)
- **Packages untuk Part 1 (Backup & Export):**
  - `archive` + `file_picker` + `share_plus` (Export/Import `.zip` lokal & share ringkasan)
- **Pixel Assets / Fonts untuk Part 2:**
  - Font pixel (misal `Silkscreen` / `Press Start 2P` via `google_fonts` atau asset `.ttf` offline di `assets/fonts/`) + custom pixel art sprites (`CustomPainter` / `assets/images/quest/`).
- **Packages tambahan untuk Part 3:**
  - `video_player` (putar attachment video inline & fullscreen)
  - `flutter_local_notifications` + `timezone` (Daily reminders untuk plant, habit, & cycle)

### 3. Urutan Pengerjaan yang Direkomendasikan

```mermaid
flowchart TD
    A["Batch A — UX, Media & Backup .zip\n(Double-tap Home scroll top, Auto-save Draft,\nMedia metadata + Filter/Sort/+1 + Daet Card review,\nWire Settings + Backup/Restore .zip + Orphan Cleaner + Export Siklus)"] --> B["Batch B — Daeri Quest RPG Fix & Overhaul\n(Fix combat power bug, XP toast & Raid Key story popup,\nGear Detail Sheet + Auto-Equip, Star Shard Shop,\nPixelated UI + Tab Quest di Bottom Bar)"]
    B --> C["Batch C — Core Utility, Video & Reminders\n(Wire Mood tab, Edit & Sort/Filter/Tag sinkron To-Do & Habit,\nVideo attachment & Daily Reminders)"]
    C --> D["Part 8 — Backlog Eksekusi Nanti\n(memories, subtasks, recurring todo,\npomodoro, year in pixels, app lock, dll.)"]
```

1. **Batch A (Part 1 — UX, Media Review & Export/Backup):**
   - Double-tap tab `home` scroll ke atas (`AppShell` + `HomeScreen`) & Auto-save Draft Daet (`ComposeScreen`).
   - Ekspos metadata `MediaEntry` (`watched at` / `started at` / `status` / `progress` / `rewatch`), Filter/Sort & Quick `+1` di `MediaScreen`, serta ubah layout review di `MediaDetailScreen` & `AddMediaReviewScreen` menjadi **Comment / Daet Card**.
   - Wire `/settings` di `router.dart` & `ProfileScreen`, bangun `BackupService` (Export/Import `.zip` berisi DB + `SharedPreferences` + media lokal), **Orphan Media Storage Cleaner**, dan **Export Ringkasan Siklus**.
2. **Batch B (Part 2 — Daeri Quest Overhaul):**
   - **Prioritas 1 (Bugfix & Rewards):** Perbaiki rumus combat & `passivePowerBonus` di `RpgProvider`/`rpg_models.dart`, perbaiki XP toast agar selalu tampil, dan tambah `RaidKeyPopup` dengan story.
   - **Prioritas 2 (Gear UX & Star Shard Shop):** Pisahkan aksi gear ke `GearDetailSheet` + `auto-equip best` / `salvage extras`, dan buat **Star Shard Shop**.
   - **Prioritas 3 (Visual Pixelated + Bottom Bar Tab):** Pindahkan `QuestScreen` ke tab bottom bar ke-5 (`home · health · quest · media · profile`) dan ubah seluruh UI Quest & `BossBattleSheet` menjadi tema pixelated kawaii.
3. **Batch C (Part 3 — Core Utility, Video & Reminders):**
   - Wire `/mood` di `HealthScreen`, Edit To-Do & Habit, `health_tags` sinkron + Sort/Filter, Video attachment (`video_player`), dan Local Daily Reminders (`flutter_local_notifications`).

---

## Part 8 — Usulan Fitur Standar Lainnya per Modul (Dipertahankan untuk Eksekusi Nanti)

Berikut daftar fitur lanjutan untuk tiap modul Daeri yang dipertahankan di backlog dan akan dieksekusi setelah Batch A–C selesai *(fitur Backup/Export, Orphan Cleaner, Filter/Sort/+1 Media, dan Auto-save Draft sudah dipromosikan ke Part 1)*:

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
