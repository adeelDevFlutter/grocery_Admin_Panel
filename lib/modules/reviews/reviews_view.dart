import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:grocery_admin/data/models/review_model.dart';
import 'package:grocery_admin/modules/reviews/reviews_controller.dart';
import 'package:grocery_admin/shared/widgets/admin_layout.dart';

/// Reviews moderation — list + search + product/rating filter
/// + delete. Admin review likh/edit NAHI kar sakta; reviews
/// customer app se aate hain.
class ReviewsView extends StatelessWidget {
  const ReviewsView({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ReviewsController>();
    // Cache check — fresh ho to kuch nahi, khaali/stale ho to load ya
    // background refresh (navigation foran, bina dobara download).
    ctrl.ensureLoaded();

    return AdminLayout(
      currentRoute: '/reviews',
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
                      Text('Reviews',
                          style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A1A2E))),
                      Text('Customer reviews — moderate & remove',
                          style: TextStyle(
                              fontSize: 14, color: Colors.grey)),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded,
                        color: Colors.grey),
                    // Refresh button hamesha network se taza karta
                    // hai (cache bypass) — baaki navigation cached.
                    onPressed: () => ctrl.loadReviews(forceRefresh: true),
                  ),
                ],
              ),
            ),

            // Summary cards
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 20, 28, 0),
              child: Obx(() => Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      _SummaryCard(
                        label: 'Total Reviews',
                        value: '${ctrl.totalReviews}',
                        icon: Icons.rate_review_outlined,
                        color: const Color(0xFF1565C0),
                        bg: const Color(0xFFE3F2FD),
                      ),
                      _SummaryCard(
                        label: 'Average Rating',
                        value: ctrl.totalReviews == 0
                            ? '—'
                            : ctrl.averageRating.toStringAsFixed(1),
                        icon: Icons.star_rounded,
                        color: const Color(0xFFFF8F00),
                        bg: const Color(0xFFFFF3E0),
                        stars: ctrl.averageRating,
                      ),
                      _SummaryCard(
                        label: '5-Star Reviews',
                        value:
                            '${ctrl.allReviews.where((r) => r.rating == 5).length}',
                        icon: Icons.thumb_up_outlined,
                        color: const Color(0xFF2E7D32),
                        bg: const Color(0xFFE8F5E9),
                      ),
                      _SummaryCard(
                        label: '1–2 Star Reviews',
                        value:
                            '${ctrl.allReviews.where((r) => r.rating <= 2).length}',
                        icon: Icons.thumb_down_outlined,
                        color: const Color(0xFFE53935),
                        bg: const Color(0xFFFFEBEE),
                      ),
                    ],
                  )),
            ),

            // Search + filters
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 20, 28, 0),
              child: Row(
                children: [
                  // Search
                  Expanded(
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: const Color(0xFFE0E0E0)),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 12),
                          const Icon(Icons.search,
                              color: Colors.grey, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              onChanged: (v) =>
                                  ctrl.searchQuery.value = v,
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                hintText:
                                    'Search product, customer or comment...',
                                hintStyle: TextStyle(
                                    color: Colors.grey, fontSize: 14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Product filter
                  Obx(() => Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: const Color(0xFFE0E0E0)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: ctrl.activeProduct.value,
                            icon: const Icon(Icons.keyboard_arrow_down,
                                color: Colors.grey, size: 18),
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A1A2E)),
                            items: [
                              const DropdownMenuItem(
                                value: 'all',
                                child: Text('All products'),
                              ),
                              ...ctrl.reviewedProductIds.map(
                                (id) => DropdownMenuItem(
                                  value: id,
                                  child: Text(ctrl.productName(id)),
                                ),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) {
                                ctrl.activeProduct.value = v;
                              }
                            },
                          ),
                        ),
                      )),
                ],
              ),
            ),

            // Rating filter chips
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 14, 28, 0),
              child: Obx(() => SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _RatingChip(
                          label: 'All ratings',
                          isActive: ctrl.activeRating.value == 0,
                          onTap: () => ctrl.activeRating.value = 0,
                        ),
                        for (var s = 5; s >= 1; s--)
                          _RatingChip(
                            label: '$s ★',
                            isActive: ctrl.activeRating.value == s,
                            onTap: () => ctrl.activeRating.value = s,
                          ),
                      ],
                    ),
                  )),
            ),

            // Reviews list
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
              child: Obx(() {
                if (ctrl.isLoading.value) {
                  return const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(
                      child: CircularProgressIndicator(
                          color: Color(0xFF4CAF50)),
                    ),
                  );
                }
                if (ctrl.allReviews.isEmpty) {
                  return _EmptyReviews();
                }
                if (ctrl.filteredReviews.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(
                      child: Text(
                        'No reviews match these filters',
                        style: TextStyle(
                            color: Colors.grey, fontSize: 15),
                      ),
                    ),
                  );
                }
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFEEEEEE),
                    ),
                  ),
                  child: Column(
                    children: ctrl.filteredReviews
                        .map((r) => _ReviewRow(
                              review: r,
                              productName: ctrl.productName(r.productId),
                              onDelete: () =>
                                  _confirmDelete(context, ctrl, r),
                            ))
                        .toList(),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(
      BuildContext context, ReviewsController ctrl, ReviewModel r) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Review',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        content: Text(
          'Delete this ${r.rating}-star review by '
          '"${r.userName.isNotEmpty ? r.userName : 'customer'}"? '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final ok = await ctrl.deleteReview(r);
              if (ok) {
                Get.snackbar('Deleted', 'Review removed',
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
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bg;
  final double stars;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bg,
    this.stars = 0,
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
            decoration: BoxDecoration(
                color: bg, borderRadius: BorderRadius.circular(10)),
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
          Row(
            children: [
              Text(value,
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: color)),
              if (stars > 0) ...[
                const SizedBox(width: 8),
                _Stars(rating: stars, size: 15),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  final double rating;
  final double size;
  const _Stars({required this.rating, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = rating >= i + 1;
        final half = !filled && rating > i && rating < i + 1;
        return Icon(
          filled
              ? Icons.star_rounded
              : half
                  ? Icons.star_half_rounded
                  : Icons.star_border_rounded,
          size: size,
          color: const Color(0xFFFF8F00),
        );
      }),
    );
  }
}

class _RatingChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  const _RatingChip({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(right: 8),
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFF4CAF50) : Colors.white,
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

class _ReviewRow extends StatelessWidget {
  final ReviewModel review;
  final String productName;
  final VoidCallback onDelete;

  const _ReviewRow({
    required this.review,
    required this.productName,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final date =
        DateFormat('dd MMM yyyy, hh:mm a').format(review.createdAt);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF1F1F1))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stars + rating badge
          Column(
            children: [
              _Stars(rating: review.rating.toDouble()),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: review.rating >= 4
                      ? const Color(0xFFE8F5E9)
                      : review.rating == 3
                          ? const Color(0xFFFFF3E0)
                          : const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${review.rating}/5',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: review.rating >= 4
                        ? const Color(0xFF2E7D32)
                        : review.rating == 3
                            ? const Color(0xFFFF8F00)
                            : const Color(0xFFE53935),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          // Product + user + comment
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(productName,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A1A2E))),
                const SizedBox(height: 2),
                Text(
                  '${review.userName.isNotEmpty ? review.userName : 'Customer'}  •  $date',
                  style:
                      const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                if (review.comment.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(review.comment,
                      style: const TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: Color(0xFF444444))),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Delete
          GestureDetector(
            onTap: onDelete,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBEE),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.delete_outline,
                      size: 14, color: Color(0xFFE53935)),
                  SizedBox(width: 4),
                  Text('Delete',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFE53935))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyReviews extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(48),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: const Column(
        children: [
          Icon(Icons.rate_review_outlined,
              size: 56, color: Color(0xFFBDBDBD)),
          SizedBox(height: 16),
          Text('No reviews yet',
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A2E))),
          SizedBox(height: 8),
          Text(
            'Customer reviews will appear here once the app starts\n'
            'receiving them. If reviews exist in the app but not\n'
            'here, create the `reviews` collection in the Appwrite\n'
            'console first (see PR description).',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, height: 1.5, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
