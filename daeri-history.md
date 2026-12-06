# Daeri — Completed Implementation History (Part 1–4 & Part 6)

> Arsip detail implementasi Part 1–4 & Part 6 yang sudah **SELESAI**. Untuk plan aktif, rules, dan backlog, lihat [daeri-plan.md](daeri-plan.md).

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
