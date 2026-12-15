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

---

## Part 16 — Quest Long-Press Encounter Detail Sheet & Pixel Hero Status Breakdown [SELESAI]

### 1. Hapus Teks `drops:` di Kartu Quest + Tambah Long-Press Encounter Detail Bottom Sheet
- **Kenapa diubah:** Teks `drops:` di dalam setiap kartu boss membuat halaman Daeri Quest terasa terlalu ramai. Informasi loot dan statistik monster lebih enak dan lega bila ditampilkan di detail bottom sheet saat user **menekan lama (`onLongPress`)** kartu.
- **Mekanik & UI:**
  - Tambahkan dukungan `onLongPress` pada `PixelBox` (`lib/core/widgets/pixel_ui.dart`) dengan haptic feedback ringan.
  - Hapus baris teks `drops: ...` dari `_BossCard` di `lib/features/quest/quest_screen.dart` agar kartu **Weekly Raid**, **Starlight Tower**, dan **Dungeon Stages** kembali bersih & ringkas.
  - Buat **`BossDetailSheet`** (`lib/features/quest/boss_detail_sheet.dart`) bergaya retro pixel bottom sheet (konsisten dengan `HeroStatsBreakdownSheet`):
    - **Pixel Boss Showcase:** `PixelSprite(spriteId: boss.id, size: 64)` di dalam bingkai `PixelBox`, judul encounter, badge tipe (`weekly raid` / `starlight tower · floor X` / `dungeon stage X`), dan indikator kesiapan power (`ready` vs `risky` dibanding `heroPower`).
    - **Combat Metadata Grid:** `hp` (termasuk bar sisa HP untuk weekly raid & status `raided Xx this week`), `atk`, `def`, `rec pwr`, serta reward dasar (`+exp`, `+shards`).
    - **Loot & Unique Drops Table (dengan Pixel Sprite):** Menampilkan setiap drop monster lengkap dengan `PixelSprite` ikon masing-masing (`star_shard`, `dungeon_key`, `raid_key`, `star_prism`, `job_scroll`, `morning_mist`, `fertilizer`, `sunbeam_bottle`, `flower_treat`, serta kategori slot gear unik memakai `weapon_crate` / `armor_crate` / `charm_crate` / `companion_crate` / `royal_chest`) dan keterangan peluang/sumbernya.
    - **Info Khusus Mode:** Untuk Starlight Tower tampilkan progres lantai terbaik, sisa daily tries, serta bonus milestone setiap 5 lantai; untuk Weekly Raid tampilkan jumlah raid & clear minggu ini; untuk Dungeon Stages tampilkan status weekly clear / rematch.
    - **Quick Action:** Tombol aksi langsung (`raid` / `climb` / `fight` / `rematch`) bila tersedia + tombol `close`.

### 2. Perbaikan Asset Pixel & Redesign Layout `HeroStatsBreakdownSheet`
- **Masalah yang dilaporkan:** Di `HeroStatsBreakdownSheet`, asset pixel hero dan item gear tidak ditampilkan (hanya teks polos) dan layout masih terasa kurang keren sebagai character sheet RPG.
- **Perbaikan yang dilakukan:**
  - Tambahkan metadata visual `spriteId` & `rarity` pada `StatContributionRow` (`lib/core/models/rpg_models.dart`) dan isi otomatis dari `RpgProvider.statBreakdown` (`lib/core/providers/rpg_provider.dart`) untuk setiap equipped gear (`g.templateId` + `g.rarity`), companion bond (`equippedCompanion.templateId`), serta ikon buff (`star_prism` / `job_scroll` / `morning_mist`).
  - Redesign `HeroStatsBreakdownSheet` (`lib/features/quest/hero_stats_breakdown_sheet.dart`) menjadi **16-bit Pixel Character Sheet**:
    - **Hero Showcase Card:** Menampilkan `DynamicHeroPixelSprite(size: 56)` lengkap dengan gear/job/aura aktif, level, job tier badge, total `pwr`, dan 4 mini stat boxes (`atk`, `hp`, `def`, `crit`) dalam grid rapi berbingkai pixel.
    - **Equipped Gear Cards dengan Pixel Sprite:** Setiap slot (`weapon`, `armor`, `charm`, `companion`) menampilkan `PixelSprite(spriteId: row.spriteId, size: 28)` dalam kotak berwarna sesuai rarity gear, nama + level + bintang, dan pill kontribusi stat berwarna kontras. Slot kosong juga ditampilkan rapi sebagai slot `empty` agar langsung terlihat mana yang belum terisi.
    - **Set Bonuses & Passive/Cozy Buffs:** Kartu berikon pixel (`star_prism`, sprite companion, `morning_mist` / `flower_treat`) dengan tata letak pill stat yang rapi, kontras di light & dark mode, dan 100% bebas overflow di layar sempit.

---

## Part 17 — Scrapbook Daet Replies & Compact Health Tag Filter [SELESAI]

### 1. Scrapbook: Pilihan Tambah Replies Daets (dengan Filter Pill)
- **Kenapa diubah:** Saat ini Scrapbook Album hanya mendukung penambahan daets utama (`entries`), belum bisa menambahkan reply dari daets (`entry_replies`). User ingin bisa menyimpan reply daets tertentu ke dalam Scrapbook dengan filter pill seperti biasa saat memilih item.
- **Database & Model (`version: 15 -> 16`):**
  - Tambahkan migrasi `runV16Migration` pada `DatabaseHelper` (`lib/core/database/database_helper.dart`) untuk membuat tabel baru `daet_album_replies (album_id TEXT NOT NULL, reply_id TEXT NOT NULL, added_at INTEGER NOT NULL, PRIMARY KEY (album_id, reply_id))` dengan `FOREIGN KEY (album_id) REFERENCES daet_albums(id) ON DELETE CASCADE` dan `FOREIGN KEY (reply_id) REFERENCES entry_replies(id) ON DELETE CASCADE` (tabel `daet_album_entries` tetap utuh agar data lama aman).
  - Tambahkan model unified **`ScrapbookItem`** di `lib/core/models/models.dart` yang membungkus `EntryModel` (daets) atau `EntryReply` (reply beserta referensi `parentEntryId` & cuplikan singkat parent daets) untuk diurutkan secara kronologis (`createdAt ASC`).
