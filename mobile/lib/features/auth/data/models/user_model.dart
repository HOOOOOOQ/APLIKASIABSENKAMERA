import '../../domain/entities/user.dart';

/// Model data pengguna — bertanggung jawab atas konversi JSON.
class UserModel extends User {
  const UserModel({
    required super.id,
    required super.name,
    required super.email,
    super.role,
    super.requestedRole,
    super.status,
    super.needsOnboarding,
    super.title,
    super.nis,
    super.nip,
    super.classId,
    super.className,
    super.avatarUrl,
    super.phone,
    super.bio,
    super.birthDate,
    super.address,
    super.rejectionReason,
    super.emailVerified,
    super.faceRegistered,
    super.lastLoginAt,
    super.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final classInfo = json['class'];
    String? classId;
    String? className;
    if (classInfo is Map) {
      classId = classInfo['id']?.toString();
      className = classInfo['name'] as String?;
    } else if (json['classId'] != null) {
      classId = json['classId'].toString();
    }

    return UserModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: UserRole.fromString(json['role'] as String?),
      requestedRole: json['requestedRole'] == null
          ? null
          : UserRole.fromString(json['requestedRole'] as String?),
      status: AccountStatus.fromString(json['status'] as String?),
      needsOnboarding: json['needsOnboarding'] as bool? ?? false,
      title: json['title'] as String?,
      nis: json['nis'] as String?,
      nip: json['nip'] as String?,
      classId: classId,
      className: className,
      avatarUrl: json['avatarUrl'] as String?,
      phone: json['phone'] as String?,
      bio: json['bio'] as String?,
      birthDate: _parseDate(json['birthDate']),
      address: json['address'] as String?,
      rejectionReason: json['rejectionReason'] as String?,
      emailVerified: json['emailVerified'] as bool? ?? false,
      faceRegistered: json['faceRegistered'] as bool? ?? false,
      lastLoginAt: _parseDate(json['lastLoginAt']),
      createdAt: _parseDate(json['createdAt']),
    );
  }

  factory UserModel.fromEntity(User user) => UserModel(
        id: user.id,
        name: user.name,
        email: user.email,
        role: user.role,
        requestedRole: user.requestedRole,
        status: user.status,
        needsOnboarding: user.needsOnboarding,
        title: user.title,
        nis: user.nis,
        nip: user.nip,
        classId: user.classId,
        className: user.className,
        avatarUrl: user.avatarUrl,
        phone: user.phone,
        bio: user.bio,
        birthDate: user.birthDate,
        address: user.address,
        rejectionReason: user.rejectionReason,
        emailVerified: user.emailVerified,
        faceRegistered: user.faceRegistered,
        lastLoginAt: user.lastLoginAt,
        createdAt: user.createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role.value,
        'requestedRole': requestedRole?.value,
        'status': status.value,
        'needsOnboarding': needsOnboarding,
        'title': title,
        'nis': nis,
        'nip': nip,
        'class': classId == null
            ? null
            : {'id': classId, 'name': className},
        'avatarUrl': avatarUrl,
        'phone': phone,
        'bio': bio,
        'birthDate': birthDate?.toIso8601String(),
        'address': address,
        'rejectionReason': rejectionReason,
        'emailVerified': emailVerified,
        'faceRegistered': faceRegistered,
        'lastLoginAt': lastLoginAt?.toIso8601String(),
        'createdAt': createdAt?.toIso8601String(),
      };

  static DateTime? _parseDate(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }
}
