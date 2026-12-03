import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api/api_client.dart';
import '../models/user_model.dart';

final authProvider = AsyncNotifierProvider<AuthNotifier, UserModel?>(AuthNotifier.new);

class AuthNotifier extends AsyncNotifier<UserModel?> {
  @override
  Future<UserModel?> build() async {
    final token = await apiClient.getToken();
    if (token == null) return null;
    try {
      final data = await apiClient.getProfile();
      final user = UserModel.fromJson(data);
      await apiClient.saveLastAccount(user.phone, user.name);
      return user;
    } catch (_) {
      await apiClient.clearToken();
      return null;
    }
  }

  Future<void> login(String phone, String password) async {
    final data = await apiClient.login(phone, password);
    await apiClient.saveToken(data['token']);
    final user = UserModel.fromJson(data['user']);
    await apiClient.saveLastAccount(user.phone, user.name);
    state = AsyncData(user);
  }

  Future<void> loginWithPin(String? phone, String pin) async {
    final data = await apiClient.loginWithPin(phone, pin);
    await apiClient.saveToken(data['token']);
    final user = UserModel.fromJson(data['user']);
    await apiClient.saveLastAccount(user.phone, user.name);
    state = AsyncData(user);
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
    required String pin,
  }) async {
    final data = await apiClient.register(
      name: name,
      email: email,
      phone: phone,
      password: password,
      passwordConfirmation: passwordConfirmation,
      pin: pin,
    );
    await apiClient.saveToken(data['token']);
    final user = UserModel.fromJson(data['user']);
    await apiClient.saveLastAccount(user.phone, user.name);
    state = AsyncData(user);
  }

  Future<void> refreshProfile() async {
    try {
      final data = await apiClient.getProfile();
      final user = UserModel.fromJson(data);
      await apiClient.saveLastAccount(user.phone, user.name);
      state = AsyncData(user);
    } catch (_) {}
  }

  Future<void> logout() async {
    state = const AsyncLoading();
    try {
      await apiClient.logout();
    } catch (_) {
      await apiClient.clearToken();
    }
    state = const AsyncData(null);
  }
}
