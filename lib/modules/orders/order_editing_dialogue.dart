// grocery_admin/lib/modules/orders/order_edit_dialog.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:grocery_admin/core/constants/app_constants.dart';
import 'package:grocery_admin/data/models/order_model.dart';
import 'package:grocery_admin/data/models/product_model.dart';
import 'package:grocery_admin/modules/orders/orders_controller.dart';
import 'package:grocery_admin/modules/products/products_controller.dart';

class OrderEditDialog extends StatefulWidget {
  final OrderModel order;
  const OrderEditDialog({super.key, required this.order});

  @override
  State<OrderEditDialog> createState() => _OrderEditDialogState();
}

class _OrderEditDialogState extends State<OrderEditDialog> {
  late List<_EditableItem> _items;
  final _addressCtrl  = TextEditingController();
  final _whatsappCtrl = TextEditingController();
  bool _saving        = false;
  String _searchQuery = '';

  // Products available to add
  List<ProductModel> get _availableProducts {
    final ctrl    = Get.find<ProductsController>();
    final q       = _searchQuery.toLowerCase();
    final inCart  = _items.map((i) => i.productId).toSet();
    return ctrl.allProducts
        .where((p) =>
            p.stock > 0 &&
            !inCart.contains(p.id) &&
            (q.isEmpty || p.name.toLowerCase().contains(q)))
        .toList();
  }

  @override
  void initState() {
    super.initState();
    // Clone current items
    _items = widget.order.items
        .map((i) => _EditableItem(
              productId:   i.productId,
              productName: i.productName,
              imageId:     i.imageId,
              price:       i.price,
              quantity:    i.quantity,
            ))
        .toList();
    _addressCtrl.text  = widget.order.address;
    _whatsappCtrl.text = widget.order.phone;
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _whatsappCtrl.dispose();
    super.dispose();
  }

  double get _total =>
      _items.fold(0.0, (sum, i) => sum + i.price * i.quantity) + 50;

  // ── SAVE ──────────────────────────────────────────────
  Future<void> _save() async {
    if (_items.isEmpty) {
      Get.snackbar('Error', 'Order must have at least one item',
          backgroundColor: const Color(0xFFE53935),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM);
      return;
    }
    if (_addressCtrl.text.trim().length < 5) {
      Get.snackbar('Error', 'Please enter a valid address',
          backgroundColor: const Color(0xFFE53935),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM);
      return;
    }

    setState(() => _saving = true);

    try {
      // Build updated items JSON
      final itemsJson = jsonEncode(_items
          .map((i) => {
                'productId':   i.productId,
                'productName': i.productName,
                'imageId':     i.imageId,
                'price':       i.price,
                'quantity':    i.quantity,
              })
          .toList());

      final uri = Uri.parse(
        '${AppConstants.endpoint}'
        '/databases/${AppConstants.databaseId}'
        '/collections/${AppConstants.ordersCollection}'
        '/documents/${widget.order.id}',
      );

      final res = await http.patch(
        uri,
        headers: {
          'X-Appwrite-Project': AppConstants.projectId,
          'Content-Type':       'application/json',
        },
        body: jsonEncode({
          'data': {
            'items':       itemsJson,
            'totalAmount': _total,
            'address':     _addressCtrl.text.trim(),
            'phone':       _whatsappCtrl.text.trim(),
          },
        }),
      );

      if (res.statusCode == 200) {
        // Reload orders in controller
        await Get.find<OrdersController>().loadOrders();
        Navigator.pop(context);
        Get.snackbar(
          'Order Updated',
          'Order #${widget.order.id.substring(widget.order.id.length - 8).toUpperCase()} updated successfully',
          backgroundColor: const Color(0xFF4CAF50),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 3),
        );
      } else {
        final body = jsonDecode(res.body);
        throw Exception(body['message']);
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to update order: $e',
          backgroundColor: const Color(0xFFE53935),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      setState(() => _saving = false);
    }
  }

