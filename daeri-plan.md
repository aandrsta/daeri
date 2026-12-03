# 🌸 Daeri — Phase 3 Implementation Plan (Post-Phase 2)

> [!NOTE]
> **Status Terkini:** Phase 2 sudah selesai, dan **Batch 1–4 (Part 1, Part 2, Part 3 Achievements & Badges, serta Part 4 Mini RPG "Daeri Quest")** sudah selesai diimplementasikan dan teruji (DB saat ini di `version: 10`). **Berikutnya yang harus dikerjakan adalah Batch 5 (Part 5).**

> [!IMPORTANT]
> **UI Copy & Typography Rule:** Seluruh teks UI, label tombol, tab, badge, nama item RPG, snackbar/toast, dialog konfirmasi, dan placeholder **wajib menggunakan huruf kecil (`lowercase`)** agar konsisten dengan gaya kawaii/minimalis Daeri.

---

## Part 1 — UX Polish & Bug Fixes ✅ (Selesai)

### 1. Pilih Detik Awal Lagu saat Input Daet (Instagram-Style Clip Trimmer)
**Files:** `lib/features/compose/song_picker_sheet.dart`, `lib/features/compose/compose_screen.dart`, `lib/core/widgets/song_attachment_card.dart`, `lib/core/models/models.dart`, `lib/core/providers/providers.dart`, `lib/core/database/database_helper.dart`

- **Kondisi Saat Ini:**
  - `SongPickerSheet` mengambil lagu dari iTunes / Deezer API yang mengembalikan `previewUrl` berdurasi ~30 detik (`SongSelection` belum punya offset awal, dan `SongAttachmentCard` selalu memutar dari `0:00`).
- **Solusi:**
  - **Model & DB (`entries`):**
    - Tambah field `songStartMs` (`int`, default `0`) di `SongSelection` dan `EntryModel`.
    - Tambah kolom `song_start_ms INTEGER NOT NULL DEFAULT 0` di tabel `entries` (`DatabaseHelper` v8).
  - **UI Scrubber / Trimmer (mirip Instagram Music Picker):**
    - Setelah user memilih lagu dari hasil search di `SongPickerSheet` (atau mengetuk `SongAttachmentCard` saat di `ComposeScreen`), buka **Clip Start Trimmer** (bottom sheet / step lanjutan sebelum `attach song`) jika lagu memiliki `previewUrl`:
      - Slider / bar waveform interaktif dari `0:00` hingga `durasi - 5s` (mis. `0s..25s` dari klip 30 detik iTunes/Deezer).
      - Live audio audition via `just_audio`: begitu handle digeser dan dilepas, audio langsung seek ke posisi detik terpilih dan memutar preview-nya secara real-time.
      - Tampilkan pill timestamp terpilih (mis. `starts at 0:12`) + tombol `confirm clip`.
  - **Playback di Feed & Detail (`SongAttachmentCard`):**
    - Terima parameter `startMs` (`int`, default `0`).
    - Saat play pertama kali: `await _player!.seek(Duration(milliseconds: widget.startMs))` sebelum `play()`.
    - Saat selesai (`ProcessingState.completed`), reset posisi kembali ke `Duration(milliseconds: widget.startMs)` agar kalau diputar ulang tetap mulai dari detik pilihan user.
    - Tampilkan badge kecil pastel di sebelah nama artis bila `startMs > 0` (mis. `· 0:12`).
- **Catatan Teknis:** API publik iTunes & Deezer hanya menyediakan preview 30 detik (bukan full track), jadi range pemilihan detik disesuaikan otomatis dengan `player.duration` dari stream preview tersebut.

---

### 2. Perbaiki Layout Card To-Do List (Buletan & Teks Tidak Sejajar Horizontal)
**File:** `lib/features/health/todo_tab.dart` (`_TodoCard`)

- **Akar Masalah:**
  - Di `_TodoCard` baris 336–431, `Row` utama memakai `crossAxisAlignment: CrossAxisAlignment.start` yang menggabungkan:
    1. Lingkaran `22×22` dengan `margin: EdgeInsets.only(top: 2)`
    2. `Column` teks (`title` + `notes` + `dueDate`)
    3. Dua `IconButton` (`star` & `trash`) yang punya minimum touch target `48×48` bawaan Material, sehingga posisi vertikal lingkaran, teks judul, dan kedua icon tidak berada pada garis tengah horizontal yang sama.
