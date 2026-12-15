import 'package:crust_food/core/auth/auth_session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_customer_auth_gateway.dart';

void main() {
  group('AuthSession', () {
    test(
      'customer registration and sign-in activate the customer role',
      () async {
        final gateway = FakeCustomerAuthGateway();
        final session = AuthSession(customerAuth: gateway);
        addTearDown(session.dispose);
        addTearDown(gateway.dispose);

        expect(
          await session.registerCustomer('user@example.com', 'secret123'),
          isTrue,
        );
        expect(session.role, AccountRole.customer);
        expect(session.email, 'user@example.com');

        await session.signOut();
        await session.signInCustomer('USER@example.com', 'secret123');
        expect(session.role, AccountRole.customer);
      },
    );

    test('customer account cannot sign in to the admin role', () async {
      final gateway = FakeCustomerAuthGateway();
      final session = AuthSession(customerAuth: gateway);
      addTearDown(session.dispose);
      addTearDown(gateway.dispose);

      await session.registerCustomer('user@example.com', 'secret123');
      await session.signOut();
      expect(
        await session.signInAdmin('user@example.com', 'secret123'),
        isFalse,
      );
      expect(session.isAdmin, isFalse);
    });

    test('customer sign-out clears the local session', () async {
      final gateway = FakeCustomerAuthGateway();
      final session = AuthSession(customerAuth: gateway);
      addTearDown(session.dispose);
      addTearDown(gateway.dispose);

      await session.registerCustomer('user@example.com', 'secret123');
      await session.signOut();

      expect(session.role, isNull);
      expect(session.email, isNull);
    });
  });
}
