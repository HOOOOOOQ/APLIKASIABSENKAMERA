import '../../domain/entities/auth_session.dart';
import 'user_model.dart';

class AuthTokensModel extends AuthTokens {
  const AuthTokensModel({
    required super.accessToken,
    required super.refreshToken,
    super.expiresInSeconds,
  });

  factory AuthTokensModel.fromJson(Map<String, dynamic> json) =>
      AuthTokensModel(
        accessToken: json['accessToken'] as String? ?? '',
        refreshToken: json['refreshToken'] as String? ?? '',
        expiresInSeconds: (json['expiresIn'] as num?)?.toInt() ?? 900,
      );
}

class AuthSessionModel extends AuthSession {
  const AuthSessionModel({
    required UserModel super.user,
    required AuthTokensModel super.tokens,
    super.isNewUser,
  });

  /// Tipe [user] dipersempit ke [UserModel] (field di superclass bertipe `User`).
  @override
  UserModel get user => super.user as UserModel;

  factory AuthSessionModel.fromJson(Map<String, dynamic> json) =>
      AuthSessionModel(
        user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
        tokens: AuthTokensModel.fromJson(json['tokens'] as Map<String, dynamic>),
        isNewUser: json['isNewUser'] as bool? ?? false,
      );
}

class DeviceSessionModel extends DeviceSession {
  const DeviceSessionModel({
    required super.id,
    required super.deviceName,
    required super.platform,
    required super.lastActiveAt,
    required super.createdAt,
    super.ipAddress,
    super.isCurrent,
  });

  factory DeviceSessionModel.fromJson(Map<String, dynamic> json) =>
      DeviceSessionModel(
        id: (json['id'] ?? json['_id'] ?? '').toString(),
        deviceName: json['deviceName'] as String? ?? 'Perangkat tidak dikenal',
        platform: json['platform'] as String? ?? 'unknown',
        ipAddress: json['ipAddress'] as String?,
        lastActiveAt:
            DateTime.tryParse(json['lastActiveAt'] as String? ?? '') ??
                DateTime.now(),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        isCurrent: json['isCurrent'] as bool? ?? false,
      );
}
