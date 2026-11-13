import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/utils/app_validator.dart';

void main() {
  group('AppValidator Unit Tests', () {
    test('TC-VAL-01: validateRequired phát hiện trường để trống hoặc null', () {
      expect(AppValidator.validateRequired(['John', 'Doe', 'test@gmail.com']), isNull);
      expect(AppValidator.validateRequired(['John', '', 'test@gmail.com']), 'Vui lòng nhập đầy đủ thông tin');
      expect(AppValidator.validateRequired(['John', '   ', 'test@gmail.com']), 'Vui lòng nhập đầy đủ thông tin');
      expect(AppValidator.validateRequired(['John', null, 'test@gmail.com']), 'Vui lòng nhập đầy đủ thông tin');
    });

    test('TC-VAL-02: validateNames kiểm tra họ và tên', () {
      expect(AppValidator.validateNames('Huy', 'Lê Anh'), isNull);
      expect(AppValidator.validateNames('', 'Lê Anh'), 'Vui lòng nhập đầy đủ thông tin');
      expect(AppValidator.validateNames('Huy', '   '), 'Vui lòng nhập đầy đủ thông tin');
      expect(AppValidator.validateNames(null, 'Lê Anh'), 'Vui lòng nhập đầy đủ thông tin');
    });

    test('TC-VAL-03: validateEmail kiểm tra email chuẩn @gmail.com', () {
      expect(AppValidator.validateEmail('user@gmail.com'), isNull);
      expect(AppValidator.validateEmail('user.name+test@gmail.com'), isNull);

      expect(AppValidator.validateEmail(''), 'Vui lòng nhập đầy đủ thông tin');
      expect(AppValidator.validateEmail('   '), 'Vui lòng nhập đầy đủ thông tin');
      expect(AppValidator.validateEmail('user@yahoo.com'), 'Email không đúng định dạng');
      expect(AppValidator.validateEmail('user@gmailcom'), 'Email không đúng định dạng');
      expect(AppValidator.validateEmail('@gmail.com'), 'Email không đúng định dạng');
    });

    test('TC-VAL-04: validatePhone kiểm tra 9-11 số', () {
      expect(AppValidator.validatePhone(null), isNull);
      expect(AppValidator.validatePhone(''), isNull);
      expect(AppValidator.validatePhone('0912345678'), isNull);
      expect(AppValidator.validatePhone('09123456789'), isNull);

      expect(AppValidator.validatePhone('12345'), 'Số điện thoại không hợp lệ (9 - 11 chữ số)!');
      expect(AppValidator.validatePhone('0912345678999'), 'Số điện thoại không hợp lệ (9 - 11 chữ số)!');
      expect(AppValidator.validatePhone('09123abc78'), 'Số điện thoại không hợp lệ (9 - 11 chữ số)!');
    });

    test('TC-VAL-05: validatePassword kiểm tra độ dài và khớp confirm', () {
      expect(AppValidator.validatePassword('12345678'), isNull);
      expect(AppValidator.validatePassword('12345678', confirmPassword: '12345678'), isNull);

      expect(AppValidator.validatePassword(''), 'Vui lòng nhập đầy đủ thông tin');
      expect(AppValidator.validatePassword('1234567'), 'Mật khẩu phải dài ít nhất 8 ký tự');
      expect(
        AppValidator.validatePassword('12345678', confirmPassword: 'different'),
        'Mật khẩu xác nhận không khớp',
      );
    });

    test('TC-VAL-06: formatException bóc tách lỗi chuẩn', () {
      expect(
        AppValidator.formatException(Exception('Mật khẩu không chính xác')),
        'Mật khẩu không chính xác',
      );
      expect(
        AppValidator.formatException('SocketException: OS Error: Connection refused'),
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra lại mạng!',
      );
      expect(
        AppValidator.formatException('FormatException: Unexpected character'),
        'Hệ thống đang bảo trì hoặc server bị lỗi.',
      );
    });
  });
}
