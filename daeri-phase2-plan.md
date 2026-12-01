# 🌸 Daeri — Phase 2 Implementation Plan (Updated)

> [!NOTE]
> Rencana ini diperbarui berdasarkan kondisi codebase saat ini, mencakup **11 perbaikan bug/UX**, **4 fitur baru**, serta arsitektur navigasi & skema database yang direkomendasikan.

> [!IMPORTANT]
> **UI Copy & Typography Rule:** Seluruh teks UI, label tombol, tab, snackbar/toast, dialog konfirmasi, dan placeholder **wajib menggunakan huruf kecil (`lowercase`)** agar konsisten dengan gaya kawaii/minimalis Daeri.

---

## Part 1 — Bug Fixes & UX Polish

### 1. Edit Profile — Perbaiki Layout Foto di Bagian Atas
**File:** `lib/features/profile/edit_profile_screen.dart`
- **Masalah:** Saat `hasPhoto == true`, tombol `Change Photo`, `crop`, dan `remove` berada dalam satu `Wrap` di sebelah avatar `72×72` sehingga terkesan berantakan saat membungkus ke baris baru.
- **Solusi:**
  - Gunakan layout vertikal yang rapi di samping avatar (atau centered avatar header di atas):
    - Baris 1: Tombol utama `Change Photo` (atau `Upload Photo` jika belum ada foto).
    - Baris 2 (hanya jika `hasPhoto`): `Row` berisi 2 chip/outlined button sejajar — `Crop` (icon `CupertinoIcons.crop`) dan `Remove` (warna soft coral/danger, icon `CupertinoIcons.trash`).

### 2. Profile Photo Cropper — Fix Batas Crop (Hilangkan Area Hitam)
**File:** `lib/core/widgets/profile_photo_cropper.dart`
- **Masalah:** `InteractiveViewer` memakai `minScale: 0.8` dan `boundaryMargin: EdgeInsets.all(cropSize * 0.5)` di dalam `Container(color: Colors.black)`, sehingga saat user zoom out atau geser sampai mentok, area hitam ikut terlihat dan tersimpan.
- **Solusi:**
  - Set `minScale: 1.0` (tidak bisa lebih kecil dari kotak crop `cropSize × cropSize`).
  - Set `boundaryMargin: EdgeInsets.zero` agar pan berhenti tepat di tepi gambar ("mentok yaudah mentok").
  - Pastikan ukuran child `SizedBox(width: imgW, height: imgH)` selalu `>= cropSize` di kedua sumbu (`BoxFit.cover`).
  - Gunakan `ClipRect` / `ClipRRect` ketat pada area `cropSize × cropSize` tanpa background hitam yang terekspos.

### 3. Top Notification Snackbar (Global Toast)
**File baru:** `lib/core/widgets/daeri_toast.dart` (export di `widgets.dart`)
- **Kebutuhan:** Notifikasi snackbar di **atas layar** (aman dari `SafeArea` / notch) dengan gaya pastel Daeri.
- **Solusi:**
  - Buat helper `DaeriToast.show(context, message: ..., type: ToastType.success | error | info)` menggunakan `OverlayEntry` + animasi slide-down & fade-out (auto-dismiss 2.5 detik).
  - Pasang di aksi-aksi utama:
    - Berhasil kirim daet / reply (`compose_screen.dart`, `daet_detail_screen.dart`)
    - Berhasil hapus daet / reply (`home_screen.dart`, `daet_detail_screen.dart`)
    - Berhasil perbarui profil (`edit_profile_screen.dart`)
    - Berhasil simpan foto ke galeri (`fullscreen_image_viewer.dart`, `compose_screen.dart`)

### 4. Confirmation Dialog saat Delete Photo & Delete Daet
**Files:** `lib/features/profile/edit_profile_screen.dart`, `lib/core/widgets/tweet_card.dart`, `lib/features/home/home_screen.dart`, `lib/features/home/daet_detail_screen.dart`
- **Masalah:** Tombol `remove` di Edit Profile langsung menghapus `_photoPath` tanpa konfirmasi; hapus daet/reply juga perlu konfirmasi konsisten.
- **Solusi:**
  - Buat helper dialog konfirmasi reusable (mis. `showConfirmDialog(...)` bergaya pastel/Cupertino) untuk:
    - Hapus foto profil (`Remove profile photo?`)
    - Hapus daet (`Delete this daet?`) & hapus reply (`Delete this reply?`)

