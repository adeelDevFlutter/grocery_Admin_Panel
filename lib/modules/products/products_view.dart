import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:grocery_admin/core/constants/app_constants.dart';
import 'package:grocery_admin/data/models/product_model.dart';
import 'package:grocery_admin/modules/products/products_controller.dart';
import 'package:grocery_admin/shared/widgets/admin_layout.dart';

class ProductsView extends StatelessWidget {
  const ProductsView({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ProductsController>();
    // Cache check — fresh ho to kuch nahi, khaali/stale ho to load ya
    // background refresh (navigation foran, bina dobara download).
    ctrl.ensureLoaded();

    return AdminLayout(
      currentRoute: '/products',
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
                    Text('Products',
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A2E))),
                    Text('Manage your product catalog',
                        style:
                            TextStyle(fontSize: 14, color: Colors.grey)),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded,
                          color: Colors.grey),
                      // Refresh button hamesha network se taza karta
                      // hai (cache bypass) — baaki navigation cached.
                      onPressed: () => ctrl.loadProducts(forceRefresh: true),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: () => _openProductForm(context, ctrl),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Product'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4CAF50),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Category tabs
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 20, 28, 0),
            child: Obx(() => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _CatTab(
                    label: 'All (${ctrl.allProducts.length})',
                    isActive: ctrl.activeCategory.value == 'all',
                    onTap: () => ctrl.activeCategory.value = 'all',
                  ),
                  ...AppConstants.categories.entries.map((e) {
                    final count = ctrl.countByCategory[e.key] ?? 0;
                    return _CatTab(
                      label: '${e.value['emoji']} ${e.value['name']} ($count)',
                      isActive: ctrl.activeCategory.value == e.key,
                      onTap: () => ctrl.activeCategory.value = e.key,
                    );
                  }),
                ],
              ),
            )),
          ),

          // Search
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 16, 28, 0),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE0E0E0)),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 12),
                  const Icon(Icons.search, color: Colors.grey, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      onChanged: (v) => ctrl.searchQuery.value = v,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Search products, brand...',
                        hintStyle:
                            TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Low stock only toggle
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 14, 28, 0),
            child: Obx(() => Row(
                  children: [
                    GestureDetector(
                      onTap: () => ctrl.lowStockOnly.value =
                          !ctrl.lowStockOnly.value,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: ctrl.lowStockOnly.value
                              ? const Color(0xFFE53935)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: ctrl.lowStockOnly.value
                                  ? const Color(0xFFE53935)
                                  : const Color(0xFFE0E0E0)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.warning_amber_rounded,
                                size: 15,
                                color: ctrl.lowStockOnly.value
                                    ? Colors.white
                                    : const Color(0xFFE53935)),
                            const SizedBox(width: 6),
                            Text(
                              'Low stock only (${ctrl.lowOrOutCount})',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: ctrl.lowStockOnly.value
                                      ? Colors.white
                                      : Colors.grey[700]),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${ctrl.outOfStockCount} out of stock  •  '
                      '${ctrl.lowStockCount} low stock',
                      style: const TextStyle(
                          fontSize: 13, color: Colors.grey),
                    ),
                  ],
                )),
          ),

          // Table
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10)
                  ],
                ),
                child: Obx(() {
                  if (ctrl.isLoading.value) {
                    return const Center(
                        child: CircularProgressIndicator(
                            color: Color(0xFF4CAF50)));
                  }
                  if (ctrl.filteredProducts.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('📦',
                              style: TextStyle(fontSize: 48)),
                          SizedBox(height: 12),
                          Text('No products found',
                              style: TextStyle(
                                  color: Colors.grey, fontSize: 16)),
                        ],
                      ),
                    );
                  }
                  return _ProductsTable(
                    products: ctrl.filteredProducts,
                    onEdit: (p) => _openProductForm(context, ctrl, product: p),
                    onDelete: (p) => _confirmDelete(context, ctrl, p),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(
      BuildContext context, ProductsController ctrl, ProductModel p) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Product',
            style:
                TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        content: Text('Delete "${p.name}"? This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final ok = await ctrl.deleteProduct(p);
              if (ok) {
                Get.snackbar('Deleted', '${p.name} removed',
                    backgroundColor: const Color(0xFF4CAF50),
                    colorText: Colors.white,
                    snackPosition: SnackPosition.BOTTOM);
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE53935),
                foregroundColor: Colors.white,
                elevation: 0),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _openProductForm(BuildContext context, ProductsController ctrl,
      {ProductModel? product}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _ProductFormDialog(product: product, ctrl: ctrl),
    );
  }
}

