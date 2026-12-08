# Daeri — Completed Implementation History (Part 1–15)

> Arsip detail implementasi Part 1–15 (termasuk Custom Emoji Font Fallback) yang sudah **SELESAI**. Untuk plan aktif, rules, dan proposal fitur baru, lihat [daeri-plan.md](daeri-plan.md).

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
  - **Dungeon Key** (kunci standar, maks. simpan `20`): untuk menantang **Dungeon Stages** (`1 dungeon key` per pertarungan stage 1–4), drop rate **70%** setiap menyelesaikan To-Do atau Habit.
  - **Raid Key** (kunci langka, maks. simpan `10`): untuk menantang **Weekly Raid Boss** (`1 raid key` per raid), drop rate **rare (15%)** setiap menyelesaikan To-Do atau Habit.
  - **Konversi / Crafting (`1 raid key = 5 dungeon keys`):** aksi **`craft raid key`** di `QuestScreen` / `QuestShopSheet`.

### 2. Dynamic Song Range Trimmer (Start & End Resizable Window)
**Files:** `lib/features/compose/song_picker_sheet.dart`, `lib/core/widgets/song_attachment_card.dart`, `lib/core/models/models.dart`, `lib/core/database/database_helper.dart`

- Field `endMs` pada `SongSelection` dan kolom `song_end_ms INTEGER` pada `entries` & `entry_replies`.
- Widget `SongRangeTrimmer` dengan left/right edge resize (min 3 detik) & center pan drag, plus indikator `mm:ss - mm:ss (Xs)`.

### 3. Reusable Media Attachment Component untuk Compose & Replies
**Files:** `lib/core/widgets/media_attachment_composer.dart`, `lib/features/compose/compose_screen.dart`, `lib/features/home/daet_detail_screen.dart`, `lib/core/models/models.dart`, `lib/core/database/database_helper.dart`, `lib/core/providers/providers.dart`

- `MediaAttachmentDraft`, `MediaAttachmentToolbar`, `MediaAttachmentPreviewList` dipakai bersama di Compose Daet & Replies (`entry_replies` mendukung `video_paths`, `voice_note_*`, `song_*`).

### 4. Penyeragaman Snackbar / Toast (`DaeriToast`)
**Files:** `lib/core/widgets/daeri_toast.dart`, `lib/core/utils/update_checker.dart`, seluruh `lib/features/**`

- Seluruh `ScaffoldMessenger.showSnackBar` dimigrasi ke `DaeriToast.show`.

### 5. Galeri Media Terupload (Foto & Video) di Profile
**Files:** `lib/features/profile/uploaded_media_screen.dart`, `lib/features/profile/profile_screen.dart`, `lib/core/router.dart`

- Route `/profile/media` mengumpulkan foto & video valid dari `entries` dan `entry_replies` dengan filter `all | photos | videos` dan grid 3 kolom.

### 6. Bersihkan Card Profile yang Semak & Hapus `Emoji + Teks` / `✓`
- Hapus subtitle/chip penuh pada card Profile, bersihkan seluruh `emoji + text` dan `✓`/`✅` di string UI.

### 7. Expense Tracker (Khusus Pengeluaran)
**Files:** `lib/core/models/expense_models.dart`, `lib/core/providers/expense_provider.dart`, `lib/core/database/database_helper.dart`, `lib/features/expenses/expense_screen.dart`, `lib/features/expenses/add_expense_sheet.dart`, `lib/core/router.dart`, `lib/main.dart`

- Tabel `expenses` & `expense_categories` di DB v11, `expense_monthly_budget` di `SharedPreferences`, ringkasan bulanan, breakdown kategori, search/filter/sort, dan export laporan.

### 8. Daeri Quest Upgrade
**Files:** `lib/features/quest/quest_screen.dart`, `lib/features/quest/boss_battle_sheet.dart`, `lib/core/widgets/pixel_sprites.dart`, `lib/core/models/rpg_models.dart`, `lib/features/quest/quest_shop_sheet.dart`

