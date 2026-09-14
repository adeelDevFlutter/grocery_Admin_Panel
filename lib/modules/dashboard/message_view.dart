import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocery_admin/modules/dashboard/message_controller.dart';
import 'package:intl/intl.dart';

import 'package:grocery_admin/shared/widgets/admin_layout.dart';

class MessagesView extends StatelessWidget {
  const MessagesView({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<MessagesController>();

    return AdminLayout(
      currentRoute: '/messages',
      child: Padding(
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
                    Text('Messages',
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A2E))),
                    Text('Customer inquiries and feedback',
                        style: TextStyle(fontSize: 14, color: Colors.grey)),
                  ],
                ),
                Obx(() => IconButton(
                  icon: ctrl.isLoading.value
                      ? const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF4CAF50)))
                      : const Icon(Icons.refresh_rounded,
                          color: Colors.grey),
                  onPressed: ctrl.loadMessages,
                )),
              ],
            ),
            const SizedBox(height: 20),

            // Filters
            Obx(() => Wrap(
              spacing: 8,
              children: [
                _FilterChip(label: 'All',     count: ctrl.totalCount),
                _FilterChip(label: 'New',     count: ctrl.newCount),
                _FilterChip(label: 'Replied', count: ctrl.repliedCount),
              ],
            )),
            const SizedBox(height: 20),

            // List
            Expanded(
              child: Obx(() {
                if (ctrl.isLoading.value) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF4CAF50),
                    ),
                  );
                }
                if (ctrl.messages.isEmpty) {
                  return const Center(
                    child: Text(
                      'No messages yet',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: ctrl.messages.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final m = ctrl.messages[i];
                    return _MessageCard(
                      message: m,
                      onTap: () => _openDetail(context, m, ctrl),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  void _openDetail(
    BuildContext context,
    ContactMessage m,
    MessagesController ctrl,
  ) {
    // Auto mark as read on open
    if (m.isNew) ctrl.updateStatus(m.id, 'read');

    showDialog(
      context: context,
      builder: (_) => _MessageDetailDialog(
        message: m,
        onMarkReplied: () {
          ctrl.updateStatus(m.id, 'replied');
          Navigator.pop(context);
        },
        onMarkClosed: () {
          ctrl.updateStatus(m.id, 'closed');
          Navigator.pop(context);
        },
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final int count;
  const _FilterChip({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Text(
        '$label ($count)',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1A1A2E),
        ),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  final ContactMessage message;
  final VoidCallback onTap;
  const _MessageCard({required this.message, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('dd MMM, HH:mm').format(message.createdAt);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: message.isNew
                ? const Color(0xFF0288D1).withOpacity(0.4)
                : const Color(0xFFEEEEEE),
            width: message.isNew ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (message.isNew)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: const BoxDecoration(
                      color: Color(0xFF0288D1),
                      shape: BoxShape.circle,
                    ),
                  ),
                Expanded(
                  child: Text(
                    message.name.isNotEmpty ? message.name : 'Anonymous',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: message.isNew
                          ? FontWeight.w800
                          : FontWeight.w700,
                      color: const Color(0xFF1A1A2E),
                    ),
                  ),
                ),
                Text(
                  date,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${message.email}${message.phone.isNotEmpty ? " • ${message.phone}" : ""}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                message.subject,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2E7D32),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message.message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF555555),
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageDetailDialog extends StatelessWidget {
  final ContactMessage message;
  final VoidCallback onMarkReplied;
  final VoidCallback onMarkClosed;

  const _MessageDetailDialog({
    required this.message,
    required this.onMarkReplied,
    required this.onMarkClosed,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor:
                        const Color(0xFF4CAF50).withOpacity(0.15),
                    child: Text(
                      message.name.isNotEmpty
                          ? message.name[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF4CAF50),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          message.name.isNotEmpty
                              ? message.name
                              : 'Anonymous',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A2E),
                          ),
                        ),
                        Text(
                          message.email,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Divider(height: 1),
              const SizedBox(height: 16),

              // Meta
              _metaRow('Subject', message.subject),
              if (message.phone.isNotEmpty)
                _metaRow('Phone', message.phone),
              _metaRow('Platform', message.platform),
              _metaRow(
                'Sent',
                DateFormat('dd MMM yyyy, HH:mm').format(message.createdAt),
              ),
              const SizedBox(height: 16),

              // Message body
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFA),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  message.message,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Actions
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: onMarkClosed,
                    child: const Text(
                      'Mark Closed',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: onMarkReplied,
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Mark Replied'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF1A1A2E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}