### 5. Hold Photo to Save (Tanpa Icon Save)
**File:** `lib/core/widgets/fullscreen_image_viewer.dart`
- **Kebutuhan:** Saat melihat foto fullscreen, tekan-tahan (`onLongPress`) foto akan menyimpan gambar ke galeri HP tanpa menambahkan tombol/icon save di UI.
- **Solusi:**
  - Tambahkan `onLongPress` pada `GestureDetector` di `FullscreenImageViewer`.
  - Berikan haptic feedback (`HapticFeedback.mediumImpact()`), lalu simpan file gambar ke galeri menggunakan package `gal` (mendukung Android/iOS modern tanpa ribet permission storage lama).
  - Tampilkan `DaeriToast.show(context, message: 'Photo saved to gallery')` di bagian atas.

### 6. Perbaiki Animasi Navigasi & Bug Swipe di Halaman Media
**Files:** `lib/core/router.dart`, `lib/features/media/media_screen.dart`
- **Akar Masalah:**
  1. Di `AppShell` (`router.dart`), `PageView` memanggil `context.go()` di `onPageChanged`, lalu `addPostFrameCallback` memanggil `_pageCtrl.jumpToPage(currentIdx)` — ini bertabrakan dengan `animateToPage` sehingga animasi pindah halaman terasa patah/kaku.
  2. Di `MediaScreen` (`AnimeScreen`), `TabBarView` internal (`screens` / `reads`) menangkap gesture swipe horizontal lebih dulu daripada `AppShell`'s `PageView`, sehingga swipe ke kanan dari `screens` malah pindah ke tab `reads`, bukan ke `Profile`.
- **Solusi:**
  - **Halaman Media (`media_screen.dart`) & Health (`health_screen.dart`):** Ganti `TabBarView` yang bisa di-swipe menjadi `AnimatedSwitcher` / `IndexedStack` (navigasi sub-tab cukup lewat tap pill `screens | reads`, tanpa horizontal swipe internal) agar swipe horizontal selalu mulus berpindah antar halaman utama (`Home ↔ Health ↔ Media ↔ Profile`).
  - **AppShell (`router.dart`):** Gunakan `bool _isAnimatingTab` guard agar `onPageChanged` tidak memicu `jumpToPage` balik saat sedang animasi tap bottom nav, atau gunakan `IndexedStack` / `PageView` dengan `ClampingScrollPhysics` + `PageController` yang sinkron tanpa double-rebuild.
  - **Sub-routes (`compose`, `tweet/:id`, `profile/edit`, `media/detail`):** Gunakan `CustomTransitionPage` dengan animasi slide + fade yang halus (`Curves.easeOutCubic`, 260ms).

### 7. Auto-Save Foto dari Camera ke Galeri HP
**File:** `lib/features/compose/compose_screen.dart`
- **Masalah:** `_takePhoto()` mengambil foto lewat `ImagePicker().pickImage(source: ImageSource.camera)` yang hanya tersimpan di cache/temp aplikasi.
- **Solusi:**
  - Simpan flag sumber foto (atau list `_cameraPhotoPaths`) saat user mengambil foto dari kamera.
  - Saat daet berhasil diposting (atau langsung setelah foto diambil dari kamera), panggil `Gal.putImage(path, album: 'Daeri')` agar otomatis tersimpan ke galeri HP pengguna.

### 8. Voice Note (VN) di Compose Daet
**Files:** `lib/features/compose/compose_screen.dart`, `lib/core/models/models.dart`, `lib/core/database/database_helper.dart`, `lib/core/widgets/tweet_card.dart`, `lib/features/home/daet_detail_screen.dart`
- **UI Compose:**
  - Tambahkan tombol **icon-only** microphone (`CupertinoIcons.mic`) di sebelah tombol Camera dan Photo.
  - Saat tap: tampilkan bar/sheet rekaman inline (timer durasi, indikator gelombang/rekam, tombol Cancel & Stop/Attach).
  - Preview VN sebelum post: pill audio player dengan tombol play/pause, durasi (`0:14`), dan tombol hapus (`×`).
