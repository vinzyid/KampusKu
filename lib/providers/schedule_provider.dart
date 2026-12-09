import 'package:flutter/foundation.dart';

import '../models/course.dart';
import '../services/firestore_service.dart';
import '../services/local_db_service.dart';

/// Weekly class schedule: shown on Beranda, Jadwal, the task form and the assistant.
class ScheduleProvider extends ChangeNotifier {
  ScheduleProvider(this._firestore, this._localDb);

  final FirestoreService _firestore;
  final LocalDbService _localDb;

  String? _uid;
  List<Course> _courses = [];
  bool loading = false;
  String? error;

  List<Course> get courses => List.unmodifiable(_courses);

  /// Called by the ProxyProvider whenever the signed-in user changes.
  void bindUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _courses = [];
    if (uid != null) load();
    notifyListeners();
  }

  /// Classes on one weekday, earliest first.
  List<Course> forDay(int weekday) =>
      _courses.where((c) => c.day == weekday).toList()
        ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));

  Map<int, List<Course>> get byDay => {
        for (var day = 1; day <= 7; day++) day: forDay(day),
      };

  int get totalCredits => _courses.fold(0, (sum, c) => sum + c.credits);

  Course? byId(String? id) {
    if (id == null) return null;
    for (final c in _courses) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Cache first for a fast start, then refresh from Firestore.
  Future<void> load() async {
    final uid = _uid;
    if (uid == null) return;
    loading = true;
    error = null;
    _courses = await _localDb.getCourses(uid);
    notifyListeners();

    try {
      final remote = await _firestore.getCourses(uid);
      _courses = remote;
      await _localDb.replaceCourses(uid, remote);
    } catch (e) {
      error = 'Jadwal belum tersinkron. Menampilkan data tersimpan.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<Course> save(Course course) async {
    final uid = _requireUid();
    final Course saved;
    if (course.id.isEmpty) {
      saved = await _firestore.addCourse(uid, course);
      _courses = [..._courses, saved];
    } else {
      await _firestore.updateCourse(uid, course);
      saved = course;
      _courses = [for (final c in _courses) c.id == course.id ? course : c];
    }
    await _localDb.upsertCourse(uid, saved);
    notifyListeners();
    return saved;
  }

  Future<void> delete(String id) async {
    final uid = _requireUid();
    await _firestore.deleteCourse(uid, id);
    await _localDb.deleteCourse(id);
    _courses = _courses.where((c) => c.id != id).toList();
    notifyListeners();
  }

  String _requireUid() {
    final uid = _uid;
    if (uid == null) throw StateError('Belum masuk');
    return uid;
  }
}
