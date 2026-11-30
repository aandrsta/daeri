# 🌸 Daeri — Phase 2 Implementation Plan

> [!NOTE]
> Semua fitur dikelompokkan berdasarkan complexity & dependency. Urutan fase bersifat rekomendasi — bisa dikerjakan berdasarkan prioritas.

---

## Phase 2A — UI Polish & Quick Wins
*Semua bisa dikerjakan tanpa perubahan schema DB*

### 1. Add Photo Button — Pill Card + Hapus "max 4"
- Bungkus tombol **Add Photos** di `compose_screen.dart` dengan pill container ala chip (background soft pastel, border tipis)
- Ganti label `'Add Photos (max 4)'` → icon `+` dan teks `'Photo'` saja; limit tetap 4 tapi tidak ditulis
- Saat sudah ada foto, tampilkan dot count badge kecil di sudut icon

### 2. Dynamic Emoji Badge Background (Profile)
- Ambil warna dominan dari emoji menggunakan mapping sederhana (lookup table per-emoji → warna pastel)
- Atau: tambahkan field `avatarEmojiColor` di `SettingsProvider` yang bisa dipilih lewat color picker saat user ganti emoji
- Badge rounded rect di `profile_screen.dart` warnanya mengikuti warna yang dipilih/otomatis

### 3. Swipe Navigation antar Tab Utama
- Tambahkan `PageView` di `AppShell` (bungkus `child`) dengan `PageController`
- Sync index dengan `NavigationBar` via `ValueNotifier`
- Swipe horizontal Home ↔ Habits ↔ Profile tanpa animasi kaku

---

## Phase 2B — Habit Tracker (sudah ada skeleton, perlu UI overhaul)
*Sudah ada tabel `habits` & `habit_logs` di DB*

### 4. Habit Tracker — Full UI
**Screen: `HabitsScreen`**
- Header card: progress ring hari ini (X/Y habits done) + greeting berdasarkan waktu
- List habit cards: nama, icon, streak count, tombol centang animasi
- FAB: tambah habit baru (bottom sheet form: nama, icon picker emoji, warna, frekuensi)
- Filter: Daily / Weekly / All

**Streak Engine (`HabitProvider`)**
- Hitung `currentStreak` per habit dari `habit_logs` (hari berurutan ke belakang)
- Hitung `longestStreak` untuk statistik profil
- Notifikasi/reminder: `flutter_local_notifications` (opsional, fase berikutnya)

**Habit Detail Screen**
- Kalender mini (grid 7×N) warna per hari: done / missed / future
- Grafik XY sederhana (bar atau streak chart) pakai `CustomPainter`

---

## Phase 2C — Media Tracker (Anime / Manga / Film / Buku)
*Sudah ada tabel `media_entries` di DB*

### 5. Media Tracker — Full UI
**Screen: `AnimeScreen` → jadikan `MediaScreen`**

Tab: `Anime · Manga · Film · Buku`

**Media Card**
- Cover art (dari URL atau upload lokal)
- Status badge: `Watching / Completed / Plan / Dropped / Paused`
- Star rating (0.5–5.0) dengan animasi klik
- Progress: Episode/Chapter/Halaman (input angka atau +/- stepper)
- Tombol tulis **Review** (bottom sheet TextField multiline)