- **Provider (`lib/core/providers/providers.dart` — `JournalProvider`):**
  - Muat relasi `daet_album_replies` di `loadEntries()`.
  - Tambahkan helper & mutator: `addReplyToAlbum(albumId, replyId)`, `removeReplyFromAlbum(albumId, replyId)`, `isReplyInAlbum(albumId, replyId)`, `allPickableReplies` (seluruh reply yang parent daets-nya bukan locked time capsule, urut terbaru), serta `itemsForAlbum(albumId)` yang menggabungkan daets + replies secara kronologis.
  - Perbarui penghitungan jumlah memory dan fallback auto-cover foto di `DaetAlbumsScreen` agar ikut memperhitungkan item & foto dari reply.
- **UI & Mekanik (`lib/features/home/daet_albums_screen.dart` & `lib/features/home/daet_detail_screen.dart`):**
  - Di bottom sheet picker **`_openAddEntriesPicker`** (`DaetAlbumDetailScreen`), tambahkan **filter pill** horizontal seperti biasa (`all`, `daets`, `replies`) agar user bisa memfilter apakah ingin menampilkan semua, hanya daets utama, atau hanya replies daets saat menambah halaman ke scrapbook.
  - Pada item reply di list picker maupun di reader `DaetAlbumDetailScreen`, tampilkan badge kecil `reply` (dan cuplikan singkat parent daets agar konteks tetap jelas). Mengetuk halaman reply di reader membuka thread parent-nya (`/tweet/${parentEntryId}`).
  - Perluas **`showAlbumPickerSheet`** agar menerima target daets maupun reply, dan tambahkan aksi cepat simpan ke scrapbook pada tiap kartu reply di `TweetDetailScreen` (`lib/features/home/daet_detail_screen.dart`).
  - Seluruh label & badge tetap `lowercase` tanpa campuran emoji+teks.

### 2. Health Screen: Hapus Baris Filter Pill Tags & Pindahkan ke Samping Pill `sort:`
- **Kenapa diubah:** Baris filter pill tags terpisah (`all tags`, `#tag1`, `#tag2`, ...) di bawah baris filter pada Health Screen terlalu banyak dan memakan ruang saat tag user bertambah.
- **Mekanik & UI (`lib/features/health/todo_tab.dart` & `lib/features/habits/habits_screen.dart`):**
  - **Hapus baris horizontal filter pill tags** terpisah di tab **To-Do** (`TodoTab`) dan tab **Habits** (`HabitsScreen`).
  - Buat widget reusable ringan (misal `HealthTagFilterPill` agar tidak duplikasi di `TodoTab` dan `HabitsScreen`) menggunakan mekanisme **`PopupMenuButton<String?>`** yang sama persis dengan tombol `sort:`.
  - Posisikan pill filter tag tepat **di samping kanan pill `sort:`** pada baris filter utama (hanya tampil bila `HealthTagProvider.tags` tidak kosong).
  - Tampilan pill: menampilkan `tag: all` saat belum ada tag dipilih, dan berubah menjadi `tag: #nama` dengan tint lembut sesuai warna tag saat filter aktif.
  - Saat pill ditekan, muncul dropdown menu berisi opsi `all tags` (reset filter) dan daftar semua `#tag` (dengan dot indikator warna tag serta penanda item yang sedang aktif).

---

## Part 18 — Lightweight App Updates (Shorebird OTA Patch + Split-ABI APK) [SELESAI — SHOREBIRD CLI PENDING USER SETUP]

### 1. Shorebird Code Push (OTA Patch Kecil untuk Update Kode Dart)
- **Kenapa ditambahkan:** Distribusi lewat APK utuh di GitHub Releases memaksa user mengunduh ulang seluruh aplikasi (termasuk Flutter engine & `DaeriEmoji.ttf` ~8.25 MB) setiap kali ada perbaikan UI/fitur kecil, serta harus klik install manual.
- **Rencana Implementasi:**
  - Siapkan **release signing keystore** tetap (bukan debug key di `android/app/build.gradle.kts`) agar update APK maupun patch Shorebird konsisten dan aman tanpa konflik signature.
  - Inisialisasi **Shorebird** (`shorebird init`, konfigurasi `shorebird.yaml`) pada project Daeri.
  - Integrasikan status pengecekan patch (opsional memakai `shorebird_code_push`) di `SettingsScreen` (`check for updates`):
    - Saat ada **patch Dart** baru → otomatis terunduh ringan di background (~ratusan KB – 3 MB) dan menampilkan toast/banner lembut `'update ready — restart app to apply'` tanpa perlu mengunduh atau menginstall APK ulang.
    - Saat ada **rilis native / versi major** baru (tambah plugin native di `pubspec.yaml`, ubah config Android, atau ubah aset besar) → fallback ke alur GitHub Releases APK seperti biasa (`UpdateChecker`).

