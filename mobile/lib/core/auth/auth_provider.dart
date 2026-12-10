import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/api_client.dart';
import '../storage/local_storage.dart';

class AuthState {
  final String? token;
  final String? email;
  final String? fullName;
  final bool isLoading;

  const AuthState({
    this.token,
    this.email,
    this.fullName,
    this.isLoading = false,
  });

  bool get isAuthenticated => token != null && token!.isNotEmpty;
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    _restoreSession();
    return const AuthState();
  }

  Future<void> _restoreSession() async {
    final token = await localStorage.readToken();
    if (token == null || token.isEmpty) return;
    try {
      final me = await apiClient.getJson('/users/me', token: token);
      state = AuthState(
        token: token,
        email: me['email'] as String?,
        fullName: me['full_name'] as String?,
      );
    } catch (_) {
      await localStorage.deleteToken();
    }
  }

  Future<void> registerWithEmail({
    required String email,
    required String password,
    String? fullName,
  }) async {
    state = const AuthState(isLoading: true);
    try {
      final res = await apiClient.postJson('/auth/email/register', {
        'email': email,
        'password': password,
        if (fullName != null && fullName.isNotEmpty) 'full_name': fullName,
      });
      final token = res['access_token'] as String;
      await localStorage.saveToken(token);
      final me = await apiClient.getJson('/users/me', token: token);
      state = AuthState(
        token: token,
        email: me['email'] as String?,
        fullName: me['full_name'] as String?,
      );
    } catch (e) {
      state = const AuthState();
      rethrow;
    }
  }

  Future<void> loginWithEmail({
    required String email,
    required String password,
  }) async {
    state = const AuthState(isLoading: true);
    try {
      final res = await apiClient.postJson('/auth/email/login', {
        'email': email,
        'password': password,
      });
      final token = res['access_token'] as String;
      await localStorage.saveToken(token);
      final me = await apiClient.getJson('/users/me', token: token);
      state = AuthState(
        token: token,
        email: me['email'] as String?,
        fullName: me['full_name'] as String?,
      );
    } catch (e) {
      state = const AuthState();
      rethrow;
    }
  }


  Future<bool> loginWithGoogle() async {
    state = const AuthState(isLoading: true);
    try {
      final account = await GoogleSignIn(scopes: ['email', 'profile']).signIn();
      if (account == null) {
        state = const AuthState();
        return false;
      }
      final res = await apiClient.postJson('/auth/google', {
        'email': account.email,
        'provider_user_id': account.id,
        if (account.displayName != null && account.displayName!.isNotEmpty)
          'full_name': account.displayName,
      });
      final token = res['access_token'] as String;
      await localStorage.saveToken(token);
      final me = await apiClient.getJson('/users/me', token: token);
      state = AuthState(
        token: token,
        email: me['email'] as String?,
        fullName: me['full_name'] as String?,
      );
      return true;
    } catch (e) {
      state = const AuthState();
      rethrow;
    }
  }
  Future<void> logout() async {
    await localStorage.deleteToken();
    state = const AuthState();
  }

  Future<void> deleteAccount() async {
    final token = state.token;
    if (token == null) return;
    await apiClient.delete('/auth/delete-account', token: token);
    await localStorage.deleteToken();
    state = const AuthState();
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