- `DynamicHeroPixelSprite` mengikuti `equippedBySlot`, 28 gear templates di `kGearTemplates`, serta animasi lunge/hit/crit/confetti di `BossBattleSheet`.

---

## Part 6 — Perubahan DB Schema, Assets, Packages & Urutan Pengerjaan [SELESAI]

### 1. Database (`database_helper.dart` — `version: 11`)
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

### 3. Urutan Pengerjaan (Batch A–F)

```mermaid
flowchart TD
    A["Batch A — Part 1 [SELESAI]"] --> B["Batch B — Part 2 [SELESAI]"]
    B --> C["Batch C–E — Part 3 & Part 4 [SELESAI]"]
    C --> D["Batch F — Part 5 UI Redesign & Declutter [SELESAI]"]
    D --> E["Part 8 — Backlog Fitur Standar per Modul"]
```

1. **Batch C–E (Part 3 & Part 4):** **SELESAI**
2. **Batch F (Part 5 — UI Redesign & Declutter):** **SELESAI**
   - Redesign menyeluruh `ProfileScreen` (layout bento/grid cute, bersih, tanpa teks semak).
   - Redesign menyeluruh `SettingsScreen` (grouped pastel cards seragam untuk profile, reminders, data & storage, app).
   - Declutter `QuestScreen` (Hero header visual-first ringkas, pecah sub-tab `battle | gear`, minimalkan teks pada boss card & gear card).

---

## Part 5 — UI Redesign & Declutter: Profile, Settings & Daeri Quest [SELESAI]

### 1. Redesign Menyeluruh `ProfileScreen` *(Prinsip: UX >> UI)*
**Files:** `lib/features/profile/profile_screen.dart`

- Menghapus duplikat card shortcut `daeri quest` (karena sudah ada tab khusus di bottom navigation bar).
- 2×2 Cute Pastel Grid (`my little plant` · `achievements` · `uploaded media` · `expenses`) dengan 1-tap access, ikon pastel + label singkat lowercase, sehingga `about me` & `interests` langsung terlihat rapi tanpa scroll jauh.

### 2. Redesign Menyeluruh `SettingsScreen`
**Files:** `lib/features/settings/settings_screen.dart`

- Grouped pastel rounded cards seragam untuk seluruh seksi: **profile**, **reminders** (`plant watering`, `habit check-in`, `cycle prediction`), **data & storage** (`export backup`, `restore backup`, `clean unused media`, `export cycle summary`), dan **app** (`check for updates`).

### 3. Declutter & Redesign `QuestScreen` (`daeri quest`)
**Files:** `lib/features/quest/quest_screen.dart`, `lib/features/quest/quest_shop_sheet.dart`, `lib/features/quest/gear_detail_sheet.dart`

- Hero Header visual-first ringkas (`DynamicHeroPixelSprite`, `lv. X`, `power`, EXP bar, 3 mini-badge currency, 4 mini-stat `atk/hp/def/crit`).
- Sub-tab `battle | gear` (kemudian diperluas menjadi `battle | gear | forge` di Part 10) serta boss card & gear card yang minim teks.

---

## Part 8 — Fitur Standar per Modul [SELESAI]

