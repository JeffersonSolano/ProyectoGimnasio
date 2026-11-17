import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/session_manager.dart';
import '../../data/models/auth_model.dart';
import '../../domain/entities/auth_entity.dart';

class AuthLocalDataSource {
  static const String _userKey = 'auth_user';

  Future<void> saveSession(AuthSession session) async {
    await SessionManager.save(session.token);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _userKey,
      jsonEncode((session.user as AuthUserModel).toJson()),
    );
  }

  Future<AuthSession?> getSession() async {
    await SessionManager.load();

    if (SessionManager.token == null || SessionManager.token!.isEmpty) {
      return null;
    }

    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_userKey);

    if (userJson == null || userJson.isEmpty) {
      return null;
    }

    try {
      final userMap = jsonDecode(userJson) as Map<String, dynamic>;
      return AuthSessionModel(
        token: SessionManager.token!,
        user: AuthUserModel.fromJson(userMap),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> clearSession() async {
    await SessionManager.clear();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
  }
}
