import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../error/app_exception.dart';
import 'api_interceptor.dart';

/// HTTP client terpusat untuk REST API Express.js.
///
/// Tanggung jawab:
/// - menyusun URL dari base URL + path,
/// - header JSON default,
/// - menjalankan interceptor (auth token, logging),
/// - timeout,
/// - memetakan status HTTP & error koneksi menjadi [AppException].
class ApiClient {
  final String baseUrl;
  final http.Client _httpClient;
  final Duration timeout;
  final List<ApiInterceptor> interceptors;

  ApiClient({
    required String baseUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 15),
    List<ApiInterceptor>? interceptors,
  }) : baseUrl = baseUrl.endsWith('/')
           ? baseUrl.substring(0, baseUrl.length - 1)
           : baseUrl,
       _httpClient = httpClient ?? http.Client(),
       interceptors = interceptors ?? <ApiInterceptor>[];

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<dynamic> put(String path, {Object? body}) =>
      _send('PUT', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  /// Upload `multipart/form-data` (mis. foto tempat dari kamera admin).
  /// Melewati interceptor & penanganan error yang sama dengan request JSON.
  Future<dynamic> postMultipart(
    String path, {
    Map<String, String> fields = const {},
    required List<http.MultipartFile> files,
  }) => _send('POST', path, multipart: (fields: fields, files: files));

  void close() => _httpClient.close();

  Uri buildUri(String path, [Map<String, String>? query]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$normalizedPath');
    return query == null || query.isEmpty
        ? uri
        : uri.replace(queryParameters: query);
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    _Multipart? multipart,
  }) async {
    final request = ApiRequest(
      method: method,
      uri: buildUri(path, query),
      headers: {'Accept': 'application/json'},
      body: body,
    );
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
    }

    for (final interceptor in interceptors) {
      await interceptor.onRequest(request);
    }

    try {
      final response = await (multipart == null
              ? _dispatch(request)
              : _dispatchMultipart(request, multipart))
          .timeout(timeout);
      final raw = ApiRawResponse(
        statusCode: response.statusCode,
        body: response.body,
      );
      for (final interceptor in interceptors) {
        await interceptor.onResponse(request, raw);
      }
      return _handleResponse(raw);
    } on AppException catch (error) {
      await _notifyError(request, error);
      rethrow;
    } on TimeoutException catch (error) {
      final exception = RequestTimeoutException(debugMessage: '$error');
      await _notifyError(request, exception);
      throw exception;
    } on http.ClientException catch (error) {
      final exception = NetworkException(debugMessage: error.message);
      await _notifyError(request, exception);
      throw exception;
    }
  }

  Future<http.Response> _dispatch(ApiRequest request) {
    final encodedBody = request.body == null ? null : jsonEncode(request.body);
    switch (request.method) {
      case 'GET':
        return _httpClient.get(request.uri, headers: request.headers);
      case 'POST':
        return _httpClient.post(
          request.uri,
          headers: request.headers,
          body: encodedBody,
        );
      case 'PUT':
        return _httpClient.put(
          request.uri,
          headers: request.headers,
          body: encodedBody,
        );
      case 'DELETE':
        return _httpClient.delete(request.uri, headers: request.headers);
      default:
        throw ArgumentError('Unsupported HTTP method ${request.method}');
    }
  }

  Future<http.Response> _dispatchMultipart(
    ApiRequest request,
    _Multipart multipart,
  ) async {
    final multipartRequest = http.MultipartRequest(request.method, request.uri)
      ..headers.addAll(request.headers)
      ..fields.addAll(multipart.fields)
      ..files.addAll(multipart.files);
    final streamed = await _httpClient.send(multipartRequest);
    return http.Response.fromStream(streamed);
  }

  Future<void> _notifyError(ApiRequest request, AppException error) async {
    for (final interceptor in interceptors) {
      await interceptor.onError(request, error);
    }
  }

  dynamic _handleResponse(ApiRawResponse response) {
    final status = response.statusCode;
    if (status >= 200 && status < 300) return _decode(response.body);

    // Body error bisa bukan JSON (mis. halaman error proxy): tetap petakan
    // berdasarkan status HTTP, bukan dianggap ParsingException.
    Object? decoded;
    try {
      decoded = _decode(response.body);
    } on ParsingException {
      decoded = null;
    }

    final serverMessage = decoded is Map && decoded['message'] is String
        ? decoded['message'] as String
        : null;

    if (status == 401) {
      throw UnauthorizedException(
        userMessage: serverMessage,
        debugMessage: 'HTTP 401',
      );
    }
    if (status == 403) {
      throw ForbiddenException(
        userMessage: serverMessage,
        debugMessage: 'HTTP 403',
      );
    }
    if (status == 404) {
      throw NotFoundException(
        userMessage: serverMessage,
        debugMessage: 'HTTP 404',
      );
    }
    if (status >= 400 && status < 500) {
      throw ValidationException(
        userMessage: serverMessage,
        debugMessage: 'HTTP $status',
      );
    }
    // 502/503 = layanan pihak ketiga (mis. payment gateway) bermasalah/belum
    // dikonfigurasi; pesan server aman ditampilkan.
    throw ServerException(
      statusCode: status,
      userMessage: status == 502 || status == 503 ? serverMessage : null,
      debugMessage: 'HTTP $status',
    );
  }

  dynamic _decode(String body) {
    if (body.trim().isEmpty) return null;
    try {
      return jsonDecode(body);
    } on FormatException catch (error) {
      throw ParsingException(debugMessage: error.message);
    }
  }
}

typedef _Multipart = ({
  Map<String, String> fields,
  List<http.MultipartFile> files,
});
