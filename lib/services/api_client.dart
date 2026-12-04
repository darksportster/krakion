import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.message, {this.offline = false});

  final String message;
  final bool offline;

  @override
  String toString() => message;
}

class KrakionApiClient {
  KrakionApiClient({
    http.Client? client,
    this.baseUrl = 'https://krillion.game',
    required this.getPlayerId,
    required this.setPlayerId,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;
  final Future<String> Function() getPlayerId;
  final Future<void> Function(String id) setPlayerId;

  Future<Map<String, dynamic>> get(String path) => _request(path);

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> data,
  ) =>
      _request(path, data: data);

  Future<Map<String, dynamic>> _request(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    final playerId = await getPlayerId();
    final headers = <String, String>{
      'X-Player-Id': playerId,
      if (data != null) 'Content-Type': 'application/json',
    };
    final uri = Uri.parse('$baseUrl/api/$path');

    http.Response response;
    try {
      final future = data == null
          ? _client.get(uri, headers: headers)
          : _client.post(uri, headers: headers, body: jsonEncode(data));
      response = await future.timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw ApiException(
        'No connection. Check your signal and retry.',
        offline: true,
      );
    } on SocketException {
      throw ApiException(
        'No connection. Check your signal and retry.',
        offline: true,
      );
    } on http.ClientException {
      throw ApiException(
        'No connection. Check your signal and retry.',
        offline: true,
      );
    }

    Map<String, dynamic> body = {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          body = decoded;
        }
      } catch (_) {}
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        body['error']?.toString() ?? 'The signal is lost. Please retry.',
      );
    }

    if (path == 'start' && body['playerId'] is String) {
      await setPlayerId(body['playerId'] as String);
    }

    return body;
  }

  void dispose() => _client.close();
}