| Modul | Fitur Standar yang Diimplementasikan |
|---|---|
| **Journal / Daets** | Pin Daet, "On This Day" Memories, Filter Feed by Media/Mood + Calendar Jump |
| **To-Do List** | Subtasks (Checklist Bertingkat), Recurring To-Do (harian/mingguan/bulanan), Focus Timer / Pomodoro terhubung ke bonus EXP RPG |
| **Habits** | Streak Freeze / Rest Day, Target Counter (mis. `5/8`), Jadwal Hari Tertentu |
| **Cycle Tracker** | Daily Symptom Quick-Log, Riwayat & Perbandingan Panjang Siklus, Tips Fase & Fertile Window Highlight |
| **Mood Tracker** | Year in Pixels / Monthly Mood Grid, Multi Check-in per Hari + Activity Tags, Grafik Tren & Korelasi Siklus |
| **Media Diary** | Yearly Media Wrapped / Stats |
| **Plant & Garden** | Kustomisasi Pot & Rak (Pot Skins), Daily Care Mini-Action (`sunbath` / `mist`) |
| **Profile & Settings** | App Lock (PIN / Biometric `local_auth`), Cozy Dark Mode (`light | dark | system`) |
| **Daeri Quest (RPG)** | Daily Bounty Board (3 misi acak harian), Gear Set Bonus (2pc/3pc) |

---

## Part 9 — Bug Fixes, Dark Mode Accessibility Overhaul & UI Polish [SELESAI]

1. **Dark Mode & Aksesibilitas UI (`lib/core/theme/app_colors.dart`, `app_theme.dart`, `app_text_styles.dart`, `pixel_ui.dart`, `widgets.dart`, seluruh screen):**
   - Menambahkan `DaeriColorScheme` / `context.daeriColors` dengan kontras WCAG AA (`darkBg #1F1524`, `darkCard #2E2036`, `darkSurfaceAlt #3B2945`, `darkDivider #4B3556`, `darkText #F7EFFA`, `darkTextSub #C9B3D6`, `darkTextHint #9E87AE`).
   - Menghapus hardcode warna light mode pada `AppTextStyles`, `PixelText`, `PixelBox`, `PixelButton`, `PixelProgressBar`, `showDaeriBottomSheet`, dan seluruh screen, serta mengatur `systemOverlayStyle` status bar secara dinamis.
2. **Hapus Accent Color (`app_theme.dart`, `providers.dart`, `settings_screen.dart`, `main.dart`):**
   - Menyederhanakan tema menjadi `AppTheme.light` dan `AppTheme.dark` dengan palet default Daeri.
3. **Fix Gap Health/Mood (`health_screen.dart`):**
   - Custom `layoutBuilder` dengan `Alignment.topCenter` pada `AnimatedSwitcher` agar sub-tab Mood selalu menempel rapi tepat di bawah segment bar utama.
4. **Seragamkan Icon AppBar & Samakan Icon `edit review` (`media_review_widgets.dart`):**
   - Mengatur `iconTheme` / `actionsIconTheme` secara terpusat di `AppTheme` dan menyamakan icon `edit review` ke `Icons.edit_rounded`.
5. **Form Replies `+` Expandable & Warna Pill Video (`daet_detail_screen.dart`, `compose_screen.dart`):**
   - Input reply dibuat 1 baris bersih dengan tombol `+` yang men-toggle tray media & markdown; warna pill video diseragamkan ke `dustyRose` / `roseDark`.
6. **AppBar `daeri quest` (`quest_screen.dart`):**
   - Kombinasi `'daeri'` (Nunito) + `'quest'` (monospace `DepartureMono`).

---

## Part 10 — Garden Rebalance, Hard Mode Economy, World Book (Codex) & Gear Merge/Fusion [SELESAI]

1. **Garden Rebalance (`plant_models.dart`, `plant_provider.dart`, `plant_screen.dart`):**
   - Menaikkan `harvestThreshold` menjadi `30` waters (`seedling 0–4`, `sprout 5–11`, `growing 12–19`, `blooming 20–29`, `thriving 30`).
   - Mengubah `morning mist` (`+1 growth & revive wilted`) dan `sunbeam bottle` (`+2 growth & +10 hero exp`) menjadi consumable items; `fertilizer ticket` gratis tiap `15` waterings.
   - Menambahkan 6 spesies bunga SVG baru (`buttercup_bloom`, `blue_hydrangea`, `wisteria_vine`, `camellia_ruby`, `crystal_lotus`, `starlight_lily` → total 15 spesies) & memindahkan grid Herbarium ke World Book.
