import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class ContactMessage {
  final String id;
  final String userId;
  final String name;
  final String email;
  final String phone;
  final String subject;
  final String message;
  final String status;   // new | read | replied | closed
  final String platform;
  final DateTime createdAt;

  ContactMessage({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    required this.phone,
    required this.subject,
    required this.message,
    required this.status,
    required this.platform,
    required this.createdAt,
  });

  factory ContactMessage.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ContactMessage(
      id:        doc.id,
      userId:    (data['userId']    ?? '').toString(),
      name:      (data['name']      ?? '').toString(),
      email:     (data['email']     ?? '').toString(),
      phone:     (data['phone']     ?? '').toString(),
      subject:   (data['subject']   ?? '').toString(),
      message:   (data['message']   ?? '').toString(),
      status:    (data['status']    ?? 'new').toString(),
      platform:  (data['platform']  ?? '').toString(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate()
                 ?? DateTime.now(),
    );
  }

  bool get isNew     => status == 'new';
  bool get isRead    => status == 'read';
  bool get isReplied => status == 'replied';
  bool get isClosed  => status == 'closed';
}

class MessagesController extends GetxController {
  FirebaseFirestore _fs = FirebaseFirestore.instance;

  final RxList<ContactMessage> messages = <ContactMessage>[].obs;
  final RxBool isLoading = false.obs;
  final RxString error   = ''.obs;

  @override
  void onInit() {
    super.onInit();
    loadMessages();
  }

  Future<void> loadMessages() async {
    isLoading.value = true;
    error.value = '';
    try {
      final snap = await _fs
          .collection('contact_messages')
          .orderBy('createdAt', descending: true)
          .limit(200)
          .get();

      messages.value =
          snap.docs.map(ContactMessage.fromDoc).toList();
    } catch (e) {
      error.value = e.toString();
      messages.value = [];
    } finally {
      isLoading.value = false;
    }
  }

  // ── Update status ───────────────────────────────
  Future<void> updateStatus(String id, String status) async {
    try {
      await _fs
          .collection('contact_messages')
          .doc(id)
          .update({'status': status});

      final idx = messages.indexWhere((m) => m.id == id);
      if (idx != -1) {
        final old = messages[idx];
        messages[idx] = ContactMessage(
          id:        old.id,
          userId:    old.userId,
          name:      old.name,
          email:     old.email,
          phone:     old.phone,
          subject:   old.subject,
          message:   old.message,
          status:    status,
          platform:  old.platform,
          createdAt: old.createdAt,
        );
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to update status');
    }
  }

  // ── Derived counts ──────────────────────────────
  int get totalCount   => messages.length;
  int get newCount     => messages.where((m) => m.isNew).length;
  int get repliedCount => messages.where((m) => m.isReplied).length;
}