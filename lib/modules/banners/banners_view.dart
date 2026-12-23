import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocery_admin/core/constants/app_constants.dart';
import 'package:grocery_admin/data/models/banner_model.dart';
import 'package:grocery_admin/modules/banners/banners_controller.dart';
import 'package:grocery_admin/shared/widgets/admin_layout.dart';

/// Publicity banners — list, on/off, tartib, add/edit/delete.
/// Customer app home par search ke neeche active banners
/// dikhata hai. Koi active banner na ho to app mein banner
/// hissa gayab rehta hai aur featured products auto-slide
/// karte hain; banner on ho to banner slide hota hai aur
/// featured ruka rehta hai.
class BannersView extends StatelessWidget {
  const BannersView({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<BannersController>();
    ctrl.ensureLoaded();

    return AdminLayout(
      currentRoute: '/banners',
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 28, 28, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Banners',
                          style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A1A2E))),
                      Text(
                          'Home page publicity — picture, on/off, order & tap action',
                          style:
                              TextStyle(fontSize: 14, color: Colors.grey)),
                    ],
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded,
                            color: Colors.grey),
                        onPressed: ctrl.loadBanners,
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: () => _openForm(context, ctrl),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add Banner'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2E7D32),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 16, 28, 0),
              child: Obx(() {
                if (ctrl.errorMessage.value.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEBEE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(ctrl.errorMessage.value,
                      style: const TextStyle(color: Color(0xFFC62828))),
                );
              }),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
              child: Obx(() {
                if (ctrl.isLoading.value && ctrl.banners.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: CircularProgressIndicator(
                          color: Color(0xFF2E7D32)),
                    ),
                  );
                }
                if (ctrl.banners.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.campaign_outlined,
                            size: 44, color: Colors.grey),
                        SizedBox(height: 12),
                        Text('No banners yet',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1A1A2E))),
                        SizedBox(height: 6),
                        Text(
                          'Add a banner and it will show on the app home '
                          'page under the search bar. While no banner is '
                          'active, featured products slide automatically.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }
                return Column(
                  children: [
                    for (var i = 0; i < ctrl.banners.length; i++)
                      _BannerCard(
                        banner: ctrl.banners[i],
                        isFirst: i == 0,
                        isLast: i == ctrl.banners.length - 1,
                        onToggle: (v) =>
                            ctrl.toggleActive(ctrl.banners[i], v),
                        onMoveUp: () => ctrl.move(ctrl.banners[i], -1),
                        onMoveDown: () => ctrl.move(ctrl.banners[i], 1),
                        onEdit: () => _openForm(context, ctrl,
                            existing: ctrl.banners[i]),
                        onDelete: () =>
                            _confirmDelete(context, ctrl, ctrl.banners[i]),
                      ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  void _openForm(BuildContext context, BannersController ctrl,
      {BannerModel? existing}) {
    showDialog(
      context: context,
      builder: (_) => _BannerFormDialog(ctrl: ctrl, existing: existing),
    );
  }

  void _confirmDelete(
      BuildContext context, BannersController ctrl, BannerModel banner) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete banner?'),
        content: Text(
            '"${banner.title.isEmpty ? 'Untitled banner' : banner.title}" '
            'and its picture will be removed. The app will stop '
            'showing it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await ctrl.deleteBanner(banner);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE53935),
                foregroundColor: Colors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

String _actionLabel(BannerModel b) {
  switch (b.actionType) {
    case 'assistant':
      return 'Tap: Grocery Assistant';
    case 'whatsapp':
      return 'Tap: WhatsApp';
    case 'category':
      final name = AppConstants.categories[b.actionValue]?['name'];
      return 'Tap: Category${name == null ? '' : ' — $name'}';
    default:
      return 'Tap: Nothing';
  }
}

class _BannerCard extends StatelessWidget {
  final BannerModel banner;
  final bool isFirst;
  final bool isLast;
  final ValueChanged<bool> onToggle;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _BannerCard({
    required this.banner,
    required this.isFirst,
    required this.isLast,
    required this.onToggle,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              AppConstants.imageUrl(banner.imageId),
              width: 220,
              height: 84,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 220,
                height: 84,
                color: const Color(0xFFE8F5E9),
                child: const Icon(Icons.image_not_supported_outlined,
                    color: Colors.grey),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  banner.title.isEmpty ? 'Untitled banner' : banner.title,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A2E)),
                ),
                const SizedBox(height: 4),
                Text(_actionLabel(banner),
                    style: const TextStyle(
                        fontSize: 13, color: Colors.grey)),
                const SizedBox(height: 4),
                Text(
                  banner.isActive ? 'Active — app mein dikh raha hai' : 'Off — app mein nahi dikhe ga',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: banner.isActive
                        ? const Color(0xFF2E7D32)
                        : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_up_rounded),
            onPressed: isFirst ? null : onMoveUp,
            tooltip: 'Move up',
          ),
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
            onPressed: isLast ? null : onMoveDown,
            tooltip: 'Move down',
          ),
          Switch(
            value: banner.isActive,
            activeColor: const Color(0xFF2E7D32),
            onChanged: onToggle,
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: Colors.grey),
            onPressed: onEdit,
            tooltip: 'Edit',
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded,
                color: Color(0xFFE53935)),
            onPressed: onDelete,
            tooltip: 'Delete',
          ),
        ],
      ),
    );
  }
}