### 2. Split-ABI APK Release (`--split-per-abi`) untuk Rilis APK Besar
- **Kenapa ditambahkan:** Build universal APK (`flutter build apk --release`) menggabungkan seluruh arsitektur (`arm64-v8a`, `armeabi-v7a`, `x86_64`) sehingga ukuran file 2–3× lebih besar dari yang dibutuhkan perangkat Android modern.
- **Rencana Implementasi:**
  - Ubah alur build rilis ke `flutter build apk --release --split-per-abi` (atau `shorebird release android --artifact apk`) dan upload varian ABI ke GitHub Releases (terutama `arm64-v8a`).
  - Perbarui `UpdateChecker._findApkUrl` (`lib/core/utils/update_checker.dart`) agar memprioritaskan APK yang sesuai arsitektur perangkat (default `arm64-v8a` untuk Android 64-bit, dengan fallback ke universal `.apk` jika tidak tersedia).
  - Samakan seluruh teks UI di `UpdateChecker` (`_UpdateSheet`) agar mematuhi aturan `lowercase` (saat ini masih ada teks berbahasa Indonesia berhuruf kapital seperti `'Update tersedia'`, `'Nanti'`, `'Download & Install'`).

---

## Part 19 — Feature Declutter, Forge `+Lv` Transfer, Tower Boss Floor x10, Codex Naming & Reply Toolbar Parity [SELESAI]

### 1. Dead Code & Redundant Cleanup
- Hapus file legacy yang sudah tidak terpakai: `lib/features/journal/journal_screen.dart`.
- Gabungkan kartu `hobbies` dan `interests` di `ProfileScreen` (`lib/features/profile/profile_screen.dart`) & `EditProfileScreen` (`lib/features/profile/edit_profile_screen.dart`) menjadi **1 kartu** (`interests`) agar halaman Profile lebih ringkas (data hobbies lama otomatis digabung aman ke interests agar tidak ada data user yang hilang).
- Hapus duplikat `export cycle summary` dari `SettingsScreen` (`lib/features/settings/settings_screen.dart`) — tetap tersedia rapi di `CycleTab`.

### 2. Feature Pruning (Hapus Fitur Tidak Terpakai agar App Tetap Clean)
- **Daeri Quest — Hapus Gear Loadout Presets:** Hapus strip `build 1 | build 2 | build 3` di tab `gear` (`quest_screen.dart`) beserta state/method loadout di `RpgProvider`. *(Pertahankan: Weekly Dungeon Modifiers, Job-Locked Gear, Companion Expeditions, 3 mode battle, Achievements, Codex).*
- **Garden — Sederhanakan Consumables & Hapus Bouquet:**
  - Hapus `morning mist` dan `sunbeam bottle` dari `PlantScreen`, `PlantProvider`, `QuestShopSheet`, Boss/Expedition drops, dan `Codex` — perawatan Garden cukup **Water + Fertilizer** (`flower_treat` tetap untuk Companion Bond).
  - Hapus **Cozy Flower Bouquet Shelf** (`lib/features/plant/bouquet_sheet.dart`, kartu Bouquet di `ProfileScreen` & `PlantScreen`, serta buff/state bouquet).
- **Health (Mood & To-Do) — Hapus Night Wind-Down/Sleep Log & Pomodoro:**
  - Hapus `lib/features/mood/wind_down_sheet.dart`, kartu `wind-down`, grafik `sleep-energy insight` di `MoodScreen`, serta helper/provider sleep log.
  - Hapus `lib/features/health/pomodoro_sheet.dart` dan tombol ikon timer di kartu To-Do (`TodoTab`).
- **Expense Tracker — Hapus Recurring Bills & Wishlist Jar:**
  - Hapus `lib/features/expenses/savings_jar_sheet.dart` serta seksi **Recurring Bills** dan **Wishlist Jar** dari `ExpenseScreen` (`lib/features/expenses/expense_screen.dart`) agar Expense kembali fokus & ringan (harian + budget + quick templates + custom categories).

### 3. Daeri Quest Upgrades & Codex Naming Consistency
- **Seragamkan Penamaan `codex`:** Ganti seluruh label/judul/tooltip `world book` → `codex` di seluruh file (`quest_screen.dart`, `plant_screen.dart`, `codex_screen.dart`, `quest_shop_sheet.dart`, dll.) agar konsisten 100%.
- **Forge Redesign (`lib/features/quest/fusion_sheet.dart` & `rpg_provider.dart`):**
  - Pertahankan **Craft Mutation / Named Fusion**, **Duplicate Star Merge (`★1–★5`)**, dan **Class Reforge** (untuk Job-Locked Gear).
  - Ganti `General Forge Fuse` menjadi **Upgrade Transfer (`+Lv` Transfer)** antar gear (slot sama atau sesuai aturan) dengan **tradeoff jelas**: memindahkan `+Lv` dari gear sumber ke gear target dengan biaya Star Shards + gear sumber hancur + penalti ringan (misal transfer `80%` level atau `-1 lv`, minimal `+1`), sehingga gear lama yang sudah di-upgrade tidak sia-sia saat mendapat gear baru yang lebih bagus.
- **Starlight Tower Boss Floor (Kelipatan 10):**
  - Setiap lantai **kelipatan 10** (`Floor 10, 20, 30, ...`) di Starlight Tower (`rpg_models.dart`, `rpg_provider.dart`, `quest_screen.dart`, `boss_detail_sheet.dart`) hadir sebagai **Tower Boss Floor** spesial (penanda boss floor + skala encounter boss) dengan **jaminan drop minimal gear `Epic`** (`Epic` atau `Legendary`) saat berhasil dikalahkan.

### 4. Reply Composer (`+`) Layout Parity dengan Daets Compose
- Samakan tampilan panel tools saat tombol `+` ditekan di reply bar `TweetDetailScreen` (`lib/features/home/daet_detail_screen.dart`) agar identik dengan layout **attach media & markdown** di `ComposeScreen` (`lib/features/compose/compose_screen.dart`):
  - Satu baris horizontal pastel pill buttons (Camera, Video, Photo, Voice Note, Song + divider vertikal + tombol Markdown `B / I / U / S` dalam satu baris yang rapi & konsisten, tanpa baris tombol polos bertumpuk).
  - Ekstrak/rapikan komponen bersama (misal di `lib/core/widgets/media_attachment_composer.dart`) supaya Compose Daet dan Reply berbagi gaya & perilaku yang seragam.