  // ── ADD PRODUCT SHEET ─────────────────────────────────
  void _showAddProduct() {
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Dialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          child: Container(
            width: 440,
            constraints: const BoxConstraints(maxHeight: 500),
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 16, 0),
                  child: Row(
                    children: [
                      const Text('Add Product',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800)),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                // Search
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TextField(
                    onChanged: (v) => setS(() => _searchQuery = v),
                    decoration: InputDecoration(
                      hintText: 'Search products...',
                      hintStyle: const TextStyle(
                          color: Colors.grey, fontSize: 13),
                      prefixIcon: const Icon(Icons.search,
                          color: Colors.grey, size: 18),
                      filled: true,
                      fillColor: const Color(0xFFF8F8F8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                            color: Color(0xFFE0E0E0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                            color: Color(0xFFE0E0E0)),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                  ),
                ),
                const Divider(height: 1),
                // Product list
                Expanded(
                  child: _availableProducts.isEmpty
                      ? const Center(
                          child: Text('No products found',
                              style: TextStyle(color: Colors.grey)))
                      : ListView.builder(
                          itemCount: _availableProducts.length,
                          itemBuilder: (_, i) {
                            final p = _availableProducts[i];
                            return ListTile(
                              leading: ClipRRect(
                                borderRadius:
                                    BorderRadius.circular(8),
                                child: p.imageId.isNotEmpty
                                    ? Image.network(
                                        AppConstants.imageUrl(
                                            p.imageId),
                                        width: 40,
                                        height: 40,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            _placeholder(),
                                      )
                                    : _placeholder(),
                              ),
                              title: Text(p.name,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                  'Rs ${p.price.toStringAsFixed(0)} · Stock: ${p.stock}',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey)),
                              trailing: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _items.add(_EditableItem(
                                      productId:   p.id,
                                      productName: p.name,
                                      imageId:     p.imageId,
                                      price:       p.price,
                                      quantity:    1,
                                    ));
                                  });
                                  Navigator.pop(ctx);
                                  Get.snackbar(
                                    '✅ Added',
                                    '${p.name} added to order',
                                    backgroundColor:
                                        const Color(0xFF4CAF50),
                                    colorText: Colors.white,
                                    snackPosition:
                                        SnackPosition.BOTTOM,
                                    duration:
                                        const Duration(seconds: 2),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8F5E9),
                                    borderRadius:
                                        BorderRadius.circular(8),
                                  ),
                                  child: const Text('Add',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              Color(0xFF4CAF50))),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
        width: 40,
        height: 40,
        color: const Color(0xFFE8F5E9),
        child: const Icon(Icons.shopping_bag_outlined,
            color: Color(0xFF4CAF50), size: 20),
      );

  @override
  Widget build(BuildContext context) {
    final shortId = widget.order.id.length > 8
        ? '#${widget.order.id.substring(widget.order.id.length - 8).toUpperCase()}'
        : '#${widget.order.id}';

    return Dialog(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: 560,
        constraints: const BoxConstraints(maxHeight: 680),
        child: Column(
          children: [
            // ── Header ────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(24, 18, 16, 16),
              decoration: const BoxDecoration(
                border: Border(
                    bottom:
                        BorderSide(color: Color(0xFFEEEEEE))),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F2FD),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.edit_outlined,
                        color: Color(0xFF1565C0), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Edit Order $shortId',
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A1A2E))),
                      Text(widget.order.userEmail,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // ── Body ──────────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Items section
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Items (${_items.length})',
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A1A2E)),
                        ),
                        GestureDetector(
                          onTap: _showAddProduct,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius:
                                  BorderRadius.circular(8),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.add,
                                    color: Color(0xFF4CAF50),
                                    size: 14),
                                SizedBox(width: 4),
                                Text('Add Item',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            Color(0xFF4CAF50))),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Item list
                    if (_items.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F8F8),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: const Color(0xFFE0E0E0),
                              style: BorderStyle.solid),
                        ),
                        child: const Center(
                          child: Text('No items in order',
                              style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 13)),
                        ),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                              color: const Color(0xFFEEEEEE)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: _items
                              .asMap()
                              .entries
                              .map((entry) => _ItemRow(
                                    item:    entry.value,
                                    isLast:  entry.key ==
                                        _items.length - 1,
                                    onIncrease: () =>
                                        setState(() =>
                                            entry.value.quantity++),
                                    onDecrease: () =>
                                        setState(() {
                                      if (entry.value.quantity > 1) {
                                        entry.value.quantity--;
                                      }
                                    }),
                                    onRemove: () => setState(() =>
                                        _items.removeAt(entry.key)),
                                  ))
                              .toList(),
                        ),
                      ),

                    const SizedBox(height: 16),

                    // Total
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('New Total (incl. delivery)',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600)),
                          Text(
                            'Rs ${_total.toStringAsFixed(0)}',
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF2E7D32)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Address
                    _label('Delivery Address',
                        Icons.location_on_outlined),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _addressCtrl,
                      maxLines:   2,
                      decoration: _inputDec(
                          'House No, Street, Area, Bahawalpur...'),
                    ),
                    const SizedBox(height: 14),

                    // WhatsApp
                    _label('WhatsApp Number', Icons.phone),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _whatsappCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: _inputDec('03001234567'),
                    ),
                  ],
                ),
              ),
            ),

            // ── Footer ────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: const BoxDecoration(
                border: Border(
                    top: BorderSide(color: Color(0xFFEEEEEE))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel',
                          style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4CAF50),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            vertical: 13),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2))
                          : const Text('Save Changes',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700)),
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

  Widget _label(String text, IconData icon) => Row(
        children: [
          Icon(icon, size: 14, color: const Color(0xFF4CAF50)),
          const SizedBox(width: 6),
          Text(text,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A2E))),
        ],
      );

  InputDecoration _inputDec(String hint) => InputDecoration(
        hintText: hint,
        hintStyle:
            const TextStyle(color: Colors.grey, fontSize: 13),
        filled: true,
        fillColor: const Color(0xFFF8F8F8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
              const BorderSide(color: Color(0xFFE0E0E0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
              const BorderSide(color: Color(0xFFE0E0E0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
              color: Color(0xFF4CAF50), width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 12, vertical: 10),
      );
}

// ── ITEM ROW ──────────────────────────────────────────
class _ItemRow extends StatelessWidget {
  final _EditableItem item;
  final bool          isLast;
  final VoidCallback  onIncrease;
  final VoidCallback  onDecrease;
  final VoidCallback  onRemove;

  const _ItemRow({
    required this.item,
    required this.isLast,
    required this.onIncrease,
    required this.onDecrease,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(
                bottom:
                    BorderSide(color: Color(0xFFEEEEEE))),
      ),
      child: Row(
        children: [
          // Product image
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: item.imageId.isNotEmpty
                ? Image.network(
                    AppConstants.imageUrl(item.imageId),
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        _imgPlaceholder(),
                  )
                : _imgPlaceholder(),
          ),
          const SizedBox(width: 10),

          // Name + price
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.productName,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A2E)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text(
                    'Rs ${item.price.toStringAsFixed(0)} each · '
                    'Total: Rs ${(item.price * item.quantity).toStringAsFixed(0)}',
                    style: const TextStyle(
                        fontSize: 10, color: Colors.grey)),
              ],
            ),
          ),

          // Quantity controls
          Row(
            children: [
              _qtyBtn(Icons.remove, onDecrease,
                  item.quantity <= 1),
              Container(
                width: 32,
                alignment: Alignment.center,
                child: Text('${item.quantity}',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
              ),
              _qtyBtn(Icons.add, onIncrease, false),
              const SizedBox(width: 8),
              // Remove button
              GestureDetector(
                onTap: onRemove,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEBEE),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.delete_outline,
                      color: Color(0xFFE53935), size: 14),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _qtyBtn(
          IconData icon, VoidCallback onTap, bool disabled) =>
      GestureDetector(
        onTap: disabled ? null : onTap,
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: disabled
                ? Colors.grey[100]
                : const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon,
              size: 14,
              color: disabled
                  ? Colors.grey[300]
                  : const Color(0xFF4CAF50)),
        ),
      );

  Widget _imgPlaceholder() => Container(
        width: 40,
        height: 40,
        color: const Color(0xFFE8F5E9),
        child: const Icon(Icons.shopping_bag_outlined,
            color: Color(0xFF4CAF50), size: 18),
      );
}

// ── EDITABLE ITEM ─────────────────────────────────────
class _EditableItem {
  final String productId;
  final String productName;
  final String imageId;
  final double price;
  int quantity;

  _EditableItem({
    required this.productId,
    required this.productName,
    required this.imageId,
    required this.price,
    required this.quantity,
  });
}