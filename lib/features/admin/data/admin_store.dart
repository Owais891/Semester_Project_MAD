import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';

import '../../home/data/menu_data.dart' as menu;
import '../../orders/domain/customer_order.dart';

class AdminStore extends ChangeNotifier {
  AdminStore();

  static final instance = AdminStore();

  final List<menu.MenuItem> _menuItems = List.of(menu.menuItems);
  final List<CustomerOrder> _orders = [];
  bool _isInitialized = false;
  bool _hasLoadedCloudMenu = false;
  RealtimeChannel? _menuChannel;
  RealtimeChannel? _orderChannel;

  SupabaseClient get _client => Supabase.instance.client;

  List<menu.MenuItem> get menuItems => List.unmodifiable(_menuItems);
  List<CustomerOrder> get orders => List.unmodifiable(_orders);
  List<CustomerOrder> ordersForCustomer(String email) {
    final normalizedEmail = email.trim().toLowerCase();
    return List.unmodifiable(
      _orders.where(
        (order) => order.customerEmail.trim().toLowerCase() == normalizedEmail,
      ),
    );
  }

  Future<void> initialize() async {
    if (_isInitialized || !isSupabaseInitialized) return;
    _isInitialized = true;
    await _loadCloudData();
    _subscribeToCloudChanges();
  }

  Future<void> refreshAfterAuthentication() async {
    if (!isSupabaseInitialized) return;
    _isInitialized = false;
    await initialize();
  }

  Future<void> _loadCloudData() async {
    if (!isSupabaseInitialized) return;
    try {
      final menuRows = await _client
          .from('menu_items')
          .select(
            'name, category, description, price, image_url, badge, rating',
          )
          .eq('removed', false)
          .order('name');

      if (menuRows.isEmpty) {
        final isAdmin =
            _client.auth.currentUser?.appMetadata['role'] == 'admin';
        if (isAdmin) {
          final anyMenuRows = await _client
              .from('menu_items')
              .select('name')
              .limit(1);
          if (anyMenuRows.isEmpty) {
            await _seedMenu();
            _menuItems
              ..clear()
              ..addAll(menu.menuItems);
          } else {
            _hasLoadedCloudMenu = true;
            _menuItems.clear();
          }
        } else if (_hasLoadedCloudMenu) {
          _menuItems.clear();
        }
      } else {
        _hasLoadedCloudMenu = true;
        _menuItems
          ..clear()
          ..addAll(menuRows.map(_menuItemFromRow));
      }

      await _loadOrders();
      notifyListeners();
    } catch (error) {
      debugPrint('Supabase data load failed; using local fallback: $error');
    }
  }

  Future<void> _seedMenu() async {
    if (_client.auth.currentSession == null ||
        _client.auth.currentUser?.appMetadata['role'] != 'admin') {
      return;
    }

    await _client
        .from('menu_items')
        .upsert(
          menu.menuItems
              .map(
                (item) => <String, dynamic>{
                  'name': item.name,
                  'category': item.category,
                  'description': item.description,
                  'price': item.price,
                  'image_url': item.imageUrl,
                  'badge': item.badge,
                  'rating': item.rating,
                  'removed': false,
                },
              )
              .toList(),
        );
  }

  Future<void> _loadOrders() async {
    final session = _client.auth.currentSession;
    if (session == null) return;

    final rows = await _client
        .from('orders')
        .select('*, order_items(*)')
        .order('placed_at', ascending: false);

    _orders
      ..clear()
      ..addAll(rows.map(_orderFromRow));
  }

  menu.MenuItem _menuItemFromRow(Map<String, dynamic> row) {
    return menu.MenuItem(
      name: row['name'] as String,
      category: row['category'] as String,
      description: row['description'] as String,
      price: row['price'] as int,
      imageUrl: row['image_url'] as String,
      badge: row['badge'] as String?,
      rating: (row['rating'] as num).toDouble(),
    );
  }

