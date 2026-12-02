/// Konfigurasi alamat server JSON PHP di Vercel.
/// Dapat diubah dari menu Pengaturan Koneksi di aplikasi jika domain berubah.
class ApiConfig {
  static const String defaultBaseUrl =
      'https://sistem-stunting.vercel.app/api_mobile.php';

  static String baseUrl = defaultBaseUrl;

  static Uri buildUri(String action, [Map<String, String>? queryParams]) {
    final base = Uri.parse(baseUrl.trim());
    final params = <String, String>{
      ...base.queryParameters,
      'action': action,
      if (queryParams != null) ...queryParams,
    };
    return base.replace(queryParameters: params);
  }
}
