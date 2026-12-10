import 'package:material_ui/material_ui.dart';

class ConcessionProduct {
  final String id;
  final String name;
  final String description;
  final int price;
  final String? imageAsset;
  final List<String> imageAssets;
  final String category;
  final bool combo;
  final String tag;
  final Color accent;

  const ConcessionProduct({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.imageAsset,
    this.imageAssets = const [],
    required this.category,
    this.combo = false,
    required this.tag,
    required this.accent,
  });

  String? get primaryAsset =>
      imageAsset ?? (imageAssets.isNotEmpty ? imageAssets.first : null);
}

class ConcessionOrderItem {
  final ConcessionProduct product;
  final int quantity;

  const ConcessionOrderItem({required this.product, required this.quantity});
}

class ConcessionOrder {
  final String number;
  final List<ConcessionOrderItem> items;
  final int total;

  const ConcessionOrder({
    required this.number,
    required this.items,
    required this.total,
  });
}
