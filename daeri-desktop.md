# Daeri — Windows Desktop Port & Google Drive Auto-Sync Plan

> [!NOTE]
> Dokumen ini adalah rencana implementasi terpisah untuk porting **Daeri** ke **Windows Desktop** (berbagi 1 codebase Flutter dengan Android) sekaligus menambahkan **Auto-Sync Android ↔ Windows** melalui **Google Drive (`appDataFolder`)**.
>
> Seluruh fitur, UI copy, dan kode baru pada rencana ini **wajib** mematuhi aturan di [daeri-plan.md](daeri-plan.md):
> - **Lowercase Only** untuk seluruh teks UI, label tombol, dialog, toast, dan placeholder.
> - **No Emoji + Text & No Checkmark** (`✓` / `✅`) di dalam string UI.
> - **Clean Codebase:** nol warning/error pada `flutter analyze` dan `flutter test`, hindari hardcode warna/tipografi, dan gunakan ulang komponen dari `lib/core/widgets/` serta `lib/core/utils/`.

---

## 1. Ringkasan Strategi & Keputusan Arsitektur

| Aspek | Keputusan | Alasan |
| --- | --- | --- |
| **Target Platform** | **Flutter Windows Desktop** (1 codebase dengan Android) | Codebase Daeri (~57k LOC, 96 file) 100% *local-first* dengan SQLite v20 & 27 file `dart:io`. Windows dapat memakai ulang hampir seluruh logika tanpa rewrite besar. |
| **Mekanisme Sync** | **Google Drive API (`appDataFolder`)** | Gratis (memakai kuota Drive pribadi), tidak perlu bayar/kelola server, folder tersembunyi dari My Drive, dan Android ↔ Windows tidak perlu nyala bersamaan. |
| **Model Sync (Tahap 1)** | **Smart Snapshot + Incremental Media Sync** | Mengirim `daeri.db` (gzip) + `prefs` (kecil) + hanya file media baru berbasis hash SHA-256. Paling stabil untuk 24 tabel SQLite + state `SharedPreferences` (RPG/Plant/Rollcall). |
| **Kualitas Foto** | **Original lokal (tanpa kompres ulang)** | Foto di Daeri sudah dikompres ringan saat dipilih (`imageQuality: 85–86`). Opsional batasi `maxWidth: 2048` saat pick agar tajam di monitor sekaligus hemat ruang. |
| **Kualitas Voice Note** | **Original** | Format `.m4a` (AAC) sudah sangat kecil (~0.5–1 MB/menit). |
| **Kualitas Video** | **Configurable (`balanced` default vs `original`)** | `pickVideo` mengambil file mentah kamera (bisa 80–200 MB). Default `balanced` kompres ringan 720p/1080p H.264 sebelum upload; mode `original` untuk arsip lossless. |
| **Hemat Kuota Internet** | **`media via wi-fi only` (default ON) + `on-demand video`** | DB & prefs tetap auto-sync instan lewat seluler; antrean upload/download foto & video menunggu Wi-Fi; video di device tujuan di-download saat diputar. |

---

## 2. Prasyarat Environment (Setup Awal)

### A. Build Environment Windows (Dev Machine)
1. **Visual Studio 2022** dengan workload **Desktop development with C++** (termasuk MSVC & Windows 10/11 SDK).
2. Aktifkan target Windows di Flutter:
   ```powershell
   flutter config --enable-windows-desktop
   flutter doctor -v
   ```

### B. Google Cloud Console (Dibutuhkan Mulai Phase 4)
1. Buat project baru di Google Cloud Console (misal `daeri-sync`).
2. Aktifkan **Google Drive API**.
3. Konfigurasi **OAuth Consent Screen**:
   - Mode *Testing* (tambahkan email pribadi ke *Test Users* — tidak perlu verifikasi publik Google untuk pemakaian pribadi).
   - Scope tunggal: `https://www.googleapis.com/auth/drive.appdata`.
