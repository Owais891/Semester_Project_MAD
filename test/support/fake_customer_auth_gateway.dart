import 'dart:async';

import 'package:crust_food/core/auth/customer_auth_gateway.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeCustomerAuthGateway implements CustomerAuthGateway {
  final Map<String, String> _accounts = {};
  final StreamController<String?> _authChanges =
      StreamController<String?>.broadcast(sync: true);
  String? _currentEmail;

  @override
  String? get currentUserEmail => _currentEmail;

  @override
  bool get currentUserIsAdmin => false;

  @override
  Stream<String?> get authStateChanges => _authChanges.stream;

  @override
  Future<CustomerSignUpResult> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final normalizedEmail = email.toLowerCase();
    if (_accounts.containsKey(normalizedEmail)) {
      throw AuthException('An account already exists for this email.');
    }
    _accounts[normalizedEmail] = password;
    _currentEmail = normalizedEmail;
    _authChanges.add(_currentEmail);
    return CustomerSignUpResult(email: _currentEmail, hasSession: true);
  }

  @override
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.toLowerCase();
    if (_accounts[normalizedEmail] != password) {
      throw AuthException(
        'Email or password is incorrect. Create an account first.',
      );
    }
    _currentEmail = normalizedEmail;
    _authChanges.add(_currentEmail);
    return _currentEmail;
  }

  @override
  Future<void> signOut() async {
    _currentEmail = null;
    _authChanges.add(null);
  }

  Future<void> dispose() => _authChanges.close();
}