  CustomerOrder _orderFromRow(Map<String, dynamic> row) {
    final itemRows = (row['order_items'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final lines = itemRows.map((itemRow) {
      final itemName = itemRow['item_name'] as String;
      final unitPrice = itemRow['unit_price'] as int;
      final currentItem = findMenuItem(itemName);
      final item =
          currentItem?.copyWith(price: unitPrice) ??
          menu.MenuItem(
            name: itemName,
            category: 'Past order',
            description: '',
            price: unitPrice,
            imageUrl: '',
          );
      return OrderLine(item: item, quantity: itemRow['quantity'] as int);
    }).toList();

    return CustomerOrder(
      id: row['id'] as String,
      placedAt: DateTime.parse(row['placed_at'] as String),
      lines: lines,
      customerName: row['customer_name'] as String,
      phone: row['phone'] as String,
      address: row['address'] as String,
      paymentMethod: row['payment_method'] as String,
      subtotal: row['subtotal'] as int,
      deliveryFee: row['delivery_fee'] as int,
      status: row['status'] as String,
      customerEmail: row['customer_email'] as String,
    );
  }

  void _subscribeToCloudChanges() {
    _menuChannel?.unsubscribe();
    _orderChannel?.unsubscribe();
    _menuChannel = _client
        .channel('menu-items-live')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'menu_items',
          callback: (_) => _loadCloudData(),
        )
        .subscribe();

    final session = _client.auth.currentSession;
    if (session != null) {
      _orderChannel = _client
          .channel('orders-live')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'orders',
            callback: (_) => _loadOrders().then((_) => notifyListeners()),
          )
          .subscribe();
    }
  }

  menu.MenuItem? findMenuItem(String name) {
    for (final item in _menuItems) {
      if (item.name == name) return item;
    }
    return null;
  }

  Future<bool> addMenuItem(menu.MenuItem item) async {
    final name = item.name.trim();
    final category = item.category.trim();
    if (name.isEmpty || category.isEmpty || item.price < 1) return false;
    if (_menuItems.any(
      (existing) => existing.name.toLowerCase() == name.toLowerCase(),
    )) {
      return false;
    }

    if (isSupabaseInitialized) {
      if (_client.auth.currentSession == null ||
          _client.auth.currentUser?.appMetadata['role'] != 'admin') {
        return false;
      }
      try {
        final existing = await _client
            .from('menu_items')
            .select('removed')
            .eq('name', name)
            .maybeSingle();
        final row = _menuItemToRow(item, name: name, category: category);
        if (existing == null) {
          await _client.from('menu_items').insert(row);
        } else if (existing['removed'] == true) {
          await _client.from('menu_items').update(row).eq('name', name);
        } else {
          return false;
        }
      } catch (error) {
        debugPrint('Failed to add Supabase menu item: $error');
        return false;
      }
    }

    if (!_menuItems.any((existing) => existing.name == name)) {
      _menuItems.add(item.copyWith(name: name, category: category));
      _menuItems.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      notifyListeners();
    }
    return true;
  }

  Future<bool> updateMenuItem(menu.MenuItem item) async {
    final index = _menuItems.indexWhere((entry) => entry.name == item.name);
    if (index < 0 ||
        item.name.trim().isEmpty ||
        item.category.trim().isEmpty ||
        item.price < 1) {
      return false;
    }

    if (isSupabaseInitialized) {
      if (_client.auth.currentSession == null ||
          _client.auth.currentUser?.appMetadata['role'] != 'admin') {
        return false;
      }
      try {
        final rows = await _client
            .from('menu_items')
            .update(_menuItemToRow(item))
            .eq('name', item.name)
            .select('name');
        if (rows.isEmpty) return false;
      } catch (error) {
        debugPrint('Failed to update Supabase menu item: $error');
        return false;
      }
    }

    final latestIndex = _menuItems.indexWhere(
      (entry) => entry.name == item.name,
    );
    if (latestIndex < 0) return false;
    _menuItems[latestIndex] = item;
    notifyListeners();
    return true;
  }

  Map<String, dynamic> _menuItemToRow(
    menu.MenuItem item, {
    String? name,
    String? category,
  }) => <String, dynamic>{
    'name': name ?? item.name,
    'category': category ?? item.category,
    'description': item.description.trim(),
    'price': item.price,
    'image_url': item.imageUrl.trim(),
    'badge': item.badge?.trim().isEmpty == true ? null : item.badge?.trim(),
    'rating': item.rating,
    'removed': false,
    'updated_at': DateTime.now().toUtc().toIso8601String(),
  };

  Future<bool> addOrder(CustomerOrder order) async {
    _orders.insert(0, order);
    notifyListeners();
    final saved = await _saveOrder(order);
    if (!saved) {
      _orders.removeWhere((savedOrder) => savedOrder.id == order.id);
      notifyListeners();
    }
    return saved;
  }

