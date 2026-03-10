import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/session.dart';
import '../models/user.dart';
import 'api_provider.dart';

final sessionProvider = AsyncNotifierProvider<SessionNotifier, UserSession?>(
  SessionNotifier.new,
);

class SessionNotifier extends AsyncNotifier<UserSession?> {
  static const _storageKey = 'medical_session';
  SharedPreferences? _prefs;

  @override
  Future<UserSession?> build() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_storageKey);
    if (raw == null) {
      return null;
    }
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return UserSession.fromJson(decoded);
  }

  Future<UserSession> login(String email, String password) async {
    state = const AsyncLoading();
    try {
      final api = ref.read(apiProvider);
      final data = await api.getList(
        '/users',
        query: {
          'email': 'eq.$email',
          'select': '*',
        },
      );
      if (data.isEmpty) {
        throw Exception('No account found for that email.');
      }
      final user = User.fromJson(data.first as Map<String, dynamic>);
      if (user.passwordHash == null || user.passwordHash != password) {
        throw Exception('Invalid password.');
      }
      final session = UserSession(
        userId: user.id,
        role: user.role,
        name: user.name ?? user.email,
        shopName: user.shopName ?? '',
      );
      await _prefs!.setString(_storageKey, jsonEncode(session.toJson()));
      state = AsyncValue.data(session);
      return session;
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
      rethrow;
    }
  }

  Future<void> logout() async {
    await _prefs?.remove(_storageKey);
    state = const AsyncValue.data(null);
  }
}
