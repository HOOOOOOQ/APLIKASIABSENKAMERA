import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/features/admin/data/models/admin_models.dart';
import 'package:smart_absen/features/auth/data/models/user_model.dart';

void main() {
  group('paginatedFromJson', () {
    test('membaca daftar dan metadata halaman', () {
      final page = paginatedFromJson<Map<String, dynamic>>(
        <String, dynamic>{
          'items': [
            <String, dynamic>{'id': 'a'},
            <String, dynamic>{'id': 'b'},
          ],
          'page': 2,
          'limit': 20,
          'total': 45,
          'totalPages': 3,
        },
        (json) => json,
      );

      expect(page.items.length, 2);
      expect(page.page, 2);
      expect(page.limit, 20);
      expect(page.total, 45);
      expect(page.totalPages, 3);
      expect(page.hasPrevious, isTrue);
      expect(page.hasNext, isTrue);
    });

    test('aman terhadap respons yang tidak lengkap', () {
      final page = paginatedFromJson<Map<String, dynamic>>(
        <String, dynamic>{'items': 'bukan daftar'},
        (json) => json,
      );

      expect(page.items, isEmpty);
      expect(page.page, 1);
      expect(page.totalPages, 1);
      expect(page.hasPrevious, isFalse);
      expect(page.hasNext, isFalse);
    });
  });

  group('AuditLogModel', () {
    test('membaca entri audit log', () {
      final log = AuditLogModel.fromJson(<String, dynamic>{
        'id': 'log1',
        'actorId': 'u1',
        'actorName': 'Staf TU',
        'actorRole': 'staf_tu',
        'action': 'user.approve',
        'targetType': 'user',
        'targetId': 'u2',
        'targetLabel': 'siti@sekolah.sch.id',
        'metadata': <String, dynamic>{'after': <String, dynamic>{'status': 'active'}},
        'ipAddress': '10.0.0.5',
        'createdAt': '2026-12-05T08:30:00.000Z',
      });

      expect(log.id, 'log1');
      expect(log.actorName, 'Staf TU');
      expect(log.actorRole, 'staf_tu');
      expect(log.action, 'user.approve');
      expect(log.targetLabel, 'siti@sekolah.sch.id');
      expect(log.metadata?['after'], isA<Map<String, dynamic>>());
      expect(log.ipAddress, '10.0.0.5');
      expect(log.createdAt.toUtc(), DateTime.utc(2026, 12, 5, 8, 30));
    });

    test('aman terhadap field kosong', () {
      final log = AuditLogModel.fromJson(<String, dynamic>{'action': 'x'});

      expect(log.id, '');
      expect(log.actorName, isNull);
      expect(log.metadata, isNull);
    });
  });

  group('AttendanceReportModel', () {
    final json = <String, dynamic>{
      'range': <String, dynamic>{'from': '2026-11-29', 'to': '2026-12-05'},
      'studentCount': 2,
      'summary': <String, dynamic>{
        'hadir': 8,
        'terlambat': 1,
        'izin': 1,
        'sakit': 0,
        'alpa': 0,
        'total': 10,
        'persenHadir': 90,
      },
      'students': [
        <String, dynamic>{
          'userId': 'u1',
          'name': 'Budi',
          'nis': '2201001',
          'className': 'X IPA 1',
          'accountStatus': 'active',
          'hadir': 5,
          'terlambat': 0,
          'izin': 0,
          'sakit': 0,
          'alpa': 0,
          'total': 5,
          'persenHadir': 100,
        },
        <String, dynamic>{
          'userId': 'u2',
          'name': 'Siti',
          'nis': '2201002',
          'className': 'X IPA 1',
          'accountStatus': 'active',
          'hadir': 3,
          'terlambat': 1,
          'izin': 1,
          'sakit': 0,
          'alpa': 0,
          'total': 5,
          'persenHadir': 80,
        },
      ],
      'daily': [
        <String, dynamic>{
          'date': '2026-12-04',
          'hadir': 2,
          'terlambat': 0,
          'izin': 0,
          'sakit': 0,
          'alpa': 0,
          'total': 2,
        },
      ],
    };

    test('membaca ringkasan, siswa, dan rekap harian', () {
      final report = AttendanceReportModel.fromJson(json);

      expect(report.from, '2026-11-29');
      expect(report.to, '2026-12-05');
      expect(report.studentCount, 2);
      expect(report.summary.hadir, 8);
      expect(report.summary.total, 10);
      expect(report.summaryTotal, 10);
      expect(report.summaryPersenHadir, 90);
      expect(report.students.length, 2);
      expect(report.students.first.name, 'Budi');
      expect(report.students.first.counts.total, 5);
      expect(report.students.last.persenHadir, 80);
      expect(report.daily.single.date, '2026-12-04');
      expect(report.daily.single.total, 2);
    });

    test('aman terhadap respons kosong', () {
      final report = AttendanceReportModel.fromJson(<String, dynamic>{});

      expect(report.from, '');
      expect(report.studentCount, 0);
      expect(report.summary.total, 0);
      expect(report.students, isEmpty);
      expect(report.daily, isEmpty);
    });
  });

  group('DashboardModel', () {
    test('membaca ringkasan sekolah', () {
      final dashboard = DashboardModel.fromJson(<String, dynamic>{
        'today': '2026-12-05',
        'users': <String, dynamic>{
          'total': 42,
          'byStatus': <String, dynamic>{'active': 40, 'pending': 2},
          'byRole': <String, dynamic>{'siswa': 30},
        },
        'classes': 7,
        'subjects': 10,
        'attendanceToday': <String, dynamic>{
          'hadir': 25,
          'terlambat': 3,
          'izin': 1,
          'sakit': 1,
          'alpa': 0,
          'total': 30,
        },
        'recentAudit': [
          <String, dynamic>{
            'id': 'log1',
            'action': 'user.approve',
            'createdAt': '2026-12-05T08:30:00.000Z',
          },
        ],
      });

      expect(dashboard.today, '2026-12-05');
      expect(dashboard.users.total, 42);
      expect(dashboard.users.pending, 2);
      expect(dashboard.users.active, 40);
      expect(dashboard.users.byRole['siswa'], 30);
      expect(dashboard.classes, 7);
      expect(dashboard.subjects, 10);
      expect(dashboard.attendanceToday.total, 30);
      expect(dashboard.recentAudit.single.action, 'user.approve');
    });
  });

  group('UserModel (dipakai ulang untuk daftar akun admin)', () {
    test('membaca akun dari daftar admin', () {
      final user = UserModel.fromJson(<String, dynamic>{
        'id': 'u9',
        'name': 'Siti Aminah',
        'email': 'siti@sekolah.sch.id',
        'role': 'siswa',
        'requestedRole': 'siswa',
        'status': 'pending',
        'class': <String, dynamic>{'id': 'c1', 'name': 'X IPA 1'},
      });

      expect(user.id, 'u9');
      expect(user.isPending, isTrue);
      expect(user.requestedRole?.value, 'siswa');
      expect(user.className, 'X IPA 1');
    });
  });
}