2. **Hard Mode Economy, Konten RPG Baru & 15 Daily Bounties (`rpg_models.dart`, `rpg_provider.dart`, `pixel_sprites.dart`):**
   - Hard mode permanente: task reward `12 exp / 7 shards`, gear drop `10%`, dungeon key `35%`, raid key `5%`, garden item `12%`, kurva EXP `120 * lv + 20 * (lv - 1)²`, plant gacha pity `4` / `8`.
   - Menambahkan `lunar set` & `honey set` (+8 gear normal), 8 fusion-exclusive gear & companions, `star_prism`, `charm_crate`, `companion_crate`, Boss Stage 5 `eclipse_seraph`, serta 15 Daily Bounties (1 easy, 1 medium, 1 hard/hari).
3. **World Book / Codex (`codex_screen.dart`, `codex_models.dart`, `codex_provider.dart`, DB `version: 13`):**
   - Tabel `codex_discoveries` + auto-backfill dari `harvested_plants` & `rpg_gear` saat migrasi v12 → v13.
   - 4 tab (`plants | gear | companions | items`) lengkap dengan siluet `???`, obtain hint, best rarity & rating, serta shortcut dari `QuestScreen` & `PlantScreen`.
4. **Duplicate Rating Merge (`★1`–`★5`) & Fusion Lab (`fusion_sheet.dart`, `gear_detail_sheet.dart`):**
   - Kolom `rpg_gear.rating` (`★1`..`★5`, `+15%` stat per star + `+1% crit` di star genap) dan perlindungan duplikat saat `salvageExtras`.
   - 8 Named Fusion Recipes (`A + B + 1 star prism + 40 shards → C`) untuk gear & companion eksklusif World Book, plus General Forge Fuse (`Base A + Material B + 30 shards → +1/+2 lv & +8% dominant stat`).

---

## Part 11 — UI Accessibility, Quest Departure Mono Polish, Daily Dungeon Reset & Expense Tracker Overhaul [SELESAI]

1. **Aksesibilitas Font Filter Pill di Media (`media_screen.dart`):**
   - Font filter pill aktif diubah menjadi `AppColors.textPrimary` di Light Mode dan `Colors.white` di Dark Mode untuk kontras maksimal.
2. **Warna Icon AppBar Pink Daeri (`app_theme.dart`, `home_screen.dart`):**
   - `appBarTheme.iconTheme` & `actionsIconTheme` diseragamkan ke `AppColors.roseDark` (light) dan `AppColors.darkRoseText` (dark); filter aktif di `HomeScreen` ditandai lingkaran pastel halus.
3. **Full `DepartureMono` di Daeri Quest & Tombol Harga Shop Seragam (`quest_screen.dart`, `quest_shop_sheet.dart`, `gear_detail_sheet.dart`, `fusion_sheet.dart`, `codex_screen.dart`, `raid_key_popup.dart`, `widgets.dart`, `daeri_toast.dart`):**
   - Seluruh teks Daeri Quest & World Book menggunakan `DepartureMono` (`PixelText.style`), dan seluruh tombol harga Star Shard Shop + `craft` disamakan lebarnya (`SizedBox(width: 112)`).
4. **Daily Reset Dungeon Stages (`rpg_provider.dart`, `quest_screen.dart`):**
   - Memisahkan `dailyDungeonStage` (reset otomatis ke `0` setiap ganti hari) dari `highestStage` (all-time untuk achievement), dengan indikator `resets daily · X/5` dan `30%` daily first-clear gear drop chance.
5. **Expense Tracker Overhaul (`number_formatter.dart`, `expense_models.dart`, `expense_provider.dart`, `add_expense_sheet.dart`, `expense_screen.dart`):**
   - Auto-dot pemisah ribuan (`ThousandsSeparatorInputFormatter`) pada input `amount` dan `monthly budget`.
   - Menghapus `payment method` dari UI, filter, dan markdown export; menambahkan inline custom category (`add custom category...`) yang tersimpan permanen di SQLite `expense_categories` (dengan hapus aman untuk kategori custom + filter kategori di `ExpenseScreen`).

