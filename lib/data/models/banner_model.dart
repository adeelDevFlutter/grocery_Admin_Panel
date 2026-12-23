// lib/data/models/banner_model.dart
//
// PUBLICITY BANNER (Dec 2026 — Aadi approved 2026-12-23).
// Customer app ke home par search ke neeche dikhta hai;
// yahan panel se picture, on/off, tartib aur tap action
// control hota hai. Schema app wale BannerModel jaisa hi
// hai — dono taraf fields aik rakho.
//
// actionType: 'assistant' | 'whatsapp' | 'category' |
// 'none'. 'category' par actionValue = category ID.

class BannerModel {
  final String id;
  final String imageId;
  final String title;
  final bool isActive;
  final int sortOrder;
  final String actionType;
  final String actionValue;

  const BannerModel({
    required this.id,
    required this.imageId,
    this.title = '',
    this.isActive = true,
    this.sortOrder = 0,
    this.actionType = 'none',
    this.actionValue = '',
  });

  factory BannerModel.fromMap(Map<String, dynamic> map, String id) {
    return BannerModel(
      id: id,
      imageId: (map['imageId'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      isActive: map['isActive'] == null ? true : map['isActive'] == true,
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
      actionType: (map['actionType'] ?? 'none').toString(),
      actionValue: (map['actionValue'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() => {
        'imageId': imageId,
        'title': title,
        'isActive': isActive,
        'sortOrder': sortOrder,
        'actionType': actionType,
        'actionValue': actionValue,
      };

  BannerModel copyWith({
    String? imageId,
    String? title,
    bool? isActive,
    int? sortOrder,
    String? actionType,
    String? actionValue,
  }) {
    return BannerModel(
      id: id,
      imageId: imageId ?? this.imageId,
      title: title ?? this.title,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
      actionType: actionType ?? this.actionType,
      actionValue: actionValue ?? this.actionValue,
    );
  }
}
