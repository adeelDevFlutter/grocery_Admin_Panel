/// Customer ki product review — Appwrite `reviews` collection.
///
/// Attributes (console se banane hain):
/// productId (String), userId (String), userName (String),
/// rating (Integer 1-5), comment (String), createdAt (DateTime).
/// Collection ya koi field na ho to parsing defensive hai —
/// missing cheez khaali / 0 dikhegi, app crash nahi karega.
/// Date ke liye `createdAt` attribute na ho to Appwrite ka
/// system field `$createdAt` use hota hai.
class ReviewModel {
  final String id;
  final String productId;
  final String userId;
  final String userName;
  final int rating; // 1-5
  final String comment;
  final DateTime createdAt;

  const ReviewModel({
    required this.id,
    required this.productId,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory ReviewModel.fromMap(Map<String, dynamic> m, String id) {
    final rawRating = (m['rating'] as num?)?.toInt() ?? 0;
    return ReviewModel(
      id: id,
      productId: m['productId']?.toString() ?? '',
      userId: m['userId']?.toString() ?? '',
      userName: m['userName']?.toString() ?? '',
      rating: rawRating.clamp(0, 5),
      comment: m['comment']?.toString() ?? '',
      createdAt: DateTime.tryParse(
            m['createdAt']?.toString() ?? m['\$createdAt']?.toString() ?? '',
          ) ??
          DateTime.now(),
    );
  }
}