---

## Part 20 — Random Throwback, Calendar Day Recap, Boss Codex & Epic/Legendary Gear Perks [SELESAI]

### 1. Random Memory / Throwback Button (`lib/features/home/home_screen.dart`)
- **Kenapa ditambahkan:** Menghidupkan kembali kenangan lama di arsip Daets kapan saja tanpa menunggu tanggal *On This Day*, dengan 0 clutter di UI utama.
- **Mekanik & UI:**
  - Tambahkan 1 tombol ikon kecil pada action bar `HomeScreen` (misal ikon `sparkles` / `shuffle` bergaya pink Daeri).
  - Saat ditekan, memilih secara acak 1 Daet yang sudah terbuka (mengecualikan Time Capsule yang masih terkunci dan menghindari pengulangan item yang sama berturut-turut bila Daet > 1).
  - Menampilkan bottom sheet **`throwback`** (`showDaeriBottomSheet`) berisi tanggal & selisih waktu (`X days/months ago`), isi Daet, preview foto/media, serta tombol aksi cepat **`shuffle again`** dan **`open daets`** (`/tweet/:id`).

### 2. Calendar Day View — "That Day in Daeri" (`lib/features/home/home_screen.dart`, `lib/features/home/day_recap_sheet.dart`)
- **Kenapa ditambahkan:** Menjadikan Calendar Jump di Home terasa seperti membuka 1 halaman diary fisik utuh untuk tanggal tertentu, tanpa perlu menambah tab baru.
- **Mekanik & UI:**
  - Saat user memilih tanggal di Calendar Jump `HomeScreen`, sediakan akses langsung ke **`DayRecapSheet`** (plus opsi tetap memfilter feed Home ke tanggal tersebut).
  - Sheet merangkum data tanggal `yyyy-MM-dd` secara bersih dan **hanya menampilkan seksi yang memiliki data**:
    - **Daets:** daftar singkat Daet di tanggal tersebut (aman dari Time Capsule terkunci; tap untuk buka `/tweet/:id`).
    - **Mood:** check-in mood hari itu (standalone emoji, label mood, activity pills, note).
    - **Health:** ringkasan Habit & To-Do yang selesai pada tanggal tersebut.
    - **Expenses:** total pengeluaran & item transaksi hari itu.
    - **Cycle:** indikator fase / hari periode jika tanggal tersebut tercatat di Cycle Tracker.

### 3. Codex: Tab `bosses` — Bestiary & Rekor Pertarungan (`lib/core/models/codex_models.dart`, `lib/core/providers/codex_provider.dart`, `lib/core/providers/rpg_provider.dart`, `lib/features/codex/codex_screen.dart`)
- **Kenapa ditambahkan:** Melengkapi `Codex` agar progres melawan boss di 3 mode battle (Dungeon Stages, Weekly Raid, dan Starlight Tower Boss kelipatan 10) tercatat rapi dan memuaskan untuk dilengkapi.
- **Mekanik & UI:**
  - Perluas `CodexTab` menjadi `plants | gear | companions | items | bosses` (konsisten 100% memakai `DepartureMono`).
  - Daftarkan seluruh katalog boss (Dungeon Stages 1–5, Weekly Raid Boss, serta Tower Boss kelipatan 10).
  - Catat ke `codex_discoveries` (`entry_type = 'boss'`, `times_obtained` = jumlah `defeated`) setiap kali boss dikalahkan.
  - Tampilkan kartu & detail boss dengan `PixelSprite` (atau siluet `???` bila belum pernah dikalahkan), tipe encounter (`dungeon` / `weekly raid` / `tower boss`), jumlah `defeated`, dan daftar drop uniknya.

### 4. Epic & Legendary Gear Bonus Perk + Perk Reroll di Forge (`lib/core/database/database_helper.dart`, `lib/core/models/rpg_models.dart`, `lib/core/providers/rpg_provider.dart`, `lib/features/quest/gear_detail_sheet.dart`, `lib/features/quest/fusion_sheet.dart`, `lib/features/quest/hero_stats_breakdown_sheet.dart`)
- **Kenapa ditambahkan:** Membuat gear rarity tinggi (`Epic` & `Legendary`, termasuk jaminan drop minimal `Epic` dari Starlight Tower Boss Floor kelipatan 10) terasa unik dan memberi kedalaman seru di Forge tanpa menambah sub-sistem rumit.
- **Database (`version: 15 -> 16`, digabung di `runV16Migration`):**
  - Tambahkan kolom nullable `perk_id TEXT` pada tabel `rpg_gear`.
- **Mekanik & UI:**
  - Setiap gear `Epic` atau `Legendary` yang diperoleh (drop boss, Tower Floor x10, crate, atau Craft Mutation) otomatis mendapat **1 bonus perk acak** dari pool perk (`keen edge` +crit, `boss slayer` +boss dmg, `vampiric sip` lifesteal, `shard magnet` +shards, `iron petal` +def, `arcane echo` +skill dmg — dengan skala sedikit lebih tinggi untuk `Legendary`).
  - Efek perk aktif otomatis di simulasi combat `RpgProvider`, tampil di `GearDetailSheet` sebagai badge perk khusus, serta tercatat di `HeroStatsBreakdownSheet`.
  - Tambahkan opsi **`perk reroll`** di tab **Forge** (`fusion_sheet.dart`) khusus gear `Epic` / `Legendary` dengan biaya Star Shards (`35 shards` untuk `Epic`, `55 shards` untuk `Legendary`), dijamin menghasilkan perk berbeda dari perk saat ini.