- **Solusi:**
  - Pisahkan baris atas (`circle` + `title` + `star` + `trash`) ke dalam `Row(crossAxisAlignment: CrossAxisAlignment.center)` tersendiri:
    - Hapus `margin: EdgeInsets.only(top: 2)` pada lingkaran `22×22`.
    - Gunakan `IconButton` dengan `padding: EdgeInsets.zero` dan `constraints: const BoxConstraints.tightFor(width: 32, height: 32)` untuk icon `star` & `trash` agar center-nya sejajar persis dengan lingkaran dan baris judul.
    - Untuk judul panjang (multi-line), bungkus lingkaran dalam `SizedBox(height: 24)` atau sejajarkan dengan `CrossAxisAlignment.center` untuk single-line dan `Baseline`/top-offset presisi saat multi-line.
  - Letakkan `notes` dan badge `due_date` di bawah baris atas dengan indentasi kiri `34px` (`22px` lingkaran + `12px` gap) agar rata kiri sempurna dengan teks judul.

---

## Part 2 — Plant Harvest, Flower Gacha & Custom Assets 🌺 ✅ (Selesai)

**Files:** `lib/core/providers/plant_provider.dart`, `lib/features/plant/plant_screen.dart`, `lib/features/profile/profile_screen.dart`, `assets/images/plants/*.svg`, `pubspec.yaml`

### Konsep & Loop Permainan
1. **Asset Bunga Custom (`flutter_svg` — sudah ada di `pubspec.yaml`):**
   - Buat folder `assets/images/plants/` dan daftarkan di `pubspec.yaml`.
   - Buat ilustrasi **SVG kawaii pastel** buatan sendiri (bukan emoji sistem) untuk:
     - **Base growth stages:** `pot_seedling.svg`, `pot_sprout.svg`, `pot_growing.svg`, `pot_wilted.svg`.
     - **Unique bloomed flowers (8 spesies dengan rarity):**
       - *Common (50%):* `sakura_blossom.svg` 🌸, `sunny_daisy.svg` 🌼, `peach_tulip.svg` 🌷
       - *Rare (30%):* `lavender_mist.svg` 🪻, `sky_forget_me_not.svg` 🩵, `mint_clover.svg` 🍀
       - *Epic (15%):* `golden_sunflower.svg` 🌻, `velvet_rose.svg` 🌹
       - *Secret (5%):* `moonlight_orchid.svg` 🌙✨
2. **Mekanik Panen (`Harvest`) & Gacha:**
   - Saat pot mencapai tahap `thriving` (`>= 21` atau `30` waters — bisa dipertahankan kompatibel dengan poin lama `30`, atau percepat ke `21` agar siklus panen terasa seru), tombol **harvest flower 🌸** muncul menggantikan/mendampingi info max stage.
   - Saat **Harvest** ditekan:
     1. Bunga yang dipanen tersimpan ke tabel **`harvested_plants`** (riwayat panen: `id`, `species_id`, `rarity`, `waters_used`, `streak_at_harvest`, `harvested_at`).
     2. Memicu animasi **Gacha Seed Reveal** (modal kartu bergaya kawaii) untuk mendapatkan **bibit bunga berikutnya** (`current_species_id`) secara acak berdasarkan bobot rarity + **pity system** (dijamin minimal *Rare* di gacha ke-3 jika 2x berturut-turut dapat *Common*, dan *Epic/Secret* di gacha ke-5).
     3. Bonus **Quick-Roll / Fertilizer Ticket** bisa didapat setiap kelipatan watering tertentu (mis. tiap 10x siram atau dari achievement/RPG boss) untuk mempercepat pertumbuhan atau reroll bibit.
     4. `waterPoints` pot di-reset ke `0` untuk bibit baru, sementara **`totalWatersAllTime`**, **`plantStreak`**, **`bestStreak`**, dan **`totalHarvests`** tetap bertambah!