4. Buat **2 OAuth 2.0 Client ID**:
   - **Android Client:** isi package name Android Daeri + SHA-1 keystore (debug & release).
   - **Desktop App Client (Windows):** gunakan OAuth Authorization Code + PKCE dengan loopback redirect `http://127.0.0.1:<port>`.

---

## 3. Audit Plugin & Peta Adaptasi Windows

Berikut seluruh dependensi native di `pubspec.yaml` yang memengaruhi build/runtime Windows:

| Plugin Saat Ini | File Terdampak | Status di Windows | Rencana Penyesuaian |
| --- | --- | --- | --- |
| `sqflite` | `database_helper.dart`, `backup_service.dart`, 6 provider | Tidak jalan langsung | Tambah `sqflite_common_ffi`, inisialisasi `databaseFactoryFfi` di `main.dart` khusus desktop. |
| `just_audio` | `song_picker_sheet.dart`, `song_attachment_card.dart`, `mixtape_screen.dart`, `voice_note_player.dart` | Butuh platform plugin | Tambah `just_audio_windows` (atau evaluasi migrasi ke `media_kit` bila butuh backend audio+video tunggal). |
| `video_player` | `video_attachment_player.dart` | Tidak support Windows bawaan | Tambah `video_player_win` atau `fvp` (FFmpeg-backed, kompatibel dengan API `VideoPlayerController` yang sudah ada). |
| `record` | `media_attachment_composer.dart` | Support Windows | Verifikasi fallback jika PC tidak memiliki mikrofon. |
| `gal` | `fullscreen_image_viewer.dart`, `video_attachment_player.dart`, `card_capture_helper.dart`, `rollcall_editor_sheet.dart`, `media_attachment_composer.dart` | Mobile-only | Bungkus di `PlatformFileHelper`: Android tetap `Gal`, Windows gunakan `FilePicker.platform.saveFile` / simpan ke `Pictures\daeri`. |
| `share_plus` | `card_capture_helper.dart`, `backup_service.dart`, `expense_screen.dart`, `daeri_digest_sheet.dart` | Terbatas di Windows | Di Windows sediakan aksi simpan file / copy clipboard / buka lokasi file di Explorer. |
| `image_picker` | `media_attachment_composer.dart`, `rollcall_editor_sheet.dart`, `photobooth_strip_sheet.dart`, `daet_albums_screen.dart`, `add_media_review_screen.dart`, `edit_profile_screen.dart` | Galeri jalan (`file_selector`), kamera tidak | Sembunyikan tombol opsi *camera* di desktop, gunakan picker file lokal untuk foto/video. |
| `shorebird_code_push` | `update_checker.dart` | Mobile-only | Guard `if (Platform.isAndroid)` untuk OTA patch & APK installer; Windows cek rilis `.zip`/`.exe` di GitHub Releases. |
| `permission_handler` & `open_file` | `update_checker.dart` | `permission_handler` mobile-only | Guard mobile-only untuk request izin install APK; di Windows gunakan `Process.run('explorer', ...)` atau `open_file`. |
| `flutter_local_notifications` | `notification_service.dart` | v18 belum support Windows | Guard Windows pada Phase 1 agar tidak crash; implementasi toast Windows di Phase 2 (`local_notifier` atau upgrade `flutter_local_notifications` v19+). |
| `local_auth` | `app_lock_screen.dart` | Support Windows Hello | Verifikasi fallback jika perangkat Windows tidak punya Windows Hello agar selalu mulus ke PIN lock + input keyboard fisik. |

---

## 4. Roadmap Implementasi Bertahap

### Phase 1 — Bootstrap Windows & Platform Abstraction *(MVP Berjalan)*
**Target:** Daeri bisa di-build dan dijalankan di Windows dengan seluruh fitur inti berfungsi dan backup `.zip` Android bisa langsung di-restore.

- [x] **1.1 Generate Scaffold Windows & Window Manager**
  - Jalankan `flutter create --platforms=windows .` untuk membuat folder `windows/`.
  - Generate `windows/runner/resources/app_icon.ico` dari `assets/images/app_icon.png` dan set judul window `daeri`.
  - Tambah paket `window_manager`: atur ukuran awal nyaman (misal `1120x780`), ukuran minimum (`460x640`), dan simpan ukuran/posisi window terakhir di `SharedPreferences`.