---

## Part 21 — `plan` Calendar (Month/Day/Tasks + Reminders + Cycle Overlay) & Dynamic Weekly Dungeon/Raid Boss Power [SELESAI]

### 1. Database Migration (`version: 16 -> 17`, `lib/core/database/database_helper.dart`)
- Tambahkan migrasi idempoten `runV17Migration(Database db)` dan samakan skema `_onCreate`:
  - **`todos` (ALTER TABLE):** tambah kolom nullable `due_time TEXT` (`HH:mm`) dan `reminder_minutes_before INTEGER` (`0`, `10`, `30`, `60`, `1440`).
  - **`plan_events` (CREATE TABLE):** menyimpan jadwal event kalender (`id`, `title`, `notes`, `location`, `start_date`, `end_date`, `start_time`, `end_time`, `is_all_day`, `color`, `tags`, `recurrence`, `reminder_minutes_before`, `created_at`).

### 2. Models, Providers & Local Notifications
- **Models (`lib/core/models/models.dart`):**
  - Perluas `TodoModel` dengan `dueTime`, `reminderMinutesBefore`, dan helper `dueTimeMinutes` (100% backward-compatible).
  - Tambahkan `PlanEventModel` lengkap dengan `occursOn(DateTime)` (single-day, multi-day, serta recurrence `daily`/`weekly`/`monthly`/`yearly`), `startMinutes`/`endMinutes`, dan `nextOccurrenceAfter(DateTime)`.
- **Per-Item Local Notifications (`lib/core/utils/notification_service.dart`):**
  - Tambahkan `scheduleTodoReminder`, `cancelTodoReminder`, `schedulePlanEventReminder`, `cancelPlanEventReminder`, dan `syncPlanReminders` dengan ID deterministik (`20000..999999`) agar tidak bentrok dengan pengingat harian.
- **Providers & App Bootstrap (`lib/core/providers/plan_event_provider.dart`, `todo_provider.dart`, `providers.dart`, `lib/main.dart`):**
  - Buat `PlanEventProvider` untuk CRUD event, query `eventsForDate`, dan sinkronisasi notifikasi.
  - Perluas `TodoProvider` dengan dukungan `dueTime`, `reminderMinutesBefore`, query `todosForDate` / `unscheduledTodos`, serta auto-schedule/cancel notifikasi saat tambah/ubah/centang/hapus.
  - Daftarkan `PlanEventProvider` di `DaeriApp` (`main.dart`) dan sinkronkan seluruh reminder aktif saat startup.

### 3. `plan` Tab UI & Day Recap Integration (`lib/features/health/health_screen.dart`, `plan_tab.dart`, `plan_day_grid.dart`, `plan_item_sheet.dart`, `lib/features/home/day_recap_sheet.dart`)
- Ganti segmen `to-do` → `plan` di `HealthScreen` (`plan | habits | mood | cycle`) sambil mempertahankan `TodoTab` tetap kompatibel.
- Bangun `PlanTab` dengan 3 mode tampilan cepat:
  - **`month`:** Kalender bulanan dengan dot warna event & task, toggle indikator `cycle` tipis opsional (period/ovulation/fertile/pms), daftar agenda tanggal terpilih, serta seksi collapsible `anytime · no date` untuk task tanpa deadline.
  - **`day` (`PlanDayGrid`):** Week strip 7 hari, bar `all-day & tasks`, dan timeline vertikal `00:00 – 23:00` dengan blok jadwal proporsional (mendukung overlap side-by-side), garis waktu saat ini, serta tap slot jam kosong untuk langsung menambah jadwal di jam tersebut.
  - **`tasks`:** Daftar to-do lengkap termasuk filter `no date`, `today`, `overdue`, `important`, sort, shared health tags, subtasks, dan reward Daeri Quest.
- Bangun `PlanItemSheet` (1 tombol `+` dengan switch `task | event`) mendukung tanggal opsional/wajib, multi-day, `all-day`, pemilih jam, warna pastel, lokasi, recurrence, subtasks, tag, dan reminder notifikasi.
- Integrasikan daftar `events` ke `DayRecapSheet` (*"that day in daeri"*).

### 4. Dynamic Weekly Dungeon & Raid Boss Power (`lib/core/models/rpg_models.dart`, `lib/core/providers/rpg_provider.dart`, `lib/features/quest/quest_screen.dart`, `lib/features/quest/boss_detail_sheet.dart`)
- Tambahkan `BossThreatTier` internal (`easy`, `fair`, `hard`, `deadly`, `impossible` — tersembunyi di UI agar tampilan kartu tetap bersih) dan `BossDefinition.scaleToPower(...)` untuk penskalaan HP, ATK, DEF, serta bonus EXP/Star Shards secara otomatis.
- Simpan snapshot Hero Power awal minggu (`rpg_weekly_power_snapshot`) dan seed acak mingguan (`rpg_weekly_roll_seed`) yang di-reset tiap Senin sehingga tantangan tetap konsisten sepanjang minggu dan upgrade gear terasa berdampak.
- Roll dinamis progresif untuk 5 Weekly Dungeon Boss (`rpg.weeklyDungeonBosses`) yang makin naik stage makin berat — dari Stage 1 (`0.60x–0.80x` hero power) bertahap naik hingga Stage 5 (`1.70x–2.55x`, bisa sangat ketat hingga tak terkalahkan di minggu tertentu) dengan progresi stage berurutan.
- Roll dinamis Weekly Raid Boss (`rpg.weeklyRaidBoss`) berbasis snapshot Hero Power minggu tersebut dengan variasi acak mingguan, plus unit test baru di `test/part21_plan_and_dynamic_bosses_test.dart`.