---

## Part 12 — Hero Job System (Lv. 5), Active Skills, Class Reforge & Custom Emoji Fallback [SELESAI]

1. **4 Cozy RPG Jobs & Job-Locked Gear (`rpg_models.dart`, `codex_models.dart`, `rpg_provider.dart`):**
   - Menambahkan 4 job (`petal blade`, `starlight mage`, `honey guardian`, `clover ranger`) yang terbuka di **Lv. 5** (`novice` di bawah Lv. 5 tetap bebas memakai semua gear).
   - Seluruh **weapon & armor** memiliki tag `allowedJobs` (1–3 job relevan), sementara **charm & companion** tetap universal (`all jobs`).
   - **Lv. 5 Awakening Roll:** Roll job perdana gratis + otomatis unequip aman gear off-class + hadiah **1 Rare Starter Weapon** sesuai job hasil roll. Tersedia **1× free reroll** dan item **`job awakening scroll`** (`120 shards` di Star Shard Shop, masuk World Book `items`) untuk ganti job (dijamin berbeda).
   - **Smart Loot Bias (`65%`):** Drop dari task, boss, dan crate memiliki bias `65%` ke gear yang kompatibel dengan job aktif.
2. **Passive Perks, Active Turn-3 Skills & Gear Class Reforge (`rpg_provider.dart`, `fusion_sheet.dart`, `boss_battle_sheet.dart`):**
   - Passive class stats (`+12%/+15% base atk`, `+20% hp/+18% def + 4% regen/turn`, `+8% crit + 10% shards/drop luck`, `+10% crit dmg`, `15% double spark`).
   - Skill aktif otomatis tiap Turn 3 di battle (`petal flurry`, `starlight burst`, `honey shield`, `lucky volley`).
   - Section **Class Reforge** di `ForgeLabPanel` (`1 star prism + 45 shards`) untuk mengubah weapon/armor off-class menjadi gear job aktif tanpa kehilangan `rarity`, `level`, maupun `rating`.
3. **UI Job Roulette & Aksesoris Hero Pixel (`job_roll_sheet.dart`, `quest_screen.dart`, `pixel_sprites.dart`, `gear_detail_sheet.dart`, `quest_shop_sheet.dart`, `codex_screen.dart`):**
   - Modal pixel roulette `JobRollSheet` (`DepartureMono`), badge job + banner Lv. 5 di `QuestScreen`, serta aksesoris pixel khas job di `DynamicHeroPixelSprite`.
4. **Custom Emoji Fallback Super Ringan (`assets/fonts/DaeriEmoji.ttf`, `pubspec.yaml`, `app_theme.dart`, `app_text_styles.dart`, `pixel_ui.dart`):**
   - Mengompres Apple Color Emoji CBDT (`44.85 MB → 8.25 MB`, `64×64` PNG-8 RGBA, seluruh 4.221 glyph utuh, nol huruf Latin).
   - Dipasang di `fontFamilyFallback: const ['DaeriEmoji']` pada `AppTheme`, `AppTextStyles`, dan `PixelText` sehingga seluruh emoji tampil bergaya Apple tanpa mengganti font utama `Nunito` maupun `DepartureMono`.

---

## Part 13 — Daeri Quest Endgame (Bond, Tower, Modifiers, Loadouts) & Daily Life Utilities (Digest, Expense Templates/Bills, Time Capsule) [SELESAI]

