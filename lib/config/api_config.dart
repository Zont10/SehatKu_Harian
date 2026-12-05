/// Konfigurasi terpusat untuk integrasi REST API nilai gizi makanan.
///
/// Open Food Facts merupakan REST API publik (HTTPS) yang tidak memerlukan
/// kunci API (API key). Field [apiKey] disediakan secara eksplisit sebagai
/// dokumentasi konfigurasi sesuai ketentuan proyek.
abstract final class ApiConfig {
  static const String baseHost = 'world.openfoodfacts.org';
  static const String searchPath = '/cgi/search.pl';
  static const String apiKey = '';
  static const String userAgent = 'SehatkuHarian/1.0 (Flutter app)';
  static const int defaultPageSize = 5;
  static const Duration defaultTimeout = Duration(seconds: 15);
  static const String searchFields =
      'product_name,brands,nutriments,image_front_small_url';
}