---

## Part 22 — Location Attachment & Weather Stamp di Daets & Replies (Scrollable Attachment Toolbar) [SELESAI]

### 1. Database Migration (`version: 17 -> 18`, `lib/core/database/database_helper.dart`)
- Migrasi idempoten `runV18Migration(Database db)` (disamakan dengan `_onCreate`):
  - **`entries` & `entry_replies` (ALTER TABLE):** tambah kolom nullable `location_name TEXT`, `location_address TEXT`, `location_lat REAL`, `location_lng REAL`, dan `weather_id TEXT`.
  - **`daet_albums` (ALTER TABLE):** tambah `paper_theme TEXT NOT NULL DEFAULT 'cream'` untuk tema kertas Scrapbook di Part 24.

### 2. Models, Providers & Location Picker (`lib/core/models/models.dart`, `lib/core/providers/providers.dart`, `lib/features/compose/location_picker_sheet.dart`)
- Tambahkan model `LocationAttachment`, `ScrapbookPaperTheme`, `PlaceMemoryGroup`, dan `MixtapeTrack`, serta perluas `EntryModel`, `EntryReply`, `DaetAlbum`, dan `ScrapbookItem`.
- Perbarui `JournalProvider` dengan dukungan `location` & `weatherId` di `addEntry`/`addReply`, `paperTheme` di `createAlbum`, serta getter `recentLocations`, `placeMemoryGroups`, dan `mixtapeTracks`.
- Bangun `LocationPickerSheet` (100% pure Dart OTA-friendly): pencarian tempat online via OpenStreetMap Nominatim (`dio` + `DaeriCacheService`, debounce `420ms`), saran 1-tap offline **`from today's plan`** (`PlanEventProvider`) & **`recent places`** (`JournalProvider`), serta input manual bebas.

### 3. Scrollable Attachment Toolbar, Weather Stamp & Display Parity (`lib/core/widgets/location_weather_widgets.dart`, `media_attachment_composer.dart`, `compose_screen.dart`, `daet_detail_screen.dart`, `tweet_card.dart`, `home_screen.dart`, `day_recap_sheet.dart`)
- Tambah `LocationBadgePill`, `WeatherStampBadge`, dan `showWeatherPickerSheet` (`sunny`, `cloudy`, `rainy`, `breezy`, `starry`).
- Perluas `MediaAttachmentDraft` & `MediaAttachmentToolbar` dengan pill `location`, `weather`, dan opsional `4-cut photobooth` di baris horizontal scrollable ber-`ShaderMask` *right-edge fade* (Markdown `B | I | U | S` tetap diam di kanan).
- Refaktor `ComposeScreen` untuk memakai `MediaAttachmentToolbar` & `MediaAttachmentPreviewList` bersama (menghilangkan duplikasi kode toolbar/recorder) + auto-save draft lokasi & weather.
- Render badge lokasi & weather pada `TweetCard` (tap lokasi memfilter feed), `TweetDetailScreen` (Daet & Reply), `DayRecapSheet`, `ThrowbackMemorySheet`, dan `DaetAlbumDetailScreen`, plus perluasan search & filter pill **`places`** di `HomeScreen`.

---

## Part 23 — Visual Cards & Creative Studio (Polaroid Card, 4-Cut Photobooth, Cinema Ticket & Library Card) [SELESAI]

- **Shared Capture Helper (`lib/core/utils/card_capture_helper.dart`):** Helper lokal `RepaintBoundary` → PNG untuk `saveToGallery` (`Gal`) dan `shareImage` (`SharePlus`) dengan nol plugin baru.
- **Share Daet Polaroid / Minimal Note Card (`lib/features/home/daet_share_card_sheet.dart`, `daet_detail_screen.dart`):** 2 mode (`polaroid` & `minimal note`), 4 palet pastel (`blush`, `cream`, `lavender`, `sage`), merender foto, teks Daet, mood, lagu, lokasi, weather stamp, dan tanggal.
- **Photobooth / 4-Cut Film Strip Maker (`lib/features/compose/photobooth_strip_sheet.dart`, `compose_screen.dart`, `uploaded_media_screen.dart`):** Studio 2–4 foto (dari galeri atau `Uploaded Media`) dengan 5 frame (`blush`, `cream`, `lavender`, `sage`, `midnight`), cap tanggal opsional, caption bawah, serta aksi **`attach to daets`**, `save png`, dan `share strip`.
- **Media Diary: Cinema Ticket & Library Card (`lib/features/media/media_share_card_sheet.dart`, `media_detail_screen.dart`):** CustomPainter tiket bioskop retro (gerigi + garis putus-putus) untuk `watchs` dan kartu pinjam perpustakaan vintage untuk `reads` lengkap dengan poster, rating bintang, tanggal, rewatch count, dan kutipan review.

---

## Part 24 — Daeri Mixtape, Memory Pinboard & Scrapbook Aesthetic Upgrade [SELESAI]

- **Daeri Mixtape (`lib/features/home/mixtape_screen.dart`, route `/mixtape`):** Playlist otomatis seluruh lagu dari Daets & Replies dengan visual **cassette deck (`CustomPainter`)**, filter per bulan, pemutaran berurutan menghormati rentang trim `startMs..endMs` (`just_audio` lazy-init), serta kartu kutipan Daet & tautan buka thread.
- **Memory Pinboard & Travel Canvas (`lib/features/home/memory_places_screen.dart`, route `/places`):** Zero-dependency stylized travel pinboard (`CustomPainter` dot-grid cartography + garis jalur antar-pin + fallback konstelasi untuk tempat manual) dan grid kartu tempat; tap pin atau kartu membuka tumpukan foto, Daets, dan Replies di lokasi tersebut.
- **Scrapbook Aesthetic Upgrade (`lib/core/widgets/scrapbook_paper.dart`, `lib/features/home/daet_albums_screen.dart`):** 4 tema kertas vektor (`cream paper`, `blush grid`, `lavender dot`, `sage lined`) tersimpan di `daet_albums.paper_theme`, aksen **washi tape** pastel (`CustomPainter`), shortcut **Memories Hub** (`mixtape` & `places`) di `DaetAlbumsScreen`, dan **`export collage`** (render PNG kolase album via `RepaintBoundary`), plus test suite baru di `test/part22_to_24_location_cards_mixtape_scrapbook_test.dart`.

