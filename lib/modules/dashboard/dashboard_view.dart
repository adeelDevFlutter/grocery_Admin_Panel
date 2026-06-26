import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:grocery_admin/modules/orders/orders_controller.dart';
import 'package:grocery_admin/modules/products/products_controller.dart';
import 'package:grocery_admin/shared/widgets/admin_layout.dart';
import 'package:grocery_admin/data/models/order_model.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final ordersCtrl   = Get.find<OrdersController>();
    final productsCtrl = Get.find<ProductsController>();

    return AdminLayout(
      currentRoute: '/dashboard',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Dashboard',
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A2E))),
                    Text('Overview of your store',
                        style:
                            TextStyle(fontSize: 14, color: Colors.grey)),
                  ],
                ),
                Obx(() => IconButton(
                  icon: ordersCtrl.isLoading.value
                      ? const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF4CAF50)))
                      : const Icon(Icons.refresh_rounded,
                          color: Colors.grey),
                  onPressed: () {
                    ordersCtrl.loadOrders();
                    productsCtrl.loadProducts();
                  },
                )),
              ],
            ),
            const SizedBox(height: 24),

            // Stat cards
            // Obx(() => Wrap(
            //   spacing: 16,
            //   runSpacing: 16,
            //   children: [
            //     _StatCard(
            //       label: 'Total Products',
            //       value: '${productsCtrl.allProducts.length}',
            //       icon: Icons.inventory_2_outlined,
            //       color: const Color(0xFF4CAF50),
            //       bg: const Color(0xFFE8F5E9),
            //     ),
            //     _StatCard(
            //       label: 'Total Orders',
            //       value: '${ordersCtrl.totalOrders}',
            //       icon: Icons.receipt_long_outlined,
            //       color: const Color(0xFF1565C0),
            //       bg: const Color(0xFFE3F2FD),
            //     ),
            //     _StatCard(
            //       label: 'Pending Orders',
            //       value: '${ordersCtrl.pendingCount}',
            //       icon: Icons.pending_outlined,
            //       color: const Color(0xFFFF9800),
            //       bg: const Color(0xFFFFF3E0),
            //     ),
            //     _StatCard(
            //       label: 'Total Revenue',
            //       value: 'Rs ${NumberFormat('#,###').format(ordersCtrl.totalRevenue)}',
            //       icon: Icons.payments_outlined,
            //       color: const Color(0xFF7B1FA2),
            //       bg: const Color(0xFFF3E5F5),
            //     ),
            //   ],
            // )),


            // dashboard_view.dart — replace the Wrap with stats:
Obx(() => Wrap(
  spacing: 16,
  runSpacing: 16,
  children: [
    _StatCard(
      label: 'Total Products',
      value: '${productsCtrl.allProducts.length}',
      icon: Icons.inventory_2_outlined,
      color: const Color(0xFF4CAF50),
      bg: const Color(0xFFE8F5E9),
    ),
    _StatCard(
      label: 'Total Orders',
      value: '${ordersCtrl.totalOrders}',
      icon: Icons.receipt_long_outlined,
      color: const Color(0xFF1565C0),
      bg: const Color(0xFFE3F2FD),
    ),
    _StatCard(
      label: 'Pending Orders',
      value: '${ordersCtrl.pendingCount}',
      icon: Icons.pending_outlined,
      color: const Color(0xFFFF9800),
      bg: const Color(0xFFFFF3E0),
    ),
    _StatCard(
      label: 'Total Revenue',
      value: 'Rs ${NumberFormat('#,###').format(ordersCtrl.totalRevenue)}',
      icon: Icons.payments_outlined,
      color: const Color(0xFF7B1FA2),
      bg: const Color(0xFFF3E5F5),
    ),
    // ── NEW: Low stock alert ──────────────────────
    _StatCard(
      label: 'Low Stock Items',
      value: '${productsCtrl.allProducts.where((p) => p.stock <= 10).length}',
      icon: Icons.warning_amber_outlined,
      color: const Color(0xFFE53935),
      bg: const Color(0xFFFFEBEE),
    ),
    // ── NEW: Delivered orders ─────────────────────
    _StatCard(
      label: 'Delivered',
      value: '${ordersCtrl.deliveredCount}',
      icon: Icons.local_shipping_outlined,
      color: const Color(0xFF2E7D32),
      bg: const Color(0xFFE8F5E9),
    ),
  ],
)),

            const SizedBox(height: 28),

            // Recent orders
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                  )
                ],
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Recent Orders',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1A1A2E))),
                        TextButton(
                          onPressed: () => Get.offAllNamed('/orders'),
                          child: const Text('View All',
                              style: TextStyle(
                                  color: Color(0xFF4CAF50),
                                  fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                  Obx(() {
                    if (ordersCtrl.isLoading.value) {
                      return const Padding(
                        padding: EdgeInsets.all(40),
                        child: CircularProgressIndicator(
                            color: Color(0xFF4CAF50)),
                      );
                    }
                    final recent =
                        ordersCtrl.allOrders.take(8).toList();
                    if (recent.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(40),
                        child: Text('No orders yet',
                            style: TextStyle(color: Colors.grey)),
                      );
                    }
                    return _OrdersTable(orders: recent, mini: true);
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bg;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05), blurRadius: 10)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration:
                BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 14),
          Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey,
                  letterSpacing: .3)),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: color)),
        ],
      ),
    );
  }
}

