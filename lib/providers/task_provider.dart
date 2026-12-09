import 'package:flutter/foundation.dart';

import '../models/task.dart';
import '../models/task_step.dart';
import '../services/firestore_service.dart';
import '../services/local_db_service.dart';

enum TaskFilter {
  open('Belum selesai'),
  all('Semua'),
  done('Selesai');

  const TaskFilter(this.label);
  final String label;
}

/// Assignments with CRUD on Cloud Firestore and a SQLite cache.
class TaskProvider extends ChangeNotifier {
  TaskProvider(this._firestore, this._localDb);

  final FirestoreService _firestore;
  final LocalDbService _localDb;

  String? _uid;
  List<Task> _tasks = [];
  bool loading = false;
  String? error;

  List<Task> get tasks => List.unmodifiable(_tasks);

  void bindUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _tasks = [];
    if (uid != null) load();
    notifyListeners();
  }

  List<Task> filtered(TaskFilter filter, {String query = ''}) {
    final q = query.trim().toLowerCase();
    return _tasks.where((t) {
      final matchesFilter = switch (filter) {
        TaskFilter.open => !t.isDone,
        TaskFilter.done => t.isDone,
        TaskFilter.all => true,
      };
      final matchesQuery = q.isEmpty ||
          t.title.toLowerCase().contains(q) ||
          t.courseName.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList()
      ..sort(_byUrgency);
  }

  List<Task> get openTasks => _tasks.where((t) => !t.isDone).toList()..sort(_byUrgency);

  /// Open tasks due within [days] days, overdue ones included.
  List<Task> dueWithin(int days) {
    final limit = DateTime.now().add(Duration(days: days));
    return openTasks.where((t) => t.deadline.isBefore(limit)).toList();
  }

  Task? get nearest => openTasks.isEmpty ? null : openTasks.first;

  int get doneCount => _tasks.where((t) => t.isDone).length;

  Task? byId(String id) {
    for (final t in _tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  Future<void> load() async {
    final uid = _uid;
    if (uid == null) return;
    loading = true;
    error = null;
    _tasks = await _localDb.getTasks(uid);
    notifyListeners();

    try {
      final remote = await _firestore.getTasks(uid);
      _tasks = remote;
      await _localDb.replaceTasks(uid, remote);
    } catch (e) {
      error = 'Tugas belum tersinkron. Menampilkan data tersimpan.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<Task> save(Task task) async {
    final uid = _requireUid();
    final Task saved;
    if (task.id.isEmpty) {
      saved = await _firestore.addTask(uid, task);
      _tasks = [..._tasks, saved];
    } else {
      await _firestore.updateTask(uid, task);
      saved = task;
      _tasks = [for (final t in _tasks) t.id == task.id ? task : t];
    }
    await _localDb.upsertTask(uid, saved);
    notifyListeners();
    return saved;
  }

  Future<void> toggleDone(Task task) =>
      save(task.copyWith(isDone: !task.isDone));

  Future<void> setSteps(Task task, List<TaskStep> steps) =>
      save(task.copyWith(steps: steps));

  Future<void> toggleStep(Task task, int index) {
    final steps = [...task.steps];
    steps[index] = steps[index].copyWith(done: !steps[index].done);
    return save(task.copyWith(steps: steps));
  }

  Future<void> delete(String id) async {
    final uid = _requireUid();
    await _firestore.deleteTask(uid, id);
    await _localDb.deleteTask(id);
    _tasks = _tasks.where((t) => t.id != id).toList();
    notifyListeners();
  }

  /// Puts a deleted task back (undo from the snackbar).
  Future<void> restore(Task task) => save(task.copyWith(id: ''));

  static int _byUrgency(Task a, Task b) {
    if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
    final byDate = a.deadline.compareTo(b.deadline);
    if (byDate != 0) return byDate;
    return b.priority.index.compareTo(a.priority.index);
  }

  String _requireUid() {
    final uid = _uid;
    if (uid == null) throw StateError('Belum masuk');
    return uid;
  }
}
