import 'package:supabase_flutter/supabase_flutter.dart';

import '../remote/supabase_service.dart';

class AuthRepository {
  Future<bool> signInWithGoogle() {
    return SupabaseService.client.auth.signInWithOAuth(
      OAuthProvider.google,
    );
  }

  Future<void> signOut() {
    return SupabaseService.client.auth.signOut();
  }

  User? get currentUser => SupabaseService.currentUser;

  bool get isSignedIn => SupabaseService.isSignedIn;

  Stream<AuthState> get authStateChanges => SupabaseService.authStateChanges;
}
