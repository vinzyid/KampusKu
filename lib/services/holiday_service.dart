import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/holiday.dart';
import 'local_db_service.dart';

/// Fetches national holidays over HTTPS and caches them in SQLite.
class HolidayService {
  HolidayService(this._localDb, {http.Client? client})
      : _client = client ?? http.Client();

  final LocalDbService _localDb;
  final http.Client _client;

  /// Returns holidays for [year]. Falls back to the cached copy when offline.
  Future<HolidayResult> fetch(int year) async {
    try {
      final uri = Uri.parse(ApiConfig.holidayApiUrl)
          .replace(queryParameters: {'year': '$year'});
      final response =
          await _client.get(uri).timeout(ApiConfig.requestTimeout);

      if (response.statusCode != 200) {
        throw HolidayException('Server libur membalas ${response.statusCode}');
      }

      final list = jsonDecode(response.body) as List<dynamic>;
      final holidays = list
          .map((e) => Holiday.fromJson(Map<String, dynamic>.from(e as Map)))
          .where((h) => h.date.year == year)
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));

      await _localDb.saveHolidays(year, holidays);
      return HolidayResult(holidays, fromCache: false);
    } on TimeoutException {
      return _fromCache(year, 'Waktu permintaan habis');
    } on SocketException {
      return _fromCache(year, 'Tidak ada koneksi internet');
    } on HolidayException catch (e) {
      return _fromCache(year, e.message);
    } on FormatException {
      return _fromCache(year, 'Format data libur tidak dikenali');
    }
  }

  Future<HolidayResult> _fromCache(int year, String reason) async {
    final cached = await _localDb.getHolidays(year);
    if (cached.isEmpty) throw HolidayException(reason);
    return HolidayResult(cached, fromCache: true, note: reason);
  }
}

class HolidayResult {
  const HolidayResult(this.holidays, {required this.fromCache, this.note});

  final List<Holiday> holidays;
  final bool fromCache;
  final String? note;
}

class HolidayException implements Exception {
  const HolidayException(this.message);
  final String message;

  @override
  String toString() => message;
}