1. **Companion Bond / Affinity System (`lv. 1–10`) + Garden Treats (`rpg_models.dart`, `rpg_provider.dart`, `gear_detail_sheet.dart`, `quest_screen.dart`, `pixel_sprites.dart`, `plant_screen.dart`, `codex_models.dart`):**
   - Companion terpasang naik Bond EXP dari To-Do, Habit, Focus Timer, Battle, dan item **`flower_treat`** (`+35 bond exp`, diperoleh `+2` tiap panen bunga di Garden & tercatat di World Book `items`).
   - Milestone Bond: `lv. 3` dialog mini lucu di Hero Header, `lv. 5` `+8%` stat companion, `lv. 8` Companion Support Passive di battle (*mochi heal*, *starlight eye*, *fluffy guard*, *lucky paws*), dan `lv. 10` aura sparkle khusus di `DynamicHeroPixelSprite`.
2. **Endless Starlight Tower & Weekly Dungeon Modifiers (`rpg_models.dart`, `rpg_provider.dart`, `quest_screen.dart`, `boss_battle_sheet.dart`):**
   - **Weekly Modifier** bergilir deterministik tiap Senin (*blossom surge*, *arcane week*, *eclipse trial*, *honey breeze*) ditampilkan di tab `battle` dan aktif di Dungeon & Tower.
   - **Endless Starlight Tower** (Floor 1 → ∞, reset bulanan, `3` attempt gratis/hari, rekor `best floor` & title eksklusif) dengan reward milestone tiap 5 lantai (`+1 star prism` + Rare+ gear) dan tiap 10 lantai (`+1 job awakening scroll`).
3. **Gear Loadout Presets (`rpg_models.dart`, `rpg_provider.dart`, `quest_screen.dart`):**
   - 3 slot build cepat (`build 1 | build 2 | build 3`) di tab `gear` untuk menyimpan & mengganti 4 slot gear sekaligus dalam 1 tap (tetap menghormati aturan kompatibilitas job).
4. **Daeri Digest — Weekly & Monthly Life Recap (`daeri_digest_sheet.dart`, `profile_screen.dart`):**
   - Kartu rekap offline terpadu (toggle `this week | this month`) merangkum Daets & hari teraktif, mood dominan + rata-rata energi, to-do selesai + best habit streak, pengeluaran & top 3 kategori, panen Garden, progres RPG/Tower, serta tombol `share digest`.
5. **Quick Expense Templates & Recurring Bills (`database_helper.dart` DB v14, `expense_models.dart`, `expense_provider.dart`, `add_expense_sheet.dart`, `expense_screen.dart`):**
   - Tabel `expense_templates` & strip pill 1-tap `quick templates` di `AddExpenseSheet` (dengan toggle `save as 1-tap quick template`).
   - Tabel `recurring_bills` & kartu `recurring bills` di `ExpenseScreen` dengan tanggal jatuh tempo (`day 1..28`), status `paid` bulanan, dan 1-tap `log paid` yang langsung mencatat transaksi.
6. **Time Capsule Daet & Cozy Writing Prompts (`database_helper.dart` DB v14, `models.dart`, `providers.dart`, `compose_screen.dart`, `tweet_card.dart`, `home_screen.dart`):**
   - Kolom `entries.unlock_at` di DB v14, tombol `new prompt` (15 prompt refleksi cozy offline) dan `time capsule` (preset 1 minggu–1 tahun / tanggal custom) di `ComposeScreen`.
   - `TweetCard` menyembunyikan isi Time Capsule yang masih terkunci sebagai amplop pastel tersegel dengan hitung mundur hari buka (termasuk aman dari spoiler saat search), dan otomatis menampilkan badge `unsealed time capsule` saat tanggal tiba.

---

## Part 14 — Expeditions, Multi-Tier Job Awakening, Bouquet, Savings Jar, Wind-Down & Scrapbook [SELESAI]

### Track A — Daeri Quest & Garden

