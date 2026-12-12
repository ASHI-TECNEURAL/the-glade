import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/api_client.dart';
import '../../core/app_config.dart';

class SessionUser {
  const SessionUser({
    required this.id,
    required this.wallet,
    required this.name,
  });
  final String id, wallet, name;
  factory SessionUser.fromJson(Map<String, dynamic> data) {
    final profile = jsonMap(data['profile']);
    String value(String key) =>
        (profile[key] ?? data[key] ?? '').toString().trim();
    return SessionUser(
      id: (data['ID'] ?? data['id'] ?? '').toString(),
      wallet: (data['wallet'] ?? profile['wallet'] ?? '').toString().trim(),
      name: value('displayName').isNotEmpty
          ? value('displayName')
          : value('name').isNotEmpty
          ? value('name')
          : value('username'),
    );
  }
}

enum SessionStatus { restoring, signedOut, signedIn, unavailable }

class SessionController extends ChangeNotifier {
  SessionController(this.config);
  final AppConfig config;
  final _api = const ApiClient();
  final _storage = const FlutterSecureStorage();
  SessionStatus status = SessionStatus.restoring;
  SessionUser? user;
  String? token, error;
  bool busy = false;
  // Separate this app and environment from other Kiduna clients on the origin.
  String get _key =>
      'glade-session-${base64Url.encode(utf8.encode('${config.backendUrl}|${config.agentsUrl}'))}';

  Future<void> restore() async {
    status = SessionStatus.restoring;
    error = null;
    notifyListeners();
    // An unreadable or absent local token is a sign-in state, not a network
    // recovery screen. Only validate a session when we actually have a token.
    try {
      token = await _storage
          .read(key: _key)
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      token = null;
    }
    if (token == null || token!.trim().isEmpty) {
      token = null;
      user = null;
      status = SessionStatus.signedOut;
      notifyListeners();
      return;
    }
    try {
      final response = await _api.json(
        'GET',
        '${config.backendUrl}/is-auth',
        token: token,
      );
      final data = jsonMap(response['data']);
      if (data['is_auth'] == false) {
        await _clear();
      } else if (data['is_auth'] == true && data['user'] is Map) {
        user = SessionUser.fromJson(jsonMap(data['user']));
        status = SessionStatus.signedIn;
      } else {
        throw const ApiException('Could not read your session. Please retry.');
      }
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await _clear();
      } else {
        status = SessionStatus.unavailable;
        error = e.message;
      }
    } catch (_) {
      status = SessionStatus.unavailable;
      error = 'Could not check your saved session. Retry or sign in below.';
    }
    notifyListeners();
  }

  Future<void> login(String handle, String password) async {
    if (busy) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final trimmed = handle.trim();
      final response = await _api.json(
        'POST',
        '${config.backendUrl}/login',
        body: {
          'handle': trimmed.contains('@') ? trimmed.toLowerCase() : trimmed,
          'password': password,
          'client': kIsWeb ? 'web' : 'phone',
        },
      );
      final data = jsonMap(response['data']);
      final next = data['token'];
      if (next is! String || next.isEmpty || data['user'] is! Map) {
        throw const ApiException(
          'The service returned an incomplete login. Please try again.',
        );
      }
      try {
        await _storage
            .write(key: _key, value: next)
            .timeout(const Duration(seconds: 10));
      } on MissingPluginException {
        if (kDebugMode) {
          debugPrint(
            'Session storage plugin is not registered. Stop flutter run and relaunch it; hot restart does not register newly added web plugins.',
          );
        }
        throw const ApiException(
          'Session storage is unavailable. Restart the app, then sign in again.',
        );
      }
      token = next;
      user = SessionUser.fromJson(jsonMap(data['user']));
      status = SessionStatus.signedIn;
    } on ApiException catch (e) {
      error = e.status == 401
          ? 'Invalid email, username or password.'
          : e.message;
    } catch (_) {
      error = 'Could not save your session on this device. Please retry.';
    }
    busy = false;
    notifyListeners();
  }

  Future<void> expire() async {
    await _clear();
    error = 'Your session has ended. Sign in again to continue.';
    notifyListeners();
  }

  Future<void> logout() async {
    final old = token;
    await _clear();
    notifyListeners();
    if (old != null) {
      try {
        await _api.json('DELETE', '${config.backendUrl}/logout', token: old);
      } catch (_) {
        /* Always remove this app's local session. */
      }
    }
  }

  Future<void> _clear() async {
    token = null;
    user = null;
    status = SessionStatus.signedOut;
    try {
      await _storage.delete(key: _key).timeout(const Duration(seconds: 10));
    } catch (_) {
      error = 'Local session storage could not be cleared. Close this browser session before using a shared device.';
    }
  }
}