3. **Herbarium / My Garden Shelf di `PlantScreen`:**
   - Grid koleksi spesies bunga (terbuka = SVG berwarna + jumlah panen; terkunci = siluet abu-abu `???`).

---

## Part 3 — Sistem Achievement & Badge (Milestones & Rewards) 🏆 ✅ (Selesai)

**Files baru:** `lib/core/providers/badge_provider.dart`, `lib/features/badges/badges_screen.dart`
**Files terkait:** `lib/features/profile/profile_screen.dart`, `lib/core/database/database_helper.dart`, `lib/core/router.dart`

### Katalog Badge Awal (18–20 Badges)
| Kategori | Contoh Badge | Syarat Unlock |
|---|---|---|
| **Garden** | `first sprout` · `green thumb` · `first harvest` · `rare bloom` · `flower collector` | Tumbuh ke sprout, 7d plant streak, panen 1x, dapat bunga Rare+, koleksi semua spesies |
| **Journal (Daets)** | `dear diary` · `storyteller` · `music soul` · `voice keeper` | 1 daet, 25 daets, 5 daets dengan lagu, 5 daets dengan VN |
| **Health & Habits** | `task starter` · `productivity queen` · `habit builder` · `unstoppable` | 10 to-dos, 50 to-dos, 7d habit streak, 30d habit streak |
| **Daeri Quest (RPG)** | `lucky drop` · `geared up` · `boss slayer` · `legendary hero` | Dapat gear pertama, equip 4 slot penuh, kalahkan boss pertama, kalahkan final/raid boss |

### Integrasi UI & Database
- **DB Table `unlocked_badges`:** `badge_id TEXT PRIMARY KEY`, `unlocked_at INTEGER NOT NULL`, `is_pinned INTEGER NOT NULL DEFAULT 0`.
- **Auto-Evaluation Hook:** `BadgeProvider.checkAndUnlock(...)` dipanggil setelah aksi selesai (post daet, toggle todo/habit, water/harvest plant, loot gear/kill boss), otomatis memberi bonus `rewardShards` & achievement points (`earnedPoints / totalPoints`), dan memunculkan `DaeriToast` khusus (`🏆 achievement unlocked: first harvest! (+20 pts · +20 ✨)`).
- **UI di `ProfileScreen`:** Card ringkas **"achievements · X/20 (Y pts)"** dengan preview 4 achievement terbaru/pinned → tap membuka `/achievements` (alias `/badges`, `BadgesScreen`) dengan filter kategori (`all | garden | journal | health | quest`), progress bar per achievement, dan pin/unpin.

---

## Part 4 — Mini RPG: "Daeri Quest" (Gear Drop, Power & Raid Boss) ⚔️🌸 ✅ (Selesai)

**Files baru:** `lib/core/providers/rpg_provider.dart`, `lib/features/quest/quest_screen.dart`, `lib/features/quest/boss_battle_sheet.dart`
**Files terkait:** `lib/core/providers/todo_provider.dart`, `lib/core/providers/providers.dart` (`HabitProvider`), `lib/features/profile/profile_screen.dart`, `lib/core/database/database_helper.dart`, `lib/core/router.dart`

> [!TIP]
> **Navigasi:** Agar Bottom Navigation Bar tetap bersih 4 tab (`home · health · media · profile`), akses **Daeri Quest** ditempatkan sebagai Hero Card interaktif di `ProfileScreen` (tepat di bawah/sebelah Card Plant), mengarah ke route `/quest`.

### 1. Mekanik Drop dari To-Do & Habit (20% Chance)
- **Trigger:** Saat user menandai **To-Do selesai** (`TodoProvider.toggleTodo` → `isDone == true`) atau **Habit selesai hari ini** (`HabitProvider.toggleHabit` → `completed == true`).
- **Anti-Exploit Guard (Penting!):**
  - Simpan log klaim di tabel **`rpg_reward_claims`** (`claim_key TEXT PRIMARY KEY`, misalnya `todo:<id>` atau `habit:<id>:<YYYY-MM-DD>`).
  - Jika user uncheck lalu check ulang to-do yang sama atau habit di hari yang sama, **tidak akan memicu roll drop lagi**.
