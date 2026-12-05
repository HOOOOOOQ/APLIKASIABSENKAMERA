import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/features/auth/data/models/auth_session_model.dart';
import 'package:smart_absen/features/auth/data/models/user_model.dart';
import 'package:smart_absen/features/auth/domain/entities/user.dart';

void main() {
  group('UserModel', () {
    test('memetakan JSON backend dengan benar', () {
      final model = UserModel.fromJson({
        'id': '665f1c2b9a1b2c3d4e5f6a7b',
        'name': 'Siti Aminah',
        'email': 'siti@sekolah.sch.id',
        'role': 'wali_kelas',
        'requestedRole': 'guru_mapel',
        'status': 'active',
        'needsOnboarding': false,
        'title': 'Koordinator BK',
        'nip': '198705122011012001',
        'class': {'id': 'c1', 'name': 'X IPA 1'},
        'phone': '081234567890',
        'birthDate': '2007-05-12T00:00:00.000Z',
        'emailVerified': true,
        'faceRegistered': true,
        'createdAt': '2026-01-01T00:00:00.000Z',
      });

      expect(model.id, '665f1c2b9a1b2c3d4e5f6a7b');
      expect(model.role, UserRole.waliKelas);
      expect(model.requestedRole, UserRole.guruMapel);
      expect(model.status, AccountStatus.active);
      expect(model.classId, 'c1');
      expect(model.className, 'X IPA 1');
      expect(model.birthDate, DateTime.utc(2007, 5, 12));
      expect(model.isActive, isTrue);
      expect(model.initials, 'SA');
    });

    test('aman terhadap field yang hilang / tidak dikenal', () {
      final model = UserModel.fromJson({'name': 'Tanpa Email'});
      expect(model.id, '');
      expect(model.email, '');
      expect(model.role, UserRole.siswa);
      expect(model.status, AccountStatus.pending);
      expect(model.needsOnboarding, isFalse);
      expect(model.classId, isNull);
    });

    test('toJson -> fromJson bersifat bolak-balik', () {
      final original = UserModel.fromJson({
        'id': 'u1',
        'name': 'Budi Santoso',
        'email': 'budi@sekolah.sch.id',
        'role': 'siswa',
        'status': 'pending',
        'needsOnboarding': true,
        'nis': '2201001',
        'class': {'id': 'c2', 'name': 'XI IPS 2'},
      });

      final restored = UserModel.fromJson(original.toJson());

      expect(restored, original);
      expect(restored.className, 'XI IPS 2');
      expect(restored.needsOnboarding, isTrue);
    });
  });

  group('AuthSessionModel', () {
    test('memetakan user, token, dan flag pengguna baru', () {
      final session = AuthSessionModel.fromJson({
        'user': {
          'id': 'u1',
          'name': 'Budi',
          'email': 'budi@sekolah.sch.id',
          'status': 'pending',
        },
        'tokens': {
          'accessToken': 'a.b.c',
          'refreshToken': 'r.e.f',
          'expiresIn': 900,
        },
        'isNewUser': true,
      });

      expect(session.user.name, 'Budi');
      expect(session.tokens.accessToken, 'a.b.c');
      expect(session.tokens.refreshToken, 'r.e.f');
      expect(session.tokens.expiresInSeconds, 900);
      expect(session.isNewUser, isTrue);
    });
  });

  group('DeviceSessionModel', () {
    test('memetakan sesi perangkat', () {
      final session = DeviceSessionModel.fromJson({
        'id': 's1',
        'deviceName': 'Pixel 8 • Android 15',
        'platform': 'android',
        'ipAddress': '103.28.1.2',
        'lastActiveAt': '2026-12-05T01:00:00.000Z',
        'createdAt': '2026-12-01T01:00:00.000Z',
        'isCurrent': true,
      });

      expect(session.deviceName, 'Pixel 8 • Android 15');
      expect(session.platform, 'android');
      expect(session.isCurrent, isTrue);
      expect(session.lastActiveAt, DateTime.utc(2026, 12, 5, 1));
    });
  });
}
