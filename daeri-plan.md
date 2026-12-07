# Daeri — Implementation Plan

> [!NOTE]
> **Status Terkini:**
> - **Phase 2, Batch 1–4 & Part 1–11:** **SELESAI** *(detail historis Part 1–11 diarsipkan lengkap di [daeri-history.md](daeri-history.md))*.
> - **Part 12** (Hero Job System Lv. 5 + Job Roll Roulette, Job-Locked Weapon/Armor, Smart Loot Bias, Active Turn-3 Skills, Job Scroll Shop Item, Gear Class Reforge & Dynamic Hero Job Visuals): **SELESAI**
> - Database saat ini berada di `version: 13`.

> [!IMPORTANT]
> **UI Copy & Typography Rules (Wajib untuk Seluruh Fitur Baru & Refactor):**
> 1. **Lowercase Only:** Seluruh teks UI, label tombol, tab, badge, nama item RPG, snackbar/toast, dialog konfirmasi, dan placeholder wajib menggunakan huruf kecil (`lowercase`).
> 2. **No Emoji + Text & No Checkmark in UI Text:** Dilarang menggabungkan emoji dengan teks dalam satu string (`emoji + text`, misal `'daeri quest ⚔️'`, `'keep key ✨'`, `'backup zip ready 🌸'`) maupun tanda checklist (`✓` / `✅`) agar tampilan bersih dan tidak terasa seperti teks *generative AI*. Emoji **tetap diperbolehkan jika berdiri sendiri (standalone emoji)** sebagai ikon/visual terpisah (misal widget `Text('🏆')` di slot ikon, avatar, atau input catatan user).
> 3. **Daeri Quest Typography:** Seluruh teks di dalam Daeri Quest (termasuk Shop, Forge, Battle, Job Roll, Gear Detail, Raid Key Popup, dan World Book) wajib memakai `DepartureMono` (`PixelText.style`), kecuali wordmark `'daeri'` di AppBar.
>
> **Codebase & Architecture Rules (Wajib untuk Seluruh Fitur Baru & Refactor):**
> 1. **Codebase Harus Selalu Clean:** Nol warning/error dari `flutter analyze` — tidak boleh ada unused imports, unused variables, atau dead code. Pecah widget atau method yang panjang menjadi komponen/helper yang kecil, fokus, dan mudah dibaca.
> 2. **Cek Component yang Sudah Ada Sebelum Bikin Baru:** Sebelum membuat widget atau helper baru, selalu cek terlebih dahulu `lib/core/widgets/` (`DaeriCard`, `DaeriChip`, `DaeriFilterChip`, `DaeriSegmentBar`, `DaeriIconBadge`, `DaeriEmptyState`, `DaeriSectionHeader`, `DaeriFloatingAddButton`, `DaeriSheetHandle`, `showDaeriBottomSheet`, `DaeriToast`, `showDaeriConfirmDialog`, `showDaeriInputDialog`, `PixelBox`, `PixelButton`, `PixelProgressBar`, `MediaAttachmentToolbar`, `MediaAttachmentPreviewList`, dll.) serta `lib/core/utils/` (`time_formatter.dart`, `number_formatter.dart`, `achievement_hooks.dart`, dll.). Hindari duplikasi komponen antar fitur.
> 3. **Jangan Kebanyakan Hard Code:** Dilarang menyebar hex color (`Color(0x...)`), palet warna berulang, format tanggal/mata uang berulang, atau konstanta konfigurasi di dalam file feature/UI. Pusatkan warna di `AppColors` (`lib/core/theme/app_colors.dart`), tipografi di `AppTextStyles`, dan helper format di `lib/core/utils/`.

---

## Part 12 — Hero Job System (Lv. 5), Job Roll, Active Skills & Class Reforge

**Files:** `lib/core/models/rpg_models.dart`, `lib/core/models/codex_models.dart`, `lib/core/widgets/pixel_sprites.dart`, `lib/core/providers/rpg_provider.dart`, `lib/features/quest/job_roll_sheet.dart` *(baru)*, `lib/features/quest/quest_screen.dart`, `lib/features/quest/quest_shop_sheet.dart`, `lib/features/quest/gear_detail_sheet.dart`, `lib/features/quest/fusion_sheet.dart`, `lib/features/quest/boss_battle_sheet.dart`, `lib/features/codex/codex_screen.dart`

### 1. 4 Cozy RPG Jobs (Terbuka di Level 5)
| Job | Role | Passive Class Perk | Active Turn-3 Skill | Senjata & Armor Cocok |
|---|---|---|---|---|
| **`petal blade`** | `swordsman` | `+12% base atk`, `+10% crit dmg` (`1.75×`) | `petal flurry` (`1.45×` dmg, `+25%` crit) | Katana, dagger, scythe, prism blade, robe/mantle/cape/kimono |
| **`starlight mage`** | `caster` | `+15% base atk`, `15%` peluang double spark hit | `starlight burst` (`1.55×` dmg, tembus DEF) | Wand, staff, lantern, scythe, scepter, hoodie/kimono/robe/mantle |
| **`honey guardian`** | `paladin` | `+20% base hp`, `+18% base def`, regen `4% hp`/turn | `honey shield` (serang + heal `10% hp` + `-40%` boss dmg) | Mace, parasol, lantern, cardigan/vest/cloak/nebula mantle |
| **`clover ranger`** | `ranger` | `+8% crit chance`, `+10% shards & gear drop` | `lucky volley` (`1.40×` dmg, guaranteed crit) | Bow, dagger, parasol, prism blade, cloak/cape/hoodie/mantle |