- [x] **1.2 SQLite Desktop (`sqflite_common_ffi`)**
  - Tambah `sqflite_common_ffi` di `pubspec.yaml`.
  - Buat helper inisialisasi DB (`lib/core/database/db_platform_init.dart`): pada Windows jalankan `sqfliteFfiInit()` dan set `databaseFactory = databaseFactoryFfi`.
  - Pastikan path `daeri.db` di Windows disimpan di lokasi persisten yang aman (`getApplicationSupportDirectory()` → `%APPDATA%\daeri\daeri.db`), bukan relatif terhadap folder executable.
- [x] **1.3 Abstraksi Aksi File & Media (`lib/core/utils/platform_helper.dart`)**
  - Buat helper terpusat:
    - `isDesktop` / `isWindows` / `isMobile`
    - `saveImageToDevice(String path, {String? suggestedName})`
    - `saveVideoToDevice(String path, {String? suggestedName})`
    - `shareOrExportFile(String path, {String? text})`
    - `revealInFileManager(String path)`
  - Ganti seluruh pemanggilan langsung `Gal.*` dan `SharePlus` (8 file terdampak) agar memakai `PlatformHelper`.
  - Sembunyikan opsi *take photo / record video from camera* pada `media_attachment_composer.dart`, `rollcall_editor_sheet.dart`, dan `edit_profile_screen.dart` ketika `PlatformHelper.isDesktop`.
- [x] **1.4 Platform Guards Fitur Mobile-Only**
  - `lib/main.dart`: jalankan `SystemChrome.setPreferredOrientations` hanya di mobile (`!PlatformHelper.isDesktop`).
  - `lib/core/utils/update_checker.dart`: nonaktifkan `_checkOtaPatch` dan alur download `.apk` di Windows; tambahkan branch cek aset Windows (`windows-x64.zip` / `.exe`) dari GitHub Releases.
  - `lib/core/utils/notification_service.dart`: bungkus inisialisasi & scheduling Android agar no-op aman di Windows sebelum adapter desktop siap.
  - `lib/features/settings/app_lock_screen.dart`: pastikan tombol keyboard angka + `Backspace` + `Enter` bekerja untuk membuka PIN di Windows.
- [x] **1.5 Playback Audio & Video di Windows**
  - Integrasikan `just_audio_windows` untuk pemutaran voice note, preview lagu, dan Mixtape.
  - Integrasikan `fvp` (atau `video_player_win`) untuk `video_attachment_player.dart`.
  - Uji rekam voice note (`record`) pada Windows dengan dan tanpa perangkat mikrofon.

**Kriteria Lulus Phase 1:**
- `flutter run -d windows` berjalan tanpa exception.
- Restore file `.zip` backup dari Android ke Windows menampilkan seluruh daets, foto, scrapbook, plant, quest, dan settings dengan benar.
- `flutter analyze` dan `flutter test` lulus 0 warning/error.

---

### Phase 2 — Adaptive Desktop UI & UX Polish
**Target:** Tampilan nyaman di layar monitor lebar tanpa mengubah UX mobile di Android.

- [x] **2.1 Adaptasi `ResponsiveViewport` (`lib/core/theme/responsive.dart`)**
  - Di desktop (`width >= 720`), hentikan scaling `FittedBox` berbasis lebar ponsel; pertahankan `TextScaler.noScaling` agar font (`Nunito`, `DepartureMono`, `DaeriEmoji`) tetap tajam di monitor HiDPI/1080p.
  - Tambahkan custom `DaeriScrollBehavior` di `MaterialApp.router` agar *horizontal list* (filter chips, attachment toolbar, scrapbook strip) bisa di-drag pakai mouse maupun scroll wheel.
