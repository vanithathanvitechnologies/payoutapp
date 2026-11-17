import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';

class AuthService {
  final LocalAuthentication _localAuth = LocalAuthentication();
  static int? _activeUserId;

  static const String _keyBiometricEnabled = 'biometric_enabled';
  static const String _keyBiometricType =
      'biometric_type'; // 'face' or 'fingerprint'
  static const String _keySavedUser = 'saved_user_json';
  static const String _keyAuthToken = 'auth_token';
  static const String _keyServerUrl = 'server_api_url';

  // Check if device supports biometric hardware
  Future<bool> canAuthenticateWithBiometrics() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      return canCheck || isSupported;
    } catch (_) {
      return false;
    }
  }

  // Get available biometric types
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } catch (_) {
      return [];
    }
  }

  // Check if biometric login has been configured by the user
  Future<bool> isBiometricSetupDone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyBiometricEnabled) ?? false;
  }

  // Get saved user session
  Future<AppUser?> getSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_keySavedUser);
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final map = jsonDecode(jsonStr);
        return AppUser.fromJson(map);
      } catch (_) {}
    }
    return null;
  }

  // Trigger Biometric Scan (Fingerprint / Face ID)
  Future<bool> authenticateWithBiometrics({String? promptMessage}) async {
    try {
      final available = await getAvailableBiometrics();
      String biometricName = 'Fingerprint / Face ID';
      if (available.contains(BiometricType.face)) {
        biometricName = 'Face ID';
      } else if (available.contains(BiometricType.fingerprint)) {
        biometricName = 'Fingerprint';
      }

      final authenticated = await _localAuth.authenticate(
        localizedReason:
            promptMessage ?? 'Scan your $biometricName to login to Payout App',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      return authenticated;
    } on PlatformException catch (e) {
      // In desktop/emulators without biometric hardware or permissions,
      // fallback gracefully
      return false;
    } catch (_) {
      return false;
    }
  }

  // Enable Biometric Login after successful first-time username/password login
  Future<void> enableBiometrics(AppUser user, String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyBiometricEnabled, true);
    await prefs.setString(_keySavedUser, jsonEncode(user.toJson()));
    await prefs.setString(_keyAuthToken, token);

    // Detect type
    final biometrics = await getAvailableBiometrics();
    if (biometrics.contains(BiometricType.face)) {
      await prefs.setString(_keyBiometricType, 'face');
    } else {
      await prefs.setString(_keyBiometricType, 'fingerprint');
    }
  }

  // Disable / Reset Biometric Login
  Future<void> disableBiometrics() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyBiometricEnabled);
    await prefs.remove(_keyBiometricType);
  }

  // Logout
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keySavedUser);
    await prefs.remove(_keyAuthToken);
    await prefs.remove(_keyBiometricEnabled);
  }

  // Get the current logged-in user's ID (for per-user data scoping)
  Future<int> getCurrentUserId() async {
    final activeUserId = _activeUserId;
    if (activeUserId != null) return activeUserId;

    final user = await getSavedUser();
    return user?.id ?? 0;
  }

  static void setCurrentUserId(int? userId) {
    _activeUserId = userId;
  }

  // Internal fixed backend API URL (hidden from UI)
  static const String _defaultBaseUrl =
      'https://ttbilling.in/payoutapp/web_admin_api/api';

  Future<String> getServerUrl() async {
    return _defaultBaseUrl;
  }

  Future<void> setServerUrl(String url) async {
    // No-op for security: URL is locked to production backend
  }
}
