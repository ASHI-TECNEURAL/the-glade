import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

Map<String, dynamic> jsonMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

class ApiException implements Exception {
  const ApiException(this.message, {this.status, this.code});
  final String message;
  final int? status;
  final String? code;
  bool get unauthorized => status == 401;
  @override
  String toString() => message;

  static ApiException response(int status, String body) {
    Map<String, dynamic> data = {};
    try {
      data = jsonMap(jsonDecode(body));
    } catch (_) {}
    final detail = data['detail'];
    final fields = detail is Map ? jsonMap(detail) : data;
    final text = fields['message'] ?? (detail is String ? detail : null);
    return ApiException(
      text is String && text.trim().isNotEmpty
          ? text
          : switch (status) {
              401 => 'Your session has ended. Please sign in again.',
              403 => 'This account does not have permission for that request.',
              429 => 'Too many requests. Please wait a moment and try again.',
              _ => 'The request could not finish. Please try again.',
            },
      status: status,
      code: fields['code']?.toString(),
    );
  }
}

class ApiClient {
  const ApiClient();
  Future<Map<String, dynamic>> json(
    String method,
    String url, {
    String? token,
    Map<String, dynamic>? body,
  }) async {
    final client = http.Client();
    try {
      final request = http.Request(method, Uri.parse(url))
        ..headers['Accept'] = 'application/json';
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      final response = await client
          .send(request)
          .timeout(const Duration(seconds: 30));
      final text = await response.stream.bytesToString().timeout(
        const Duration(seconds: 30),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException.response(response.statusCode, text);
      }
      if (text.trim().isEmpty) return {};
      final decoded = jsonDecode(text);
      if (decoded is! Map) {
        throw const ApiException(
          'The service returned an unexpected response.',
        );
      }
      return jsonMap(decoded);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'The service took too long to respond. Please try again.',
      );
    } catch (_) {
      throw const ApiException(
        'Could not reach the service. Check your connection and try again.',
      );
    } finally {
      client.close();
    }
  }
}