- [x] **2.2 Adaptive Shell Navigation (`lib/core/router.dart` & `lib/core/widgets/desktop_nav_sidebar.dart`)**
  - Lebar `< 720px`: tetap memakai `NavigationBar` bawah (100% sama seperti Android).
  - Lebar `>= 720px`: beralih otomatis ke **sidebar kiri (`DesktopNavSidebar`)** (compact rail `76px` di `720–1039px`, expanded sidebar `216px` di `>= 1040px`) berisi wordmark `daeri`, tombol cepat `new daets`, 5 tab utama (`home`, `health`, `quest`, `media`, `profile`), dan pintasan `settings`.
  - Batasi lebar area konten utama pada layar lebar (`DesktopContentFrame`: `maxWidth: 860px` untuk feed/detail & `1120px` untuk Scrapbook/Places, plus modal sheet `maxWidth: 640px`).
- [x] **2.3 Desktop Interaction & Keyboard Shortcuts**
  - Tambah keyboard shortcuts global (`CallbackShortcuts`):
    - `Ctrl + N`: buka compose daets baru
    - `Ctrl + 1..5`: pindah antar 5 tab utama
    - `Ctrl + ,`: buka settings
    - `Esc` & `ArrowLeft`/`ArrowRight`: tutup modal / navigasi foto di `FullscreenImageViewer` (plus tombol simpan langsung di top bar viewer).
  - Fix bug `Hero` tag duplikat pada `DaeriFloatingAddButton` saat berpindah beberapa tab di `IndexedStack` lalu membuka `/compose`.

**Kriteria Lulus Phase 2:**
- Resize window dari lebar `460px` sampai fullscreen `1920x1080+` transisi mulus tanpa overflow.
- Layout Android tidak mengalami regresi.

---

### Phase 3 — Pondasi Media Terstandar & Engine Snapshot Siap-Sync
**Target:** Menyiapkan struktur penyimpanan media berbasis hash dan memisahkan logika snapshot agar dipakai bersama oleh Backup ZIP dan Google Drive Sync.

- [x] **3.1 Content-Addressed Media Storage (`lib/core/utils/media_storage.dart`)**
  - Tambah paket `crypto` (untuk SHA-256).
  - Setiap foto, video, voice note, avatar, dan cover scrapbook baru disimpan ke folder terpusat `<appDocs>/daeri_media/<sha256_16chars>.<ext>`.
  - Deduplikasi otomatis: jika file dengan hash sama sudah ada, pakai file yang ada tanpa duplikasi.
  - Tambah `maxWidth: 2048` pada `pickImage`/`pickMultiImage` di `media_attachment_composer.dart` (foto tetap tajam di desktop, ukuran hemat; tidak dikompres ulang saat upload).
- [x] **3.2 Refactor Snapshot Builder (`lib/core/utils/sync_snapshot_builder.dart`)**
  - Ekstrak utilitas inti dari `backup_service.dart` agar tidak duplikasi:
    - `checkpointAndCopyDb()` — jalankan `PRAGMA wal_checkpoint(TRUNCATE)` sebelum baca `daeri.db` agar konsisten.
    - `exportPrefsMap()` & `importPrefsMap()` — pisahkan key yang **di-sync** (RPG, Plant, Rollcall, Expense, Profile/Theme) dari key **device-local** (ukuran window Windows, token OAuth, jadwal notifikasi lokal, preferensi Wi-Fi sync).
    - `collectReferencedMediaPaths()` & `remapDbPaths()` — petakan setiap path lokal ke `mediaHash` (relatif OS-agnostic) saat push, dan remap kembali ke `<appDocs>/daeri_media/` saat pull (sekaligus memperbaiki bug remap kolom `image_path` & `video_paths` di `entries`/`entry_replies`).
  - Pastikan `BackupService` (export/restore `.zip` manual) tetap berjalan penuh dengan memakai builder ini.
- [x] **3.3 Pipeline Kompresi Video & Preferensi Kualitas (`lib/core/utils/video_compressor.dart`)**
  - Tambah preferensi di `SettingsProvider`:
    - `syncMediaQuality`: `'balanced'` (default) | `'original'`
    - `syncMediaWifiOnly`: `true` (default)
    - `syncVideoOnDemand`: `true` (default)
    - `autoSyncEnabled`: `true` (default)
  - Implementasi kompresi video ringan khusus mode `balanced` (target max 1080p/720p H.264, bitrate efisien) dengan fallback aman ke file original jika encoder tidak tersedia.
  - Foto dan voice note **langsung melewati** tahap kompresi (upload original dari penyimpanan Daeri).