- **Tampilan di Feed (`TweetCard` & `DaetDetailScreen`):**
  - Card/pill audio player ringkas dengan tombol play/pause, progress bar, dan durasi.
- **DB:** Tambah kolom `voice_note_path TEXT` dan `voice_note_duration_ms INTEGER` di tabel `entries`.

### 9. Bug Timestamp Replies Tidak Relatif (`5m`, `6m`, dll.)
**Files:** `lib/core/utils/time_formatter.dart` (baru), `lib/core/widgets/tweet_card.dart`, `lib/features/home/daet_detail_screen.dart`
- **Akar Masalah:** `TweetCard` memakai `_formatTime()` (`Just now`, `5m`, `2h`, `3d`, `MMM d`), sedangkan `daet_detail_screen.dart` baris 460 memformat reply dengan `DateFormat('MMM d, HH:mm').format(reply.createdAt)` sehingga selalu tampil tanggal penuh.
- **Solusi:**
  - Ekstrak fungsi `formatRelativeTime(DateTime dt)` ke helper bersama (`core/utils/time_formatter.dart`).
  - Gunakan `formatRelativeTime(reply.createdAt)` di `daet_detail_screen.dart` agar format waktu replies sama persis dengan daets.

### 10. Pull-to-Refresh untuk Update Timestamp
**Files:** `lib/features/home/home_screen.dart`, `lib/features/home/daet_detail_screen.dart`
- **Solusi:**
  - Bungkus daftar daet di `HomeScreen` dan daftar reply di `DaetDetailScreen` dengan `RefreshIndicator` (warna `AppColors.dustyRose`, `physics: const AlwaysScrollableScrollPhysics()`).
  - Saat ditarik dari atas ke bawah: panggil `journal.loadEntries()` + `setState(() {})` agar seluruh timestamp relatif (`5m` → `6m`) langsung ter-update.

### 11. Perbaiki Kalender Habit yang Aneh / Tidak Sejajar
**File:** `lib/features/habits/habits_screen.dart` (`_HabitCalendarSheet`)
- **Akar Masalah:** Grid 35 hari dibuat dari `today.subtract(Duration(days: 34))` langsung dimasukkan ke `GridView` 7 kolom tanpa menyelaraskan hari pertama ke kolom Senin (`M T W T F S S`), sehingga label hari di atas tidak cocok dengan tanggal di bawahnya. Selain itu, perbandingan `isFuture` memakai `d.isAfter(today)` yang menyertakan jam/menit.
- **Solusi:**
  - Hitung tanggal mulai yang sejajar dengan **Senin** (`weekday == DateTime.monday`):
    - Tampilkan 5 minggu penuh (Senin minggu ke-4 lalu hingga Minggu minggu ini, atau bulan berjalan dengan padding sel kosong di awal sebelum tanggal 1).
  - Normalisasi `todayDate = DateTime(now.year, now.month, now.day)` untuk pengecekan `isToday` dan `isFuture` agar akurat.

---

## Part 2 — Fitur Baru & Arsitektur Navigasi

### Arsitektur Navigasi yang Direkomendasikan (Health Hub + Plant)
Agar tetap bersih (4 tab utama di Bottom Navigation Bar tidak sesak) dan selaras dengan gaya `MediaScreen`:

```
Bottom Navigation Bar (4 Tab):
├── 1. Home      (/)         → Feed Daets + Compose + Replies
├── 2. Health    (/health)   → Hub Kesehatan & Produktivitas (Segmented Pill 3-in-1)
│      ├── [to-do]           → To-Do List harian & prioritas
│      ├── [habits]          → Habit Tracker (yang sudah ada + kalender fix)
│      └── [cycle]           → Cycle Tracker (tabel cycle_logs sudah ada di DB!)
├── 3. Media     (/media)    → Screens | Reads (tap pill, no inner swipe conflict)
└── 4. Profile   (/profile)  → Profil + Card Tanaman & Streak 🪴
       └── tap card tanaman  → /plant (PlantScreen — Siram Tanaman & Streak Detail)
```

