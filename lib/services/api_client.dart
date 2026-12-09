import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'token_storage.dart';

/// Thin JSON client for the KampusKu Laravel API.
/// Adds the Bearer token, a timeout, and readable error messages.
class ApiClient {
  ApiClient(this._baseUrl, this._tokens, {http.Client? client})
      : _client = client ?? http.Client();

  final String Function() _baseUrl;
  final TokenStorage _tokens;
  final http.Client _client;

  /// Called when the server rejects the token, so the app can sign out.
  void Function()? onUnauthorized;

  Future<dynamic> get(String path) => _send('GET', path);
  Future<dynamic> post(String path, [Object? body, Duration? timeout]) =>
      _send('POST', path, body: body, timeout: timeout);
  Future<dynamic> put(String path, Object? body) => _send('PUT', path, body: body);
  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(String method, String path, {Object? body, Duration? timeout}) async {
    final token = await _tokens.read();
    final request = http.Request(method, Uri.parse('${_baseUrl()}$path'))
      ..headers.addAll({
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      });
    if (body != null) request.body = jsonEncode(body);

    final http.Response response;
    try {
      final streamed = await _client.send(request).timeout(timeout ?? ApiConfig.requestTimeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const ApiException('Server terlalu lama merespons', isNetwork: true);
    } on SocketException {
      throw const ApiException(
        'Server KampusKu tidak terjangkau. Periksa koneksi atau alamat server.',
        isNetwork: true,
      );
    } on http.ClientException {
      throw const ApiException('Koneksi ke server terputus', isNetwork: true);
    }

    final decoded = _decode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) return decoded;

    if (response.statusCode == 401 && token != null) onUnauthorized?.call();
    throw ApiException(_message(decoded, response.statusCode), statusCode: response.statusCode);
  }

  dynamic _decode(String body) {
    if (body.isEmpty) return null;
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }

  /// Laravel validation errors look like {message, errors: {field: [text]}}.
  String _message(dynamic body, int status) {
    if (body is Map<String, dynamic>) {
      final errors = body['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) return first.first.toString();
      }
      final message = body['message'];
      if (message is String && message.isNotEmpty) return message;
    }
    return switch (status) {
      401 => 'Sesi berakhir, silakan masuk lagi',
      404 => 'Data tidak ditemukan',
      429 => 'Terlalu banyak permintaan, tunggu sebentar',
      >= 500 => 'Server sedang bermasalah',
      _ => 'Permintaan gagal ($status)',
    };
  }
}

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.isNetwork = false});

  final String message;
  final int? statusCode;
  final bool isNetwork;

  @override
  String toString() => message;
}