**Kriteria Lulus Phase 3:**
- Unit test memverifikasi: generate snapshot → remap path Android → apply di path Windows → hash media cocok & seluruh data utuh.

---

### Phase 4 — Google Drive Auto-Sync (`appDataFolder`)
**Target:** Android dan Windows otomatis terhubung ke akun Google yang sama, sinkron otomatis di background, hemat kuota seluler, dan aman terhadap konflik.

#### 4.1 Skema File di Google Drive (`appDataFolder`)
Semua file disimpan secara tersembunyi di ruang khusus aplikasi (`spaces: 'appDataFolder'`):
```text
appDataFolder/
├── sync_manifest.json          # pointer revisi terbaru + indeks mediaHash -> driveFileId
├── db_rev_<n>.db.gz            # SQLite terkompresi gzip (simpan 3 revisi terakhir)
├── prefs_rev_<n>.json          # SharedPreferences yang disinkronkan
└── media/                      # (metadata appProperties: { type: 'media', hash: '<sha256>' })
    ├── <sha256_a>.jpg          # immutable, upload 1x seumur hidup
    ├── <sha256_b>.m4a
    └── <sha256_c>.mp4
```

Contoh struktur `sync_manifest.json`:
```json
{
  "schemaVersion": 20,
  "revision": 42,
  "updatedAt": 1765736400000,
  "deviceId": "win-a1b2c3",
  "deviceName": "windows desktop",
  "dbFileId": "1AbC...",
  "dbSha256": "...",
  "prefsFileId": "1XyZ...",
  "media": {
    "9f86d081884c7d65": {
      "fileId": "1MnO...",
      "ext": ".jpg",
      "kind": "image",
      "size": 642180
    }
  }
}
```

#### 4.2 Langkah Implementasi
- [x] **4.2.1 Cross-Platform Google Auth (`lib/core/sync/google_auth_service.dart`)**
  - Tambah dependensi: `google_sign_in` v7 (Android), `url_launcher`, `connectivity_plus` (deteksi Wi-Fi vs seluler); simpan token & config OAuth di key device-local `sync_oauth_*` (terisolasi dari sync/backup, tanpa butuh C++ ATL).
  - **Android:** sign-in native (`GoogleSignIn.instance`) dengan scope `drive.appdata`.
  - **Windows:** OAuth 2.0 Authorization Code + PKCE melalui browser default + local loopback listener `HttpServer.bind('127.0.0.1', 0)`, auto-refresh access token saat expired, plus dialog in-app `configure desktop oauth`.
- [x] **4.2.2 Google Drive REST Client (`lib/core/sync/drive_sync_client.dart`)**
  - Memakai `dio` ke Google Drive REST API v3 (`spaces: appDataFolder`):
    - `fetchManifest()` / `uploadManifest()`
    - `uploadBytes()` (multipart upload untuk DB `.gz`, prefs, manifest)
    - `uploadFileResumable()` (resumable streaming upload untuk media/video besar)
    - `downloadToFile()` (atomic `.part` → rename langsung ke disk)
    - `listAppDataFiles()` & `deleteFile()` (prune revisi lama, pertahankan 3 revisi terakhir).
- [x] **4.2.3 Sync Engine, Dirty Tracker & Media Queue (`lib/core/sync/sync_engine.dart` & `lib/core/sync/sync_provider.dart`)**
  - **Dirty Tracker:** listener otomatis pada seluruh 14 provider di `main.dart` + debounce 15 detik, sync saat startup, background (`paused`), dan otomatis flush antrean media saat tersambung Wi-Fi.
  - **Alur 3-Way:** Push (DB instan + antrean media Wi-Fi only), Pull (safety backup `daeri_before_sync.db` + remap path lintas OS + reload provider live + video on-demand), dan Conflict Detection (`keep this device` / `use cloud version`).
  - **On-Demand Video:** tombol `download video from drive` terintegrasi langsung di `video_attachment_player.dart`.