- **Reward setiap penyelesaian sah:**
  - **Guaranteed:** `+15 EXP`, `+10 star shards`, `+1 raid key` (maks. simpan mis. 5–10 raid keys).
  - **20% Chance Gear Drop (`Random().nextDouble() < 0.20`):**
    - Rarity pool: *Common (55%)*, *Uncommon (25%)*, *Rare (13%)*, *Epic (5%)*, *Legendary (2%)*.
    - Tampilkan **Loot Pop-up / Toast** lucu: `"✨ lucky drop! [rare] matcha wand (+18 atk)"`.

### 2. Sistem Equipment & Power Score
- **4 Slot Equipment:**
  1. `weapon` 🪄 (dominan `ATK` & `CRIT%`)
  2. `armor` 🎀 (dominan `HP` & `DEF`)
  3. `charm` 🔮 (balanced `ATK` / `HP` / `CRIT%`)
  4. `companion` 🐾 (stat bonus + bisa bertema bunga/hewan lucu)
- **Perhitungan Power:**
  - `Hero Base Stats` naik seiring **Hero Level** (dari EXP).
  - `Total Power = (ATK × 2.5) + (HP × 0.4) + (DEF × 1.8) + (CRIT% × 5)` + bonus pasif kecil dari jumlah koleksi bunga/badge (opsional, biar semua fitur saling terhubung!).
- **Upgrade & Salvage:**
  - Gear duplikat atau rarity rendah bisa di-**dismantle** menjadi `star shards`.
  - Gear yang sedang dipakai bisa di-**upgrade** (`+1` s/d `+10`) menggunakan `star shards`.

### 3. Raid Boss & Dungeon System
- **Daftar Dungeon / Boss Bertahap:**
  1. *Stage 1: sleepy slime* (Rec. Power: 120)
  2. *Stage 2: deadline goblin* (Rec. Power: 260)
  3. *Stage 3: midnight overthinker* (Rec. Power: 480)
  4. *Stage 4: burnout dragon* (Rec. Power: 800)
  5. *Weekly Raid Boss (HP persisten lintas percobaan!)* — butuh *1 raid key* per serangan; damage dari tiap raid tersimpan sampai boss tumbang untuk hadiah peti *Epic/Legendary*!
- **Tampilan Battle (`BossBattleSheet`):**
  - Visual pertarungan turn-based otomatis (animasi sprite/ilustrasi hero vs boss, HP bar, floating damage & `CRIT!`, battle log singkat 3–4 baris).
  - Hadiah menang: `EXP`, `star shards`, peluang drop gear spesial boss, `fertilizer ticket` (untuk tanaman!), dan progres badge RPG.

---

## Part 5 — Fitur Tambahan Berikutnya (Core Utility, Video & Reminders) 🔜 (Selanjutnya)

Seluruh fitur berikut **disetujui masuk ke rencana implementasi** untuk melengkapi pengalaman Daeri sehari-hari:

1. **Video Attachment di Compose & Feed (Camera, Galeri Foto/Video, Voice Notes, Songs)**
   - **Files:** `lib/features/compose/compose_screen.dart`, `lib/core/widgets/tweet_card.dart`, `lib/features/home/daet_detail_screen.dart`, `lib/core/widgets/video_attachment_player.dart` (baru), `lib/core/models/models.dart`, `lib/core/database/database_helper.dart`
   - **Toolbar Compose yang Lengkap:**
     - **Camera** (tap = foto atau sheet pilihan *take photo* / *record video*, auto-save ke galeri via `Gal.putImage` / `Gal.putVideo`)
     - **Galeri** (picker untuk memilih **foto atau video** — misalnya `ImagePicker().pickMultipleMedia()` / sheet pilihan *photos* & *videos*, maksimal 4 media atau 1 video per daet agar ringan)
     - **Voice Note** (rekaman audio `.m4a` yang sudah ada)
     - **Song** (music picker + start-second trimmer)
   - **Tampilan & Pemutar Video:**
     - Buat widget `VideoAttachmentPlayer` menggunakan `video_player` dengan thumbnail/preview inline di `TweetCard` & `DaetDetailScreen`, tombol play/pause, durasi video, mute/unmute toggle, serta tap untuk fullscreen playback (plus hold-to-save ke galeri via `Gal.putVideo`).
   - **DB:** Tambah kolom `video_paths TEXT` (JSON list path lokal) di tabel `entries` (atau `video_path TEXT`).

