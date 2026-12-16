import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';
import '../utils/platform_helper.dart';
import '../utils/time_formatter.dart';
import 'db_platform_init.dart';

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
    initDatabaseForPlatform();
    final dbPath = await PlatformHelper.resolveDatabaseDirectory();
    final path = join(dbPath, 'daeri.db');

    return await openDatabase(
      path,
      version: 22,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE entries ADD COLUMN is_liked INTEGER NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE entries ADD COLUMN is_retweeted INTEGER NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE entries ADD COLUMN is_saved INTEGER NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE entries ADD COLUMN retweet_count INTEGER NOT NULL DEFAULT 0');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE entries ADD COLUMN echoed_at INTEGER');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS entry_replies (
          id          TEXT PRIMARY KEY,
          entry_id    TEXT NOT NULL,
          body        TEXT NOT NULL,
          created_at  INTEGER NOT NULL,
          FOREIGN KEY (entry_id) REFERENCES entries(id) ON DELETE CASCADE
        )
      ''');
    }
    if (oldVersion < 4) {
      await db.execute('ALTER TABLE entries ADD COLUMN quoted_entry_id TEXT');
    }
    if (oldVersion < 5) {
      await db.execute('ALTER TABLE entry_replies ADD COLUMN image_path TEXT');
    }
    if (oldVersion < 6) {
      await db.execute('ALTER TABLE entries ADD COLUMN voice_note_path TEXT');
      await db.execute(
        'ALTER TABLE entries ADD COLUMN voice_note_duration_ms INTEGER',
      );
    }
    if (oldVersion < 7) {
      await db.execute('ALTER TABLE entries ADD COLUMN song_title TEXT');
      await db.execute('ALTER TABLE entries ADD COLUMN song_artist TEXT');
      await db.execute('ALTER TABLE entries ADD COLUMN song_artwork_url TEXT');
      await db.execute('ALTER TABLE entries ADD COLUMN song_preview_url TEXT');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS todos (
          id           TEXT PRIMARY KEY,
          title        TEXT NOT NULL,
          notes        TEXT,
          is_done      INTEGER NOT NULL DEFAULT 0,
          priority     INTEGER NOT NULL DEFAULT 0,
          due_date     TEXT,
          created_at   INTEGER NOT NULL,
          completed_at INTEGER
        )
      ''');
    }
    if (oldVersion < 8) {
      await db.execute(
        'ALTER TABLE entries ADD COLUMN song_start_ms INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 9) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS harvested_plants (
          id                TEXT PRIMARY KEY,
          species_id        TEXT NOT NULL,
          rarity            TEXT NOT NULL,
          waters_used       INTEGER NOT NULL,
          streak_at_harvest INTEGER NOT NULL,
          harvested_at      INTEGER NOT NULL
        )
      ''');
    }
    if (oldVersion < 10) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS unlocked_badges (
          badge_id    TEXT PRIMARY KEY,
          unlocked_at INTEGER NOT NULL,
          is_pinned   INTEGER NOT NULL DEFAULT 0
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS rpg_gear (
          id          TEXT PRIMARY KEY,
          template_id TEXT NOT NULL,
          name        TEXT NOT NULL,
          slot        TEXT NOT NULL,
          rarity      TEXT NOT NULL,
          level       INTEGER NOT NULL DEFAULT 1,
          atk         INTEGER NOT NULL DEFAULT 0,
          hp          INTEGER NOT NULL DEFAULT 0,
          def         INTEGER NOT NULL DEFAULT 0,
          crit        INTEGER NOT NULL DEFAULT 0,
          is_equipped INTEGER NOT NULL DEFAULT 0,
          obtained_at INTEGER NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS rpg_reward_claims (
          claim_key  TEXT PRIMARY KEY,
          claimed_at INTEGER NOT NULL
        )
      ''');
    }
    if (oldVersion < 11) {
      await db.execute('ALTER TABLE entries ADD COLUMN video_paths TEXT');
      await db.execute('ALTER TABLE entries ADD COLUMN song_end_ms INTEGER');
      await db.execute('ALTER TABLE entry_replies ADD COLUMN video_paths TEXT');
      await db.execute('ALTER TABLE entry_replies ADD COLUMN voice_note_path TEXT');
      await db.execute(
        'ALTER TABLE entry_replies ADD COLUMN voice_note_duration_ms INTEGER',
      );
      await db.execute('ALTER TABLE entry_replies ADD COLUMN song_title TEXT');
      await db.execute('ALTER TABLE entry_replies ADD COLUMN song_artist TEXT');
      await db.execute(
        'ALTER TABLE entry_replies ADD COLUMN song_artwork_url TEXT',
      );
      await db.execute(
        'ALTER TABLE entry_replies ADD COLUMN song_preview_url TEXT',
      );
      await db.execute(
        'ALTER TABLE entry_replies ADD COLUMN song_start_ms INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE entry_replies ADD COLUMN song_end_ms INTEGER',
      );
      await db.execute('''
        CREATE TABLE IF NOT EXISTS health_tags (
          id         TEXT PRIMARY KEY,
          name       TEXT NOT NULL UNIQUE,
          color      INTEGER NOT NULL,
          created_at INTEGER NOT NULL
        )
      ''');
      await db.execute(
        "ALTER TABLE todos ADD COLUMN tags TEXT NOT NULL DEFAULT '[]'",
      );
      await db.execute(
        "ALTER TABLE habits ADD COLUMN tags TEXT NOT NULL DEFAULT '[]'",
      );
      await db.execute('''
        CREATE TABLE IF NOT EXISTS expenses (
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
        CREATE TABLE IF NOT EXISTS expense_categories (
          id        TEXT PRIMARY KEY,
          name      TEXT NOT NULL UNIQUE,
          icon_name TEXT NOT NULL,
          color     INTEGER NOT NULL
        )
      ''');
    }
    if (oldVersion < 12) {
      await db.execute(
        'ALTER TABLE entries ADD COLUMN is_pinned INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        "ALTER TABLE todos ADD COLUMN subtasks TEXT NOT NULL DEFAULT '[]'",
      );
      await db.execute('ALTER TABLE todos ADD COLUMN recurrence TEXT');
      await db.execute(
        'ALTER TABLE habits ADD COLUMN target_count INTEGER NOT NULL DEFAULT 1',
      );
      await db.execute('ALTER TABLE habits ADD COLUMN unit TEXT');
      await db.execute(
        "ALTER TABLE habits ADD COLUMN scheduled_days TEXT NOT NULL DEFAULT '[1,2,3,4,5,6,7]'",
      );
      await db.execute(
        'ALTER TABLE habit_logs ADD COLUMN progress INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        "ALTER TABLE habit_logs ADD COLUMN status TEXT NOT NULL DEFAULT 'done'",
      );
      await db.execute(
        "UPDATE habit_logs SET progress = completed, status = CASE WHEN completed = 1 THEN 'done' ELSE 'none' END",
      );
      // Recreate mood_logs without UNIQUE(date) to support multi check-in per day + activities
      await db.execute('''
        CREATE TABLE mood_logs_v12 (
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
      await db.execute('''
        INSERT INTO mood_logs_v12 (id, date, emotion, energy, anxiety, motivation, note, created_at)
        SELECT id, date, emotion, energy, anxiety, motivation, note, created_at FROM mood_logs
      ''');
      await db.execute('DROP TABLE mood_logs');
      await db.execute('ALTER TABLE mood_logs_v12 RENAME TO mood_logs');
    }
    if (oldVersion < 13) {
      await runV13Migration(db);
    }
    if (oldVersion < 14) {
      await runV14Migration(db);
    }
    if (oldVersion < 15) {
      await runV15Migration(db);
    }
    if (oldVersion < 16) {
      await runV16Migration(db);
    }
    if (oldVersion < 17) {
      await runV17Migration(db);
    }
    if (oldVersion < 18) {
      await runV18Migration(db);
    }
    if (oldVersion < 19) {
      await runV19Migration(db);
    }
    if (oldVersion < 20) {
      await runV20Migration(db);
    }
    if (oldVersion < 21) {
      await runV21Migration(db);
    }
    if (oldVersion < 22) {
      await runV22Migration(db);
    }
  }

  /// Migrates a v21 database to v22: adds nullable `edited_at` epoch ms column
  /// to `entries` so edited Daets can be marked without conflating likes/pins.
  static Future<void> runV22Migration(Database db) async {
    final info = await db.rawQuery('PRAGMA table_info(entries)');
    final existingCols = {
      for (final col in info) col['name']?.toString(),
    };
    if (!existingCols.contains('edited_at')) {
      await db.execute('ALTER TABLE entries ADD COLUMN edited_at INTEGER');
    }
  }

  /// Migrates a v20 database to v21: adds optional per-habit `reminder_time`
  /// (`'HH:mm'`) to the `habits` table.
  static Future<void> runV21Migration(Database db) async {
    final info = await db.rawQuery('PRAGMA table_info(habits)');
    final existingCols = {
      for (final col in info) col['name']?.toString(),
    };
    if (!existingCols.contains('reminder_time')) {
      await db.execute('ALTER TABLE habits ADD COLUMN reminder_time TEXT');
    }
  }

  /// Migrates a v19 database to v20: upgrades `rollcalls` to weekly multi-photo
  /// rollcalls (up to 10 photos stored as JSON in `photo_paths`) and merges
  /// any legacy daily rows into their Monday-keyed week.
  static Future<void> runV20Migration(Database db) async {
    final info = await db.rawQuery('PRAGMA table_info(rollcalls)');
    final existingCols = {
      for (final col in info) col['name']?.toString(),
    };
    if (!existingCols.contains('photo_paths')) {
      await db.execute(
        "ALTER TABLE rollcalls ADD COLUMN photo_paths TEXT NOT NULL DEFAULT '[]'",
      );
    }

    final rows = await db.query('rollcalls', orderBy: 'date_key ASC');
    if (rows.isEmpty) return;

    final grouped = <String, List<Map<String, Object?>>>{};
    for (final row in rows) {
      final rawKey = row['date_key']?.toString() ?? '';
      final parsed = DateTime.tryParse(rawKey);
      final weekKey = parsed != null ? formatWeekKey(parsed) : rawKey;
      grouped.putIfAbsent(weekKey, () => []).add(row);
    }

    for (final entry in grouped.entries) {
      final weekKey = entry.key;
      final groupRows = entry.value;
      final mergedPhotos = <String>[];

      void addPhoto(String? path) {
        if (path == null) return;
        final trimmed = path.trim();
        if (trimmed.isEmpty || mergedPhotos.contains(trimmed)) return;
        if (mergedPhotos.length < kRollcallMaxPhotos) {
          mergedPhotos.add(trimmed);
        }
      }

      for (final r in groupRows) {
        final rawList = r['photo_paths']?.toString();
        if (rawList != null && rawList.startsWith('[')) {
          try {
            for (final item in List<String>.from(jsonDecode(rawList))) {
              addPhoto(item);
            }
          } catch (_) {}
        }
        addPhoto(r['photo_path']?.toString());
        addPhoto(r['selfie_path']?.toString());
      }

      final latest = groupRows.last;
      final alreadyClean = groupRows.length == 1 &&
          latest['date_key'] == weekKey &&
          (latest['photo_paths']?.toString().startsWith('[') ?? false) &&
          latest['photo_paths'] != '[]';
      if (alreadyClean) continue;

      for (final r in groupRows) {
        await db.delete('rollcalls', where: 'id = ?', whereArgs: [r['id']]);
      }

      if (mergedPhotos.isEmpty) continue;
      final consolidated = Map<String, Object?>.from(latest);
      consolidated['date_key'] = weekKey;
      consolidated['photo_path'] = mergedPhotos.first;
      consolidated['photo_paths'] = jsonEncode(mergedPhotos);
      consolidated['selfie_path'] = null;
      await db.insert(
        'rollcalls',
        consolidated,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  /// Migrates a v18 database to v19: adds `rollcalls` table for Locket-style
  /// daily photo check-ins with optional selfie PiP, streak & monthly calendar.
  static Future<void> runV19Migration(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS rollcalls (
        id              TEXT PRIMARY KEY,
        date_key        TEXT NOT NULL UNIQUE,
        photo_path      TEXT NOT NULL,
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
  }

  /// Migrates a v17 database to v18: adds location & weather columns to
  /// `entries` and `entry_replies`, plus `daet_albums.paper_theme` for
  /// Scrapbook paper themes.
  static Future<void> runV18Migration(Database db) async {
    Future<void> addColumnsIfMissing(
      String table,
      Map<String, String> columns,
    ) async {
      final info = await db.rawQuery('PRAGMA table_info($table)');
      final existing = {
        for (final col in info) col['name']?.toString(),
      };
      for (final entry in columns.entries) {
        if (!existing.contains(entry.key)) {
          await db.execute(
            'ALTER TABLE $table ADD COLUMN ${entry.key} ${entry.value}',
          );
        }
      }
    }

    const attachmentCols = {
      'location_name': 'TEXT',
      'location_address': 'TEXT',
      'location_lat': 'REAL',
      'location_lng': 'REAL',
      'weather_id': 'TEXT',
    };
    await addColumnsIfMissing('entries', attachmentCols);
    await addColumnsIfMissing('entry_replies', attachmentCols);
    await addColumnsIfMissing('daet_albums', {
      'paper_theme': "TEXT NOT NULL DEFAULT 'cream'",
    });
  }

  /// Migrates a v16 database to v17: adds `todos.due_time` &
  /// `todos.reminder_minutes_before` and creates `plan_events` for the
  /// Google Calendar-style Plan tab.
  static Future<void> runV17Migration(Database db) async {
    final todoCols = await db.rawQuery('PRAGMA table_info(todos)');
    final hasDueTime = todoCols.any((c) => c['name'] == 'due_time');
    if (!hasDueTime) {
      await db.execute('ALTER TABLE todos ADD COLUMN due_time TEXT');
    }
    final hasReminder =
        todoCols.any((c) => c['name'] == 'reminder_minutes_before');
    if (!hasReminder) {
      await db.execute(
        'ALTER TABLE todos ADD COLUMN reminder_minutes_before INTEGER',
      );
    }

    await db.execute('''
      CREATE TABLE IF NOT EXISTS plan_events (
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
  }

  /// Migrates a v15 database to v16: adds `daet_album_replies` for Scrapbook
  /// Daet Replies and `rpg_gear.perk_id` for Epic/Legendary Gear Bonus Perks.
  static Future<void> runV16Migration(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS daet_album_replies (
        album_id TEXT NOT NULL,
        reply_id TEXT NOT NULL,
        added_at INTEGER NOT NULL,
        PRIMARY KEY (album_id, reply_id),
        FOREIGN KEY (album_id) REFERENCES daet_albums(id) ON DELETE CASCADE,
        FOREIGN KEY (reply_id) REFERENCES entry_replies(id) ON DELETE CASCADE
      )
    ''');

    final gearCols = await db.rawQuery('PRAGMA table_info(rpg_gear)');
    final hasPerkId = gearCols.any((c) => c['name'] == 'perk_id');
    if (!hasPerkId) {
      await db.execute('ALTER TABLE rpg_gear ADD COLUMN perk_id TEXT');
    }
  }

  /// Migrates a v14 database to v15: adds `savings_jars`, `savings_deposits`,
  /// `sleep_logs`, `daet_albums`, and `daet_album_entries`.
  static Future<void> runV15Migration(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS savings_jars (
        id            TEXT PRIMARY KEY,
        title         TEXT NOT NULL,
        target_amount INTEGER NOT NULL,
        saved_amount  INTEGER NOT NULL DEFAULT 0,
        color         INTEGER NOT NULL,
        created_at    INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS savings_deposits (
        id         TEXT PRIMARY KEY,
        jar_id     TEXT NOT NULL,
        amount     INTEGER NOT NULL,
        note       TEXT,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (jar_id) REFERENCES savings_jars(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sleep_logs (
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

    await db.execute('''
      CREATE TABLE IF NOT EXISTS daet_albums (
        id               TEXT PRIMARY KEY,
        title            TEXT NOT NULL,
        description      TEXT,
        cover_image_path TEXT,
        color            INTEGER NOT NULL,
        created_at       INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS daet_album_entries (
        album_id TEXT NOT NULL,
        entry_id TEXT NOT NULL,
        added_at INTEGER NOT NULL,
        PRIMARY KEY (album_id, entry_id),
        FOREIGN KEY (album_id) REFERENCES daet_albums(id) ON DELETE CASCADE,
        FOREIGN KEY (entry_id) REFERENCES entries(id) ON DELETE CASCADE
      )
    ''');
  }

  /// Migrates a v13 database to v14: adds `entries.unlock_at` for Time Capsule
  /// Daets, plus `expense_templates` and `recurring_bills` tables.
  static Future<void> runV14Migration(Database db) async {
    final entryCols = await db.rawQuery('PRAGMA table_info(entries)');
    final hasUnlockAt = entryCols.any((c) => c['name'] == 'unlock_at');
    if (!hasUnlockAt) {
      await db.execute('ALTER TABLE entries ADD COLUMN unlock_at INTEGER');
    }

    await db.execute('''
      CREATE TABLE IF NOT EXISTS expense_templates (
        id          TEXT PRIMARY KEY,
        title       TEXT NOT NULL,
        amount      INTEGER NOT NULL,
        category_id TEXT NOT NULL,
        created_at  INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS recurring_bills (
        id              TEXT PRIMARY KEY,
        title           TEXT NOT NULL,
        amount          INTEGER NOT NULL,
        category_id     TEXT NOT NULL,
        due_day         INTEGER NOT NULL DEFAULT 1,
        last_paid_month TEXT,
        created_at      INTEGER NOT NULL
      )
    ''');
  }

  static const Map<String, int> _rarityOrder = {
    'common': 0,
    'uncommon': 1,
    'rare': 2,
    'epic': 3,
    'secret': 4,
    'legendary': 5,
  };

  /// Migrates a v12 database to v13: adds `rpg_gear.rating`, creates
  /// `codex_discoveries`, and backfills existing plants & gear.
  static Future<void> runV13Migration(Database db) async {
    final gearCols = await db.rawQuery('PRAGMA table_info(rpg_gear)');
    final hasRating = gearCols.any((c) => c['name'] == 'rating');
    if (!hasRating) {
      await db.execute(
        'ALTER TABLE rpg_gear ADD COLUMN rating INTEGER NOT NULL DEFAULT 1',
      );
    }

    await db.execute('''
      CREATE TABLE IF NOT EXISTS codex_discoveries (
        entry_type        TEXT NOT NULL,
        entry_id          TEXT NOT NULL,
        first_unlocked_at INTEGER NOT NULL,
        times_obtained    INTEGER NOT NULL DEFAULT 1,
        best_rarity       TEXT,
        best_rating       INTEGER NOT NULL DEFAULT 1,
        PRIMARY KEY (entry_type, entry_id)
      )
    ''');

    // Backfill harvested plants
    final plantRows = await db.query('harvested_plants');
    final plantAgg = <String, Map<String, dynamic>>{};
    for (final row in plantRows) {
      final speciesId = row['species_id'] as String?;
      if (speciesId == null || speciesId.isEmpty) continue;
      final ts = row['harvested_at'] as int? ?? 0;
      final rarity = row['rarity'] as String? ?? 'common';
      final existing = plantAgg[speciesId];
      if (existing == null) {
        plantAgg[speciesId] = {
          'entry_type': 'plant',
          'entry_id': speciesId,
          'first_unlocked_at': ts,
          'times_obtained': 1,
          'best_rarity': rarity,
          'best_rating': 1,
        };
      } else {
        final prevTs = existing['first_unlocked_at'] as int;
        if (ts > 0 && (prevTs == 0 || ts < prevTs)) {
          existing['first_unlocked_at'] = ts;
        }
        existing['times_obtained'] = (existing['times_obtained'] as int) + 1;
        final prevRank = _rarityOrder[existing['best_rarity']] ?? 0;
        final curRank = _rarityOrder[rarity] ?? 0;
        if (curRank > prevRank) {
          existing['best_rarity'] = rarity;
        }
      }
    }
    for (final entry in plantAgg.values) {
      await db.insert(
        'codex_discoveries',
        entry,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    // Backfill RPG gear & companions
    final gearRows = await db.query('rpg_gear');
    final gearAgg = <String, Map<String, dynamic>>{};
    for (final row in gearRows) {
      final templateId = row['template_id'] as String?;
      if (templateId == null || templateId.isEmpty) continue;
      final slot = row['slot'] as String? ?? 'weapon';
      final entryType = slot == 'companion' ? 'companion' : 'gear';
      final key = '$entryType::$templateId';
      final ts = row['obtained_at'] as int? ?? 0;
      final rarity = row['rarity'] as String? ?? 'common';
      final rating = row['rating'] as int? ?? 1;
      final existing = gearAgg[key];
      if (existing == null) {
        gearAgg[key] = {
          'entry_type': entryType,
          'entry_id': templateId,
          'first_unlocked_at': ts,
          'times_obtained': 1,
          'best_rarity': rarity,
          'best_rating': rating,
        };
      } else {
        final prevTs = existing['first_unlocked_at'] as int;
        if (ts > 0 && (prevTs == 0 || ts < prevTs)) {
          existing['first_unlocked_at'] = ts;
        }
        existing['times_obtained'] = (existing['times_obtained'] as int) + 1;
        final prevRank = _rarityOrder[existing['best_rarity']] ?? 0;
        final curRank = _rarityOrder[rarity] ?? 0;
        if (curRank > prevRank) {
          existing['best_rarity'] = rarity;
        }
        if (rating > (existing['best_rating'] as int)) {
          existing['best_rating'] = rating;
        }
      }
    }
    for (final entry in gearAgg.values) {
      await db.insert(
        'codex_discoveries',
        entry,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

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
