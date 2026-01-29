import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_state.dart';
import '../domain/user.dart';

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => AuthState();

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    
    // Simulate API call
    await Future.delayed(const Duration(seconds: 1));
    
    if (email == 'demo@rytes.com' && password == 'password123') {
      state = state.copyWith(
        isLoading: false,
        user: User(id: '1', email: email, displayName: 'Demo User'),
      );
    } else {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Invalid email or password',
      );
    }
  }

  void logout() {
    state = AuthState();
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(() {
  return AuthController();
});
