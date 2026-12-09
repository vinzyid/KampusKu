import '../models/course.dart';
import '../models/task.dart';
import 'api_client.dart';

/// Schedule and task CRUD on the Laravel API (stored in PostgreSQL).
class RemoteDataService {
  RemoteDataService(this._api);

  final ApiClient _api;

  // Courses
  Future<List<Course>> getCourses() async {
    final body = await _api.get('/api/courses') as Map<String, dynamic>;
    return _list(body).map(Course.fromJson).toList();
  }

  Future<Course> addCourse(Course course) async =>
      Course.fromJson(_data(await _api.post('/api/courses', course.toJson())));

  Future<Course> updateCourse(Course course) async =>
      Course.fromJson(_data(await _api.put('/api/courses/${course.id}', course.toJson())));

  Future<void> deleteCourse(String id) => _api.delete('/api/courses/$id');

  // Tasks
  Future<List<Task>> getTasks() async {
    final body = await _api.get('/api/tasks') as Map<String, dynamic>;
    return _list(body).map(Task.fromJson).toList();
  }

  Future<Task> addTask(Task task) async =>
      Task.fromJson(_data(await _api.post('/api/tasks', task.toJson())));

  Future<Task> updateTask(Task task) async =>
      Task.fromJson(_data(await _api.put('/api/tasks/${task.id}', task.toJson())));

  Future<void> deleteTask(String id) => _api.delete('/api/tasks/$id');

  List<Map<String, dynamic>> _list(Map<String, dynamic> body) =>
      (body['data'] as List<dynamic>).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  Map<String, dynamic> _data(dynamic body) =>
      Map<String, dynamic>.from((body as Map<String, dynamic>)['data'] as Map);
}
