import 'package:flutter_test/flutter_test.dart';
import 'package:rpl_keamanan/utils/validators.dart';

void main() {
  group('Validators - Email', () {
    test('Email valid', () {
      expect(Validators.isValidEmail('user@gmail.com'), true);
    });

    test('Email tidak valid', () {
      expect(Validators.isValidEmail('usergmail.com'), false);
    });

    test('Email kosong', () {
      expect(Validators.isValidEmail(''), false);
    });
  });

  group('Validators - Sanitize', () {
    test('Menghapus karakter HTML berbahaya', () {
      final result = Validators.sanitize('<script>alert("XSS")</script>');

      expect(result.contains('<script>'), false);
      expect(result.contains('&lt;script&gt;'), true);
    });

    test('Mempertahankan teks normal', () {
      expect(Validators.sanitize('Hello World'), 'Hello World');
    });
  });

  group('Validators - Validate Text', () {
    test('Teks valid', () {
      expect(
        Validators.validateText('Yusuf', minLength: 3, maxLength: 20),
        null,
      );
    });

    test('Teks terlalu pendek', () {
      expect(
        Validators.validateText('Yu', minLength: 3, maxLength: 20),
        isNotNull,
      );
    });

    test('Teks terlalu panjang', () {
      expect(
        Validators.validateText(
          'Yusuf Maulana Al Ikhsan',
          minLength: 3,
          maxLength: 10,
        ),
        isNotNull,
      );
    });

    test('Teks kosong', () {
      expect(Validators.validateText(''), isNotNull);
    });
  });

  group('Validators - Phone', () {
    test('Nomor telepon valid', () {
      expect(Validators.validatePhone('081234567890'), null);
    });

    test('Nomor telepon terlalu pendek', () {
      expect(Validators.validatePhone('08123'), isNotNull);
    });

    test('Nomor telepon mengandung huruf', () {
      expect(Validators.validatePhone('08123abc'), isNotNull);
    });
  });

  group('Validators - URL', () {
    test('URL HTTP valid', () {
      expect(Validators.validateUrl('http://example.com'), null);
    });

    test('URL HTTPS valid', () {
      expect(Validators.validateUrl('https://google.com'), null);
    });

    test('URL tanpa protokol tidak valid', () {
      expect(Validators.validateUrl('example.com'), isNotNull);
    });
  });

  group('Validators - Password', () {
    test('Password valid', () {
      expect(Validators.validatePassword('Yusuf123!'), null);
    });

    test('Password terlalu pendek', () {
      expect(Validators.validatePassword('Yu1!'), isNotNull);
    });

    test('Password tanpa huruf kapital', () {
      expect(Validators.validatePassword('yusuf123!'), isNotNull);
    });

    test('Password tanpa angka', () {
      expect(Validators.validatePassword('YusufTest!'), isNotNull);
    });

    test('Password tanpa simbol', () {
      expect(Validators.validatePassword('Yusuf123'), isNotNull);
    });
  });
}
