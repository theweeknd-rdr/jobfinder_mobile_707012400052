import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/lamaran.dart';
import '../models/lowongan.dart';
import '../models/user.dart';
import 'local_db.dart';

class ApiException implements Exception {
  final int? statusCode;
  final String message;
  final bool isTimeout;

  const ApiException({
    this.statusCode,
    required this.message,
    this.isTimeout = false,
  });

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;
  bool get isValidation => statusCode == 422;

  @override
  String toString() => message;
}

class ApiResponse<T> {
  final T data;
  final String message;

  const ApiResponse({
    required this.data,
    required this.message,
  });
}

class LoginPayload {
  final String token;
  final User user;

  const LoginPayload({
    required this.token,
    required this.user,
  });
}

class ApiService {
  final LocalDb _localDb;
  final http.Client _client;

  ApiService({
    required this._localDb,
    http.Client? client,
  })  : _client = client ?? http.Client();

  Future<Map<String, String>> _buildHeaders({
    bool withAuth = true,
    bool jsonContentType = true,
  }) async {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (jsonContentType) {
      headers['Content-Type'] = 'application/json';
    }
    if (withAuth) {
      final token = await _localDb.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  dynamic _decodeBody(String body) {
    if (body.trim().isEmpty) return null;
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  String _extractMessage(dynamic body, int statusCode, {String? fallback}) {
    if (body is Map<String, dynamic>) {
      if (statusCode == 422 && body['errors'] is Map) {
        final errorsMap = body['errors'] as Map;
        final messages = <String>[];
        for (final value in errorsMap.values) {
          if (value is List && value.isNotEmpty) {
            messages.add(value.first.toString());
          } else if (value != null) {
            messages.add(value.toString());
          }
        }
        if (messages.isNotEmpty) return messages.join('\n');
      }
      final msg = body['message']?.toString().trim();
      if (msg != null && msg.isNotEmpty) return msg;
    }

    if (fallback != null && fallback.isNotEmpty) return fallback;

    return switch (statusCode) {
      200 || 201 => 'Berhasil',
      401 => 'Email atau password salah, atau sesi telah berakhir.',
      403 => 'Anda tidak memiliki hak akses untuk tindakan ini.',
      404 => 'Data tidak ditemukan.',
      409 => 'Email sudah terdaftar.',
      422 => 'Validasi gagal. Periksa kembali input Anda.',
      _ => 'Terjadi kesalahan pada server ($statusCode).',
    };
  }

  ApiResponse<dynamic> _handleResponse(
    http.Response response, {
    String? successFallback,
  }) {
    final body = _decodeBody(response.body);
    final code = response.statusCode;

    if (code == 200 || code == 201) {
      return ApiResponse(
        data: body,
        message: _extractMessage(body, code, fallback: successFallback),
      );
    }

    throw ApiException(
      statusCode: code,
      message: _extractMessage(body, code),
    );
  }

  Future<http.Response> _runRequest(Future<http.Response> Function() call) async {
    try {
      return await call().timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw const ApiException(
        message: 'Gagal terhubung ke server',
        isTimeout: true,
      );
    } on SocketException {
      throw const ApiException(
        message: 'Gagal terhubung ke server',
        isTimeout: true,
      );
    } on http.ClientException {
      throw const ApiException(
        message: 'Gagal terhubung ke server',
        isTimeout: true,
      );
    }
  }

  List<Map<String, dynamic>> _extractList(dynamic body, String preferredKey) {
    dynamic candidate;
    if (body is List) {
      candidate = body;
    } else if (body is Map<String, dynamic>) {
      if (body['data'] is List) {
        candidate = body['data'];
      } else if (body[preferredKey] is List) {
        candidate = body[preferredKey];
      } else if (body['data'] is Map && body['data'][preferredKey] is List) {
        candidate = body['data'][preferredKey];
      }
    }
    if (candidate is List) {
      return candidate.whereType<Map<String, dynamic>>().toList();
    }
    return const [];
  }

  Map<String, dynamic> _extractObject(dynamic body, String preferredKey) {
    if (body is Map<String, dynamic>) {
      if (body['data'] is Map<String, dynamic>) {
        final dataMap = body['data'] as Map<String, dynamic>;
        if (dataMap[preferredKey] is Map<String, dynamic>) {
          return dataMap[preferredKey] as Map<String, dynamic>;
        }
        return dataMap;
      }
      if (body[preferredKey] is Map<String, dynamic>) {
        return body[preferredKey] as Map<String, dynamic>;
      }
      return body;
    }
    return <String, dynamic>{};
  }

  // AUTH
  Future<ApiResponse<User?>> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final headers = await _buildHeaders(withAuth: false);
    final res = await _runRequest(
      () => _client.post(
        ApiConfig.uri(ApiConfig.register),
        headers: headers,
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
          'password_confirmation': passwordConfirmation,
        }),
      ),
    );
    final handled = _handleResponse(res, successFallback: 'Registrasi berhasil.');
    final userObj = _extractObject(handled.data, 'user');
    final user = userObj.containsKey('id') ? User.fromJson(userObj) : null;
    return ApiResponse(data: user, message: handled.message);
  }

