import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocery_admin/modules/orders/order_editing_dialogue.dart';
import 'package:intl/intl.dart';
import 'package:grocery_admin/core/constants/app_constants.dart';
import 'package:grocery_admin/data/models/order_model.dart';
import 'package:grocery_admin/modules/orders/orders_controller.dart';
import 'package:grocery_admin/shared/widgets/admin_layout.dart';

class OrdersView extends StatelessWidget {
  const OrdersView({super.key});

@override
Widget build(BuildContext context) {
  final ctrl = Get.find<OrdersController>();

  return AdminLayout(
    currentRoute: '/orders',
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 28, 28, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Orders',
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A2E))),
                    Text('Manage customer orders',
                        style:
                            TextStyle(fontSize: 14, color: Colors.grey)),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.refresh_rounded,
                      color: Colors.grey),
                  onPressed: ctrl.loadOrders,
                ),
              ],
            ),
          ),
      
          // Status tabs
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 20, 28, 0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildTab(ctrl, 'all', 'All'),
                  _buildTab(ctrl, 'pending', '🕐 Pending'),
                  _buildTab(ctrl, 'confirmed', '✅ Confirmed'),
                  _buildTab(ctrl, 'preparing', '👨‍🍳 Preparing'),
                  _buildTab(ctrl, 'delivered', '🚚 Delivered'),
                  _buildTab(ctrl, 'cancelled', '❌ Cancelled'),
                ],
              ),
            ),
          ),
      
          // Orders table - This is where the table should be
          Obx(() {
            final filtered = ctrl.filteredOrders;
            return filtered.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(
                      child: Text('No orders found',
                          style: TextStyle(color: Colors.grey)),
                    ),
                  )
                : _OrdersTable(
                    orders: filtered,
                    ctrl: ctrl,
                    onView: (order) => _viewOrder(context, order),
                  );
          }),
        ],
      ),
    ),
  );
}
       
  }

  Widget _buildTab(
      OrdersController ctrl, String status, String label) {
    return Obx(() {
      final isActive = ctrl.activeStatus.value == status;
      int count = 0;
      if (status == 'all') {
        count = ctrl.allOrders.length;
      } else {
        count = ctrl.allOrders
            .where((o) => o.status.name == status)
            .length;
      }
      return GestureDetector(
        onTap: () => ctrl.activeStatus.value = status,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(right: 8),
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isActive
                ? const Color(0xFF4CAF50)
                : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: isActive
                    ? const Color(0xFF4CAF50)
                    : const Color(0xFFE0E0E0)),
          ),
          child: Text('$label ($count)',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color:
                      isActive ? Colors.white : Colors.grey[700])),
        ),
      );
    });
  }

  void _viewOrder(BuildContext context, OrderModel order) {
    showDialog(
      context: context,
      builder: (_) => _OrderDetailDialog(order: order),
    );
  }


// ── ORDERS TABLE ──────────────────────────────────────
class _OrdersTable extends StatelessWidget {
  final List<OrderModel> orders;
  final OrdersController ctrl;
  final Function(OrderModel) onView;