class _BannerFormDialog extends StatefulWidget {
  final BannersController ctrl;
  final BannerModel? existing;

  const _BannerFormDialog({required this.ctrl, this.existing});

  @override
  State<_BannerFormDialog> createState() => _BannerFormDialogState();
}

class _BannerFormDialogState extends State<_BannerFormDialog> {
  final _title = TextEditingController();
  bool _isActive = true;
  String _actionType = 'none';
  String _actionValue = '';
  Uint8List? _imageBytes;
  String? _imageFileName;
  String? _previewUrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final b = widget.existing;
    if (b != null) {
      _title.text = b.title;
      _isActive = b.isActive;
      _actionType = b.actionType;
      _actionValue = b.actionValue;
      if (b.imageId.isNotEmpty) {
        _previewUrl = AppConstants.imageUrl(b.imageId);
      }
    }
  }

  @override
  void dispose() {
    _title.dispose();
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
        _imageBytes = result.files.first.bytes;
        _imageFileName = result.files.first.name;
        _previewUrl = null;
      });
    }
  }

  Future<void> _save() async {
    if (widget.existing == null && _imageBytes == null) {
      Get.snackbar('Picture lazmi hai', 'Pehle banner ki picture choose karein',
          backgroundColor: const Color(0xFFE53935),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM);
      return;
    }
    if (_actionType == 'category' && _actionValue.isEmpty) {
      Get.snackbar('Category choose karein',
          'Tap par konsi category khule, wo choose karein',
          backgroundColor: const Color(0xFFE53935),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM);
      return;
    }
    setState(() => _saving = true);
    final ok = await widget.ctrl.saveBanner(
      existing: widget.existing,
      title: _title.text,
      isActive: _isActive,
      actionType: _actionType,
      actionValue: _actionValue,
      imageBytes: _imageBytes,
      imageFileName: _imageFileName,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.pop(context);
      Get.snackbar('Ho gaya', 'Banner save ho gaya hai',
          backgroundColor: const Color(0xFF2E7D32),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM);
    } else {
      Get.snackbar('Error', widget.ctrl.errorMessage.value,
          backgroundColor: const Color(0xFFE53935),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit Banner' : 'Add Banner'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  width: double.infinity,
                  height: 150,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFC8E6C9)),
                  ),
                  child: _imageBytes != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(_imageBytes!,
                              fit: BoxFit.cover, width: double.infinity),
                        )
                      : _previewUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(_previewUrl!,
                                  fit: BoxFit.cover,
                                  width: double.infinity),
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_photo_alternate_outlined,
                                    size: 36, color: Color(0xFF2E7D32)),
                                SizedBox(height: 8),
                                Text('Banner picture choose karein',
                                    style: TextStyle(
                                        color: Color(0xFF2E7D32),
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Picture chaudi rakhein (maslan 1200×500) aur halki — '
                '100 KB se kam behtar hai, taaki app tez khule aur '
                'free-tier bandwidth bache.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _title,
                decoration: const InputDecoration(
                  labelText: 'Title (sirf panel ke liye, app mein nahi dikhta)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _actionType,
                decoration: const InputDecoration(
                  labelText: 'Tap karne par kya ho?',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                      value: 'none', child: Text('Kuch nahi (sirf maloomat)')),
                  DropdownMenuItem(
                      value: 'assistant',
                      child: Text('Grocery Assistant khule (bol kar order)')),
                  DropdownMenuItem(
                      value: 'whatsapp',
                      child: Text('WhatsApp khule (parchi ki photo)')),
                  DropdownMenuItem(
                      value: 'category', child: Text('Category khule')),
                ],
                onChanged: (v) =>
                    setState(() => _actionType = v ?? 'none'),
              ),
              if (_actionType == 'category') ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _actionValue.isEmpty ? null : _actionValue,
                  decoration: const InputDecoration(
                    labelText: 'Konsi category?',
                    border: OutlineInputBorder(),
                  ),
                  items: AppConstants.categories.entries
                      .map((e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(
                                '${e.value['emoji']} ${e.value['name']}'),
                          ))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _actionValue = v ?? ''),
                ),
              ],
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active (app mein dikhe)'),
                value: _isActive,
                activeColor: const Color(0xFF2E7D32),
                onChanged: (v) => setState(() => _isActive = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white),
          child: Text(_saving ? 'Saving...' : 'Save Banner'),
        ),
      ],
    );
  }
}
