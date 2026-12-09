import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusku/core/utils/date_helper.dart';
import 'package:kampusku/core/utils/validators.dart';
import 'package:kampusku/models/course.dart';
import 'package:kampusku/models/holiday.dart';
import 'package:kampusku/models/task.dart';
import 'package:kampusku/models/task_step.dart';
import 'package:kampusku/routes.dart';

void main() {
  group('Holiday.fromJson', () {
    test('parses an unpadded date from the API', () {
      final h = Holiday.fromJson({
        'tanggal': '2026-01-1',
        'keterangan': 'Tahun Baru 2026 Masehi',
        'is_cuti': false,
      });
      expect(h.date, DateTime(2026, 1, 1));
      expect(h.name, 'Tahun Baru 2026 Masehi');
      expect(h.isCollectiveLeave, isFalse);
    });

    test('rejects an invalid date', () {
      expect(() => Holiday.fromJson({'tanggal': 'besok'}), throwsFormatException);
    });
  });

  group('Course', () {
    test('round-trips through toJson and fromJson', () {
      const course = Course(
        id: 'c1',
        name: 'Pemrograman Mobile',
        lecturer: 'Bu Dosen',
        room: 'Lab 3',
        day: 3,
        startTime: '07:30',
        endTime: '09:10',
        credits: 3,
        colorIndex: 2,
      );
      final copy = Course.fromMap('c1', course.toMap());
      expect(copy.name, course.name);
      expect(copy.dayName, 'Rabu');
      expect(copy.startMinutes, 450);
      expect(copy.credits, 3);
    });
  });

  group('Task', () {
    test('reads a Firestore document with a Timestamp deadline', () {
      final deadline = DateTime(2026, 12, 12, 23, 59);
      final task = Task.fromMap('t7', {
        'title': 'Laporan ERD',
        'courseId': 'c3',
        'courseName': 'Basis Data',
        'deadline': Timestamp.fromDate(deadline),
        'priority': 'high',
        'isDone': false,
        'steps': [
          {'title': 'Gambar ERD', 'minutes': 60, 'done': true},
        ],
      });
      expect(task.id, 't7');
      expect(task.courseId, 'c3');
      expect(task.deadline, deadline);
      expect(task.priority, TaskPriority.high);
      expect(task.doneSteps, 1);
      expect((task.toMap()['deadline'] as Timestamp).toDate(), deadline);
    });

    test('is overdue only when open and past the deadline', () {
      final past = DateTime.now().subtract(const Duration(hours: 2));
      final task = Task(id: 't1', title: 'Laporan', deadline: past);
      expect(task.isOverdue, isTrue);
      expect(task.copyWith(isDone: true).isOverdue, isFalse);
    });

    test('counts finished steps', () {
      final task = Task(
        id: 't1',
        title: 'Makalah',
        deadline: DateTime.now(),
        steps: const [
          TaskStep(title: 'Cari referensi', minutes: 30, done: true),
          TaskStep(title: 'Tulis draf', minutes: 90),
        ],
      );
      expect(task.doneSteps, 1);
    });
  });

  group('DateHelper', () {
    test('labels deadlines relative to now', () {
      final now = DateTime(2026, 12, 9, 10);
      expect(DateHelper.deadlineLabel(DateTime(2026, 12, 10, 23, 59), now: now), 'Besok');
      expect(DateHelper.deadlineLabel(DateTime(2026, 12, 14, 8), now: now), '5 hari lagi');
      expect(DateHelper.deadlineLabel(DateTime(2026, 12, 7), now: now), 'Terlambat 2 hari');
    });

    test('converts clock time to minutes', () {
      expect(DateHelper.minutesOf('13:20'), 800);
      expect(DateHelper.formatTime(7, 5), '07:05');
    });
  });

  group('Validators', () {
    test('checks email, password, and NIM', () {
      expect(Validators.email('mahasiswa@kampus.ac.id'), isNull);
      expect(Validators.email('bukan-email'), isNotNull);
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.nim('2341720001'), isNull);
      expect(Validators.nim('12ab'), isNotNull);
    });
  });

  group('TaskFormArgs.fromSharedText', () {
    test('uses the first line as title and keeps the full text as note', () {
      final args = TaskFormArgs.fromSharedText('Tugas: Analisis risiko\nTenggat: 14 Des');
      expect(args.title, 'Analisis risiko');
      expect(args.note, 'Tugas: Analisis risiko\nTenggat: 14 Des');
    });

    test('a short single line becomes only the title', () {
      final args = TaskFormArgs.fromSharedText('  Kuis Basis Data  ');
      expect(args.title, 'Kuis Basis Data');
      expect(args.note, isNull);
    });
  });
}