**Add/Edit Media Bottom Sheet**
- Form: judul, tipe, status, rating, cover (image_picker atau URL), progress, total
- Autocomplete/search dari [AniList public API](https://graphql.anilist.co) untuk anime/manga:
  - Query: `query { Media(search: "...", type: ANIME) { title { romaji } coverImage { medium } episodes } }`
  - `dio` sudah terpasang → tinggal pakai
- Untuk film: bisa pakai TMDB API (butuh API key gratis)

**Rating & Komentar**
- Star widget animasi
- Review text tersimpan di `media_entries.review`
- Rewatch counter + badge

---

## Phase 2D — Cycle & Wellness Tracker
*Sudah ada tabel `cycle_logs` di DB*

### 6. Cycle Tracker (Woman Needs 🌸)

**Screen: `CycleScreen`**

**Dashboard**
- Card utama: status hari ini (menstruasi / fertil / pre-ovulasi / dll) + hari ke-N
- Kalender bulanan: color-coded per fase (merah = haid, pink = PMS, kuning = ovulasi)
- Prediksi siklus berikutnya berdasarkan rata-rata panjang siklus historis

**Log Entry (bottom sheet)**
- Tanggal mulai & perkiraan selesai
- **Flow intensity**: Light / Medium / Heavy / Spotting (chip selector)
- **Symptoms** (multi-select chips): 🤕 Kram, 😴 Lelah, 🎭 Mood swing, 🤢 Mual, 💧 Bloating, 🍫 Craving
- Catatan bebas (TextField)

**Statistik**
- Rata-rata panjang siklus (days)
- Rata-rata durasi menstruasi
- Grafik siklus 6 bulan terakhir

**Model baru: `CyclePhase`** (kalkulasi lokal, tidak perlu API)
```
Haid: hari 1–durasi
Folikuler: setelah haid ~ hari 14
Ovulasi: sekitar hari 14 (± 2)
Luteal: hari 15 ~ akhir siklus
```

---

## Phase 2E — Wellness & Gamification

### 7. Streak & "Siram Tanaman" 🪴

**Virtual Plant Companion**
- Tanaman pixel art / ilustrasi SVG yang tumbuh berdasarkan streak daeri/habit
- Status: `Seedling → Sprout → Growing → Blooming → Thriving`
- Disiram tiap kali user: nulis daet, check habit, atau log mood dalam satu hari
- Kalau tidak disiram 2 hari berturut-turut → tanaman layu (tapi tidak mati, bisa pulih)
- Simpan state di `SharedPreferences` atau tabel `settings`

**Streak Dashboard**
- Streak counter untuk: Daeri Writing Streak, Habit Streak, Overall Wellness Streak
- Badge/achievement kecil: "7 hari berturut" → badge, "30 hari" → badge spesial
- Streak freeze (1 bebas per minggu)

### 8. API Integration Opsional

| API | Kegunaan | Auth |
|-----|----------|------|
| AniList GraphQL | Search anime/manga, cover art | Tidak perlu |
| TMDB | Search film, poster | API key gratis |
| Open Library | Search buku, cover | Tidak perlu |
| ~~Spotify~~ | Riwayat lagu (terlalu kompleks) | OAuth |

---

## Saran Tambahan 💡

### 9. Mood Insight & Weekly Recap
- Setiap Minggu: "Weekly Daeri Recap" — ringkasan mood, daet terbanyak, habit paling konsisten
- Tampil sebagai card khusus di bagian atas Home setiap hari Senin
- Simpan di lokal, tidak perlu API

### 10. Dark Mode Proper
- Sudah ada `themeMode` di `SettingsProvider` tapi selalu return `ThemeMode.light`
- Implementasi `AppColors` dark variant + toggle di Settings screen

### 11. Settings Screen
- Belum ada screen Settings tersendiri (hanya di Profile)
- Isi: tema, notifikasi (future), export data (JSON), tentang app, versi

### 12. Data Export / Backup
- Export semua daet + reply sebagai JSON atau teks plain
- Simpan ke folder Downloads / share via `share_plus`
- Ini penting sebagai "safety net" untuk user personal journal

### 13. Lock / PIN / Biometric
- Bungkus app dengan PIN 4-digit atau fingerprint (`local_auth`)
- Penting untuk app jurnal yang sangat personal

### 14. Onboarding Flow
- `onboarding_done` sudah ada di DB tapi belum diimplementasi
- 3–4 screen intro: nama, foto, emoji, mood pertama
- Setelah onboarding selesai → flag `true`

---

## Dependency Tambahan yang Mungkin Dibutuhkan

```yaml
dependencies:
  # Media tracker API
  dio: sudah ada ✅
  
  # Tanaman / animasi
  lottie: ^3.3.1          # untuk animasi SVG/JSON tanaman
  
  # Notifikasi / reminder habit
  flutter_local_notifications: ^18.0.0
  
  # Auth biometrik
  local_auth: ^2.3.0
  
  # Share / export
  share_plus: ^10.1.4
  
  # Kalender cycle tracker
  table_calendar: ^3.1.3
```

---

## Urutan Rekomendasi Pengerjaan

```mermaid
flowchart TD
    A["2A — UI Polish\n(pill photo, emoji bg, swipe nav)"] --> B["2B — Habit Tracker Full"]
    B --> C["2C — Media Tracker"]
    A --> D["2D — Cycle Tracker"]
    B --> E["2E — Streak + Tanaman"]
    C --> E
    D --> E
    E --> F["Settings + Dark Mode\nExport + PIN Lock"]
    F --> G["Onboarding Flow"]
```

> [!TIP]
> Mulai dari **2A** dulu karena tidak ada perubahan DB dan langsung terasa. Lalu **2B** (Habit sudah ada skeleton-nya). **2D** (Cycle) bisa paralel karena independen.

> [!IMPORTANT]
> Untuk AniList API, tidak butuh API key — langsung bisa `POST` ke `https://graphql.anilist.co` dengan query GraphQL. `dio` sudah terpasang di project.