class _OrdersTable extends StatelessWidget {
  final List<OrderModel> orders;
  final bool mini;

  const _OrdersTable({required this.orders, this.mini = false});

  @override
  Widget build(BuildContext context) {
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(1.2),
        1: FlexColumnWidth(2),
        2: FlexColumnWidth(1.2),
        3: FlexColumnWidth(1),
        4: FlexColumnWidth(1.2),
      },
      children: [
        TableRow(
          decoration: const BoxDecoration(
              color: Color(0xFFFAFAFA),
              border: Border(
                  bottom: BorderSide(color: Color(0xFFEEEEEE)))),
          children: ['Order ID', 'Customer', 'Amount', 'Status', 'Date']
              .map((h) => Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Text(h,
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.grey,
                            letterSpacing: .5)),
                  ))
              .toList(),
        ),
        ...orders.map((o) {
          final date = DateFormat('dd MMM').format(o.createdAt);
          return TableRow(
            decoration: const BoxDecoration(
                border: Border(
                    bottom: BorderSide(color: Color(0xFFF5F5F5)))),
            children: [
              _cell(o.id.length > 8
                  ? '#${o.id.substring(o.id.length - 8)}'
                  : '#${o.id}'),
              _cell(o.userEmail),
              _cell('Rs ${o.totalAmount.toStringAsFixed(0)}',
                  bold: true),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
                child: _StatusBadge(status: o.status),
              ),
              _cell(date, muted: true),
            ],
          );
        }),
      ],
    );
  }

  Widget _cell(String text,
          {bool bold = false, bool muted = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 14),
        child: Text(text,
            style: TextStyle(
                fontSize: 13,
                fontWeight:
                    bold ? FontWeight.w700 : FontWeight.w400,
                color: muted ? Colors.grey : const Color(0xFF1A1A2E)),
            overflow: TextOverflow.ellipsis),
      );
}

class _StatusBadge extends StatelessWidget {
  final OrderStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final configs = {
      OrderStatus.pending:   {'color': 0xFFFF9800, 'bg': 0xFFFFF3E0, 'label': 'Pending'},
      OrderStatus.confirmed: {'color': 0xFF1565C0, 'bg': 0xFFE3F2FD, 'label': 'Confirmed'},
      OrderStatus.preparing: {'color': 0xFF7B1FA2, 'bg': 0xFFF3E5F5, 'label': 'Preparing'},
      OrderStatus.delivered: {'color': 0xFF2E7D32, 'bg': 0xFFE8F5E9, 'label': 'Delivered'},
      OrderStatus.cancelled: {'color': 0xFFE53935, 'bg': 0xFFFFEBEE, 'label': 'Cancelled'},
    };
    final cfg = configs[status]!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Color(cfg['bg'] as int),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(cfg['label'] as String,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(cfg['color'] as int))),
    );
  }
}
