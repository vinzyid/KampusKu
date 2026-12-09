import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/utils/date_helper.dart';
import '../models/holiday.dart';
import '../models/task.dart';

/// Implicit intents (Job 7). The app asks Android for "any app that can do
/// this" instead of naming a specific app:
/// - ACTION_SEND with a chooser to share a task (like ShareCompat.IntentBuilder)
/// - ACTION_VIEW with an https URI to open a web page
/// - ACTION_VIEW with a geo: URI to show a place on a map
/// It also reads text that another app shared to KampusKu through the
/// ACTION_SEND intent filter declared in AndroidManifest.xml.
class IntentService {
  IntentService._();

  static const channel = MethodChannel('kampusku/intent');

  /// Campus shown by "Lokasi kampus di peta".
  static const campus = 'Fakultas Teknik Universitas Negeri Yogyakarta';

  static Future<void> shareTask(Task task) {
    final lines = [
      'Tugas: ${task.title}',
      if (task.courseName.isNotEmpty) 'Mata kuliah: ${task.courseName}',
      'Tenggat: ${DateHelper.dateTime(task.deadline)}',
      'Prioritas: ${task.priority.label}',
      if (task.steps.isNotEmpty)
        'Langkah selesai: ${task.doneSteps} dari ${task.steps.length}',
      if (task.note.isNotEmpty) 'Catatan: ${task.note}',
      '',
      'Dibagikan dari KampusKu',
    ];
    return SharePlus.instance.share(
      ShareParams(text: lines.join('\n'), subject: task.title),
    );
  }

  /// Opens a web search about the holiday in the browser.
  static Future<bool> openHoliday(Holiday holiday) {
    final uri = Uri.https('www.google.com', '/search', {
      'q': '${holiday.name} ${holiday.date.year}',
    });
    return _open(uri);
  }

  /// Shows [place] in a map app, or in the browser when no map app exists.
  static Future<bool> openMap(String place) async {
    final geo = Uri.parse('geo:0,0?q=${Uri.encodeComponent(place)}');
    if (await _open(geo)) return true;
    return _open(
      Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': place,
      }),
    );
  }

  /// Text shared to KampusKu from another app, or null. Reading it clears it.
  static Future<String?> takeSharedText() async {
    try {
      return await channel.invokeMethod<String>('takeSharedText');
    } on MissingPluginException {
      return null; // not running on Android
    }
  }

  static Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      return false;
    }
  }
}
