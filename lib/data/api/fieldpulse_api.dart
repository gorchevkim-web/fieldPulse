import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../../domain/models/app_config.dart';
import '../../domain/models/check_in.dart';
import '../../domain/models/incentive.dart';
import '../../domain/models/session.dart';
import '../../domain/models/store.dart';

/// What kind of failure happened. The sync engine uses this to decide: retry or give up.
enum ApiErrorKind {
  network, // no internet, timeout, DNS: retry later
  unauthorized, // 401: token expired, rep must log in again
  rejected, // other 4xx (e.g. 422 outside geofence): retrying will not help
  server, // 5xx / 429: retry later
}

class ApiException implements Exception {
  ApiException(this.kind, this.message, {this.statusCode});
  final ApiErrorKind kind;
  final String message;
  final int? statusCode;

  bool get isRetryable =>
      kind == ApiErrorKind.network || kind == ApiErrorKind.server;

  @override
  String toString() => 'ApiException($kind, $statusCode, $message)';
}

/// Every call to the backend lives in this one class.
/// If the real API differs from the mock, only this file needs changing.
class FieldPulseApi {
  FieldPulseApi({
    required String baseUrl,
    required Future<String?> Function() tokenProvider,
    List<String> certPins = const [],
    Dio? dio,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: baseUrl,
               // Short timeouts: reps are on weak data; better to queue than hang.
               connectTimeout: const Duration(seconds: 8),
               receiveTimeout: const Duration(seconds: 12),
               sendTimeout: const Duration(seconds: 12),
               contentType: 'application/json',
             ),
           ) {
    // Adds "Authorization: Bearer <token>" to every request when logged in.
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await tokenProvider();
          if (token != null) options.headers['Authorization'] = 'Bearer $token';
          handler.next(options);
        },
      ),
    );
    if (certPins.isNotEmpty) _enablePinning(certPins);
  }

  final Dio _dio;

  /// Certificate pinning (nice-to-have): only talk to a server whose certificate
  /// SHA-256 matches one of the pins. Configured per flavour via CERT_PINS.
  void _enablePinning(List<String> pins) {
    _dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () =>
          HttpClient()..badCertificateCallback = (_, _, _) => false,
      validateCertificate: (cert, host, port) {
        if (cert == null) return false;
        final fingerprint = sha256.convert(cert.der).toString();
        return pins.contains(fingerprint);
      },
    );
  }

  // ---------------- Endpoints ----------------

  Future<Session> login(String email, String password) async {
    final data = await _call(
      () => _dio.post(
        '/auth/login',
        data: {'email': email.trim(), 'password': password},
      ),
    );
    return Session.fromLoginJson(data as Map<String, dynamic>);
  }

  Future<List<Store>> nearbyStores(double lat, double lng) async {
    final data = await _call(
      () => _dio.get(
        '/stores',
        queryParameters: {'lat': lat, 'lng': lng, 'radiusM': 5000},
      ),
    );
    final list = (data as Map<String, dynamic>)['stores'] as List;
    return list.map((e) => Store.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Sends one check-in. The Idempotency-Key header is the check-in id, so
  /// a retry of the same check-in can never create a second record on the server.
  /// Returns the server id.
  Future<String?> sendCheckIn(CheckIn checkIn) async {
    final data = await _call(
      () => _dio.post(
        '/check-ins',
        data: checkIn.toApiJson(),
        options: Options(headers: {'Idempotency-Key': checkIn.idempotencyKey}),
      ),
    );
    return (data is Map<String, dynamic>) ? data['id'] as String? : null;
  }

  Future<IncentiveProgress> incentives() async {
    final data = await _call(() => _dio.get('/incentives/current'));
    return IncentiveProgress.fromJson(data as Map<String, dynamic>);
  }

  Future<AppConfig> appConfig() async {
    final data = await _call(
      () => _dio.get(
        '/app-config',
        queryParameters: {'platform': Platform.isIOS ? 'ios' : 'android'},
      ),
    );
    return AppConfig.fromJson(data as Map<String, dynamic>);
  }

  /// Runs a request and turns every Dio error into a simple ApiException.
  Future<dynamic> _call(Future<Response<dynamic>> Function() request) async {
    try {
      final response = await request();
      return response.data;
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == null) {
        throw ApiException(ApiErrorKind.network, e.message ?? e.type.name);
      }
      final body = e.response?.data;
      final message = body is Map && body['message'] != null
          ? body['message'].toString()
          : 'HTTP $code';
      if (code == 401) {
        throw ApiException(
          ApiErrorKind.unauthorized,
          message,
          statusCode: code,
        );
      }
      // 409 Conflict on a check-in = "already have this key" = it IS saved. Treat as success.
      if (code == 409) return body;
      if (code == 408 || code == 429 || code >= 500) {
        throw ApiException(ApiErrorKind.server, message, statusCode: code);
      }
      throw ApiException(ApiErrorKind.rejected, message, statusCode: code);
    }
  }
}