2. **Backup & Restore Data (`.zip` Export/Import)**
   - **Files:** `lib/core/utils/backup_service.dart` (baru), `lib/features/settings/settings_screen.dart`
   - Export full backup `.zip` berisi `daeri.db` + folder foto, video, dan voice note lokal menggunakan `archive` + `share_plus`.
   - Restore dari file `.zip` menggunakan `file_picker`, validasi isi arsip sebelum menimpa database, lalu reload seluruh Provider.

3. **Local Daily Reminders (`flutter_local_notifications`)**
   - **Files:** `lib/core/utils/notification_service.dart` (baru), `lib/features/settings/settings_screen.dart`
   - Pengingat terjadwal lokal (offline, tanpa server) dengan toggle & pilih jam di `SettingsScreen`:
     - **Plant Watering Reminder** (mis. jam 20:00 jika hari itu belum disiram — menyelamatkan streak & mencegah tanaman layu).
     - **Daily Habit Check-in** (pengingat habit yang belum dicentang hari ini).
     - **Cycle Prediction Reminder** (pengingat H-2 sebelum estimasi hari pertama siklus berikutnya dari `CycleProvider`).

4. **Edit To-Do & Edit Habit**
   - **Files:** `lib/features/health/todo_tab.dart`, `lib/core/providers/todo_provider.dart`, `lib/features/habits/habits_screen.dart`, `lib/core/providers/providers.dart`
   - Tambah aksi **Edit To-Do** (tap tombol edit / long-press card → buka modal sheet pre-filled untuk ubah judul, catatan, priority, dan due date; update via `TodoProvider.updateTodo`).
   - Tambah aksi **Edit Habit** (long-press / menu di habit card → ubah nama, emoji icon, warna pastel, dan kategori; update via `HabitProvider.updateHabit`).

5. **Hubungkan `SettingsScreen` & `MoodScreen` ke `router.dart`**
   - **Files:** `lib/core/router.dart`, `lib/features/profile/profile_screen.dart`, `lib/features/health/health_screen.dart`, `lib/features/settings/settings_screen.dart`, `lib/features/mood/mood_screen.dart`
   - Daftarkan route `/settings` di `appRouter` dan tambahkan icon gear ⚙️ di `AppBar` `ProfileScreen` (sebelah tombol edit profile) sebagai pusat pengaturan **Backup/Restore**, **Reminders**, dan **Check for Updates**.
   - Hubungkan `MoodScreen` (yang `MoodProvider`-nya sudah di-load di `main.dart`) sebagai tab di `HealthScreen` (`to-do | habits | mood | cycle`) atau quick-access card, sehingga pencatatan mood harian aktif terpakai.

6. **Sort, Filter & Sistem Tag Sinkron untuk To-Do List & Habits**
   - **Files:** `lib/core/database/database_helper.dart`, `lib/core/models/models.dart`, `lib/core/providers/todo_provider.dart`, `lib/core/providers/providers.dart` (`HabitProvider` + `HealthTagProvider`), `lib/features/health/todo_tab.dart`, `lib/features/habits/habits_screen.dart`
   - **Shared Tag System (Sinkron To-Do ↔ Habits):**
     - Tambah tabel master **`health_tags`** (`id`, `name` unique lowercase, `color`, `created_at`) yang dikelola oleh `HealthTagProvider` sehingga daftar tag selalu **sama dan sinkron** di To-Do maupun Habits.
     - Tambah kolom **`tags TEXT NOT NULL DEFAULT '[]'`** (JSON array `tag_id`) yang identik di tabel `todos` dan `habits` (serta `List<String> tags` di `TodoModel` & `HabitModel`).
     - Saat membuat/mengedit To-Do atau Habit, user bisa memilih/menambah tag dari pool `health_tags` yang sama; mengubah atau menghapus tag otomatis tersinkron di kedua modul.
   - **Sort & Filter di To-Do List (`TodoTab`):**
     - **Sort:** `priority` (default: bintang dulu, lalu terbaru), `due date` (tanggal terdekat di atas, tanpa due date di bawah; highlight khusus untuk *overdue* & *today*), `newest`, `oldest`, `a–z`.
     - **Filter Status:** `all | pending | today | overdue | important`.
     - **Filter by Tag:** Horizontal scrollable tag chips (`all` + daftar `health_tags`, plus tombol `+ tag` cepat).
   - **Sort & Filter di Habits (`HabitsScreen`):**
     - **Sort:** `default`, `streak` (tertinggi dulu), `undone first` (yang belum selesai hari ini di atas), `a–z`.
     - **Filter Status:** `all | undone today | done today`.
     - **Filter by Tag:** Horizontal scrollable tag chips yang identik dan sinkron dengan `health_tags` di To-Do List.