> [!TIP]
> **Kenapa To-Do, Habits, dan Cycle digabung di `HealthScreen` dengan Segmented Pill?**
> - **Konsisten:** Memakai komponen pill toggle yang sama persis dengan `MediaScreen` (`screens | reads`) dan `HomeScreen` (`all | saved`).
> - **Anti-konflik swipe:** Pergantian antar `to-do`, `habits`, dan `cycle` dilakukan lewat tap pill + `AnimatedSwitcher` (bukan `TabBarView` swipeable), sehingga swipe horizontal `AppShell` antar 4 halaman utama tetap lancar.
> - **Ringkas:** Bottom bar tetap 4 item (`home · health · media · profile`) tanpa terasa penuh.

---

### Fitur 1: To-Do List (di dalam `HealthScreen` → tab `to-do`)
- **DB Table baru `todos`:**
  - `id TEXT PRIMARY KEY`, `title TEXT`, `notes TEXT`, `is_done INTEGER`, `priority INTEGER` (0=normal, 1=penting), `due_date TEXT` (opsional), `created_at TEXT`, `completed_at TEXT`.
- **Provider baru:** `TodoProvider` (load, add, toggle, edit, delete, filter pending/completed).
- **UI:**
  - Summary chip kecil di atas: jumlah task tersisa hari ini.
  - Quick-add input bar atau FAB `+` untuk tambah to-do cepat (judul, optional due date, priority toggle).
  - Card checklist animasi coret + section collapsible `Completed` di bawah.
  - Swipe-to-delete atau menu hapus dengan konfirmasi + `DaeriToast`.

### Fitur 2: Cycle Tracker (di dalam `HealthScreen` → tab `cycle`)
*Tabel `cycle_logs` sudah tersedia di `database_helper.dart`!*
- **Provider baru:** `CycleProvider` (load logs, log period start/end, symptoms, flow intensity, hitung rata-rata panjang siklus & durasi haid, prediksi fase hari ini).
- **UI Dashboard:**
  - **Status Card Hari Ini:** Fase saat ini (`Menstruasi / Folikuler / Ovulasi / Luteal`), hari ke-N siklus, dan estimasi haid berikutnya.
  - **Kalender Bulanan (Mon–Sun sejajar):** Color-coded per fase (merah lembut = haid, pink = PMS, kuning hangat = ovulasi).
  - **Tombol Log Period / Symptoms (Bottom Sheet):** Pilih tanggal, flow (`Light / Medium / Heavy / Spotting`), multi-select symptoms (`Kram`, `Lelah`, `Mood swing`, `Mual`, `Bloating`, `Craving`), dan catatan.
  - **Statistik Singkat:** Rata-rata panjang siklus & rata-rata durasi haid.

### Fitur 3: Add Lagu di Compose Daet
**Files:** `lib/features/compose/compose_screen.dart`, `lib/core/models/models.dart`, `lib/core/database/database_helper.dart`, `lib/core/widgets/tweet_card.dart`, `lib/features/home/daet_detail_screen.dart`
- **Toolbar Compose:**
  - Deretan tombol media di compose: **Camera** (icon) · **Photo** (icon/pill) · **VN** (icon) · **Song** (icon `CupertinoIcons.music_note_2`) · **Markdown**.
- **Song Picker Bottom Sheet:**
  - Search lagu via **iTunes Search API** (`https://itunes.apple.com/search?term=...&entity=song&limit=15`) menggunakan `dio` (sudah terpasang, gratis, tanpa API key) — mendapat judul lagu, artis, artwork URL, dan 30s preview URL.
  - Opsi input manual (judul + artis) jika sedang offline.
- **Tampilan di Daet (`TweetCard` & `DaetDetailScreen`):**
  - Mini music card di bawah teks/foto daet: thumbnail album art + judul lagu + nama artis + tombol play/pause 30s preview (jika ada preview URL).
