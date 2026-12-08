# Daeri — Implementation Plan

> [!NOTE]
> **Status Terkini:**
> - **Phase 2, Batch 1–4 & Part 1–13 + Custom Emoji Fallback (`DaeriEmoji.ttf`):** **SELESAI** *(seluruh detail historis Part 1–13 sudah diarsipkan rapi di [daeri-history.md](daeri-history.md))*.
> - **Part 14** (Companion Expeditions, Multi-Tier Job Awakening Lv. 30/60/99, Cozy Flower Bouquet, Savings Jar, Night Wind-Down & Daet Scrapbook Albums): **SELESAI**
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
