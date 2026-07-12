import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:repository_app/core/models/models.dart';
import 'package:repository_app/core/network/api_client.dart';
import 'package:repository_app/core/services/api_service.dart';
import 'package:repository_app/core/storage/token_storage.dart';

final authStateProvider = StateNotifierProvider<AuthNotifier, AsyncValue<UserModel?>>((ref) {
  return AuthNotifier(
    ref.watch(apiServiceProvider),
    ref.watch(tokenStorageProvider),
  );
});

class AuthNotifier extends StateNotifier<AsyncValue<UserModel?>> {
  AuthNotifier(this._api, this._tokenStorage) : super(const AsyncValue.loading()) {
    _init();
  }

  final ApiService _api;
  final TokenStorage _tokenStorage;

  Future<void> _init() async {
    try {
      final token = await _tokenStorage.getToken();
      if (token == null) {
        state = const AsyncValue.data(null);
        return;
      }
      final user = await _api.getMe();
      state = AsyncValue.data(user);
    } catch (_) {
      await _tokenStorage.deleteToken();
      state = const AsyncValue.data(null);
    }
  }

  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      final user = await _api.login(email, password);
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    int? departmentId,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = await _api.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
        departmentId: departmentId,
      );
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> logout() async {
    await _api.logout();
    state = const AsyncValue.data(null);
  }
}