- [x] **4.2.4 UI Sync di Settings & Sidebar (`lib/features/settings/sync_settings_sheet.dart`)**
  - Kartu **google drive sync** di `settings_screen.dart` dengan status live, akun terhubung, waktu sync, estimasi ruang Drive, antrean Wi-Fi, tombol `sync now`, toggle `auto sync`, `media via wi-fi only`, `download videos on demand`, pilihan kualitas video (`balanced` / `original`), dan sheet resolusi konflik.
  - Indikator status sync minimalis + shortcut `Ctrl+S` di `DesktopNavSidebar` (`router.dart`).

**Kriteria Lulus Phase 4:**
- Tulis Daet + lampirkan foto/voice note/video di Android → otomatis muncul di Windows tanpa manual export/import.
- Ubah data di Windows → otomatis tersinkron ke Android.
- Mode `wi-fi only` menahan upload video saat seluler sambil tetap menyinkronkan teks/DB, lalu langsung melanjutkan upload begitu tersambung Wi-Fi.
- Skenario edit offline bersamaan di 2 device memicu dialog resolusi konflik tanpa kehilangan data.

---

### Phase 5 — Packaging, Release & CI/CD Windows
**Target:** Distribusi build Windows sama rapinya dengan rilis Android di GitHub Releases.

- [x] **5.1 Build & Packaging Windows**
  - Uji `flutter build windows --release --no-tree-shake-icons` (`build/windows/x64/runner/Release/daeri.exe`) dan bundel menjadi `releases/daeri-v5.9.0-windows-x64.zip` (33.28 MB).
- [x] **5.2 Integrasi CI/CD & `release.ps1`**
  - Tambah job `release-windows` (`runs-on: windows-latest`) di `.github/workflows/base-release.yml` agar setiap tag rilis otomatis mengunggah APK Android **dan** `daeri-v<version>-windows-x64.zip` ke GitHub Releases.
  - Tambah opsi `[4]` build & package Windows release lokal di `release.ps1`.
  - `update_checker.dart` di Windows otomatis mendeteksi aset Windows (`.exe` / `windows*.zip`) dari GitHub Releases.

---

### Phase 6 *(Opsional / Masa Depan)* — Upgrade ke Row-Level Two-Way Merge
*Hanya dikerjakan jika nanti kamu merasa sering mengedit Android dan Windows secara bersamaan dalam kondisi offline dan ingin merge otomatis tanpa dialog konflik:*
- Tambah kolom `updated_at` dan `deleted_at` (soft-delete tombstone) pada seluruh 24 tabel di `database_helper.dart` (migrasi DB `v21`).
- Pindahkan state dinamis di `SharedPreferences` (`plant`, `rpg`, `rollcall`, `expense`) ke tabel terstruktur di SQLite dengan timestamp per field/item.
- Ganti pengiriman snapshot penuh DB menjadi delta JSON/changelog per revisi.

---

## 5. Checklist Ringkas Progres

| Phase | Fokus Utama | Status |
| --- | --- | --- |
| **Phase 1** | Bootstrap Windows, `sqflite_common_ffi`, `PlatformHelper`, Audio/Video & Guards | `[x] selesai` |
| **Phase 2** | Adaptive Desktop Layout (`DesktopNavSidebar`), Keyboard Shortcuts & Polish | `[x] selesai` |
| **Phase 3** | Hash-based Media Storage, Snapshot Builder & Video Compressor | `[x] selesai` |
| **Phase 4** | Google Drive `appDataFolder` OAuth + Auto-Sync Engine + Media Wi-Fi Queue | `[x] selesai` |
| **Phase 5** | Windows Packaging, GitHub Actions Release & Auto-Update Checker | `[x] selesai` |
| **Phase 6** | *(Opsional)* Row-Level Two-Way Merge Sync | `[ ] backlog` |
