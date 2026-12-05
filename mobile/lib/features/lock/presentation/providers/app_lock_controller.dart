import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import '../../../../core/router/router_refresh.dart';

@immutable
class AppLockState {
  const AppLockState({
    this.initialized = false,
    this.enabled = false,
    this.biometricEnabled = false,
    this.biometricAvailable = false,
    this.isLocked = false,
    this.isAuthenticating = false,
    this.failedAttempts = 0,
  });

  final bool initialized;

  /// Kunci aplikasi aktif (PIN sudah dibuat).
  final bool enabled;
  final bool biometricEnabled;
  final bool biometricAvailable;

  /// Sedang menampilkan layar kunci.
  final bool isLocked;
  final bool isAuthenticating;
  final int failedAttempts;

  AppLockState copyWith({
    bool? initialized,
    bool? enabled,
    bool? biometricEnabled,
    bool? biometricAvailable,
    bool? isLocked,
    bool? isAuthenticating,
    int? failedAttempts,
  }) {
    return AppLockState(
      initialized: initialized ?? this.initialized,
      enabled: enabled ?? this.enabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      biometricAvailable: biometricAvailable ?? this.biometricAvailable,
      isLocked: isLocked ?? this.isLocked,
      isAuthenticating: isAuthenticating ?? this.isAuthenticating,
      failedAttempts: failedAttempts ?? this.failedAttempts,
    );
  }
}

/// Mengelola kunci aplikasi: PIN 6 digit (hash SHA-256 + salt) dan biometrik.
class AppLockController extends StateNotifier<AppLockState> {
  AppLockController({
    required FlutterSecureStorage storage,
    required LocalAuthentication localAuth,
    required void Function() onChanged,
  })  : _storage = storage,
        _localAuth = localAuth,
        _onChanged = onChanged,
        super(const AppLockState());

  static const _kEnabled = 'lock_enabled';
  static const _kBiometric = 'lock_biometric';
  static const _kPinHash = 'lock_pin_hash';
  static const _kPinSalt = 'lock_pin_salt';

  final FlutterSecureStorage _storage;
  final LocalAuthentication _localAuth;
  final void Function() _onChanged;

  Future<void> initialize() async {
    if (state.initialized) return;
    final enabled = await _storage.read(key: _kEnabled) == 'true';
    final biometricPref = await _storage.read(key: _kBiometric) == 'true';
    final available = await isBiometricAvailable();

    state = state.copyWith(
      initialized: true,
      enabled: enabled,
      biometricAvailable: available,
      biometricEnabled: biometricPref && available,
      isLocked: enabled,
    );
    _onChanged();
  }

  Future<bool> isBiometricAvailable() async {
    try {
      return await _localAuth.isDeviceSupported() &&
          await _localAuth.canCheckBiometrics;
    } on PlatformException {
      return false;
    }
  }

  /// Mengaktifkan kunci dengan PIN baru.
  Future<void> enable({
    required String pin,
    required bool useBiometric,
  }) async {
    final salt = _randomHex(16);
    await _storage.write(key: _kPinSalt, value: salt);
    await _storage.write(key: _kPinHash, value: _hashPin(pin, salt));
    await _storage.write(key: _kEnabled, value: 'true');
    await _storage.write(
      key: _kBiometric,
      value: useBiometric ? 'true' : 'false',
    );

    state = state.copyWith(
      enabled: true,
      biometricEnabled: useBiometric && state.biometricAvailable,
      isLocked: false,
      failedAttempts: 0,
    );
    _onChanged();
  }

  /// Mematikan kunci. Mengembalikan false bila PIN salah.
  Future<bool> disable(String currentPin) async {
    if (!await verifyPin(currentPin)) return false;
    await _storage.delete(key: _kEnabled);
    await _storage.delete(key: _kBiometric);
    await _storage.delete(key: _kPinHash);
    await _storage.delete(key: _kPinSalt);

    state = state.copyWith(
      enabled: false,
      biometricEnabled: false,
      isLocked: false,
      failedAttempts: 0,
    );
    _onChanged();
    return true;
  }

  Future<bool> verifyPin(String pin) async {
    final salt = await _storage.read(key: _kPinSalt);
    final storedHash = await _storage.read(key: _kPinHash);
    if (salt == null || storedHash == null) return false;
    return _hashPin(pin, salt) == storedHash;
  }

  Future<bool> unlockWithPin(String pin) async {
    final ok = await verifyPin(pin);
    if (ok) {
      state = state.copyWith(isLocked: false, failedAttempts: 0);
      _onChanged();
    } else {
      state = state.copyWith(failedAttempts: state.failedAttempts + 1);
    }
    return ok;
  }

  Future<bool> unlockWithBiometric(String localizedReason) async {
    if (!state.biometricAvailable || state.isAuthenticating) return false;
    state = state.copyWith(isAuthenticating: true);
    try {
      final ok = await _localAuth.authenticate(
        localizedReason: localizedReason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      state = state.copyWith(
        isAuthenticating: false,
        isLocked: ok ? false : state.isLocked,
        failedAttempts: ok ? 0 : state.failedAttempts,
      );
      if (ok) _onChanged();
      return ok;
    } on PlatformException {
      state = state.copyWith(isAuthenticating: false);
      return false;
    }
  }

  /// Mengunci aplikasi (dipanggil saat app masuk background).
  void lock() {
    if (!state.enabled || state.isLocked || state.isAuthenticating) return;
    state = state.copyWith(isLocked: true);
    _onChanged();
  }

  static String _hashPin(String pin, String salt) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();

  static String _randomHex(int length) {
    final random = Random.secure();
    return List.generate(
      length,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}

final appLockControllerProvider =
    StateNotifierProvider<AppLockController, AppLockState>((ref) {
  return AppLockController(
    storage: const FlutterSecureStorage(),
    localAuth: LocalAuthentication(),
    onChanged: ref.read(routerRefreshProvider).refresh,
  );
});