---

## Part 6 — Keputusan Arsitektur: Tetap Offline atau Backup ke Cloud? (Untuk Pemakaian Pribadi)

**Rekomendasi Utama: Tetap Offline-First (SQLite lokal) + Export/Import Backup `.zip` (dengan opsi Google Drive nanti).**

| Pendekatan | Kelebihan | Kekurangan | Cocok Untuk |
|---|---|---|---|
| **100% Offline + Export `.zip` Manual** | 0 biaya server, 100% privat, cepat, tidak butuh login/API key | Harus ingat export manual secara berkala agar aman kalau HP rusak/hilang | Paling simpel & bebas maintenance |
| **Full Cloud Sync (Firebase/Supabase)** | Real-time sync multi-device | Kompleks (auth, conflict resolution, upload file foto/video/VN berbayar/terbatas kuota, butuh maintenance backend) | Aplikasi publik/multi-user, *overkill* untuk dipakai sendiri |
| **Offline-First + Google Drive `appDataFolder` Backup (Opsional Lanjutan)** | Aplikasi tetap jalan 100% offline; gratis pakai kuota Google Drive sendiri; sekali tap langsung backup/restore DB + media | Perlu setup Google Sign-In OAuth di Google Cloud Console saat build | **Pemakaian pribadi jangka panjang** |

> [!TIP]
> **Rencana yang diambil:** Memakai **Offline-First + Export/Import `.zip` lokal** dulu (bisa langsung di-share/simpan ke Google Drive atau Telegram Saved Messages dalam 2 tap). Jika nanti ingin otomatis 1-tap tanpa manual share, bisa ditambah modul Google Drive `appDataFolder` di `SettingsScreen`.

---

## Part 7 — Perubahan DB Schema, Assets, & Urutan Pengerjaan

### 1. Database (`database_helper.dart` — sudah `version: 10`, Batch 5 naik ke `version: 11`)
- **`entries` (ALTER TABLE):**
  - `song_start_ms INTEGER NOT NULL DEFAULT 0` *(Batch 1 — v8 ✅)*
  - `video_paths TEXT` *(Batch 5 — JSON array path video lokal)*
- **`health_tags` (CREATE TABLE — Batch 5):**
  - `id TEXT PRIMARY KEY, name TEXT NOT NULL UNIQUE, color INTEGER NOT NULL, created_at INTEGER NOT NULL`
- **`todos` & `habits` (ALTER TABLE — Batch 5, skema tag sinkron):**
  - `tags TEXT NOT NULL DEFAULT '[]'` *(JSON array `tag_id` yang merujuk ke `health_tags`)*
- **`harvested_plants` (CREATE TABLE — v9 ✅):**
  - `id TEXT PRIMARY KEY, species_id TEXT NOT NULL, rarity TEXT NOT NULL, waters_used INTEGER NOT NULL, streak_at_harvest INTEGER NOT NULL, harvested_at INTEGER NOT NULL`
- **`unlocked_badges` (CREATE TABLE — v10 ✅):**
  - `badge_id TEXT PRIMARY KEY, unlocked_at INTEGER NOT NULL, is_pinned INTEGER NOT NULL DEFAULT 0`
