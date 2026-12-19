import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';
import '../utils/time_formatter.dart';


part 'database_migrations.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _db;

  Future<Database> get database async {
    _db ??= await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'daeri.db');

    return await openDatabase(
      path,
      version: 24,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) =>
      _DatabaseMigrations.onUpgrade(db, oldVersion, newVersion);

  static Future<void> runV23Migration(Database db) =>
      _DatabaseMigrations.runV23Migration(db);

  static Future<void> runV22Migration(Database db) =>
      _DatabaseMigrations.runV22Migration(db);

  static Future<void> runV21Migration(Database db) =>
      _DatabaseMigrations.runV21Migration(db);

  static Future<void> runV20Migration(Database db) =>
      _DatabaseMigrations.runV20Migration(db);

  static Future<void> runV19Migration(Database db) =>
      _DatabaseMigrations.runV19Migration(db);

  static Future<void> runV18Migration(Database db) =>
      _DatabaseMigrations.runV18Migration(db);

  static Future<void> runV17Migration(Database db) =>
      _DatabaseMigrations.runV17Migration(db);

  static Future<void> runV16Migration(Database db) =>
      _DatabaseMigrations.runV16Migration(db);

  static Future<void> runV15Migration(Database db) =>
      _DatabaseMigrations.runV15Migration(db);

  static Future<void> runV14Migration(Database db) =>
      _DatabaseMigrations.runV14Migration(db);

  static Future<void> runV13Migration(Database db) =>
      _DatabaseMigrations.runV13Migration(db);
  Future<void> _onCreate(Database db, int version) async {
    // ── Journal Entries ──────────────────────────────────────────
    await db.execute('''
      CREATE TABLE entries (
        id            TEXT PRIMARY KEY,
        body          TEXT NOT NULL,
        mood_id       TEXT,
        image_path      TEXT,
        tags            TEXT,
        quoted_entry_id TEXT,
        is_liked        INTEGER NOT NULL DEFAULT 0,
        is_retweeted  INTEGER NOT NULL DEFAULT 0,
        is_saved      INTEGER NOT NULL DEFAULT 0,
        is_pinned     INTEGER NOT NULL DEFAULT 0,
        retweet_count INTEGER NOT NULL DEFAULT 0,
        echoed_at     INTEGER,
        voice_note_path TEXT,
        voice_note_duration_ms INTEGER,
        song_title      TEXT,
        song_artist     TEXT,
        song_artwork_url TEXT,
        song_preview_url TEXT,
        song_start_ms   INTEGER NOT NULL DEFAULT 0,
        song_end_ms     INTEGER,
        video_paths     TEXT,
        unlock_at       INTEGER,
        location_name   TEXT,
        location_address TEXT,
        location_lat    REAL,
        location_lng    REAL,
        weather_id      TEXT,
        edited_at     INTEGER,
        created_at    INTEGER NOT NULL,
        updated_at    INTEGER NOT NULL
      )
    ''');

    // ── Entry Replies ────────────────────────────────────────────
    await db.execute('''
      CREATE TABLE entry_replies (
        id          TEXT PRIMARY KEY,
        entry_id    TEXT NOT NULL,
        body        TEXT NOT NULL,
        image_path  TEXT,
        video_paths TEXT,
        voice_note_path TEXT,
        voice_note_duration_ms INTEGER,
        song_title      TEXT,
        song_artist     TEXT,
        song_artwork_url TEXT,
        song_preview_url TEXT,
        song_start_ms   INTEGER NOT NULL DEFAULT 0,
        song_end_ms     INTEGER,
        location_name   TEXT,
        location_address TEXT,
        location_lat    REAL,
        location_lng    REAL,
        weather_id      TEXT,
        edited_at   INTEGER,
        created_at  INTEGER NOT NULL,
        FOREIGN KEY (entry_id) REFERENCES entries(id) ON DELETE CASCADE
      )
    ''');

    // ── Mood Logs ────────────────────────────────────────────────
    await db.execute('''
      CREATE TABLE mood_logs (
        id          TEXT PRIMARY KEY,
        date        TEXT NOT NULL,
        emotion     TEXT NOT NULL,
        energy      INTEGER NOT NULL DEFAULT 50,
        anxiety     INTEGER NOT NULL DEFAULT 50,
        motivation  INTEGER NOT NULL DEFAULT 50,
        activities  TEXT NOT NULL DEFAULT '[]',
        note        TEXT,
        created_at  INTEGER NOT NULL
      )
    ''');

    // ── Cycle Logs ───────────────────────────────────────────────
    await db.execute('''
      CREATE TABLE cycle_logs (
        id          TEXT PRIMARY KEY,
        start_date  TEXT NOT NULL,
        end_date    TEXT,
        flow        TEXT,
        symptoms    TEXT,
        notes       TEXT,
        created_at  INTEGER NOT NULL
      )
    ''');

    // ── Habits ───────────────────────────────────────────────────
    await db.execute('''
      CREATE TABLE habits (
        id            TEXT PRIMARY KEY,
        name          TEXT NOT NULL,
        icon          TEXT NOT NULL DEFAULT '✨',
        color         INTEGER NOT NULL,
        frequency     TEXT NOT NULL DEFAULT 'daily',
        category      TEXT NOT NULL DEFAULT 'general',
        tags          TEXT NOT NULL DEFAULT '[]',
        target_count  INTEGER NOT NULL DEFAULT 1,
        unit          TEXT,
        scheduled_days TEXT NOT NULL DEFAULT '[1,2,3,4,5,6,7]',
        reminder_time TEXT,
        is_active     INTEGER NOT NULL DEFAULT 1,
        created_at    INTEGER NOT NULL
      )
    ''');

    // ── Habit Logs ───────────────────────────────────────────────
    await db.execute('''
      CREATE TABLE habit_logs (
        id          TEXT PRIMARY KEY,
        habit_id    TEXT NOT NULL,
        date        TEXT NOT NULL,
        completed   INTEGER NOT NULL DEFAULT 0,
        progress    INTEGER NOT NULL DEFAULT 0,
        status      TEXT NOT NULL DEFAULT 'done',
        note        TEXT,
        created_at  INTEGER NOT NULL,
        FOREIGN KEY (habit_id) REFERENCES habits(id) ON DELETE CASCADE,
        UNIQUE(habit_id, date)
      )
    ''');

    // ── Anime / Manga Entries ────────────────────────────────────
    await db.execute('''
      CREATE TABLE media_entries (
        id          TEXT PRIMARY KEY,
        anilist_id  INTEGER,
        title       TEXT NOT NULL,
        type        TEXT NOT NULL DEFAULT 'anime',
        status      TEXT NOT NULL DEFAULT 'plan_to_watch',
        rating      REAL,
        review      TEXT,
        progress    INTEGER NOT NULL DEFAULT 0,
        total       INTEGER,
        cover_url   TEXT,
        tags        TEXT,
        is_rewatch  INTEGER NOT NULL DEFAULT 0,
        rewatch_count INTEGER NOT NULL DEFAULT 0,
        started_at  TEXT,
        finished_at TEXT,
        created_at  INTEGER NOT NULL,
        updated_at  INTEGER NOT NULL
      )
    ''');

    // ── To-Dos ────────────────────────────────────────────────────
    await db.execute('''
      CREATE TABLE todos (
        id                      TEXT PRIMARY KEY,
        title                   TEXT NOT NULL,
        notes                   TEXT,
        is_done                 INTEGER NOT NULL DEFAULT 0,
        priority                INTEGER NOT NULL DEFAULT 0,
        due_date                TEXT,
        due_time                TEXT,
        reminder_minutes_before INTEGER,
        tags                    TEXT NOT NULL DEFAULT '[]',
        subtasks                TEXT NOT NULL DEFAULT '[]',
        recurrence              TEXT,
        created_at              INTEGER NOT NULL,
        completed_at            INTEGER
      )
    ''');

    // ── Plan Events (Calendar Schedule) ──────────────────────────
    await db.execute('''
      CREATE TABLE plan_events (
        id                      TEXT PRIMARY KEY,
        title                   TEXT NOT NULL,
        notes                   TEXT,
        location                TEXT,
        start_date              TEXT NOT NULL,
        end_date                TEXT,
        start_time              TEXT,
        end_time                TEXT,
        is_all_day              INTEGER NOT NULL DEFAULT 1,
        color                   INTEGER NOT NULL,
        tags                    TEXT NOT NULL DEFAULT '[]',
        recurrence              TEXT,
        reminder_minutes_before INTEGER,
        created_at              INTEGER NOT NULL
      )
    ''');

    // ── Health Tags (Shared To-Do & Habits) ──────────────────────
    await db.execute('''
      CREATE TABLE health_tags (
        id         TEXT PRIMARY KEY,
        name       TEXT NOT NULL UNIQUE,
        color      INTEGER NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');

    // ── Expenses ─────────────────────────────────────────────────
    await db.execute('''
      CREATE TABLE expenses (
        id             TEXT PRIMARY KEY,
        amount         INTEGER NOT NULL,
        title          TEXT NOT NULL,
        category_id    TEXT NOT NULL,
        payment_method TEXT NOT NULL DEFAULT 'qris',
        note           TEXT,
        spent_at       INTEGER NOT NULL,
        created_at     INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE expense_categories (
        id        TEXT PRIMARY KEY,
        name      TEXT NOT NULL UNIQUE,
        icon_name TEXT NOT NULL,
        color     INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE expense_templates (
        id          TEXT PRIMARY KEY,
        title       TEXT NOT NULL,
        amount      INTEGER NOT NULL,
        category_id TEXT NOT NULL,
        created_at  INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE recurring_bills (
        id              TEXT PRIMARY KEY,
        title           TEXT NOT NULL,
        amount          INTEGER NOT NULL,
        category_id     TEXT NOT NULL,
        due_day         INTEGER NOT NULL DEFAULT 1,
        last_paid_month TEXT,
        created_at      INTEGER NOT NULL
      )
    ''');

    // ── Savings Jars & Deposits ──────────────────────────────────
    await db.execute('''
      CREATE TABLE savings_jars (
        id            TEXT PRIMARY KEY,
        title         TEXT NOT NULL,
        target_amount INTEGER NOT NULL,
        saved_amount  INTEGER NOT NULL DEFAULT 0,
        color         INTEGER NOT NULL,
        created_at    INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE savings_deposits (
        id         TEXT PRIMARY KEY,
        jar_id     TEXT NOT NULL,
        amount     INTEGER NOT NULL,
        note       TEXT,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (jar_id) REFERENCES savings_jars(id) ON DELETE CASCADE
      )
    ''');

    // ── Night Wind-Down & Sleep Logs ─────────────────────────────
    await db.execute('''
      CREATE TABLE sleep_logs (
        id                TEXT PRIMARY KEY,
        date              TEXT NOT NULL,
        bed_time_minutes  INTEGER NOT NULL,
        wake_time_minutes INTEGER NOT NULL,
        duration_minutes  INTEGER NOT NULL,
        quality           INTEGER NOT NULL DEFAULT 3,
        gratitude_json    TEXT NOT NULL DEFAULT '[]',
        note              TEXT,
        created_at        INTEGER NOT NULL
      )
    ''');

    // ── Daet Scrapbook Albums ────────────────────────────────────
    await db.execute('''
      CREATE TABLE daet_albums (
        id               TEXT PRIMARY KEY,
        title            TEXT NOT NULL,
        description      TEXT,
        cover_image_path TEXT,
        color            INTEGER NOT NULL,
        paper_theme      TEXT NOT NULL DEFAULT 'cream',
        created_at       INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE daet_album_entries (
        album_id TEXT NOT NULL,
        entry_id TEXT NOT NULL,
        added_at INTEGER NOT NULL,
        PRIMARY KEY (album_id, entry_id),
        FOREIGN KEY (album_id) REFERENCES daet_albums(id) ON DELETE CASCADE,
        FOREIGN KEY (entry_id) REFERENCES entries(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE daet_album_replies (
        album_id TEXT NOT NULL,
        reply_id TEXT NOT NULL,
        added_at INTEGER NOT NULL,
        PRIMARY KEY (album_id, reply_id),
        FOREIGN KEY (album_id) REFERENCES daet_albums(id) ON DELETE CASCADE,
        FOREIGN KEY (reply_id) REFERENCES entry_replies(id) ON DELETE CASCADE
      )
    ''');

    // ── Harvested Plants (Herbarium) ─────────────────────────────
    await db.execute('''
      CREATE TABLE harvested_plants (
        id                TEXT PRIMARY KEY,
        species_id        TEXT NOT NULL,
        rarity            TEXT NOT NULL,
        waters_used       INTEGER NOT NULL,
        streak_at_harvest INTEGER NOT NULL,
        harvested_at      INTEGER NOT NULL
      )
    ''');

    // ── Unlocked Badges ──────────────────────────────────────────
    await db.execute('''
      CREATE TABLE unlocked_badges (
        badge_id    TEXT PRIMARY KEY,
        unlocked_at INTEGER NOT NULL,
        is_pinned   INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // ── Daeri Quest (RPG Gear & Reward Claims) ───────────────────
    await db.execute('''
      CREATE TABLE rpg_gear (
        id          TEXT PRIMARY KEY,
        template_id TEXT NOT NULL,
        name        TEXT NOT NULL,
        slot        TEXT NOT NULL,
        rarity      TEXT NOT NULL,
        level       INTEGER NOT NULL DEFAULT 1,
        rating      INTEGER NOT NULL DEFAULT 1,
        atk         INTEGER NOT NULL DEFAULT 0,
        hp          INTEGER NOT NULL DEFAULT 0,
        def         INTEGER NOT NULL DEFAULT 0,
        crit        INTEGER NOT NULL DEFAULT 0,
        perk_id     TEXT,
        is_equipped INTEGER NOT NULL DEFAULT 0,
        obtained_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE rpg_reward_claims (
        claim_key  TEXT PRIMARY KEY,
        claimed_at INTEGER NOT NULL
      )
    ''');

    // ── Codex Discoveries ────────────────────────────────────────
    await db.execute('''
      CREATE TABLE codex_discoveries (
        entry_type        TEXT NOT NULL,
        entry_id          TEXT NOT NULL,
        first_unlocked_at INTEGER NOT NULL,
        times_obtained    INTEGER NOT NULL DEFAULT 1,
        best_rarity       TEXT,
        best_rating       INTEGER NOT NULL DEFAULT 1,
        PRIMARY KEY (entry_type, entry_id)
      )
    ''');

    // ── Weekly Rollcalls (Multi-Photo Weekly Recap, max 10) ──────
    await db.execute('''
      CREATE TABLE rollcalls (
        id              TEXT PRIMARY KEY,
        date_key        TEXT NOT NULL UNIQUE,
        photo_path      TEXT NOT NULL,
        photo_paths     TEXT NOT NULL DEFAULT '[]',
        photo_dates     TEXT,
        selfie_path     TEXT,
        prompt          TEXT NOT NULL,
        caption         TEXT,
        mood_id         TEXT,
        location_name   TEXT,
        scheduled_at    INTEGER,
        captured_at     INTEGER NOT NULL,
        linked_entry_id TEXT,
        created_at      INTEGER NOT NULL
      )
    ''');

    // ── App Settings ─────────────────────────────────────────────
    await db.execute('''
      CREATE TABLE settings (
        key   TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    // ── Seed default settings ────────────────────────────────────
    await db.insert('settings', {'key': 'theme_mode', 'value': 'system'});
    await db.insert('settings', {'key': 'display_name', 'value': 'dinn'});
    await db.insert('settings', {'key': 'avatar_emoji', 'value': '🌸'});
    await db.insert('settings', {'key': 'onboarding_done', 'value': 'false'});
  }

  // ── Media Entries CRUD ─────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getMediaEntries({String? type}) async {
    final db = await database;
    return db.query(
      'media_entries',
      where: type != null ? 'type = ?' : null,
      whereArgs: type != null ? [type] : null,
      orderBy: 'created_at DESC',
    );
  }

  Future<void> insertMediaEntry(Map<String, dynamic> row) async {
    final db = await database;
    await db.insert(
      'media_entries',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateMediaEntry(String id, Map<String, dynamic> row) async {
    final db = await database;
    await db.update('media_entries', row, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteMediaEntry(String id) async {
    final db = await database;
    await db.delete('media_entries', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> close() async {
    final db = _db;
    if (db != null) {
      await db.close();
      _db = null;
    }
  }
}

