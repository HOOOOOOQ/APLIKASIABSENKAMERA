import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('menolak email kosong dan format salah', () {
      expect(
        Validators.email('', emptyMessage: 'kosong', invalidMessage: 'salah'),
        'kosong',
      );
      expect(
        Validators.email('budi', emptyMessage: 'kosong', invalidMessage: 'salah'),
        'salah',
      );
      expect(
        Validators.email('budi@', emptyMessage: 'kosong', invalidMessage: 'salah'),
        'salah',
      );
    });

    test('menerima email valid', () {
      expect(
        Validators.email(
          'budi.santoso@sekolah.sch.id',
          emptyMessage: 'kosong',
          invalidMessage: 'salah',
        ),
        isNull,
      );
    });
  });

  group('Validators.password', () {
    test('menolak sandi pendek atau tanpa huruf/angka', () {
      expect(
        Validators.password(
          'abc12',
          emptyMessage: 'kosong',
          tooShortMessage: 'pendek',
          weakMessage: 'lemah',
        ),
        'pendek',
      );
      expect(
        Validators.password(
          'abcdefgh',
          emptyMessage: 'kosong',
          tooShortMessage: 'pendek',
          weakMessage: 'lemah',
        ),
        'lemah',
      );
      expect(
        Validators.password(
          '12345678',
          emptyMessage: 'kosong',
          tooShortMessage: 'pendek',
          weakMessage: 'lemah',
        ),
        'lemah',
      );
    });

    test('menerima sandi kuat', () {
      expect(
        Validators.password(
          'rahasia123',
          emptyMessage: 'kosong',
          tooShortMessage: 'pendek',
          weakMessage: 'lemah',
        ),
        isNull,
      );
    });
  });

  group('Validators.confirmPassword', () {
    test('menolak konfirmasi yang berbeda', () {
      expect(
        Validators.confirmPassword(
          'rahasia124',
          'rahasia123',
          emptyMessage: 'kosong',
          mismatchMessage: 'beda',
        ),
        'beda',
      );
    });

    test('menerima konfirmasi yang sama', () {
      expect(
        Validators.confirmPassword(
          'rahasia123',
          'rahasia123',
          emptyMessage: 'kosong',
          mismatchMessage: 'beda',
        ),
        isNull,
      );
    });
  });

  group('Validators.phone', () {
    test('menerima format Indonesia & internasional', () {
      expect(
        Validators.phone(
          '0812-3456-7890',
          emptyMessage: 'kosong',
          invalidMessage: 'salah',
        ),
        isNull,
      );
      expect(
        Validators.phone(
          '+6281234567890',
          emptyMessage: 'kosong',
          invalidMessage: 'salah',
        ),
        isNull,
      );
      expect(
        Validators.phone(
          '123',
          emptyMessage: 'kosong',
          invalidMessage: 'salah',
        ),
        'salah',
      );
    });
  });

  group('Validators.otp / pin / idNumber', () {
    test('OTP & PIN harus 6 digit', () {
      expect(Validators.otp('12345', message: 'x'), 'x');
      expect(Validators.otp('12345a', message: 'x'), 'x');
      expect(Validators.otp('123456', message: 'x'), isNull);
      expect(Validators.pin('123456', message: 'x'), isNull);
    });

    test('NIS/NIP harus 5-20 digit', () {
      expect(
        Validators.idNumber(
          '1234',
          emptyMessage: 'kosong',
          invalidMessage: 'salah',
        ),
        'salah',
      );
      expect(
        Validators.idNumber(
          '1234567890',
          emptyMessage: 'kosong',
          invalidMessage: 'salah',
        ),
        isNull,
      );
    });
  });
}
