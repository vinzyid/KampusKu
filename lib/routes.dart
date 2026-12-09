import 'package:flutter/material.dart';

import 'models/course.dart';
import 'models/task.dart';
import 'screens/assistant/assistant_screen.dart';
import 'screens/auth/auth_gate.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/schedule/course_form_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/tasks/task_detail_screen.dart';
import 'screens/tasks/task_form_screen.dart';

/// Named routes. Pages that need data read it from RouteSettings.arguments.
class AppRoutes {
  AppRoutes._();

  static const root = '/';
  static const login = '/login';
  static const register = '/register';
  static const courseForm = '/course-form';
  static const taskForm = '/task-form';
  static const taskDetail = '/task-detail';
  static const assistant = '/assistant';
  static const profile = '/profile';
  static const settings = '/settings';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final args = settings.arguments;
    final Widget page = switch (settings.name) {
      root => const AuthGate(),
      login => const LoginScreen(),
      register => const RegisterScreen(),
      courseForm => CourseFormScreen(initial: args is Course ? args : null),
      taskForm => TaskFormScreen(args: args is TaskFormArgs ? args : const TaskFormArgs()),
      taskDetail => TaskDetailScreen(taskId: args as String),
      assistant => AssistantScreen(initialPrompt: args is String ? args : null),
      profile => const ProfileScreen(),
      AppRoutes.settings => const SettingsScreen(),
      _ => const AuthGate(),
    };
    return MaterialPageRoute(builder: (_) => page, settings: settings);
  }
}

/// Arguments for the task form: an existing task to edit, or a course to preselect.
class TaskFormArgs {
  const TaskFormArgs({this.task, this.courseId});

  final Task? task;
  final String? courseId;
}