  const _OrdersTable({
    required this.orders,
    required this.ctrl,
    required this.onView,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(28, 20, 28, 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFEEEEEE),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            // Prevent columns from becoming too compressed.
            width: 1100,
            child: Column(
              children: [
                // Header
                Container(
                  color: const Color(0xFFFAFAFA),
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: const Row(
                    children: [
                      _TH('Image', flex: 1),
                      _TH('Order ID', flex: 2),
                      _TH('Phone', flex: 2),
                      _TH('Address', flex: 3),
                      _TH('Items', flex: 1),
                      _TH('Amount', flex: 2),
                      _TH('Status', flex: 2),
                      _TH('Actions', flex: 3),
                    ],
                  ),
                ),

                const Divider(
                  height: 1,
                  color: Color(0xFFEEEEEE),
                ),

                // Rows
                ...orders.map(
                  (order) => _OrderRow(
                    order: order,
                    ctrl: ctrl,
                    onView: () => onView(order),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TH extends StatelessWidget {
  final String text;
  final int flex;
  const _TH(this.text, {required this.flex});

  @override
  Widget build(BuildContext context) => Expanded(
        flex: flex,
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Text(text,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey,
                  letterSpacing: .5)),
        ),
      );
}

class _OrderRow extends StatelessWidget {
  final OrderModel order;
  final OrdersController ctrl;
  final VoidCallback onView;

  const _OrderRow({
    required this.order,
    required this.ctrl,
    required this.onView,
  });

  @override
  Widget build(BuildContext context) {
    final shortId = '#${order.id.length > 8
    ? order.id.substring(order.id.length - 8)
    : order.id}'.toUpperCase();

    // First product image only
    String? firstImageUrl;

    if (order.items.isNotEmpty &&
        order.items.first.imageId.isNotEmpty) {
      firstImageUrl =
          AppConstants.imageUrl(order.items.first.imageId);
    }

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(
            color: Color(0xFFF1F1F1),
          ),
        ),
      ),
      child: Row(
        children: [
          // ─────────────────────────────────────────────
          // IMAGE
          // ─────────────────────────────────────────────
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              child: _OrderImage(
                imageUrl: firstImageUrl,
              ),
            ),
          ),

          // ─────────────────────────────────────────────
          // ORDER ID
          // ─────────────────────────────────────────────
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
              ),
              child: Text(
                shortId,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ),
          ),

          // ─────────────────────────────────────────────
          // PHONE
          // ─────────────────────────────────────────────
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
              ),
              child: Text(
                order.phone.isNotEmpty
                    ? order.phone
                    : 'N/A',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF444444),
                ),
              ),
            ),
          ),

          // ─────────────────────────────────────────────
          // ADDRESS
          // ─────────────────────────────────────────────
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      order.address.isNotEmpty
                          ? order.address
                          : 'No address',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF555555),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ─────────────────────────────────────────────
          // ITEMS COUNT
          // ─────────────────────────────────────────────
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
              ),
              child: Text(
                '${order.items.length}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ),
          ),

          // ─────────────────────────────────────────────
          // AMOUNT
          // ─────────────────────────────────────────────
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
              ),
              child: Text(
                'Rs ${order.totalAmount.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2E7D32),
                ),
              ),
            ),
          ),

          // ─────────────────────────────────────────────
          // STATUS
          // ─────────────────────────────────────────────
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
              ),
              child: _StatusDropdown(
                order: order,
                ctrl: ctrl,
              ),
            ),
          ),

          // ─────────────────────────────────────────────
          // ACTIONS
          // ─────────────────────────────────────────────
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              child: Row(
                children: [
                  // VIEW
                  GestureDetector(
                    onTap: onView,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE3F2FD),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.visibility_outlined,
                            size: 14,
                            color: Color(0xFF1565C0),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'View',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1565C0),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(width: 6),

                  // EDIT
                  if (order.status == OrderStatus.pending ||
                      order.status == OrderStatus.confirmed)
                    GestureDetector(
                      onTap: () => showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) =>
                            OrderEditDialog(order: order),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.edit_outlined,
                              size: 14,
                              color: Color(0xFF4CAF50),
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Edit',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF4CAF50),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}



class _OrderImage extends StatelessWidget {
  final String? imageUrl;

  const _OrderImage({
    required this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.isEmpty) {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFFE8F5E9),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.shopping_bag_outlined,
          color: Color(0xFF4CAF50),
          size: 22,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        imageUrl!,
        width: 44,
        height: 44,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              color: Color(0xFF4CAF50),
              size: 22,
            ),
          );
        },
      ),
    );
  }
}
// ── STATUS DROPDOWN ───────────────────────────────────
class _StatusDropdown extends StatelessWidget {
  final OrderModel order;
  final OrdersController ctrl;
  const _StatusDropdown({required this.order, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    final configs = {
      OrderStatus.pending:   {'color': 0xFFFF9800, 'bg': 0xFFFFF3E0},
      OrderStatus.confirmed: {'color': 0xFF1565C0, 'bg': 0xFFE3F2FD},
      OrderStatus.preparing: {'color': 0xFF7B1FA2, 'bg': 0xFFF3E5F5},
      OrderStatus.delivered: {'color': 0xFF2E7D32, 'bg': 0xFFE8F5E9},
      OrderStatus.cancelled: {'color': 0xFFE53935, 'bg': 0xFFFFEBEE},
    };
    final cfg = configs[order.status]!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Color(cfg['bg']!),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
            color: Color(cfg['color']!).withOpacity(.3)),
      ),
      child: DropdownButton<OrderStatus>(
        value: order.status,
        underline: const SizedBox.shrink(),
        isDense: true,
        style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(cfg['color']!)),
        dropdownColor: Colors.white,
        items: OrderStatus.values
            .map((s) => DropdownMenuItem(
                  value: s,
                  child: Text(
                    s.name[0].toUpperCase() + s.name.substring(1),
                    style: const TextStyle(
                        fontSize: 13, color: Color(0xFF1A1A2E)),
                  ),
                ))
            .toList(),
        onChanged: (newStatus) async {
          if (newStatus != null && newStatus != order.status) {
            await ctrl.updateStatus(order.id, newStatus);
          }
        },
      ),
    );
  }
}

