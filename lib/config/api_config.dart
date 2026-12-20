class ApiConfig {
  ApiConfig._();

  // Ganti ke IP LAN laptop/server saat pengujian di HP fisik, mis. 'http://192.168.1.15:8000/api'
  static const String baseUrl = 'http://10.0.2.2:8000/api';
  static const Duration timeout = Duration(seconds: 10);

  static const String register = '/register';
  static const String login = '/login';
  static const String logout = '/logout';
  static const String me = '/me';
  static const String lowongan = '/lowongan';
  static const String lamaran = '/lamaran';

  static String lowonganDetail(int id) => '$lowongan/$id';
  static String lamaranDetail(int id) => '$lamaran/$id';

  static Uri uri(String endpoint, [Map<String, String>? queryParameters]) {
    final base = Uri.parse('$baseUrl$endpoint');
    if (queryParameters == null || queryParameters.isEmpty) {
      return base;
    }
    return base.replace(queryParameters: queryParameters);
  }

  static String? resolveUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    final trimmed = rawUrl.trim();
    final apiUri = Uri.parse(baseUrl);
    final origin = apiUri.hasPort
        ? '${apiUri.scheme}://${apiUri.host}:${apiUri.port}'
        : '${apiUri.scheme}://${apiUri.host}';

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      final parsed = Uri.tryParse(trimmed);
      if (parsed != null &&
          (parsed.host == 'localhost' || parsed.host == '127.0.0.1')) {
        return parsed
            .replace(
              scheme: apiUri.scheme,
              host: apiUri.host,
              port: apiUri.hasPort ? apiUri.port : parsed.port,
            )
            .toString();
      }
      return trimmed;
    }
    return trimmed.startsWith('/') ? '$origin$trimmed' : '$origin/$trimmed';
  }

  static bool isAllowedCvUri(Uri? uri) {
    if (uri == null || uri.host.isEmpty) return false;
    return uri.scheme == 'http' || uri.scheme == 'https';
  }
}
