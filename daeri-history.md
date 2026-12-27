# Daeri — Riwayat implementasi

Catatan Part 1–38 disusun menurut tahap pengembangan. Beberapa keputusan lama berubah pada tahap berikutnya. Lihat [rencana aktif](daeri-plan.md) untuk aturan proyek dan pekerjaan terbuka.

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
  - Kembalikan `app_id dari konfigurasi Shorebird` (ID aplikasi Daeri yang sudah terdaftar sebelumnya di Shorebird Console).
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

## Perbaikan Semantics Tab Bar & Polish UI iPhone / iOS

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

---

## Part 37 — Kontrol iOS dan penyederhanaan Home [SELESAI]

- `DaeriToast` menampilkan satu banner per jendela, tepat di bawah area aman. Ketuk atau usap ke atas untuk menutup. Pesan terbaru menggantikan pesan lama, termasuk saat keduanya datang dalam frame yang sama. Banner mengikuti tema, font, kontras tinggi, pembaca layar, dan preferensi pengurangan animasi.
- Home, Health dan Media menempatkan tombol tambah di atas navigasi dengan jarak yang sama. Ruang gulir tambahan menjaga konten terakhir tetap terjangkau. Pintasan `day grid` kini berada di samping tanggal.
- Tab memakai kontrol geser Cupertino. Home dan Media memakai kolom pencarian Cupertino. Home mendukung tarik untuk menyegarkan dan Media membuka pengurutan dalam lembar aksi.
- Tombol `random throwback` dan `ThrowbackMemorySheet` dari Part 20 dihapus. Rekap kalender, `on this day`, scrapbook, serta data jurnal tetap tersedia.

Berkas utama meliputi `lib/core/router.dart`, `lib/core/widgets/{daeri_toast,widgets}.dart` dan layar Home, Health, Habits serta Media. Tes mencakup `test/ios_controls_test.dart`, `test/state_preservation_test.dart`, `test/part17_to_20_test.dart` dan `test/part25_home_filter_typography_scrapbook_preview_test.dart`.

## Part 38 — Codex, Forge dan 88 item equipment [SELESAI]

### Codex

Gear dan pets diurutkan menurut `bestRarity` dari legendary, epic, rare, uncommon hingga common. Entri tanpa catatan rarity muncul terakhir. Nama dan ID menentukan urutan jika rarity sama. Plants diurutkan dari secret ke common. Filter slot dan penanda terkunci tetap tersedia.

### Forge

Merge dupes, craft mutation, perk reroll dan reforge masing-masing menampilkan maksimal lima baris saat dibuka. Tombol `more` dan `less` bekerja terpisah dan hanya muncul saat daftar berisi lebih dari lima baris. Pemilih transfer tetap menampilkan seluruh kandidat.

### Koleksi equipment

| Slot | Common | Uncommon | Rare | Epic | Legendary | Total baru |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Weapon | 5 | 5 | 5 | 5 | 2 | 22 |
| Armor | 5 | 5 | 5 | 5 | 2 | 22 |
| Charm | 5 | 5 | 5 | 5 | 2 | 22 |
| Companion | 5 | 5 | 5 | 5 | 2 | 22 |
| **Total** | **20** | **20** | **20** | **20** | **8** | **88** |

- Katalog di `lib/core/models/gear_collection.dart` memuat statistik, set, bentuk, lore, kompatibilitas job dan rarity perolehan. Companion baru memiliki dialog dan dukungan tempur.
- Tugas, pertarungan dan peti memilih template yang cocok dengan hasil undian rarity dan batasan slot. Reforge mempertahankan rarity. Template lama tetap fleksibel dan resep eksklusif tetap membutuhkan fusion. Tidak ada migrasi inventaris.
- Sprite menggunakan 20 siluet 12 × 12 dan palet set di `lib/core/widgets/gear_sprites.dart` serta `pixel_sprites.dart`. Hero mengikuti warna equipment.
- Implementasi lain mencakup model RPG dan Codex, `CodexProvider`, `RpgProvider`, `rpg_gear_forge_part.dart`, `rpg_job_shop_part.dart`, `codex_screen.dart` dan `fusion_sheet.dart`.

### Verifikasi lokal patch 6.8.3+54

Analisis Flutter tanpa temuan. Seluruh 198 tes lulus, termasuk `test/part38_codex_forge_equipment_test.dart` untuk distribusi dan perolehan 88 item, sprite, hero, peti, reforge, urutan Codex serta ekspansi dan aksi Forge. Pratinjau menggunakan data contoh di Flutter. Belum ada pengujian perangkat fisik untuk patch ini.

## Part 39 — Pergantian hari habit

Status harian di memori bisa tetap memakai tanggal kemarin saat aplikasi terbuka melewati tengah malam atau kembali dari latar belakang.

- `lib/main.dart` menjadwalkan pembaruan pada tengah malam waktu lokal dan memeriksa tanggal saat aplikasi aktif kembali sebelum menyinkronkan widget.
- `lib/core/providers/habit_provider.dart` memuat log sesuai tanggal lokal saat hari berganti dan memeriksa tanggal sebelum mengubah centang, penghitung atau hari istirahat. Riwayat dan streak tetap tersimpan tanpa migrasi.
- Empat tes baru di `test/habit_day_change_test.dart` menyimulasikan pergantian tahun, perubahan tanggal beberapa hari, ketukan pertama dan pemuatan kembali progres yang tersimpan. Seluruh 203 tes lulus dan analisis Flutter tanpa temuan. Pergantian hari belum diuji langsung di perangkat fisik.

## Part 40 — Ikon kategori Expense

- `lib/core/models/expense_models.dart` menyelaraskan ikon delapan kategori bawaan dengan labelnya di formulir, ringkasan dan riwayat. Kategori kustom dengan label yang dikenali mendapat ikon sesuai nama tanpa mengubah data tersimpan. Label lain tetap memakai ikon tag.
- `test/part11_polish_dungeon_expense_test.dart` memeriksa ikon bawaan, pemuatan kategori kustom, ikon cadangan dan penambahan kategori di formulir. Seluruh 205 tes lulus dan analisis Flutter tanpa temuan.

## Part 41 — Penyederhanaan Daets, scrapbook, profil dan rollcall

- Rollcall menerima hingga 10 foto dari daet dan balasan yang diunggah pada minggu pilihan (Senin–Minggu). Pembuatan tetap pada hari Minggu. Pemilih galeri dan kamera, ikon lonceng dan edit rollcall dihapus. Hapus lalu buat ulang untuk mengganti rollcall. Pemeriksaan saat menghapus melindungi foto yang masih digunakan daet dan balasan lama.
- PNG berisi kolase dan teks `daeri · weekly rollcall · rentang tanggal`. Catatan tetap tampil di aplikasi. Opsi berbagi ke daets menautkan postingan tanpa menimpa rollcall.
- Mood daets dan rollcall, emoji profil dan pinboard Places dihapus tanpa migrasi destruktif. Add location tetap tersedia. Album menampilkan jumlah memori dan pilihan kertas tetap di editor.
- Home menyediakan ikon terpisah untuk scrapbook dan rollcall. Home, media, plan, habits dan cycle memakai pengaturan FAB bersama.
- Analisis Flutter tanpa temuan, seluruh 206 tes lulus dan APK debug Android berhasil dibuat. Gradle memberi peringatan tentang opsi Java 8. Belum diuji di perangkat fisik.