---

## Part 25 — Home Filter Pill Redesign, Daets Font Parity, Scrapbook Hold-to-Preview, Copy/Attach Daet Link & RPG Gear Set Fix [SELESAI]

- **Home AppBar Declutter & Pill Filter Redesign (`lib/core/widgets/widgets.dart`, `lib/features/home/home_screen.dart`):** Hapus tombol ikon kalender dari AppBar Home (sisa 2 ikon kiri & 2 ikon kanan + badge jumlah filter aktif pada tombol filter). Upgrade `DaeriFilterChip` dengan dukungan `icon`, `leading` (standalone emoji), dan `trailingIcon`/`onTrailingTap`, serta pindahkan filter tanggal (`date` + `day recap`) ke dalam tray filter pill ber-`AnimatedSize` & `ShaderMask` *right-edge fade* bersama kategori media berikon, baris mood ber-emoji standalone, dan tombol cepat `clear all`.
- **Penyeragaman Font Saat Mengetik Daets & Replies (`lib/core/theme/app_text_styles.dart`, `lib/core/widgets/simple_markdown.dart`, `lib/features/compose/compose_screen.dart`, `lib/features/home/daet_detail_screen.dart`, `lib/features/home/daet_albums_screen.dart`):** Tambah konstanta terpusat `AppTextStyles.daetBody` (`Nunito`, `14.5`, `FontWeight.w700` dengan fallback `DaeriEmoji`) dan terapkan seragam di `ComposeScreen`, input reply `TweetDetailScreen`, `SimpleMarkdownText`, serta halaman Scrapbook.
- **Scrapbook Picker Hold-to-Preview (`lib/features/home/daet_albums_screen.dart`, `lib/core/models/models.dart`):** Perluas `ScrapbookItem` dengan metadata media/mood/lagu, tambah hint `tap to add · hold any daets to preview` serta indikator lampiran di picker album, dan pasang `onLongPress` + haptic feedback untuk membuka dialog preview Daet lengkap (`SimpleMarkdownText`, foto tap fullscreen, lagu, lokasi, weather) lengkap dengan aksi langsung `add to album` / `remove from album`.
- **Salin & Sematkan Link Daet via Long-Press Save (`lib/core/utils/daet_link_parser.dart`, `lib/core/widgets/tweet_card.dart`, `lib/features/home/home_screen.dart`, `lib/features/home/daet_detail_screen.dart`, `lib/features/compose/compose_screen.dart`):** Tap 1x tombol `save` tetap menyimpan Daet; tekan lama (`onLongPress`) otomatis menyalin `daeri://daets/<id>` ke clipboard. Paste link di Compose Daet maupun input Reply menampilkan live `QuotedEntryPreview` (bisa dihapus dengan `×`), menyembunyikan raw URL saat render, dan memproteksi Time Capsule yang masih terkunci.
- **Perbaikan Seluruh 10 RPG Gear Tanpa Set Effect (`lib/core/models/rpg_models.dart`):** Melengkapi `setId` seluruh 10 gear yang sebelumnya tanpa set (`honeycomb_bow` & `cozy_cardigan` → `honey`; `lavender_lantern`, `velvet_cape`, `sleepy_kitten` → `lunar`; `crystal_dagger` & `aurora_brooch` → `starlight`; `paper_crane` & `mochi_bunny` → `cloud`; `strawberry_frog` → `matcha`) sehingga 100% gear berkontribusi pada set bonus dan keempat slot tiap set lengkap.
- **Stabilitas Urutan Media Review Saat Quick `+1` (`lib/features/media/media_screen.dart`, `lib/core/providers/providers.dart`, `lib/core/database/database_helper.dart`):** Ubah urutan default `newest` (`getMediaEntries`, `MediaProvider`, dan `_MediaSort.newest`/`watchedAt` fallback) dari `updated_at` ke `created_at` sehingga klik `+1` episode/chapter tidak lagi membuat kartu melompat ke urutan pertama, plus test suite `test/part25_home_filter_typography_scrapbook_preview_test.dart`.

---

## Part 26 — Daily Rollcall (Ala Locket) & Visual Monthly Photo Calendar [SELESAI]