#### 1. Companion Expeditions (AFK Dispatch untuk Companion Cadangan)
- **Kenapa berguna:** Companion cadangan yang tidak sedang di-equip di bag tidak lagi cuma diam — mereka bisa dikirim ekspedisi santai selama 4–8 jam (*sakura woods*, *honey meadow*, *starlight peak*).
- **Mekanik:**
  - Pilih 1–2 companion unequipped → pilih rute ekspedisi (berbasis timestamp lokal, 100% offline).
  - Saat waktu selesai, tap `claim expedition` untuk panen `star shards`, `flower treats`, `morning mist`, peluang `star prism`, dan bonus **Bond EXP** untuk companion tersebut!

#### 2. Multi-Tier Job Awakening (Bertahap: Tier 2 Lv. 30, Tier 3 Lv. 60, Tier 4 Lv. 99)
- **Kenapa berguna:** Memberi progres jangka panjang yang bertahap bagi hero setelah base job Lv. 5 dengan pilihan build personal dan eskalasi visual serta skill hingga level puncak.
- **Tahapan Awakening:**
  - **Tier 1 (Lv. 5):** Base Job Roll (`petal blade`, `starlight mage`, `honey guardian`, `clover ranger`).
  - **Tier 2 (Lv. 30 — Prestige Branch):** Player memilih 1 dari 2 jalur untuk job aktifnya:
    - `petal blade` → **`sakura dancer`** *(+15% crit chance)* atau **`eclipse reaper`** *(+25% skill dmg)*
    - `starlight mage` → **`astral sage`** *(double spark 25%)* atau **`tea alchemist`** *(heal 5% hp tiap skill)*
    - `honey guardian` → **`royal paladin`** *(+25% def)* atau **`amber warden`** *(counter-thorns 15% boss dmg)*
    - `clover ranger` → **`wind scout`** *(+15% atk)* atau **`treasure hunter`** *(+20% shards & drop luck)*
  - **Tier 3 (Lv. 60 — Ascended Class):** Evolusi lanjutan dari cabang pilihan — meningkatkan pasif cabang, bonus stat dasar (`+10% atk/hp`), serta upgrade efek skill Turn-3.
  - **Tier 4 (Lv. 99 — Transcendent Mastery):** Gelar mythic akhir per cabang, puncak bonus stat & skill (`+22% atk/hp` total tier mastery + ultimate skill multiplier), plus radiant pixel aura pada sprite hero.

#### 3. Cozy Flower Bouquet Shelf (Garden → Profile Display)
- **Kenapa berguna:** Bunga yang sudah berkali-kali dipanen di Herbarium bisa dirangkai (3 bunga pilihan) menjadi **Custom Bouquet** untuk dipajang di Garden / Profile dan memberi 1 tiny cozy buff (`+2% crit` atau `+5% exp`).

---

### Track B — Daily Life, Finance & Wellness

#### 4. Savings Goals & Wishlist Jar (Ekspansi Expense Tracker)
- **Kenapa berguna:** Melengkapi Expense Tracker agar bukan hanya mencatat uang keluar, tapi juga memvisualisasikan target tabungan impian (*konser*, *kamera*, *liburan*, *dana darurat*).
- **Mekanik:**
  - Buat **Wishlist Jar** dengan target nominal (auto-dot ribuan) & warna pastel.
  - Catat setoran (`+ top up`) kapan saja dengan progress bar visual, persentase tercapai, dan riwayat setoran tersimpan di SQLite.

#### 5. Night Wind-Down & Sleep Log (Wellness + Korelasi Mood)
- **Kenapa berguna:** Tidur sangat memengaruhi mood & energi keesokan hari, dan ritual 30 detik sebelum tidur bikin aplikasi makin menenangkan.
- **Mekanik:**
  - Kartu singkat `wind-down` di tab Health/Mood: catat jam tidur + bangun (hitung durasi otomatis), rating kualitas tidur (`1–5`), dan 1–3 hal singkat yang disyukuri hari itu (`gratitude log`) → otomatis masuk grafik korelasi tidur vs energi di `Mood Insights` + bonus EXP RPG.

