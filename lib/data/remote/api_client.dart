// cspell:disable
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../../core/config/app_config.dart';
import '../../core/config/env.dart';
import '../../core/errors/exceptions.dart';
import '../../core/logger.dart';

/// ============================================================
/// API CLIENT — Centralised HTTP client for Mudoo remote calls
/// All outbound requests pass through this singleton.
///
/// Usage:
///   final res = await ApiClient().get('/user/profile');
///
/// Notes:
///   • Bearer token is injected via [setAuthToken].
///   • All errors are mapped to [MudooException] subtypes.
///   • Offline → throws [MudooException] with code 'OFFLINE'.
/// ============================================================
class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  String? _authToken;
  final http.Client _client = http.Client();

  // ── Auth ──────────────────────────────────────────────────

  set authToken(String? token) => _authToken = token;
  bool get isAuthenticated => _authToken != null;

  // ── Public methods ────────────────────────────────────────

  Future<Map<String, dynamic>> get(String path) async {
    final url = Uri.parse(
      path.startsWith('http') ? path : '${Env.apiBaseUrl}$path',
    );
    return _exec(() => _client.get(url, headers: _headers));
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final url = Uri.parse(
      path.startsWith('http') ? path : '${Env.apiBaseUrl}$path',
    );
    return _exec(
      () => _client.post(url, headers: _headers, body: jsonEncode(body ?? {})),
    );
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final url = Uri.parse(
      path.startsWith('http') ? path : '${Env.apiBaseUrl}$path',
    );
    return _exec(
      () => _client.put(url, headers: _headers, body: jsonEncode(body ?? {})),
    );
  }

  Future<void> delete(String path) async {
    final url = Uri.parse(
      path.startsWith('http') ? path : '${Env.apiBaseUrl}$path',
    );
    await _exec(() => _client.delete(url, headers: _headers));
  }

  // ── Internal ──────────────────────────────────────────────

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (_authToken != null) 'Authorization': 'Bearer $_authToken',
    'X-App-Version': AppConfig.appVersion,
    'X-Platform': Platform.isAndroid ? 'android' : 'ios',
  };

  Future<Map<String, dynamic>> _exec(
    Future<http.Response> Function() request,
  ) async {
    try {
      final response = await request().timeout(AppConfig.httpReceiveTimeout);
      return _handleResponse(response);
    } on SocketException {
      throw const MudooException('No internet connection', code: 'OFFLINE');
    } on TimeoutException {
      throw const MudooException('Request timed out', code: 'TIMEOUT');
    } on MudooException {
      rethrow;
    } catch (e) {
      Logger.error('ApiClient unexpected error: $e');
      throw MudooException('Unexpected error: $e', code: 'UNKNOWN');
    }
  }

  Map<String, dynamic> _handleResponse(http.Response response) {
    final statusCode = response.statusCode;
    if (statusCode >= 200 && statusCode < 300) {
      if (response.body.isEmpty) return {};
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    String? message;
    try {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      message = body['message'] as String? ?? body['error'] as String?;
    } catch (_) {
      message = response.body;
    }

    switch (statusCode) {
      case 401:
        throw MudooException(message ?? 'Unauthorized', code: 'AUTH_ERROR');
      case 403:
        throw MudooException(message ?? 'Forbidden', code: 'FORBIDDEN');
      case 404:
        throw MudooException(message ?? 'Not found', code: 'NOT_FOUND');
      case 429:
        throw MudooException(
          message ?? 'Too many requests',
          code: 'RATE_LIMITED',
        );
      default:
        throw MudooException(
          message ?? 'Server error ($statusCode)',
          code: 'SERVER_ERROR_$statusCode',
        );
    }
  }
}