- **`rpg_gear` (CREATE TABLE — v10 ✅):**
  - `id TEXT PRIMARY KEY, template_id TEXT NOT NULL, name TEXT NOT NULL, slot TEXT NOT NULL, rarity TEXT NOT NULL, level INTEGER NOT NULL DEFAULT 1, atk INTEGER NOT NULL DEFAULT 0, hp INTEGER NOT NULL DEFAULT 0, def INTEGER NOT NULL DEFAULT 0, crit INTEGER NOT NULL DEFAULT 0, is_equipped INTEGER NOT NULL DEFAULT 0, obtained_at INTEGER NOT NULL`
- **`rpg_reward_claims` (CREATE TABLE — v10 ✅):**
  - `claim_key TEXT PRIMARY KEY, claimed_at INTEGER NOT NULL`
- **State RPG & Plant Gacha (`SharedPreferences`):**
  - Plant (✅): `plant_current_species_id`, `plant_total_waters_all_time`, `plant_total_harvests`, `plant_gacha_pity`, `plant_gacha_epic_pity`, `plant_fertilizer_tickets`
  - RPG (✅): `rpg_exp`, `rpg_level`, `rpg_star_shards`, `rpg_raid_keys`, `rpg_highest_stage`, `rpg_weekly_boss_id`, `rpg_weekly_boss_hp`, `rpg_weekly_boss_defeats`

### 2. Assets & Packages (`pubspec.yaml`)
- Tambah path asset di `pubspec.yaml`:
  - `assets/images/plants/` (custom SVG untuk stage & 8 spesies bunga gacha)
- Packages tambahan untuk Batch 5:
  - `video_player` (putar attachment video inline & fullscreen)
  - `archive` + `file_picker` + `share_plus` (Export/Import `.zip` lokal)
  - `flutter_local_notifications` + `timezone` (Daily reminders untuk plant, habit, & cycle)

### 3. Urutan Pengerjaan yang Direkomendasikan

```mermaid
flowchart TD
    A["Batch 1 — Part 1 UX & Fixes ✅\n(Fix layout card To-Do List +\nInstagram-style Song Start Second Picker)"] --> B["Batch 2 — Plant Gacha & Assets ✅\n(13 SVG assets bunga, sistem panen,\ngacha seed & herbarium di PlantScreen)"]
    B --> C["Batch 3 — Sistem Achievement & Badge ✅\n(BadgeProvider, 20 achievements + pts,\ntabel unlocked_badges, showcase di ProfileScreen)"]
    C --> D["Batch 4 — Mini RPG: Daeri Quest ✅\n(20% loot drop di To-Do & Habit, Gear & Power,\nRaid Boss / Dungeon Battle UI)"]
    D --> E["Batch 5 — Video, Tags/Sort/Filter & Safety 🔜\n(Video attachment, Sort/Filter/Tag sinkron To-Do & Habit,\nwire Settings & Mood route, Edit To-Do/Habit, Backup .zip, Reminders)"]
```

1. **Batch 1 (Part 1 — ✅ Selesai):** Fix layout `_TodoCard` (`todo_tab.dart`) + Song start-second trimmer (`song_picker_sheet.dart`, `song_attachment_card.dart`, `entries.song_start_ms` di DB v8).
2. **Batch 2 (Part 2 — ✅ Selesai):** Custom SVG assets di `assets/images/plants/`, upgrade `PlantProvider` & `PlantScreen` untuk sistem Panen + Gacha bunga (9 spesies + dual pity + fertilizer) + Herbarium.
3. **Batch 3 (Part 3 — ✅ Selesai):** Implementasi `BadgeProvider`, `BadgesScreen` (`/achievements` & `/badges`), 20 achievements + points + reward star shards, toast unlock, dan showcase di `ProfileScreen`.
4. **Batch 4 (Part 4 — ✅ Selesai):** Implementasi `RpgProvider`, hook 20% drop di `TodoProvider` & `HabitProvider` (anti-exploit `rpg_reward_claims`), inventory/equip/upgrade/salvage gear, dan Dungeon + Weekly Raid Boss battle di `QuestScreen` & `BossBattleSheet`.
5. **Batch 5 (Part 5 — 🔜 Selanjutnya):** Video attachment (`video_player` + `Gal.putVideo` + `VideoAttachmentPlayer`), Sort/Filter & `health_tags` sinkron untuk To-Do & Habits (termasuk sort by due date), wire `/settings` & `/mood` di `router.dart`, Edit To-Do & Edit Habit, Export/Import `.zip` (`archive` + `file_picker` + `share_plus`), serta Local Daily Reminders (`flutter_local_notifications` + `timezone`). *(Catatan opsional: siapkan `sqflite_common_ffi` untuk `test/widget_test.dart` jika ingin smoke test jalan di CI.)*

