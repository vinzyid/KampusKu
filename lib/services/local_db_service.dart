import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/course.dart';
import '../models/holiday.dart';
import '../models/task.dart';
import '../models/task_step.dart';

/// SQLite cache so the schedule, tasks and holidays open without a network
/// and survive an app restart. The Laravel API stays the source of truth.
class LocalDbService {
  static const _dbName = 'kampusku.db';
  static const _version = 1;

  Database? _db;

  Future<Database> get _database async => _db ??= await _open();

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, _dbName),
      version: _version,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE courses (
            id TEXT PRIMARY KEY,
            uid TEXT NOT NULL,
            name TEXT NOT NULL,
            lecturer TEXT,
            room TEXT,
            day INTEGER NOT NULL,
            start_time TEXT NOT NULL,
            end_time TEXT NOT NULL,
            credits INTEGER,
            color_index INTEGER
          )''');
        await db.execute('''
          CREATE TABLE tasks (
            id TEXT PRIMARY KEY,
            uid TEXT NOT NULL,
            title TEXT NOT NULL,
            deadline INTEGER NOT NULL,
            course_id TEXT,
            course_name TEXT,
            note TEXT,
            priority TEXT,
            is_done INTEGER NOT NULL,
            steps TEXT
          )''');
        await db.execute('''
          CREATE TABLE holidays (
            date TEXT NOT NULL,
            name TEXT NOT NULL,
            year INTEGER NOT NULL,
            is_collective_leave INTEGER NOT NULL,
            PRIMARY KEY (date, name)
          )''');
      },
    );
  }

  // Courses
  Future<List<Course>> getCourses(String uid) async {
    final db = await _database;
    final rows = await db.query('courses', where: 'uid = ?', whereArgs: [uid]);
    return rows
        .map((r) => Course(
              id: r['id'] as String,
              name: r['name'] as String,
              lecturer: r['lecturer'] as String? ?? '',
              room: r['room'] as String? ?? '',
              day: r['day'] as int,
              startTime: r['start_time'] as String,
              endTime: r['end_time'] as String,
              credits: r['credits'] as int? ?? 2,
              colorIndex: r['color_index'] as int? ?? 0,
            ))
        .toList();
  }

  Future<void> replaceCourses(String uid, List<Course> courses) async {
    final db = await _database;
    await db.transaction((txn) async {
      await txn.delete('courses', where: 'uid = ?', whereArgs: [uid]);
      for (final c in courses) {
        await txn.insert('courses', _courseRow(uid, c));
      }
    });
  }

  Future<void> upsertCourse(String uid, Course c) async {
    final db = await _database;
    await db.insert('courses', _courseRow(uid, c),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteCourse(String id) async {
    final db = await _database;
    await db.delete('courses', where: 'id = ?', whereArgs: [id]);
  }

  Map<String, Object?> _courseRow(String uid, Course c) => {
        'id': c.id,
        'uid': uid,
        'name': c.name,
        'lecturer': c.lecturer,
        'room': c.room,
        'day': c.day,
        'start_time': c.startTime,
        'end_time': c.endTime,
        'credits': c.credits,
        'color_index': c.colorIndex,
      };

  // Tasks
  Future<List<Task>> getTasks(String uid) async {
    final db = await _database;
    final rows = await db.query('tasks',
        where: 'uid = ?', whereArgs: [uid], orderBy: 'deadline ASC');
    return rows.map(_taskFromRow).toList();
  }

  Future<void> replaceTasks(String uid, List<Task> tasks) async {
    final db = await _database;
    await db.transaction((txn) async {
      await txn.delete('tasks', where: 'uid = ?', whereArgs: [uid]);
      for (final t in tasks) {
        await txn.insert('tasks', _taskRow(uid, t));
      }
    });
  }

  Future<void> upsertTask(String uid, Task t) async {
    final db = await _database;
    await db.insert('tasks', _taskRow(uid, t),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteTask(String id) async {
    final db = await _database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  Map<String, Object?> _taskRow(String uid, Task t) => {
        'id': t.id,
        'uid': uid,
        'title': t.title,
        'deadline': t.deadline.millisecondsSinceEpoch,
        'course_id': t.courseId,
        'course_name': t.courseName,
        'note': t.note,
        'priority': t.priority.name,
        'is_done': t.isDone ? 1 : 0,
        'steps': jsonEncode(t.steps.map((s) => s.toMap()).toList()),
      };

  Task _taskFromRow(Map<String, Object?> r) {
    final rawSteps = jsonDecode(r['steps'] as String? ?? '[]') as List<dynamic>;
    return Task(
      id: r['id'] as String,
      title: r['title'] as String,
      deadline: DateTime.fromMillisecondsSinceEpoch(r['deadline'] as int),
      courseId: r['course_id'] as String?,
      courseName: r['course_name'] as String? ?? '',
      note: r['note'] as String? ?? '',
      priority: TaskPriority.fromName(r['priority'] as String?),
      isDone: (r['is_done'] as int) == 1,
      steps: rawSteps
          .map((e) => TaskStep.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  // Holidays
  Future<List<Holiday>> getHolidays(int year) async {
    final db = await _database;
    final rows = await db.query('holidays',
        where: 'year = ?', whereArgs: [year], orderBy: 'date ASC');
    return rows
        .map((r) => Holiday(
              date: DateTime.parse(r['date'] as String),
              name: r['name'] as String,
              isCollectiveLeave: (r['is_collective_leave'] as int) == 1,
            ))
        .toList();
  }

  Future<void> saveHolidays(int year, List<Holiday> holidays) async {
    final db = await _database;
    await db.transaction((txn) async {
      await txn.delete('holidays', where: 'year = ?', whereArgs: [year]);
      for (final h in holidays) {
        await txn.insert(
          'holidays',
          {
            'date': h.date.toIso8601String().substring(0, 10),
            'name': h.name,
            'year': year,
            'is_collective_leave': h.isCollectiveLeave ? 1 : 0,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  /// Removes the signed-in user's cache on logout.
  Future<void> clearUser(String uid) async {
    final db = await _database;
    await db.delete('courses', where: 'uid = ?', whereArgs: [uid]);
    await db.delete('tasks', where: 'uid = ?', whereArgs: [uid]);
  }
}
