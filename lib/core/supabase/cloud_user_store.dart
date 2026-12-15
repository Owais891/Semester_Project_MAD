import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';

class CloudUserStore extends ChangeNotifier {
  CloudUserStore();

  static final instance = CloudUserStore();

  final Map<String, int> _cartItems = <String, int>{};
  final Set<String> _favoriteNames = <String>{};

  Map<String, int> get cartItems => Map.unmodifiable(_cartItems);
  Set<String> get favoriteNames => Set.unmodifiable(_favoriteNames);

  SupabaseClient get _client => Supabase.instance.client;
  bool get _isSignedIn =>
      isSupabaseInitialized && _client.auth.currentSession != null;

  Future<void> load() async {
    if (!_isSignedIn) return;
    await Future.wait([loadCart(), loadFavorites()]);
  }

  Future<void> clear() async {
    _cartItems.clear();
    _favoriteNames.clear();
    notifyListeners();
  }

  Future<void> loadCart() async {
    if (!_isSignedIn) return;
    try {
      final userId = _client.auth.currentUser!.id;
      final rows = await _client
          .from('cart_items')
          .select('item_name, quantity')
          .eq('user_id', userId);
      _cartItems
        ..clear()
        ..addEntries(
          rows.map(
            (row) => MapEntry(
              row['item_name'] as String,
              row['quantity'] as int,
            ),
          ),
        );
      notifyListeners();
    } catch (error) {
      debugPrint('Failed to load Supabase cart: $error');
    }
  }

  Future<void> loadFavorites() async {
    if (!_isSignedIn) return;
    try {
      final userId = _client.auth.currentUser!.id;
      final rows = await _client
          .from('favorites')
          .select('item_name')
          .eq('user_id', userId);
      _favoriteNames
        ..clear()
        ..addAll(rows.map((row) => row['item_name'] as String));
      notifyListeners();
    } catch (error) {
      debugPrint('Failed to load Supabase favorites: $error');
    }
  }

  Future<void> saveCart(Map<String, int> items) async {
    _cartItems
      ..clear()
      ..addAll(items);
    notifyListeners();
    if (!_isSignedIn) return;

    try {
      final userId = _client.auth.currentUser!.id;
      await _client.from('cart_items').delete().eq('user_id', userId);
      if (items.isNotEmpty) {
        await _client.from('cart_items').upsert(
          items.entries
              .map(
                (entry) => <String, dynamic>{
                  'user_id': userId,
                  'item_name': entry.key,
                  'quantity': entry.value,
                },
              )
              .toList(),
        );
      }
    } catch (error) {
      debugPrint('Failed to save Supabase cart: $error');
    }
  }

  Future<void> setFavorite(String itemName, bool isFavorite) async {
    if (isFavorite) {
      _favoriteNames.add(itemName);
    } else {
      _favoriteNames.remove(itemName);
    }
    notifyListeners();
    if (!_isSignedIn) return;

    try {
      final userId = _client.auth.currentUser!.id;
      if (isFavorite) {
        await _client.from('favorites').upsert(<String, dynamic>{
          'user_id': userId,
          'item_name': itemName,
        });
      } else {
        await _client
            .from('favorites')
            .delete()
            .eq('user_id', userId)
            .eq('item_name', itemName);
      }
    } catch (error) {
      debugPrint('Failed to save Supabase favorite: $error');
    }
  }

  Future<void> saveProfile({
    required String fullName,
    required String email,
    required String phone,
    required String paymentMethod,
    required bool orderUpdates,
    required bool offersAndNews,
  }) async {
    if (!_isSignedIn) return;
    try {
      await _client.from('profiles').upsert(<String, dynamic>{
        'id': _client.auth.currentUser!.id,
        'email': email,
        'full_name': fullName,
        'phone': phone,
        'payment_method': paymentMethod,
        'order_updates': orderUpdates,
        'offers_and_news': offersAndNews,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (error) {
      debugPrint('Failed to save Supabase profile: $error');
    }
  }

  Future<Map<String, dynamic>?> loadProfile() async {
    if (!_isSignedIn) return null;
    try {
      final userId = _client.auth.currentUser!.id;
      final rows = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .limit(1);
      return rows.isEmpty ? null : rows.first;
    } catch (error) {
      debugPrint('Failed to load Supabase profile: $error');
      return null;
    }
  }

  Future<void> saveAddresses(List<(String, String)> addresses) async {
    if (!_isSignedIn) return;
    try {
      final userId = _client.auth.currentUser!.id;
      await _client.from('saved_addresses').delete().eq('user_id', userId);
      if (addresses.isNotEmpty) {
        await _client.from('saved_addresses').insert(
          addresses
              .map(
                (address) => <String, dynamic>{
                  'user_id': userId,
                  'label': address.$1,
                  'details': address.$2,
                },
              )
              .toList(),
        );
      }
    } catch (error) {
      debugPrint('Failed to save Supabase addresses: $error');
    }
  }

  Future<List<(String, String)>> loadAddresses() async {
    if (!_isSignedIn) return const [];
    try {
      final userId = _client.auth.currentUser!.id;
      final rows = await _client
          .from('saved_addresses')
          .select('label, details')
          .eq('user_id', userId)
          .order('created_at');
      return rows
          .map<(String, String)>(
            (row) =>
                (row['label'] as String, row['details'] as String),
          )
          .toList();
    } catch (error) {
      debugPrint('Failed to load Supabase addresses: $error');
      return const [];
    }
  }
}
