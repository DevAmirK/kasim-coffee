import 'dart:convert';

import 'local_storage_service.dart';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';

const projectUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://ywavjezlzddmumonxhuw.supabase.co',
);
const publishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: 'sb_publishable_sFNhUxBLEYbeYSog6BbsfA_nO7gn4py',
);

class SecureSession extends sb.LocalStorage {
  const SecureSession();
  static const storage = FlutterSecureStorage();
  static const key = 'kasim.session';

  @override
  Future<void> initialize() async {}
  @override
  Future<String?> accessToken() => storage.read(key: key);
  @override
  Future<bool> hasAccessToken() => storage.containsKey(key: key);
  @override
  Future<void> removePersistedSession() => storage.delete(key: key);
  @override
  Future<void> persistSession(String value) =>
      storage.write(key: key, value: value);
}

class AuthStore {
  static String? lastEmail;
  static Future<User?> initialize() async {
    if (projectUrl.isEmpty || publishableKey.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    lastEmail = prefs.getString('last_email');
    final old = prefs.getString('active_user_profile');
    if (old != null) {
      try {
        final profile = jsonDecode(old);
        if (profile is Map && profile['email'] is String) {
          lastEmail ??= profile['email'] as String;
        }
      } on FormatException {
        /* Ignore damaged profiles from older builds. */
      }
    }
    await sb.Supabase.initialize(
      url: projectUrl,
      publishableKey: publishableKey,
      authOptions: const sb.FlutterAuthClientOptions(
        localStorage: SecureSession(),
        detectSessionInUri: false,
      ),
    );
    final user = sb.Supabase.instance.client.auth.currentUser;
    return user == null ? null : profile(user);
  }

  static User profile(sb.User account) {
    final data = account.userMetadata;
    final email = account.email ?? '';
    lastEmail = email;
    return User(
      id: account.id,
      name: data?['name']?.toString() ?? email.split('@').first,
      email: email,
      coffeeLevel: data?['coffeeLevel']?.toString() ?? 'Beginner',
    );
  }

  static Future<User> authenticate(
    String email,
    String password, {
    String? name,
    String? level,
  }) async {
    if (projectUrl.isEmpty || publishableKey.isEmpty) {
      throw const sb.AuthException('Missing Supabase configuration');
    }
    final auth = sb.Supabase.instance.client.auth;
    final result = name == null
        ? await auth.signInWithPassword(email: email.trim(), password: password)
        : await auth.signUp(
            email: email.trim(),
            password: password,
            data: {'name': name, 'coffeeLevel': level},
          );
    if (result.session == null) {
      throw const sb.AuthException(
        'Check your email to confirm your account, then sign in.',
      );
    }
    final user = profile(result.session!.user);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_email', user.email);
    final old = prefs.getString('active_user_profile');
    if (old != null) {
      try {
        final legacy = jsonDecode(old);
        if (legacy is Map &&
            legacy['email']?.toString().trim().toLowerCase() ==
                user.email.toLowerCase()) {
          final store = LocalStorageService(prefs, account: user.id);
          for (final key in [
            LocalStorageService.nameKey,
            LocalStorageService.notesKey,
          ]) {
            final value = prefs.getString(key);
            if (value != null && !prefs.containsKey(store.scoped(key))) {
              await prefs.setString(store.scoped(key), value);
            }
          }
          await prefs.remove('active_user_profile');
        }
      } on FormatException {
        await prefs.remove('active_user_profile');
      }
    }
    return user;
  }

  static Future<void> clearSession() =>
      sb.Supabase.instance.client.auth.signOut(scope: sb.SignOutScope.local);
}