  Future<bool> _saveOrder(CustomerOrder order) async {
    if (!isSupabaseInitialized) return true;
    try {
      final session = _client.auth.currentSession;
      if (session == null) {
        throw StateError('A customer session is required to place an order.');
      }

      await _client.from('orders').insert(<String, dynamic>{
        'id': order.id,
        'user_id': session.user.id,
        'customer_email': order.customerEmail,
        'customer_name': order.customerName,
        'phone': order.phone,
        'address': order.address,
        'payment_method': order.paymentMethod,
        'subtotal': order.subtotal,
        'delivery_fee': order.deliveryFee,
        'status': order.status,
        'placed_at': order.placedAt.toUtc().toIso8601String(),
      });

      await _client
          .from('order_items')
          .insert(
            order.lines
                .map(
                  (line) => <String, dynamic>{
                    'order_id': order.id,
                    'item_name': line.item.name,
                    'quantity': line.quantity,
                    'unit_price': line.item.price,
                  },
                )
                .toList(),
          );
      try {
        await _loadOrders();
      } catch (error) {
        debugPrint(
          'Order saved, but refreshing Supabase orders failed: $error',
        );
      }
      notifyListeners();
      return true;
    } catch (error) {
      debugPrint('Failed to save order to Supabase: $error');
      return false;
    }
  }

  void updateOrderStatus(String orderId, String status) {
    final index = _orders.indexWhere((order) => order.id == orderId);
    if (index < 0 || _orders[index].status == status) return;
    final previousStatus = _orders[index].status;
    _orders[index] = _orders[index].withStatus(status);
    notifyListeners();
    _updateOrderStatus(orderId, status, previousStatus);
  }

  Future<void> _updateOrderStatus(
    String orderId,
    String status,
    String previousStatus,
  ) async {
    if (!isSupabaseInitialized) return;
    try {
      final rows = await _client
          .from('orders')
          .update(<String, dynamic>{'status': status})
          .eq('id', orderId)
          .select('id');
      if (rows.isEmpty) {
        throw StateError('Supabase did not update order $orderId.');
      }
    } catch (error) {
      debugPrint('Failed to update order status in Supabase: $error');
      final index = _orders.indexWhere((order) => order.id == orderId);
      if (index >= 0 && _orders[index].status == status) {
        _orders[index] = _orders[index].withStatus(previousStatus);
        notifyListeners();
      }
    }
  }

  void updatePrice(String itemName, int price) {
    final index = _menuItems.indexWhere((item) => item.name == itemName);
    if (index < 0 || price < 1) return;
    final previousPrice = _menuItems[index].price;
    _menuItems[index] = _menuItems[index].copyWith(price: price);
    notifyListeners();
    _updateMenuPrice(itemName, price, previousPrice);
  }

  Future<void> _updateMenuPrice(
    String itemName,
    int price,
    int previousPrice,
  ) async {
    if (!isSupabaseInitialized) return;
    try {
      final rows = await _client
          .from('menu_items')
          .update(<String, dynamic>{'price': price})
          .eq('name', itemName)
          .select('name');
      if (rows.isEmpty) {
        throw StateError('Supabase did not update menu item $itemName.');
      }
    } catch (error) {
      debugPrint('Failed to update menu price in Supabase: $error');
      final index = _menuItems.indexWhere((item) => item.name == itemName);
      if (index >= 0 && _menuItems[index].price == price) {
        _menuItems[index] = _menuItems[index].copyWith(price: previousPrice);
        notifyListeners();
      }
    }
  }

  Future<bool> removeMenuItem(String itemName) async {
    final index = _menuItems.indexWhere((item) => item.name == itemName);
    if (index < 0) return false;
    final removedItem = _menuItems.removeAt(index);
    notifyListeners();
    return _removeMenuItem(removedItem, index);
  }

  Future<bool> _removeMenuItem(menu.MenuItem item, int originalIndex) async {
    if (!isSupabaseInitialized) return true;
    try {
      final rows = await _client
          .from('menu_items')
          .update(<String, dynamic>{'removed': true})
          .eq('name', item.name)
          .select('name');
      if (rows.isEmpty) {
        throw StateError('Supabase did not remove menu item ${item.name}.');
      }
      return true;
    } catch (error) {
      debugPrint('Failed to remove menu item in Supabase: $error');
      if (!_menuItems.any((existing) => existing.name == item.name)) {
        _menuItems.insert(
          originalIndex.clamp(0, _menuItems.length).toInt(),
          item,
        );
        notifyListeners();
      }
      return false;
    }
  }
}