### 2. Kompatibilitas Gear & Smart Loot
1. **Before Level 5 (`novice`):** Semua gear bebas dipakai.
2. **After Level 5 (Job Active):**
   - **`weapon` & `armor`** bersifat **job-restricted** (`allowedJobs` per template; 1–3 job relevan agar set bonus tetap fleksibel).
   - **`charm` & `companion`** bersifat **universal (`all jobs`)**.
   - **Equip & Auto-Equip Enforcement:** Gear off-class tidak dapat dipakai (`equipGear` menolak dengan pesan jelas; `autoEquipBest` hanya memilih gear yang kompatibel).
   - **Smart Loot Bias (`65%`):** Drop dari task, dungeon, raid, dan shop crate memiliki bias `65%` untuk memilih gear yang sesuai job aktif, dan `35%` sisanya dari pool umum (berguna untuk Codex, Forge Fuse, atau Class Reforge).
   - **Transisi Awakening Lv. 5:** Saat pertama kali roll job di Lv. 5, gear terpasang yang tidak cocok otomatis di-unequip aman ke bag dan player menerima **1 Rare Starter Weapon gratis** sesuai job hasil roll.

### 3. Job Roll Roulette, Free Reroll & `job scroll`
- **`JobRollSheet` (`DepartureMono`):** Modal animasi pixel roulette untuk roll job perdana gratis di Lv. 5, plus **1× free reroll** jika ingin mencoba job lain (dijamin berbeda dari job saat ini).
- **`job awakening scroll` (`120 shards` di Star Shard Shop):** Item baru untuk me-roll ulang ke job lain kapan saja setelah Lv. 5 (dijamin job berbeda; masuk katalog World Book `items`).
- **Dynamic Hero Pixel Visual:** `DynamicHeroPixelSprite` menampilkan aksesoris khas job (pita sakura, topi penyihir mini, emblem madu, atau daun clover) di Hero Header dan `BossBattleSheet`.

### 4. Gear Class Reforge (Tab `forge`)
- Section **Reforge Class** di `ForgeLabPanel`: mengubah weapon/armor off-class (tidak sedang terpasang) menjadi gear setara untuk job aktif dengan mempertahankan `rarity`, `level`, dan `rating` (biaya: `1 star prism + 45 star shards`).

---

## Catatan Arsitektur — Custom Emoji Font (Tanpa Mengganti Nunito)

Di Flutter, memasang custom emoji font **tidak akan mengganti atau merusak font `Nunito` (maupun `DepartureMono`)**:
- Flutter mendukung **`fontFamily`** + **`fontFamilyFallback`** secara terpisah:
  ```dart
  fontFamily: 'Nunito',
  fontFamilyFallback: const ['DaeriEmoji'],
  ```
- Untuk huruf biasa (`a–z`, `0–9`, tanda baca), Flutter selalu memakai **`Nunito`** lebih dulu. Hanya ketika karakter tersebut berupa emoji (yang tidak ada glyph-nya di `Nunito`), Flutter otomatis jatuh ke **`DaeriEmoji.ttf`**.
- Pastikan file `.ttf` custom emoji hanya berisi glyph emoji (mis. Apple/Twemoji/Tossface/custom `nanoemoji` `.ttf` tanpa huruf Latin), lalu daftarkan di `pubspec.yaml` dan pasang di `fontFamilyFallback` pada `AppTheme`, `AppTextStyles`, dan `PixelText`.

---

## Verification Plan (Part 12)

1. **Static Analysis & Tests:**
   - `flutter analyze` → **0 warnings / 0 errors**.
   - `flutter test` → unit & widget tests di `test/part12_hero_job_system_test.dart`:
     - Lv. < 5 `novice` bebas equip semua gear; job tidak bisa di-roll sebelum Lv. 5.
     - Lv. 5 Awakening Roll: memilih 1 dari 4 job, meng-unequip gear off-class secara aman, memberi 1 Rare starter weapon sesuai job.
     - Job-locked `equipGear` & `autoEquipBest` (weapon/armor dibatasi job, charm/companion universal).
     - Passive class stats (`petalBlade`, `starlightMage`, `honeyGuardian`, `cloverRanger`) & Active Turn-3 Skills di `fightBoss`.
     - Free reroll (1×, guaranteed different job) + `jobScroll` shop purchase (`120 shards`) & penggunaan scroll.
     - Smart loot bias (`65%`) & Gear Class Reforge di `ForgeLabPanel` (`1 prism + 45 shards`, mempertahankan rarity/level/rating).
     - UI widget test `QuestScreen` badge job + `JobRollSheet` + `QuestShopSheet` (`job awakening scroll`) seluruhnya memakai `DepartureMono`.
