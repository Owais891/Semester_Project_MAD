import 'package:supabase_flutter/supabase_flutter.dart';

class CustomerSignUpResult {
  const CustomerSignUpResult({required this.email, required this.hasSession});

  final String? email;
  final bool hasSession;
}

abstract interface class CustomerAuthGateway {
  String? get currentUserEmail;
  bool get currentUserIsAdmin;
  Stream<String?> get authStateChanges;

  Future<CustomerSignUpResult> signUp({
    required String email,
    required String password,
    required String fullName,
  });

  Future<String?> signIn({required String email, required String password});

  Future<void> signOut();
}

class SupabaseCustomerAuthGateway implements CustomerAuthGateway {
  SupabaseClient get _client => Supabase.instance.client;

  @override
  String? get currentUserEmail => _client.auth.currentUser?.email;

  @override
  bool get currentUserIsAdmin =>
      _client.auth.currentUser?.appMetadata['role'] == 'admin';

  @override
  Stream<String?> get authStateChanges => _client.auth.onAuthStateChange.map(
    (authState) => authState.session?.user.email,
  );

  @override
  Future<CustomerSignUpResult> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName},
    );
    return CustomerSignUpResult(
      email: response.user?.email,
      hasSession: response.session != null,
    );
  }

  @override
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    return response.user?.email;
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}