// ── PRODUCTS TABLE ────────────────────────────────────
class _ProductsTable extends StatelessWidget {
  final List<ProductModel> products;
  final Function(ProductModel) onEdit;
  final Function(ProductModel) onDelete;

  const _ProductsTable({
    required this.products,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SingleChildScrollView(
        child: Column(
          children: [
            // Header row
            Container(
              color: const Color(0xFFFAFAFA),
              child: const Row(
                children: [
                  _TH('Image', flex: 1),
                  _TH('Name', flex: 3),
                  _TH('Category', flex: 2),
                  _TH('Price', flex: 1),
                  _TH('Stock', flex: 1),
                  _TH('Status', flex: 2),
                  _TH('Actions', flex: 2),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFEEEEEE)),
            // Rows
            ...products.map((p) => _ProductRow(
                  product: p,
                  onEdit: () => onEdit(p),
                  onDelete: () => onDelete(p),
                )),
          ],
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

class _ProductRow extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ProductRow({
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cat = AppConstants.categories[product.categoryId];
    final imgUrl = product.imageId.isNotEmpty
        ? AppConstants.imageUrl(product.imageId)
        : null;

    return Container(
      decoration: const BoxDecoration(
          border:
              Border(bottom: BorderSide(color: Color(0xFFF5F5F5)))),
      child: Row(
        children: [
          // Image
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: imgUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(imgUrl,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              _imgPlaceholder(cat?['emoji'] ?? '📦')),
                    )
                  : _imgPlaceholder(cat?['emoji'] ?? '📦'),
            ),
          ),
          // Name
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(product.name,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis),
            ),
          ),
          // Category
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${cat?['emoji'] ?? ''} ${cat?['name'] ?? 'Unknown'}',
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2E7D32)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          // Price — discounted price when a discount is set, with the
          // original price struck through underneath. No discount = same
          // as before, nothing changes.
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: product.hasDiscount
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Rs ${product.discountedPrice}',
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700)),
                        Text('Rs ${product.price.toStringAsFixed(0)}',
                            style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                                decoration:
                                    TextDecoration.lineThrough)),
                      ],
                    )
                  : Text('Rs ${product.price.toStringAsFixed(0)}',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ),
          // Stock — kam/khatam stock saaf nazar aaye
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Text('${product.stock}',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: product.stock <= 10
                              ? FontWeight.w800
                              : FontWeight.w400,
                          color: product.stock <= 0
                              ? const Color(0xFFE53935)
                              : product.stock <= 10
                                  ? const Color(0xFFFF8F00)
                                  : const Color(0xFF1A1A2E))),
                  if (product.stock <= 10) ...[
                    const SizedBox(width: 6),
                    _Badge(
                      label: product.stock <= 0 ? 'Out' : 'Low',
                      color: product.stock <= 0
                          ? const Color(0xFFE53935)
                          : const Color(0xFFFF8F00),
                      bg: product.stock <= 0
                          ? const Color(0xFFFFEBEE)
                          : const Color(0xFFFFF3E0),
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Status
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _Badge(
                    label: product.isAvailable
                        ? 'Available'
                        : 'Unavailable',
                    color: product.isAvailable
                        ? const Color(0xFF2E7D32)
                        : const Color(0xFFE53935),
                    bg: product.isAvailable
                        ? const Color(0xFFE8F5E9)
                        : const Color(0xFFFFEBEE),
                  ),
                  if (product.isFeatured)
                    const _Badge(
                        label: '⭐ Featured',
                        color: Color(0xFFE65100),
                        bg: Color(0xFFFFF3E0)),
                  if (product.discountPercent > 0)
                    _Badge(
                        label: '${product.discountPercent}% off',
                        color: const Color(0xFF00695C),
                        bg: const Color(0xFFE0F2F1)),
                ],
              ),
            ),
          ),
          // Actions
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              child: Wrap(
  spacing: 8,
  runSpacing: 4,
  children: [
    _ActionBtn(
      label: 'Edit',
      color: const Color(0xFFFF9800),
      bg: const Color(0xFFFFF3E0),
      onTap: onEdit,
    ),
    _ActionBtn(
      label: 'Delete',
      color: const Color(0xFFE53935),
      bg: const Color(0xFFFFEBEE),
      onTap: onDelete,
    ),
  ],
),
            ),
          ),
        ],
      ),
    );
  }

  Widget _imgPlaceholder(String emoji) => Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
            color: const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(8)),
        child:
            Center(child: Text(emoji, style: const TextStyle(fontSize: 20))),
      );
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  final Color bg;
  const _Badge(
      {required this.label, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
            color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(label,
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: color)),
      );
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final Color color;
  final Color bg;
  final VoidCallback onTap;
  const _ActionBtn(
      {required this.label,
      required this.color,
      required this.bg,
      required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
              color: bg, borderRadius: BorderRadius.circular(8)),
          child: Text(label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color)),
        ),
      );
}

