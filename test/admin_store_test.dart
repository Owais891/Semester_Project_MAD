import 'package:crust_food/features/admin/data/admin_store.dart';
import 'package:crust_food/features/home/data/menu_data.dart';
import 'package:crust_food/features/orders/domain/customer_order.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AdminStore', () {
    late AdminStore store;

    setUp(() {
      store = AdminStore();
    });

    tearDown(() {
      store.dispose();
    });

    test('menu price changes and removals update the shared menu', () async {
      final item = store.menuItems.first;

      store.updatePrice(item.name, 1450);
      expect(store.findMenuItem(item.name)?.price, 1450);

      expect(await store.removeMenuItem(item.name), isTrue);
      expect(store.findMenuItem(item.name), isNull);
    });

    test('customer orders are visible and staff can update their status', () {
      final item = store.menuItems.first;
      final order = CustomerOrder(
        id: 'order-123456',
        placedAt: DateTime(2026, 12, 13),
        lines: [OrderLine(item: item, quantity: 2)],
        customerName: 'Demo Customer',
        phone: '03001234567',
        address: 'Demo address, Islamabad',
        paymentMethod: 'Cash on delivery',
        subtotal: item.price * 2,
        deliveryFee: 150,
        status: 'Confirmed',
        customerEmail: 'demo@example.com',
      );

      store.addOrder(order);
      expect(store.orders, [order]);

      store.updateOrderStatus(order.id, 'Preparing');
      expect(store.orders.single.status, 'Preparing');
      expect(store.ordersForCustomer('DEMO@example.com'), [
        store.orders.single,
      ]);
      expect(store.ordersForCustomer('other@example.com'), isEmpty);
    });

    test(
      'invalid prices and unknown menu items do not change the menu',
      () async {
        final originalItems = store.menuItems;

        store.updatePrice(originalItems.first.name, 0);
        expect(await store.removeMenuItem('Unknown item'), isFalse);

        expect(store.menuItems, originalItems);
      },
    );

    test(
      'staff can add and edit a menu item without duplicate names',
      () async {
        const item = MenuItem(
          name: 'Test Sandwich',
          category: 'Sandwiches',
          description: 'Fresh toasted sandwich',
          price: 650,
          imageUrl: 'https://example.com/sandwich.jpg',
          badge: 'NEW',
        );

        expect(await store.addMenuItem(item), isTrue);
        expect(store.findMenuItem(item.name)?.price, 650);
        expect(await store.addMenuItem(item), isFalse);

        final updated = item.copyWith(
          description: 'Toasted sandwich with house sauce',
          price: 700,
          clearBadge: true,
        );
        expect(await store.updateMenuItem(updated), isTrue);
        expect(store.findMenuItem(item.name)?.price, 700);
        expect(
          store.findMenuItem(item.name)?.description,
          'Toasted sandwich with house sauce',
        );
        expect(store.findMenuItem(item.name)?.badge, isNull);
      },
    );
  });
}