#### 6. Daet Scrapbook Albums (Koleksi Kenangan Bertema)
- **Kenapa berguna:** Memudahkan mengelompokkan Daets tertentu ke dalam album bertema (mis. *trip jogja*, *konser*, *skripsi*, *favorit 2026*) lengkap dengan judul & cover pilihan agar nyaman dibaca ulang berurutan seperti buku scrapbook.

---

## Part 15 — Responsive Viewport Polish, Daeri Quest Rebalance, Media Grid Fix & Notification Fix [SELESAI]

### Track A — Proportional Viewport & Anti-Overflow Polish
- `ResponsiveViewport` (`lib/core/theme/responsive.dart`, dipasang di `MaterialApp.builder` pada `lib/main.dart`) mengunci `MediaQuery.textScaler` ke `TextScaler.noScaling` dan menjamin lebar logis minimal `412 dp` (`kMinLogicalWidth = 412.0`). Layar sempit / Screen Zoom besar diskalakan turun proporsional termasuk `padding`, `viewInsets`, dan `devicePixelRatio`; layar `>= 412 dp` dirender tajam 1:1.
- Audit & perbaikan baris ketat pada `quest_screen.dart`, `expedition_sheet.dart`, `codex_screen.dart`, dan `expense_screen.dart`, diverifikasi dengan widget test lintas 5 layar utama pada `320 dp` + font sistem `1.6x` (`test/responsive_viewport_test.dart`).
- Menyamakan tinggi poster & posisi judul di `_MediaGridCell` (`lib/features/media/media_screen.dart`) antara media dengan bintang dan tanpa bintang via slot tetap `SizedBox(height: 12)`.

### Track B — Daeri Quest Rebalance & QOL ("Hard Mode, Bukan Hardcore")
- **Weekly Dungeon Reset & Pity Key:** Reset progres dungeon diubah dari harian ke mingguan (setiap Senin 00:00, `weeklyDungeonStage`), drop rate `dungeon key` dinaikkan ke `45%` dengan pity 3 task (`dungeonKeyPityThreshold = 3`), bonus key dari bounty, dan kurva power/HP boss stage 1–5 (`115 -> 250 -> 450 -> 740 -> 1120`) + Weekly Raid (`2000 HP`) diperhalus.
- **Unique Boss Drop Tables:** Loot pool khusus per boss pada `BossDefinition` & `RpgProvider.fightBoss` (`sleepy slime` → armor, `deadline goblin` → weapon, `midnight overthinker` → charm, `burnout dragon` → companion, `eclipse seraph` → rare+ weapon/armor, `chaos insomnia lord` → semua slot rare+ gear + prism + job scroll).
- **Full Status Breakdown (`show full`):** Modal `HeroStatsBreakdownSheet` + model `HeroStatBreakdown` yang mencocokkan rincian `base`, `job`, `equipped gear`, `set bonuses`, dan `passive & cozy buffs` 1:1 dengan total stat hero.
- **Weekly Raid Counter:** Pelacakan `weeklyRaidAttempts` & `weeklyRaidClears` per minggu yang tampil pada kartu `weekly raid` dan otomatis reset setiap Senin.

### Track C — Notification Reminder Fix (Android 13+ & Local Timezone)
- Melengkapi `android/app/src/main/AndroidManifest.xml` dengan `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, `VIBRATE`, serta `ScheduledNotificationReceiver` dan `ScheduledNotificationBootReceiver`.
- Memperbaiki `NotificationService` (`lib/core/utils/notification_service.dart`): resolusi `tz.local` offline dari offset device (`resolveLocalLocation`), channel baru `daeri_reminders_v2` (`Importance.high`), request runtime permission + exact/inexact fallback, `syncAllReminders()` saat startup di `lib/main.dart`, dan tombol `send test notification` di `lib/features/settings/settings_screen.dart`.
- Diverifikasi lewat `test/part15_quest_rebalance_notifications_test.dart` dan full test suite (`83/83 passed`, `flutter analyze` 0 issues).
