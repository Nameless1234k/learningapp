import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/utils/url_helper.dart';

void main() {
  group('UrlHelper Unit Tests', () {
    test('TC-URL-01: Đường dẫn tuyệt đối HTTP/HTTPS giữ nguyên', () {
      const urlHttp = 'http://example.com/file.pdf';
      const urlHttps = 'https://cloud.storage.com/docs/tailieu.pdf';

      expect(UrlHelper.getFullPdfUrl(urlHttp), urlHttp);
      expect(UrlHelper.getFullPdfUrl(urlHttps), urlHttps);
    });

    test('TC-URL-02: Đường dẫn tương đối có tiền tố /api/ chỉ có 1 tiền tố /api duy nhất', () {
      const pathWithApi = '/api/documents/files/Triethoc/bai1.pdf';
      final fullUrl = UrlHelper.getFullPdfUrl(pathWithApi);

      expect(fullUrl.contains('/api/api/'), isFalse);
      expect(fullUrl.endsWith(pathWithApi), isTrue);
    });

    test('TC-URL-03: Đường dẫn tương đối không có /api/ được tự động nối với baseUrl', () {
      const pathWithoutApi = 'documents/123/file';
      final fullUrl = UrlHelper.getFullPdfUrl(pathWithoutApi);

      expect(fullUrl.contains('/documents/123/file'), isTrue);
    });

    test('TC-URL-04: serverOrigin loại bỏ chính xác hậu tố /api', () {
      expect(UrlHelper.serverOrigin.endsWith('/api'), isFalse);
    });
  });
}
