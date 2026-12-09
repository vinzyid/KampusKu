import 'package:flutter/material.dart';

import '../../routes.dart';
import '../../services/intent_service.dart';
import '../../widgets/app_drawer.dart';
import '../holidays/holidays_tab.dart';
import '../schedule/schedule_tab.dart';
import '../tasks/tasks_tab.dart';
import 'dashboard_tab.dart';

/// Main screen after login: four tabs plus a drawer.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _titles = ['Beranda', 'Jadwal kuliah', 'Tugas', 'Hari libur nasional'];

  void _select(int index) => setState(() => _index = index);

  @override
  void initState() {
    super.initState();
    // Job 7: text shared to KampusKu from another app opens a new task form.
    IntentService.channel.setMethodCallHandler((call) async {
      if (call.method == 'sharedTextAvailable') await _openSharedText();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _openSharedText());
  }

  @override
  void dispose() {
    IntentService.channel.setMethodCallHandler(null);
    super.dispose();
  }

  Future<void> _openSharedText() async {
    final text = await IntentService.takeSharedText();
    if (text == null || !mounted) return;
    _select(2);
    await Navigator.pushNamed(context, AppRoutes.taskForm, arguments: TaskFormArgs.fromSharedText(text));
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      DashboardTab(onOpenTab: _select),
      const ScheduleTab(),
      const TasksTab(),
      const HolidaysTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          IconButton(
            tooltip: 'Asisten belajar',
            icon: const Icon(Icons.chat_bubble_outline),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.assistant),
          ),
          const SizedBox(width: 4),
        ],
      ),
      drawer: AppDrawer(onSelectTab: _select),
      body: IndexedStack(index: _index, children: tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: 'Beranda'),
          NavigationDestination(
              icon: Icon(Icons.calendar_view_week_outlined),
              selectedIcon: Icon(Icons.calendar_view_week),
              label: 'Jadwal'),
          NavigationDestination(icon: Icon(Icons.checklist_outlined), selectedIcon: Icon(Icons.checklist), label: 'Tugas'),
          NavigationDestination(icon: Icon(Icons.event_outlined), selectedIcon: Icon(Icons.event), label: 'Libur'),
        ],
      ),
    );
  }
}
