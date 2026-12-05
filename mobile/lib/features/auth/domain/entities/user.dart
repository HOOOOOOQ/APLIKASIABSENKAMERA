/// Peran pengguna (RBAC). Nilai string mengikuti backend.
enum UserRole {
  superAdmin('super_admin'),
  kepalaSekolah('kepala_sekolah'),
  wakasekKurikulum('wakasek_kurikulum'),
  wakasekKesiswaan('wakasek_kesiswaan'),
  waliKelas('wali_kelas'),
  guruMapel('guru_mapel'),
  guruBk('guru_bk'),
  stafTu('staf_tu'),
  ketuaKelas('ketua_kelas'),
  siswa('siswa'),
  orangTua('orang_tua');

  const UserRole(this.value);

  final String value;

  static UserRole fromString(String? value) => UserRole.values.firstWhere(
        (role) => role.value == value,
        orElse: () => UserRole.siswa,
      );

  bool get isStudent => this == UserRole.siswa || this == UserRole.ketuaKelas;

  bool get isTeacher => const {
        UserRole.kepalaSekolah,
        UserRole.wakasekKurikulum,
        UserRole.wakasekKesiswaan,
        UserRole.waliKelas,
        UserRole.guruMapel,
        UserRole.guruBk,
      }.contains(this);

  bool get isParent => this == UserRole.orangTua;

  bool get isAdmin => this == UserRole.superAdmin || this == UserRole.stafTu;
}

/// Status verifikasi akun oleh admin sekolah.
enum AccountStatus {
  pending('pending'),
  active('active'),
  rejected('rejected'),
  suspended('suspended');

  const AccountStatus(this.value);

  final String value;

  static AccountStatus fromString(String? value) =>
      AccountStatus.values.firstWhere(
        (status) => status.value == value,
        orElse: () => AccountStatus.pending,
      );
}

/// Entitas pengguna (domain) — bebas dari detail JSON.
class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    this.role = UserRole.siswa,
    this.requestedRole,
    this.status = AccountStatus.pending,
    this.needsOnboarding = false,
    this.title,
    this.nis,
    this.nip,
    this.classId,
    this.className,
    this.avatarUrl,
    this.phone,
    this.bio,
    this.birthDate,
    this.address,
    this.rejectionReason,
    this.emailVerified = false,
    this.faceRegistered = false,
    this.lastLoginAt,
    this.createdAt,
  });

  final String id;
  final String name;
  final String email;

  /// Peran final (ditetapkan admin). Hanya berlaku bila [status] == active.
  final UserRole role;

  /// Peran yang diminta saat onboarding.
  final UserRole? requestedRole;
  final AccountStatus status;
  final bool needsOnboarding;

  /// Jabatan, mis. "Kepala Laboratorium".
  final String? title;
  final String? nis;
  final String? nip;
  final String? classId;
  final String? className;
  final String? avatarUrl;
  final String? phone;
  final String? bio;
  final DateTime? birthDate;
  final String? address;
  final String? rejectionReason;
  final bool emailVerified;
  final bool faceRegistered;
  final DateTime? lastLoginAt;
  final DateTime? createdAt;

  bool get isActive => status == AccountStatus.active;

  bool get isPending => status == AccountStatus.pending;

  bool get isRejected => status == AccountStatus.rejected;

  /// Inisial untuk avatar, mis. "Budi Santoso" -> "BS".
  String get initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  User copyWith({
    String? name,
    String? email,
    UserRole? role,
    UserRole? requestedRole,
    AccountStatus? status,
    bool? needsOnboarding,
    String? title,
    String? nis,
    String? nip,
    String? classId,
    String? className,
    String? avatarUrl,
    String? phone,
    String? bio,
    DateTime? birthDate,
    String? address,
    String? rejectionReason,
    bool? emailVerified,
    bool? faceRegistered,
    DateTime? lastLoginAt,
  }) {
    return User(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      requestedRole: requestedRole ?? this.requestedRole,
      status: status ?? this.status,
      needsOnboarding: needsOnboarding ?? this.needsOnboarding,
      title: title ?? this.title,
      nis: nis ?? this.nis,
      nip: nip ?? this.nip,
      classId: classId ?? this.classId,
      className: className ?? this.className,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      phone: phone ?? this.phone,
      bio: bio ?? this.bio,
      birthDate: birthDate ?? this.birthDate,
      address: address ?? this.address,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      emailVerified: emailVerified ?? this.emailVerified,
      faceRegistered: faceRegistered ?? this.faceRegistered,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      createdAt: createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is User &&
          other.id == id &&
          other.name == name &&
          other.email == email &&
          other.role == role &&
          other.requestedRole == requestedRole &&
          other.status == status &&
          other.needsOnboarding == needsOnboarding &&
          other.title == title &&
          other.nis == nis &&
          other.nip == nip &&
          other.classId == classId &&
          other.className == className &&
          other.avatarUrl == avatarUrl &&
          other.phone == phone &&
          other.bio == bio &&
          other.birthDate == birthDate &&
          other.address == address &&
          other.rejectionReason == rejectionReason &&
          other.emailVerified == emailVerified &&
          other.faceRegistered == faceRegistered;

  @override
  int get hashCode => Object.hashAll([
        id,
        name,
        email,
        role,
        requestedRole,
        status,
        needsOnboarding,
        title,
        nis,
        nip,
        classId,
        className,
        avatarUrl,
        phone,
        bio,
        birthDate,
        address,
        rejectionReason,
        emailVerified,
        faceRegistered,
      ]);
}
