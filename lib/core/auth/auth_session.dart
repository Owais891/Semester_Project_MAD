import 'package:flutter/foundation.dart';
import 'package:crust_food/features/admin/data/admin_store.dart';
import 'package:crust_food/core/supabase/cloud_user_store.dart';

import 'customer_auth_gateway.dart';

enum AccountRole { customer, admin }

class AuthSession extends ChangeNotifier {
  AuthSession({CustomerAuthGateway? customerAuth})
    : _customerAuth = customerAuth ?? SupabaseCustomerAuthGateway();

  static AuthSession instance = AuthSession();

  final CustomerAuthGateway _customerAuth;
  AccountRole? _role;
  String? _email;

  AccountRole? get role => _role;
  String? get email => _email;
  bool get isAdmin => _role == AccountRole.admin;

  void initialize() {
    final currentEmail = _customerAuth.currentUserEmail;
    if (currentEmail != null) {
      _activate(
        _customerAuth.currentUserIsAdmin
            ? AccountRole.admin
            : AccountRole.customer,
        currentEmail,
      );
    }

    _customerAuth.authStateChanges.listen((email) {
      if (email == null) {
        _role = null;
        _email = null;
        CloudUserStore.instance.clear();
        notifyListeners();
      } else {
        _activate(
          _customerAuth.currentUserIsAdmin
              ? AccountRole.admin
              : AccountRole.customer,
          email,
        );
      }
    });
  }

  Future<bool> registerCustomer(
    String email,
    String password, {
    String fullName = '',
  }) async {
    final result = await _customerAuth.signUp(
      email: email.trim(),
      password: password,
      fullName: fullName.trim(),
    );
    if (result.email != null && result.hasSession) {
      _activate(AccountRole.customer, result.email!);
      return true;
    }
    return false;
  }

  Future<void> signInCustomer(String email, String password) async {
    final authenticatedEmail = await _customerAuth.signIn(
      email: email.trim(),
      password: password,
    );
    if (authenticatedEmail == null) {
      throw StateError('Supabase sign-in returned no authenticated user.');
    }
    _activate(AccountRole.customer, authenticatedEmail);
  }

  Future<bool> signInAdmin(String email, String password) async {
    final authenticatedEmail = await _customerAuth.signIn(
      email: email.trim(),
      password: password,
    );
    if (authenticatedEmail == null || !_customerAuth.currentUserIsAdmin) {
      await _customerAuth.signOut();
      return false;
    }
    _activate(AccountRole.admin, authenticatedEmail);
    return true;
  }

  Future<void> signOut() async {
    if (_role != null) await _customerAuth.signOut();
    _role = null;
    _email = null;
    notifyListeners();
    await CloudUserStore.instance.clear();
  }

  void _activate(AccountRole role, String email) {
    _role = role;
    _email = email;
    notifyListeners();
    if (role == AccountRole.customer || role == AccountRole.admin) {
      AdminStore.instance.refreshAfterAuthentication();
    }
    if (role == AccountRole.customer) {
      CloudUserStore.instance.load();
    }
  }
}
