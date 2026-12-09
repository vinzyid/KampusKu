import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/course.dart';
import '../models/task.dart';
import '../models/user_profile.dart';

/// Cloud Firestore access. Every document lives under users/{uid}.
///
/// users/{uid}                 profil mahasiswa
/// users/{uid}/courses/{id}    jadwal kuliah mingguan
/// users/{uid}/tasks/{id}      tugas
class FirestoreService {
  FirestoreService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _user(String uid) => _db.collection('users').doc(uid);
  CollectionReference<Map<String, dynamic>> _courses(String uid) => _user(uid).collection('courses');
  CollectionReference<Map<String, dynamic>> _tasks(String uid) => _user(uid).collection('tasks');

  // Profil
  Future<UserProfile?> getProfile(String uid) async {
    final snap = await _user(uid).get();
    final data = snap.data();
    return data == null ? null : UserProfile.fromMap(uid, data);
  }

  Future<void> saveProfile(UserProfile profile) => _user(profile.uid).set(
        {...profile.toMap(), 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );

  // Jadwal
  Future<List<Course>> getCourses(String uid) async {
    final snap = await _courses(uid).get();
    return snap.docs.map((d) => Course.fromMap(d.id, d.data())).toList();
  }

  Future<Course> addCourse(String uid, Course course) async {
    final ref = await _courses(uid).add(course.toMap());
    return course.copyWith(id: ref.id);
  }

  Future<void> updateCourse(String uid, Course course) => _courses(uid).doc(course.id).set(course.toMap());

  Future<void> deleteCourse(String uid, String id) => _courses(uid).doc(id).delete();

  // Tugas
  Future<List<Task>> getTasks(String uid) async {
    final snap = await _tasks(uid).orderBy('deadline').get();
    return snap.docs.map((d) => Task.fromMap(d.id, d.data())).toList();
  }

  Future<Task> addTask(String uid, Task task) async {
    final ref = await _tasks(uid).add({
      ...task.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return task.copyWith(id: ref.id);
  }

  Future<void> updateTask(String uid, Task task) => _tasks(uid).doc(task.id).set(
        {...task.toMap(), 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );

  Future<void> deleteTask(String uid, String id) => _tasks(uid).doc(id).delete();
}