  Future<ApiResponse<LoginPayload>> login({
    required String email,
    required String password,
  }) async {
    final headers = await _buildHeaders(withAuth: false);
    final res = await _runRequest(
      () => _client.post(
        ApiConfig.uri(ApiConfig.login),
        headers: headers,
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      ),
    );
    final handled = _handleResponse(res, successFallback: 'Login berhasil.');
    final root = handled.data is Map<String, dynamic>
        ? handled.data as Map<String, dynamic>
        : <String, dynamic>{};
    final nestedData = root['data'] is Map<String, dynamic>
        ? root['data'] as Map<String, dynamic>
        : root;

    final token = (nestedData['token'] ??
                nestedData['access_token'] ??
                root['token'] ??
                root['access_token'])
            ?.toString()
            .trim() ??
        '';
    final rawUser = nestedData['user'] ?? root['user'];
    if (token.isEmpty || rawUser is! Map<String, dynamic>) {
      throw const ApiException(message: 'Respons login dari server tidak valid.');
    }

    return ApiResponse(
      data: LoginPayload(token: token, user: User.fromJson(rawUser)),
      message: handled.message,
    );
  }

  Future<ApiResponse<void>> logout() async {
    final headers = await _buildHeaders(withAuth: true);
    final res = await _runRequest(
      () => _client.post(
        ApiConfig.uri(ApiConfig.logout),
        headers: headers,
      ),
    );
    final handled = _handleResponse(res, successFallback: 'Logout berhasil.');
    return ApiResponse(data: null, message: handled.message);
  }

  Future<ApiResponse<User>> getMe() async {
    final headers = await _buildHeaders(withAuth: true, jsonContentType: false);
    final res = await _runRequest(
      () => _client.get(
        ApiConfig.uri(ApiConfig.me),
        headers: headers,
      ),
    );
    final handled = _handleResponse(res);
    final userMap = _extractObject(handled.data, 'user');
    return ApiResponse(
      data: User.fromJson(userMap),
      message: handled.message,
    );
  }

  // LOWONGAN
  Future<ApiResponse<List<Lowongan>>> getLowongan({String search = ''}) async {
    final headers = await _buildHeaders(withAuth: false, jsonContentType: false);
    final trimmed = search.trim();
    final query = trimmed.isEmpty ? null : {'search': trimmed};
    final res = await _runRequest(
      () => _client.get(
        ApiConfig.uri(ApiConfig.lowongan, query),
        headers: headers,
      ),
    );
    final handled = _handleResponse(res);
    final list = _extractList(handled.data, 'lowongan')
        .map(Lowongan.fromJson)
        .toList();
    return ApiResponse(data: list, message: handled.message);
  }

  Future<ApiResponse<Lowongan>> getLowonganDetail(int id) async {
    final headers = await _buildHeaders(withAuth: false, jsonContentType: false);
    final res = await _runRequest(
      () => _client.get(
        ApiConfig.uri(ApiConfig.lowonganDetail(id)),
        headers: headers,
      ),
    );
    final handled = _handleResponse(res);
    final map = _extractObject(handled.data, 'lowongan');
    return ApiResponse(data: Lowongan.fromJson(map), message: handled.message);
  }

  Future<ApiResponse<Lowongan>> createLowongan({
    required String posisi,
    required String perusahaan,
    required String lokasiKerja,
    String? deskripsi,
    int? gaji,
  }) async {
    final headers = await _buildHeaders(withAuth: true);
    final res = await _runRequest(
      () => _client.post(
        ApiConfig.uri(ApiConfig.lowongan),
        headers: headers,
        body: jsonEncode({
          'posisi': posisi,
          'perusahaan': perusahaan,
          'lokasi_kerja': lokasiKerja,
          'deskripsi': (deskripsi == null || deskripsi.trim().isEmpty)
              ? null
              : deskripsi.trim(),
          'gaji': gaji,
        }),
      ),
    );
    final handled = _handleResponse(
      res,
      successFallback: 'Lowongan berhasil ditambahkan.',
    );
    final map = _extractObject(handled.data, 'lowongan');
    return ApiResponse(data: Lowongan.fromJson(map), message: handled.message);
  }

  Future<ApiResponse<Lowongan>> updateLowongan({
    required int id,
    required String posisi,
    required String perusahaan,
    required String lokasiKerja,
    String? deskripsi,
    int? gaji,
  }) async {
    final headers = await _buildHeaders(withAuth: true);
    final res = await _runRequest(
      () => _client.patch(
        ApiConfig.uri(ApiConfig.lowonganDetail(id)),
        headers: headers,
        body: jsonEncode({
          'posisi': posisi,
          'perusahaan': perusahaan,
          'lokasi_kerja': lokasiKerja,
          'deskripsi': (deskripsi == null || deskripsi.trim().isEmpty)
              ? null
              : deskripsi.trim(),
          'gaji': gaji,
        }),
      ),
    );
    final handled = _handleResponse(
      res,
      successFallback: 'Lowongan berhasil diperbarui.',
    );
    final map = _extractObject(handled.data, 'lowongan');
    return ApiResponse(data: Lowongan.fromJson(map), message: handled.message);
  }

