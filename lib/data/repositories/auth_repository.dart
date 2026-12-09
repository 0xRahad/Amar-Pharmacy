import 'package:supabase_flutter/supabase_flutter.dart';

import '../remote/supabase_service.dart';

class AuthRepository {
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return SupabaseService.client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<AuthResponse> signUp({
    required String email,
    required String password,
  }) {
    return SupabaseService.client.auth.signUp(email: email, password: password);
  }

  Future<void> signOut() => SupabaseService.client.auth.signOut();

  User? get currentUser => SupabaseService.currentUser;

  Stream<AuthState> get authStateChanges => SupabaseService.authStateChanges;
}
