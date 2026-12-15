import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_session.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../features/home/data/menu_data.dart';
import '../../../features/home/presentation/home_helpers.dart';
import '../../../features/orders/domain/customer_order.dart';
import '../data/admin_store.dart';
import 'admin_login_page.dart';

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  static const _statuses = [
    'Confirmed',
    'Preparing',
    'Ready',
    'Completed',
    'Cancelled',
  ];

  @override
  Widget build(BuildContext context) {
    if (!AuthSession.instance.isAdmin) return const AdminLoginPage();
    final store = AdminStore.instance;

    return DefaultTabController(
      length: 2,
      child: AnimatedBuilder(
        animation: store,
        builder: (context, _) => Scaffold(
          appBar: AppBar(
            title: const Text('Admin dashboard'),
            actions: [
              IconButton(
                tooltip: 'Sign out',
                onPressed: () async {
                  await AuthSession.instance.signOut();
                  if (context.mounted) context.go(AppRoutes.home);
                },
                icon: const Icon(Icons.logout),
              ),
            ],
            bottom: const TabBar(
              tabs: [
                Tab(icon: Icon(Icons.receipt_long), text: 'Orders'),
                Tab(icon: Icon(Icons.restaurant_menu), text: 'Menu'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _buildOrders(context, store.orders, store),
              _buildMenu(context, store.menuItems, store),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrders(
    BuildContext context,
    List<CustomerOrder> orders,
    AdminStore store,
  ) {
    if (orders.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.inbox_outlined, size: 48, color: AppColors.orange),
              SizedBox(height: 12),
              Text(
                'No customer orders yet',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 6),
              Text(
                'New orders placed in this app will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '${orders.length} ${orders.length == 1 ? 'order' : 'orders'}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        for (final order in orders) ...[
          _OrderCard(order: order, onStatusChanged: store.updateOrderStatus),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildMenu(
    BuildContext context,
    List<MenuItem> items,
    AdminStore store,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Customer menu',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            FilledButton.icon(
              onPressed: () async {
                final item = await _editMenuItem(context);
                if (item == null || !context.mounted) return;
                final saved = await store.addMenuItem(item);
                if (!context.mounted) return;
                _showMenuMessage(
                  context,
                  saved ? '${item.name} added to the menu.' : 'Could not add item. Check for a duplicate name and try again.',
                  isError: !saved,
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add item'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Changes are saved to Supabase and appear in the customer menu.',
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 12),
        for (final item in items) ...[
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.paleOrange,
                child: Icon(Icons.fastfood, color: AppColors.tomato),
              ),
              title: Text(item.name),
              subtitle: Text('${item.category}  •  ${formatPkr(item.price)}'),
              isThreeLine: false,
              trailing: PopupMenuButton<String>(
                tooltip: 'Manage ${item.name}',
                onSelected: (action) async {
                  if (action == 'edit') {
                    final updated = await _editMenuItem(context, item: item);
                    if (updated == null || !context.mounted) return;
                    final saved = await store.updateMenuItem(updated);
                    if (!context.mounted) return;
                    _showMenuMessage(
                      context,
                      saved
                          ? '${item.name} updated.'
                          : 'Could not update ${item.name}. Check Supabase access and try again.',
                      isError: !saved,
                    );
                  } else {
                    final shouldRemove = await _confirmRemoval(context, item);
                    if (!shouldRemove || !context.mounted) return;
                    final removed = await store.removeMenuItem(item.name);
                    if (!context.mounted) return;
                    _showMenuMessage(
                      context,
                      removed
                          ? '${item.name} removed from the menu.'
                          : 'Could not remove ${item.name}. Check Supabase access and try again.',
                      isError: !removed,
                    );
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Edit item'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'remove',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.delete_outline),
                      title: Text('Remove item'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: Text('No menu items available.')),
          ),
      ],
    );
  }

  Future<MenuItem?> _editMenuItem(
    BuildContext context, {
    MenuItem? item,
  }) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: item?.name ?? '');
    final categoryController = TextEditingController(
      text: item?.category ?? '',
    );
    final descriptionController = TextEditingController(
      text: item?.description ?? '',
    );
    final priceController = TextEditingController(
      text: item?.price.toString() ?? '',
    );
    final imageController = TextEditingController(text: item?.imageUrl ?? '');
    final badgeController = TextEditingController(text: item?.badge ?? '');

    final result = await showDialog<MenuItem>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(item == null ? 'Add menu item' : 'Edit menu item'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    readOnly: item != null,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Item name'),
                    validator: (value) => value?.trim().isNotEmpty == true
                        ? null
                        : 'Enter an item name',
                  ),
                  TextFormField(
                    controller: categoryController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Category'),
                    validator: (value) => value?.trim().isNotEmpty == true
                        ? null
                        : 'Enter a category',
                  ),
                  TextFormField(
                    controller: descriptionController,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Description'),
                    validator: (value) => value?.trim().isNotEmpty == true
                        ? null
                        : 'Enter a description',
                  ),
                  TextFormField(
                    controller: priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Price in PKR',
                      prefixText: 'Rs ',
                    ),
                    validator: (value) {
                      final price = int.tryParse(value?.trim() ?? '');
                      return price == null || price < 1
                          ? 'Enter a whole price greater than zero'
                          : null;
                    },
                  ),
                  TextFormField(
                    controller: imageController,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'Image URL (https://...)',
                    ),
                    validator: (value) {
                      final uri = Uri.tryParse(value?.trim() ?? '');
                      return uri != null &&
                              (uri.scheme == 'https' || uri.scheme == 'http') &&
                              uri.host.isNotEmpty
                          ? null
                          : 'Enter a valid image URL';
                    },
                  ),
                  TextFormField(
                    controller: badgeController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Badge (optional)',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              Navigator.pop(
                dialogContext,
                MenuItem(
                  name: nameController.text.trim(),
                  category: categoryController.text.trim(),
                  description: descriptionController.text.trim(),
                  price: int.parse(priceController.text.trim()),
                  imageUrl: imageController.text.trim(),
                  badge: badgeController.text.trim().isEmpty
                      ? null
                      : badgeController.text.trim(),
                  rating: item?.rating ?? 4.8,
                ),
              );
            },
            child: Text(item == null ? 'Add item' : 'Save changes'),
          ),
        ],
      ),
    );

    nameController.dispose();
    categoryController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    imageController.dispose();
    badgeController.dispose();
    return result;
  }

  void _showMenuMessage(
    BuildContext context,
    String message, {
    required bool isError,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  Future<bool> _confirmRemoval(BuildContext context, MenuItem item) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Remove menu item?'),
          content: Text(
            '${item.name} will no longer appear in the customer menu.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Remove'),
            ),
          ],
        ),
      ) ??
      false;
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onStatusChanged});

  final CustomerOrder order;
  final void Function(String orderId, String status) onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final shortId = order.id.length > 6
        ? order.id.substring(order.id.length - 6)
        : order.id;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Order #$shortId',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                DropdownButton<String>(
                  value: AdminDashboardPage._statuses.contains(order.status)
                      ? order.status
                      : AdminDashboardPage._statuses.first,
                  isDense: true,
                  underline: const SizedBox.shrink(),
                  onChanged: (status) {
                    if (status != null) onStatusChanged(order.id, status);
                  },
                  items: AdminDashboardPage._statuses
                      .map(
                        (status) => DropdownMenuItem(
                          value: status,
                          child: Text(status),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
            Text(
              '${order.customerName}  •  ${order.phone}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(order.address, style: const TextStyle(color: AppColors.muted)),
            const Divider(height: 20),
            for (final line in order.lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('${line.quantity} x ${line.item.name}'),
                    ),
                    Text(formatPkr(line.total)),
                  ],
                ),
              ),
            const Divider(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${order.paymentMethod}  •  ${formatOrderDate(order.placedAt)}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  formatPkr(order.total),
                  style: const TextStyle(
                    color: AppColors.tomato,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
