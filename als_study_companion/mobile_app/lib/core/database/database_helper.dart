import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:shared_core/shared_core.dart';

/// SQLite database helper — singleton for offline-first data storage.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, DbConstants.databaseName);

    return await openDatabase(
      path,
      version: DbConstants.databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Users table
    await db.execute('''
      CREATE TABLE ${DbConstants.tableUsers} (
        id TEXT PRIMARY KEY,
        email TEXT NOT NULL,
        full_name TEXT NOT NULL,
        role TEXT NOT NULL,
        profile_picture_url TEXT,
        als_center_id TEXT,
        is_active INTEGER DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        first_name TEXT,
        last_name TEXT,
        student_id_number TEXT,
        date_of_birth TEXT,
        age INTEGER,
        phone_number TEXT,
        occupation TEXT,
        last_school_attended TEXT,
        last_year_attended TEXT,
        email_verified INTEGER DEFAULT 0,
        teacher_verified INTEGER DEFAULT 0
      )
    ''');

    // Students table
    await db.execute('''
      CREATE TABLE ${DbConstants.tableStudents} (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        teacher_id TEXT,
        als_center_id TEXT,
        learner_reference_number TEXT NOT NULL,
        grade_level TEXT NOT NULL,
        enrollment_date TEXT NOT NULL,
        is_active INTEGER DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES ${DbConstants.tableUsers}(id)
      )
    ''');

    // Teachers table
    await db.execute('''
      CREATE TABLE ${DbConstants.tableTeachers} (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        als_center_id TEXT,
        employee_id TEXT NOT NULL,
        specialization TEXT NOT NULL,
        assigned_student_ids TEXT,
        is_active INTEGER DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES ${DbConstants.tableUsers}(id)
      )
    ''');

    // Lessons table
    await db.execute('''
      CREATE TABLE ${DbConstants.tableLessons} (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        subject TEXT NOT NULL,
        grade_level TEXT NOT NULL,
        video_url TEXT,
        study_guide_url TEXT,
        thumbnail_url TEXT,
        teacher_id TEXT NOT NULL,
        duration_minutes INTEGER DEFAULT 0,
        order_index INTEGER DEFAULT 0,
        sync_status TEXT DEFAULT 'synced',
        is_published INTEGER DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Quizzes table
    await db.execute('''
      CREATE TABLE ${DbConstants.tableQuizzes} (
        id TEXT PRIMARY KEY,
        lesson_id TEXT NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        time_limit_minutes INTEGER DEFAULT 30,
        passing_score INTEGER DEFAULT 75,
        total_questions INTEGER DEFAULT 0,
        teacher_id TEXT NOT NULL,
        sync_status TEXT DEFAULT 'synced',
        is_published INTEGER DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (lesson_id) REFERENCES ${DbConstants.tableLessons}(id)
      )
    ''');

    // Questions table
    await db.execute('''
      CREATE TABLE ${DbConstants.tableQuestions} (
        id TEXT PRIMARY KEY,
        quiz_id TEXT NOT NULL,
        question_text TEXT NOT NULL,
        options TEXT NOT NULL,
        correct_option_index INTEGER NOT NULL,
        explanation TEXT,
        order_index INTEGER DEFAULT 0,
        sync_status TEXT DEFAULT 'synced',
        created_at TEXT NOT NULL,
        FOREIGN KEY (quiz_id) REFERENCES ${DbConstants.tableQuizzes}(id)
      )
    ''');

    // Quiz Results table
    await db.execute('''
      CREATE TABLE quiz_results (
        id TEXT PRIMARY KEY,
        quiz_id TEXT NOT NULL,
        student_id TEXT NOT NULL,
        lesson_id TEXT NOT NULL,
        score INTEGER NOT NULL,
        total_questions INTEGER NOT NULL,
        passed INTEGER NOT NULL,
        completed_at TEXT NOT NULL,
        sync_status TEXT DEFAULT 'synced'
      )
    ''');

    // Student Progress table
    await db.execute('''
      CREATE TABLE ${DbConstants.tableProgress} (
        id TEXT PRIMARY KEY,
        student_id TEXT NOT NULL,
        lesson_id TEXT NOT NULL,
        quiz_id TEXT,
        progress_percent REAL DEFAULT 0.0,
        quiz_score INTEGER,
        time_spent_minutes INTEGER DEFAULT 0,
        sync_status TEXT DEFAULT 'synced',
        last_accessed_at TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Sessions table
    await db.execute('''
      CREATE TABLE ${DbConstants.tableSessions} (
        id TEXT PRIMARY KEY,
        teacher_id TEXT NOT NULL,
        title TEXT NOT NULL,
        description TEXT,
        lesson_id TEXT,
        location TEXT,
        scheduled_at TEXT NOT NULL,
        duration_minutes INTEGER DEFAULT 60,
        student_ids TEXT,
        is_completed INTEGER DEFAULT 0,
        sync_status TEXT DEFAULT 'synced',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Downloads table
    await db.execute('''
      CREATE TABLE ${DbConstants.tableDownloads} (
        id TEXT PRIMARY KEY,
        lesson_id TEXT NOT NULL,
        student_id TEXT NOT NULL,
        local_file_path TEXT,
        download_progress REAL DEFAULT 0.0,
        status TEXT DEFAULT 'notDownloaded',
        file_size_bytes INTEGER DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Announcements table
    await db.execute('''
      CREATE TABLE ${DbConstants.tableAnnouncements} (
        id TEXT PRIMARY KEY,
        author_id TEXT NOT NULL,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        target_role TEXT,
        als_center_id TEXT,
        is_active INTEGER DEFAULT 1,
        sync_status TEXT DEFAULT 'synced',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // ALS Centers table
    await db.execute('''
      CREATE TABLE ${DbConstants.tableAlsCenters} (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        address TEXT NOT NULL,
        region TEXT NOT NULL,
        contact_number TEXT,
        head_teacher_id TEXT,
        is_active INTEGER DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      final cols = [
        'firstName TEXT',
        'lastName TEXT',
        'studentIdNumber TEXT',
        'dateOfBirth TEXT',
        'age INTEGER',
        'phoneNumber TEXT',
        'occupation TEXT',
        'lastSchoolAttended TEXT',
        'lastYearAttended TEXT',
      ];
      for (final col in cols) {
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} ADD COLUMN $col',
        );
      }
    }
    if (oldVersion < 3) {
      await db.execute(
        'ALTER TABLE ${DbConstants.tableUsers} ADD COLUMN emailVerified INTEGER DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE ${DbConstants.tableUsers} ADD COLUMN teacherVerified INTEGER DEFAULT 0',
      );
    }
    if (oldVersion < 4) {
      // Migration to snake_case for all columns in users table.
      // RENAME COLUMN requires SQLite 3.25.0+ (Android API 30+, iOS 14+).
      // If it fails on an older device the catch block logs the error and
      // marks a flag so the app can prompt the user to reinstall rather than
      // silently operating with broken column names.
      try {
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} RENAME COLUMN fullName TO full_name',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} RENAME COLUMN profilePictureUrl TO profile_picture_url',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} RENAME COLUMN alsCenterId TO als_center_id',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} RENAME COLUMN isActive TO is_active',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} RENAME COLUMN createdAt TO created_at',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} RENAME COLUMN updatedAt TO updated_at',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} RENAME COLUMN firstName TO first_name',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} RENAME COLUMN lastName TO last_name',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} RENAME COLUMN studentIdNumber TO student_id_number',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} RENAME COLUMN dateOfBirth TO date_of_birth',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} RENAME COLUMN phoneNumber TO phone_number',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} RENAME COLUMN lastSchoolAttended TO last_school_attended',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} RENAME COLUMN lastYearAttended TO last_year_attended',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} RENAME COLUMN emailVerified TO email_verified',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} RENAME COLUMN teacherVerified TO teacher_verified',
        );
      } catch (e) {
        // Log clearly — a silent swallow here means the app runs with wrong
        // column names and every subsequent DB read/write will be broken.
        debugPrint(
          'MIGRATION v4 FAILED: RENAME COLUMN unsupported on this SQLite version. '
          'User may need to reinstall the app to get a fresh schema. Error: $e',
        );
        // Re-throw so the caller (sqflite) knows the upgrade did not complete,
        // which prevents the version number from advancing and avoids partial state.
        rethrow;
      }
    }
    if (oldVersion < 5) {
      try {
        await db.execute(
          'ALTER TABLE ${DbConstants.tableAlsCenters} ADD COLUMN contact_number TEXT',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableAlsCenters} ADD COLUMN head_teacher_id TEXT',
        );
      } catch (e) {
        // If they already exist or table doesn't exist, ignore
      }
    }
    if (oldVersion < 6) {
      try {
        await db.execute(
          'ALTER TABLE ${DbConstants.tableSessions} ADD COLUMN sync_status TEXT DEFAULT \'synced\'',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableAnnouncements} ADD COLUMN sync_status TEXT DEFAULT \'synced\'',
        );
      } catch (e) {
        // ignore if already exists
      }
    }
    if (oldVersion < 7) {
      // Add dedicated employee_id column for teachers.
      // Previously teacher employee IDs were incorrectly stored in student_id_number.
      // Back-fill from student_id_number for teacher rows, then clear the overlap.
      try {
        await db.execute(
          'ALTER TABLE ${DbConstants.tableUsers} ADD COLUMN employee_id TEXT',
        );
        await db.execute('''UPDATE ${DbConstants.tableUsers}
             SET employee_id = student_id_number,
                 student_id_number = NULL
             WHERE role = 'teacher'
               AND student_id_number IS NOT NULL
               AND employee_id IS NULL''');
      } catch (e) {
        debugPrint('Migration v7 (add employee_id) failed: $e');
        rethrow;
      }
    }
    if (oldVersion < 8) {
      try {
        await db.execute(
          'ALTER TABLE ${DbConstants.tableAnnouncements} RENAME COLUMN authorId TO author_id',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableAnnouncements} RENAME COLUMN targetRole TO target_role',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableAnnouncements} RENAME COLUMN alsCenterId TO als_center_id',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableAnnouncements} RENAME COLUMN isActive TO is_active',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableAnnouncements} RENAME COLUMN createdAt TO created_at',
        );
        await db.execute(
          'ALTER TABLE ${DbConstants.tableAnnouncements} RENAME COLUMN updatedAt TO updated_at',
        );
      } catch (e) {
        debugPrint('Migration v8 (announcements snake_case) failed: $e');
      }
      try {
        // Also fix any progress table discrepancies if they exist from older migrations
        await db.execute(
          'ALTER TABLE ${DbConstants.tableProgress} ADD COLUMN sync_status TEXT DEFAULT \'synced\'',
        );
      } catch (_) {}
    }
    if (oldVersion < 9) {
      // Migration to fix progress and downloads table column names
      try {
        // Check if old camelCase columns exist in progress table
        final progressCols = await db.rawQuery(
          'PRAGMA table_info(${DbConstants.tableProgress})',
        );
        final progressColNames = progressCols
            .map((c) => c['name'] as String)
            .toList();

        if (progressColNames.contains('studentId')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableProgress} RENAME COLUMN studentId TO student_id',
          );
        }
        if (progressColNames.contains('lessonId')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableProgress} RENAME COLUMN lessonId TO lesson_id',
          );
        }
        if (progressColNames.contains('quizId')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableProgress} RENAME COLUMN quizId TO quiz_id',
          );
        }
        if (progressColNames.contains('progressPercent')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableProgress} RENAME COLUMN progressPercent TO progress_percent',
          );
        }
        if (progressColNames.contains('quizScore')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableProgress} RENAME COLUMN quizScore TO quiz_score',
          );
        }
        if (progressColNames.contains('timeSpentMinutes')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableProgress} RENAME COLUMN timeSpentMinutes TO time_spent_minutes',
          );
        }
        if (progressColNames.contains('syncStatus')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableProgress} RENAME COLUMN syncStatus TO sync_status',
          );
        }
        if (progressColNames.contains('lastAccessedAt')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableProgress} RENAME COLUMN lastAccessedAt TO last_accessed_at',
          );
        }
        if (progressColNames.contains('createdAt')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableProgress} RENAME COLUMN createdAt TO created_at',
          );
        }
        if (progressColNames.contains('updatedAt')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableProgress} RENAME COLUMN updatedAt TO updated_at',
          );
        }
      } catch (e) {
        debugPrint('Migration v9 (progress snake_case) failed: $e');
      }

      try {
        // Check if old camelCase columns exist in downloads table
        final downloadCols = await db.rawQuery(
          'PRAGMA table_info(${DbConstants.tableDownloads})',
        );
        final downloadColNames = downloadCols
            .map((c) => c['name'] as String)
            .toList();

        if (downloadColNames.contains('lessonId')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableDownloads} RENAME COLUMN lessonId TO lesson_id',
          );
        }
        if (downloadColNames.contains('studentId')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableDownloads} RENAME COLUMN studentId TO student_id',
          );
        }
        if (downloadColNames.contains('localFilePath')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableDownloads} RENAME COLUMN localFilePath TO local_file_path',
          );
        }
        if (downloadColNames.contains('downloadProgress')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableDownloads} RENAME COLUMN downloadProgress TO download_progress',
          );
        }
        if (downloadColNames.contains('fileSizeBytes')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableDownloads} RENAME COLUMN fileSizeBytes TO file_size_bytes',
          );
        }
        if (downloadColNames.contains('createdAt')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableDownloads} RENAME COLUMN createdAt TO created_at',
          );
        }
        if (downloadColNames.contains('updatedAt')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableDownloads} RENAME COLUMN updatedAt TO updated_at',
          );
        }
      } catch (e) {
        debugPrint('Migration v9 (downloads snake_case) failed: $e');
      }
    }
    if (oldVersion < 10) {
      // Add sync_status column to questions table
      try {
        await db.execute(
          'ALTER TABLE ${DbConstants.tableQuestions} ADD COLUMN sync_status TEXT DEFAULT \'synced\'',
        );
      } catch (e) {
        debugPrint('Migration v10 (questions sync_status) failed: $e');
      }
      // Also fix any old camelCase columns in questions table
      try {
        final questionCols = await db.rawQuery(
          'PRAGMA table_info(${DbConstants.tableQuestions})',
        );
        final questionColNames = questionCols
            .map((c) => c['name'] as String)
            .toList();

        if (questionColNames.contains('quizId')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableQuestions} RENAME COLUMN quizId TO quiz_id',
          );
        }
        if (questionColNames.contains('questionText')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableQuestions} RENAME COLUMN questionText TO question_text',
          );
        }
        if (questionColNames.contains('correctOptionIndex')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableQuestions} RENAME COLUMN correctOptionIndex TO correct_option_index',
          );
        }
        if (questionColNames.contains('orderIndex')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableQuestions} RENAME COLUMN orderIndex TO order_index',
          );
        }
        if (questionColNames.contains('createdAt')) {
          await db.execute(
            'ALTER TABLE ${DbConstants.tableQuestions} RENAME COLUMN createdAt TO created_at',
          );
        }
      } catch (e) {
        debugPrint('Migration v10 (questions snake_case) failed: $e');
      }
    }
    if (oldVersion < 11) {
      // Create quiz_results table
      try {
        await db.execute('''
          CREATE TABLE quiz_results (
            id TEXT PRIMARY KEY,
            quiz_id TEXT NOT NULL,
            student_id TEXT NOT NULL,
            lesson_id TEXT NOT NULL,
            score INTEGER NOT NULL,
            total_questions INTEGER NOT NULL,
            passed INTEGER NOT NULL,
            completed_at TEXT NOT NULL,
            sync_status TEXT DEFAULT 'synced'
          )
        ''');
      } catch (e) {
        debugPrint('Migration v11 (quiz_results) failed: $e');
      }
    }
    if (oldVersion < 12) {
      // Add location column to sessions table
      try {
        await db.execute(
          'ALTER TABLE ${DbConstants.tableSessions} ADD COLUMN location TEXT',
        );
      } catch (e) {
        debugPrint('Migration v12 (sessions location) failed: $e');
      }
    }
  }

  // Generic CRUD operations

  Future<int> insert(String table, Map<String, dynamic> data) async {
    final db = await database;

    // Convert boolean values to integers (1/0) for SQLite compatibility
    final processedData = Map<String, dynamic>.from(data);
    processedData.forEach((key, value) {
      if (value is bool) {
        processedData[key] = value ? 1 : 0;
      }
    });

    return await db.insert(
      table,
      processedData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> queryAll(String table) async {
    final db = await database;
    return await db.query(table);
  }

  Future<List<Map<String, dynamic>>> queryWhere(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
    String? orderBy,
    int? limit,
  }) async {
    final db = await database;
    return await db.query(
      table,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
      limit: limit,
    );
  }

  Future<Map<String, dynamic>?> queryById(String table, String id) async {
    final db = await database;
    final results = await db.query(table, where: 'id = ?', whereArgs: [id]);
    return results.isNotEmpty ? results.first : null;
  }

  Future<int> update(String table, Map<String, dynamic> data, String id) async {
    final db = await database;
    return await db.update(table, data, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> delete(String table, String id) async {
    final db = await database;
    return await db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteAll(String table) async {
    final db = await database;
    return await db.delete(table);
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