- **DB:** Tambah kolom `song_title TEXT`, `song_artist TEXT`, `song_artwork_url TEXT`, `song_preview_url TEXT` di tabel `entries`.

### Fitur 4: Streak & Siram Tanaman 🪴 (Card di Profile → `PlantScreen`)
- **Lokasi:**
  - **Card di `ProfileScreen`:** Menampilkan ilustrasi/status tanaman saat ini (`Seedling → Sprout → Growing → Blooming → Thriving`), status sudah disiram hari ini atau belum, dan streak aktif. Tap card → navigasi ke `/plant`.
  - **Halaman `PlantScreen` (`lib/features/plant/plant_screen.dart`):**
    - Visual tanaman interaktif (ilustrasi custom/SVG/animasi) sesuai level pertumbuhan.
    - Tombol **Siram Tanaman 💧** (aktif jika hari ini user sudah melakukan aktivitas: tulis daet, selesaikan habit, atau selesaikan to-do — atau tombol siram harian dengan cooldown 1x/hari).
    - **Streak Dashboard:** Daeri Writing Streak, Habit Streak, Best Streak, dan indikator layu jika tidak disiram 2 hari berturut-turut (bisa pulih saat disiram lagi).
- **Penyimpanan State:** Tabel `settings` atau `SharedPreferences` (`plant_stage`, `plant_water_points`, `last_watered_date`, `plant_streak`, `plant_best_streak`).

---

## Part 3 — Perubahan DB Schema & Dependencies

### Database (`database_helper.dart` — naikkan `version` + `onUpgrade`)
1. **`entries` (ALTER TABLE):**
   - `voice_note_path TEXT`
   - `voice_note_duration_ms INTEGER`
   - `song_title TEXT`
   - `song_artist TEXT`
   - `song_artwork_url TEXT`
   - `song_preview_url TEXT`
2. **`todos` (CREATE TABLE):**
   - `id TEXT PRIMARY KEY, title TEXT NOT NULL, notes TEXT, is_done INTEGER DEFAULT 0, priority INTEGER DEFAULT 0, due_date TEXT, created_at TEXT NOT NULL, completed_at TEXT`
3. **`cycle_logs`:** Sudah ada di DB — pastikan kolom sesuai kebutuhan `CycleProvider` (flow, symptoms, notes, start_date, end_date).

### Packages Baru (`pubspec.yaml`)
```yaml
dependencies:
  gal: ^2.3.0           # Save foto ke galeri HP (hold-to-save & auto-save camera)
  record: ^5.2.0        # Rekam Voice Note
  just_audio: ^0.9.46   # Play Voice Note & 30s Song preview
```

---

## Part 4 — Urutan Pengerjaan yang Direkomendasikan

```mermaid
flowchart TD
    A["Batch 1 — Quick Bug Fixes & UX\n(Edit profile layout, cropper bounds,\ntop toast, delete confirm, reply time, pull-to-refresh)"] --> B["Batch 2 — Navigasi & Media Polish\n(Fix AppShell swipe/animasi, Media tab no-swipe,\nhold-to-save & camera auto-save)"]
    B --> C["Batch 3 — Health Hub\n(Rename /habits → /health, fix kalender habit,\ntambah To-Do List & Cycle Tracker)"]
    C --> D["Batch 4 — Compose Rich Media\n(Voice Note + Add Lagu via iTunes API)"]
    D --> E["Batch 5 — Gamifikasi\n(Card Tanaman & Streak di Profile → PlantScreen)"]
```

1. **Batch 1 (Tanpa ubah DB/package):** Bug #1, #2, #3, #4, #9, #10, #11.
2. **Batch 2 (Tambah `gal` + fix router):** Bug #5, #6, #7.
3. **Batch 3 (Health Hub):** Navigasi `/health` (`to-do | habits | cycle`), `TodoProvider`, `CycleProvider`.
4. **Batch 4 (Compose Rich Media):** Tambah `record` & `just_audio`, update schema `entries`, fitur VN (#8) & Song (Fitur #3).
5. **Batch 5 (Gamifikasi):** Card tanaman di `ProfileScreen` + `PlantScreen` (Fitur #4).
