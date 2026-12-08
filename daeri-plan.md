# Daeri — Implementation Plan

> [!NOTE]
> **Status Terkini:**
> - **Phase 2, Batch 1–4 & Part 1–15 + Custom Emoji Fallback (`DaeriEmoji.ttf`):** **SELESAI** *(seluruh detail historis Part 1–15 sudah diarsipkan rapi di [daeri-history.md](daeri-history.md))*.
> - **Part 16** (Quest Long-Press Encounter Detail Sheet & Pixel Hero Status Breakdown Redesign): **SELESAI**.
> - Database saat ini berada di `version: 15`.

> [!IMPORTANT]
> **UI Copy & Typography Rules (Wajib untuk Seluruh Fitur Baru & Refactor):**
> 1. **Lowercase Only:** Seluruh teks UI, label tombol, tab, badge, nama item RPG, snackbar/toast, dialog konfirmasi, dan placeholder wajib menggunakan huruf kecil (`lowercase`).
> 2. **No Emoji + Text & No Checkmark in UI Text:** Dilarang menggabungkan emoji dengan teks dalam satu string (`emoji + text`, misal `'daeri quest ⚔️'`, `'keep key ✨'`, `'backup zip ready 🌸'`) maupun tanda checklist (`✓` / `✅`) agar tampilan bersih dan tidak terasa seperti teks *generative AI*. Emoji **tetap diperbolehkan jika berdiri sendiri (standalone emoji)** sebagai ikon/visual terpisah (misal widget `Text('🏆')` di slot ikon, avatar, atau input catatan user).
> 3. **Daeri Quest Typography:** Seluruh teks di dalam Daeri Quest (termasuk Shop, Forge, Battle, Job Roll, Gear Detail, Raid Key Popup, Hero Status Breakdown, Encounter Detail, dan World Book) wajib memakai `DepartureMono` (`PixelText.style`), kecuali wordmark `'daeri'` di AppBar.
> 4. **Emoji Fallback:** Seluruh gaya teks (`AppTheme`, `AppTextStyles`, `PixelText`) mempertahankan `fontFamilyFallback: const ['DaeriEmoji']` agar emoji tetap merender `DaeriEmoji.ttf` tanpa menimpa `Nunito` atau `DepartureMono`.
>
> **Codebase & Architecture Rules (Wajib untuk Seluruh Fitur Baru & Refactor):**
> 1. **Codebase Harus Selalu Clean:** Nol warning/error dari `flutter analyze` — tidak boleh ada unused imports, unused variables, atau dead code. Pecah widget atau method yang panjang menjadi komponen/helper yang kecil, fokus, dan mudah dibaca.
> 2. **Cek Component yang Sudah Ada Sebelum Bikin Baru:** Sebelum membuat widget atau helper baru, selalu cek terlebih dahulu `lib/core/widgets/` (`DaeriCard`, `DaeriChip`, `DaeriFilterChip`, `DaeriSegmentBar`, `DaeriIconBadge`, `DaeriEmptyState`, `DaeriSectionHeader`, `DaeriFloatingAddButton`, `DaeriSheetHandle`, `showDaeriBottomSheet`, `DaeriToast`, `showDaeriConfirmDialog`, `showDaeriInputDialog`, `PixelBox`, `PixelButton`, `PixelProgressBar`, `PixelSprite`, `DynamicHeroPixelSprite`, `MediaAttachmentToolbar`, `MediaAttachmentPreviewList`, dll.) serta `lib/core/utils/` (`time_formatter.dart`, `number_formatter.dart`, `achievement_hooks.dart`, dll.). Hindari duplikasi komponen antar fitur.
> 3. **Jangan Kebanyakan Hard Code:** Dilarang menyebar hex color (`Color(0x...)`), palet warna berulang, format tanggal/mata uang berulang, atau konstanta konfigurasi di dalam file feature/UI. Pusatkan warna di `AppColors` (`lib/core/theme/app_colors.dart`), tipografi di `AppTextStyles`, dan helper format di `lib/core/utils/`.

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