class _CatTab extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  const _CatTab(
      {required this.label,
      required this.isActive,
      required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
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
          child: Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isActive ? Colors.white : Colors.grey[700])),
        ),
      );
}

// ── PRODUCT FORM DIALOG ───────────────────────────────
class _ProductFormDialog extends StatefulWidget {
  final ProductModel? product;
  final ProductsController ctrl;

  const _ProductFormDialog({this.product, required this.ctrl});

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  final _name        = TextEditingController();
  final _name_ur   = TextEditingController();
  final _price       = TextEditingController();
  final _discount    = TextEditingController();
  final _stock       = TextEditingController();
  final _unit        = TextEditingController();
  final _description = TextEditingController();
  final _description_ur = TextEditingController();
  final _brand          = TextEditingController();
  final _brand_ur       = TextEditingController(); 

  String _categoryId  = '6a14cdf30033f645f660';
  bool   _isAvailable = true;
  bool   _isFeatured  = false;
  bool   _saving      = false;

  Uint8List? _imageBytes;
  String?    _imageFileName;
  String?    _previewUrl;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final p      = widget.product!;
      _name.text   = p.name;
      _name_ur.text = p.name_ur;
      _price.text  = p.price.toString();
      _discount.text = p.discountPercent.toString();
      _stock.text  = p.stock.toString();
      _unit.text   = p.unit;
      _description.text = p.description;
      _description_ur.text = p.description_ur;
      _brand.text           = p.brand;
      _brand_ur.text        = p.brand_ur; 
      _categoryId  = p.categoryId;
      _isAvailable = p.isAvailable;
      _isFeatured  = p.isFeatured;
      if (p.imageId.isNotEmpty) {
        _previewUrl = AppConstants.imageUrl(p.imageId);
      }
    } else {
      // New product: no discount by default (feature is inert at 0).
      _discount.text = '0';
    }
  }

  @override
  void dispose() {
    _name.dispose(); _name_ur.dispose(); _price.dispose(); _discount.dispose(); _stock.dispose();
    _unit.dispose(); _description.dispose(); _description_ur.dispose();  _brand.dispose(); _brand_ur.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _imageBytes    = result.files.first.bytes;
        _imageFileName = result.files.first.name;
        _previewUrl    = null;
      });
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty ||
        _price.text.isEmpty ||
        _stock.text.isEmpty) {
      Get.snackbar('Error', 'Please fill all required fields',
          backgroundColor: const Color(0xFFE53935),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM);
      return;
    }

    // Discount must be a whole number 0–100. Empty, non-numeric, negative
    // or > 100 blocks the save with a clear error.
    final discountText = _discount.text.trim();
    final discount = int.tryParse(discountText);
    if (discountText.isEmpty ||
        discount == null ||
        discount < 0 ||
        discount > 100) {
      Get.snackbar('Error',
          'Discount must be a whole number between 0 and 100 (0 = no discount)',
          backgroundColor: const Color(0xFFE53935),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM);
      return;
    }

    setState(() => _saving = true);

    final product = ProductModel(
      id:          _isEdit ? widget.product!.id : '',
      name:        _name.text.trim(),
      name_ur:     _name_ur.text.trim(),
      price:       double.tryParse(_price.text) ?? 0,
      discountPercent: discount,
      stock:       int.tryParse(_stock.text) ?? 0,
      unit:        _unit.text.trim(),
      description: _description.text.trim(),
      description_ur: _description_ur.text.trim(),
      categoryId:  _categoryId,
      isAvailable: _isAvailable,
      isFeatured:  _isFeatured,
      imageId:     _isEdit ? (widget.product!.imageId) : '',
      brand:          _brand.text.trim(),
      brand_ur:       _brand_ur.text.trim(),
    );

    final ok = await widget.ctrl.saveProduct(
      product:       product,
      isNew:         !_isEdit,
      imageBytes:    _imageBytes,
      imageFileName: _imageFileName,
      oldImageId:    _isEdit ? widget.product!.imageId : null,
      previousStock: _isEdit ? widget.product!.stock : null,
    );

    setState(() => _saving = false);

    if (ok) {
      Navigator.pop(context);
      Get.snackbar(
        _isEdit ? 'Updated' : 'Added',
        '${product.name} ${_isEdit ? 'updated' : 'added'} successfully',
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: 560,
        constraints: const BoxConstraints(maxHeight: 700),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_isEdit ? 'Edit Product' : 'Add Product',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w800)),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(),

            // Form
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _field('Product Name *', _name,
                        hint: 'e.g. Fresh Apple'),
                    const SizedBox(height: 14),
                    _field('Product Name (Urdu)', _name_ur,
                        hint: 'e.g. تازہ سیب'),
                    const SizedBox(height: 14),
                    Row(
  children: [
    Expanded(
      child: _field('Brand', _brand, hint: 'e.g. Molfix'),
    ),
    const SizedBox(width: 14),
    Expanded(
      child: _field('Brand (Urdu)', _brand_ur, hint: 'e.g. ملفکس'),
    ),
  ],
),
const SizedBox(height: 14),

                    Row(children: [
                      Expanded(
                          child: _field('Price (Rs) *', _price,
                              hint: '250',
                              type: TextInputType.number,
                              onChanged: (_) => setState(() {}))),
                      const SizedBox(width: 14),
                      Expanded(
                          child: _field('Stock *', _stock,
                              hint: '100',
                              type: TextInputType.number)),
                    ]),
                    const SizedBox(height: 14),

                    // Discount % — 0 = no discount. The preview on the
                    // right shows the price customers will see.
                    Row(children: [
                      Expanded(
                          child: _field('Discount (%)', _discount,
                              hint: '0',
                              type: TextInputType.number,
                              onChanged: (_) => setState(() {}))),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('After discount'),
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12),
                              child: Text(_discountPreview(),
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF1A1A2E))),
                            ),
                          ],
                        ),
                      ),
                    ]),
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                          '0 = no discount. Discounts are not in use yet — set a % only when the store is ready for it.',
                          style:
                              TextStyle(fontSize: 11, color: Colors.grey)),
                    ),
                    const SizedBox(height: 14),

                    Row(children: [
                      Expanded(
                          child: _field('Unit', _unit,
                              hint: 'kg, packet, dozen')),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Category *'),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              value: _categoryId,
                              decoration: _inputDec(),
                              items: AppConstants.categories.entries
                                  .map((e) => DropdownMenuItem(
                                        value: e.key,
                                        child: Text(
                                            '${e.value['emoji']} ${e.value['name']}'),
                                      ))
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _categoryId = v!),
                            ),
                          ],
                        ),
                      ),
                    ]),
                    const SizedBox(height: 14),

                    _label('Description'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _description,
                      maxLines: 3,
                      decoration: _inputDec()
                          .copyWith(hintText: 'Product description...'),
                    ),
                    const SizedBox(height: 14),
                    _label('Description (Urdu)'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _description_ur,
                      maxLines: 3,
                      decoration: _inputDec()
                          .copyWith(hintText: 'مصنوعات کی تفصیل...'),
                    ),
                    const SizedBox(height: 14),

                    Row(children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Available'),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<bool>(
                              value: _isAvailable,
                              decoration: _inputDec(),
                              items: const [
                                DropdownMenuItem(
                                    value: true, child: Text('Yes')),
                                DropdownMenuItem(
                                    value: false, child: Text('No')),
                              ],
                              onChanged: (v) =>
                                  setState(() => _isAvailable = v!),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Featured'),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<bool>(
                              value: _isFeatured,
                              decoration: _inputDec(),
                              items: const [
                                DropdownMenuItem(
                                    value: false, child: Text('No')),
                                DropdownMenuItem(
                                    value: true, child: Text('Yes')),
                              ],
                              onChanged: (v) =>
                                  setState(() => _isFeatured = v!),
                            ),
                          ],
                        ),
                      ),
                    ]),
                    const SizedBox(height: 14),

                    // Image
                    _label('Product Image'),
                    const SizedBox(height: 8),
                    if (_previewUrl != null || _imageBytes != null)
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: _imageBytes != null
                                ? Image.memory(_imageBytes!,
                                    height: 140,
                                    width: double.infinity,
                                    fit: BoxFit.cover)
                                : Image.network(_previewUrl!,
                                    height: 140,
                                    width: double.infinity,
                                    fit: BoxFit.cover),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: _pickImage,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius:
                                      BorderRadius.circular(8),
                                ),
                                child: const Text('Change',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600)),
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          height: 100,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            border: Border.all(
                                color: const Color(0xFFE0E0E0),
                                style: BorderStyle.solid),
                            borderRadius: BorderRadius.circular(10),
                            color: const Color(0xFFF8F8F8),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.cloud_upload_outlined,
                                  color: Colors.grey, size: 32),
                              SizedBox(height: 8),
                              Text('Click to upload image',
                                  style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 13)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Footer
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel',
                        style: TextStyle(color: Colors.grey)),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _saving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : Text(_isEdit ? 'Update' : 'Add Product'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Live preview of the price after discount, from the current Price and
  /// Discount fields. Invalid discount input shows the plain price.
  String _discountPreview() {
    final price = double.tryParse(_price.text.trim()) ?? 0;
    final discount = int.tryParse(_discount.text.trim());
    if (discount == null || discount <= 0 || discount > 100) {
      return 'Rs ${price.toStringAsFixed(0)} (no discount)';
    }
    final after = (price * (100 - discount) / 100).round();
    return 'Rs $after (was Rs ${price.toStringAsFixed(0)})';
  }

  Widget _field(String label, TextEditingController ctrl,
      {String hint = '',
      TextInputType type = TextInputType.text,
      void Function(String)? onChanged}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label),
          const SizedBox(height: 6),
          TextField(
            controller: ctrl,
            keyboardType: type,
            onChanged: onChanged,
            decoration: _inputDec().copyWith(hintText: hint),
          ),
        ],
      );

  Widget _label(String text) => Text(text,
      style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1A1A2E)));

  InputDecoration _inputDec() => InputDecoration(
    filled: true,
    fillColor: const Color(0xFFF8F8F8),
    hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
    border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE0E0E0))),
    enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE0E0E0))),
    focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide:
            const BorderSide(color: Color(0xFF4CAF50), width: 1.5)),
    contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  );
}