// ── ORDER DETAIL DIALOG ───────────────────────────────
class _OrderDetailDialog extends StatelessWidget {
  final OrderModel order;
  const _OrderDetailDialog({required this.order});

  @override
  Widget build(BuildContext context) {
    final date =
        DateFormat('dd MMM yyyy, hh:mm a').format(order.createdAt);

    return Dialog(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: 480,
        constraints: const BoxConstraints(maxHeight: 600),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 0),
              child: Row(
                mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Order Details',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800)),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(),

            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Info grid
                    _infoGrid([
                      ['Order ID', '#${order.id.length > 8 ? order.id.substring(order.id.length - 8) : order.id}'],
                      ['Status',   order.status.name],
                      ['Customer', order.userEmail],
                      ['Phone',    order.phone],
                      ['Address',  order.address],
                      ['Date',     date],
                    ]),

                    const SizedBox(height: 20),
                    const Text('Items',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1A2E))),
                    const SizedBox(height: 10),

                    // Items list
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                            color: const Color(0xFFEEEEEE)),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            ...order.items.asMap().entries.map(
                                  (entry) {
                                final i   = entry.key;
                                final item = entry.value;
                                final imgUrl = item.imageId.isNotEmpty
                                    ? AppConstants.imageUrl(item.imageId)
                                    : null;
                                return Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    border: i < order.items.length - 1
                                        ? const Border(
                                            bottom: BorderSide(
                                                color: Color(0xFFEEEEEE)))
                                        : null,
                                  ),
                                  child: Row(
                                    children: [
                                      if (imgUrl != null)
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          child: Image.network(
                                            imgUrl,
                                            width: 44,
                                            height: 44,
                                            fit: BoxFit.cover,
                                            errorBuilder:
                                                (_, __, ___) =>
                                                    const SizedBox(
                                                        width: 44,
                                                        height: 44),
                                          ),
                                        )
                                      else
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE8F5E9),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: const Icon(
                                              Icons.shopping_bag_outlined,
                                              color: Color(0xFF4CAF50)),
                                        ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(item.productName,
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.w600,
                                                    fontSize: 13)),
                                            Text(
                                                'Qty: ${item.quantity} × Rs ${item.price.toStringAsFixed(0)}',
                                                style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey)),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        'Rs ${item.subtotal.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF4CAF50)),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),
                    // Total
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Amount',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15)),
                          Text(
                              'Rs ${order.totalAmount.toStringAsFixed(0)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18,
                                  color: Color(0xFF2E7D32))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Footer
            const Divider(),
           // In _OrderDetailDialog footer — replace Close button with two buttons:
Padding(
  padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
  child: Row(
    children: [
      // Edit button
      Expanded(
        child: ElevatedButton.icon(
          onPressed: () {
            Navigator.pop(context); // close detail dialog
            showDialog(
              context: Get.context!,
              barrierDismissible: false,
              builder: (_) => OrderEditDialog(order: order),
            );
          },
          icon: const Icon(Icons.edit_outlined, size: 16),
          label: const Text('Edit Order'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1565C0),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ),
      const SizedBox(width: 10),
      // Close button
      Expanded(
        child: ElevatedButton(
          onPressed: () => Navigator.pop(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4CAF50),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Close'),
        ),
      ),
    ],
  ),
),
          ],
        ),
      ),
    );
  }

  Widget _infoGrid(List<List<String>> rows) {
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      children: rows.map((row) => SizedBox(
        width: 200,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(row[0],
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey,
                    letterSpacing: .5)),
            const SizedBox(height: 2),
            Text(row[1],
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A2E))),
          ],
        ),
      )).toList(),
    );
  }
}