  Future<ApiResponse<void>> deleteLowongan(int id) async {
    final headers = await _buildHeaders(withAuth: true, jsonContentType: false);
    final res = await _runRequest(
      () => _client.delete(
        ApiConfig.uri(ApiConfig.lowonganDetail(id)),
        headers: headers,
      ),
    );
    final handled = _handleResponse(
      res,
      successFallback: 'Lowongan berhasil dihapus.',
    );
    return ApiResponse(data: null, message: handled.message);
  }

  // LAMARAN
  Future<ApiResponse<List<Lamaran>>> getLamaran() async {
    final headers = await _buildHeaders(withAuth: true, jsonContentType: false);
    final res = await _runRequest(
      () => _client.get(
        ApiConfig.uri(ApiConfig.lamaran),
        headers: headers,
      ),
    );
    final handled = _handleResponse(res);
    final list = _extractList(handled.data, 'lamaran')
        .map(Lamaran.fromJson)
        .toList();
    return ApiResponse(data: list, message: handled.message);
  }

  Future<http.MultipartFile> _buildCvMultipart({
    String? filePath,
    Uint8List? fileBytes,
    required String fileName,
  }) async {
    if (filePath != null && filePath.isNotEmpty) {
      final file = File(filePath);
      if (await file.exists()) {
        return http.MultipartFile.fromPath('cv', filePath, filename: fileName);
      }
    }
    if (fileBytes != null && fileBytes.isNotEmpty) {
      return http.MultipartFile.fromBytes('cv', fileBytes, filename: fileName);
    }
    throw const ApiException(message: 'File CV tidak dapat dibaca.');
  }

  Future<ApiResponse<Lamaran>> createLamaran({
    required int lowonganId,
    required String deskripsiLamaran,
    String? cvPath,
    Uint8List? cvBytes,
    required String cvName,
  }) async {
    final headers = await _buildHeaders(withAuth: true, jsonContentType: false);
    final request = http.MultipartRequest(
      'POST',
      ApiConfig.uri(ApiConfig.lamaran),
    );
    request.headers.addAll(headers);
    request.fields['lowongan_id'] = lowonganId.toString();
    request.fields['deskripsi_lamaran'] = deskripsiLamaran;
    request.files.add(
      await _buildCvMultipart(
        filePath: cvPath,
        fileBytes: cvBytes,
        fileName: cvName,
      ),
    );

    final res = await _runRequest(() async {
      final streamed = await _client.send(request);
      return http.Response.fromStream(streamed);
    });
    final handled = _handleResponse(
      res,
      successFallback: 'Lamaran berhasil dikirim.',
    );
    final map = _extractObject(handled.data, 'lamaran');
    return ApiResponse(data: Lamaran.fromJson(map), message: handled.message);
  }

  Future<ApiResponse<Lamaran>> updateLamaran({
    required int id,
    required int lowonganId,
    required String deskripsiLamaran,
    String? cvPath,
    Uint8List? cvBytes,
    String? cvName,
  }) async {
    final headers = await _buildHeaders(withAuth: true, jsonContentType: false);
    final request = http.MultipartRequest(
      'POST',
      ApiConfig.uri(ApiConfig.lamaranDetail(id)),
    );
    request.headers.addAll(headers);
    request.fields['_method'] = 'PATCH';
    request.fields['lowongan_id'] = lowonganId.toString();
    request.fields['deskripsi_lamaran'] = deskripsiLamaran;

    if (cvName != null &&
        cvName.isNotEmpty &&
        ((cvPath != null && cvPath.isNotEmpty) ||
            (cvBytes != null && cvBytes.isNotEmpty))) {
      request.files.add(
        await _buildCvMultipart(
          filePath: cvPath,
          fileBytes: cvBytes,
          fileName: cvName,
        ),
      );
    }

    final res = await _runRequest(() async {
      final streamed = await _client.send(request);
      return http.Response.fromStream(streamed);
    });
    final handled = _handleResponse(
      res,
      successFallback: 'Lamaran berhasil diperbarui.',
    );
    final map = _extractObject(handled.data, 'lamaran');
    return ApiResponse(data: Lamaran.fromJson(map), message: handled.message);
  }

  Future<ApiResponse<void>> deleteLamaran(int id) async {
    final headers = await _buildHeaders(withAuth: true, jsonContentType: false);
    final res = await _runRequest(
      () => _client.delete(
        ApiConfig.uri(ApiConfig.lamaranDetail(id)),
        headers: headers,
      ),
    );
    final handled = _handleResponse(
      res,
      successFallback: 'Lamaran berhasil dihapus.',
    );
    return ApiResponse(data: null, message: handled.message);
  }
}