---

## Part 8 — Usulan Fitur Standar Lainnya per Modul (Untuk Direview)

Berikut daftar fitur yang lazim ada di aplikasi sejenis untuk tiap modul Daeri (yang **belum ada** di codebase maupun di Part 1–5):

| Modul | Usulan Fitur Standar | Manfaat Utama |
|---|---|---|
| **Journal / Daets** | **1. Auto-save Draft & Pin Daet**<br>**2. "On This Day" Memories**<br>**3. Filter Feed by Media/Mood + Calendar Jump** | Tulisan tidak hilang saat keluar compose; pin daet favorit di atas; kenangan tanggal sama tahun lalu; cari cepat khusus daet ber-foto/lagu/VN. |
| **To-Do List** | **1. Subtasks (Checklist Bertingkat)**<br>**2. Recurring To-Do** (harian/mingguan/bulanan)<br>**3. Focus Timer / Pomodoro** nempel ke task | Pecah tugas besar jadi langkah kecil; tugas rutin otomatis muncul lagi; timer fokus 25m yang bisa kasih bonus EXP di RPG. |
| **Habits** | **1. Streak Freeze / Rest Day**<br>**2. Target Counter** (mis. `5/8` gelas, bukan cuma ya/tidak)<br>**3. Jadwal Hari Tertentu** (mis. Sen–Jum) | Streak tidak hangus saat sakit/istirahat; cocok untuk habit bertahap; tidak memaksa semua habit wajib tiap hari. |
| **Cycle Tracker** | **1. Daily Symptom Quick-Log** (di luar hari haid)<br>**2. Riwayat Siklus & Export Ringkasan**<br>**3. Tips Fase & Fertile Window Highlight** | Catat kram/PMS/mood harian meski belum mulai periode baru; lihat perbandingan panjang siklus antar bulan. |
| **Mood Tracker** | **1. Year in Pixels / Monthly Mood Grid**<br>**2. Multi Check-in per Hari + Activity Tags**<br>**3. Grafik Tren & Korelasi Siklus** | Visual kalender warna emosi bulanan; bisa catat mood pagi & malam; lihat hubungan mood/energi dengan fase siklus. |
| **Media Diary** | **1. Filter Status & Sort** (`watching/completed/plan`, sort rating/terbaru)<br>**2. Quick `+1` Episode/Chapter dari List**<br>**3. Yearly Media Wrapped / Stats** | Saat ini `MediaScreen` baru membagi `watchs | reads`; filter status & `+1` cepat membuat update progress jauh lebih praktis. |
| **Plant & Garden** | **1. Kustomisasi Pot & Rak (Pot Skins)**<br>**2. Daily Care Mini-Action** (*sunbath / mist* selain siram) | Variasi visual koleksi lebih kaya dari sekadar jenis bunga dan interaksi harian lebih hidup. |
| **Profile & Settings** | **1. App Lock (PIN / Biometric `local_auth`)**<br>**2. Pilihan Tema Warna / Cozy Dark Mode**<br>**3. Orphan Media Storage Cleaner** | Privasi diary & cycle tracker terjaga; kenyamanan baca malam hari; bersihkan file foto/VN lama yang tak terpakai. |
| **Daeri Quest (RPG)** | **1. Daily Bounty Board** (3 misi acak harian)<br>**2. Auto-Equip Best Power & Gear Set Bonus** | Arah misi harian lebih jelas; mempermudah pilih equipment terkuat tanpa cek manual satu-satu. |