- **Database v19 & Backup (`lib/core/database/database_helper.dart`, `lib/core/utils/backup_service.dart`):** Migrasi idempoten `runV19Migration` (dan `_onCreate`) membuat tabel `rollcalls` (`date_key UNIQUE`, `photo_path`, `selfie_path`, `prompt`, `caption`, `mood_id`, `location_name`, `scheduled_at`, `captured_at`, `linked_entry_id`, `created_at`), serta pembaruan `BackupService` agar media Rollcall ikut ter-backup, ter-remap saat restore, dan aman dari orphan cleaner.
- **Model, Provider & Notifikasi Harian (`lib/core/models/models.dart`, `lib/core/providers/rollcall_provider.dart`, `lib/core/providers/providers.dart`, `lib/core/utils/notification_service.dart`, `lib/features/settings/settings_screen.dart`, `lib/main.dart`):** Tambah `RollcallModel` (`timelinessLabel`: `on time` / `early snap` / `Xm late` / `Xh late` / `spontaneous`), `RollcallProvider` (30 prompt harian deterministik bisa di-shuffle, persistensi folder `rollcall_media/`, streak `currentStreak`/`longestStreak`, filter bulanan, retake & hapus), dan `RollcallReminderConfig` (`_rollcallId = 1004`) dengan mode *random time window* ala Locket atau *fixed time* di `SettingsScreen`.
- **Layar `/rollcall` & Integrasi Ekosistem (`lib/features/home/rollcall_screen.dart`, `lib/core/router.dart`, `lib/features/home/home_screen.dart`, `lib/features/home/daet_albums_screen.dart`, `lib/features/home/day_recap_sheet.dart`, `lib/core/utils/achievement_hooks.dart`):** Kartu persegi `1:1` ala Locket, opsi dual-snap **selfie PiP** (tap untuk tukar foto utama ↔ selfie), opsi `also post to daets timeline`, export share card `1:1` PNG via `CardCaptureHelper`, kalender foto bulanan & feed riwayat dengan swipe viewer, banner undangan ringkas di `HomeScreen`, pill **`rollcall`** di Memories Hub `DaetAlbumsScreen`, seksi `rollcall` di `DayRecapSheet`, bonus `+15 exp` harian di Daeri Quest, serta test suite `test/part26_rollcall_test.dart`.


---

## Part 27 — Scrapbook Editable Cover Page, Penghapusan Fitur Mood di Health & Sunday-Only Interactive Photo Stack Rollcall [SELESAI]

- **Scrapbook Editable Cover Page (`lib/features/home/daet_albums_screen.dart`, `lib/core/providers/providers.dart`, `lib/core/utils/backup_service.dart`):** Refaktor sheet album menjadi form reusable `_openAlbumFormSheet` (mode `new scrapbook album` & `edit scrapbook cover`) dilengkapi live cover preview (`_AlbumCoverPreview` + `WashiTapeStrip`), dukungan edit judul, subtitle (bisa dikosongkan), foto sampul (pilih dari galeri, pilih dari foto di dalam album, atau hapus cover), warna aksen pastel (`AppColors.pastelSwatches`), dan tema kertas (`ScrapbookPaperTheme`). Tambah titik masuk edit di AppBar & Cover Header `DaetAlbumDetailScreen` serta long-press / tombol edit mini pada grid `DaetAlbumsScreen`. Foto sampul disalin ke direktori permanen `album_covers/` dan ikut tercakup dalam backup/restore & path remap `BackupService`.
- **Penghapusan Fitur Mood Tracker di Health (`lib/features/health/health_screen.dart`, `lib/core/providers/providers.dart`, `lib/core/models/models.dart`, `lib/main.dart`, `lib/core/utils/backup_service.dart`, `lib/features/home/day_recap_sheet.dart`, `lib/features/profile/daeri_digest_sheet.dart`, `lib/core/providers/rpg_provider.dart`, `lib/core/models/rpg_models.dart`):** Hapus tab `mood` dari `HealthScreen` (sisa 3 segmen: `plan`, `habits`, `cycle`), hapus `lib/features/mood/mood_screen.dart`, `MoodProvider`, dan `MoodLog` (tabel `mood_logs` dibiarkan pasif demi kompatibilitas backup lama). Bersihkan seksi mood check-in di `DayRecapSheet`, alihkan statistik mood di `DaeriDigestSheet` ke tag `moodId` dari Daets (`JournalProvider`), dan hapus `bounty_mood` / `BountyType.logMood` dari Daily Bounty RPG. Tag/filter mood pada Daets & Rollcall tetap dipertahankan.
- **Sunday-Only Weekly Rollcall & Tap-to-Next Photo Stack (`lib/core/providers/rollcall_provider.dart`, `lib/features/home/rollcall_screen.dart`, `lib/features/home/home_screen.dart`, `lib/core/utils/notification_service.dart`, `lib/features/settings/settings_screen.dart`):** Tambah gating khusus hari Minggu (`isRollcallDay`, `daysUntilSunday`, `upcomingSunday`, `canCreateOrEditWeek`) sehingga banner `sunday rollcall` di `HomeScreen`, pengingat mingguan (`sun · HH:mm`), serta pembuatan/pengeditan Rollcall minggu berjalan hanya aktif di hari Minggu — hari Senin–Sabtu menampilkan kartu countdown `_SundayLockedRollcallCard` (`rollcall opens on sunday`) sementara arsip minggu lalu tetap dapat dilihat. Ganti carousel foto dengan **`WeeklyPhotoStackCard`**: tumpukan foto fisik berlapis (hingga 3 lapis dengan rotasi & offset bergantian) di mana tap foto langsung berpindah ke foto berikutnya dengan animasi flick halus (berputar mulus dari foto terakhir kembali ke foto pertama), diterapkan di hero card, tab `feed`, dan fullscreen viewer; plus pembaruan test suite dan penambahan `test/part27_scrapbook_cover_health_declutter_rollcall_stack_test.dart`.
- **Proportional UI Scale Presets (`lib/core/theme/responsive.dart`, `lib/core/providers/providers.dart`, `lib/main.dart`, `lib/features/settings/settings_screen.dart`):** Tambah enum `UiScalePreset` (`compact` 85%, `cozy` 92% sebagai default baru, `standard` 100%), dukungan `scaleFactor` di `ResponsiveViewport` (tetap menjaga batas `kMinLogicalWidth = 412dp` pada layar sempit), persistensi key `ui_scale` di `SettingsProvider`, serta kontrol `ui scale` di kartu `appearance` pada `SettingsScreen` + unit/widget test di `test/responsive_viewport_test.dart`.
